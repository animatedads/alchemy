numeric digits 30
s=.IBM370Storage~new(65536)
c=.IBM370ChannelSubsystem~new
d=.IBM3270Device~new(x2d('00C0'),1)
c~attach(d)
/* Connecting a local display is unsolicited ATTENTION, matching Hercules. */
call ae 1,d~attentionPending,'connect attention pending'
call ae 1,c~testIO(x2d('00C0'),s),'TIO presents connect attention'
call ae '80',s~fetchHex(x2d('44'),1),'connect attention unit status'
call ae 0,d~attentionPending,'connect attention consumed'
/* connected local 3270 NOP */
s~storeHex(x2d('48'),'00000100')
s~storeHex(x2d('100'),'0300000000000000')
call ae 0,c~startIO(x2d('00C0'),s),'SIO NOP'
c~stepProgram(x2d('00C0'),s)
call ae 1,c~testIO(x2d('00C0'),s),'TIO NOP'
call ae '0C',s~fetchHex(x2d('44'),1),'NOP unit status'
/* Erase/Write captures byte-exact datastream. */
s~storeHex(x2d('200'),'40C9C5C1F1F0F1C1')
s~storeHex(x2d('48'),'00000108')
s~storeHex(x2d('108'),'0500020000000008')
call ae 0,c~startIO(x2d('00C0'),s),'SIO EW'
c~stepProgram(x2d('00C0'),s)
call ae 1,c~testIO(x2d('00C0'),s),'TIO EW'
call ae 1,d~outputRecordCount,'one output record'
call ae '40C9C5C1F1F0F1C1',d~outputRecordHex(0),'output bytes'
/* Read Modified genuinely waits, then ENTER AID/cursor is transferred. */
s~storeHex(x2d('48'),'00000110')
s~storeHex(x2d('110'),'0600030000000008')
call ae 0,c~startIO(x2d('00C0'),s),'SIO RM'
c~stepProgram(x2d('00C0'),s)
call ae 1,d~readPending,'read pending at device'
call ae 1,c~hasActiveProgram(x2d('00C0')),'channel read pending'
d~queueEnter
c~stepProgram(x2d('00C0'),s)
call ae 0,d~readPending,'read completed'
call ae '7D4040',s~fetchHex(x2d('300'),3),'ENTER input'
call ae 1,c~testIO(x2d('00C0'),s),'TIO RM'
/* Sense ID follows Hercules 2.17.1 local 3270 identity. */
s~storeHex(x2d('48'),'00000118')
s~storeHex(x2d('118'),'E400040000000007')
call ae 0,c~startIO(x2d('00C0'),s),'SIO sense ID'
c~stepProgram(x2d('00C0'),s)
call ae 'FF32741D327802',s~fetchHex(x2d('400'),7),'sense id'
/* Freeze round trip retains connection and output evidence. */
st=d~state
r=.IBM3270Device~new(x2d('00C0'),0); r~restoreState(st)
call ae 1,r~connected,'connected restored'
call ae 1,r~outputRecordCount,'output restored'
say 'PASS test_3270_console'
exit 0
ae: procedure
 parse arg e,a,l
 if e\==a then do; say 'FAIL' l 'expected='e 'actual='a; exit 1; end
return
::requires 'IBM370Architecture.cls'
::requires 'IBM370IO.cls'
