/* Native ooRexx test: only synthetic onboard sensor observations. */
failures=0;checks=0
p=.Slam450SafetyPreflight~new
/* Avoid adding an oracle coordinate, collision query or scene reference. */
cmd=.array~of(0,5,2,0)
a=p~assess(cmd,selfScan(7),3,'QUAD')
call expect a['RISK']=='CRITICAL','hill close obstacle / climbing'
call expect has(a,'CLOSE_SCANNER_RETURN'),'hill obstacle cue'
call expect a['CONTROL_UNCHANGED'][3]==2,'never alter controls'
cmd=.array~of(0,7,-1,0)
a=p~assess(cmd,selfScan(18),8,'QUAD')
call expect a['RISK']=='CRITICAL','hill descent / 18m at 7mps'
a=p~assess(cmd,.nil,'OFF','QUAD')
call expect a['RISK']=='UNKNOWN','hidden target + instruments off = unknown'
call expect has(a,'SCANNER_UNAVAILABLE'),'scanner off means no invented distance'
cmd=.array~of(0,2.5,-0.3,0)
a=p~assess(cmd,.nil,2.6,'QUAD')
call expect a['RISK']=='CRITICAL','water low and descending'
call expect has(a,'LOW_AND_DESCENDING'),'descent evidence'
a=p~assess(.array~of(0,1,0,0),.nil,0.8,'QUAD')
call expect a['RISK']=='CRITICAL','deck clearance 0.8m'
a=p~assess(.array~of(5,1,0,0),selfScan(-1),30,'QUAD')
call expect a['RISK']=='OBSERVED_CLEAR','successful approach scanner no return'
call expect a['NEAREST_SCANNER_M']==.nil,'no fictitious obstacle'
a=p~assess(.array~of(0,3,0,0),selfScan(27),'OFF','FIXED_WING')
call expect a['RISK']=='CAUTION','visible remote obstacle'
call expect a['ALTIMETER_PRESENT']==.false,'unavailable altitude preserved'
call expect a['CRAFT']=='FIXED_WING','craft identity retained'
a=p~assess(.array~of(0,3,0,0),selfScan(29),20)
call expect a['INDICATIVE_TTC_S']>9,'TTC derived from requested speed only'
call expect a['AUTHORITY']=='ONBOARD_SENSOR_ONLY_NOT_ORACLE','authority declaration'
if failures>0 then do; say 'TEST_PREFLIGHT450 FAIL' failures '/' checks;exit 1;end
say 'TEST_PREFLIGHT450 PASS' checks
exit 0
has: procedure
  use arg d,code
  do x over d['CODES'];if x==code then return 1;end
  return 0
expect:
  checks+=1
  parse arg value,label
  if \value then do;failures+=1;say 'FAIL:' label;end
  return
selfScan: procedure
  use arg range
  a=.array~new
  do az=-15 to 15 by 5
    d=.directory~new;d['AZ']=az;d['EL']=0;d['HIT']=.false;d['RANGE']=60
    if az==0 & range>=0 then do;d['HIT']=.true;d['RANGE']=range;end
    a~append(d)
  end
  return a
::requires 'Slam450SafetyPreflight.cls'
