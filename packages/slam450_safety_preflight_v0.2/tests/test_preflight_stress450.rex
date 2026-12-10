/* Deterministic 3-pilot sensor-only replay, no geometry or referee imports. */
numeric digits 16
fails=0;checks=0
pilots=.array~of(.Slam450SafetyPreflight~new,.Slam450SafetyPreflight~new,.Slam450SafetyPreflight~new)
valid='UNKNOWN OBSERVED_CLEAR CAUTION CRITICAL'
do tick=1 to 300
  do id=1 to 3
    c=.array~of(0,2+id,0,0)
    if tick//23=0 then c[1]=15
    if tick//29=0 then c[3]=-1
    scan=.nil;agl='OFF'
    if (tick+id)//7\=0 then do
      scan=.array~new
      d=.directory~new
      d['AZ']=0;d['EL']=0;d['HIT']=.true
      d['RANGE']=max(1,60-(tick//61)-id)
      scan~append(d)
    end
    if (tick+id)//11\=0 then agl=max(1,20-(tick//21)/3)
    r=pilots[id]~assessObserved(tick,c,scan,agl)
    call check wordpos(r['RISK'],valid)>0,'risk vocabulary'
    call check r['CONTROL_UNCHANGED'][2]==c[2],'command unchanged'
    call check r['OBSERVATION_SEQUENCE']=='ACCEPTED','monotonic step accepted'
    if scan==.nil then do
      call check r['SCANNER_PRESENT']==.false,'scanner OFF is unavailable'
      call check r['OBSERVED_CLOSING_MPS']==.nil,'OFF range has no closure'
    end
    if agl=='OFF' then call check r['ALTIMETER_PRESENT']==.false,'altimeter OFF unavailable'
    if r['OBSERVED_TTC_S']\==.nil then call check r['OBSERVED_TTC_S']>=0,'nonnegative TTC'
  end
end
if fails>0 then do;say 'TEST_PREFLIGHT_STRESS450 FAIL' fails '/' checks;exit 1;end
say 'TEST_PREFLIGHT_STRESS450 PASS' checks 'checks across 900 independent observations'
exit 0
check:
  checks+=1
  parse arg ok,label
  if \ok then do;fails+=1;say 'FAIL:' label;end
  return
::requires 'Slam450SafetyPreflight.cls'
