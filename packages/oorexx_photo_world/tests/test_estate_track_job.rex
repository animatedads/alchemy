/* Exercise the actual handed package loader, and compare split/replayed
 * output with serial output. This is not a Grid Emulator execution. */
numeric digits 50
source='../estate/SurveyTrackJob.cls'
body=.stream~new(source)~arrayIn
pkg=.Package~new('SurveyTrackJob',body)
cls=pkg~findClass('SurveyTrackJob')
data=.stream~new('../estate/tracks.txt')~charIn(,chars('../estate/tracks.txt'))
job=cls~new(data,1)
if job~steps<>8 then raise syntax 93.900 array('eight fixture rows',job~steps)
serial=job~zero
reverse=job~zero
do i=1 to job~steps
  serial=job~add(serial,job~compute(i))
end
do i=job~steps to 1 by -1
  reverse=job~add(reverse,job~compute(i))
end
if serial\==reverse then raise syntax 93.900 array('order-independent merge',reverse)
if job~report(serial)\==job~report(reverse) then raise syntax 93.900 array('canonical report',reverse)
inputRows=data~makeArray('0a'x)
leftData=''; rightData=''
do i=1 to 8
  if i<=4 then leftData=leftData||inputRows[i]||'0a'x
  else rightData=rightData||inputRows[i]||'0a'x
end
leftJob=cls~new(leftData,2); rightJob=cls~new(rightData,2)
partitioned=job~add(leftJob~compute(1),rightJob~compute(2))
partitioned=job~add(partitioned,leftJob~compute(2))
partitioned=job~add(partitioned,rightJob~compute(1))
if serial\==partitioned then raise syntax 93.900 array('partitioned result equals serial',partitioned)
rows=serial~makeArray(';')
if rows~items<>8 then raise syntax 93.900 array('eight distinct output tracks',rows~items)
do i=1 to 8
  entry=rows[i]
  parse var entry key ',' status ',' x ',' y ',' z ',' rms
  if key\=='track-'i then raise syntax 93.900 array('stable feature identity',key)
  if status\=='SOLVED_POINT' then raise syntax 93.900 array('solved status',status)
  if (x-6)~abs>0.000001 then raise syntax 93.900 array('known x',x)
  if (y-(i/10-0.4))~abs>0.000001 then raise syntax 93.900 array('known y',y)
  if (z-1.2)~abs>0.000001 then raise syntax 93.900 array('known z',z)
  if rms>0.000001 then raise syntax 93.900 array('ray residual',rms)
end
/* Fail if replayed records are accidentally merged a second time. */
signal on syntax name duplicateRejected
invalid=job~add(serial,job~compute(1))
signal off syntax
raise syntax 93.900 array('duplicate feature accepted',invalid)
duplicateRejected:
say "EXPECTED SYNTAX" rc sigl condition("C") condition("D")
if rc<>88 then raise propagate
say 'PASS estate handed package, eight tracks, canonical merge and duplicate rejection'
return 0
