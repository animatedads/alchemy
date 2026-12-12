/* Runtime qualification of the resident local ooRexx bridge, not Win32. */
program = directory() || "/rexx/WireWindowsBootstrap.rex"
call (program) "WIRE.SYSTEM", "Snapshot", "", "", "0"
reply = result
call check left(reply, 15) == "WIRE_REVISION|0", "initial revision"
call check pos("WIRE_STATE|messageList|itemCount|200000",reply) > 0, "authoritative count"
call (program) "messageList", "RangeRequested", "range", "199999,100", "0"
reply = result
call check pos("WIRE_RANGE|messageList|0|199999|1|200000",reply) == 1, "bounded tail window"
call check pos(c2x("mailbox:inbox:uidvalidity:1:uid:200000"), reply) > 0, "stable identity"
call (program) "messageList", "RangeRequested", "range", "0,101", "0"
reply = result
call check reply == "WIRE_RANGE_REJECTED", "oversize"
call (program) "qualifyButton", "Click", "", "", "0"
reply = result
call check pos("WIRE_REVISION|1",reply) == 1 & pos("semantic activation 1",reply) > 0, "semantic dispatch"
call (program) "qualifyButton", "Click", "", "", "0"
reply = result
call check reply == "WIRE_ACTION_REJECTED", "stale action"
call (program) "messageList", "SelectionChanged", "identity", "mailbox:inbox:uidvalidity:1:uid:200000", "1"
reply = result
call check pos("WIRE_REVISION|2",reply) == 1 & pos("Selected mailbox:inbox:uidvalidity:1:uid:200000",reply) > 0, "stable selection"
call (program) "WIRE.SYSTEM", "Snapshot", "", "", "2"
reply = result
call check pos("WIRE_REVISION|2",reply) == 1 & pos("Selected mailbox:",reply) > 0, "resident resync"
say "PASS live ooRexx standalone snapshot, ranges, semantic action, stale rejection, stable selection, resync"
exit 0
check:
  use strict arg ok, label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  return
