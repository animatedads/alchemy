/* Two-minute rolling learning contexts. Each weak-labelled interval
   belongs to exactly one context via its midpoint; neighbouring audio
   remains available to the features, even beyond caption boundaries. */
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
recordings=.directory~new; expected=0
do id over report['training']~allIndexes~sort
  r=report['training'][id]; pin=r['phone_alignment_ref']; path=substr(pin,66)
  if substr(pin,65,1)\==':' | .SpearAudio~sha256(path)\==left(pin,64) then exit 3
  a=.SpearFields~readRows(path,'phone'||'09'x||'start_ms'||'09'x||'end_ms')
  if a[2]~items>0 | a[1]~items=0 then exit 3
  src=r['local_audio_ref']
  if \recordings~hasIndex(src) then recordings[src]=.directory~new
  items=recordings[src]; last=0; len=r['end_ms']-r['start_ms']
  do q over a[1]
    st=q['start_ms']; en=q['end_ms']
    if \datatype(st,'W') | \datatype(en,'W') | st<last | en<=st | en>len then exit 3
    last=en; st+=r['start_ms']; en+=r['start_ms']
    key=right(st,12,'0')
    if items~hasIndex(key) then exit 3
    items[key]=.array~of(q['phone'],st,en); expected+=1
  end
end
pieces=.directory~new; nticks=0; nintervals=0; contexts=0
do src over recordings~allIndexes~sort
  items=recordings[src]; ordered=.array~new; last=0
  do key over items~allIndexes~sort
    q=items[key]
    if q[2]<last then exit 3
    ordered~append(q); last=q[3]
  end
  ms=.stream~new(src)~query('SIZE')%32
  if last>ms then exit 3
  cursor=1
  do st=0 to ms-1 by 100000
    en=min(ms,st+120000)
    ownerStart=st+10000; if st=0 then ownerStart=0
    ownerEnd=st+110000; if en=ms then ownerEnd=ms
    rows=.array~new
    do while cursor<=ordered~items
      q=ordered[cursor]; mid=(q[2]+q[3])/2
      if mid>=ownerEnd then leave
      if mid<ownerStart | q[2]<st | q[3]>en then exit 3
      rows~append(.array~of(q[1],q[2]-st,q[3]-st)); cursor+=1
    end
    if rows~items>0 then do
      obs=SpearRollingObserve(.SpearRollingAudio~slice(src,st,en),rows)
      if obs~items\=rows~items then exit 3
      do q over obs
        ph=q[1]
        if \pieces~hasIndex(ph) then pieces[ph]=.array~new
        pieces[ph]~append(q); nticks+=q[2]; nintervals+=1
      end
      contexts+=1
    end
    if en=ms then leave
  end
  if cursor\=ordered~items+1 then exit 3
  say 'RECORDING_COMPLETE' contexts 'INTERVALS' nintervals 'TICKS' nticks
end
if nintervals\=expected then exit 3
say 'ROLLING_CONTEXTS' contexts 'WINDOW_MS' 120000 'HOP_MS' 100000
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
::requires 'lib/rolling.cls'
