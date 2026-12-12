/* Full original v0.92 Haiku flight; ONLY AFTER audits use independent
 * race_out_events.csv to score crashes. Auditor itself knows no outcome.
 */
n=0;bad=0
base=value('SLAM450_ARCHIVE_DIR',,'ENVIRONMENT')
if base=='' then base='../../oorexx_slam450_v0.92/evidence/v092_races/v92D_haiku_wing_seat_45046'
model=.Slam450WarningResponseAudit~new
a4=model~run(base,'A4');a5=model~run(base,'A5')
call check a4['COMMAND_ROWS']==173,'A4 full applied command ledger'
call check a5['COMMAND_ROWS']==81,'A5 full applied command ledger'
call check a4['AUTHORITY']=='PILOT_OBSERVATIONS_AND_APPLIED_COMMANDS_ONLY','A4 authority'
call check a5['AUTHORITY']=='PILOT_OBSERVATIONS_AND_APPLIED_COMMANDS_ONLY','A5 authority'
call check a4['SCANNER_RAYS_AVAILABLE']==.false,'A4 no reconstructed scanner rays'
call check a5['SCANNER_RAYS_AVAILABLE']==.false,'A5 no reconstructed scanner rays'
/* Check precise late-window temporal associations. */
a5Alert=0;a5Down=0;a5Up=0;a5Gp=0
 do e over a5['EVENTS']
  if e['TICK']>=68 & e['TICK']<=80 then do
    a5Alert+=1
    if e['CLASSIFICATION']=='DESCENT_REQUEST' then a5Down+=1
    if e['CLASSIFICATION']=='CLIMB_REQUEST' then a5Up+=1
    if e['PREVIOUS_GPWS_PULL'] then a5Gp+=1
  end
 end
call check a5Alert==13,'13 A5 next-turn comparisons after tick67 warning'
call check a5Down==10,'10 A5 descent requests following critical observations'
call check a5Up==3,'3 A5 climb requests following critical observations'
call check a5Gp>=8,'repeated original GPWS PULL UP text before A5 collision'
a4Late=0;a4Alert=0;a4Uncertain=0
 do e over a4['EVENTS']
  if e['TICK']>=157 & e['TICK']<=169 then do
    a4Late+=1
    if e['CLASSIFICATION']\=='NO_CRITICAL_ADVICE' then a4Alert+=1
    if e['PREVIOUS_RISK']=='UNKNOWN' & e['FORWARD']>5 then a4Uncertain+=1
  end
 end
call check a4Late==13,'13 A4 late next-turn comparisons'
call check a4Alert==0,'A4 no late critical alert from available instrumentation'
call check a4Uncertain==13,'A4 clearance remains unknown at fast requested forward speed'
/* Independent outcome check happens after two pilot-only audit runs. */
crash4=0;crash5=0;file=base'/race_out_events.csv'
if stream(file,'C','QUERY EXISTS')=='' then do;say 'FAIL missing outcome file:' file;exit 1;end
 do while lines(file)>0
  line=linein(file)
  parse var line tick ',' aircraft ',' team ',' event
  if event=='CRASHED_SCENE' then do
    if aircraft=='A4' then crash4=tick+0
    if aircraft=='A5' then crash5=tick+0
  end
 end
call stream file,'C','CLOSE'
call check crash4==173,'A4 independent crash event at tick 173'
call check crash5==81,'A5 independent crash event at tick 81'
call check 81-67==14,'warning-to-crash elapsed tick count (NOT causal proof)'
if bad>0 then do;say 'TEST_WARNING_RESPONSE_FULL FAIL' bad '/' n;exit 1;end
say 'TEST_WARNING_RESPONSE_FULL PASS' n
say 'A5 after tick67 critical warning: descending 10, climbing 3 (ticks 68..80)'
say 'A4 late unknown clearance: 13 fast next-turn comparisons, 0 critical alerts'
exit 0
check:
 n+=1
 parse arg ok,label
 if \ok then do;bad+=1;say 'FAIL:' label;end
 return
::requires 'Slam450WarningResponseAudit.cls'
