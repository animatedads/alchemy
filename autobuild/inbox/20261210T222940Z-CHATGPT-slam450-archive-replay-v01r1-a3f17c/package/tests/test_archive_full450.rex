/* Replay actual v0.92 archived ONBOARD sensor reports; only then score
 * against a separate, post-flight collision event file.
 * The decision model itself never sees this event file or the oracle.
 */
checks=0;failures=0
base=value('SLAM450_ARCHIVE_DIR',,'ENVIRONMENT')
if base=='' then base='../../oorexx_slam450_v0.92/evidence/v092_races/v92D_haiku_wing_seat_45046'
a4=(.Slam450ArchiveObservationReplay~new(base,'A4'))~run
a5=(.Slam450ArchiveObservationReplay~new(base,'A5'))~run
call check a4['ROWS']==173,'A4 full 173 applied commands'
call check a5['ROWS']==81,'A5 full 81 applied commands'
call check a4['SCANNER_RAW_AVAILABLE']==.false,'A4 no raw scanner rays'
call check a5['SCANNER_RAW_AVAILABLE']==.false,'A5 no raw scanner rays'
call check a5['RADIO_USED']>60,'A5 uses actual recorded radio alt observations'
call check a4['RADIO_USED']>150,'A4 uses actual recorded radio alt observations'
/* Verify scored events AFTER replay; no event data is provided to either
 * independent pilot-state instance. */
crash4=0;crash5=0
file=base'/race_out_events.csv'
if stream(file,'C','QUERY EXISTS')=='' then do
  say 'FAIL missing independent outcome record:' file;exit 1
end
do while lines(file)>0
  l=linein(file)
  parse var l tick ',' pilot ',' team ',' event
  if event=='CRASHED_SCENE' then do
    if pilot=='A4' then crash4=tick+0
    if pilot=='A5' then crash5=tick+0
  end
end
call stream file,'C','CLOSE'
call check crash4==173,'archived independent A4 crash at 173'
call check crash5==81,'archived independent A5 crash at 81'
crit5=0;lastRisk5='';nearest4=''
do e over a5['EVENTS']
  if e['TICK']==80 then lastRisk5=e['RISK']
  if e['TICK']>=67 & e['TICK']<crash5 & e['RISK']=='CRITICAL' then crit5+=1
end
call check crit5>=10,'A5 repeated low-altitude critical before crash'
call check lastRisk5=='CRITICAL','A5 last available observation critical'
crit4=0;count4=0
 do e over a4['EVENTS']
  if e['TICK']>=156 & e['TICK']<=169 then do
    count4+=1
    if e['RISK']=='CRITICAL' then crit4+=1
  end
 end
call check count4==14,'A4 has 14 late radio observations'
call check crit4==0,'A4 no late critical on available sensor data'
say 'ARCHIVE_REPLAY A5 low-alt critical ticks before collision:' crit5 'last-risk' lastRisk5
say 'ARCHIVE_REPLAY A4 late sensor-only critical ticks:' crit4 '(scanner raw unavailable)'
if failures>0 then do
  say 'TEST_ARCHIVE_FULL450 FAIL' failures '/' checks;exit 1
end
say 'TEST_ARCHIVE_FULL450 PASS' checks
exit 0
check:
  checks+=1
  parse arg ok,why
  if \ok then do;failures+=1;say 'FAIL:' why;end
  return
::requires 'Slam450ArchiveObservationReplay.cls'
