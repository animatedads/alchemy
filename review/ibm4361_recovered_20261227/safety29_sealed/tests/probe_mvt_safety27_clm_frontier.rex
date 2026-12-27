/* Safety27 reconnaissance only: exact untouched X'BD'/CLM frontier and operands. */
numeric digits 30
parse arg mediaPath log
if mediaPath='' then mediaPath='/mnt/data/mvt_media/mvtres.350'
if log='' then log='evidence/mvt_safety27_clm_frontier.log'
call lineout log; call sysfiledelete log
media=.IBM370CCKDMedia~new(mediaPath,'MVTRES','SUPPLIED')
dev=.IBM3330Device~new(x2d('350'),media); con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216); m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))
signal on syntax name hosterr
do n=1 to 2000000
  ia=m~cpu~psw~instructionAddress; ic=m~cpu~instructionCount; inst=m~storage~fetchHex(ia,6)
  if ia=x2d('007154') & ic=641844 & inst~left(8)='BD213051' then do
    r1=x2d(inst~substr(3,1)); mask=x2d(inst~substr(4,1)); b=x2d(inst~substr(5,1)); d=x2d(inst~substr(6,3))
    rv=m~cpu~gpr(r1); bv=m~cpu~gpr(b); ea=(d+bv)//16777216
    call emit 'FRONTIER n='||n||' IA='||d2x(ia,6)||' IC='||ic||' PSW='||m~cpu~psw~rawHex||' INST='||inst
    call emit 'FIELDS R1='||r1||' MASK='||d2x(mask,1)||' B2='||b||' D2='||d2x(d,3)||' R1V='||d2x(rv,8)||' B2V='||d2x(bv,8)||' EA='||d2x(ea,6)||' MEM4='||m~storage~fetchHex(ea,4)||' CC='||m~cpu~psw~conditionCode
    call emit 'GPRS '||gprs(m)
    call emit 'END'; call lineout log; say 'PASS probe_mvt_safety27_clm_frontier log='log; exit 0
  end
  st=m~tick
  if st<>'OK' then do
    call emit 'FAIL lead-in stop n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' IC='||m~cpu~instructionCount||' INST='||inst||' ST='||st||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
    exit 2
  end
end
call emit 'FAIL frontier not reached'; exit 3
hosterr:
  signal off syntax
  call emit 'FAIL syntax n='||n||' IA='||d2x(ia,6)||' PREIC='||ic||' RC='||rc||' INST='||inst
  exit 4
gprs: procedure
  use arg machine
  s=''
  do r=0 to 15
    if r>0 then s=s||' '
    s=s||'R'||r||'='||d2x(machine~cpu~gpr(r),8)
  end
  return s
emit: use arg line; say line; call lineout log,line; call lineout log; return
::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
