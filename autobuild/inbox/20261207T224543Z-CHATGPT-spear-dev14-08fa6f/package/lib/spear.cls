/* SPEAR SLAM: corpus integrity and deterministic word-error scoring.
   Architecture: Tom Dyer. Implementation: ChatGPT.
   No external package or Python dependency. */
::class SpearFields public
::method split class
  use strict arg line
  out = .array~new
  sep = '09'x
  do forever
    p = pos(sep,line)
    if p = 0 then leave
    out~append(left(line,p-1))
    line = substr(line,p+1)
  end
  out~append(line)
  return out

::method header class
  return space('segment_id source_id recording_group source_sha256 local_audio_ref start_ms end_ms speaker_id speaker_label_method speaker_label_confidence speaker_verified overlapping_speech transcript_raw transcript_normalized transcript_origin transcript_verified word_alignment_ref phone_alignment_ref alignment_status split usable_for_training exclusion_reason asr_permission',1,'09'x)

::method readRows class
  use strict arg path, expectedHeader
  rows = .array~new
  errors = .array~new
  f = .stream~new(path)
  if f~open('READ') <> 'READY:' then do
    errors~append('cannot open:' path)
    return .array~of(rows,errors)
  end
  if f~lines = 0 then do
    errors~append('empty file:' path)
    f~close
    return .array~of(rows,errors)
  end
  header = f~linein
  if right(header,1) == '0d'x then header = left(header,length(header)-1)
  if header \== expectedHeader then do
    errors~append('unexpected header:' path)
    f~close
    return .array~of(rows,errors)
  end
  fields = self~split(header)
  lineNo = 1
  do while f~lines > 0
    line = f~linein
    lineNo += 1
    if right(line,1) == '0d'x then line = left(line,length(line)-1)
    vals = self~split(line)
    if vals~items \= fields~items then do
      errors~append('line' lineNo': expected' fields~items 'fields; got' vals~items)
      iterate
    end
    row = .directory~new
    do i = 1 to fields~items
      row[fields[i]] = vals[i]
    end
    row['line'] = lineNo
    rows~append(row)
  end
  f~close
  return .array~of(rows,errors)

