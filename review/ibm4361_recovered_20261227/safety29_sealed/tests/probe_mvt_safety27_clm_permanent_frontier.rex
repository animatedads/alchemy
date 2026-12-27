/* Safety27: independent permanent-source whole-MVT replay through X'BD'/CLM. */
numeric digits 30
parse arg mediaPath log maxAfter
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety27_clm_permanent_frontier.log'
if maxAfter='' then maxAfter=5000
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
call emit 'START PERMANENT BD='||m~executor~supportsInstruction('BD213051')
seen=0; after=0; st='OK'
signal on syntax name hosterr
do n=1 to 2000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; inst=m~storage~fetchHex(ia,6)
  if ia=x2d('007154') & ic=641844 & inst~left(8)='BD213051' then do
    seen=1
    r1=x2d(inst~substr(3,1)); mask=x2d(inst~substr(4,1)); b=x2d(inst~substr(5,1)); d=x2d(inst~substr(6,3))
    ea=(d+m~cpu~gpr(b))//16777216; preR=m~cpu~gpr(r1); preMem=m~storage~fetchHex(ea,1); preCC=m~cpu~psw~conditionCode
    call emit 'BEFORE_CLM n='||n||' IA='||d2x(ia,6)||' IC='||ic||' PSW='||m~cpu~psw~rawHex||' INST='||inst||' R1='||r1||' MASK='||d2x(mask,1)||' EA='||d2x(ea,6)||' R1V='||d2x(preR,8)||' MEM='||preMem||' CC='||preCC
  end
  st=m~tick
  if seen=1 & ic=641844 then do
    call emit 'AFTER_CLM ST='||st||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' CC='||m~cpu~psw~conditionCode||' R1V='||d2x(m~cpu~gpr(r1),8)||' MEM='||m~storage~fetchHex(ea,1)
    if st<>'OK' | m~cpu~instructionCount<>641845 | m~cpu~psw~instructionAddress<>x2d('007158') | m~cpu~psw~conditionCode<>1 | m~cpu~gpr(r1)<>preR | m~storage~fetchHex(ea,1)<>preMem then do; call emit 'FAIL permanent CLM transition'; exit 3; end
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
if seen=0 then do; call emit 'FAIL CLM frontier not observed'; exit 4; end
call emit 'END'; call lineout log; say 'PASS probe_mvt_safety27_clm_permanent_frontier log='log; exit 0
hosterr:
  signal off syntax
  call emit 'SYNTAX after='||after||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction||' RC='||rc
  call emit 'END'; call lineout log; say 'FAIL probe_mvt_safety27_clm_permanent_frontier syntax'; exit 5
emit: use arg line; say line; call lineout log,line; call lineout log; return
::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
