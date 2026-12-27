/* Safety29 long-duration real-MVT integration probe.
 *
 * This is deliberately a progress/evidence harness, not a success oracle.  It
 * leaves a flushed ledger useful even if an outer timeout terminates ooRexx.
 */
numeric digits 30
parse arg mediaPath log maxTicks progressEvery idleWaitLimit mediaSha mediaId
if mediaPath='' then mediaPath='/mnt/data/mvt_media/MVTRES.350'
if log='' then log='evidence/mvt_safety29_long_run.log'
if maxTicks='' then maxTicks=0
if progressEvery='' then progressEvery=100000
if idleWaitLimit='' then idleWaitLimit=1000
if mediaSha='' then mediaSha='UNVERIFIED'
if mediaId='' then mediaId='MVTRES'
if \datatype(maxTicks,'W') | maxTicks<0 then do; say 'maxTicks must be nonnegative integer'; exit 2; end
if \datatype(progressEvery,'W') | progressEvery<1 then do; say 'progressEvery must be positive integer'; exit 2; end
if \datatype(idleWaitLimit,'W') | idleWaitLimit<1 then do; say 'idleWaitLimit must be positive integer'; exit 2; end

call lineout log; call sysfiledelete log
counts=.directory~new; firstIA=.directory~new; firstIC=.directory~new
ringLimit=128; ring=.array~new(ringLimit); ringCount=0; ringPos=0
lastOut=0; waitStreak=0; n=0; stopReason=''

media=.IBM370CCKDMedia~new(mediaPath,mediaId,mediaSha)
dev=.IBM3330Device~new(x2d('350'),media)
con=.IBM3215Device~new(x2d('001F'))
m=.IBM4361Machine~new(16777216)
m~powerOn; m~attachDevice(dev); m~attachDevice(con); m~initialProgramLoad(x2d('350'))

call emit 'LONG_RUN schema=s370.mvt.long-run/1 safety=29'
call emit 'CORPUS id=JAY_MAYNARD_OS360_MVT_TURNKEY_2003_02 sourceArchive=TURNKEYMVTJAY1(1).zip sourceMember=os360mvt/dasd/mvtres.350 bytes=7107490 sourceMD5=4546e62e4f77663d29d2c5fd641fb8d1 pinnedSHA256=095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49'
call emit 'MEDIA path='||mediaPath||' sha256='||mediaSha||' mediaId='||media~mediaId||' digest='||media~mediaDigest
call emit 'IPL PSW='||m~cpu~psw~rawHex||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' CCHHR='||dev~cylinder||'/'||dev~head||'/'||dev~record
call emit 'CONFIG maxTicks='||maxTicks||' progressEvery='||progressEvery||' idleWaitLimit='||idleWaitLimit
nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery

signal on syntax name hosterr

do forever
  n=n+1
  if maxTicks>0 & n>maxTicks then do; stopReason='LIMIT'; leave; end

  ia=m~cpu~psw~instructionAddress; preIC=m~cpu~instructionCount; psw=m~cpu~psw~rawHex
  inst=m~storage~fetchHex(ia,6); key=opcodeKey(inst)
  if counts~hasIndex(key) then counts[key]=counts[key]+1
  else do
    counts[key]=1; firstIA[key]=ia; firstIC[key]=preIC
    call emit 'FIRST opcode='||key||' IA='||d2x(ia,6)||' IC='||preIC||' INST='||inst||' PSW='||psw
  end
  rec='IC='||preIC||' IA='||d2x(ia,6)||' PSW='||psw||' INST='||inst||' KEY='||key
  ringPos=ringPos+1; if ringPos>ringLimit then ringPos=1
  ring[ringPos]=rec; if ringCount<ringLimit then ringCount=ringCount+1

  st=m~tick

  oc=con~outputRecordCount
  do while lastOut<oc
    call emit 'CONSOLE index='||lastOut||' command='||con~outputRecordCommand(lastOut)||' bytes='||(con~outputRecordHex(lastOut)~length%2)||' hex='||con~outputRecordHex(lastOut)
    lastOut=lastOut+1
  end

  curIC=m~cpu~instructionCount
  if curIC>=nextProgress then do
    call emit 'PROGRESS tick='||n||' IC='||curIC||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' status='||st||' distinct='||counts~items||' console='||oc||' activeIO='||m~channels~activeProgramNumbers~items||' completedIO='||m~channels~completedStatusCount||' cpuTimer='||m~clock~cpuTimer
    nextProgress=((curIC%progressEvery)+1)*progressEvery
  end

  if st='WAIT' then do
    if m~channels~hasActivePrograms then waitStreak=0
    else waitStreak=waitStreak+1
    if waitStreak=1 then call emit 'WAIT_BEGIN tick='||n||' IC='||curIC||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' completedIO='||m~channels~completedStatusCount
    if waitStreak>=idleWaitLimit then do; stopReason='QUIESCENT_WAIT'; leave; end
    iterate
  end
  waitStreak=0

  if st<>'OK' then do; stopReason=st; leave; end
