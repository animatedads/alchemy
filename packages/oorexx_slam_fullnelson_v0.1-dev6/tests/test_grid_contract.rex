/* Real ooRexx dynamic Package loading, matching grid-emulator dev17.
   No emulator, transport, Security Manager or placement simulation here. */
checks=0; failures=0
src=.stream~new('grid/NelsonScanJob.cls')~charin(1,chars('grid/NelsonScanJob.cls'))
pack=.Package~new('NelsonScanJob',src~makeArray('0a'x))
cls=pack~findClass('NelsonScanJob')
call check 'dynamic class', cls \== .nil
raw=.stream~new('grid/synthetic_records.txt')~charin(1,chars('grid/synthetic_records.txt'))
data=raw~substr(raw~pos('0a'x)+1)
data=data~strip('T','0a'x)
allRows=data~makeArray('0a'x)
job=cls~new(data,1)
call check 'step count',job~steps=14
call check 'zero identity width',job~zero~words=21
whole=runJob(job)
call check 'whole record count',whole~word(1)=14
call check 'restriction count',whole~word(2)=8
call check 'review count',whole~word(3)=6
call check 'coverage gap count',whole~word(4)=4
call check 'no raw text',whole~pos('synthetic-secret')=0
call check 'no release',job~report(whole)~pos('release=0')>0
call check 'report no raw',job~report(whole)~pos('synthetic-secret')=0
call check 'empty identity',runJob(cls~new('',1))==job~zero
call check 'left identity',job~add(job~zero,whole)==whole
call check 'right identity',job~add(whole,job~zero)==whole
call check 'repeat same step',job~compute(1)==job~compute(1)
do chunk=1 to 14
  call check 'rows per step' chunk,runJob(cls~new(data,chunk))==whole
end
do split=1 to 13
  a=''; b=''
  do i=1 to allRows~items
    if i<=split then a=a||allRows[i]||'0a'x
    else b=b||allRows[i]||'0a'x
  end
  left=runJob(cls~new(a,2)); right=runJob(cls~new(b,3))
  call check 'partition parity' split,job~add(left,right)==whole
  call check 'reverse order parity' split,job~add(right,left)==whole
end
/* Replay on a fresh Package (as in a replacement MI). */
p2=.Package~new('NelsonReplacement',src~makeArray('0a'x))
replacement=p2~findClass('NelsonScanJob')~new(data,1)
acc=job~zero
do i=1 to 5; acc=job~add(acc,job~compute(i)); end
do i=6 to replacement~steps; acc=replacement~add(acc,replacement~compute(i)); end
call check 'fresh-instance replay parity',acc==whole
call check 'report parity',replacement~report(acc)==job~report(whole)
call check 'invalid input counts gap',runJob(cls~new('INVALID',1))~word(4)=1
call check 'internal empty row counts gap',runJob(cls~new('FNH1:41'||'0a0a'x||'FNH1:42',1))~word(4)=1
call check 'odd hex counts gap',runJob(cls~new('FNH1:A',1))~word(4)=1
call check 'nonhex counts gap',runJob(cls~new('FNH1:ZZ',1))~word(4)=1
call check 'empty hex counts gap',runJob(cls~new('FNH1:',1))~word(4)=1
call check 'oversize record counts gap',runJob(cls~new('FNH1:'||'A'~copies(524290),1))~word(4)=1
say job~report(whole)
say checks-failures '/' checks 'GRID CONTRACT PASS'
exit failures
runJob: procedure
  use strict arg j
  v=j~zero
  do k=1 to j~steps; v=j~add(v,j~compute(k)); end
  return v
check: procedure expose checks failures
  use strict arg name,ok
  checks+=1
  if \ok then do; failures+=1; say 'FAIL' name; end
  return
