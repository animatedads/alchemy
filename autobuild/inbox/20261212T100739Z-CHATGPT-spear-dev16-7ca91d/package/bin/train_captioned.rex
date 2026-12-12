/* Private one-recording training. Usage: rexx ... root audio vtt out
   Paths must contain no spaces; use staged derived PCM/VTT.
   The source attachment is never modified or sent to a provider. */
parse arg root pcm vtt out limit
if root=='' | pcm=='' | vtt=='' | out=='' then exit 2
if limit=='' then limit=0
numeric digits 18
inventory='AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH'
dir=.stream~new(out||'/phone.dict'); dir~open('WRITE REPLACE')
do i=1 to words(inventory)
  p=word(inventory,i); dir~lineout('p_'||p p)
end
dir~close
cue=.SpearCaption~read(vtt)
dict=.SpearCaption~annotate(cue,root||'/cmudict-en-us.dict')
size=.stream~new(pcm)~query('SIZE')
if \datatype(size,'W') then exit 2
totalMs=size%32
groups=.SpearCaption~groups(cue,totalMs)
say 'CAPTIONS' cue~items 'GROUPS' groups~items 'TRAINING_VOCAB' dict~items 'PCM_MS' totalMs
known=0; unknown=0
do c over cue
  known+=words(c['NORM'])-c['OOV']; unknown+=c['OOV']
end
say 'DICTIONARY_KNOWN_WORDS' known 'OOV_WORDS' unknown
sha=.SpearAudio~sha256(pcm)
manifest=.stream~new(out||'/train.tsv'); manifest~open('WRITE REPLACE'); manifest~lineout(.SpearFields~header)
aligned=0; skipped=0; acceptedMs=0; matched=0; allValid=0; totalAgree=0
do i=1 to groups~items
  if limit>0 & i>limit then leave
  g=groups[i]; st=g['START']; en=g['END']; len=en-st
  if len<500 then do; skipped+=1; iterate; end
  if words(g['PHONES'])*30>len then do; skipped+=1; iterate; end
  raw=.SpearAudio~slice(pcm,st,en)
  pair=SpearTeacherPhones(raw,root,out||'/phone.dict',g['PHONES'])
  forced=pair[1]; independent=pair[2]
  seq=''
  do p over forced
    if p[1]\=='SIL' then seq=strip(seq p[1])
  end
  if seq\==g['PHONES'] then do
    skipped+=1
    say 'SKIP_INCOMPLETE_PATH' i 'expected' words(g['PHONES']) 'got' words(seq)
    iterate
  end
  good=.array~new; count=0; agree=0
  do p over forced
    dur=p[3]-p[2]
    if p[1]=='SIL' then maxDur=600
    else maxDur=350
    if dur<30 | dur>maxDur then iterate
    count+=1
    overlap=0
    do q over independent
      if q[2]>=p[3] then leave
      if q[3]<=p[2] | q[1]\==p[1] then iterate
      overlap+=max(0,min(p[3],q[3])-max(p[2],q[2]))
    end
    if overlap>=20 & overlap>=dur*0.25 then agree+=1
    good~append(p)
  end
  allValid+=count; totalAgree+=agree
  /* Keep complete caption paths with reasonable durations; require a
     modest independent acoustic agreement on each group. Do not claim
     that disagreement proves the caption path wrong. */
  if count<5 | agree/count<0.20 then do
    skipped+=1
    say 'SKIP_WEAK_AGREEMENT' i count agree
    iterate
  end
  id='train-'||right(i,4,'0')
  path=out||'/'||id||'.phones.tsv'
  f=.stream~new(path); f~open('WRITE REPLACE'); f~lineout('phone'||'09'x||'start_ms'||'09'x||'end_ms')
  last=0
  do p over good
    if p[2]<last | p[3]>len then do; say 'INVALID_INTERVAL'; exit 3; end
    f~lineout(p~toString('L','09'x)); last=p[3]
    acceptedMs+=p[3]-p[2]
  end
  f~close
  /* User supplied specifically for the private experiment; this is not
     independent verification of copyright or narrator identity. */
  row=.array~of(id,'attachment-1','recording-1',sha,pcm,st,en,'profile-001','user-supplied-narration-group','1','1','0',g['RAW'],g['NORM'],'embedded-captions','0','',.SpearAudio~sha256(path)||':'||path,'caption-phone-grammar-weak','train','1','','approved')
  manifest~lineout(row~toString('L','09'x))
  aligned+=1; matched+=agree
  say 'ACCEPT' i 'duration_ms' len 'phones' count 'independent_agree' agree
end
manifest~close
say 'TRAIN_GROUPS' aligned 'SKIPPED_GROUPS' skipped 'LABELLED_MS' acceptedMs 'AGREEMENT' totalAgree '/' allValid
if aligned=0 then exit 4
modelSet=.SpearTrainer~new~train(out||'/train.tsv')
m=modelSet[2]['profile-001']
m~save(out||'/speaker-model.tsv')
call lineout out||'/model-counts.tsv','phone'||'09'x||'frames'
do p over m~phones
  call lineout out||'/model-counts.tsv',p||'09'x||m~phoneCount(p)
end
call lineout out||'/model-counts.tsv'
say 'TRAINED_FRAMES' m~count 'PHONES' m~phones~items
/* The decoder vocabulary is frozen from training captions alone. */
lex=.stream~new(out||'/lexicon.tsv'); lex~open('WRITE REPLACE'); lex~lineout('word'||'09'x||'phones')
count=0
do w over dict~allIndexes~sort
  phones=dict[w]; valid=.true
  do i=1 to words(phones)
    if m~phoneCount(word(phones,i))<5 then valid=.false
  end
  if valid then do; lex~lineout(w||'09'x||phones); count+=1; end
end
lex~close
say 'FROZEN_VOCAB' count
say 'MODEL_SHA256' .SpearAudio~sha256(out||'/speaker-model.tsv')
say 'LEXICON_SHA256' .SpearAudio~sha256(out||'/lexicon.tsv')
::requires 'lib/caption.cls'
::requires 'spearteacher' LIBRARY
