numeric digits 30
s=.IBM370Storage~new(65536)
m=.IBM4361Machine~new(65536,s)
m~powerOn
d=.IBM3215Device~new(x2d('001F'))
m~attachDevice(d)
c=m~channels

/* Quiet/ready 3215: TIO says available. */
call ae 0,c~testIO(x2d('001F'),s),'initial TIO available'
call ae 0,c~testChannel(x2d('0000')),'initial channel available'

/* Physical REQUEST key creates an unsolicited attention condition. */
call ae 1,m~operator3215Request(x2d('001F')),'request accepted'
call ae 1,d~attentionPending,'attention pending'
call ae 1,c~testChannel(x2d('0000')),'TCH sees interruption pending'
call ae 1,c~testIO(x2d('001F'),s),'TIO stores attention status'
call ae '0000000080000000',s~fetchHex(x2d('40'),8),'attention CSW'
call ae 0,d~attentionPending,'attention cleared by TIO'
call ae 0,c~testIO(x2d('001F'),s),'TIO available after clear'

/* The same condition is presented to SIO before a new operation starts. */
call ae 1,m~operator3215Request(x2d('001F')),'second request accepted'
s~storeHex(x2d('48'),'00000100')
s~storeHex(x2d('100'),'0300000000000000')
call ae 1,c~startIO(x2d('001F'),s),'SIO presents attention status'
call ae 0,c~hasActiveProgram(x2d('001F')),'SIO did not start through pending attention'
call ae '0000000080000000',s~fetchHex(x2d('40'),8),'SIO attention CSW'
call ae 0,c~startIO(x2d('001F'),s),'SIO starts once attention cleared'
c~stepProgram(x2d('001F'),s)
call ae 1,c~testIO(x2d('001F'),s),'NOP completion'

/* Operator text with no outstanding read raises attention; after guest starts
 * READ INQUIRY the bytes move only through the CCW data address. */
junk=m~operator3215InputHex('C8C5D3D3D6',x2d('001F'))
call ae 1,d~attentionPending,'input arrival attention'
call ae 1,c~testIO(x2d('001F'),s),'guest acknowledges input attention'
s~storeHex(x2d('48'),'00000108')
s~storeHex(x2d('108'),'0A00020000000008')
call ae 0,c~startIO(x2d('001F'),s),'SIO read inquiry after attention'
c~stepProgram(x2d('001F'),s)
call ae 'C8C5D3D3D6',s~fetchHex(x2d('200'),5),'operator bytes reach CCW buffer'
call ae 1,c~testIO(x2d('001F'),s),'read completion status'

/* REQUEST is durable device state. */
junk=m~operator3215Request(x2d('001F'))
st=d~state
r=.IBM3215Device~new(x2d('001F'))
r~restoreState(st)
call ae 1,r~attentionPending,'attention survives device state round trip'
call ae d~requestCount,r~requestCount,'request count survives state round trip'

say 'PASS test_3215_request_attention'
exit 0
ae: procedure
 parse arg e,a,l
 if e\==a then do; say 'FAIL' l 'expected='e 'actual='a; exit 1; end
return
::requires 'IBM4361.cls'
::requires 'IBM370Architecture.cls'
::requires 'IBM370IO.cls'
