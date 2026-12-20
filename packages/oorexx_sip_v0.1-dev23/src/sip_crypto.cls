/* Resident, explicit SIP cryptography selection. No remote or Rexx fallback.
 * The shared Crypto target handles SHA-256 and Ed25519; missing SIP primitives
 * are bound directly to standard OpenSSL 3 via the Foreign Runtime.
 */
::class SipCryptoAccelerator public
::attribute mode get

::method install class
  use strict arg mode, bridge = (self~defaultBridge)
  if .local~hasIndex("SIP.CRYPTO.PROVIDER") then raise syntax 88.900 array("SIP crypto already configured")
  provider = self~new(mode,bridge)
  provider~preflight
  .local["SIP.CRYPTO.PROVIDER"] = provider
  return provider

::method defaultBridge class
  parse source . . sourceFile
  return .File~new(sourceFile)~parentFile~parentFile~absolutePath || .File~separator || "native" || .File~separator || "sip_openssl.bridge.json"

::method init
  expose mode library target counts
  use strict arg mode, bridge
  if mode \== "foreign" & mode \== "crypto" then raise syntax 88.900 array("Invalid SIP crypto backend")
  library = .foreign~load(bridge)
  target = .CryptoForeignRuntimeTarget~new(.CryptoForeignRuntimeInstaller~defaultDirectBridge, .CryptoForeignRuntimeInstaller~defaultCompatBridge)
  counts = .directory~new

::method count
  expose counts
  use strict arg operation
  if \counts~hasIndex(operation) then return 0
  return counts[operation]

::method record private
  expose counts
  use strict arg operation
  counts[operation] = self~count(operation) + 1

::method preflight
  if self~hash("MD5","abc") \== "900150983cd24fb0d6963f7d28e17f72" then signal failure
  if self~hash("SHA-256","abc") \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then signal failure
  if self~hash("SHA-512-256","abc") \== "53048e2681941ef99b2e29b76b4c7dabe4c2d0c634fc6d46e0e2f13107e7af23" then signal failure
  if self~token~length \= 36 then signal failure
  if self~equal("abc","abc") \= 1 | self~equal("abc","abd") \= 0 then signal failure
  return
  failure:
  raise syntax 88.900 array("SIP crypto preflight failed")

::method shared private unguarded
  expose target
  use strict arg operation, request
  /* Per-call provider result, not process-global lastEvidence. Never invoke the
   * Crypto package's portable fallback or another Runtime Reference provider. */
  contract = .RuntimeOperationContract~new(operation,"PURE","NONE")
  answerValue = target~runtimeImplementationInvoke(operation,request,contract)
  if \answerValue~completed | answerValue~providerId \== "foreign.openssl.crypto" then raise syntax 88.900 array("SIP shared crypto failed")
  self~record(operation)
  return answerValue~value

::method hash unguarded
  expose mode library
  use strict arg algorithm,data
  select
    when algorithm == "MD5" then do; size=16; name="MD5"; end
    when algorithm == "SHA-256" then do
      if mode == "crypto" then do
        request=.directory~new
        request["data_hex"]=.RuntimeExactBytes~new(data)
        return self~shared("crypto.sha256.digest/1",request)
      end
      size=32; name="SHA256"
    end
    when algorithm == "SHA-512-256" then do; size=32; name="SHA512-256"; end
    otherwise raise syntax 88.900 array("Unsupported SIP digest")
  end
  lengthBox=.nil
  if algorithm == "SHA-256" then do
    out=.foreign~buffer(32)
    signal on syntax name failure
    if library~sha256(data,data~length,out) == 0 then signal failure
    answerValue=out~hex
    out~close
    self~record("foreign.SHA-256")
    return answerValue
  end
  out=.foreign~buffer(size)
  lengthBox=.nil
  signal on syntax name failure
  lengthBox=library~struct("SizeTBox")
  lengthBox~set("value",0)
  rc=library~digest(.nil,name,.nil,data,data~length,out,lengthBox)
  if rc \= 1 | lengthBox~get("value") \= size then signal failure
  answerValue=out~hex
  out~close; lengthBox~close
  self~record("foreign." || algorithm)
  return answerValue
  failure:
  out~close
  if lengthBox \== .nil then lengthBox~close
  raise syntax 88.900 array("SIP foreign digest failed")

::method token unguarded
  expose library
  out=.foreign~buffer(18)
  signal on syntax name failure
  if library~random(out,18) \= 1 then signal failure
  answerValue=out~hex
  out~close
  self~record("foreign.random")
  return answerValue
  failure:
  out~close
  raise syntax 88.900 array("SIP secure random failed")

::method equal unguarded
  expose library
  use strict arg a,b
  if a~length \= b~length then return 0
  answerValue=(library~equal(a,b,a~length) == 0)
  self~record("foreign.equal")
  return answerValue

/* Detached Ed25519 only. Deliberately not a SIP Identity/STIR signature or
 * an authorization decision. Both variants reuse the same estate-native
 * signing target rather than duplicating libcrypto key management. */
::method sign unguarded
  use strict arg data,privateHex
  request=.directory~new
  request["private_hex"]=privateHex
  request["message"]=.RuntimeExactBytes~new(data)
  signature=self~shared("crypto.ed25519.sign/1",request)
  if signature~length \= 128 | verify(signature,"0123456789abcdef") \= 0 then raise syntax 88.900 array("Invalid SIP detached signature")
  return signature

::method verifySignature unguarded
  use strict arg data,signature,publicHex
  request=.directory~new
  request["public_hex"]=publicHex
  request["signature_hex"]=signature
  request["message"]=.RuntimeExactBytes~new(data)
  answer=self~shared("crypto.ed25519.verify/1",request)
  if answer == "true" then return 1
  if answer == "false" then return 0
  raise syntax 88.900 array("Invalid SIP detached verification result")

::method close
  expose library target
  if .local["SIP.CRYPTO.PROVIDER"] == self then .local~remove("SIP.CRYPTO.PROVIDER")
  library~close
  target~close

::requires "CryptoForeignRuntimeProvider.cls"
