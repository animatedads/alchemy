/* Safety30 topology/observability probe.
 *
 * Replays the exact Jay Maynard February 2003 MVT turnkey with every supplied
 * 3330 DASD from os360mvt/mvt.cnf attached, plus the existing 3215 console.
 * It deliberately does NOT fabricate 2501/3525/1403/3420/3270 behaviour.
 * Instead, every SIO/TIO/TCH attempt is observed before/after execution so an
 * unattached or unready-device loop is visible in evidence.
 */
numeric digits 30
parse arg mediaDir log maxTicks progressEvery requestIC
if mediaDir='' then mediaDir='/mnt/data/mvt_full_media'
if log='' then log='evidence/mvt_safety30_topology_observe.log'
if maxTicks='' then maxTicks=800000
if progressEvery='' then progressEvery=100000
if requestIC='' then requestIC=1000000
if \datatype(requestIC,'W') | requestIC<0 then do; say 'requestIC must be nonnegative integer'; exit 2; end
if \datatype(maxTicks,'W') | maxTicks<1 then do; say 'maxTicks must be positive integer'; exit 2; end
if \datatype(progressEvery,'W') | progressEvery<1 then do; say 'progressEvery must be positive integer'; exit 2; end

call lineout log; call sysfiledelete log
ioCounts=.directory~new; ioFirst=.directory~new; ioTotal=0
counts=.directory~new; firstIA=.directory~new; firstIC=.directory~new
lastOut=0; n=0; stopReason=''; requestSent=0

/* Exact supplied DASD members from TURNKEYMVTJAY1(1).zip :: os360mvt/dasd/. */
media350=.IBM370CCKDMedia~new(mediaDir||'/mvtres.350','MVTRES','095B44517A85BFDD65764D22AF8378E30C1437CD8539ED582E1EB45FEA7C5B49')
media150=.IBM370CCKDMedia~new(mediaDir||'/sysres.150','SYSRES','27A78B1408545B2A021E3C7F11A9AB309B3E73BEC2BC090F4540DF63656A68')
media151=.IBM370CCKDMedia~new(mediaDir||'/work01.151','WORK01','92C6E32081959A9ECD3F5C76181A05CAAE213B8DCF1A73BB25E0F65CB9C8E4B5')
media152=.IBM370CCKDMedia~new(mediaDir||'/herc01.152','HERC01','B94F7D797920F1460E217225EF5847F99F3CE834808A6C39DBAB1928A5677A24')
media153=.IBM370CCKDMedia~new(mediaDir||'/spool1.153','SPOOL1','D32E6589139CFA2310F2542D4EE4526AB820C8F155B8574DF1951F478D292FBF')
media351=.IBM370CCKDMedia~new(mediaDir||'/dlib01.351','DLIB01','F0154182D3EDDD80A343B323197A5CB70288728365A1D86C306320DE2BA99A65')
media352=.IBM370CCKDMedia~new(mediaDir||'/work02.352','WORK02','B10F01CEC8F09E091AB09E33721966118B3590FF1DC3CDACA9BF021EA79A173B')

m=.IBM4361Machine~new(16777216)
m~powerOn
m~attachDevice(.IBM3330Device~new(x2d('0350'),media350))
m~attachDevice(.IBM3330Device~new(x2d('0150'),media150))
m~attachDevice(.IBM3330Device~new(x2d('0151'),media151))
m~attachDevice(.IBM3330Device~new(x2d('0152'),media152))
m~attachDevice(.IBM3330Device~new(x2d('0153'),media153))
m~attachDevice(.IBM3330Device~new(x2d('0351'),media351))
m~attachDevice(.IBM3330Device~new(x2d('0352'),media352))
con=.IBM3215Device~new(x2d('001F'))
m~attachDevice(con)
m~initialProgramLoad(x2d('0350'))

call emit 'TOPOLOGY_PROBE schema=s370.mvt.operator-request/1 safety=30-candidate2 requestIC='||requestIC
call emit 'CORPUS id=JAY_MAYNARD_OS360_MVT_TURNKEY_2003_02 sourceArchive=TURNKEYMVTJAY1(1).zip sourceConfig=os360mvt/mvt.cnf sourceMember=os360mvt/dasd/mvtres.350 pinnedSHA256=095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49'
call emit 'ATTACHED 001F=3215 0150=SYSRES 0151=WORK01 0152=HERC01 0153=SPOOL1 0350=MVTRES 0351=DLIB01 0352=WORK02'
call emit 'DECLARED_NOT_EMULATED 000C=2501 000D=3525 000E=1403 001E=1403 0280=3420 00C0-00C7=3270'
call emit 'POLICY no fabricated unit-record/tape/3270 success; absent devices remain architecturally visible through I/O CC evidence'
call emit 'IPL PSW='||m~cpu~psw~rawHex||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount
nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery

signal on syntax name hosterr

