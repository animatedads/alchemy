/* A private temporary data root is mandatory; no production services contacted. */
if value("NOTNOTES_DATA_ROOT",,"ENVIRONMENT") == "" then exit 9
program = directory() || "/rexx/WireWindowsBootstrap.rex"
call (program) "WIRE.SYSTEM", "Snapshot", "", "", "0"
reply = result
call check pos("WIRE_REVISION|0",reply) == 1, "initial revision"
call check pos("WIRE_STATE|messageList|itemCount|0",reply) > 0, "no fabricated rows"
initial = reply
call (program) "qualifyButton", "Click", "wrong", "get me a report on my TPS reports", "0"
call check result == "WIRE_INTENTION_REJECTED", "wrong detail rejected"
call (program) "messageList", "RangeRequested", "range", "0,100", "0"
call check result == "WIRE_RANGE_REJECTED", "no synthetic collection"
call (program) "WIRE.SYSTEM", "Snapshot", "", "", "0"
call check result == initial, "rejected messages do not mutate resident model"
call (program) "qualifyButton", "Click", "text", "get me a report on my TPS reports", "0"
reply = result
call check pos("WIRE_REVISION|1",reply) == 1 & pos("CURRENT NOTNOTES INSTRUMENTATION",reply) > 0, "real local instrumentation"
call (program) "qualifyButton", "Click", "text", "get me a report on my TPS reports", "0"
reply = result
call check reply == "WIRE_ACTION_REJECTED", "stale action"
call (program) "WIRE.SYSTEM", "Snapshot", "", "", "1"
reply = result
call check pos("WIRE_REVISION|1",reply) == 1 & pos("CURRENT NOTNOTES INSTRUMENTATION",reply) > 0, "resident resync"
current = reply
call (program) "WIRE.SYSTEM", "Snapshot", "", "", "1"
call check result == current, "repeat snapshot is byte-identical"
say "PASS live local NotNotes snapshot, TPS intention, stale rejection, wrong detail, no synthetic range, repeat resync"
exit 0
check:
  use strict arg ok, label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  return
