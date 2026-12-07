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
guard = .ImapNativeCryptoSwitch~install(tracking)
if tracking~failed \== 0 | tracking~completed \== 10 then do
  say "FAIL native provider startup proof" tracking~summary
  exit 1
end
say "PASS mandatory native SHA256 SHA512 SipHash128 HMACSHA512 Ed25519 RSA startup proofs"
say "STARTUP PROVIDER" tracking~summary
tracking~resetCounts
if bench == "benchmark" then call value "RF_BENCH","30","ENVIRONMENT"
r = .Routine~newFile(test)
x = r~call
say "PROVIDER" tracking~summary
if value("RF_NATIVE_OUTAGE",,"ENVIRONMENT") == "1" then do
  if tracking~failed == 0 then raise syntax 88.900 array("FAIL outage did not reach native broker")
  say "PASS native outage left fail-closed evidence"
  guard~target~close
  exit 0
end
if tracking~failed \== 0 | tracking~completed == 0 then do
  say "FAIL provider fallback or no native execution"
  exit 1
end
if tracking~siphashCalls == 0 then do
  say "FAIL IMAP secured dispatch did not use native SipHash"
  exit 1
end
guard~target~close
say "PASS actual native crypto execution without fallback"
exit 0
::requires "ImapNativeCrypto.cls"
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
