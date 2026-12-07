/* SPEAR dev3: independent diagonal-Gaussian phone experts, pooled control,
   and one shared finite-vocabulary left-to-right word decoder.
   All experiment policy and model handling are ooRexx. */
::requires 'lib/spear.cls'
::requires 'spearacoustic' LIBRARY

::class SpearAudio public
::method sha256 class
  use strict arg path
  q = "'" || changestr("'",path,"'"||'5c'x||"''") || "'"
  lines = .array~new
  address system 'test -f' q '&& sha256sum <' q with output using (lines) error using (lines)
  if rc \= 0 | lines~items \= 1 then raise syntax 93.900 array('Cannot hash local source:' path)
  return translate(word(lines[1],1))

::method slice class
  use strict arg path, startMs, endMs
  numeric digits 20
  if \datatype(startMs,'W') | \datatype(endMs,'W') then raise syntax 93.900 array('Invalid PCM offset')
  if startMs < 0 | endMs <= startMs | endMs-startMs < 25 | endMs-startMs > 60000 then,
     raise syntax 93.900 array('PCM interval must contain 25 ms to 60 s')
  f = .stream~new(path)
  if f~open('READ') \== 'READY:' then raise syntax 93.900 array('Cannot open PCM:' path)
  n = (endMs-startMs)*32
  bytes = f~charin(startMs*32+1,n)
  f~close
  if length(bytes) \= n then raise syntax 93.900 array('Truncated PCM interval:' path)
  return bytes

::method phoneBatches class
  use strict arg row
  /* Pinned alignment sidecar: SHA256:path; times relative to segment,
     not original episode. Only interior windows enter training. */
  pin = row['phone_alignment_ref']
  sha = translate(left(pin,64))
  if length(pin) < 66 | substr(pin,65,1) \== ':' | verify(sha,'0123456789ABCDEF') \= 0 then,
    raise syntax 93.900 array('Missing pinned phone alignment:' row['segment_id'])
  path = substr(pin,66)
  if self~sha256(path) \== sha then raise syntax 93.900 array('Phone alignment digest mismatch:' row['segment_id'])
  a = .SpearFields~readRows(path,'phone'||'09'x||'start_ms'||'09'x||'end_ms')
  if a[2]~items > 0 | a[1]~items = 0 then raise syntax 93.900 array('Invalid phone alignment:' row['segment_id'])
  dur = row['end_ms']-row['start_ms']
  frames = SpearFeatures(self~slice(row['local_audio_ref'],row['start_ms'],row['end_ms']))
  batches = .directory~new
  lengths = .directory~new
  last = 0
  do p over a[1]
    phone = p['phone']; start = p['start_ms']; finish = p['end_ms']
    if phone == '' | words(phone) \= 1 | strip(phone) \== phone then raise syntax 93.900 array('Bad phone token')
    if \datatype(start,'W') | \datatype(finish,'W') then raise syntax 93.900 array('Non-integer phone offset')
    if start < last | finish <= start | finish > dur then raise syntax 93.900 array('Invalid or overlapping phone interval')
    last = finish
    lo = max(1, ((start+9)%10)+1)
    hi = min(frames~items, ((finish-25)%10)+1)
    if hi < lo then iterate
    if \batches~hasIndex(phone) then do
      batches[phone] = .array~new
      lengths[phone] = .array~new
    end
    lengths[phone]~append((finish-start)/10)
    do i = lo to hi
      /* Explicit bounds protect negative integer-division edge cases. */
      if (i-1)*10 >= start & (i-1)*10+25 <= finish then batches[phone]~append(frames[i])
    end
  end
  if batches~items = 0 then raise syntax 93.900 array('No aligned interior training frames')
  return .array~of(batches,lengths)

::class SpearAcousticModel public
::method init
  expose stats durations
  stats = .directory~new
  durations = .directory~new

::method add
  use strict arg phone, frames
  self~addMoments(phone,SpearMoments(frames))

::method addMoments
  expose stats
  use strict arg phone, incoming
  numeric digits 18
  if words(phone) \= 1 | strip(phone) \== phone then raise syntax 93.900 array('Invalid phone label')
  if incoming~items \= 3 then raise syntax 93.900 array('Invalid moments')
  if \datatype(incoming[1],'W') then raise syntax 93.900 array('Invalid frame count')
  if incoming[1] < 1 | incoming[2]~items \= 13 | incoming[3]~items \= 13 then,
    raise syntax 93.900 array('Invalid moments dimensions')
  do k=1 to 13
    if \datatype(incoming[2][k],'N') | \datatype(incoming[3][k],'N') then raise syntax 93.900 array('Nonnumeric moments')
    if incoming[3][k] < -0.00000001 then raise syntax 93.900 array('Invalid negative M2')
  end
  if \stats~hasIndex(phone) then do
    stats[phone] = .array~of(incoming[1],incoming[2]~copy,incoming[3]~copy)
    return
  end
  a = stats[phone]; n = a[1]; m = incoming[1]; total = n+m
  do k=1 to 13
    delta = incoming[2][k]-a[2][k]
    a[2][k] += delta*m/total
    a[3][k] += incoming[3][k] + delta*delta*n*m/total
  end
  a[1] = total

