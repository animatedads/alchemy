/* Qualification-only native crypto adapter; production provider injected. */
::class DnsLabCrypto public
::attribute verifications get
::attribute hashes get
::method init
  expose verifications hashes
  verifications=0;hashes=0
::method verifyP256
  expose verifications
  use strict arg key,material,sig
  verifications+=1
  return DnsLabVerifyP256(key,material,sig)
::method sha1
  expose hashes
  use strict arg material
  hashes+=1
  return DnsLabSha1(material)
::method sha256
  use strict arg material
  digest=DnsLabSha256(material)
  if digest==.nil then return .nil
  return c2x(digest)
::requires "dns_lab_crypto" LIBRARY
