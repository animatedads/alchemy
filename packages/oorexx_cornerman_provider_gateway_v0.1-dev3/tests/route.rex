/* Qualification fixtures; no real service call or real key. */
catalogue = .CmProviderCatalogue~new("providers.psv")
router = .CmProviderRouter~new(catalogue)
q = request()
a = profile("a","anthropic","REASON","anthropic")
b = profile("b","azure-speech","TRANSCRIBE","azure-speech")
call check "R01", router~plan(q,.array~of(a,b))~ROUTE == "b"
b~PROCESS_ZONE = "UNKNOWN"
call check "R02", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:PROCESS_ZONE"
b = profile("b","azure-speech","TRANSCRIBE","azure-speech")
b~STORAGE_ZONE = "US"
call check "R03", router~plan(q,.array~of(b))~CODE == "NO_ELIGIBLE_ROUTE"
b~STORAGE_ZONE = "UKEU"; b~FALLBACK_ZONE = "US"
call check "R04", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:FALLBACK_ZONE"
b~FALLBACK_ZONE = "NONE"; b~CREDENTIAL_VERIFIED = 0
call check "R05", router~plan(q,.array~of(b))~REJECTED["b"] == "CREDENTIAL"
b~CREDENTIAL_VERIFIED = 1; b~ADAPTER_QUALIFIED = 0
call check "R06", router~plan(q,.array~of(b))~REJECTED["b"] == "ADAPTER"
b~ADAPTER_QUALIFIED = 1; b~COST = 101
call check "R07", router~plan(q,.array~of(b))~REJECTED["b"] == "COST"
call check "R08", router~plan(q,.array~new)~CODE == "NO_ELIGIBLE_ROUTE"
q~MODE = "SECOND_OPINION"; q~OPERATION = "REASON"; q~CALLER_FAMILY = "anthropic"
call check "R09", router~plan(q,.array~of(a))~CODE == "GATE_NOT_MET"
q~HOLD_VERDICT = "ESCALATE"
c = profile("c","openai-models","REASON","openai")
call check "R10", router~plan(q,.array~of(a,c))~ROUTE == "c"
d = profile("d","aws-bedrock","REASON","anthropic")
call check "R11", router~plan(q,.array~of(d))~REJECTED["d"] == "FAMILY"
c~TENANT = "other"
r = router~plan(q,.array~of(c))
call check "R12", r~CODE == "NO_ELIGIBLE_ROUTE" & r~REJECTED~items == 0
q = request(); q~ZONE = "UNKNOWN"; q~NODE_ZONE = "US"
call check "R13", router~plan(q,.array~of(b))~REQUIRED_ZONE == "UKEU"
q = request(); b = profile("b","azure-speech","TRANSCRIBE","azure-speech")
q~FEATURES = "DIARIZATION TIMESTAMPS"
call check "R14", router~plan(q,.array~of(b))~REJECTED["b"] == "FEATURE"
b~FEATURES = q~FEATURES; q~INPUT_BYTES = 101
call check "R15", router~plan(q,.array~of(b))~REJECTED["b"] == "INPUT_BOUND"
q = request(); d = profile("d","deepgram","TRANSCRIBE","deepgram")
b = profile("b","azure-speech","TRANSCRIBE","azure-speech")
d~QUALITY = 990; d~COST = 99
call check "R16a", router~plan(q,.array~of(b,d))~ROUTE == "d"
d~QUALITY = b~QUALITY; d~COST = 1
call check "R16b", router~plan(q,.array~of(b,d))~ROUTE == "d"
d~COST = b~COST; d~LATENCY = 1
call check "R16c", router~plan(q,.array~of(b,d))~ROUTE == "d"
d~LATENCY = b~LATENCY
call check "R16", router~plan(q,.array~of(d,b))~ROUTE == "b"
b~SAMPLES = 0
call check "R17", router~plan(q,.array~of(b))~REJECTED["b"] == "GRADE"
b~SAMPLES = 40; b~EVIDENCE_CURRENT = 0
call check "R18", router~plan(q,.array~of(b))~REJECTED["b"] == "DEPLOYMENT"
q~POLICY_ALLOWED = 0
call check "R19", router~plan(q,.array~of(b))~CODE == "POLICY_FORBIDDEN"
q = request(); b = profile("b","azure-speech","TRANSCRIBE","azure-speech")
r = router~plan(q,.array~of(b))
call check "R20", r~AUTHORIZATION == "USER_CONFIRMATION_REQUIRED" & r~CODE == "PROPOSED"
b~SERVICE = "fake"
call check "R21", router~plan(q,.array~of(b))~REJECTED["b"] == "CATALOGUE"
b~SERVICE = "anthropic"
call check "R22", router~plan(q,.array~of(b))~REJECTED["b"] == "CATALOGUE"
b = profile("b","azure-speech","TRANSCRIBE","azure-speech"); b~LATENCY = .nil
call check "R23", router~plan(q,.array~of(b))~REJECTED["b"] == "ESTIMATE"
b~LATENCY = 10; b~RESULT_ZONE = "US"
call check "R24", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:RESULT_ZONE"
b~RESULT_ZONE = "UKEU"; b~INDEPENDENT = 0
call check "R25", router~plan(q,.array~of(b))~REJECTED["b"] == "GRADE"
q~ZONE = "US"
call check "R26", router~plan(q,.array~of(b))~REQUIRED_ZONE == "US"
q = request(); b = profile("b","azure-speech","TRANSCRIBE","azure-speech"); b~PROCESS_ZONE = "NONE"
call check "R27", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:PROCESS_ZONE"
b~PROCESS_ZONE = "UKEU"; q~ALLOWED_SERVICES = "deepgram"
call check "R28", router~plan(q,.array~of(b))~REJECTED["b"] == "POLICY"
q = request(); q~PREFERRED_SERVICE = "azure-speech"; b~PROCESS_ZONE = "US"
call check "R29", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:PROCESS_ZONE"
b~PROCESS_ZONE = "UKEU"; q~FEATURES = "DIARIZATION"
call check "R30", router~plan(q,.array~of(b))~REJECTED["b"] == "FEATURE"
q = request(); b = profile("b","azure-speech","TRANSCRIBE","azure-speech"); b~CONTROL_ZONE = "US"
call check "R31", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:CONTROL_ZONE"
b~CONTROL_ZONE = "NONE"; b~BACKUP_ZONE = "US"
call check "R32", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:BACKUP_ZONE"
b~BACKUP_ZONE = "NONE"; b~SUPPORT_ZONE = "US"
call check "R33", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:SUPPORT_ZONE"
q~MODE = "SECOND_OPINION"; q~OPERATION = "REASON"; q~HOLD_VERDICT = "BUDGET"
a = profile("a","anthropic","REASON","ANTHROPIC")
call check "R34", router~plan(q,.array~of(a))~REJECTED["a"] == "FAMILY"
q = request(); q~ZONE = "CANNOT TELL"; q~NODE_ZONE = "US"
call check "R35", router~plan(q,.array~of(b))~REQUIRED_ZONE == "UKEU"
q = request(); b = profile("b","azure-speech","TRANSCRIBE","azure-speech"); b~TRANSIT_ZONE = .nil
call check "R36", router~plan(q,.array~of(b))~REJECTED["b"] == "ZONE:TRANSIT_ZONE"
q = request(); dep = profile("b","azure-speech","TRANSCRIBE","azure-speech")
dep~ACCOUNT_ID = "account-1"; dep~REVISION = "v1"
acct = .directory~new
acct~TENANT = dep~TENANT; acct~ACCOUNT_ID = dep~ACCOUNT_ID; acct~SERVICE = dep~SERVICE
acct~ACTIVE = 1; acct~CREDENTIAL_VERIFIED = 1; acct~KEY = "fixture-not-a-real-key"
ev = dep~copy
quote = dep~copy; quote~CURRENT = 1
assembler = .CmProviderProfileAssembler~new
p = assembler~assemble(acct,dep,ev,quote)
call check "R37", router~plan(q,.array~of(p))~ROUTE == "b" & p~KEY == .nil & p~ACCOUNT_ID == .nil
acct~TENANT = "other"
call check "R38", assembler~assemble(acct,dep,ev,quote) == .nil
acct~TENANT = dep~TENANT; ev~REVISION = "v0"
call check "R39", assembler~assemble(acct,dep,ev,quote) == .nil
ev~REVISION = dep~REVISION; quote~ACCOUNT_ID = "account-2"
call check "R40", assembler~assemble(acct,dep,ev,quote) == .nil
quote~ACCOUNT_ID = dep~ACCOUNT_ID; acct~CREDENTIAL_VERIFIED = 0
call check "R41", assembler~assemble(acct,dep,ev,quote) == .nil
acct~CREDENTIAL_VERIFIED = 1; ev~OPERATION = "REASON"
call check "R42", assembler~assemble(acct,dep,ev,quote) == .nil
say "PASS 45 assertions;" catalogue~size "discovery services"
exit 0
check:
  use arg id, result
  if \result then do
    say "FAIL" id
    exit 1
  end
  say "PASS" id
  return
