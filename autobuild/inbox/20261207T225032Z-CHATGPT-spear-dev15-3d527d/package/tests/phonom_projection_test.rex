parse arg model tmp
if model=='' | tmp=='' then exit 2
numeric digits 18
n=0; graph=tmp||'/projection.tsv'
f=.stream~new(graph)
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout(.SpearHypothesis~header)
/* Acoustic baseline has D, no language can change a SIL decision even
   though T is score-admissible in the same interval. */
seq='DH EH R SIL AA R D UW'
do i=1 to words(seq)
  st=(i-1)*50; en=i*50; ph=word(seq,i)
  f~lineout(.array~of(st,en,st,ph,ph||'.01',0,0,0,0,0,0,1,1,1)~toString('L','09'x))
  if i=4 | i=7 then f~lineout(.array~of(st,en,st,'T','T.01',.2,0,0,0,.2,.2,2,0,1)~toString('L','09'x))
end
f~close
sha=.SpearAudio~sha256(graph)
zero=.SpearPhonom~decodePhone(model,graph,sha,0,4,3)
call check zero[1]~items=8 & zero[1][7][3]=='D','zero-weight acoustic control'
out=.SpearPhonom~decodePhone(model,graph,sha,2,4,3)
call check out[1][4][3]=='SIL' & out[1][4][6]=1,'language cannot turn silence into speech'
do i=1 to out[1]~items
  q=out[1][i]
  if q[5]\=='' | q[1]\=(i-1)*50 | q[2]\=i*50 then exit 1
  if q[3]\==word(seq,i) & (i\=7 | q[3]\=='T') then exit 1
end
call check 1,'projection emits supported phones only, no words'
cap=.SpearPhonom~decodePhone(model,graph,sha,2,0,3)
call check cap[1][7][3]=='D','zero arc cap excludes acoustic alternative'
again=.SpearPhonom~decodePhone(model,graph,sha,2,4,3)
call check again[2]=out[2] & again[1][7][3]==out[1][7][3],'deterministic projection'
say n 'projection checks passed'
exit 0
check:
use arg ok,label
if \ok then do; say 'FAIL' label; exit 1; end
say 'PASS' label; n+=1
return
::requires 'lib/phonom.cls'
::requires 'lib/hypothesis.cls'
