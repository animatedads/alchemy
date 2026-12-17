b=.PCBBoard~new('B',40,30)
f=.PCBFootprintDefinition~new('F')
f~addPad(.PCBPadDefinition~new('1','P',2,0))
p=.PCBPlacement~new(.nil,f,10,10)
b~addPlacement(p)
call check b~movePlacement(p,20,15,90)==p
call check p~transformedPad('1')['X_MM']=20
call check p~transformedPad('1')['Y_MM']=17
call refused b,p,39,15,0
call check p~xMm=20 & p~yMm=15 & p~rotationDeg=90
call refused b,p,10,10,45
call refused b,.PCBPlacement~new(.nil,f),1,1,0
e=.PCBNetEndpoint~new(.nil,.nil,p,'1')
b~route(.nil,e,e)
call refused b,p,12,12,0
call check p~xMm=20
say 'PASS guarded placement move (9 checks)'
exit 0
check: procedure
 use arg ok
 if \ok then exit 1
 return
refused: procedure
 use arg b,p,x,y,r
 signal on syntax name caught
 b~movePlacement(p,x,y,r)
 exit 1
caught:
 return
::requires 'PCBPlanner.cls'
