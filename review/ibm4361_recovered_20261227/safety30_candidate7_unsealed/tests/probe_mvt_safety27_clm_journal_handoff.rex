/* Safety27: exact real-MVT X'BD'/CLM unsupported -> journal rewind -> live candidate retry. */
numeric digits 30
parse arg mediaPath log maxAfter
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety27_clm_journal_handoff.log'
if maxAfter='' then maxAfter=5000
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
call emit 'START OPBD='||m~executor~hasMethod('OPBD')||' SUPPORT_BD='||m~executor~supportsInstruction('BD213051')
found=0
signal on syntax name leadsyntax
do n=1 to 2000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; inst=m~storage~fetchHex(ia,6)
  if ia=x2d('007154') & ic=641844 & inst~left(8)='BD213051' then do; found=1; leave; end
  st=m~tick
  if st<>'OK' then do
    call emit 'FAIL lead-in stop n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' ST='||st||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
    exit 2
  end
end
signal off syntax
if \found then do; call emit 'FAIL CLM frontier not reached'; exit 3; end
call emit 'FRONTIER n='||n||' IA='||d2x(ia,6)||' IC='||ic||' PSW='||m~cpu~psw~rawHex||' INST='||inst
ms=m~state; cs=m~cpu~state; ks=m~clock~state; ss=m~storage~state; hs=m~channels~state; d350s=m~channels~device(x2d('350'))~state; d1fs=m~channels~device(x2d('001F'))~state
call emit 'CHANNEL pending='||hs['pendingInterruptCount']||' active='||hs['activeProgramCount']||' completed='||hs['completedStatusCount']
if hs['pendingInterruptCount']<>0 | hs['completedStatusCount']<>0 then do; call emit 'FAIL channel handoff pending status'; exit 4; end
aps=.array~new; do num over m~channels~activeProgramNumbers; row=.directory~new; row['number']=num; row['state']=m~channels~activeProgram(num)~state; aps~append(row); end
js=.IBM370JournaledStorage~new(16777216,2048,'MVT-S27-CLM-RAM'); jm=.IBM4361Machine~new(16777216,js)
jd=.IBM3330Device~new(x2d('350'),media); jd~restoreState(d350s); jc=.IBM3215Device~new(x2d('001F')); jc~restoreState(d1fs); jm~attachDevice(jd); jm~attachDevice(jc)
jm~restoreMachineState(ms); jm~cpu~restoreState(cs); jm~clock~restoreState(ks); jm~storage~restoreState(ss); jm~channels~restoreState(hs)
do row over aps; ps=row['state']; p=.IBM370ChannelProgram~new(row['number'],ps['currentCCWAddress'],ps['kind']); p~restoreState(ps); jm~channels~restoreActiveProgram(p); end
if jm~cpu~psw~rawHex<>m~cpu~psw~rawHex | jm~cpu~instructionCount<>m~cpu~instructionCount then do; call emit 'FAIL handoff mismatch'; exit 5; end
inst=jm~storage~fetchHex(x2d('007154'),6)
r1=x2d(inst~substr(3,1)); mask=x2d(inst~substr(4,1)); b=x2d(inst~substr(5,1)); d=x2d(inst~substr(6,3)); rv=jm~cpu~gpr(r1); bv=jm~cpu~gpr(b); ea=(d+bv)//16777216
regHex=d2x(rv,8); selected=selectedField(regHex,mask); accessCount=selected~length%2; if accessCount=0 then accessCount=1
mem=fetchWrap(jm,ea,accessCount); expected=expectedCC(regHex,mask,jm,ea)
prePSW=jm~cpu~psw~rawHex; preIC=jm~cpu~instructionCount; preCC=jm~cpu~psw~conditionCode; preR1=jm~cpu~gpr(r1); preR5=jm~cpu~gpr(5); preDirty=jm~storage~fetchHex(x2d('1234'),2); preTod=jm~clock~todHex
call emit 'HANDOFF IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||preIC||' PSW='||prePSW||' INST='||inst||' R1='||r1||' MASK='||d2x(mask,1)||' B2='||b||' D2='||d2x(d,3)||' R1V='||regHex||' B2V='||d2x(bv,8)||' EA='||d2x(ea,6)||' SELECTED='||selected||' MEM='||mem||' EXPECT_CC='||expected||' PRE_CC='||preCC||' TOD='||preTod
s=.IBM4361JournalSession~new(jm); s~beginInstruction
first=jm~tick
call emit 'FIRST ST='||first||' IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' CC='||jm~cpu~psw~conditionCode||' STATUS='||jm~executor~lastStatus
if first<>'UNSUPPORTED' | jm~cpu~psw~rawHex<>prePSW | jm~cpu~instructionCount<>preIC | jm~cpu~gpr(r1)<>preR1 | fetchWrap(jm,ea,accessCount)<>mem then do; call emit 'FAIL first CLM not atomic unsupported'; exit 6; end
candidate=readText('evidence/safety27_clm_candidate.rexsrc')
call truth jm~executor~installLiveMethod('OPBD',candidate),'install live CLM candidate'
jm~cpu~setGpr(5,x2d('DEADBEEF')); jm~storage~storeHex(x2d('1234'),'A55A'); s~abortInstruction
call emit 'REWIND IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' PSW='||jm~cpu~psw~rawHex||' R1V='||d2x(jm~cpu~gpr(r1),8)||' R5='||d2x(jm~cpu~gpr(5),8)||' M1234='||jm~storage~fetchHex(x2d('1234'),2)||' LIVEBD='||jm~executor~hasMethod('OPBD')
if jm~cpu~psw~rawHex<>prePSW | jm~cpu~instructionCount<>preIC | jm~cpu~gpr(r1)<>preR1 | jm~cpu~gpr(5)<>preR5 | jm~storage~fetchHex(x2d('1234'),2)<>preDirty | fetchWrap(jm,ea,accessCount)<>mem | jm~clock~todHex<>preTod then do; call emit 'FAIL rewind mismatch'; exit 7; end
s~beginInstruction; retry=jm~tick; s~commitInstruction
call emit 'RETRY ST='||retry||' IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' CC='||jm~cpu~psw~conditionCode||' R1V='||d2x(jm~cpu~gpr(r1),8)||' MEM='||fetchWrap(jm,ea,accessCount)||' TOD_AFTER='||jm~clock~todHex
if retry<>'OK' | jm~cpu~instructionCount<>preIC+1 | jm~cpu~psw~instructionAddress<>x2d('007158') | jm~cpu~psw~conditionCode<>expected | jm~cpu~gpr(r1)<>preR1 | fetchWrap(jm,ea,accessCount)<>mem then do; call emit 'FAIL CLM retry'; exit 8; end
pst='OK'
do k=1 to maxAfter
  pia=jm~cpu~psw~instructionAddress; pic=jm~cpu~instructionCount; pinst=jm~storage~fetchHex(pia,6)
  signal on syntax name nextsyntax
  pst=jm~tick
  signal off syntax
  if pst<>'OK' then do; call emit 'NEXT STOP k='||k||' IA='||d2x(pia,6)||' PREIC='||pic||' IC='||jm~cpu~instructionCount||' INST='||pinst||' ST='||pst||' PSW='||jm~cpu~psw~rawHex||' LAST='||jm~executor~lastInstruction; leave; end
