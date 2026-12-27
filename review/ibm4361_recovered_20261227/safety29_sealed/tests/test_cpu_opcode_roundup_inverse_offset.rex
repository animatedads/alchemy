numeric digits 30
/* Safety28 Chapter-7 roundup: MVCIN and MVO. */

m=.IBM4361Machine~new(65536); m~cpu~loadIPLPSW('0000000000000100')
m~storage~storeHex(x2d('100'),'E80203000402'); m~storage~storeHex(x2d('400'),'A1B2C3'); m~cpu~psw~setConditionCode(2)
call eq 'OK',m~executor~step,'MVCIN status'; call eq 'C3B2A1',m~storage~fetchHex(x2d('300'),3),'MVCIN reverse'; call eq 2,m~cpu~psw~conditionCode,'MVCIN CC unchanged'

/* MVCIN source may wrap backwards through zero. */
w=.IBM4361Machine~new(16777216); w~cpu~loadIPLPSW('0000000000000100'); w~storage~storeHex(x2d('100'),'E80202000001'); w~storage~storeHex(x2d('FFFFFF'),'11'); w~storage~storeHex(0,'22'); w~storage~storeHex(1,'33')
call eq 'OK',w~executor~step,'MVCIN wrap status'; call eq '332211',w~storage~fetchHex(x2d('200'),3),'MVCIN wrap reverse'

/* MVO: append preserved destination low nibble to the shifted source. */
o=.IBM4361Machine~new(65536); o~cpu~loadIPLPSW('0000000000000100'); o~storage~storeHex(x2d('100'),'F12105000600'); o~storage~storeHex(x2d('500'),'AABBBD'); o~storage~storeHex(x2d('600'),'123C'); o~cpu~psw~setConditionCode(3)
call eq 'OK',o~executor~step,'MVO status'; call eq '0123CD',o~storage~fetchHex(x2d('500'),3),'MVO nibble offset'; call eq 3,o~cpu~psw~conditionCode,'MVO CC unchanged'

/* If destination is shorter, unused high source digits are ignored. */
t=.IBM4361Machine~new(65536); t~cpu~loadIPLPSW('0000000000000100'); t~storage~storeHex(x2d('100'),'F10207000800'); t~storage~storeHex(x2d('700'),'0D'); t~storage~storeHex(x2d('800'),'123456')
call eq 'OK',t~executor~step,'MVO trunc status'; call eq '6D',t~storage~fetchHex(x2d('700'),1),'MVO keeps rightmost source nibble when truncated'

say 'PASS test_cpu_opcode_roundup_inverse_offset'
exit 0
eq: procedure
  use arg expected,actual,label
  if expected \== actual then do; say 'FAIL' label 'expected='expected 'actual='actual; exit 1; end
return
::requires 'IBM4361.cls'
