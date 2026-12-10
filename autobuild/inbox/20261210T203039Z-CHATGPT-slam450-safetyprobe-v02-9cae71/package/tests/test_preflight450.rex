/* v0.2 native regression; independent sensor state per pilot. */
failures=0;checks=0
p=.Slam450SafetyPreflight~new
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
a=p~assess(.array~of(0,2.5,-0.3,0),.nil,2.6,'QUAD')
call expect a['RISK']=='CRITICAL','water low and descending'
call expect has(a,'LOW_AND_DESCENDING'),'descent evidence'
a=p~assess(.array~of(0,1,0,0),.nil,0.8,'QUAD')
call expect a['RISK']=='CRITICAL','deck clearance 0.8m'
a=p~assess(.array~of(5,1,0,0),selfScan(-1),30,'QUAD')
call expect a['RISK']=='OBSERVED_CLEAR','successful approach no scanner return'
call expect a['NEAREST_SCANNER_M']==.nil,'no fictitious obstacle'
a=p~assess(.array~of(0,3,0,0),selfScan(27),'OFF','FIXED_WING')
call expect a['RISK']=='CAUTION','visible remote obstacle'
call expect a['ALTIMETER_PRESENT']==.false,'unavailable altitude preserved'
call expect a['CRAFT']=='FIXED_WING','craft identity retained'
a=p~assess(.array~of(0,3,0,0),selfScan(29),20)
call expect a['INDICATIVE_TTC_S']>9,'requested-speed TTC estimate'
call expect a['AUTHORITY']=='ONBOARD_SENSOR_ONLY_NOT_ORACLE','authority declaration'
a=p~assess(.array~of(0,2,0,0),.array~new,'OFF')
call expect a['RISK']=='UNKNOWN','empty scanner is not clear'
call expect has(a,'SCANNER_EMPTY_OR_INVALID'),'empty scanner explicit'
call expect a['SCANNER_PRESENT']==.false,'empty scanner no sensor evidence'
/* Temporal sensor history */
p~reset
cmd=.array~of(0,4,0,0)
a=p~assessObserved(1,cmd,selfScan(40),25)
call expect a['OBSERVED_CLOSING_MPS']==.nil,'first scan no speed inference'
a=p~assessObserved(2,cmd,selfScan(33),25)
call expect a['OBSERVED_CLOSING_MPS']==7,'range closing observed'
call expect a['OBSERVED_TTC_S']>4 & a['OBSERVED_TTC_S']<5,'closing TTC correct'
call expect has(a,'OBSERVED_CLOSURE'),'closing caution recorded'
a=p~assessObserved(3,cmd,selfScan(13),25)
call expect a['RISK']=='CRITICAL','imminent obstacle after closure'
call expect has(a,'OBSERVED_IMMINENT_CLOSURE'),'imminent closure code'
a=p~assessObserved(4,.array~of(15,4,0,0),selfScan(12),25)
call expect a['OBSERVED_CLOSING_MPS']==.nil,'turning abstains from range trend'
call expect has(a,'RANGE_TREND_ABSTAIN_TURN'),'turn uncertainty explicit'
/* Instrument OFF resets temporal history; no cached obstacle is invented. */
a=p~assessObserved(5,cmd,.nil,'OFF')
call expect a['RISK']=='UNKNOWN','switched off yields unknown'
a=p~assessObserved(6,cmd,selfScan(2),'OFF')
call expect a['OBSERVED_CLOSING_MPS']==.nil,'sensor restart no stale closure'
/* Radio trend does not require an absolute position. */
p~reset
a=p~assessObserved(1,.array~of(0,1,-1,0),.nil,18)
a=p~assessObserved(2,.array~of(0,1,-1,0),.nil,12)
call expect a['AGL_CHANGE_MPS']==-6,'measured AGL trend'
call expect a['PROJECTED_AGL_M']==6,'projected one-step AGL'
call expect a['RISK']=='CRITICAL','terrain rise critical while >6m'
call expect has(a,'CLEARANCE_TREND_CRITICAL'),'ground trend code'
a=p~assessObserved(2,.array~of(0,1,-1,0),.nil,11)
call expect a['OBSERVATION_SEQUENCE']=='REJECTED','nonmonotonic observation rejected'
a=p~assessObserved(3,.array~of(0,1,-1,0),.nil,11)
call expect a['AGL_CHANGE_MPS']==-1,'bad frame did not poison trend'
/* Independent pilot histories: no accidental sharing */
p1=.Slam450SafetyPreflight~new;p2=.Slam450SafetyPreflight~new
p1~assessObserved(1,cmd,selfScan(40),25)
p2~assessObserved(1,cmd,selfScan(5),5)
a=p1~assessObserved(2,cmd,selfScan(35),25)
call expect a['OBSERVED_CLOSING_MPS']==5,'pilot1 trend independent'
a=p2~assessObserved(2,cmd,selfScan(8),6)
call expect a['OBSERVED_CLOSING_MPS']==-3,'pilot2 trend independent'
call expect a['AGL_CHANGE_MPS']==1,'pilot2 ground trend independent'
if failures>0 then do;say 'TEST_PREFLIGHT450 FAIL' failures '/' checks;exit 1;end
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
