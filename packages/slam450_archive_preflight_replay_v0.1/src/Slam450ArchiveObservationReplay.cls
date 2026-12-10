/* SLAM 450 archived ONBOARD OBSERVATION replayer v0.1.
 * Architecture: Tom Dyer. Implementation: ChatGPT GPT-6, Dec 2026.
 * No oracle, scene, truth or collision information enters this class.
 * The v0.92 race archive retained radio-altimeter readings in GPWS
 * callouts, but NOT the full scanner rays. Do not reconstruct them from
 * nearest-range summaries: the nearest ray's azimuth is unavailable.
 * All output is advisory and never overwrites archived control commands.
 */
::class Slam450ArchiveObservationReplay public
::method init
  expose directory craft
  use strict arg archiveDirectory,craftId
  directory=archiveDirectory~strip('T','/')
  craft=craftId~upper
  if craft\=='A4' & craft\=='A5' then raise syntax 88.900 array('expected archived aircraft A4 or A5')
::method readRows private
  /* Deliberately allowlisted input filenames from a known archive.
     Quoted CSV fields aren't present in these three telemetry tables. */
  expose directory craft
  use strict arg kind
  path=directory'/race_'craft'_'kind'.csv'
  if stream(path,'C','QUERY EXISTS')=='' then raise syntax 88.900 array('missing archived telemetry:' path)
  rows=.directory~new
  head=linein(path)
  cols=head~makeArray(',')
  if cols~items<2 | cols[1]\=='tick' then raise syntax 88.900 array('bad telemetry header:' path)
  do while lines(path)>0
    line=linein(path)
    if line=='' then iterate
    vals=line~makeArray(',')
    if vals~items<cols~items then raise syntax 88.900 array('incomplete telemetry:' path)
    if \datatype(vals[1],'W') then raise syntax 88.900 array('non-integer tick:' path)
    tick=vals[1]+0
    row=.directory~new
    do j=1 to cols~items
      row[cols[j]~strip]=vals[j]~strip
    end
    if rows~hasIndex(tick) then raise syntax 88.900 array('duplicate tick in:' path)
    rows[tick]=row
  end
  call stream path,'C','CLOSE'
  return rows
::method radioFrom private
  use strict arg callouts
  posn=pos('RADIO ALT ',callouts)
  if posn=0 then return 'OFF'
  value=word(substr(callouts,posn+10),1)
  if \datatype(value,'N') then return 'OFF'
  return value+0
::method joinCodes private
  use strict arg a
  s=''
  do c over a
    if s\=='' then s=s'|'
    s=s||c
  end
  return s
::method run
  expose directory craft
  use strict arg outputFile=''
  numeric digits 16
  bat=self~readRows('battery')
  power=self~readRows('sensor_power')
  gpws=self~readRows('gpws')
  model=.Slam450SafetyPreflight~new
  maxTick=0
  do k over bat~allIndexes
    if k>maxTick then maxTick=k
  end
  if maxTick<1 then raise syntax 88.900 array('no battery command rows')
  sum=.directory~new
  sum['ROWS']=0;sum['RADIO_USED']=0;sum['RADIO_MISSING']=0
  sum['CRITICAL']=0;sum['CAUTION']=0;sum['UNKNOWN']=0
  sum['FIRST_CRITICAL']=.nil;sum['LAST_CRITICAL']=.nil
  sum['LAST_TICK']=0;sum['EVENTS']=.array~new
  if outputFile\=='' then do
    opened=stream(outputFile,'C','OPEN WRITE REPLACE')
    if opened\=='READY:' then raise syntax 88.900 array('cannot open replay output:' outputFile opened)
    call lineout outputFile,'aircraft,tick,risk,radio_alt_m,scanner_raw_available,reason_codes'
  end
  do tick=1 to maxTick
    if \bat~hasIndex(tick) then iterate
    b=bat[tick]
    yaw=b['yaw_cmd'];forward=b['forward_cmd'];up=b['up_cmd'];side=b['side_cmd']
    if \datatype(yaw,'N') | \datatype(forward,'N') | \datatype(up,'N') | \datatype(side,'N') then ,
      raise syntax 88.900 array('non-numeric archived flight command at tick' tick)
    cmd=.array~of(yaw+0,forward+0,up+0,side+0)
    agl='OFF'
    sensorOn=.false
    if power~hasIndex(tick) then do
      p=power[tick]
      if p['altimeter_on']=='1' then sensorOn=.true
    end
    if sensorOn then do
      if gpws~hasIndex(tick) then do
        agl=self~radioFrom(gpws[tick]['callouts'])
      end
      if datatype(agl,'N') then sum['RADIO_USED']+=1
      else sum['RADIO_MISSING']+=1
    end
    /* Scanner data is NOT available in the archive. We cannot invent rays
       from prose callouts, even if scanner power is recorded as ON. */
    airframe='QUAD'
    if b~hasIndex('airframe') then airframe=b['airframe']
    d=model~assessObserved(tick,cmd,.nil,agl,airframe)
    risk=d['RISK'];sum['ROWS']+=1;sum['LAST_TICK']=tick
    if risk=='CRITICAL' then do
      sum['CRITICAL']+=1
      if sum['FIRST_CRITICAL']==.nil then sum['FIRST_CRITICAL']=tick
      sum['LAST_CRITICAL']=tick
    end
    else if risk=='CAUTION' then sum['CAUTION']+=1
    else if risk=='UNKNOWN' then sum['UNKNOWN']+=1
    s=self~joinCodes(d['CODES'])
    e=.directory~new;e['TICK']=tick;e['RISK']=risk;e['REASONS']=s;e['AGL']=agl
    sum['EVENTS']~append(e)
    if outputFile\=='' then do
      shown='';if datatype(agl,'N') then shown=agl
      csv=craft||','||tick||','||risk||','||shown||',0,'||s
      call lineout outputFile,csv
    end
  end
  if outputFile\=='' then call stream outputFile,'C','CLOSE'
  sum['AUTHORITY']='ARCHIVED_PILOT_SENSOR_REPORTS_ONLY'
  sum['SCANNER_RAW_AVAILABLE']=.false
  return sum
::requires 'Slam450SafetyPreflight.cls'
