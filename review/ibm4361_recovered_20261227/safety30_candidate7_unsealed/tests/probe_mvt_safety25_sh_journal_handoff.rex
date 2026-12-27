/* Safety25: exact real-MVT SH unsupported -> live insert -> rewind -> retry proof. */
numeric digits 30
parse arg mediaPath log
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety25_sh_journal_handoff.log'
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
preSupports=readText('evidence/safety25_supports_pre_promotion.rexsrc')
call truth m~executor~installLiveMethod('supportsInstruction',preSupports),'install pre-Safety25 coverage view on lead-in machine'
call emit 'START FAST classOP4B='||m~executor~hasMethod('OP4B')
found=0
do n=1 to 1000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; st=m~tick
  if st<>'OK' then do
    inst=m~storage~fetchHex(ia,6); call emit 'FAST STOP n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' ST='||st||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
    if ia=x2d('FFB5A8') & inst~left(8)='4B80D24B' & m~cpu~instructionCount=641735 then found=1
    leave
  end
end
if \found then do; call emit 'FAIL expected SH frontier not reached'; exit 2; end
ms=m~state; cs=m~cpu~state; ks=m~clock~state; ss=m~storage~state; hs=m~channels~state; d350s=m~channels~device(x2d('350'))~state; d1fs=m~channels~device(x2d('001F'))~state
aps=.array~new; do num over m~channels~activeProgramNumbers; row=.directory~new; row['number']=num; row['state']=m~channels~activeProgram(num)~state; aps~append(row); end
if hs['pendingInterruptCount']<>0 | hs['completedStatusCount']<>0 then do; call emit 'FAIL channel handoff pending status'; exit 3; end
js=.IBM370JournaledStorage~new(16777216,2048,'MVT-S25-SH-RAM'); jm=.IBM4361Machine~new(16777216,js)
jd=.IBM3330Device~new(x2d('350'),media); jd~restoreState(d350s); jc=.IBM3215Device~new(x2d('001F')); jc~restoreState(d1fs); jm~attachDevice(jd); jm~attachDevice(jc)
jm~restoreMachineState(ms); jm~cpu~restoreState(cs); jm~clock~restoreState(ks); jm~storage~restoreState(ss); jm~channels~restoreState(hs)
do row over aps; ps=row['state']; p=.IBM370ChannelProgram~new(row['number'],ps['currentCCWAddress'],ps['kind']); p~restoreState(ps); jm~channels~restoreActiveProgram(p); end
call truth jm~executor~installLiveMethod('supportsInstruction',preSupports),'install pre-Safety25 coverage view on journal machine'
if jm~cpu~psw~rawHex<>m~cpu~psw~rawHex | jm~cpu~instructionCount<>m~cpu~instructionCount | jm~storage~fetchHex(0,256)<>m~storage~fetchHex(0,256) then do; call emit 'FAIL handoff mismatch'; exit 4; end
do r=0 to 15; if jm~cpu~gpr(r)<>m~cpu~gpr(r) then do; call emit 'FAIL GPR'||r; exit 4; end; end
inst=jm~storage~fetchHex(x2d('FFB5A8'),6); r8=jm~cpu~gpr(8); r13=jm~cpu~gpr(13); ea=(r13+x2d('24B'))//16777216; operand=jm~storage~fetchHex(ea,2)
call emit 'HANDOFF OK IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' PSW='||jm~cpu~psw~rawHex||' INST='||inst||' R8='||d2x(r8,8)||' R13='||d2x(r13,8)||' EA='||d2x(ea,6)||' MEM='||operand||' CC='||jm~cpu~psw~conditionCode||' PM='||jm~cpu~psw~programMask
prePSW=jm~cpu~psw~rawHex; preIC=jm~cpu~instructionCount; preR8=jm~cpu~gpr(8); preR5=jm~cpu~gpr(5); preDirty=jm~storage~fetchHex(x2d('1234'),2)
s=.IBM4361JournalSession~new(jm); s~beginInstruction
first=jm~tick; call emit 'FIRST ST='||first||' IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' STATUS='||jm~executor~lastStatus
if first<>'UNSUPPORTED' then do; call emit 'FAIL first SH not unsupported'; exit 5; end
candidate=readText('evidence/safety25_sh_candidate.rexsrc')
call truth jm~executor~installLiveMethod('OP4B',candidate),'install live SH candidate'
call truth jm~executor~removeLiveMethod('supportsInstruction'),'withdraw pre-Safety25 coverage view'
jm~cpu~setGpr(5,x2d('DEADBEEF')); jm~storage~storeHex(x2d('1234'),'A55A'); s~abortInstruction
call emit 'REWIND IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' PSW='||jm~cpu~psw~rawHex||' R8='||d2x(jm~cpu~gpr(8),8)||' R5='||d2x(jm~cpu~gpr(5),8)||' M1234='||jm~storage~fetchHex(x2d('1234'),2)||' LIVE4B='||jm~executor~hasMethod('OP4B')
if jm~cpu~psw~rawHex<>prePSW | jm~cpu~instructionCount<>preIC | jm~cpu~gpr(8)<>preR8 | jm~cpu~gpr(5)<>preR5 | jm~storage~fetchHex(x2d('1234'),2)<>preDirty then do; call emit 'FAIL rewind mismatch'; exit 6; end
s~beginInstruction; retry=jm~tick; s~commitInstruction
call emit 'RETRY ST='||retry||' IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount||' R8='||d2x(jm~cpu~gpr(8),8)||' CC='||jm~cpu~psw~conditionCode||' MEM='||jm~storage~fetchHex(ea,2)
if retry<>'OK' | d2x(jm~cpu~gpr(8),8)<>'00000001' | jm~cpu~psw~conditionCode<>2 | jm~storage~fetchHex(ea,2)<>'0009' | jm~cpu~instructionCount<>641736 then do; call emit 'FAIL SH retry'; exit 7; end
call truth jm~executor~removeLiveMethod('OP4B'),'remove live SH after proof'
signal on syntax name nextsyntax
pst='OK'
do k=1 to 1000
  pia=jm~cpu~psw~instructionAddress; pic=jm~cpu~instructionCount; pinst=jm~storage~fetchHex(pia,6); pst=jm~tick
  if pst<>'OK' then do; call emit 'NEXT STOP k='||k||' IA='||d2x(pia,6)||' PREIC='||pic||' IC='||jm~cpu~instructionCount||' INST='||pinst||' ST='||pst||' PSW='||jm~cpu~psw~rawHex||' LAST='||jm~executor~lastInstruction; leave; end
end
signal off syntax
if pst='OK' then call emit 'NEXT none within 1000 ticks IA='||d2x(jm~cpu~psw~instructionAddress,6)||' IC='||jm~cpu~instructionCount
call emit 'END'; call lineout log; say 'PASS probe_mvt_safety25_sh_journal_handoff log='log; exit 0
nextsyntax:
  signal off syntax
  call emit 'NEXT SYNTAX k='||k||' IA='||d2x(pia,6)||' PREIC='||pic||' IC='||jm~cpu~instructionCount||' INST='||pinst||' PSW='||jm~cpu~psw~rawHex||' LAST='||jm~executor~lastInstruction||' RC='||rc
  call emit 'END'; call lineout log; say 'PASS probe_mvt_safety25_sh_journal_handoff captured next syntax log='log; exit 0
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
