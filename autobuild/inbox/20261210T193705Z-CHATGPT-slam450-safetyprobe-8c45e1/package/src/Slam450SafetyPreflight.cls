/* SLAM 450 read-only preflight risk evidence v0.1.
 * Architecture: Tom Dyer. Implementation: ChatGPT GPT-6, 10 Dec 2026.
 * This component does NOT command aircraft or inspect the referee/world.
 * Inputs are an aircraft's requested controls and its own optional scanner
 * and radio-altimeter observations, both charged by existing SLAM rules.
 * Range-derived TTC is indicative only: requested speed is not ground speed.
 */
::class Slam450SafetyPreflight public
::method assess
  use strict arg command,scan=.nil,agl='OFF',craft='QUAD'
  numeric digits 16
  if \command~isA(.array) then raise syntax 88.900 array('preflight command must be an array')
  if command~items<3 then raise syntax 88.900 array('preflight requires yaw, forward, climb')
  do i=1 to 3
    if \datatype(command[i],'N') then raise syntax 88.900 array('non-numeric preflight command')
  end
  if scan\==.nil then do
    if \scan~isA(.array) then raise syntax 88.900 array('scanner observation must be an array or .nil')
  end
  codes=.array~new
  risk='UNKNOWN';nearest=.nil;ttc=.nil;scannerPresent=.false
  fwd=max(0,command[2]+0);sink=command[3]<0
  /* A single range report cannot give real ground velocity or wind. */
  if scan\==.nil then do
    scannerPresent=.true
    risk='OBSERVED_CLEAR'
    do ray over scan
      if \ray~isA(.directory) then iterate
      if \ray~hasIndex('HIT') then iterate
      if \ray~hasIndex('AZ') then iterate
      if \ray~hasIndex('RANGE') then iterate
      if \ray['HIT'] then iterate
      if \datatype(ray['AZ'],'N') then iterate
      if \datatype(ray['RANGE'],'N') then iterate
      if abs(ray['AZ'])>15 then iterate
      rr=ray['RANGE']+0
      if rr<0 then iterate
      if nearest==.nil then nearest=rr
      else nearest=min(nearest,rr)
    end
    if nearest\==.nil then do
      ttc=nearest/max(0.1,fwd)
      if nearest<=max(10,3*fwd+2) then do
        risk='CRITICAL';codes~append('CLOSE_SCANNER_RETURN')
      end
      else do
        risk='CAUTION';codes~append('SCANNER_RETURN')
      end
    end
    else codes~append('NO_RETURN_IN_SCANNER_FAN')
  end
  else codes~append('SCANNER_UNAVAILABLE')
  aglPresent=.false
  if datatype(agl,'N') then do
    aglPresent=.true
    h=agl+0
    if h<0 then do
      risk='CRITICAL';codes~append('RADIO_ALT_BELOW_SURFACE')
    end
    else if h<=6 then do
      risk='CRITICAL';codes~append('RADIO_ALT_CRITICAL')
      if sink then codes~append('LOW_AND_DESCENDING')
    end
    else if h<10 then do
      if risk\=='CRITICAL' then risk='CAUTION'
      codes~append('LOW_RADIO_ALT')
      if sink then codes~append('DESCENT_AT_LOW_ALTITUDE')
    end
  end
  else codes~append('ALTIMETER_UNAVAILABLE')
  /* Missing instruments never establish that a route is safe. */
  if \scannerPresent & \aglPresent then risk='UNKNOWN'
  else if \scannerPresent & risk=='OBSERVED_CLEAR' then do
    risk='UNKNOWN';codes~append('UNOBSERVED_FORWARD_ARC')
  end
  d=.directory~new
  d['RISK']=risk;d['CODES']=codes
  d['NEAREST_SCANNER_M']=nearest
  d['INDICATIVE_TTC_S']=ttc
  d['SCANNER_PRESENT']=scannerPresent
  d['ALTIMETER_PRESENT']=aglPresent
  d['CRAFT']=craft~upper
  d['CONTROL_UNCHANGED']=command~copy
  d['AUTHORITY']='ONBOARD_SENSOR_ONLY_NOT_ORACLE'
  d['LIMITATION']='ADVISORY_ONLY_REQUESTED_SPEED_NOT_GROUND_SPEED'
  return d
