/* Safety30 candidate4: Jay MVT full-DASD topology observed through Logging v0.7. */
numeric digits 30
parse arg mediaDir log maxTicks progressEvery
if mediaDir='' then mediaDir='/mnt/data/mvt_full_media'
if log='' then log='evidence/mvt_safety30_logging_observe.log'
if maxTicks='' then maxTicks=300000
if progressEvery='' then progressEvery=25000
if \datatype(maxTicks,'W') | maxTicks<1 then do; say 'maxTicks must be positive integer'; exit 2; end
if \datatype(progressEvery,'W') | progressEvery<1 then do; say 'progressEvery must be positive integer'; exit 2; end
call lineout log; call sysfiledelete log

media350=.IBM370CCKDMedia~new(mediaDir||'/mvtres.350','MVTRES','095B44517A85BFDD65764D22AF8378E30C1437CD8539ED582E1EB45FEA7C5B49')
media150=.IBM370CCKDMedia~new(mediaDir||'/sysres.150','SYSRES','27A78B1408545B2A021E3C7F11A9AB309B3E73BEC2BC090F4540DF63656A68')
media151=.IBM370CCKDMedia~new(mediaDir||'/work01.151','WORK01','92C6E32081959A9ECD3F5C76181A05CAAE213B8DCF1A73BB25E0F65CB9C8E4B5')
media152=.IBM370CCKDMedia~new(mediaDir||'/herc01.152','HERC01','B94F7D797920F1460E217225EF5847F99F3CE834808A6C39DBAB1928A5677A24')
media153=.IBM370CCKDMedia~new(mediaDir||'/spool1.153','SPOOL1','D32E6589139CFA2310F2542D4EE4526AB820C8F155B8574DF1951F478D292FBF')
media351=.IBM370CCKDMedia~new(mediaDir||'/dlib01.351','DLIB01','F0154182D3EDDD80A343B323197A5CB70288728365A1D86C306320DE2BA99A65')
media352=.IBM370CCKDMedia~new(mediaDir||'/work02.352','WORK02','B10F01CEC8F09E091AB09E33721966118B3590FF1DC3CDACA9BF021EA79A173B')

service=.LogService~new('s370-safety30-observe')
target=.Safety30EvidenceTarget~new('summary',log)
service~addTarget(target)
sink=.IBM370LoggingEvidenceSink~new(service,.Log~INFO,.Log~INTERNAL)
mux=.Safety30EvidenceMux~new(sink)
rule=.LogRule~new('s370-safety30-evidence','s370.emulator',sink~class~id,'recordEvent', -
  .Log~INTERNAL,.Log~INTERNAL,.Log~INFO,.LogConditionAlways~new,.array~of('summary'),.array~of(.Log~BODY))
service~addRule(rule)

m=.IBM4361Machine~new(16777216)
m~powerOn
m~setEvidenceSink(mux)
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

call emit 'LOGGING_OBSERVE schema=s370.mvt.logging-observe/1 safety=30-candidate4 logging=oorexx.logging/0.7'
call emit 'CORPUS id=JAY_MAYNARD_OS360_MVT_TURNKEY_2003_02 mvtresSHA256=095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49'
call emit 'ATTACHED 001F=3215 0150=SYSRES 0151=WORK01 0152=HERC01 0153=SPOOL1 0350=MVTRES 0351=DLIB01 0352=WORK02'
call emit 'POLICY logging is observation only; no guest storage injection; no fabricated console/unit-record/3270 success'
nextProgress=((m~cpu~instructionCount%progressEvery)+1)*progressEvery
lastIA=-1; stopReason=''; n=0
signal on syntax name hosterr