::method phones
  expose stats
  return stats~allIndexes~sort

::method count
  expose stats
  n=0
  do p over stats~allItems
    n += p[1]
  end
  return n

::method phoneCount
  expose stats
  use strict arg phone
  if \stats~hasIndex(phone) then return 0
  return stats[phone][1]

::method addDuration
  expose durations
  use strict arg phone, d
  numeric digits 18
  if \datatype(d,'N') then raise syntax 93.900 array('Invalid duration')
  if d <= 0 | d > 6000 then raise syntax 93.900 array('Invalid duration')
  if self~phoneCount(phone)=0 then raise syntax 93.900 array('Duration for untrained phone')
  if \durations~hasIndex(phone) then durations[phone]=.array~of(0,0,0)
  a=durations[phone]
  a[1]+=1
  delta=d-a[2]
  a[2]+=delta/a[1]
  a[3]+=delta*(d-a[2])

::method duration
  expose durations
  use strict arg phone
  if \durations~hasIndex(phone) then return .nil
  a=durations[phone]
  return .array~of(a[1],a[2],max(4,a[3]/max(1,a[1]-1)))

::method parameters
  expose stats
  use strict arg phone
  if \stats~hasIndex(phone) then raise syntax 93.900 array('Phone not learnt:' phone)
  a = stats[phone]
  var = .array~new(13)
  do i=1 to 13
    var[i] = max(0.5,a[3][i]/max(1,a[1]-1))
  end
  return .array~of(a[2]~copy,var)

::method costs
  use strict arg phone,frames
  a=self~parameters(phone)
  return SpearCosts(frames,a[1],a[2])

/* Copy sufficient statistics and durations, not references to mutable arrays. */
::method snapshot
  expose stats durations
  use strict arg
  m=.SpearAcousticModel~new
  do p over self~phones
    m~addMoments(p,stats[p])
    if durations~hasIndex(p) then m~restoreDuration(p,durations[p])
  end
  return m

::method save
  expose stats durations
  use strict arg path
  f = .stream~new(path)
  if f~open('WRITE REPLACE') \== 'READY:' then raise syntax 93.900 array('Cannot write model:' path)
  f~lineout('SPEAR-MFCC13-V2'||'09'x||'count'||'09'x||'mean'||'09'x||'M2'||'09'x||'duration_count'||'09'x||'duration_mean'||'09'x||'duration_M2')
  do phone over self~phones
    a = stats[phone]
    d=.array~of(0,0,0)
    if durations~hasIndex(phone) then d=durations[phone]
    f~lineout(phone||'09'x||a[1]||'09'x||a[2]~toString('L',' ')||'09'x||a[3]~toString('L',' ')||'09'x||d~toString('L','09'x))
  end
  f~close

::method load class
  use strict arg path
  a = .SpearFields~readRows(path,'SPEAR-MFCC13-V2'||'09'x||'count'||'09'x||'mean'||'09'x||'M2'||'09'x||'duration_count'||'09'x||'duration_mean'||'09'x||'duration_M2')
  if a[2]~items > 0 | a[1]~items = 0 then raise syntax 93.900 array('Invalid model file:' path)
  model = self~new
  do row over a[1]
    p = row['SPEAR-MFCC13-V2']
    if model~phoneCount(p) > 0 then raise syntax 93.900 array('Duplicate phone in model')
    mean = .array~new; m2 = .array~new
    do i=1 to words(row['mean'])
      mean~append(word(row['mean'],i))
    end
    do i=1 to words(row['M2'])
      m2~append(word(row['M2'],i))
    end
    model~addMoments(p,.array~of(row['count'],mean,m2))
    model~restoreDuration(p,.array~of(row['duration_count'],row['duration_mean'],row['duration_M2']))
  end
  return model

::method restoreDuration
  expose durations
  use strict arg phone, a
  if self~phoneCount(phone)=0 then raise syntax 93.900 array('Unknown duration phone')
  if a~items \= 3 then raise syntax 93.900 array('Invalid duration moments')
  if \datatype(a[1],'W') | \datatype(a[2],'N') | \datatype(a[3],'N') then raise syntax 93.900 array('Nonnumeric duration moments')
  if a[1]<0 | a[2]<0 | a[3]<0 then raise syntax 93.900 array('Invalid duration moments')
  if a[1]=0 then do
    if a[2]\=0 | a[3]\=0 then raise syntax 93.900 array('Invalid empty duration')
    return
  end
  if a[2]<=0 | a[2]>6000 then raise syntax 93.900 array('Invalid duration mean')
  durations[phone]=a~copy

