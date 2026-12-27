/* Safety30 candidate3: exact Jay topology plus a connected 00C0 3270.
 * The operator presses ENTER only after the guest itself emits IEA101A and
 * subsequently blocks in a 3270 read. */
numeric digits 30
parse arg mediaDir log maxTicks progressEvery
if mediaDir='' then mediaDir='/mnt/data/mvt_full_media'
if log='' then log='evidence/mvt_safety30_3270_boot.log'
if maxTicks='' then maxTicks=0
if progressEvery='' then progressEvery=25000
if \datatype(maxTicks,'W') | maxTicks<0 then do; say 'maxTicks must be nonnegative integer (0=unlimited)'; exit 2; end
call lineout log; call sysfiledelete log

media350=.IBM370CCKDMedia~new(mediaDir||'/mvtres.350','MVTRES','095B44517A85BFDD65764D22AF8378E30C1437CD8539ED582E1EB45FEA7C5B49')
media150=.IBM370CCKDMedia~new(mediaDir||'/sysres.150','SYSRES','27A78B1408545B2A021E3C7F11A9AB309B3E73BEC2BC090F4540DF63656A68')
media151=.IBM370CCKDMedia~new(mediaDir||'/work01.151','WORK01','92C6E32081959A9ECD3F5C76181A05CAAE213B8DCF1A73BB25E0F65CB9C8E4B5')
media152=.IBM370CCKDMedia~new(mediaDir||'/herc01.152','HERC01','B94F7D797920F1460E217225EF5847F99F3CE834808A6C39DBAB1928A5677A24')
media153=.IBM370CCKDMedia~new(mediaDir||'/spool1.153','SPOOL1','D32E6589139CFA2310F2542D4EE4526AB820C8F155B8574DF1951F478D292FBF')
media351=.IBM370CCKDMedia~new(mediaDir||'/dlib01.351','DLIB01','F0154182D3EDDD80A343B323197A5CB70288728365A1D86C306320DE2BA99A65')
media352=.IBM370CCKDMedia~new(mediaDir||'/work02.352','WORK02','B10F01CEC8F09E091AB09E33721966118B3590FF1DC3CDACA9BF021EA79A173B')

m=.IBM4361Machine~new(16777216); m~powerOn
m~attachDevice(.IBM3330Device~new(x2d('0350'),media350))
m~attachDevice(.IBM3330Device~new(x2d('0150'),media150))
m~attachDevice(.IBM3330Device~new(x2d('0151'),media151))
m~attachDevice(.IBM3330Device~new(x2d('0152'),media152))
m~attachDevice(.IBM3330Device~new(x2d('0153'),media153))
m~attachDevice(.IBM3330Device~new(x2d('0351'),media351))
m~attachDevice(.IBM3330Device~new(x2d('0352'),media352))
p00e=.IBM1403Device~new(x2d('000E')); m~attachDevice(p00e)
p01e=.IBM1403Device~new(x2d('001E')); m~attachDevice(p01e)
c3215=.IBM3215Device~new(x2d('001F')); m~attachDevice(c3215)
c3270=.IBM3270Device~new(x2d('00C0'),1); m~attachDevice(c3270)
m~initialProgramLoad(x2d('0350'))

call emit 'BOOT_PROBE schema=s370.mvt.wait-trace/1 safety=30-candidate3'
call emit 'CORPUS id=JAY_MAYNARD_OS360_MVT_TURNKEY_2003_02 member=os360mvt/dasd/mvtres.350 sha256=095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49'
call emit 'ATTACHED 000E=1403 001E=1403 001F=3215 00C0=3270-CONNECTED 0150-0153/0350-0352=EXACT-3330-MEDIA'
call emit 'AUTHORITY exact turnkey os360mvt/html/iplmvt.html says post-IPL IEA218I/IEA101A appear on 3270 console and first response is ENTER'
call emit 'IPL PSW='||m~cpu~psw~rawHex||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' IC='||m~cpu~instructionCount