do n=1 to maxTicks
  ia=m~cpu~psw~instructionAddress
  if ia=x2d('018AAA') & lastIA<>ia then do
    p=.directory~new
    p['landmark']='018AAA'
    p['gpr0']=m~cpu~gpr(0); p['gpr1']=m~cpu~gpr(1); p['gpr2']=m~cpu~gpr(2); p['gpr3']=m~cpu~gpr(3)
    p['gpr4']=m~cpu~gpr(4); p['gpr5']=m~cpu~gpr(5); p['gpr6']=m~cpu~gpr(6); p['gpr7']=m~cpu~gpr(7)
    p['gpr8']=m~cpu~gpr(8); p['gpr9']=m~cpu~gpr(9); p['gpr10']=m~cpu~gpr(10); p['gpr11']=m~cpu~gpr(11)
    p['gpr12']=m~cpu~gpr(12); p['gpr13']=m~cpu~gpr(13); p['gpr14']=m~cpu~gpr(14); p['gpr15']=m~cpu~gpr(15)
    p['activeIO']=m~channels~activeProgramNumbers~items; p['completedIO']=m~channels~completedStatusCount
    m~recordEvidence('s370.cpu.loop_landmark',p)
  end
  lastIA=ia
  st=m~tick
  curIC=m~cpu~instructionCount
  if curIC>=nextProgress then do
    call emit 'PROGRESS tick='||n||' IC='||curIC||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' status='||st||' rawEvents='||mux~accepted||' logEvents='||target~accepted||' console='||con~outputRecordCount||' activeIO='||m~channels~activeProgramNumbers~items||' completedIO='||m~channels~completedStatusCount||' cpuTimer='||m~clock~cpuTimer
    nextProgress=((curIC%progressEvery)+1)*progressEvery
  end
  if st<>'OK' & st<>'WAIT' then do; stopReason=st; leave; end
end
if stopReason='' then stopReason='LIMIT'
signal off syntax
call emit 'STOP reason='||stopReason||' tick='||n||' IC='||m~cpu~instructionCount||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' rawEvents='||mux~accepted||' logEvents='||target~accepted||' console='||con~outputRecordCount
ignore=mux~dump(log)
ignore=target~dump
call lineout log
say 'PASS probe_mvt_safety30_logging_observe reason='||stopReason 'IC='||m~cpu~instructionCount 'events='||target~accepted 'log='||log
exit 0

hosterr:
  signal off syntax
  call emit 'HOST_CONDITION RC='||rc||' DESC='||condition('D')
  call emit 'STOP reason=HOST_CONDITION tick='||n||' IC='||m~cpu~instructionCount||' IA='||d2x(m~cpu~psw~instructionAddress,6)||' PSW='||m~cpu~psw~rawHex||' rawEvents='||mux~accepted||' logEvents='||target~accepted
  ignore=mux~dump(log)
  ignore=target~dump
  call lineout log
  exit 1

emit: procedure expose log
  use arg line
  say line
  call lineout log,line
  call lineout log
return

::class Safety30EvidenceMux public
::method init
  expose loggingSink counts ioCounts completeCounts seenIO seenComplete accepted
  use strict arg loggingSink
  loggingSink=loggingSink; counts=.directory~new; ioCounts=.directory~new; completeCounts=.directory~new
  seenIO=.table~new; seenComplete=.table~new; accepted=0
::method accepted
  expose accepted
  return accepted
::method recordEvent
  expose loggingSink counts ioCounts completeCounts seenIO seenComplete accepted
  use strict arg event
  accepted=accepted+1
  typ=event['eventType']
  if counts~hasIndex(typ) then counts[typ]=counts[typ]+1; else counts[typ]=1
  forward=0
  if typ='s370.io.attempt' then do
    key=event['operation']||':'||event['ioAddressHex']||':CC'||event['conditionCode']||':'||event['decision']
    if ioCounts~hasIndex(key) then ioCounts[key]=ioCounts[key]+1; else ioCounts[key]=1
    if \seenIO~hasIndex(key) then do; seenIO[key]=1; forward=1; end
  end
  else if typ='s370.io.complete' then do
    key=event['deviceAddressHex']||':CMD'||event['commandHex']||':US'||event['unitStatusHex']||':CS'||event['channelStatusHex']||':'||event['detail']
    if completeCounts~hasIndex(key) then completeCounts[key]=completeCounts[key]+1; else completeCounts[key]=1
    if \seenComplete~hasIndex(key) then do; seenComplete[key]=1; forward=1; end
  end
  else forward=1
  if forward then return loggingSink~recordEvent(event)
  return .true
