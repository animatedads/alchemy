/* RFC 6376 RSA-SHA256 domain authentication. This adds a transport header to a
 * disposable wire message only AFTER normal signed-user release. DKIM is never
 * user authentication, never EMAIL_SEND authority, never an inbound signature.
 * Linux x86-64/OpenSSL 3, the private key path is a server-owned secret reference.
 */
::class SmtpDkimCrypto public
::attribute providerId get
::method init
  expose lib providerId
  use strict arg bridge
  lib=.foreign~load(bridge)
  providerId="foreign.openssl.evp"
::method hash
  expose lib
  use strict arg data
  resources=.array~new
  signal on any name failed
  buffer=.foreign~buffer(32); resources~append(buffer)
  rc=lib~sha256(data,data~length,buffer)
  if rc==0 then signal failed
  out=buffer~bytes
  self~clearResources(resources)
  return out
failed:
  self~clearResources(resources)
  raise syntax 88.900 array("DKIM native SHA256 failed")
::method close
  expose lib
  if lib<>.nil then do; self~safeClose(lib); lib=.nil; end
  return
::method sign
  expose lib
  use strict arg keyFile,data
  resources=.array~new
  signal on any name failed
  size=stream(keyFile,"c","query size")
  if \size~datatype("W") then return .SmtpResult~failure("DKIM_KEY_UNAVAILABLE")
  if size<1 | size>65536 then return .SmtpResult~failure("DKIM_KEY_UNAVAILABLE")
  pem=charin(keyFile,1,size); call stream keyFile,"c","close"
  if pem~length<>size then return .SmtpResult~failure("DKIM_KEY_UNAVAILABLE")
  /* Never let libcrypto prompt in service context. The provisioned key must
     be unencrypted, readable only by the service principal (operator gate). */
  if pem~upper~pos("ENCRYPTED")>0 | pem~upper~pos("PROC-TYPE:")>0 then return .SmtpResult~failure("DKIM_KEY_ENCRYPTED")
  if lib==.nil then signal failed
  method=lib~bio_s_mem; if method==.nil then signal failed
  resources~append(method)
  bio=lib~bio_new(method); if bio==.nil then signal failed
  resources~append(bio)
  if lib~bio_write(bio,pem,pem~length)<>pem~length then signal failed
  pem=""
  key=lib~pem_read(bio,.nil,.nil,.nil); if key==.nil then signal failed
  resources~append(key)
  if lib~key_is_a(key,"RSA")<>1 then signal failed
  if lib~key_bits(key)<2048 then signal failed
  n=lib~key_size(key)
  if n<256 | n>1024 then signal failed
  ctx=lib~md_new; if ctx==.nil then signal failed
  resources~append(ctx)
  md=lib~sha_md; if md==.nil then signal failed
  resources~append(md)
  if lib~digest_init(ctx,.nil,md,.nil,key)<>1 then signal failed
  sig=.foreign~buffer(n); resources~append(sig)
  sigLen=lib~struct("SizeTBox"); resources~append(sigLen); sigLen~set("value",n)
  if lib~digest_sign(ctx,sig,sigLen,data,data~length)<>1 then signal failed
  if sigLen~get("value")<>n then signal failed
  out=sig~bytes
  self~clearResources(resources)
  return .SmtpResult~success(out,"DKIM_RSA_SHA256")
failed:
  self~clearResources(resources)
  return .SmtpResult~failure("DKIM_SIGN_FAILED")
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

::class SmtpDkimSigner public
::method init
  expose domain selector keyFile crypto
  use strict arg domain,selector,keyFile,crypto
  domain=domain~lower; selector=selector~lower
  allowed="abcdefghijklmnopqrstuvwxyz0123456789.-"
  if domain="" | selector="" | domain~verify(allowed)>0 | selector~verify(allowed)>0 then raise syntax 88.900 array("Invalid DKIM domain or selector")
  if domain~length>253 | selector~length>63 then raise syntax 88.900 array("Invalid DKIM domain or selector")