end
signal off syntax

curIA=m~cpu~psw~instructionAddress; curInst=m~storage~fetchHex(curIA,6); curKey=opcodeKey(curInst)
call emit 'STOP reason='||stopReason||' tick='||n||' IA='||d2x(curIA,6)||' IC='||m~cpu~instructionCount||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction||' console='||con~outputRecordCount
call emit 'ATTEMPT preIA='||d2x(ia,6)||' preIC='||preIC||' inst='||inst||' key='||key
call emit 'NEXT IA='||d2x(curIA,6)||' IC='||m~cpu~instructionCount||' inst='||curInst||' key='||curKey
call dumpRegs
call dumpRing
call dumpOpcodes
call emit 'END reason='||stopReason
call lineout log
say 'PASS probe_mvt_long_run reason='||stopReason 'IC='||m~cpu~instructionCount 'log='||log
exit 0

hosterr:
  signal off syntax
  call emit 'HOST_SYNTAX RC='||rc||' DESC='||condition('D')
  call emit 'STOP reason=HOST_SYNTAX tick='||n||' preIA='||d2x(ia,6)||' preIC='||preIC||' IC='||m~cpu~instructionCount||' INST='||inst||' PSW='||m~cpu~psw~rawHex||' LAST='||m~executor~lastInstruction
  call dumpRegs
  call dumpRing
  call dumpOpcodes
  call emit 'END reason=HOST_SYNTAX'
  call lineout log
  say 'PASS probe_mvt_long_run captured host syntax RC='||rc 'IC='||m~cpu~instructionCount 'log='||log
  exit 0

opcodeKey: procedure
  use arg inst
  op=inst~left(2)~translate
  if op='B2' | op='9C' | op='9D' | op='9E' | op='9F' | op='E5' then return inst~left(4)~translate
  return op

emit: procedure expose log
  use arg line
  say line
  call lineout log,line
  call lineout log
return

dumpRegs: procedure expose m log
  line='REGS'
  do r=0 to 15; line=line||' R'||r||'='||d2x(m~cpu~gpr(r),8); end
  call emit line
  line='CRS'
  do r=0 to 15; line=line||' C'||r||'='||d2x(m~cpu~cr(r),8); end
  call emit line
  call emit 'CLOCK TOD='||m~clock~todHex||' TODSTATE='||m~clock~todClockState||' CPUTIMER='||m~clock~cpuTimer||' CPUTIMERPENDING='||m~clock~cpuTimerInterruptPending||' COMPARATOR='||m~clock~clockComparatorHex||' INTERVALPENDING='||m~clock~intervalTimerPending
return

dumpRing: procedure expose ring ringLimit ringCount ringPos log
  call emit 'RING_BEGIN items='||ringCount
  if ringCount>0 then do
    if ringCount<ringLimit then idx=1
    else do; idx=ringPos+1; if idx>ringLimit then idx=1; end
    do j=1 to ringCount
      call emit 'RING '||ring[idx]
      idx=idx+1; if idx>ringLimit then idx=1
    end
  end
  call emit 'RING_END'
return

dumpOpcodes: procedure expose counts firstIA firstIC log
  keys=.array~new
  do k over counts~allIndexes; keys~append(k); end
  if keys~items>1 then keys~sort
  call emit 'OPCODES_BEGIN distinct='||keys~items
  do k over keys
    call emit 'OPCODE key='||k||' count='||counts[k]||' firstIA='||d2x(firstIA[k],6)||' firstIC='||firstIC[k]
  end
  call emit 'OPCODES_END'
return

::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
