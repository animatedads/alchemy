/* Acoustic stage takes ONLY pinned model, raw PCM and output path. */
parse arg modelPath expectedSha pcm output chunkMs variantMap expectedMapSha variantOut
if modelPath=='' | expectedSha=='' | pcm=='' | output=='' then exit 2
if chunkMs=='' then chunkMs=12000
if \datatype(chunkMs,'W') | chunkMs<1000 | chunkMs>20000 then exit 2
numeric digits 18
if .SpearAudio~sha256(modelPath)\==expectedSha then exit 3
model=.SpearAcousticModel~load(modelPath)
parents=.nil; vf=.nil
if variantMap\=='' then do
  if expectedMapSha=='' | variantOut=='' then exit 2
  if .SpearAudio~sha256(variantMap)\==expectedMapSha then exit 3
  a=.SpearFields~readRows(variantMap,'variant'||'09'x||'parent'||'09'x||'intervals'||'09'x||'frames')
  if a[2]~items>0 | a[1]~items\=model~phones~items then exit 3
  parents=.directory~new
  inventory='AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH SIL'
  do r over a[1]
    if parents~hasIndex(r['variant']) | wordpos(r['parent'],inventory)=0 | model~phoneCount(r['variant'])=0 then exit 3
    parents[r['variant']]=r['parent']
  end
  vf=.stream~new(variantOut)
  if vf~open('WRITE REPLACE')\=='READY:' then exit 3
  vf~lineout(.SpearPhoneFile~header||'09'x||'variant')
end
decoder=.SpearPhoneDecoder~new(model,parents)
totalMs=.stream~new(pcm)~query('SIZE')%32
f=.stream~new(output)
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout(.SpearPhoneFile~header)
started=time('R'); chunks=0; nphones=0
do st=0 to totalMs-1 by chunkMs
  en=min(totalMs,st+chunkMs)
  if en-st<25 then do
    f~lineout(.array~of(st,en,st,en,'SIL')~toString('L','09'x))
    if vf\==.nil then vf~lineout(.array~of(st,en,st,en,'SIL','NO-FRAME')~toString('L','09'x))
    iterate
  end
  features=SpearFeatures(.SpearAudio~slice(pcm,st,en))
  segments=decoder~decode(features)
  last=st
  do i=1 to segments~items
    s=segments[i]; a=st+s[2]*10; b=st+s[3]*10
    if i=segments~items then b=en
    if a\=last | b<=a | b>en then exit 3
    ph=s[1]
    if parents\==.nil then ph=parents[s[1]]
    f~lineout(.array~of(st,en,a,b,ph)~toString('L','09'x)); last=b
    if vf\==.nil then vf~lineout(.array~of(st,en,a,b,ph,s[1])~toString('L','09'x))
    if ph\=='SIL' then nphones+=1
  end
  if last\=en then exit 3
  chunks+=1
end
f~close
if vf\==.nil then vf~close
say 'PHONE_CHUNKS' chunks 'PHONES' nphones 'ELAPSED' time('E')
::requires 'lib/phonetic.cls'
::requires 'spearacoustic' LIBRARY
