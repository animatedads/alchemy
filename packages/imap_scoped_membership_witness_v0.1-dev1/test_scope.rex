/* Local contract tests; test-only buffered world, no storage qualification. */
w=.FixtureWorld~new
a=.ImapScopedMembershipWorld~new(w,"ALICE-SIGNED")
u=.ImapScopedMembershipWorld~new(w,"ALICE-UNSIGNED")
b=.ImapScopedMembershipWorld~new(w,"BOB-SIGNED")
call check a~read("membership")=="","unprovisioned"
call check a~write("membership","stateA"),'write signed'
call check u~write("membership","stateU"),'write unsigned'
call check b~write("membership","stateB"),'write other recipient'
call check a~read("membership")=="stateA" & u~read("membership")=="stateU" & b~read("membership")=="stateB","independent scope reads"
call check w~objects~items==3,"three object keys"
call check a~write("membership","newA") & u~read("membership")=="stateU" & b~read("membership")=="stateB","no cross-scope mutation"
call check refused(a,"other",.false),"unrecognised object read"
call check refused(a,"other",.true),"unrecognised object write"
call check badScope(w,"../escape"),"scope traversal refused"
call check badScope(w,"A.B"),"ambiguous delimiter refused"
call check badScope(w,""),"empty scope refused"
w~objects["membership.ALICE-SIGNED"]=w~objects["membership.BOB-SIGNED"]
call check refused(a,"membership",.false),"wrong-scope stored bytes refused"
w~objects["membership.ALICE-SIGNED"]="IMAP-SCOPE/1 ALICE-SIGNED"||'0a'x
call check refused(a,"membership",.false),"empty bound payload refused"
say "PASS 14 scoped membership assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say "FAIL" label; exit 1; end
  say "PASS" label
  return
refused: procedure
  use strict arg obj,name,writing
  signal on syntax name denied
  if writing then ignore=obj~write(name,"x")
  else ignore=obj~read(name)
  return .false
denied:
  return .true
badScope: procedure
  use strict arg w,scope
  signal on syntax name denied
  ignore=.ImapScopedMembershipWorld~new(w,scope)
  return .false
denied:
  return .true
::requires "ImapScopedMembershipWorld.cls"
::class FixtureWorld
::attribute objects get
::method init
  expose objects
  objects=.table~new
::method read
  expose objects
  use strict arg name
  if \objects~hasIndex(name) then return ""
  return objects[name]
::method write
  expose objects
  use strict arg name,bytes
  objects[name]=bytes
  return .true
