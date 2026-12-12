/* dev3: use the corrected default paths, qualify actual native execution.
 * Retain Claude's dev2 routine launcher, but prove completion and no fallback. */
parse arg testId
testId = testId~strip
root = value("ALCHEMY_REPO_ROOT",,"ENVIRONMENT")
if root == "" then do
  say "FAIL accepted estate root missing"
  exit 1
end
select
  when testId == "roles" then test = root || "/packages/oorexx_access_roles_v0.1-dev3/tests/test_access_roles.rex"
  when testId == "auth" then test = root || "/packages/oorexx_rasenfalcon_auth_roles_v0.1-dev2/tests/test_roles.rex"
  when testId == "wire-ldap" then test = root || "/packages/oorexx_rasenfalcon_auth_roles_v0.1-dev2/tests/test_wire_ldap.rex"
  when testId == "dispatch" then test = root || "/packages/alchemy_secured_dispatch_v0.1-dev6/tests/test_secured_dispatch.rex"
  when testId == "configuration" then test = root || "/packages/alchemy_secured_dispatch_v0.1-dev6/tests/test_application_authorization.rex"
  when testId == "zoning" then test = root || "/packages/alchemy_secured_dispatch_v0.1-dev6/tests/test_zonal_authorization.rex"
  when testId == "source" then test = root || "/packages/alchemy_secured_dispatch_v0.1-dev6/tests/test_source_admission.rex"
  otherwise exit 1
end
bench = ""
if \ .File~new(test)~isFile then exit 1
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
say "PASS Crypto v0.8.6 default bridge and native provider startup"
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
