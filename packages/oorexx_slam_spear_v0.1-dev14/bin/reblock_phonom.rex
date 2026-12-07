/* Preserve the original rolling overlap ownership when using the separate
   phone-to-English stage. All source phone interval times must match. */
parse arg original joint expectedMs output
if original=='' | joint=='' | output=='' | output==original | output==joint | \datatype(expectedMs,'W') then exit 2
numeric digits 18
a=.SpearFields~readRows(original,.SpearPhoneFile~header)
b=.SpearFields~readRows(joint,.SpearPhoneFile~header)
if a[2]~items>0 | b[2]~items>0 | a[1]~items\=b[1]~items | a[1]~items=0 then exit 3
f=.stream~new(output)
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout(.SpearPhoneFile~header)
l=0
do i=1 to a[1]~items
  r=a[1][i]; q=b[1][i]
  if r['start_ms']\=q['start_ms'] | r['end_ms']\=q['end_ms'] | r['start_ms']\=l then exit 3
  f~lineout(.array~of(r['chunk_start_ms'],r['chunk_end_ms'],r['start_ms'],r['end_ms'],q['phone'])~toString('L','09'x))
  l=r['end_ms']
end
if l\=expectedMs then exit 3
f~close
::requires 'lib/phonetic.cls'
