/* Architecture: Tom Dyer. Implementation: ChatGPT.
 * Reuses SMTP grid native fixture bindings. Candidate, not a CA service.
 * Callers own authorization, serial allocation, key custody and persistence. */
::class CryptoPki public
::method init
  expose lib closed
  use strict arg bridge
  abi=.foreign~runtimeInfo
  if abi~abiProfile\=="linux-x86_64-le-lp64" | \abi~abiQualified then raise syntax 88.900 array("PKI_ABI_UNQUALIFIED")
  numeric digits 20
  lib=.foreign~load(bridge)
  majorVersion=lib~openssl_version_num
  if majorVersion<805306368 | majorVersion>=1073741824 then do
    lib~close
    raise syntax 88.900 array("PKI_OPENSSL_VERSION")
  end
  closed=.false
::method requireOpen private
  expose closed
  if closed then raise syntax 88.900 array("PKI_CLOSED")
::method generateRsa
  expose lib
  use strict arg bits=2048
  self~requireOpen
  if \bits~datatype('W') then raise syntax 88.900 array("PKI_RSA_BITS")
  if bits<>2048 & bits<>3072 & bits<>4096 then raise syntax 88.900 array("PKI_RSA_BITS")
  ctx=.nil; key=.nil
  signal on syntax name failed
  ctx=lib~keyctx(6,.nil)
  if ctx==.nil then raise syntax 88.900 array("PKI_KEY_CONTEXT")
  self~require(lib~keyinit(ctx),"PKI_KEY_INIT")
  self~require(lib~keybits(ctx,bits),"PKI_KEY_BITS")
  r=lib~keygen(ctx,.foreign~out)
  key=r~out("key")
  self~require(r~returnValue,"PKI_KEY_GENERATE")
  if key==.nil then raise syntax 88.900 array("PKI_KEY_MISSING")
  ctx~close
  return key
failed:
  if key\==.nil then key~close
  if ctx\==.nil then ctx~close
  raise propagate
::method certificate
  expose lib
  use strict arg key, serial, cn, kind, san="", issuer=.nil, issuerKey=.nil, days=2
  numeric digits 20
  self~requireOpen
  if \serial~datatype('W') | \days~datatype('W') then raise syntax 88.900 array("PKI_RANGE")
  if serial<1 | serial>2147483647 | days<1 | days>3650 then raise syntax 88.900 array("PKI_RANGE")
  if cn=="" | cn~length>64 | cn~pos('00'x)>0 then raise syntax 88.900 array("PKI_CN")
  kind=kind~upper
  if kind=="CA" then do
    if issuer\==.nil | issuerKey\==.nil | san\=="" then raise syntax 88.900 array("PKI_CA_PROFILE")
    issuerKey=key
  end
  else do
    if kind\=="MAIL" & kind\=="TLS" then raise syntax 88.900 array("PKI_PROFILE")
    if issuer==.nil | issuerKey==.nil then raise syntax 88.900 array("PKI_ISSUER_REQUIRED")
    if lib~check_key(issuer,issuerKey)\=1 | lib~check_ca(issuer)\=1 then raise syntax 88.900 array("PKI_ISSUER_INVALID")
    if lib~time_current(lib~notbefore(issuer))>=0 | lib~time_current(lib~notafter(issuer))<=0 then raise syntax 88.900 array("PKI_ISSUER_TIME")
    if san=="" | san~length>253 then raise syntax 88.900 array("PKI_SAN")
    allowed="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-"
    if kind=="MAIL" then allowed||="_+@"
    if verify(san,allowed)\=0 then raise syntax 88.900 array("PKI_SAN")
    if kind=="MAIL" then do
      if san~countStr('@')\=1 | san~pos('@')=1 | san~right(1)=='@' then raise syntax 88.900 array("PKI_SAN")
    end
  end
  c=.nil
  signal on syntax name failed
  c=lib~certnew
  if c==.nil then raise syntax 88.900 array("PKI_CERT_NEW")
  self~require(lib~version(c,2),"PKI_CERT_VERSION")
  self~require(lib~setserial(lib~serial(c),serial),"PKI_CERT_SERIAL")
  if lib~adjust(lib~notbefore(c),-60)==.nil then raise syntax 88.900 array("PKI_NOT_BEFORE")
  if lib~adjust(lib~notafter(c),days*86400)==.nil then raise syntax 88.900 array("PKI_NOT_AFTER")
  if kind\=="CA" then do
    rc=lib~time_compare(lib~notafter(c),lib~notafter(issuer))
    if rc\=-1 & rc\=0 then raise syntax 88.900 array("PKI_ISSUER_EXPIRY")
    rc=lib~time_compare(lib~notbefore(c),lib~notbefore(issuer))
    if rc\=0 & rc\=1 then raise syntax 88.900 array("PKI_ISSUER_START")
  end
  self~require(lib~pubkey(c,key),"PKI_PUBLIC_KEY")
  n=lib~subject(c)
  self~require(lib~nameadd(n,"CN",4097,cn,cn~length,-1,0),"PKI_SUBJECT")
  if kind=="MAIL" then self~require(lib~nameadd(n,"emailAddress",4097,san,san~length,-1,0),"PKI_EMAIL")
  if kind=="CA" then do
    self~require(lib~issuer(c,n),"PKI_ISSUER")
    self~extension(c,87,"critical,CA:TRUE,pathlen:0")
    self~extension(c,83,"critical,keyCertSign,cRLSign")
  end
  else do
    self~require(lib~issuer(c,lib~subject(issuer)),"PKI_ISSUER")
    self~extension(c,87,"critical,CA:FALSE")
    if kind=="MAIL" then do
      self~extension(c,83,"critical,digitalSignature")
      self~extension(c,85,"email:"||san)
      self~extension(c,126,"emailProtection")
    end
    else do
      self~extension(c,83,"critical,digitalSignature,keyEncipherment")
      self~extension(c,85,"DNS:"||san)
      self~extension(c,126,"serverAuth")
    end
  end
  self~keyIdentifiers(c,issuer)
  if lib~certsign(c,issuerKey,lib~sha256)<=0 then raise syntax 88.900 array("PKI_CERT_SIGN")
  return c
