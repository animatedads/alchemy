/* Generate native advisory telemetry. Does not read crash/oracle files. */
parse arg archive dest
if archive=='' | dest=='' then do
  say 'Usage: rexx bin/replay_archive450.rex ARCHIVE_DIR OUTPUT_PREFIX'
  exit 2
end
 do id over .array~of('A4','A5')
  file=dest'_'id'_preflight.csv'
  d=(.Slam450ArchiveObservationReplay~new(archive,id))~run(file)
  say id 'rows='d['ROWS'] 'radio='d['RADIO_USED'] 'critical='d['CRITICAL'] 'caution='d['CAUTION'] 'unknown='d['UNKNOWN']
  say 'WROTE' file
 end
exit 0
::requires 'Slam450ArchiveObservationReplay.cls'
