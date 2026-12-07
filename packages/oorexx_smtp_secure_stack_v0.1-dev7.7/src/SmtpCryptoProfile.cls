/* Trusted service startup. Install the existing in-process Crypto provider,
 * prove SHA-256/SipHash-128 and reject startup if accelerated execution is
 * unavailable. Do this before constructing security/dispatch objects. */
::class SmtpCryptoProfile public
::method install class
  use strict arg broker=.nil
  installed=.CryptoForeignRuntimeInstaller~install(,broker)
  self~requireAcceleration
  return installed
::method requireAcceleration class
  req=.directory~new
  req["data_hex"]=.RuntimeImplementationSwitch~exactBytes("abc")
  self~knownAnswer("crypto.sha256.digest/1",req,"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
  req=.directory~new
  req["data_hex"]=.RuntimeImplementationSwitch~exactBytes("00"x)
  req["key_hex"]="000102030405060708090a0b0c0d0e0f"
  self~knownAnswer("crypto.siphash128.mac/1",req,"da87c1d86b99af44347659119b22fc45")
  return .true
::method knownAnswer class private
  use strict arg operation,request,expected
  contract=.RuntimeOperationContract~new(operation,"PURE","NONE")
  attempt=.RuntimeImplementationSwitch~invoke(contract,request)
  if \attempt~handled then raise syntax 88.900 array("Required native Crypto unavailable: "||operation)
  if attempt~evidence~providerId<>"foreign.openssl.crypto" then raise syntax 88.900 array("Unapproved Crypto provider")
  if attempt~value~string~lower<>expected then raise syntax 88.900 array("Native Crypto known-answer failure")
  return .true
::requires "CryptoForeignRuntimeProvider.cls"
