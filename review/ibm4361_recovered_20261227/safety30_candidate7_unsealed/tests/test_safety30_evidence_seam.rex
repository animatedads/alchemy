numeric digits 30
cap=.Safety30Capture~new
m=.IBM4361Machine~new(65536)
m~powerOn
m~setEvidenceSink(cap)
cc=m~channels~testIO(x2d("001F"),m~storage)
call assertEq 3,cc,"unattached TIO CC"
call assertEq 1,cap~countType("s370.io.attempt"),"one control-I/O event"
e=cap~last
call assertEq "s370.evidence/1",e["schema"],"evidence schema"
call assertEq "0x001F",e["ioAddressHex"],"canonical I/O address"
call assertEq 3,e["conditionCode"],"evidence CC"
call assertEq 0,e["instructionCount"],"machine context IC"
con=.IBM3215Device~new(x2d("001F"))
m~attachDevice(con)
m~storage~storeHex(x2d("48"),"00000100")
m~storage~storeHex(x2d("100"),"0A00020000000008")
cc=m~channels~startIO(x2d("001F"),m~storage)
call assertEq 0,cc,"3215 SIO starts"
p=m~channels~stepProgram(x2d("001F"),m~storage)
call assertTrue p~active,"read remains active"
p=m~channels~stepProgram(x2d("001F"),m~storage)
call assertEq 1,cap~countType("s370.console.read_request"),"pending read event de-duplicated"
m~operator3215InputHex("C1C2")
call assertEq 1,cap~countType("s370.console.operator_input"),"operator input event"
p=m~channels~stepProgram(x2d("001F"),m~storage)
call assertTrue p~completed,"queued input completes channel program"
call assertEq "C1C2",m~storage~fetchHex(x2d("200"),2),"input reaches guest storage through CCW"
call assertTrue cap~countType("s370.io.complete")>=1,"completion evidence emitted"
before=cap~count
m~setEvidenceSink(.nil)
cc=m~channels~testIO(x2d("1234"),m~storage)
call assertEq 3,cc,"disabled evidence TIO CC"
call assertEq before,cap~count,"disabled evidence emits nothing"
say "PASS test_safety30_evidence_seam"
exit 0
assertEq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say "FAIL" label "expected="expected "actual="actual; exit 1; end
return
assertTrue: procedure
  use arg value,label
  if \value then do; say "FAIL" label; exit 1; end
return
::class Safety30Capture
::method init
  expose events
  events=.array~new
::method recordEvent
  expose events
  use strict arg event
  events~append(event)
  return .true
::method count
  expose events
  return events~items
::method last
  expose events
  return events[events~items]
::method countType
  expose events
  use strict arg wanted
  n=0
  do e over events
    if e["eventType"]=wanted then n=n+1
  end
  return n
::requires "IBM4361.cls"
