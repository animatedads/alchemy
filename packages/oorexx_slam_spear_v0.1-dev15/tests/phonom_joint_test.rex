/* Independent artificial graph fixtures. No real speech material. */
parse arg model temp
if model=='' | temp=='' then exit 2
numeric digits 18
checks=0; header=.SpearHypothesis~header
g=temp||'/synthetic.tsv'
call writeGraph 'DH EH R AA R T UW',0,0
out=.SpearPhonom~decode(model,g,.SpearAudio~sha256(g),64,1,.3,-1,8,0)
call check wordsOf(out)=='there are two','real Phonom context resolves there are two'
call check out[1]~items=7,'one chosen acoustic candidate per interval'
call writeGraph 'AY W AA N T T UW',0,0
out=.SpearPhonom~decode(model,g,.SpearAudio~sha256(g),64,1,.3,-1,8,0)
call check wordsOf(out)=='i want to','same T UW resolved to contextual to'
/* D is the local acoustic winner; T is a nearby supported alternative.
   If context helps, it is permitted to revise this ambiguous sound. */
call writeGraph 'DH EH R AA R D UW',1,0
d=.SpearAudio~sha256(g)
out=.SpearPhonom~decode(model,g,d,64,1,.3,1,8,0)
call check wordsOf(out)=='there are two','prediction selects acoustically plausible T'
call check out[1][6][3]=='T' & out[1][6][6]=0,'revision is an observed alternative'
again=.SpearPhonom~decode(model,g,d,64,1,.3,1,8,0)
call check wordsOf(again)==wordsOf(out) & again[2]=out[2],'deterministic joint beam'
forced=.SpearPhonom~decode(model,g,d,64,1,.3,-1,8,0)
call check forced[1][6][3]=='D' & forced[1][6][6]=1,'selected-only acoustic control'
call writeGraph 'DH EH R AA R D UW',1,1
out=.SpearPhonom~decode(model,g,.SpearAudio~sha256(g),64,1,.3,1,8,0)
call check out[1][6][3]=='D' & out[1][6][8]=0,'shifted overlap arc is never revised'
call writeGraph 'ZH',0,0
out=.SpearPhonom~decode(model,g,.SpearAudio~sha256(g),64,1,.3,-1,8,0)
call check out[1][1][3]=='ZH','unmatched sound retained'
call check wordsOf(out)=='<unk>','unmatched sound explicitly unknown'
signal on syntax name badDigest
out=.SpearPhonom~decode(model,g,copies('0',64),64,1,.3,-1,8,0)
say 'FAIL bad digest accepted'; exit 1
badDigest:
signal off syntax
call check 1,'incorrect graph digest fails closed'
say checks 'joint checks passed'
exit 0
writeGraph:
  procedure expose g header
  use strict arg seq,alternate,ineligible
  f=.stream~new(g)
  if f~open('WRITE REPLACE')\=='READY:' then exit 3
  f~lineout(header)
  do i=1 to words(seq)
    st=(i-1)*50; en=i*50; ph=word(seq,i); e=st; valid=1
    if alternate & i=6 & ineligible then do; e=st+5; valid=0; end
    f~lineout(.array~of(st,en,e,ph,ph||'.01',0,0,0,0,0,0,1,1,valid)~toString('L','09'x))
    if alternate & i=6 then f~lineout(.array~of(st,en,e,'T','T.01',.1,0,0,0,.1,.1,2,0,valid)~toString('L','09'x))
  end
  f~close
  return
wordsOf:
  procedure
  use strict arg out
  a=.array~new
  do q over out[1]
    if q[5]\=='' then a~append(q[5])
  end
  return a~toString('L',' ')
check:
  use strict arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  say 'PASS' label; checks+=1
  return
::requires 'lib/phonom.cls'
::requires 'lib/hypothesis.cls'
