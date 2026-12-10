/* Actual v0.92 flight observation column projections; native ooRexx test.
 * No pilot control edits, no truth, no scanner ray reconstruction. */
checks=0;failures=0
base='tests/fixtures/v92D_window'
if arg(1)\=='' then base=arg(1)
a5=(.Slam450ArchiveObservationReplay~new(base,'A5'))~run
call check a5['ROWS']==17,'A5 exact 17 archived tick rows'
call check a5['RADIO_USED']==17,'A5 17 measured AGL observations'
call check a5['FIRST_CRITICAL']==67,'A5 first critical at tick 67'
call check a5['LAST_CRITICAL']==80,'A5 final critical at tick 80'
call check a5['SCANNER_RAW_AVAILABLE']==.false,'no reconstructed scanner azimuth'
call check a5['AUTHORITY']=='ARCHIVED_PILOT_SENSOR_REPORTS_ONLY','no oracle'
a4=(.Slam450ArchiveObservationReplay~new(base,'A4'))~run
call check a4['ROWS']==14,'A4 exact 14 archived tick rows'
call check a4['RADIO_USED']==14,'A4 14 measured AGL observations'
call check a4['CRITICAL']==0,'A4 final AGL reports provide no critical indication'
call check a4['UNKNOWN']==14,'A4 altimeter-only does not establish scene safety'
call check a4['SCANNER_RAW_AVAILABLE']==.false,'A4 scanner unavailable'
call check a4['FIRST_CRITICAL']==.nil,'no false imminent collision claim'
/* An existing destination MUST be overwritten, not appended on replay. */
output='tests/fixture_preflight_replay_tmp.csv'
d=(.Slam450ArchiveObservationReplay~new(base,'A5'))~run(output)
call check countLines(output)==18,'first replay writes 17 records and header'
d=(.Slam450ArchiveObservationReplay~new(base,'A5'))~run(output)
call check countLines(output)==18,'second replay overwrites without duplicating'
first=linein(output);call check first~left(8)=='aircraft','recorded header present'
call stream output,'C','CLOSE'
if failures>0 then do
  say 'TEST_ARCHIVE_FIXTURE450 FAIL' failures '/' checks
  exit 1
end
say 'TEST_ARCHIVE_FIXTURE450 PASS' checks
exit 0
check:
  checks+=1
  parse arg ok,why
  if \ok then do
    say 'FAIL:' why
    failures+=1
  end
  return
countLines: procedure
  use arg file
  n=0
  do while lines(file)>0
    ignore=linein(file)
    n+=1
  end
  call stream file,'C','CLOSE'
  return n
::requires 'Slam450ArchiveObservationReplay.cls'
