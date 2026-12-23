/* Native S/MIME/CMS verification via Foreign Runtime + libcrypto.
 * No child process, temporary message file, or pure-Rexx crypto fallback.
 * SMTP never takes custody of a user's signing key. X509 trust is configured
 * by the host; DKIM is not a verified user signature.
 */
::class OpenSslSmimeMessageSignatureVerifier subclass SmtpMessageSignatureVerifier public
::attribute providerId get
::attribute verifiedOperations get
::method init
  expose library trustStore providerId verifiedOperations
  /* Retain the legacy constructor positions for source compatibility.
     tempRoot / openssl are no longer consumed. */
  use strict arg trustFile="",tempRoot="/tmp",openssl="openssl",bridge=""
  if trustFile="" then raise syntax 88.900 array("Explicit estate S/MIME CA required")
  if bridge="" then do
    dir=value("RF_SMTP_BRIDGE_DIR",,"ENVIRONMENT")
    if dir="" then do
      parse source . . sourceFile
      dir=.File~new(sourceFile)~parentFile~parentFile~absolutePath||"/bridge"
    end
    bridge=dir||"/openssl_smime.bridge.json"
  end
  library=.foreign~load(bridge)
  trustStore=library~store_new
  if trustStore==.nil then raise syntax 88.900 array("S/MIME trust store unavailable")
  rc=library~store_load_file(trustStore,trustFile,.nil)
  if rc<>1 then do
    self~close
    raise syntax 88.900 array("S/MIME trust store load failed")
  end
  /* Can this runtime make the calls a check needs?  Without libffi, Foreign Runtime takes at most three arguments,
     and each genuine signature would be called invalid.  Better no service than that. */
  self~probe
  providerId="foreign.openssl.cms"
  verifiedOperations=0

::method probe private
  expose library trustStore
  method=library~bio_s_mem; bio=library~bio_new(method); text="probe"
  if library~bio_write(bio,text,text~length)<>text~length then raise syntax 88.900 array("S/MIME probe: write")
  if library~bio_ctrl(bio,130,0,.nil)<>1 then raise syntax 88.900 array("S/MIME probe: control")
  read=library~smime_read(bio,0,.foreign~out,.foreign~out)
  if read~out("cms")<>.nil then raise syntax 88.900 array("S/MIME probe: a mail out of nothing")
  library~clear_error
  self~safeClose(bio); self~safeClose(method)
::method inspect
  expose library trustStore verifiedOperations
  use strict arg message,expectedIdentity=""
  content=message~content
  /* Read only top-level MIME headers; a body containing a string that looks
     like a content type cannot trigger certificate classification. */
  p=content~pos("0d0a0d0a"x)
  q=content~pos("0a0a"x)
  if p=0 | (q>0 & q<p) then p=q
  if p=0 then p=min(content~length+1,65537)
  header=content~left(min(p-1,65536))~lower
  present=header~pos("application/pkcs7-signature")>0 | header~pos("application/x-pkcs7-signature")>0 | header~pos("application/pkcs7-mime")>0 | header~pos("application/x-pkcs7-mime")>0
  if \present then do
    if header~pos("application/pgp-signature")>0 then return self~evidence(.true,.false,"","","SIGNATURE_UNSUPPORTED","PGP signature provider not configured")
    return self~evidence(.false,.false,"","","UNSIGNED","unsigned")
  end
  resources=.array~new
  failure="SIGNATURE_PROVIDER_UNAVAILABLE"
  signal on any name failed
  if library==.nil | trustStore==.nil then signal failed
  library~clear_error
  failure="SIGNATURE_INVALID"
  method=library~bio_s_mem
  if method==.nil then signal failed
  resources~append(method)
  bio=library~bio_new(method)
  if bio==.nil then signal failed
  resources~append(bio)
  if content~length>26214400 then signal failed
  if library~bio_write(bio,content,content~length)<>content~length then signal failed
  /* A memory BIO says "try again" at its end unless told otherwise (BIO_C_SET_BUF_MEM_EOF_RETURN=130), and then
     OpenSSL 3 refuses a genuine opaque (application/pkcs7-mime) mail. */
  if library~bio_ctrl(bio,130,0,.nil)<>1 then signal failed
  /* SMIME_read_CMS_ex emits two owned out handles. An untyped scalar
     return is deliberately ignored: Foreign Runtime v0.22.6 cannot decode
     an owned return plus a separate owned output in the same invocation. */
  read=library~smime_read(bio,0,.foreign~out,.foreign~out)
  cms=read~out("cms")
  detached=read~out("detached")
  if detached<>.nil then resources~append(detached)
  if cms==.nil then signal failed
  resources~append(cms)
  /* 0 flags: no skipped signature, content, certificate, or chain checks.
     Null output discards verified content without writing a message file. */
  rc=library~cms_verify(cms,.nil,trustStore,detached,.nil,0)
  if rc<>1 then signal failed
  verifiedOperations+=1
  failure="SIGNER_CERTIFICATE_INVALID"
  signers=library~signers(cms)
  if signers==.nil then signal failed
  resources~append(signers)
  /* SMTP attributes one signer to one user; reject ambiguous multi-signers. */
  if library~stack_num(signers)<>1 then signal failed
  cert=library~stack_cert(signers,0)
  if cert==.nil then signal failed
  resources~append(cert)
  emails=library~cert_emails(cert)
  signer=""
  matched=.false
  if emails<>.nil then do
    resources~append(emails)
    do i=0 to library~stack_num(emails)-1
      address=library~stack_email(emails,i)
      if address==.nil | address="" then iterate
      if signer="" then signer=address
      if expectedIdentity<>"" then if address~caselessEquals(expectedIdentity) then do
        signer=address
        matched=.true
      end
    end
  end
  md=library~sha256_md
  if md==.nil then signal failed
  resources~append(md)
  digest=.foreign~buffer(32); resources~append(digest)
  size=library~struct("U32Box"); resources~append(size); size~set("value",32)
  if library~cert_digest(cert,md,digest,size)<>1 | size~get("value")<>32 then signal failed
  hex=digest~hex~upper
  certificateId=""
  do i=1 to 64 by 2
    if i>1 then certificateId||=":"
    certificateId||=hex~substr(i,2)
  end
  self~clearResources(resources)
  if expectedIdentity<>"" & \matched then return self~evidence(.true,.false,signer,certificateId,"SIGNATURE_IDENTITY_MISMATCH","certificate email does not match attributed sender")
  return self~evidence(.true,.true,signer,certificateId,"SIGNED_VERIFIED","OpenSSL native CMS verified")
failed:
  self~clearResources(resources)
  if library<>.nil then library~clear_error
  return self~evidence(.true,.false,"","",failure,"native CMS verification failed")
::method evidence private
  use strict arg present,verified,signer,certificateId,code,detail
  return .SmtpResult~success(.SmtpMessageSignatureEvidence~new(present,verified,signer,certificateId,"S/MIME-CMS",detail),code)
::method clearResources private
  use strict arg resources
  do i=resources~items to 1 by -1
    self~safeClose(resources[i])
  end
::method safeClose private
  use strict arg item
  signal on any name done
  item~close
done:
  return
::method close
  expose library trustStore
  if trustStore<>.nil then do; self~safeClose(trustStore); trustStore=.nil; end
  if library<>.nil then do; self~safeClose(library); library=.nil; end
  return
::requires "SmtpCore.cls"
::requires "foreign.cls"
