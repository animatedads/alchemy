/* SLAM 450 v0.2 — observation-only, advisory preflight evidence.
 * Architecture: Tom Dyer. Implementation: ChatGPT GPT-6, 10 Dec 2026.
 * No scene/world, true position, oracle, or direct control authority.
 * Caller supplies only the pilot's OWN optional paid scanner/altimeter readings.
 * Tick is a caller-local, monotonically increasing observation number.
 */
::class Slam450SafetyPreflight public
::method init
  self~reset
::method reset
  expose lastTick lastRange lastAz lastAgl
  lastTick=.nil;lastRange=.nil;lastAz=.nil;lastAgl=.nil
  return .true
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
  codes=.array~new;risk='UNKNOWN';nearest=.nil;nearAz=.nil;ttc=.nil
  scannerPresent=.false;altPresent=.false;valid=0
  fwd=max(0,command[2]+0);sink=command[3]<0
  if scan\==.nil then do
    do ray over scan
      if \ray~isA(.directory) then iterate
      if \ray~hasIndex('HIT') | \ray~hasIndex('AZ') | \ray~hasIndex('RANGE') then iterate
      if \datatype(ray['AZ'],'N') | \datatype(ray['RANGE'],'N') then iterate
      if abs(ray['AZ'])>15 then iterate
      rr=ray['RANGE']+0
      if rr<0 then iterate
      valid+=1
      if \ray['HIT'] then iterate
      if nearest==.nil then do;nearest=rr;nearAz=ray['AZ']+0;end
      else if rr<nearest then do;nearest=rr;nearAz=ray['AZ']+0;end
    end
    if valid>0 then do
      scannerPresent=.true
      risk='OBSERVED_CLEAR'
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
    else codes~append('SCANNER_EMPTY_OR_INVALID')
  end
  else codes~append('SCANNER_UNAVAILABLE')
  if datatype(agl,'N') then do
    altPresent=.true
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
  /* No valid forward rays and no altimeter must never imply clear. */
  if \scannerPresent & \altPresent then risk='UNKNOWN'
  d=.directory~new
  d['RISK']=risk;d['CODES']=codes;d['NEAREST_SCANNER_M']=nearest
  d['NEAREST_AZ_DEG']=nearAz;d['INDICATIVE_TTC_S']=ttc
  d['SCANNER_PRESENT']=scannerPresent;d['ALTIMETER_PRESENT']=altPresent
  d['SCANNER_VALID_RAYS']=valid;d['CRAFT']=craft~upper
  d['CONTROL_UNCHANGED']=command~copy
  d['AUTHORITY']='ONBOARD_SENSOR_ONLY_NOT_ORACLE'
  d['LIMITATION']='ADVISORY_FAN_ONLY_REQUESTED_SPEED_NOT_GROUND_SPEED'
  return d
::method assessObserved
  /* One instance per aircraft. Sample history is cleared when a sensor
   * disappears, so an OFF/ON cycle cannot manufacture a closure trend.
   * Range-rate only when the same azimuth is selected and no significant
   * yaw is requested; different reflector identities are still possible.
   */
  expose lastTick lastRange lastAz lastAgl
  use strict arg tick,command,scan=.nil,agl='OFF',craft='QUAD'
  numeric digits 16
  if \datatype(tick,'N') then raise syntax 88.900 array('observation tick must be numeric')
  if tick<0 then raise syntax 88.900 array('negative observation tick')
  d=self~assess(command,scan,agl,craft)
  codes=d['CODES']
  d['OBSERVED_CLOSING_MPS']=.nil
  d['OBSERVED_TTC_S']=.nil
  d['AGL_CHANGE_MPS']=.nil
  d['PROJECTED_AGL_M']=.nil
  if lastTick\==.nil then do
    if tick<=lastTick then do
      codes~append('NON_MONOTONIC_OBSERVATION')
      d['OBSERVATION_SEQUENCE']='REJECTED'
      return d
    end
  end
  dt=0
  if lastTick\==.nil then dt=tick-lastTick
  d['OBSERVATION_SEQUENCE']='ACCEPTED';d['DT_S']=dt
  if d['SCANNER_PRESENT'] & d['NEAREST_SCANNER_M']\==.nil then do
    here=d['NEAREST_SCANNER_M'];az=d['NEAREST_AZ_DEG']
    if lastRange\==.nil & dt>0 & dt<=5 then do
      if abs(az-lastAz)<=1 & abs(command[1])<=2 then do
        closure=(lastRange-here)/dt
        d['OBSERVED_CLOSING_MPS']=closure
        if closure>0.1 then do
          d['OBSERVED_TTC_S']=here/closure
          if d['OBSERVED_TTC_S']<3 then do
            d['RISK']='CRITICAL';codes~append('OBSERVED_IMMINENT_CLOSURE')
          end
          else if d['OBSERVED_TTC_S']<6 then do
            if d['RISK']\=='CRITICAL' then d['RISK']='CAUTION'
            codes~append('OBSERVED_CLOSURE')
          end
        end
      end
      else codes~append('RANGE_TREND_ABSTAIN_TURN')
    end
    lastRange=here;lastAz=az
  end
  else do;lastRange=.nil;lastAz=.nil;end
  if d['ALTIMETER_PRESENT'] then do
    h=agl+0
    if lastAgl\==.nil & dt>0 & dt<=5 then do
      aglRate=(h-lastAgl)/dt
      d['AGL_CHANGE_MPS']=aglRate
      /* Neither the aircraft's vertical command nor the altimeter trend
       * proves future terrain; this is a one-step extrapolation ONLY. */
      worst=min(aglRate,command[3])
      predicted=h+worst
      d['PROJECTED_AGL_M']=predicted
      if predicted<=6 & h>6 then do
        d['RISK']='CRITICAL';codes~append('CLEARANCE_TREND_CRITICAL')
      end
      else if predicted<10 & h>=10 then do
        if d['RISK']\=='CRITICAL' then d['RISK']='CAUTION'
        codes~append('CLEARANCE_TREND_LOW')
      end
    end
    lastAgl=h
  end
  else lastAgl=.nil
  lastTick=tick
  return d
