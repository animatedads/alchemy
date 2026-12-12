/* Offline qualification: no terminal, transport or live guest access. */
source = .JobEvidenceFixture~new
composer = .MvsDiscoveryComposer~new
composer~addSource(.MvsDiscoverySource~new("MVS_ALCHEMY", source))
source~mode = "GATES_FIRST"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "SUCCESS", "gate-before-row must not disappear"
source~mode = "ROW_FIRST"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "SUCCESS", "row-before-gate equivalence"
source~mode = "CONFLICT"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "CONFLICT", "contradictory gate retained"
call assert s~factsBySource("MVS_ALCHEMY")~items == 8, "raw conflicting observations retained"
source~mode = "REVERSE_CONFLICT"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "CONFLICT", "reverse conflict also blocks success"
source~mode = "DUPLICATE"
s = composer~discover("ED209Z")
call assert s~jobs~items == 1, "identical duplicate row deduplicated"
call assert s~job("JOB00001")~outcome == "SUCCESS", "identical duplicate does not poison outcome"
source~mode = "ROW_CONFLICT"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "CONFLICT", "incompatible duplicate row blocks outcome"
source~mode = "UNKNOWN"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "INCOMPLETE", "explicit unknown gate cannot downgrade to legacy"
source~mode = "BAD_VALUE"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "CONFLICT", "invalid gate blocks outcome"
source~mode = "WRONG_TARGET"
s = composer~discover("ED209Z")
call assert s~jobs~items == 0, "wrong guest job evidence not projected"
call assert s~factsBySource("MVS_ALCHEMY")~items > 0, "wrong guest observations retained"
call assert s~admittedFacts~items == 1, "only projection diagnostic admitted for wrong guest"
source~mode = "WRONG_ROW_ID"
s = composer~discover("ED209Z")
call assert s~jobs~items == 0, "row ID must match subject"
source~mode = "RUNNING"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "UNKNOWN", "running legacy job not failure"
source~mode = "RC_CONFLICT"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "CONFLICT", "nonzero completion contradicts facility success"
source~mode = "MISSING_ACCEPT"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "INCOMPLETE", "acceptance is required"
source~mode = "FAILED"
s = composer~discover("ED209Z")
call assert s~job("JOB00001")~outcome == "FAILED", "completed failed facility retained"
say "PASS job evidence order/conflict/scope/legacy: 18 assertions"
exit 0
assert: procedure
  use arg ok, label
  if ok then return
  say "FAIL" label
  exit 1

::class JobEvidenceFixture public
::attribute mode
::method init
  self~mode = "GATES_FIRST"
::method discover
  use arg target
  mode = self~mode
  r = .MvsSourceResult~new("MVS_ALCHEMY")
  identity = target
  if mode == "WRONG_TARGET" then identity = "ED209ZZ"
  r~addFact(.MvsSourceFact~new("MVS_ALCHEMY", "SYSTEM", "NAME", identity, 100, "fixture:identity"))
  row = "JOB00001|CHECK|FRED|COMPILE|ENDED|CC 0000|2026-12-12T12:00:00|FRED.TEST"
  if mode == "RUNNING" then row = "JOB00001|CHECK|FRED|COMPILE|RUNNING|||FRED.TEST"
  if mode == "RC_CONFLICT" | mode == "FAILED" then row = "JOB00001|CHECK|FRED|COMPILE|ENDED|CC 0008|2026-12-12T12:00:00|FRED.TEST"
  subject = "JOB.JOB00001"
  if mode == "WRONG_ROW_ID" then subject = "JOB.JOB00002"
  rowFact = .MvsSourceFact~new("MVS_ALCHEMY", subject, "ROW", row, 100, "fixture:row")
  if mode \== "GATES_FIRST" then r~addFact(rowFact)
  if mode == "RUNNING" then return r
  if mode == "UNKNOWN" then do
    r~addFact(.MvsSourceFact~new("MVS_ALCHEMY", subject, "JES_ENDED", "UNKNOWN", 100, "fixture:unknown"))
    return r
  end
  if mode == "REVERSE_CONFLICT" then r~addFact(.MvsSourceFact~new("MVS_ALCHEMY", subject, "JES_ENDED", "FALSE", 100, "fixture:contradiction"))
  do predicate over .array~of("JES_ACCEPTED", "JES_STARTED", "JES_ENDED", "SPOOL_RETAINED", "FACILITY_PASS")
    if mode == "MISSING_ACCEPT" & predicate == "JES_ACCEPTED" then iterate
    v = "TRUE"
    if mode == "BAD_VALUE" & predicate == "SPOOL_RETAINED" then v = "MAYBE"
    if mode == "FAILED" & predicate == "FACILITY_PASS" then v = "FALSE"
    r~addFact(.MvsSourceFact~new("MVS_ALCHEMY", subject, predicate, v, 100, "fixture:gate"))
  end
  if mode == "GATES_FIRST" | mode == "DUPLICATE" then r~addFact(rowFact)
  if mode == "CONFLICT" then r~addFact(.MvsSourceFact~new("MVS_ALCHEMY", subject, "JES_ENDED", "FALSE", 100, "fixture:contradiction"))
  if mode == "ROW_CONFLICT" then r~addFact(.MvsSourceFact~new("MVS_ALCHEMY", subject, "ROW", "JOB00001|OTHER|FRED|COMPILE|ENDED|CC 0000|2026-12-12T12:00:00|FRED.TEST", 100, "fixture:contradictory row"))
  return r
::requires "MvsIntention.cls"
