/* Exact compatibility, in-process provider proof, fallback, tampering and activities. */
key = "000102030405060708090a0b0c0d0e0f"
otherKey = "ffeeddccbbaa99887766554433221100"
.CryptoLibraryBuild~referenceSwitch = .nil
m = .SipHash128~new("vector", key)
m2 = .SipHash128~new("other", otherKey)
messages = .array~new
expected = .array~new
expected2 = .array~new
payload = ""
do i = 0 to 63
  messages~append(payload)
  payload ||= d2c(i)
end
/* Length byte wrap, arbitrary octets, high-bit values and embedded NUL. */
do n over .array~of(127,128,255,256,257,511,1024,4096)
  messages~append(("ff006180"x~copies(n%4+1))~left(n))
end
do msg over messages
  expected~append(m~mac(msg))
  expected2~append(m2~mac(msg))
end
call eq "a3817f04ba25a8e66df67214c7550293",expected[1],"published vector len0"
call eq "da87c1d86b99af44347659119b22fc45",expected[2],"published vector len1"
call eq "8177228da4a45dc7fca38bdef60affe4",expected[3],"published vector len2"
call eq "9c70b60c5267a94e5f33b6b02985ed51",expected[4],"published vector len3"
ring = .CryptoMacKeyRing~new
ring~addKey("k1",key)
ring~addKey("k2",otherKey)
msg = "signed|tenant=T1|user=alice" || "00ff"x
oldProof = ring~sign(msg)

broker = .RuntimeImplementationBroker~new
wasm = value("CRYPTO_WASM",,"ENVIRONMENT"); loader = value("CRYPTO_WASM_LOADER",,"ENVIRONMENT")
if wasm == "" then raise syntax 88.900 array("set CRYPTO_WASM and CRYPTO_WASM_LOADER")
installed = .CryptoWasmRuntimeInstaller~install(wasm, loader, broker)
do i = 1 to messages~items
  call eq expected[i],m~mac(messages[i]),"exact bytes key1 length" messages[i]~length
  call foreignEvidence broker
  call eq expected2[i],m2~mac(messages[i]),"exact bytes key2 length" messages[i]~length
  call foreignEvidence broker
end
say "PASS" messages~items*2 "native/Foreign exact comparisons"
call eq .true,ring~verify(msg,oldProof),"pre-upgrade proof verifies under acceleration"
ring~activate("k2")
p2 = ring~sign(msg)
call eq "k2",p2~keyId,"rotate key"
call eq .true,ring~verify(msg,p2),"new proof verifies"
call eq .true,ring~verify(msg,oldProof),"old key still verifies"
call eq .false,ring~verify(msg||"!",p2),"tampered message denied"
call eq .false,ring~verify(msg,.CryptoMacProof~new(p2~algorithm,p2~keyId,"00"~copies(16))),"tampered proof denied"
call foreignEvidence broker
/* Invalid provider inputs must be rejected before native invocation. */
req = .directory~new
req["key_hex"] = "00"
req["data_hex"] = "hex:00"
contract = .RuntimeOperationContract~new("crypto.siphash128.mac/1","PURE")
bad = installed["target"]~runtimeImplementationInvoke("crypto.siphash128.mac/1",req,contract)
call eq "REJECTED_BEFORE_EXECUTION",bad~code,"short key refused"
req["key_hex"] = key
req["data_hex"] = "hex:0z"
bad = installed["target"]~runtimeImplementationInvoke("crypto.siphash128.mac/1",req,contract)
call eq "REJECTED_BEFORE_EXECUTION",bad~code,"malformed exact bytes refused"
req["data_hex"] = "hex:0061ff"
good = installed["target"]~runtimeImplementationInvoke("crypto.siphash128.mac/1",req,contract)
call eq .true,good~completed,"tagged bytes accepted"
/* Concurrent calls, same shared provider, activities each own authenticators. */
jobs = .array~new
do i = 1 to 8
  worker = .SipHashWorker~new(key,messages,expected)
  jobs~append(worker~start("run"))
end
do job over jobs
  call eq .true,job~result,"shared provider activity"
end
call foreignEvidence broker
say "PASS 8 activities x 50 MACs"
installed["target"]~close

/* Broken native provider gives the existing standard implementation. */
broker = .RuntimeImplementationBroker~new
/* WASM equivalent of the missing bridge: an API object without the module */
installed = .CryptoWasmRuntimeInstaller~install(wasm, loader, broker, , , .js~newObject(.Directory~new))
call eq expected[4],m~mac(messages[4]),"provider unavailable fallback"
call eq .true,broker~lastEvidence~fallbackAllowed,"fallback allowed"
if broker~lastEvidence~outcomeCode == "COMPLETED" then raise syntax 88.900 array("false provider completion")
installed["target"]~close

/* Wrong-length completed provider output must never be accepted. */
broker = .RuntimeImplementationBroker~new
badProvider = .RuntimeObjectImplementationProvider~new("bad.siphash",.BadSipHashTarget~new)
broker~register("crypto.siphash128.mac/1",.RuntimeImplementationReference~new(badProvider))
.RuntimeImplementationSwitch~installBroker(broker)
.CryptoLibraryBuild~referenceSwitch = .RuntimeImplementationSwitch
call eq expected[4],m~mac(messages[4]),"invalid provider tag fallback"
call eq "RESULT_VALIDATION_FAILED",broker~lastEvidence~outcomeCode,"invalid tag evidence"

.CryptoLibraryBuild~referenceSwitch = .nil
.RuntimeImplementationSwitch~reset
call eq .true,ring~verify(msg,p2),"foreign proof verifies in ooRexx after resetting"
call eq .true,ring~verify(msg,oldProof),"pre-upgrade proof still verifies"
say "PASS SipHash-2-4-128 exact compatibility, authorization proof, fallback and concurrency"
exit 0

eq: procedure
  use strict arg wanted,actual,label
  if wanted \== actual then raise syntax 88.900 array("FAIL" label "expected="wanted "actual="actual)
  return
foreignEvidence: procedure
  use strict arg broker
  e = broker~lastEvidence
  call eq "wasm.openssl.crypto",e~providerId,"provider"
  call eq "COMPLETED",e~outcomeCode,"provider completion"
  call eq "crypto.siphash128.mac/1",e~operationId,"operation"
  return

::class SipHashWorker
::method init
  expose key messages expected
  use strict arg key,messages,expected
::method run
  expose key messages expected
  mac = .SipHash128~new("worker",key)
  do i = 1 to 50
    index = i // messages~items + 1
    if mac~mac(messages[index]) \== expected[index] then return .false
  end
  return .true

::class BadSipHashTarget
::method runtimeImplementationInvoke
  use strict arg operation,request,contract
  return .RuntimeProviderResult~success("f"~copies(16),"bad.siphash","invalid-tag")

::requires "CryptoWasmRuntimeProvider.cls"
