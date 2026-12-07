/* Validated, pinned weak phone sidecars; no new word recognizer in learning.
   Fit one- and multi-variant models on exactly the same center-assigned
   5 ms ticks. No evaluation data enters this command. */
parse arg manifest out
if manifest=='' | out=='' then exit 2
numeric digits 18
corpus=.SpearCorpus~new; report=corpus~validate(manifest)
if report['errors']~items>0 | report['training']~items=0 then exit 3
do r over report['rows']
  if r['split']\=='train' | r['usable_for_training']\=='1' | r['speaker_id']\=='profile-001' then exit 3
end
v=corpus~verifySources(report)
if v[2]~items>0 then exit 3
pieces=.directory~new; nticks=0; nintervals=0
do id over report['training']~allIndexes~sort
  r=report['training'][id]; pin=r['phone_alignment_ref']; path=substr(pin,66)
  if substr(pin,65,1)\==':' | .SpearAudio~sha256(path)\==left(pin,64) then exit 3
  a=.SpearFields~readRows(path,'phone'||'09'x||'start_ms'||'09'x||'end_ms')
  if a[2]~items>0 | a[1]~items=0 then exit 3
  rows=.array~new
  do q over a[1]
    rows~append(.array~of(q['phone'],q['start_ms'],q['end_ms']))
  end
  observations=SpearTemporalObserve(.SpearAudio~slice(r['local_audio_ref'],r['start_ms'],r['end_ms']),rows)
  do q over observations
    ph=q[1]
    if \pieces~hasIndex(ph) then pieces[ph]=.array~new
    pieces[ph]~append(q); nticks+=q[2]; nintervals+=1
  end
end
say 'TRAIN_INTERVALS' nintervals 'CENTER_TICKS' nticks 'CANONICAL' pieces~items
do k over .array~of(1,4)
  f=.stream~new(out||'/temporal-k'||k||'.tsv')
  if f~open('WRITE REPLACE')\=='READY:' then exit 3
  f~lineout(.SpearTemporalModel~header)
  nv=0; ticks=0; intervals=0
  do ph over pieces~allIndexes~sort
    fitted=SpearTemporalFit(pieces[ph],k)
    do q over fitted
      id=ph||'.'||right(q[1],2,'0')
      vals=.array~of(id,ph,q[2],q[7],q[3],q[4],q[5])
      do g over q[6]; vals~append(g[1]); vals~append(g[2]~toString('L',' ')); vals~append(g[3]~toString('L',' ')); end
      f~lineout(vals~toString('L','09'x))
      nv+=1; ticks+=q[5]; intervals+=q[2]
    end
  end
  f~close
  if ticks\=nticks | intervals\=nintervals then exit 3
  m=.SpearTemporalModel~load(out||'/temporal-k'||k||'.tsv',3)
  if m~items\=nv then exit 3
  say 'K' k 'VARIANTS' nv 'TICKS' ticks 'INTERVALS' intervals 'SHA256' .SpearAudio~sha256(out||'/temporal-k'||k||'.tsv')
end
::requires 'lib/temporal.cls'
