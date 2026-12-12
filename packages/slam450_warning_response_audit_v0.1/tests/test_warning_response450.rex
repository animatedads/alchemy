/* Fixture from exact original v0.92 archived A4 and A5 sensor columns. */
n=0;fail=0
base=value('SLAM450_FIXTURE_DIR',,'ENVIRONMENT')
if base=='' then base='../replay_v01/tests/fixtures/v92D_window'
qa=.Slam450WarningResponseAudit~new
call check qa~classify('CRITICAL',.false,-0.3)=='DESCENT_REQUEST','critical alert followed by requested descent'
call check qa~classify('CAUTION',.true,0.6)=='CLIMB_REQUEST','GPWS prior pull-up followed by requested climb'
call check qa~classify('CRITICAL',.false,0)=='LEVEL_REQUEST','critical followed by level request'
call check qa~classify('UNKNOWN',.false,-1)=='NO_CRITICAL_ADVICE','unknown does not invent a pull-up'
call check qa~classify('OBSERVED_CLEAR',.true,0.1)=='CLIMB_REQUEST','GPWS warning retained separately from preflight'
a5=qa~run(base,'A5')
a4=qa~run(base,'A4')
call check a5['COMMAND_ROWS']==17,'A5 17 command rows'
call check a5['EVALUATED_NEXT_TICK']==16,'A5 16 next-turn comparisons'
call check a5['NO_PREVIOUS_TICK']==1,'A5 first local tick excluded without fabricated prior'
call check a5['ALERTED']>8,'A5 substantial critical warning follow-on'
call check a5['DESCENT_REQUEST']>4,'A5 continued to request descents following alerts'
call check a5['CLIMB_REQUEST']>0,'A5 did attempt some climbs after alerts'
call check a5['AUTHORITY']=='PILOT_OBSERVATIONS_AND_APPLIED_COMMANDS_ONLY','authority is offline pilot data'
call check a4['COMMAND_ROWS']==14,'A4 14 command rows'
call check a4['EVALUATED_NEXT_TICK']==13,'A4 13 aligned observations'
call check a4['ALERTED']==0,'A4 has no identified critical warning in final window'
call check a4['FAST_UNCERTAIN']==13,'A4 forward commands with unknown clearance'
call check a4['SCANNER_RAYS_AVAILABLE']==.false,'no invented scanner ray set'
output='tests/warning_response_fixture_tmp.csv'
t=qa~run(base,'A5',output)
call check countLines(output)==17,'fixture output rows + header'
t=qa~run(base,'A5',output)
call check countLines(output)==17,'output replaced, not appended'
call stream output,'C','CLOSE'
if fail>0 then do;say 'TEST_WARNING_RESPONSE FAIL' fail '/' n;exit 1;end
say 'TEST_WARNING_RESPONSE PASS' n
exit 0
check:
  n+=1
  parse arg good,reason
  if \good then do;fail+=1;say 'FAIL:' reason;end
  return
countLines: procedure
  use arg file
  count=0
  do while lines(file)>0
    unused=linein(file);count+=1
  end
  call stream file,'C','CLOSE'
  return count
::requires 'Slam450WarningResponseAudit.cls'
