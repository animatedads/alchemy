n=0
w=.FixtureWorld~new
s=.DiplomacyMiTasks~new
call eq s~handle('OPEN G1 T1 ALICE',w),'OPEN'
call eq s~handle('OPEN G1 T1 BOB',w),'EXISTS'
call eq s~handle('READ G1 T1 BOB',w),'DENIED'
call eq s~handle('SUBMIT G1 T1 BOB 4142',w),'DENIED'
call eq s~handle('READ G1 T1 ALICE',w),'OPEN|'
call eq s~handle('SUBMIT G1 T1 ALICE GG',w),'INVALID'
call eq s~handle('SUBMIT G1 T1 ALICE A',w),'INVALID'
call eq s~handle('SUBMIT G1 T1 ALICE 4142',w),'SUBMITTED'
call eq s~handle('READ G1 T1 ALICE',w),'SEALED|4142'
call eq s~handle('SUBMIT G1 T1 ALICE 4142',w),'SUBMITTED'
call eq s~handle('SUBMIT G1 T1 ALICE 4143',w),'CLOSED'
call eq s~state,2
call eq w~writes,2
r=.DiplomacyMiTasks~new
r~state=s~state
call eq r~handle('READ G1 T1 ALICE',w),'SEALED|4142'
call eq r~handle('OPEN G2 T1 BOB',w),'OPEN'
call eq r~handle('SUBMIT G2 T1 BOB',w),'SUBMITTED'
call eq r~handle('READ G2 T1 BOB',w),'SEALED|'
call eq r~handle('READ G1 T1 BOB',w),'DENIED'
call eq r~handle('OPEN ../G T1 ALICE',w),'DENIED'
call eq r~handle('OPEN G1 T2 ALICE unexpected',w),'DENIED'
call eq r~effects('SUBMIT G1 T1 ALICE 4142'),'NONE'
call eq r~state,4
call eq w~writes,4
say 'PASS' n 'resident task state assertions'
exit 0
eq:
  use strict arg actual,expected
  n+=1
  if actual\==expected then do
    say 'FAIL' n actual expected
    exit 1
  end
return
::class FixtureWorld
::attribute writes get
::method init
  expose docs writes
  docs=.table~new; writes=0
::method read
  expose docs
  use strict arg name
  if docs~hasIndex(name) then return docs[name]
  return ''
::method write
  expose docs writes
  use strict arg name,data
  docs[name]=data; writes+=1
::requires 'DiplomacyMiTasks.cls'