do n=1 to maxTicks
  ia=m~cpu~psw~instructionAddress; preIC=m~cpu~instructionCount; psw=m~cpu~psw~rawHex
  inst=m~storage~fetchHex(ia,6); op=inst~left(2)~translate; key=opcodeKey(inst)
  if counts~hasIndex(key) then counts[key]=counts[key]+1
  else do; counts[key]=1; firstIA[key]=ia; firstIC[key]=preIC; end

  ioKind=''; ioAddr=-1; ioAttached=-1
  if op='9C' | op='9D' | op='9F' then do
    ioAddr=sea(inst,m~cpu)
    if op='9C' then ioKind='SIO'
    else if op='9D' then ioKind='TIO'
    else ioKind='TCH'
    if op='9F' then do
      chan=(ioAddr%256)*256
      ioAttached=channelPresent(chan,m~channels)
      statAddr=d2x(chan,4)
    end
    else do
      dev=ioAddr//65536
      ioAttached=m~channels~hasDevice(dev)
      statAddr=d2x(dev,4)
    end
  end

  st=m~tick

  /* Legitimate physical-operator experiment: press the 3215 REQUEST key once
   * after the selected guest instruction count.  This does not alter guest
   * storage.  It creates device ATTENTION, which MVT can observe with TIO or
   * via a later I/O interruption once that delivery path is implemented. */
  if \requestSent & requestIC>0 & m~cpu~instructionCount>=requestIC then do
    preReqCSW=m~storage~fetchHex(x2d('40'),8)
    accepted=m~operator3215Request(x2d('001F'))
    requestSent=1
    call emit 'OPERATOR_REQUEST device=001F accepted='||accepted||' IC='||m~cpu~instructionCount||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' preCSW='||preReqCSW
  end

  if ioKind<>'' & st='OK' then do
    cc=m~cpu~psw~conditionCode
    ioTotal=ioTotal+1
    statKey=ioKind||':'||statAddr||':A'||ioAttached||':CC'||cc
    if ioCounts~hasIndex(statKey) then ioCounts[statKey]=ioCounts[statKey]+1
    else do
      ioCounts[statKey]=1; ioFirst[statKey]=preIC
      call emit 'IO_FIRST kind='||ioKind||' address='||statAddr||' attached='||ioAttached||' cc='||cc||' IA='||d2x(ia,6)||' IC='||preIC||' INST='||inst
    end
  end

  oc=con~outputRecordCount
  do while lastOut<oc
    call emit 'CONSOLE index='||lastOut||' command='||con~outputRecordCommand(lastOut)||' hex='||con~outputRecordHex(lastOut)
    lastOut=lastOut+1
  end

  curIC=m~cpu~instructionCount
  if curIC>=nextProgress then do
    call emit 'PROGRESS tick='||n||' IC='||curIC||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' status='||st||' distinct='||counts~items||' console='||oc||' ioAttempts='||ioTotal||' requestSent='||requestSent||' consoleAttention='||con~attentionPending||' activeIO='||m~channels~activeProgramNumbers~items||' completedIO='||m~channels~completedStatusCount||' consoleAttention='||con~attentionPending||' requestSent='||requestSent||' cpuTimer='||m~clock~cpuTimer
    nextProgress=((curIC%progressEvery)+1)*progressEvery
  end

  if st<>'OK' & st<>'WAIT' then do; stopReason=st; leave; end
end
if stopReason='' then stopReason='LIMIT'
signal off syntax
call emit 'STOP reason='||stopReason||' tick='||n||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' PSW='||m~cpu~psw~rawHex||' console='||con~outputRecordCount||' ioAttempts='||ioTotal
call dumpIO
call emit 'END reason='||stopReason
call lineout log
say 'PASS probe_mvt_safety30_topology_observe reason='||stopReason 'IC='||m~cpu~instructionCount 'ioAttempts='||ioTotal 'log='||log
exit 0

hosterr:
  signal off syntax
  call emit 'HOST_SYNTAX RC='||rc||' DESC='||condition('D')
  call emit 'STOP reason=HOST_SYNTAX tick='||n||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount||' PSW='||m~cpu~psw~rawHex||' console='||con~outputRecordCount||' ioAttempts='||ioTotal
  call dumpIO
  call emit 'END reason=HOST_SYNTAX'
  call lineout log
  exit 1

sea: procedure
  use arg inst,cpu
  b=x2d(inst~substr(5,1)); d=x2d(inst~substr(6,3)); a=d
  if b<>0 then a=a+cpu~gpr(b)
  return a//16777216

channelPresent: procedure
  use arg chan,channels
  nums=channels~deviceNumbers
  do number over nums
    if (number%256)*256=chan then return 1
  end
  return 0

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

dumpIO: procedure expose ioCounts ioFirst log
  keys=.array~new
  do k over ioCounts~allIndexes; keys~append(k); end
  if keys~items>1 then keys~sort
  call emit 'IO_STATS_BEGIN variants='||keys~items
  do k over keys
    call emit 'IO_STAT key='||k||' count='||ioCounts[k]||' firstIC='||ioFirst[k]
  end
  call emit 'IO_STATS_END'
return

::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