::class SpearCorpus public
::method validate
  use strict arg path
  numeric digits 20
  parsed = .SpearFields~readRows(path,.SpearFields~header)
  rows = parsed[1]
  errors = parsed[2]
  if rows~items = 0 then errors~append('no corpus rows')
  ids = .directory~new
  groups = .directory~new
  hashes = .directory~new
  sources = .directory~new
  intervals = .directory~new
  spans = .directory~new
  paths = .directory~new
  training = .directory~new
  testing = .directory~new
  devSpeakers = .directory~new
  trainSpeakers = .directory~new
  duration = .directory~new
  do row over rows
    prefix = 'line' row['line'] '('row['segment_id']'):'
    do name over .array~of('segment_id','source_id','recording_group','source_sha256','local_audio_ref','speaker_id','speaker_label_method','transcript_origin','alignment_status','split','asr_permission')
      if strip(row[name]) == '' then errors~append(prefix 'missing' name)
    end
    id = row['segment_id']
    if ids~hasIndex(id) then errors~append(prefix 'duplicate segment_id')
    else ids[id] = row
    hash = translate(row['source_sha256'])
    if length(hash) \= 64 | verify(hash,'0123456789ABCDEF') \= 0 then errors~append(prefix 'invalid SHA-256 syntax')
    row['source_sha256'] = hash
    split = row['split']
    if wordpos(split,'train dev test excluded') = 0 | words(split) \= 1 then errors~append(prefix 'invalid split')
    group = row['recording_group']
    if split \== 'excluded' then do
      if groups~hasIndex(group) then do
        if groups[group] \== split then errors~append(prefix 'recording group crosses split')
      end
      else groups[group] = split
      if hashes~hasIndex(hash) then do
        if hashes[hash] \== split then errors~append(prefix 'source hash crosses split')
      end
      else hashes[hash] = split
    end
    pathKey = row['local_audio_ref']
    if paths~hasIndex(pathKey) then do
      if paths[pathKey] \== hash then errors~append(prefix 'local audio reference has conflicting source hashes')
    end
    else paths[pathKey] = hash
    source = row['source_id']
    signature = hash || '09'x || group || '09'x || row['local_audio_ref']
    if sources~hasIndex(source) then do
      if sources[source] \== signature then errors~append(prefix 'source_id provenance inconsistent')
    end
    else sources[source] = signature
    a = row['start_ms']; b = row['end_ms']
    validTime = .false
    if datatype(a,'W') & datatype(b,'W') then do
      if a >= 0 & b > a & b <= 999999999999 then validTime = .true
    end
    if \validTime then errors~append(prefix 'invalid interval')
    do name over .array~of('speaker_verified','overlapping_speech','transcript_verified','usable_for_training')
      if row[name] \== '0' & row[name] \== '1' then errors~append(prefix 'invalid binary field' name)
    end
    conf = row['speaker_label_confidence']
    if \datatype(conf,'N') then errors~append(prefix 'invalid confidence')
    else if conf < 0 | conf > 1 then errors~append(prefix 'confidence outside [0,1]')
    allowed = row['asr_permission']
    if wordpos(allowed,'approved pending denied') = 0 | words(allowed) \= 1 then errors~append(prefix 'invalid ASR permission')
    eligible = row['usable_for_training'] == '1'
    if eligible & split \== 'train' then errors~append(prefix 'training flag outside train')
    if eligible | split == 'dev' | split == 'test' then do
      if allowed \== 'approved' then errors~append(prefix 'ASR permission not approved')
      if strip(row['transcript_raw']) == '' then errors~append(prefix 'empty raw transcript')
      if strip(row['transcript_normalized']) == '' then errors~append(prefix 'empty reference text')
      if strip(row['speaker_id']) == '' | translate(row['speaker_id']) == 'UNKNOWN' then errors~append(prefix 'unknown speaker')
      if row['speaker_verified'] \== '1' then errors~append(prefix 'speaker not verified')
      if row['overlapping_speech'] \== '0' then errors~append(prefix 'overlapping speech not eligible in dev1')
      if split == 'dev' | split == 'test' then do
        if row['transcript_verified'] \== '1' then errors~append(prefix 'evaluation transcript not independently verified')
      end
      if validTime then do
        /* Source bytes plus interval protect against duplicate aliases. */
        key = hash || ':' || (a+0) || ':' || (b+0)
        if intervals~hasIndex(key) then errors~append(prefix 'duplicate source interval')
        else do
          intervals[key] = id
          if \spans~hasIndex(hash) then spans[hash] = .array~new
          spans[hash]~append(right('000000000000'||(a+0),12) || ' ' || right('000000000000'||(b+0),12) || ' ' || row['line'])
        end
      end
    end
    if split == 'excluded' | (split == 'train' & \eligible) then do
      if strip(row['exclusion_reason']) == '' then errors~append(prefix 'exclusion reason required')
    end
    if eligible then do
      training[id] = row
      trainSpeakers[row['speaker_id']] = 1
    end
    if split == 'dev' then devSpeakers[row['speaker_id']] = 1
    if split == 'test' then testing[id] = row
    if validTime & (eligible | split == 'dev' | split == 'test') then do
      k = row['speaker_id'] || '09'x || split
      if \duration~hasIndex(k) then duration[k] = 0
      duration[k] += b-a
    end
  end
  do row over testing~allItems
    speaker = row['speaker_id']
    if devSpeakers~hasIndex(speaker) & \trainSpeakers~hasIndex(speaker) then,
      errors~append('line' row['line']': unseen test speaker appears in development')
  end
  do hash over spans~allIndexes
    latestEnd = 0
    do interval over spans[hash]~sort
      parse var interval start finish lineNo
      if start+0 < latestEnd then errors~append('line' lineNo': overlapping eligible source intervals')
      latestEnd = max(latestEnd,finish+0)
    end
  end
  report = .directory~new
  report['errors'] = errors
  report['rows'] = rows
  report['training'] = training
  report['testing'] = testing
  report['duration'] = duration
  return report

::method verifySources
  use strict arg report
  errors = .array~new
  if report['errors']~items > 0 then do
    errors~append('invalid corpus; byte verification refused')
    return .array~of(0,errors)
  end
  seen = .directory~new
  checked = 0
  /* Source bytes must match the declared hash. Linux sha256sum is
     an external utility, not an acoustic or Python dependency.
     Input redirects avoid filename-dependent output escaping. */
  do row over report['rows']
    split = row['split']
    if split == 'excluded' then iterate
    if split == 'train' & row['usable_for_training'] \== '1' then iterate
    p = row['local_audio_ref']
    if seen~hasIndex(p) then iterate
    seen[p] = 1
    output = .array~new
    q = "'" || changestr("'",p,"'" || '5c'x || "''") || "'"
    address system 'test -f' q '&& sha256sum <' q with output using (output) error using (output)
    if rc \= 0 | output~items \= 1 then do
      errors~append('cannot hash source:' p)
      iterate
    end
    if translate(word(output[1],1)) \== row['source_sha256'] then do
      errors~append('source SHA-256 mismatch:' p)
      iterate
    end
    checked += 1
  end
  return .array~of(checked,errors)

