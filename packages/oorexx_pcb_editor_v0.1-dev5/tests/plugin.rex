b=.PCBBoard~new("Test",40,30)
f=.PCBFootprintDefinition~new("F")
f~addPad(.PCBPadDefinition~new("1","P",2,0))
p=.PCBPlacement~new(.nil,f,10,10)
b~addPlacement(p)
.local["PCB.BOARD"]=b
plugin=.PCBPlugin~new
call check plugin~views[1][1]=="pcb"
v=plugin~openView("pcb",.nil)
call check v~rows~items=1
call check v~rows[1][3]=10
call check v~act("preview",1,"20 15 90")~pos("Preview")=1
call check p~xMm=10
call check v~act("apply",1,"")~pos("Placement moved")=1
call check p~xMm=20 & p~yMm=15 & p~rotationDeg=90
call check v~dirty
call check v~act("undo",1,"")=="Move undone"
call check p~xMm=10 & p~yMm=10 & p~rotationDeg=0
call check v~act("preview",1,"99 15 0")~pos("Preview")=1
call check v~act("apply",1,"")~pos("Move refused")=1
call check p~xMm=10
call check v~act("preview",1,"12 12 0")~pos("Preview")=1
b~movePlacement(p,11,11,0)
call check v~act("apply",1,"")~pos("changed")>0
call check p~xMm=11
call check v~act("back",1,"")=="B.CU"
say "PASS Studio plugin view (16 checks)"
exit 0
check: procedure
 use arg ok
 if \ok then do; say "CHECK FAILED"; exit 1; end
 return
::requires "PCBPlugin.cls"
