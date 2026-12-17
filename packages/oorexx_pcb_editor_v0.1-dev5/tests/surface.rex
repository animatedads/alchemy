b=.PCBBoard~new("B",40,30)
f=.PCBFootprintDefinition~new("F")
f~addPad(.PCBPadDefinition~new("1","P",0,0))
p=.PCBPlacement~new(.nil,f,10,10)
b~addPlacement(p)
v=.PCBBoardSurface~new(b)
g=.TestGfx~new
v~paint(g,420,320)
call check g~count>0
v~mouseDown(110,110,"")
call check v~selected==p
v~mouseMove(130,140,"",.true)
call check p~xMm=10
v~paint(g,420,320)
v~mouseUp(130,140,"")
call check p~xMm=12 & p~yMm=13
v~mouseDown(130,140,"")
v~mouseMove(150,150,"",.true)
call check v~takeEscape
call check p~xMm=12 & p~yMm=13
say "PASS canvas control (6 checks)"
exit 0
check: procedure
 use arg ok
 if \ok then do; say "CHECK FAILED"; exit 1; end
 return
::requires "PCBBoardSurface.cls"
::class TestGfx
::attribute count
::method init
 self~count=0
::method rgb
 return 0
::method fill
::method line
 self~count=self~count+1
::method frame
 self~count=self~count+1
