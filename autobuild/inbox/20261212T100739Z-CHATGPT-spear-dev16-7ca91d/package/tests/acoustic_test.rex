/* Fixture-only test. Never use these artificial scores as English ASR results. */
numeric digits 18
failures=0; checks=0
base='work/synthetic'
ix=.SpearFields~readRows(base||'/index.tsv','segment_id'||'09'x||'speaker_id'||'09'x||'split'||'09'x||'duration_ms'||'09'x||'text')
call check ix[2]~items = 0,'synthetic index'
header=.SpearFields~header
train=.stream~new(base||'/train.tsv'); train~open('WRITE REPLACE'); train~lineout(header)
all=.stream~new(base||'/evaluator.tsv'); all~open('WRITE REPLACE'); all~lineout(header)
do row over ix[1]
  id=row['segment_id']; sp=row['speaker_id']; split=row['split']
  path=base||'/'||id||'.pcm'; align=base||'/'||id||'.phones.tsv'
  a=.array~of(id,id,id,.SpearAudio~sha256(path),path,'0',row['duration_ms'],sp,'synthetic-fixture','1','1','0',row['text'],row['text'],'synthetic-fixture','1','',.SpearAudio~sha256(align)||':'||align,'synthetic-aligned',split,split=='train','','approved')
  line=a~toString('L','09'x)
  all~lineout(line)
  if split=='train' then train~lineout(line)
end
train~close; all~close
c=.SpearCorpus~new
r=c~validate(base||'/evaluator.tsv')
if r['errors']~items>0 then do e over r['errors']; say e; end
call check r['errors']~items=0,'separate recording groups'
call check r['training']~items=6 & r['testing']~items=6,'6 training and 6 independent test clips'
modelSet=.SpearTrainer~new~train(base||'/train.tsv')
u=modelSet[1]; experts=modelSet[2]
call check experts~items=2,'two independent experts'
call check u~count=experts['ref-A']~count+experts['ref-B']~count,'pooled control sees exactly both expert corpora'
do ph over u~phones
  call check u~phoneCount(ph)=experts['ref-A']~phoneCount(ph)+experts['ref-B']~phoneCount(ph),'equal corpus phone' ph
end
u~save(base||'/universal.tsv')
experts['ref-A']~save(base||'/expert-A.tsv')
experts['ref-B']~save(base||'/expert-B.tsv')
loaded=.SpearAcousticModel~load(base||'/universal.tsv')
call check loaded~count=u~count,'model serialization count'
first=r['testing']['te01']
features=SpearFeatures(.SpearAudio~slice(first['local_audio_ref'],0,first['end_ms']))
call check features~items=(first['end_ms']-25)%10+1 & features[1]~items=13,'feature frame count and dimension'
cost1=u~costs('AA',features); cost2=loaded~costs('AA',features)
call check abs(cost1[1]-cost2[1])<0.000001,'model serialization score'
lex=.SpearLexicon~load(base||'/lexicon.tsv'); decoder=.SpearWordDecoder~new
models=.directory~new; models['U0']=u; models['A']=experts['ref-A']; models['B']=experts['ref-B']
times=.directory~new
do arm over models~allIndexes~sort
  prediction=.stream~new(base||'/pred-'||arm||'.tsv')
  prediction~open('WRITE REPLACE')
  prediction~lineout('segment_id'||'09'x||'status'||'09'x||'hypothesis_normalized')
  elapsed=time('R')
  do id over r['testing']~allIndexes~sort
    g=r['testing'][id]
    /* Decoder receives only features, model and a shared lexicon. No reference labels. */
    data=SpearFeatures(.SpearAudio~slice(g['local_audio_ref'],g['start_ms'],g['end_ms']))
    out=decoder~decode(data,models[arm],lex)
    status='OK'
    if out[2]==.nil then status='REJECT'
    prediction~lineout(id||'09'x||status||'09'x||out[1])
    say 'DECODE' arm id '=>' out[1]
  end
  elapsed=time('E'); times[arm]=elapsed
  prediction~close
  score=.SpearScorer~new~score(r,base||'/pred-'||arm||'.tsv')
  call check score['errors']~items=0,'complete scored test for' arm
  say 'SYNTHETIC_RESULT' arm 'MICRO_WER' score['metrics']['micro_wer'] 'KNOWN_MACRO' score['metrics']['seen_macro_wer'] 'UNSEEN_MACRO' score['metrics']['unseen_macro_wer'] 'SECONDS' elapsed
  if arm=='U0' then call check score['metrics']['micro_wer']=0,'pooled decodes artificial held-outs'
  if arm=='A' then call check score['speakers']['ref-A'][5]=0 & score['speakers']['unseen-C'][5]=0,'A recognizes own and similar artificial profile'
  if arm=='B' then call check score['speakers']['ref-B'][5]=0 & score['speakers']['unseen-D'][5]=0,'B recognizes own and similar artificial profile'
end
/* Expected rejection paths, using condition trapping. */
call check fails('mixed',base),'trainer refuses test labels'
call check fails('short',base),'short PCM rejected'
call check fails('missing',base),'missing phone coverage rejected'
call check fails('invalidmodel',base),'invalid model refused'
say checks 'checks;' failures 'failures'
exit(failures>0)

check: procedure expose checks failures
  use arg condition,label
  checks+=1
  if condition then say 'PASS' label
  else do; say 'FAIL' label; failures+=1; end
  return

fails: procedure
  use arg mode,base
  signal on syntax name expectedError
  select
    when mode=='mixed' then x=.SpearTrainer~new~train(base||'/evaluator.tsv')
    when mode=='short' then x=SpearFeatures('00'x)
    when mode=='missing' then x=.SpearAcousticModel~new~costs('UNSEEN',.array~new)
    when mode=='invalidmodel' then x=.SpearAcousticModel~load(base||'/index.tsv')
    otherwise return 0
  end
  return 0
expectedError:
  return 1
::requires 'lib/acoustic.cls'
::requires 'spearacoustic' LIBRARY
