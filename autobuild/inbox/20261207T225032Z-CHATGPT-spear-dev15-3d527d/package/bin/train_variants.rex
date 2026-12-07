/* Segment-level acoustic candidate allophones. Weak canonical phone
   alignment is inherited from approved training, not observed IPA truth. */
parse arg manifest canonicalModel out
if manifest=='' | canonicalModel=='' | out=='' then exit 2
numeric digits 18
corpus=.SpearCorpus~new; report=corpus~validate(manifest)
if report['errors']~items>0 | report['training']~items=0 then exit 3
do r over report['rows']
  if r['split']\=='train' | r['usable_for_training']\=='1' | r['speaker_id']\=='profile-001' then exit 3
end
v=corpus~verifySources(report)
if v[2]~items>0 then exit 3
base=.SpearAcousticModel~load(canonicalModel)
pieces=.directory~new
do id over report['training']~allIndexes~sort
  r=report['training'][id]; pin=r['phone_alignment_ref']; path=substr(pin,66)
  if substr(pin,65,1)\==':' | .SpearAudio~sha256(path)\==left(pin,64) then exit 3
  a=.SpearFields~readRows(path,'phone'||'09'x||'start_ms'||'09'x||'end_ms')
  if a[2]~items>0 | a[1]~items=0 then exit 3
  len=r['end_ms']-r['start_ms']; frames=SpearFeatures(.SpearAudio~slice(r['local_audio_ref'],r['start_ms'],r['end_ms']))
  last=0
  do q over a[1]
    ph=q['phone']; st=q['start_ms']; en=q['end_ms']
    if \datatype(st,'W') | \datatype(en,'W') | st<last | en<=st | en>len | base~phoneCount(ph)=0 then exit 3
    last=en
    lo=max(1,((st+9)%10)+1); hi=min(frames~items,((en-25)%10)+1)
    if hi<lo then iterate
    batch=.array~new
    do i=lo to hi
      if (i-1)*10>=st & (i-1)*10+25<=en then batch~append(frames[i])
    end
    if batch~items=0 then iterate
    if \pieces~hasIndex(ph) then pieces[ph]=.array~new
    pieces[ph]~append(.array~of(SpearMoments(batch),(en-st)/10))
  end
end
m=.SpearAcousticModel~new; map=.stream~new(out||'/variants.tsv')
if map~open('WRITE REPLACE')\=='READY:' then exit 3
map~lineout('variant'||'09'x||'parent'||'09'x||'intervals'||'09'x||'frames')
total=0
do ph over pieces~allIndexes~sort
  a=pieces[ph]; pts=.array~new; counts=.directory~new
  do q over a
    pts~append(q[1][2])
  end
  params=base~parameters(ph); cl=SpearClusterVariants(pts,params[2])
  if cl~items\=a~items then exit 3
  do i=1 to a~items
    variant=ph||'.'||right(cl[i],2,'0'); q=a[i]
    if \counts~hasIndex(variant) then counts[variant]=0
    counts[variant]+=1
    m~addMoments(variant,q[1]); m~addDuration(variant,q[2])
  end
  frames=0
  do variant over counts~allIndexes~sort
    n=m~phoneCount(variant); frames+=n
    map~lineout(.array~of(variant,ph,counts[variant],n)~toString('L','09'x))
  end
  if frames\=base~phoneCount(ph) then exit 3
  total+=frames
end
map~close
if total\=base~count then exit 3
m~save(out||'/variant-model.tsv')
say 'CANONICAL_PHONES' pieces~items 'ACOUSTIC_VARIANTS' m~phones~items 'TRAINED_FRAMES' m~count
say 'VARIANT_MODEL_SHA256' .SpearAudio~sha256(out||'/variant-model.tsv')
say 'VARIANT_MAP_SHA256' .SpearAudio~sha256(out||'/variants.tsv')
::requires 'lib/phonetic.cls'
::requires 'spearacoustic' LIBRARY