::class SpearScorer public
::method tokens
  use strict arg sentence
  out = .array~new
  do i = 1 to words(sentence)
    out~append(word(sentence,i))
  end
  return out

::method distance
  use strict arg reference, hypothesis
  ref = self~tokens(reference)
  hyp = self~tokens(hypothesis)
  n = ref~items; m = hyp~items
  /* Rolling rows of (cost, substitutions, deletions, insertions).
     Deterministic ties: diagonal, then deletion, then insertion. */
  prev = .array~new(m+1)
  do j = 0 to m
    prev[j+1] = .array~of(j,0,0,j)
  end
  do i = 1 to n
    curr = .array~new(m+1)
    curr[1] = .array~of(i,0,i,0)
    do j = 1 to m
      diag = prev[j]
      if ref[i] == hyp[j] then best = diag~copy
      else best = .array~of(diag[1]+1,diag[2]+1,diag[3],diag[4])
      del = prev[j+1]
      if del[1]+1 < best[1] then best = .array~of(del[1]+1,del[2],del[3]+1,del[4])
      ins = curr[j]
      if ins[1]+1 < best[1] then best = .array~of(ins[1]+1,ins[2],ins[3],ins[4]+1)
      curr[j+1] = best
    end
    prev = curr
  end
  v = prev[m+1]
  return .array~of(v[2],v[3],v[4],n,v[1])

::method score
  use strict arg corpusReport, predictionFile
  errors = .array~new
  metrics = .directory~new
  detail = .directory~new
  speakers = .directory~new
  report = .directory~new
  report['errors'] = errors
  report['metrics'] = metrics
  report['detail'] = detail
  report['speakers'] = speakers
  if corpusReport['errors']~items > 0 then do
    errors~append('invalid corpus; scoring refused')
    return report
  end
  gold = corpusReport['testing']
  if gold~items = 0 then do
    errors~append('no sealed test segments')
    return report
  end
  phead = 'segment_id' || '09'x || 'status' || '09'x || 'hypothesis_normalized'
  parsed = .SpearFields~readRows(predictionFile,phead)
  do e over parsed[2]
    errors~append(e)
  end
  predictions = .directory~new
  do row over parsed[1]
    id = row['segment_id']
    if \gold~hasIndex(id) then errors~append('prediction not in test split:' id)
    if predictions~hasIndex(id) then errors~append('duplicate prediction:' id)
    else predictions[id] = row
    st = row['status']
    if st \== 'OK' & st \== 'REJECT' then errors~append('invalid prediction status:' id)
    if st == 'REJECT' & strip(row['hypothesis_normalized']) \== '' then errors~append('REJECT must have empty hypothesis:' id)
  end
  do id over gold~allIndexes
    if \predictions~hasIndex(id) then errors~append('missing prediction:' id)
  end
  if errors~items > 0 then return report
  total = .array~of(0,0,0,0,0,0)
  do id over gold~allIndexes
    g = gold[id]; p = predictions[id]
    v = self~distance(g['transcript_normalized'],p['hypothesis_normalized'])
    rejected = p['status'] == 'REJECT'
    v~append(rejected)
    detail[id] = v
    sp = g['speaker_id']
    if \speakers~hasIndex(sp) then speakers[sp] = .array~of(0,0,0,0,0,0)
    agg = speakers[sp]
    do i = 1 to 6
      agg[i] += v[i]
      total[i] += v[i]
    end
  end
  enrolled = .directory~new
  do row over corpusReport['training']~allItems
    enrolled[row['speaker_id']] = 1
  end
  macro = 0
  seenMacro = 0; unseenMacro = 0; seenCount = 0; unseenCount = 0
  do sp over speakers~allIndexes
    a = speakers[sp]
    macro += a[5]/a[4]
    if enrolled~hasIndex(sp) then do
      seenMacro += a[5]/a[4]
      seenCount += 1
    end
    else do
      unseenMacro += a[5]/a[4]
      unseenCount += 1
    end
  end
  metrics['micro_wer'] = total[5]/total[4]
  metrics['macro_wer'] = macro/speakers~items
  metrics['seen_speakers'] = seenCount
  metrics['unseen_speakers'] = unseenCount
  metrics['seen_macro_wer'] = .nil
  metrics['unseen_macro_wer'] = .nil
  if seenCount > 0 then metrics['seen_macro_wer'] = seenMacro/seenCount
  if unseenCount > 0 then metrics['unseen_macro_wer'] = unseenMacro/unseenCount
  metrics['total'] = total
  metrics['segments'] = gold~items
  return report