::method signMessage
  expose domain selector keyFile crypto
  use strict arg message
  signal on any name failed
  crlf="0d0a"x
  raw=message~content
  split=raw~pos(crlf||crlf)
  if split=0 then return .SmtpResult~failure("DKIM_HEADER_BODY_REQUIRED")
  headerBlock=raw~left(split-1)
  body=raw~substr(split+4)
  /* A signed message is never newline-normalized after release. */
  remaining=changestr(crlf,raw,"")
  if remaining~pos("0a"x)>0 | remaining~pos("0d"x)>0 | raw~right(2)<>crlf then return .SmtpResult~failure("DKIM_CRLF_REQUIRED")
  headers=.array~new
  do line over headerBlock~makeArray(crlf)
    if line~left(1)=" " | line~left(1)="09"x then do
      if headers~items=0 then return .SmtpResult~failure("DKIM_HEADER_INVALID")
      headers[headers~items]||=crlf||line
    end
    else do
      if line~pos(":")<2 then return .SmtpResult~failure("DKIM_HEADER_INVALID")
      headers~append(line)
    end
  end
  fromCount=0; fromValue=""; dateCount=0; idCount=0
  do h over headers
    field=h~left(h~pos(":")-1)~lower
    if field="from" then do; fromCount+=1; fromValue=self~relaxed(h); end
    if field="date" then dateCount+=1
    if field="message-id" then idCount+=1
  end
  if fromCount<>1 | dateCount<>1 | idCount<>1 then return .SmtpResult~failure("DKIM_REQUIRED_HEADER_INVALID","require one From, Date, Message-ID")
  fromValue=fromValue~substr(6)
  /* Conservative single-mailbox profile. No group/multi-address ambiguity. */
  if fromValue~pos(",")>0 then return .SmtpResult~failure("DKIM_FROM_ALIGNMENT")
  if fromValue~pos("<")>0 then do
    if fromValue~countStr("<")<>1 | fromValue~countStr(">")<>1 then return .SmtpResult~failure("DKIM_FROM_ALIGNMENT")
    p=fromValue~lastPos("<")
    if fromValue~right(1)<>">" then return .SmtpResult~failure("DKIM_FROM_ALIGNMENT")
    fromValue=fromValue~substr(p+1,fromValue~length-p-1)
  end
  p=fromValue~lastPos("@")
  if p<=1 | fromValue~countStr("@")<>1 | fromValue~pos(",")>0 | fromValue~pos(" ")>0 then return .SmtpResult~failure("DKIM_FROM_ALIGNMENT")
  if fromValue~substr(p+1)~lower<>domain then return .SmtpResult~failure("DKIM_FROM_ALIGNMENT")
  /* simple body canonicalization: discard terminal empty lines, leave one CRLF. */
  canonicalBody=body
  do while canonicalBody~right(2)=crlf
    canonicalBody=canonicalBody~left(canonicalBody~length-2)
  end
  canonicalBody||=crlf
  bh=crypto~hash(canonicalBody)~encodeBase64
  /* Sign all occurrences of selected headers, bottom up. Oversign From so
     insertion of a second From invalidates the signature. */
  signedNames=""; signedData=""
  selected="from to cc subject date message-id mime-version content-type content-transfer-encoding reply-to"
  do i=headers~items to 1 by -1
    h=headers[i]; name=h~left(h~pos(":")-1)~lower
    if wordpos(name,selected)=0 then iterate
    if signedNames<>"" then signedNames||=":"
    signedNames||=name; signedData||=self~relaxed(h)||crlf
  end
  signedNames||=":from"
  tags="v=1; a=rsa-sha256; c=relaxed/simple; d="||domain||"; s="||selector||";"||crlf||" h="||signedNames||";"||crlf||" bh="||bh||"; b="
  header="DKIM-Signature: "||tags
  signedData||=self~relaxed(header)
  signature=crypto~sign(keyFile,signedData)
  if \signature~ok then return signature
  b=signature~value~encodeBase64
  folded=""
  do i=1 to b~length by 64
    if i>1 then folded||=crlf||" "
    folded||=b~substr(i,min(64,b~length-i+1))
  end
  copy=.SmtpMessage~new(message~envelope,header||folded||crlf||raw)
  return .SmtpResult~success(copy,"DKIM_SIGNED")
failed:
  return .SmtpResult~failure("DKIM_SIGN_FAILED")
::method relaxed private
  use strict arg header
  p=header~pos(":")
  name=header~left(p-1)~strip~lower
  v=changestr("0d0a"x,header~substr(p+1),"")
  v=changestr("09"x,v," ")
  return name||":"||v~space(1)

::class SmtpDkimRelayTransport subclass SmtpRelayTransport public
::method init
  expose signer transport
  use strict arg signer,transport
::method deliver
  expose signer transport
  use strict arg hop,message,recipients
  result=signer~signMessage(message)
  if \result~ok then return result
  /* Only the disposable on-wire representation acquires DKIM-Signature. */
  return transport~deliver(hop,result~value,recipients)

::requires "foreign.cls"
::requires "SmtpOutboundDispatcher.cls"