last3270=0; last01e=0; last00e=0; promptSeen=0; enterSent=0; afterEnter=0; waitSeen=0; traceLeft=0
ioCounts=.directory~new; ioFirst=.directory~new; ioTotal=0; consoleIOTotal=0
marker='C9C5C1F1F0F1C1' /* IEA101A */
nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery
signal on syntax name hosterr

n=0
do forever
  n=n+1
  /* Observe the I/O instruction before execution.  This is diagnostic only:
   * it does not alter the guest, device, channel or condition code. */
  preIA=m~cpu~psw~instructionAddress; preIC=m~cpu~instructionCount
  preInst=m~storage~fetchHex(preIA,6); preOp=preInst~left(2)~translate
  if preIA=x2d('FF7062') & \waitSeen then do
    waitSeen=1
    call emit 'WAIT_LOOP_ENTER IC='||preIC||' PSW='||m~cpu~psw~rawHex||' INST='||preInst||' R1='||d2x(m~cpu~gpr(1),8)||' target=FF7062'
  end
  if waitSeen & traceLeft=0 & preIA<>x2d('FF7062') then do
    traceLeft=128
    call emit 'WAIT_LOOP_EXIT IC='||preIC||' IA='||d2x(preIA,6)||' PSW='||m~cpu~psw~rawHex||' R1='||d2x(m~cpu~gpr(1),8)||' INST='||preInst
  end
  if traceLeft>0 then call emit 'POST_WAIT preIC='||preIC||' IA='||d2x(preIA,6)||' PSW='||m~cpu~psw~rawHex||' CC='||m~cpu~psw~conditionCode||' R1='||d2x(m~cpu~gpr(1),8)||' INST='||preInst
  ioKind=''; ioAddr=-1; ioAttached=-1; statAddr='----'
  if preOp='9C' | preOp='9D' | preOp='9F' then do
    ioAddr=sea(preInst,m~cpu)
    if preOp='9C' then ioKind='SIO'
    else if preOp='9D' then ioKind='TIO'
    else ioKind='TCH'
    if preOp='9F' then do
      chan=(ioAddr%256)*256; statAddr=d2x(chan,4)
      ioAttached=channelPresent(chan,m~channels)
    end
    else do
      dev=ioAddr//65536; statAddr=d2x(dev,4)
      ioAttached=m~channels~hasDevice(dev)
    end
  end

  st=m~tick
  if traceLeft>0 then do
    traceLeft=traceLeft-1
    if traceLeft=0 then do; reason='POST_WAIT_TRACE'; leave; end
  end

  if ioKind<>'' & st='OK' then do
    cc=m~cpu~psw~conditionCode; ioTotal=ioTotal+1
    statKey=ioKind||':'||statAddr||':A'||ioAttached||':CC'||cc
    if ioCounts~hasIndex(statKey) then ioCounts[statKey]=ioCounts[statKey]+1
    else do
      ioCounts[statKey]=1; ioFirst[statKey]=preIC
      call emit 'IO_FIRST kind='||ioKind||' address='||statAddr||' attached='||ioAttached||' cc='||cc||' IA='||d2x(preIA,6)||' IC='||preIC||' INST='||preInst
    end
    if statAddr='00C0' | statAddr='001F' | statAddr='001E' | statAddr='000E' then do
      consoleIOTotal=consoleIOTotal+1
      if consoleIOTotal<=50 | consoleIOTotal//10000=0 then
        call emit 'IO_CONSOLE seq='||consoleIOTotal||' kind='||ioKind||' address='||statAddr||' attached='||ioAttached||' cc='||cc||' IA='||d2x(preIA,6)||' IC='||preIC||' INST='||preInst||' 3270read='||c3270~readPending||' 3270attn='||c3270~attentionPending
    end
  end
  oc=c3270~outputRecordCount
  do while last3270<oc
    h=c3270~outputRecordHex(last3270); cmd=c3270~outputRecordCommand(last3270)
    call emit '3270_OUT index='||last3270||' IC='||m~cpu~instructionCount||' cmd='||d2x(cmd,2)||' hex='||h
    if h~pos(marker)>0 then do
      promptSeen=1
      call emit 'MILESTONE IEA101A_SEEN IC='||m~cpu~instructionCount||' index='||last3270
    end
    last3270=last3270+1
  end
  oc1=p01e~outputRecordCount
  do while last01e<oc1
    call emit '1403_001E_OUT index='||last01e||' IC='||m~cpu~instructionCount||' cmd='||d2x(p01e~outputRecordCommand(last01e),2)||' hex='||p01e~outputRecordHex(last01e)
    last01e=last01e+1
  end
  oc0=p00e~outputRecordCount
  do while last00e<oc0
    call emit '1403_000E_OUT index='||last00e||' IC='||m~cpu~instructionCount||' cmd='||d2x(p00e~outputRecordCommand(last00e),2)||' hex='||p00e~outputRecordHex(last00e)
    last00e=last00e+1
  end

  if promptSeen & \enterSent & c3270~readPending then do
    m~operator3270Enter(x2d('00C0'))
    enterSent=1; afterEnter=m~cpu~instructionCount
    call emit 'OPERATOR ENTER device=00C0 reason=IEA101A readPending=1 IC='||afterEnter||' payload=7D4040'
  end

  curIC=m~cpu~instructionCount
  if curIC>=nextProgress then do
    call emit 'PROGRESS tick='||n||' IC='||curIC||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' status='||st||' 3270out='||c3270~outputRecordCount||' 3270read='||c3270~readPending||' 3215out='||c3215~outputRecordCount||' log01e='||p01e~outputRecordCount||' prompt='||promptSeen||' enter='||enterSent||' ioAttempts='||ioTotal
    nextProgress=((curIC%progressEvery)+1)*progressEvery
  end
  if enterSent & curIC-afterEnter>=25000 then do; reason='POST_ENTER_WINDOW'; leave; end
  if st<>'OK' & st<>'WAIT' then do; reason=st; leave; end
  if maxTicks>0 & n>=maxTicks then do; reason='LIMIT'; leave; end
