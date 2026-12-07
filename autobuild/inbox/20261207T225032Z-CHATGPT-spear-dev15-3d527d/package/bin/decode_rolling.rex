/* Rolling 120s acoustic contexts with 20s overlap, 100s displacement.
   Internal context edges are never committed. Select a seam at nearby
   agreeing phone boundaries; score and log any boundary adjustment.
   No dictionary, caption or word data in this acoustic stage. */
parse arg model expectedSha pcm output variants seams states penalty hypotheses topK
if model=='' | expectedSha=='' | pcm=='' | output=='' | variants=='' | seams=='' then exit 2
if \datatype(states,'W') | \datatype(penalty,'N') then exit 2
numeric digits 18
exportHyp=(hypotheses\=='')
if exportHyp then do
  if \datatype(topK,'W') then exit 2
  if topK<1 | topK>40 then exit 2
  if hypotheses==output | hypotheses==variants | hypotheses==seams | hypotheses==model | hypotheses==pcm then exit 2
end
else if topK\=='' then exit 2
if .SpearAudio~sha256(model)\==expectedSha then exit 3
params=.SpearTemporalModel~load(model,states)
ms=.stream~new(pcm)~query('SIZE')%32
if ms<1 then exit 3
f=.stream~new(output); g=.stream~new(variants); sf=.stream~new(seams)
if f~open('WRITE REPLACE')\=='READY:' | g~open('WRITE REPLACE')\=='READY:' | sf~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout(.SpearPhoneFile~header); g~lineout(.SpearPhoneFile~header||'09'x||'variant')
if exportHyp then do
  hf=.stream~new(hypotheses)
  if hf~open('WRITE REPLACE')\=='READY:' then exit 3
  hf~lineout(.SpearHypothesis~header)
end
sf~lineout(space('left_context_start right_context_start overlap_end left_boundary right_boundary rank adjustment_ms',1,'09'x))
started=time('R'); n=0; last=0; windows=0; joins=0; exact=0; fallback=0; maxShift=0
leftPath=.nil; leftFrom=1; leftStart=0; leftEnd=0
do st=0 to ms-1 by 100000
  en=min(ms,st+120000)
  if en-st<25 then path=.array~of(.array~of('NO-FRAME','SIL',st,en,.array~new,st))
  else do
    path=.array~new
    if exportHyp then raw=SpearTemporalHypotheses(.SpearRollingAudio~slice(pcm,st,en),params,states,penalty,topK)
    else raw=SpearTemporalDecode(.SpearRollingAudio~slice(pcm,st,en),params,states,penalty)
    prev=st
    do i=1 to raw~items
      q=raw[i]; a=st+q[3]*5; b=min(en,st+q[4]*5)
      if i=raw~items then b=en
      if a\=prev | b<=a | b>en then exit 3
      if exportHyp then path~append(.array~of(q[1],q[2],a,b,q[5],a))
      else path~append(.array~of(q[1],q[2],a,b))
      prev=b
    end
    if prev\=en then exit 3
  end
  windows+=1
  if leftPath\==.nil then do
    seam=.SpearRollingSeam~choose(leftPath,leftFrom,path,st,leftEnd)
    i=seam[1]; j=seam[2]
    call emit leftPath,leftFrom,i-1
    if last\=seam[3] then exit 3
    shift=abs(seam[3]-seam[4])
    path[j][3]=last
    if path[j][4]<=last then exit 3
    sf~lineout(.array~of(leftStart,st,leftEnd,seam[3],seam[4],seam[5],shift)~toString('L','09'x))
    joins+=1; if seam[5]=0 then exact+=1
    if seam[5]=4 then fallback+=1
    maxShift=max(maxShift,shift)
    leftFrom=j
  end
  else leftFrom=1
  leftPath=path; leftStart=st; leftEnd=en
  if en=ms then leave
end
call emit leftPath,leftFrom,leftPath~items
if last\=ms then exit 3
f~close; g~close; sf~close
if exportHyp then hf~close
say 'ROLLING_WINDOWS' windows 'SEAMS' joins 'EXACT' exact 'FALLBACK' fallback 'MAX_SHIFT_MS' maxShift
say 'PHONES' n 'ELAPSED' time('E') 'STATES' states 'EVENT_PENALTY' penalty
exit 0
emit:
  procedure expose f g n last exportHyp hf
  use strict arg path,firstIndex,finishIndex
  if firstIndex>finishIndex then raise syntax 93.900 array('Empty committed window')
  cs=path[firstIndex][3]; ce=path[finishIndex][4]
  if cs\=last then raise syntax 93.900 array('Noncontiguous committed context')
  do row=firstIndex to finishIndex
    q=path[row]
    if q[3]\=last | q[4]<=q[3] then raise syntax 93.900 array('Invalid committed interval')
    f~lineout(.array~of(cs,ce,q[3],q[4],q[2])~toString('L','09'x))
    g~lineout(.array~of(cs,ce,q[3],q[4],q[2],q[1])~toString('L','09'x))
    if exportHyp then do
      if q[5]~items=0 then do
        /* No observed frame: never make it eligible for language fusion. */
        hf~lineout(.array~of(q[3],q[4],q[6],q[2],q[1],'NA','NA','NA','NA','NA','NA',1,1,0)~toString('L','09'x))
      end
      else do alt over q[5]
        /* A shifted seam arc was scored at its original boundary; mark
           it ineligible for fusion, without falsifying evidence. */
        hf~lineout(.array~of(q[3],q[4],q[6],alt[2],alt[1],alt[3],alt[4],alt[5],alt[6],alt[7],alt[8],alt[9],alt[10],(q[3]=q[6]))~toString('L','09'x))
      end
    end
    if q[2]\=='SIL' then n+=1
    last=q[4]
  end
  return
::requires 'lib/rolling.cls'
::requires 'lib/hypothesis.cls'
