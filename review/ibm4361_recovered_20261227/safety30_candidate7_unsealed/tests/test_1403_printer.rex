numeric digits 30
s=.IBM370Storage~new(65536)
p=.IBM1403Device~new(x2d('001E'))
-- Write and space one line
s~storeHex(x2d('0100'),'C8C5D3D3D6')
r=p~executeCCW(.IBM370CCW0~new('0900010000000005'),s)
call assertEq 12,r~unitStatus,'write unit status'
call assertEq 1,p~outputRecordCount,'record count'
call assertEq 'C8C5D3D3D6',p~outputRecordHex(0),'record bytes'
call assertEq 2,p~carriageLine,'line advanced'
-- Sense ID
r=p~executeCCW(.IBM370CCW0~new('E400020000000007'),s)
call assertEq 'FF282101140301',s~fetchHex(x2d('0200'),7),'sense id'
-- State round trip
st=p~state
q=.IBM1403Device~new(x2d('001E')); q~restoreState(st)
call assertEq 1,q~outputRecordCount,'roundtrip records'
call assertEq 2,q~carriageLine,'roundtrip carriage'
say 'PASS test_1403_printer'
exit 0
assertEq: procedure
  parse arg expected,actual,label
  if expected\=actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM370Architecture.cls'
::requires 'IBM370IO.cls'
