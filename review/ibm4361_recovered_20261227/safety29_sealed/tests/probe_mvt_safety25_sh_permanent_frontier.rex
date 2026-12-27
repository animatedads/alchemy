/* Safety25: permanent-source whole-MVT replay through SH, then capture next causal boundary. */
numeric digits 30
parse arg mediaPath log maxAfter
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety25_sh_permanent_frontier.log'
if maxAfter='' then maxAfter=200000
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
call emit 'START PERMANENT OP4B='||m~executor~hasMethod('OP4B')||' OP70='||m~executor~hasMethod('OP70')
if \m~executor~hasMethod('OP4B') | m~executor~hasMethod('OP70') then do; call emit 'FAIL source method audit'; exit 2; end
seen=0; after=0; st='OK'
signal on syntax name hosterr
do n=1 to 2000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; inst=m~storage~fetchHex(ia,6)
  if ia=x2d('FFB5A8') & ic=641735 & inst~left(8)='4B80D24B' then do
    seen=1
    r8=m~cpu~gpr(8); r13=m~cpu~gpr(13); ea=(r13+x2d('24B'))//16777216
    call emit 'BEFORE_SH n='||n||' IA='||d2x(ia,6)||' IC='||ic||' PSW='||m~cpu~psw~rawHex||' INST='||inst||' R8='||d2x(r8,8)||' R13='||d2x(r13,8)||' EA='||d2x(ea,6)||' MEM='||m~storage~fetchHex(ea,2)||' CC='||m~cpu~psw~conditionCode||' PM='||m~cpu~psw~programMask
  end
  st=m~tick
  if seen=1 & ic=641735 then do
    call emit 'AFTER_SH ST='||st||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' R8='||d2x(m~cpu~gpr(8),8)||' CC='||m~cpu~psw~conditionCode||' MEM='||m~storage~fetchHex(x2d('FFD044'),2)
    if st<>'OK' | d2x(m~cpu~gpr(8),8)<>'00000001' | m~cpu~psw~conditionCode<>2 | m~storage~fetchHex(x2d('FFD044'),2)<>'0009' then do; call emit 'FAIL permanent SH transition'; exit 3; end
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
if seen=0 then do; call emit 'FAIL SH frontier not observed'; exit 4; end
call emit 'END'; call lineout log; say 'PASS probe_mvt_safety25_sh_permanent_frontier log='log; exit 0
hosterr:
  signal off syntax
  call emit 'SYNTAX after='||after||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
  call emit 'SYNTAX_DESC='||condition('D')
  call emit 'SYNTAX_RC='||rc
  call lineout log
  say 'PASS probe_mvt_safety25_sh_permanent_frontier captured syntax log='log
  exit 0
emit: use arg line; say line; call lineout log,line; call lineout log; return
::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