failed:
  if c\==.nil then c~close
  raise propagate
/* OpenSSL 3 public X509V3_CTX layout verified against Linux x86-64
 * headers: sizeof=64, align=8; only the native API writes its fields.
 * Guarded by the qualified ABI check in init. */
::method keyIdentifiers private
  expose lib
  use strict arg cert,issuer
  ctx=.foreign~buffer(64)
  signal on syntax name failed
  ctx~putBytes(0,copies('00'x,64))
  if issuer==.nil then lib~set_ext_ctx(ctx,cert,cert,.nil,.nil,0)
  else lib~set_ext_ctx(ctx,issuer,cert,.nil,.nil,0)
  self~extension(cert,82,"hash",ctx)
  if issuer\==.nil then self~extension(cert,90,"keyid:always",ctx)
  ctx~close
  return
failed:
  ctx~close
  raise propagate
::method extension private
  expose lib
  use strict arg cert,nid,value,ctx=.nil
  ext=lib~extnew(.nil,ctx,nid,value)
  if ext==.nil then raise syntax 88.900 array("PKI_EXTENSION")
  signal on syntax name failed
  self~require(lib~extadd(cert,ext,-1),"PKI_EXTENSION_ADD")
  ext~close
  return
failed:
  ext~close
  raise propagate
::method certificatePem
  use strict arg cert
  return self~pem(cert,"CERT")
::method privateKeyPem
  use strict arg key
  return self~pem(key,"PRIVATE")
::method publicKeyPem
  use strict arg key
  return self~pem(key,"PUBLIC")
::method pem private
  expose lib
  use strict arg handle,kind
  self~requireOpen
  bio=.nil; buffer=.nil
  signal on syntax name failed
  bio=lib~bio_new(lib~bio_s_mem)
  if bio==.nil then raise syntax 88.900 array("PKI_BIO")
  select
    when kind=="PRIVATE" then self~require(lib~writekey(bio,handle,.nil,.nil,0,.nil,.nil),"PKI_PEM_KEY")
    when kind=="PUBLIC" then self~require(lib~writepub(bio,handle),"PKI_PEM_PUBLIC")
    otherwise self~require(lib~writecert(bio,handle),"PKI_PEM_CERT")
  end
  size=lib~bio_ctrl(bio,10,0,.nil)
  if size<1 | size>65536 then raise syntax 88.900 array("PKI_PEM_SIZE")
  buffer=.foreign~buffer(size)
  if lib~bio_read(bio,buffer,size)\=size then raise syntax 88.900 array("PKI_PEM_READ")
  pemBytes=buffer~bytes
  buffer~close; bio~close
  return pemBytes
failed:
  if buffer\==.nil then buffer~close
  if bio\==.nil then bio~close
  raise propagate
::method require private
  use strict arg rc,label
  if rc\=1 then raise syntax 88.900 array(label rc)
::method close
  expose lib closed
  if closed then return
  closed=.true
  lib~close
::requires "foreign.cls"