::method dump
  expose loggingSink counts ioCounts completeCounts accepted
  use strict arg log
  summary=.directory~new
  summary['schema']='s370.evidence/1'; summary['eventType']='s370.io.summary'; summary['rawEventCount']=accepted
  summary['eventTypeCount']=counts~copy; summary['ioAttemptVariants']=ioCounts~items; summary['ioCompletionVariants']=completeCounts~items
  ignore=loggingSink~recordEvent(summary)
  call lineout log,'RAW_SUMMARY accepted='||accepted||' eventTypes='||counts~items||' ioVariants='||ioCounts~items||' completeVariants='||completeCounts~items; call lineout log
  keys=.array~new; do k over counts~allIndexes; keys~append(k); end; if keys~items>1 then keys~sort
  do k over keys; call lineout log,'RAW_COUNT type='||k||' count='||counts[k]; call lineout log; end
  keys=.array~new; do k over ioCounts~allIndexes; keys~append(k); end; if keys~items>1 then keys~sort
  do k over keys; call lineout log,'IO_COUNT key='||k||' count='||ioCounts[k]; call lineout log; end
  keys=.array~new; do k over completeCounts~allIndexes; keys~append(k); end; if keys~items>1 then keys~sort
  do k over keys; call lineout log,'CCW_COUNT key='||k||' count='||completeCounts[k]; call lineout log; end
  return self

::class Safety30EvidenceTarget public
::attribute name get
::method init
  expose name log counts firstSeq ioCounts accepted
  use strict arg nameArg,logArg
  name=nameArg; log=logArg; counts=.directory~new; firstSeq=.directory~new; ioCounts=.directory~new; accepted=0
::method accepted
  expose accepted
  return accepted
::method accept
  expose log counts firstSeq ioCounts accepted
  use strict arg event
  if \event~isA(.LogEvent) then return .false
  payload=event~payload
  if \payload~isA(.Directory) | \payload~hasIndex('eventType') then return .false
  accepted=accepted+1
  typ=payload['eventType']
  if counts~hasIndex(typ) then counts[typ]=counts[typ]+1
  else do
    counts[typ]=1; firstSeq[typ]=event~sequence
    call lineout log,'LOG_FIRST type='||typ||' seq='||event~sequence||' IC='||payload['instructionCount']||' IA='||payload['iaHex']
    call lineout log
  end
  if typ='s370.io.attempt' then do
    key=payload['operation']||':'||payload['ioAddressHex']||':CC'||payload['conditionCode']||':'||payload['decision']
    if ioCounts~hasIndex(key) then ioCounts[key]=ioCounts[key]+1; else ioCounts[key]=1
  end
  if typ='s370.console.write' | typ='s370.console.read_request' | typ='s370.console.operator_input' | typ='s370.cpu.loop_landmark' then do
    line='LOG_EVENT type='||typ||' seq='||event~sequence||' IC='||payload['instructionCount']||' IA='||payload['iaHex']
    if payload~hasIndex('deviceAddressHex') then line=line||' device='||payload['deviceAddressHex']
    if payload~hasIndex('commandHex') then line=line||' cmd='||payload['commandHex']
    if payload~hasIndex('landmark') then line=line||' landmark='||payload['landmark']
    call lineout log,line; call lineout log
  end
  return .true
::method dump
  expose log counts firstSeq ioCounts accepted
  call lineout log,'LOG_SUMMARY accepted='||accepted||' eventTypes='||counts~items; call lineout log
  keys=.array~new; do k over counts~allIndexes; keys~append(k); end; if keys~items>1 then keys~sort
  do k over keys
    call lineout log,'LOG_COUNT type='||k||' count='||counts[k]||' firstSeq='||firstSeq[k]; call lineout log
  end
  keys=.array~new; do k over ioCounts~allIndexes; keys~append(k); end; if keys~items>1 then keys~sort
  do k over keys
    call lineout log,'IO_COUNT key='||k||' count='||ioCounts[k]; call lineout log
  end
  return self

::requires 'IBM4361.cls'
::requires 'IBM370DASD.cls'
::requires 'IBM370LoggingEvidence.cls'
