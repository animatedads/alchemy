/* Retrain one profile from a pinned set of recording-specific manifests.
   Keep each recording group distinct and do not change the acoustic
   model, feature transform, weak-label policy or scoring parameters.
   Usage: rexx bin/train_cumulative.rex dictionaryRoot out planTSV */
parse arg root out plan
if root=='' | out=='' | plan=='' then exit 2
numeric digits 18
header='manifest'||'09'x||'manifest_sha256'||'09'x||'captions'||'09'x||'captions_sha256'
a=.SpearFields~readRows(plan,header)
if a[2]~items>0 | a[1]~items=0 then exit 3
allRows=.array~new; groups=.directory~new; hashes=.directory~new
allCues=.array~new; uniqueCues=0; totalWords=0
do entry over a[1]
  path=entry['manifest']; vtt=entry['captions']
  if .SpearAudio~sha256(path)\==entry['manifest_sha256'] then exit 3
  if .SpearAudio~sha256(vtt)\==entry['captions_sha256'] then exit 3
  report=.SpearCorpus~new~validate(path)
  if report['errors']~items>0 | report['rows']~items=0 then exit 3
  first=report['rows'][1]; group=first['recording_group']; hash=first['source_sha256']
  if groups~hasIndex(group) | hashes~hasIndex(hash) then exit 3
  groups[group]=1; hashes[hash]=1
  do row over report['rows']
    if row['recording_group']\==group | row['source_sha256']\==hash then exit 3
    if row['speaker_id']\=='profile-001' | row['split']\=='train' | row['usable_for_training']\=='1' then exit 3
    allRows~append(row)
  end
  cues=.SpearCaption~read(vtt)
  do c over cues
    allCues~append(c)
    totalWords+=words(.SpearCaption~normalize(c['RAW']))
  end
end
if allRows~items=0 then exit 3
f=.stream~new(out||'/train.tsv')
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout(.SpearFields~header)
fields=.SpearFields~split(.SpearFields~header)
do row over allRows
  vals=.array~new
  do name over fields
    vals~append(row[name])
  end
  f~lineout(vals~toString('L','09'x))
end
f~close
/* Trainer rechecks recording and alignment digests, sources, duplicate
   intervals, non-overlap, and training-only split before feature work. */
modelSet=.SpearTrainer~new~train(out||'/train.tsv')
m=modelSet[2]['profile-001']
m~save(out||'/speaker-model.tsv')
f=.stream~new(out||'/model-counts.tsv')
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout('phone'||'09'x||'frames')
do p over m~phones
  f~lineout(p||'09'x||m~phoneCount(p))
end
f~close
/* An optional vocabulary track grows with the corpus; never confuse that
   with the acoustic-only condition, which reuses the original lexicon. */
dict=.SpearCaption~annotate(allCues,root||'/cmudict-en-us.dict')
f=.stream~new(out||'/lexicon.tsv')
if f~open('WRITE REPLACE')\=='READY:' then exit 3
f~lineout('word'||'09'x||'phones')
count=0
do w over dict~allIndexes~sort
  phones=dict[w]; valid=.true
  do i=1 to words(phones)
    if m~phoneCount(word(phones,i))<5 then valid=.false
  end
  if valid then do; f~lineout(w||'09'x||phones); count+=1; end
end
f~close
say 'RECORDINGS' groups~items 'TRAIN_GROUPS' allRows~items 'CAPTION_WORDS' totalWords
say 'TRAINED_FRAMES' m~count 'PHONES' m~phones~items 'EXPANDED_VOCAB' count
say 'MODEL_SHA256' .SpearAudio~sha256(out||'/speaker-model.tsv')
::requires 'lib/caption.cls'
