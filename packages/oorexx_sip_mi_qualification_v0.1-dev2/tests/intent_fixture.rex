/* Local deterministic contract test, not a grid run. */
s=.SipIntentFixture~new
w=.WorldFixture~new
call check s~state=="NONE NONE","initial state"
call check s~effects("originate a")=="EXTERNAL","declare external effect"
call check s~effects("prepare a")=="NONE","prepare local only"
call check s~handle("prepare a",w)=="prepare a PREPARED","prepare"
snapshot=s~state
call check s~handle("originate a",w)=="originate a ORIGINATED" & w~count==1,"one mock effect"
/* Model restoring only the last committed state. The GRID, not this fixture,
   must suppress replay of the uncertain request id. */
s=.SipIntentFixture~new; s~state=snapshot
call check s~handle("status a",w)=="status a PREPARED","restore committed snapshot"
call check s~handle("quarantine a",w)=="quarantine a QUARANTINED","operator quarantine fixture"
call check s~handle("originate a",w)=="REFUSED a QUARANTINED" & w~count==1,"quarantined leg cannot redial"
call check s~handle("prepare b",w)=="prepare b PREPARED","independent leg"
call check s~handle("originate b",w)=="originate b ORIGINATED" & w~count==2,"independent effect"
call check s~handle("finish b",w)=="finish b FINISHED","local completion"
call check s~handle("status b",w)=="status b FINISHED" & s~state=="QUARANTINED FINISHED","state and status"
say "PASS SIP intent fixture 12 assertions"
exit 0
check: procedure
  use strict arg ok,label
  if \ok then raise syntax 88.900 array("FAIL" label)
  say "PASS" label
  return
::requires "SipIntentFixture.cls"
::class WorldFixture
::attribute count get
::method init
  expose count
  count=0
::method send
  expose count
  use strict arg name, value
  count+=1
