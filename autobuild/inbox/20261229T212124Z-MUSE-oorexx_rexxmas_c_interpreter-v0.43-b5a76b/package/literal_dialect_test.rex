numeric digits 40
checks=0
o=.directory~new; o["MODE"]="32"; o["STD"]="c90"
e=.CEngine~new; e~dialect=.CDialectAix~new(o)
call v 'int main(){return sizeof(4294967295)==4 && 4294967295 > -1L;}',0,"C90 AIX32 decimal unsigned long comparison"
call v 'int main(){return sizeof(4294967295)==4 && 4294967295 == 0xffffffffUL;}',1,"C90 AIX32 decimal unsigned long size"
call v 'int main(){return sizeof(2147483648)==4 && 2147483648 > 2147483647;}',1,"C90 AIX32 decimal rollover type"
call v 'int main(){return sizeof(0xffffffff)==4 && sizeof(4294967295U)==4;}',1,"C90 hex and explicit unsigned"
o["STD"]="c17"; e~dialect=.CDialectAix~new(o)
call v 'int main(){return sizeof(4294967295)==8 && 4294967295 > -1L;}',1,"C17 AIX32 signed long long"
o["STD"]="c90"; o["MODE"]="64"; e~dialect=.CDialectAix~new(o)
call v 'int main(){return sizeof(4294967295)==8 && 4294967295 > -1L;}',1,"C90 AIX64 signed long"
say checks "integer literal dialect assertions"
exit 0
v: procedure expose checks e
use arg source,want,label
got=e~run(source)
if got\=want then do; say "FAIL" label got want; exit 1; end
checks+=1; say "PASS" label
return
::requires "src/CInterpreter.cls"
::requires "src/CDialectAix.cls"