end
if pst='OK' then call emit 'NEXT none within '||maxAfter||' ticks IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' PSW='||jm~cpu~psw~rawHex
call truth jm~executor~removeLiveMethod('OPBD'),'remove live CLM candidate'
call emit 'END'; call lineout log; say 'PASS probe_mvt_safety27_clm_journal_handoff log='log; exit 0
nextsyntax:
  signal off syntax
  call emit 'NEXT SYNTAX k='||k||' IA='||d2x(pia,6)||' PREIC='||pic||' IC='||jm~cpu~instructionCount||' INST='||pinst||' PSW='||jm~cpu~psw~rawHex||' LAST='||jm~executor~lastInstruction||' RC='||rc
  call truth jm~executor~removeLiveMethod('OPBD'),'remove live CLM candidate after syntax'
  call emit 'END'; call lineout log; say 'PASS probe_mvt_safety27_clm_journal_handoff captured next syntax log='log; exit 0
leadsyntax:
  signal off syntax
  call emit 'FAIL lead-in syntax n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' RC='||rc
  call lineout log; exit 9
selectedField: procedure
  use arg regHex,mask
  out=''
  do byte=0 to 3
    bit=8%(2**byte)
    if c2d(bitand(d2c(mask),d2c(bit)))<>0 then out=out||regHex~substr(byte*2+1,2)
  end
  return out
fetchWrap: procedure
  use arg machine,ea,count
  out=''
  do q=0 to count-1; out=out||machine~storage~fetchHex((ea+q)//16777216,1); end
  return out
expectedCC: procedure
  use arg regHex,mask,machine,ea
  if mask=0 then return 0
  pos=0
  do byte=0 to 3
    bit=8%(2**byte)
    if c2d(bitand(d2c(mask),d2c(bit)))<>0 then do
      a=x2d(regHex~substr(byte*2+1,2)); b=x2d(machine~storage~fetchHex((ea+pos)//16777216,1))
      if a<b then return 1
      if a>b then return 2
      pos=pos+1
    end
  end
  return 0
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
