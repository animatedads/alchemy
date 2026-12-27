/* Safety26: exact real-MVT B205/STCK malformed permanent -> journal rewind -> live candidate retry. */
numeric digits 30
parse arg mediaPath log maxAfter
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety26_stck_journal_handoff.log'
if maxAfter='' then maxAfter=5000
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
call emit 'START OPB2='||m~executor~hasMethod('OPB2')||' SUPPORT_B205='||m~executor~supportsInstruction('B205B000')
found=0
signal on syntax name leadsyntax
do n=1 to 2000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; inst=m~storage~fetchHex(ia,6)
  if ia=x2d('007120') & ic=641830 & inst~left(8)='B205B000' then do
    found=1
    leave
  end
  st=m~tick
  if st<>'OK' then do
    call emit 'FAIL lead-in stop n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' ST='||st||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
    exit 2
  end
end
signal off syntax
if \found then do; call emit 'FAIL STCK frontier not reached'; exit 3; end
call emit 'FRONTIER n='||n||' IA='||d2x(ia,6)||' IC='||ic||' PSW='||m~cpu~psw~rawHex||' INST='||inst
ms=m~state; cs=m~cpu~state; ks=m~clock~state; ss=m~storage~state; hs=m~channels~state; d350s=m~channels~device(x2d('350'))~state; d1fs=m~channels~device(x2d('001F'))~state
call emit 'CHANNEL pending='||hs['pendingInterruptCount']||' active='||hs['activeProgramCount']||' completed='||hs['completedStatusCount']
if hs['pendingInterruptCount']<>0 | hs['completedStatusCount']<>0 then do; call emit 'FAIL channel handoff pending status'; exit 4; end
aps=.array~new; do num over m~channels~activeProgramNumbers; row=.directory~new; row['number']=num; row['state']=m~channels~activeProgram(num)~state; aps~append(row); end
js=.IBM370JournaledStorage~new(16777216,2048,'MVT-S26-STCK-RAM'); jm=.IBM4361Machine~new(16777216,js)
jd=.IBM3330Device~new(x2d('350'),media); jd~restoreState(d350s); jc=.IBM3215Device~new(x2d('001F')); jc~restoreState(d1fs); jm~attachDevice(jd); jm~attachDevice(jc)
jm~restoreMachineState(ms); jm~cpu~restoreState(cs); jm~clock~restoreState(ks); jm~storage~restoreState(ss); jm~channels~restoreState(hs)
do row over aps; ps=row['state']; p=.IBM370ChannelProgram~new(row['number'],ps['currentCCWAddress'],ps['kind']); p~restoreState(ps); jm~channels~restoreActiveProgram(p); end
if jm~cpu~psw~rawHex<>m~cpu~psw~rawHex | jm~cpu~instructionCount<>m~cpu~instructionCount then do; call emit 'FAIL handoff mismatch'; exit 5; end
inst=jm~storage~fetchHex(x2d('007120'),6)
r11=jm~cpu~gpr(11); ea=(r11+x2d('000'))//16777216
preMem=jm~storage~fetchHex(ea,8); preTod=jm~clock~todHex; prePSW=jm~cpu~psw~rawHex; preIC=jm~cpu~instructionCount; preCC=jm~cpu~psw~conditionCode; preR5=jm~cpu~gpr(5); preDirty=jm~storage~fetchHex(x2d('1234'),2)
call emit 'HANDOFF IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||preIC||' PSW='||prePSW||' INST='||inst||' R11='||d2x(r11,8)||' EA='||d2x(ea,6)||' MEM='||preMem||' TOD='||preTod||' CC='||preCC
s=.IBM4361JournalSession~new(jm); s~beginInstruction
first=tryTick(jm)
call emit 'FIRST raised='||first['raised']||' rc='||first['rc']||' status='||first['status']||' IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' MEM='||jm~storage~fetchHex(ea,8)
if \first['raised'] | first['rc']<>93 then do; call emit 'FAIL expected Safety25 OPB2 RC93'; exit 6; end
candidate=readText('evidence/safety26_stck_candidate.rexsrc')
call truth jm~executor~installLiveMethod('OPB2',candidate),'install live STCK candidate'
jm~cpu~setGpr(5,x2d('DEADBEEF')); jm~storage~storeHex(x2d('1234'),'A55A'); s~abortInstruction
call emit 'REWIND IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' PSW='||jm~cpu~psw~rawHex||' R5='||d2x(jm~cpu~gpr(5),8)||' M1234='||jm~storage~fetchHex(x2d('1234'),2)||' LIVEB2='||jm~executor~hasMethod('OPB2')
if jm~cpu~psw~rawHex<>prePSW | jm~cpu~instructionCount<>preIC | jm~cpu~gpr(5)<>preR5 | jm~storage~fetchHex(x2d('1234'),2)<>preDirty | jm~storage~fetchHex(ea,8)<>preMem | jm~clock~todHex<>preTod then do; call emit 'FAIL rewind mismatch'; exit 7; end
s~beginInstruction; retry=tryTick(jm); if retry['raised'] then do; call emit 'FAIL retry syntax rc='||retry['rc']; exit 8; end; s~commitInstruction
call emit 'RETRY ST='||retry['status']||' IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' CC='||jm~cpu~psw~conditionCode||' MEM='||jm~storage~fetchHex(ea,8)||' TOD_AFTER='||jm~clock~todHex
if retry['status']<>'OK' | jm~cpu~instructionCount<>641831 | jm~cpu~psw~instructionAddress<>x2d('007124') | jm~cpu~psw~conditionCode<>1 | jm~storage~fetchHex(ea,8)<>preTod then do; call emit 'FAIL STCK retry'; exit 9; end
/* Keep the live candidate for a bounded look-ahead so the next real guest request is observed. */
pst='OK'
do k=1 to maxAfter
  pia=jm~cpu~psw~instructionAddress; pic=jm~cpu~instructionCount; pinst=jm~storage~fetchHex(pia,6)
  r=tryTick(jm)
  if r['raised'] then do; call emit 'NEXT SYNTAX k='||k||' IA='||d2x(pia,6)||' PREIC='||pic||' IC='||jm~cpu~instructionCount||' INST='||pinst||' PSW='||jm~cpu~psw~rawHex||' LAST='||jm~executor~lastInstruction||' RC='||r['rc']; pst='SYNTAX'; leave; end
  pst=r['status']
  if pst<>'OK' then do; call emit 'NEXT STOP k='||k||' IA='||d2x(pia,6)||' PREIC='||pic||' IC='||jm~cpu~instructionCount||' INST='||pinst||' ST='||pst||' PSW='||jm~cpu~psw~rawHex||' LAST='||jm~executor~lastInstruction; leave; end
end
if pst='OK' then call emit 'NEXT none within '||maxAfter||' ticks IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' PSW='||jm~cpu~psw~rawHex
call truth jm~executor~removeLiveMethod('OPB2'),'remove live STCK candidate'
call emit 'END'; call lineout log; say 'PASS probe_mvt_safety26_stck_journal_handoff log='log; exit 0
leadsyntax:
  signal off syntax
  call emit 'FAIL lead-in syntax n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' RC='||rc
  call lineout log
  exit 10
tryTick: procedure
  use arg machine
  signal on syntax name ticksyntax
  st=machine~tick
  signal off syntax
  d=.directory~new; d['raised']=0; d['rc']=0; d['status']=st
  return d
ticksyntax:
  signal off syntax
  d=.directory~new; d['raised']=1; d['rc']=rc; d['status']='SYNTAX'
  return d
readText: procedure
  use arg path
  text=''
  do while lines(path)>0; text=text||linein(path)||';'; end
  call lineout path
  return text
emit: use arg line; say line; call lineout log,line; call lineout log; return
truth: use arg x,label; if \x then do; say 'FAIL' label; exit 1; end; return
::requires 'IBM4361Journal.cls'
::requires 'IBM370DASD.cls'
