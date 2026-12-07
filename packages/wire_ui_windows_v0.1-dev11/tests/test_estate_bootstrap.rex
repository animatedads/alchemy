/* One resident interpreter: explicit estate mode, no native toolkit or login. */
program=directory()||"/rexx/WireWindowsEstateBootstrap.rex"
call (program) "WIRE.SYSTEM","Definition","","","0"
reply=result
call check pos("inspect|BUTTON|workspace|",reply)>0,"server materialisation"
call (program) "WIRE.SYSTEM","Snapshot","","","0"
reply=result
parse var reply "WIRE_REVISION|" rev "0a"x .
call check datatype(rev,"W") & pos("No command submitted",reply)>0,"initial snapshot"
call (program) "inspect","Click","","",rev
reply=result
next=rev+1
call check pos("WIRE_REVISION|"next,reply)==1 & pos("Server accepted workspace revision",reply)>0,"server action"
call (program) "inspect","Click","","",rev
reply=result
call check reply=="WIRE_ACTION_REJECTED","stale action"
call (program) "WIRE.SYSTEM","Snapshot","","",next
reply=result
call check pos("WIRE_REVISION|"next,reply)==1 & pos("Server accepted workspace revision",reply)>0,"resident resnapshot"
say "PASS resident estate bootstrap: definition, snapshot, action, stale rejection, resnapshot"
exit 0
check:
  use strict arg ok,what
  if \ok then do; say "FAIL" what; exit 1; end
  return
