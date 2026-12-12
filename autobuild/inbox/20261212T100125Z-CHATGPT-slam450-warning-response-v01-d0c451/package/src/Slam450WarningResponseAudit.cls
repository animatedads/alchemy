/* SLAM450 archived warning -> next applied-command auditor v0.1.
 * Architecture: Tom Dyer. Implementation: ChatGPT GPT-6, 12 Dec 2026.
 * This is OFFLINE qualification. Never a live pilot, safety system, or
 * controller. It only reads pilot-visible GPWS prose, battery's actually
 * requested controls, and the accepted ONBOARD-only preflight replay.
 * No scene, position truth, collision or outcome file is opened here.
 * A command is not proof that the aircraft physically achieved a climb.
 */
::class Slam450WarningResponseAudit public
::method readRows private
  use strict arg file
  if stream(file,'C','QUERY EXISTS')=='' then raise syntax 88.900 array('missing telemetry:' file)
  rows=.directory~new
  h=linein(file)~makeArray(',')
  if h~items<2 | h[1]\=='tick' then raise syntax 88.900 array('bad input header:' file)
  do while lines(file)>0
    line=linein(file)
    if line=='' then iterate
    a=line~makeArray(',')
    if a~items<h~items | \datatype(a[1],'W') then raise syntax 88.900 array('bad archived tick:' file)
    t=a[1]+0
    if rows~hasIndex(t) then raise syntax 88.900 array('duplicate archived tick:' t)
    d=.directory~new
    do k=1 to h~items
      d[h[k]~strip]=a[k]~strip
    end
    rows[t]=d
  end
  call stream file,'C','CLOSE'
  return rows
::method classify
  /* A critical preflight warning or actual archived PULL UP one tick ago.
   * Note: NOT a safety recommendation. Only recorded control intent.
   */
  use strict arg previousRisk,previousGpws,up
  if \datatype(up,'N') then raise syntax 88.900 array('non-numeric requested climb')
  if previousRisk\=='CRITICAL' & \previousGpws then return 'NO_CRITICAL_ADVICE'
  if up>0.01 then return 'CLIMB_REQUEST'
  if up< -0.01 then return 'DESCENT_REQUEST'
  return 'LEVEL_REQUEST'
::method run
  use strict arg archive,craft,outputFile=''
  numeric digits 16
  craft=craft~upper
  if craft\=='A4' & craft\=='A5' then raise syntax 88.900 array('only v92D A4/A5 are qualified')
  archive=archive~strip('T','/')
  /* Replayer computes ONLY onboard-derived risk; no crash/outcome data. */
  events=(.Slam450ArchiveObservationReplay~new(archive,craft))~run
  bat=self~readRows(archive'/race_'craft'_battery.csv')
  gp=self~readRows(archive'/race_'craft'_gpws.csv')
  idx=.directory~new
  do e over events['EVENTS'];idx[e['TICK']]=e;end
  summary=.directory~new
  do k over .array~of('COMMAND_ROWS','EVALUATED_NEXT_TICK','CRITICAL_PREVIOUS','GPWS_PREVIOUS','ALERTED','CLIMB_REQUEST','LEVEL_REQUEST','DESCENT_REQUEST','NO_CRITICAL_ADVICE','NO_PREVIOUS_TICK','FAST_UNCERTAIN','LAST_TICK')
    summary[k]=0
  end
  summary['AIRCRAFT']=craft
  summary['AUTHORITY']='PILOT_OBSERVATIONS_AND_APPLIED_COMMANDS_ONLY'
  summary['COMPARISON']='PREVIOUS_TICK_ALERT_TO_CURRENT_TICK_COMMAND'
  summary['SCANNER_RAYS_AVAILABLE']=.false
  summary['EVENTS']=.array~new
  maxTick=events['LAST_TICK']
  if outputFile\=='' then do
    opened=stream(outputFile,'C','OPEN WRITE REPLACE')
    if opened\=='READY:' then raise syntax 88.900 array('cannot open audit output:' outputFile opened)
    call lineout outputFile,'aircraft,tick,previous_tick,previous_risk,previous_gpws_pull,forward_requested_mps,climb_requested_mps,classification'
  end
  do t=1 to maxTick
    if \bat~hasIndex(t) then iterate
    b=bat[t]
    if \datatype(b['up_cmd'],'N') | \datatype(b['forward_cmd'],'N') then ,
      raise syntax 88.900 array('invalid archived control tick' t)
    up=b['up_cmd']+0;forward=b['forward_cmd']+0
    summary['COMMAND_ROWS']+=1;summary['LAST_TICK']=t
    if \idx~hasIndex(t-1) then do
      summary['NO_PREVIOUS_TICK']+=1
      iterate
    end
    prev=idx[t-1];risk=prev['RISK'];gpPull=.false
    if gp~hasIndex(t-1) then do
      if pos('PULL UP',gp[t-1]['callouts'])>0 then gpPull=.true
    end
    summary['EVALUATED_NEXT_TICK']+=1
    if risk=='CRITICAL' then summary['CRITICAL_PREVIOUS']+=1
    if gpPull then summary['GPWS_PREVIOUS']+=1
    response=self~classify(risk,gpPull,up)
    summary[response]+=1
    if response\=='NO_CRITICAL_ADVICE' then summary['ALERTED']+=1
    if risk=='UNKNOWN' & \gpPull & forward>5 then summary['FAST_UNCERTAIN']+=1
    e=.directory~new
    e['TICK']=t;e['PREVIOUS_TICK']=t-1;e['PREVIOUS_RISK']=risk
    e['PREVIOUS_GPWS_PULL']=gpPull;e['FORWARD']=forward;e['UP']=up;e['CLASSIFICATION']=response
    summary['EVENTS']~append(e)
    if outputFile\=='' then do
      flag=0;if gpPull then flag=1
      call lineout outputFile,craft||','||t||','||(t-1)||','||risk||','||flag||','||forward||','||up||','||response
    end
  end
  if outputFile\=='' then call stream outputFile,'C','CLOSE'
  return summary
::requires 'Slam450ArchiveObservationReplay.cls'
