/* RF IMAP worker bootstrap. Crypto owns algorithms and Foreign Runtime owns
 * native calls. This adapter makes the estate's optional fallback unsuitable
 * for a security-sensitive worker: every reference must complete natively.
 * Install once, before constructing any authority/keyring/hash object or
 * starting threads. Do not replace the worker's process-wide reference switch. */
::class ImapNativeCryptoSwitch public
::method install class
  use strict arg broker = .nil
  current = .CryptoLibraryBuild~referenceSwitch
  if current \== .nil then do
    if current~class == self then do
      current~checkActive
      if broker \== .nil & broker \== current~broker then raise syntax 88.900 array("IMAP_CRYPTO_WORKER_CONFLICT")
      return current
    end
    raise syntax 88.900 array("IMAP_CRYPTO_DEDICATED_WORKER_REQUIRED")
  end
  if .RuntimeImplementationSwitch~broker \== .nil then raise syntax 88.900 array("IMAP_CRYPTO_DEDICATED_WORKER_REQUIRED")
  if broker == .nil then broker = .RuntimeImplementationBroker~new
  installed = .CryptoForeignRuntimeInstaller~install(,broker)
  guard = self~new(broker,installed["target"])
  .CryptoLibraryBuild~referenceSwitch = guard
  guard~qualify
  return guard
::attribute broker get
::attribute target get
::attribute ready get
::method init
  expose broker target ready
  use strict arg broker,target
  ready = .false
::method requireActive class
  guard = .CryptoLibraryBuild~referenceSwitch
  if guard == .nil then raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_REQUIRED")
  if guard~class \== self then raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_REQUIRED")
  guard~checkActive
  return guard
::method checkCurrent
  expose broker
  if .CryptoLibraryBuild~referenceSwitch \== self then raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_REPLACED")
  if .RuntimeImplementationSwitch~broker \== broker then raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_BROKER_REPLACED")
::method checkActive
  expose ready
  self~checkCurrent
  if \ready then raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_NOT_READY")
::method qualify
  expose ready
  self~checkCurrent
  ready = .false
  if .SHA256~new("abc")~digest \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then signal failed
  if .SHA512~new("abc")~digest \== "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a"||"2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f" then signal failed
  if .SipHash128~new("fixture","000102030405060708090a0b0c0d0e0f")~mac("00"x) \== "da87c1d86b99af44347659119b22fc45" then signal failed
  mac = "87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cde"||"daa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854"
  if .HMACSHA512~digest("0b"~copies(20),"Hi There") \== mac then signal failed
  seed = "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60"
  pub = "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a"
  sig = "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555"||"fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b"
  if .Ed25519~keypair(seed)["public"] \== pub then signal failed
  if .Ed25519~sign("",seed) \== sig then signal failed
  if \ .Ed25519~verify("",sig,pub) | .Ed25519~verify("x",sig,pub) then signal failed
  /* Tiny public arithmetic vector, only to prove native dispatch; never a key
   * for real signing, and raw RSA is not a signature protocol. */
  if .RSA~sign(42,2753,3233) \== 3065 then signal failed
  if .RSA~verify(3065,17,3233) \== 42 then signal failed
  ready = .true
  return
failed:
  raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_SELF_TEST_FAILED")
::method exactBytes unguarded
  use strict arg bytes
  return .RuntimeImplementationSwitch~exactBytes(bytes)
::method invokePure unguarded
  expose broker
  use strict arg operationId,request,contractVersion="1"
  self~checkCurrent
  /* Pin the actual broker rather than rereading a mutable global mid-call. */
  contract = .RuntimeOperationContract~new(operationId,"PURE","SAFE","",contractVersion)
  attempt = broker~invoke(contract,request)
  if attempt == .nil then signal failed
  if \attempt~handled then signal failed
  evidence = attempt~evidence
  if evidence == .nil then signal failed
  if evidence~providerId \== "foreign.openssl.crypto" then signal failed
  if evidence~implementationId \== "openssl.libcrypto.hybrid.v2" then signal failed
  if evidence~operationId \== operationId | evidence~outcomeCode \== "COMPLETED" then signal failed
  return attempt
failed:
  raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_OPERATION_FAILED")
::method rejectPureCompleted unguarded
  use strict arg attempt,code="RESULT_VALIDATION_FAILED",detail="provider result failed consumer validation"
  self~checkCurrent
  /* Record only the fixed consumer validation reason; never request bytes. */
  .RuntimeImplementationSwitch~rejectPureCompleted(attempt,code,detail)
  raise syntax 88.900 array("IMAP_NATIVE_CRYPTO_RESULT_REJECTED")
::requires "CryptoForeignRuntimeProvider.cls"