::class SpearTrainer public
::method train
  use strict arg manifest
  corpus = .SpearCorpus~new
  report = corpus~validate(manifest)
  if report['errors']~items > 0 then raise syntax 93.900 array(report['errors'][1])
  if report['training']~items = 0 then raise syntax 93.900 array('No eligible training segments')
  do row over report['rows']
    if row['split'] == 'dev' | row['split'] == 'test' then raise syntax 93.900 array('Trainer refuses development/evaluation labels')
  end
  v = corpus~verifySources(report)
  if v[2]~items > 0 then raise syntax 93.900 array(v[2][1])
  experts = .directory~new; pooled = .SpearAcousticModel~new
  do id over report['training']~allIndexes~sort
    row = report['training'][id]
    sp = row['speaker_id']
    if \experts~hasIndex(sp) then experts[sp] = .SpearAcousticModel~new
    pair = .SpearAudio~phoneBatches(row); batches=pair[1]; lengths=pair[2]
    do phone over batches~allIndexes~sort
      frames = batches[phone]
      if frames~items = 0 then iterate
      moments = SpearMoments(frames)
      experts[sp]~addMoments(phone,moments)
      pooled~addMoments(phone,moments)
      do d over lengths[phone]
        experts[sp]~addDuration(phone,d)
        pooled~addDuration(phone,d)
      end
    end
  end
  return .array~of(pooled,experts)

::class SpearLexicon public
::method load class
  use strict arg path
  a = .SpearFields~readRows(path,'word'||'09'x||'phones')
  if a[2]~items > 0 | a[1]~items = 0 then raise syntax 93.900 array('Invalid lexicon')
  out = .directory~new
  do row over a[1]
    w = row['word']; p = row['phones']
    if words(w) \= 1 | strip(w) \== w | words(p) = 0 | out~hasIndex(w) then raise syntax 93.900 array('Invalid/duplicate lexicon word')
    phones = .array~new
    do i=1 to words(p)
      phones~append(word(p,i))
    end
    out[w]=phones
  end
  return out

::class SpearWordDecoder public
::method decode
  use strict arg frames, model, lexicon, suppliedCosts=.nil
  numeric digits 18
  n=frames~items
  if n=0 | lexicon~items=0 then raise syntax 93.900 array('No frames or lexicon')
  states=.array~new; prefix=.directory~new; dur=.directory~new
  do w over lexicon~allIndexes~sort
    phones=lexicon[w]
    do j=1 to phones~items
      p=phones[j]
      if \prefix~hasIndex(p) then do
        if suppliedCosts==.nil then costs=model~costs(p,frames)
        else do
          if \suppliedCosts~hasIndex(p) then raise syntax 93.900 array('Missing supplied emission costs')
          costs=suppliedCosts[p]
        end
        if costs~items\=n then raise syntax 93.900 array('Invalid emission length')
        a=.array~new(n+1); a[1]=0
        do k=1 to n
          if \datatype(costs[k],'N') then raise syntax 93.900 array('Invalid emission value')
          a[k+1]=a[k]+costs[k]
        end
        prefix[p]=a
        d=model~duration(p)
        if d==.nil then raise syntax 93.900 array('Phone has no duration training:' p)
        if d[2]>60 then raise syntax 93.900 array('Phone duration outside dev2 decoder envelope')
        dur[p]=d
      end
      states~append(.array~of(p,w,j=1,j=phones~items))
    end
  end
  count=states~items; inf=1E30
  dp=.array~new(n); history=.array~new(n)
  bestCompleted=.array~new(n); completedState=.array~new(n)
  lastIds=.array~new
  do i=1 to count
    if states[i][4] then lastIds~append(i)
  end
  /* Semi-Markov Viterbi: each phone state occupies a duration block.
     The duration mean/variance come only from approved training alignments. */
  do t=1 to n
    row=.array~new(count); hist=.array~new(count)
    do i=1 to count
      state=states[i]; p=state[1]; modelDur=dur[p]; pref=prefix[p]
      best=inf; back=0; backTime=0
      maxLen=min(60,t)
      do d=1 to maxLen
        prev=t-d; prior=inf; from=0
        if prev=0 then do
          if state[3] then prior=0
        end
        else if state[3] then do
          prior=bestCompleted[prev]+12; from=completedState[prev]
        end
        else do
          prior=dp[prev][i-1]+4; from=i-1
        end
        if prior>=inf then iterate
        delta=d-modelDur[2]
        cost=prior+pref[t+1]-pref[prev+1]+delta*delta/(2*modelDur[3])
        if cost<best then do
          best=cost; back=from; backTime=prev
        end
      end
      row[i]=best
      hist[i]=.array~of(back,backTime)
    end
    dp[t]=row; history[t]=hist
    best=inf; at=0
    do i over lastIds
      if row[i]<best then do
        best=row[i]; at=i
      end
    end
    bestCompleted[t]=best; completedState[t]=at
  end
  best=bestCompleted[n]; at=completedState[n]
  if at=0 then return .array~of('',.nil)
  reversed=.array~new; t=n
  do while t>0
    if at=0 then raise syntax 93.900 array('Broken decoder traceback')
    if states[at][3] then reversed~append(states[at][2])
    here=history[t][at]; at=here[1]; t=here[2]
  end
  text=''
  do i=reversed~items to 1 by -1
    text=text reversed[i]
  end
  return .array~of(strip(text),best)
