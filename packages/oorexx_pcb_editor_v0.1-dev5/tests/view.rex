b=.PCBBoard~new('demo',40,30)
f=.PCBFootprintDefinition~new('demo')
f~addPad(.PCBPadDefinition~new('1','P',2,0))
b~addPlacement(.PCBPlacement~new(.nil,f,10,10,90))
v=.PCBEditorView~new(b)
call check v~pads~items=1
p=v~pads[1]
call check p[1]=10 & p[2]=12
call check v~selectLayer('B.CU')
call check v~pads~items=0
call check \v~selectLayer('BAD')
call check v~layer='B.CU'
call check v~segments~items=0
call check v~selectLayer("F.CU")
t=v~viewport(420,320)
call check t[1]=10
call check v~renderLines(420,320)~items=6
call check v~renderLines(420,320)[5][1]=107
call check v~hitPad(110,130,420,320)[3]='1'
call check v~hitPad(0,0,420,320)==.nil
call check v~selectLayer('B.CU')
call check v~hitPad(110,130,420,320)==.nil
call check v~selectLayer('F.CU')
call check v~hitPad(110,130,420,320)[4]==b~placements[1]
b~addPlacement(.PCBPlacement~new(.nil,f,20,10,90))
call check v~hitPad(210,130,420,320)[4]==b~placements[2]
call check v~hitPad(210,130,420,320)[3]='1'
q=v~boardPoint(210,130,420,320)
call check q[1]=20 & q[2]=12
call check v~pads~items=2
say 'PASS live projection (21 checks)'
exit 0
check: procedure
 use arg ok
 if \ok then exit 1
 return
::requires 'PCBPlanner.cls'
::requires 'PCBEditorView.cls'
