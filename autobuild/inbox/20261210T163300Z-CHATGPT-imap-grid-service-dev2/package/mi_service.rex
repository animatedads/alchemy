/* Trusted fixture entrypoint, same processMode seam as accepted SMTP grid demo.
   No shell, no job-side failover, real GridQf and GridProxy control plane. */
parse arg name mu loc inc dir muPort .
dir=dir~strip("B","'")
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
provider="foreign.openssl.crypto"
qf=.GridQf~new(name,dir,value("GRID_PSK",,"ENVIRONMENT")); qf~site=loc
port=qf~listen(.array~of(mu))
if port<=0 then exit 2
pf=dir||"/"||name||"."||inc||".port"
call lineout pf||".tmp",port; call stream pf||".tmp","c","close"
call SysFileMove pf||".tmp",pf
proxy=.GridProxy~new(name,mu,qf,muPort,provider,value("GRID_SEAL",,"ENVIRONMENT"))
proxy~beater
work=value("IMAP_GRID_WORK",,"ENVIRONMENT")
root=value("IMAP_GRID_FIXTURE",,"ENVIRONMENT")
if loc~upper~left(2)<>"UK" then exit 2
config=work||"/"||name||".env"
s=.stream~new(config); s~open("read")
do while s~lines>0
  parse value s~linein with key "=" val
  if wordpos(key,"IMAP_IMAPS_TEST_PORT IMAP_TEST_CERT IMAP_TEST_KEY IMAP_TEST_READY IMAP_TEST_STORE IMAP_TEST_WRITABLE CLUSTER_BOOTSTRAP CLUSTER_PHASE CLUSTER_ARM CLUSTER_MARK")=0 then exit 2
  call value key,val,"ENVIRONMENT"
end
s~close
say "IMAPS_MI_ENTRY" name mu loc inc
r=.Routine~newFile(root||"/tests/cluster_fixture.rex")
code=r~call
say "PROVIDER" tracking~summary
if tracking~failed <> 0 | tracking~completed == 0 | tracking~siphashCalls == 0 then raise syntax 88.900 array("IMAP_MI_NATIVE_PROVIDER_EVIDENCE")
if code<>0 then exit code
say "PASS actual native crypto execution without fallback"
/* The GridProxy beater is resident and has no stop method in dev2.
   Never close or replace the provider beneath it; the owning host
   terminates the test MI after collecting the completed test evidence. */
do forever; call SysSleep 3600; end
::requires "GridEmulator.cls"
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
