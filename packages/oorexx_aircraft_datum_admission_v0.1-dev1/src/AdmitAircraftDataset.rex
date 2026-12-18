/* Internal entry point. The shell wrapper stages and hashes the input. */
parse arg manifestPath dataPath digest
signal on syntax name rejected
m=.stream~new(manifestPath)
if m~open('read')\=='READY:' then raise syntax 88.900 array('manifest unreadable')
header=m~linein
tab='09'x
if header\=='source_id'||tab||'height_datum'||tab||'time_basis'||tab||'sha256'||tab||'evidence_id' then raise syntax 88.900 array('manifest schema')
manifest=m~linein
if m~lines>0 then raise syntax 88.900 array('extra manifest rows')
m~close
d=.stream~new(dataPath)
if d~open('read')\=='READY:' then raise syntax 88.900 array('dataset unreadable')
data=''
do while d~lines>0
  data=data||d~linein||'0a'x
  if data~length>20000000 then raise syntax 88.900 array('dataset size limit')
end
d~close
rows=.AircraftDatumAdmission~admit(manifest,digest,data)
do row over rows
  say row
end
exit 0
rejected:
  .error~say('REJECT:' condition('D') 'at line' sigl)
  exit 2
::requires 'AircraftDatumAdmission.cls'
