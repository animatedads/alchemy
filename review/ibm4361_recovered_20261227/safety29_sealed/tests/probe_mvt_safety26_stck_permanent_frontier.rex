/* Safety26: independent permanent-source whole-MVT replay through B205/STCK. */
numeric digits 30
parse arg mediaPath log maxAfter
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety26_stck_permanent_frontier.log'
if maxAfter='' then maxAfter=5000
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
call emit 'START PERMANENT B205='||m~executor~supportsInstruction('B205B000')||' STATE='||m~clock~todClockState
seen=0; after=0; st='OK'
signal on syntax name hosterr
do n=1 to 2000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; inst=m~storage~fetchHex(ia,6)
  if ia=x2d('007120') & ic=641830 & inst~left(8)='B205B000' then do
    seen=1
    r11=m~cpu~gpr(11); ea=(r11+x2d('000'))//16777216
    preMem=m~storage~fetchHex(ea,8); preTod=m~clock~todHex
    call emit 'BEFORE_STCK n='||n||' IA='||d2x(ia,6)||' IC='||ic||' PSW='||m~cpu~psw~rawHex||' INST='||inst||' R11='||d2x(r11,8)||' EA='||d2x(ea,6)||' MEM='||preMem||' TOD='||preTod||' CC='||m~cpu~psw~conditionCode||' STATE='||m~clock~todClockState
  end
  st=m~tick
  if seen=1 & ic=641830 then do
    call emit 'AFTER_STCK ST='||st||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' CC='||m~cpu~psw~conditionCode||' MEM='||m~storage~fetchHex(ea,8)||' TOD_AFTER='||m~clock~todHex
    if st<>'OK' | m~cpu~instructionCount<>641831 | m~cpu~psw~instructionAddress<>x2d('007124') | m~cpu~psw~conditionCode<>1 | m~storage~fetchHex(ea,8)<>preTod then do; call emit 'FAIL permanent STCK transition'; exit 3; end
  end
  if seen=1 then after=after+1
  if st<>'OK' then do
    call emit 'STOP n='||n||' after='||after||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' ST='||st||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
    leave
  end
  if seen=1 & after>=maxAfter then do
    call emit 'NO STOP after='||after||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' PSW='||m~cpu~psw~rawHex
    leave
  end
end
signal off syntax
if seen=0 then do; call emit 'FAIL STCK frontier not observed'; exit 4; end
call emit 'END'; call lineout log; say 'PASS probe_mvt_safety26_stck_permanent_frontier log='log; exit 0
hosterr:
  signal off syntax
  call emit 'SYNTAX after='||after||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction||' RC='||rc
  call emit 'END'; call lineout log; say 'FAIL probe_mvt_safety26_stck_permanent_frontier syntax'; exit 5
emit: use arg line; say line; call lineout log,line; call lineout log; return
::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
