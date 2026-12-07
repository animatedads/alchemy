/* dev3: use the corrected default paths, qualify actual native execution.
 * Retain Claude's dev2 routine launcher, but prove completion and no fallback. */
parse arg test bench
test = test~strip
direct = .CryptoForeignRuntimeInstaller~defaultDirectBridge
compat = .CryptoForeignRuntimeInstaller~defaultCompatBridge
do bridge over .array~of(direct,compat)
  if \ .File~new(bridge)~exists | stream(bridge,"c","query exists") == "" then do
    say "FAIL default Crypto bridge not found:" bridge
    exit 1
  end
end
tracking = .ProviderEvidenceBroker~new
installed = .CryptoForeignRuntimeInstaller~install(,tracking)
if .SHA256~new("abc")~digest \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then exit 1
if .SipHash128~new("fixture","000102030405060708090a0b0c0d0e0f")~mac("00"x) \== "da87c1d86b99af44347659119b22fc45" then exit 1
if tracking~failed \== 0 | tracking~completed \== 2 then do
  say "FAIL native provider startup proof" tracking~summary
  exit 1
end
say "PASS Crypto v0.8.5 default bridge and native provider startup"
tracking~resetCounts
if bench == "benchmark" then call value "RF_BENCH","1","ENVIRONMENT"
else call value "RF_BENCH","0","ENVIRONMENT"
r = .Routine~newFile(test)
x = r~call
say "PROVIDER" tracking~summary
if tracking~failed \== 0 | tracking~completed == 0 then do
  say "FAIL provider fallback or no native execution"
  exit 1
end
if bench == "benchmark" & tracking~siphashCalls == 0 then do
  say "FAIL dispatch did not use native SipHash"
  exit 1
end
installed["target"]~close
say "PASS actual native crypto execution without fallback"
exit 0
::requires "CryptoForeignRuntimeProvider.cls"
::class ProviderEvidenceBroker subclass RuntimeImplementationBroker
::attribute failed get
::attribute completed get
::method init
  self~init:super
  self~resetCounts
::method resetCounts
  expose failed completed operations
  failed = 0
  completed = 0
  operations = .directory~new
::method recordEvidence
  expose failed completed operations
  use strict arg evidence
  if evidence~providerId == "foreign.openssl.crypto" & evidence~outcomeCode == "COMPLETED" then completed += 1
  else failed += 1
  key = evidence~operationId
  n = operations[key]
  if n == .nil then n = 0
  operations[key] = n+1
  return self~recordEvidence:super(evidence)
::method summary
  expose failed completed operations
  line = "completed="completed "failed="failed
  do key over operations~allIndexes
    line ||= " "key"="operations[key]
  end
  return line
::method siphashCalls
  expose operations
  n = operations["crypto.siphash128.mac/1"]
  if n == .nil then return 0
  return n