request:
  q = .directory~new
  q~TENANT = "tenant"
  q~POLICY_ALLOWED = 1
  q~ZONE = "UKEU"
  q~NODE_ZONE = "UKEU"
  q~MODE = "SERVICE"
  q~OPERATION = "TRANSCRIBE"
  q~CALLER_FAMILY = "anthropic"
  q~HOLD_VERDICT = "CONTINUE"
  q~INPUT_BYTES = 20
  q~MAX_COST = 100
  q~MAX_LATENCY = 100
  q~MIN_GRADE = 700
  q~FEATURES = ""
  q~PREFERRED_SERVICE = ""
  q~ALLOWED_SERVICES = "anthropic azure-speech deepgram openai-models aws-bedrock"
  return q
profile:
  use arg id, service, op, family
  p = .directory~new
  p~ID = id; p~SERVICE = service; p~OPERATION = op; p~FAMILY = family
  p~TENANT = "tenant"; p~ACTIVE = 1; p~CREDENTIAL_VERIFIED = 1
  p~ADAPTER_QUALIFIED = 1; p~DEPLOYMENT_VERIFIED = 1; p~EVIDENCE_CURRENT = 1
  p~EGRESS_ZONE = "UKEU"; p~PROCESS_ZONE = "UKEU"; p~RESULT_ZONE = "UKEU"
  p~TRANSIT_ZONE = "UKEU"; p~CONTROL_ZONE = "NONE"; p~BACKUP_ZONE = "NONE"; p~SUPPORT_ZONE = "NONE"
  p~STORAGE_ZONE = "UKEU"; p~LOG_ZONE = "NONE"; p~FALLBACK_ZONE = "NONE"; p~SUBPROCESSOR_ZONE = "NONE"
  p~MAX_INPUT_BYTES = 100; p~COST = 20; p~PER_CALL_CAP = 100; p~REMAINING_DAILY_CAP = 100
  p~LATENCY = 20; p~QUALITY = 900; p~SAMPLES = 40; p~INDEPENDENT = 1; p~EVIDENCE = "independent fixture evidence"
  p~FEATURES = ""
  return p
::requires "CornermanProviderRouting.cls"
