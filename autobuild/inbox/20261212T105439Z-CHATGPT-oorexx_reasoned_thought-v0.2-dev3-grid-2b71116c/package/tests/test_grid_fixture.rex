/* Read exactly the fixture layout that the estate grid runner loads:
 * readAll(file) then discard first line (transport header). */
signal on syntax name onSyntax
parse arg root
if root='' then do; say 'BLOCKED: supply package root'; exit 3; end
checks=0
public=readData(root||'/examples/public_mah_anchors.txt')
restricted=readData(root||'/examples/synthetic_uk_restricted_anchors.txt')
j=.GridJudgmentAnchorJob~new(public,1)
k=.GridJudgmentAnchorJob~new(restricted,1)
call chk j~steps=10,'Public MAH fixture has 10 rows after header removal'
call chk k~steps=12,'Synthetic UK-resident fixture has 12 rows'
acc=j~zero
 do i=1 to j~steps
  acc=j~add(acc,j~compute(i))
 end
call chk acc='8 1 1 0','Public fixture aggregate preserves eight matches, one wrong cite and one absent anchor'
call chk j~report(acc)~pos('truth-certified=NO')>0,'Public job report never certifies court merits'
res=k~zero
 do i=1 to k~steps
  res=k~add(res,k~compute(i))
 end
call chk res='12 0 0 0','All 12 restricted synthetic fixtures parse deterministically'
call chk j~compute(2)=j~compute(2),'Replay yields byte-equal step material'
call chk j~add(j~zero,j~compute(1))=j~compute(1),'Grid additive identity preserves first step'
say 'GRID FIXTURE TRANSPORT:' checks 'PASS, 0 FAIL'
exit 0
readData: procedure
 use strict arg filename
 s=.stream~new(filename)
 if s~open('read')\='READY:' then do
   say 'BLOCKED: cannot open fixture' filename; exit 3
 end
 output=''
 do while s~lines>0
  line=s~linein
  output=output||line||'0a'x
 end
 s~close
 ix=pos('0a'x,output)
 if ix=0 then do; say 'BLOCKED: expected header:' filename; exit 3; end
 return substr(output,ix+1)
chk: procedure expose checks
 use arg ok,label
 checks+=1
 if ok==.true | ok==1 then do; say 'PASS' label; return; end
 say 'FAIL' label; exit 1
onSyntax:
 say 'SYNTAX rc='||rc 'line' sigl ':' condition('D'); exit 2
::requires 'GridJudgmentAnchorJob.cls'
