/* Trusted startup preflight. Uses the accepted shared Crypto implementation
 * and Foreign Runtime target; does not substitute a SIP permission signer. */
::class SipEstateCryptoInstaller public
::method install class
  installed = .CryptoForeignRuntimeInstaller~install
  broker = installed["broker"]
  digest = .SHA256~new("abc")~digest
  if digest \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then signal failure
  if \self~completed(broker,"crypto.sha256.digest/1") then signal failure
  mac = .HMACSHA512~digest(copies("0b",20),"Hi There")
  if mac \== "87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854" then signal failure
  if \self~completed(broker,"crypto.hmac.sha512.digest/1") then signal failure
  return installed
failure:
  raise syntax 88.900 array("Estate SHA-256/HMAC-SHA-512 native provider preflight failed")
::method completed class private
  use strict arg broker,operation
  evidence = broker~lastEvidence
  if evidence == .nil then return .false
  return evidence~operationId == operation & evidence~providerId == "foreign.openssl.crypto" & evidence~outcomeCode == "COMPLETED"

::requires "CryptoForeignRuntimeProvider.cls"
::requires "crypto.cls"
