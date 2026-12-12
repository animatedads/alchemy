/* 5 ms acoustic-only decoder. Acoustic model file and policy are pinned
   by caller. The separate canonical file uses existing phone interface. */
parse arg model expectedSha pcm output variants states penalty chunkMs
if model=='' | expectedSha=='' | pcm=='' | output=='' | variants=='' then exit 2
if chunkMs=='' then chunkMs=12000
if \datatype(chunkMs,'W') | chunkMs<1000 | chunkMs>20000 then exit 2
if \datatype(states,'W') | \datatype(penalty,'N') then exit 2
numeric digits 18
if .SpearAudio~sha256(model)\==expectedSha then exit 3
params=.SpearTemporalModel~load(model,states)
ms=.stream~new(pcm)~query('SIZE')%32
f=.stream~new(output); g=.stream~new(variants)
if f~open('WRITE REPLACE')\=='READY:' | g~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout(.SpearPhoneFile~header); g~lineout(.SpearPhoneFile~header||'09'x||'variant')
started=time('R'); n=0; chunks=0
do st=0 to ms-1 by chunkMs
  en=min(ms,st+chunkMs)
  if en-st<25 then do
    f~lineout(.array~of(st,en,st,en,'SIL')~toString('L','09'x))
    g~lineout(.array~of(st,en,st,en,'SIL','NO-FRAME')~toString('L','09'x))
    iterate
  end
  segments=SpearTemporalDecode(.SpearAudio~slice(pcm,st,en),params,states,penalty)
  last=st
  do i=1 to segments~items
    q=segments[i]; a=st+q[3]*5; b=min(en,st+q[4]*5)
    if i=segments~items then b=en
    if a\=last | b<=a | b>en then exit 3
    f~lineout(.array~of(st,en,a,b,q[2])~toString('L','09'x))
    g~lineout(.array~of(st,en,a,b,q[2],q[1])~toString('L','09'x))
    if q[2]\=='SIL' then n+=1
    last=b
  end
  if last\=en then exit 3
  chunks+=1
end
f~close; g~close
say 'PHONE_CHUNKS' chunks 'PHONES' n 'ELAPSED' time('E') 'STATES' states 'EVENT_PENALTY' penalty
::requires 'lib/temporal.cls'
