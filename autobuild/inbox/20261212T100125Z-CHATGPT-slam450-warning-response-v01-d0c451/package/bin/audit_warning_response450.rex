/* Offline archive warning-response audit. No oracle read. */
parse arg archive outputStem
if archive=='' then do
  say 'USAGE: rexx bin/audit_warning_response450.rex archive_directory [output_stem]'
  exit 2
end
qa=.Slam450WarningResponseAudit~new
 do a over .array~of('A4','A5')
   path=''
   if outputStem\=='' then path=outputStem'_'a'_warning_response.csv'
   stats=qa~run(archive,a,path)
   say a 'commands' stats['COMMAND_ROWS'] 'aligned' stats['EVALUATED_NEXT_TICK'] ,
     'alerts' stats['ALERTED'] 'descents' stats['DESCENT_REQUEST'] ,
     'climbs' stats['CLIMB_REQUEST'] 'level' stats['LEVEL_REQUEST'] ,
     'uncertain-fast' stats['FAST_UNCERTAIN']
 end
exit 0
::requires 'Slam450WarningResponseAudit.cls'