end
if reason='' then reason='LIMIT'
signal off syntax
call emit 'END reason='||reason||' tick='||n||' IC='||m~cpu~instructionCount||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' 3270out='||c3270~outputRecordCount||' prompt='||promptSeen||' enter='||enterSent||' ioAttempts='||ioTotal
call dumpIO
call lineout log
say 'PASS probe_mvt_safety30_3270_boot reason='reason 'IC='m~cpu~instructionCount 'prompt='promptSeen 'enter='enterSent
exit 0

hosterr:
  co=condition('O')
  if rc=4 then hostReason='HOST_INTERRUPT_OR_TIMEOUT'; else hostReason='HOST_SYNTAX'
  call emit hostReason||' RC='||rc||' COND='||condition('C')||' DESC='||condition('D')||' INST='||condition('I')
  if co\==.nil then do
    do ck over co~allIndexes
      cv=co[ck]
      if cv~isA(.Array) then do
        tmp=''; do ce over cv; tmp=tmp||'['||ce||']'; end
        call emit 'HOST_COND key='||ck||' value='||tmp
      end
      else call emit 'HOST_COND key='||ck||' value='||cv
    end
  end
  call emit 'END reason='||hostReason||' tick='||n||' IC='||m~cpu~instructionCount||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' 3270out='||c3270~outputRecordCount||' prompt='||promptSeen||' enter='||enterSent||' ioAttempts='||ioTotal
  call dumpIO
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

dumpIO: procedure expose ioCounts ioFirst ioTotal log
  call emit 'IO_SUMMARY total='||ioTotal||' keys='||ioCounts~items
  keys=ioCounts~allIndexes
  if keys~items>1 then keys~sort
  do key over keys
    call emit 'IO_COUNT key='||key||' count='||ioCounts[key]||' firstIC='||ioFirst[key]
  end
return

emit: procedure expose log
  use arg line
  say line
  call lineout log,line
  call lineout log
return

::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
