/* Does a call from another ooRexx thread (another worker in ooRexx/WASM)
 * really reach the WASM module, or fall back?  Each thread records the
 * provider and outcome of every call it makes.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5). */
wasm = value("CRYPTO_WASM",,"ENVIRONMENT"); loader = value("CRYPTO_WASM_LOADER",,"ENVIRONMENT")
/* expected answers from pure ooRexx, before any provider is installed */
.CryptoLibraryBuild~referenceSwitch = .nil
expected = .Directory~new
do n = 1 to 4
  do i = 1 to 20
    expected["thread" n "call" i] = .SHA256~new("thread" n "call" i)~digest
  end
end
installed = .CryptoWasmRuntimeInstaller~install(wasm, loader)
target = installed["target"]
jobs = .array~new
do i = 1 to 4
  jobs~append(.Probe~new(target, expected)~start("run", i))
end
bad = 0
do job over jobs
  r = job~result
  say r
  if r~word(3) \= "completed=20" then bad = bad + 1
end
if bad > 0 then do
  say "FAIL" bad "threads did not complete every call through the WASM provider"
  exit 1
end
say "PASS WASM provider answers from 4 other threads, 20 calls each"
exit 0

::class Probe
::method init
  expose target expected
  use strict arg target, expected
::method run
  expose target expected
  use strict arg n
  contract = .RuntimeOperationContract~new("crypto.sha256.digest/1", "PURE")
  ok = 0; providers = .set~new; detail = ""
  do i = 1 to 20
    req = .Directory~new; req["data_hex"] = .RuntimeExactBytes~new("thread" n "call" i)
    r = target~runtimeImplementationInvoke("crypto.sha256.digest/1", req, contract)
    if r~completed then if r~value == expected["thread" n "call" i] then ok = ok + 1
    if \r~completed then detail = r~code r~detail
    providers~put(r~providerId)
  end
  return "thread" n "completed="ok "providers="providers~makeArray~makeString("L", ",") detail

::requires "CryptoWasmRuntimeProvider.cls"
