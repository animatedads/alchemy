/* Estate Crypto/Runtime Reference variant. Body SHA-256 is delegated only
 * to the admitted in-process libcrypto provider and never to interpreted
 * fallback. RSA PKCS#1 v1.5/SHA-256 remains standards-compliant EVP, not the
 * generic Crypto textbook-RSA integer operation. */
::class SmtpCryptoDkimProvider subclass SmtpDkimCrypto public
::method providerId
  return "foreign.openssl.crypto+evp"
::method hash
  use strict arg data
  request=.directory~new
  request["data_hex"]=.RuntimeImplementationSwitch~exactBytes(data)
  contract=.RuntimeOperationContract~new("crypto.sha256.digest/1","PURE","NONE")
  attempt=.RuntimeImplementationSwitch~invoke(contract,request)
  if \attempt~handled then raise syntax 88.900 array("Accelerated DKIM hash unavailable")
  if attempt~evidence~providerId<>"foreign.openssl.crypto" then raise syntax 88.900 array("Unapproved DKIM digest provider")
  digest=attempt~value~string~lower
  if digest~length<>64 | digest~verify("0123456789abcdef")<>0 then raise syntax 88.900 array("Accelerated DKIM digest invalid")
  return digest~x2c
::requires "SmtpDkimSigning.cls"
::requires "RuntimeImplementationReference.cls"
