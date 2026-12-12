/* Runtime Reference / Foreign Runtime SHA-256 adapter. No fallback.
   The composing host installs its authorised local provider before use. */
::class NelsonEstateDigest public
::constant module_version '0.1-dev1'
::method sha256
  use strict arg bytes
  if \bytes~isA(.String) then return .nil
  request=.directory~new
  request['data_hex']=.RuntimeImplementationSwitch~exactBytes(bytes)
  attempt=.RuntimeImplementationSwitch~invokePure('crypto.sha256.digest/1',request)
  if \attempt~handled then return .nil
  if attempt~evidence==.nil then return .nil
  if attempt~evidence~providerId\=='foreign.openssl.crypto' then return .nil
  return attempt~value
::requires 'RuntimeImplementationReference.cls'
