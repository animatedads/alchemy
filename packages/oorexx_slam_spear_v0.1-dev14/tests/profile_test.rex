/* Artificial tone-like units, not human speech. Dev thresholds use only
   dev clips. Test clips get independent unseen pseudo-keys. */
numeric digits 18
checks=0; failures=0; base='work/routing'
ix=.SpearFields~readRows(base||'/index.tsv','segment_id'||'09'x||'speaker_id'||'09'x||'split'||'09'x||'duration_ms'||'09'x||'text')
call check ix[2]~items=0,'routing fixture index'
head=.SpearFields~header
train=.stream~new(base||'/train.tsv'); train~open('WRITE REPLACE'); train~lineout(head)
ev=.stream~new(base||'/evaluator.tsv'); ev~open('WRITE REPLACE'); ev~lineout(head)
do row over ix[1]
  id=row['segment_id']; sp=row['speaker_id']; split=row['split']
  path=base||'/'||id||'.pcm'; al=base||'/'||id||'.phones.tsv'
  a=.array~of(id,id,id,.SpearAudio~sha256(path),path,'0',row['duration_ms'],sp,'synthetic-fixture','1','1','0',row['text'],row['text'],'synthetic-fixture','1','',.SpearAudio~sha256(al)||':'||al,'synthetic-aligned',split,split=='train','','approved')
  line=a~toString('L','09'x); ev~lineout(line)
  if split=='train' then train~lineout(line)
end
train~close; ev~close
corpus=.SpearCorpus~new; report=corpus~validate(base||'/evaluator.tsv')
call check report['errors']~items=0,'disjoint development and test unseen keys'
if report['errors']~items>0 then do e over report['errors']; say e; end
if report['errors']~items>0 then exit 1
v=corpus~verifySources(report)
call check v[2]~items=0,'all synthetic source hashes'
pair=.SpearTrainer~new~train(base||'/train.tsv')
u=pair[1]; e=pair[2]; lex=.SpearLexicon~load(base||'/lexicon.tsv')
call check u~count=e['ref-A']~count+e['ref-B']~count,'equal corpus'
/* Probe scores on development only. Threshold values do not see test. */
probe=.SpearProfileRouter~new(u,e,lex,.SpearRoutePolicy~new(20,128,8,0.00001,0.00001,1E9))
inv=probe~inventory
call check inv['ELIGIBLE']~items=2,'two complete profiles'
mg=.nil; mm=.nil; hi=.nil; lo=.nil
do row over report['rows']
  if row['split']\=='dev' then iterate
  f=SpearFeatures(.SpearAudio~slice(row['local_audio_ref'],row['start_ms'],row['end_ms']))
  d=probe~route(f)
  say 'DEV' row['segment_id'] 'BEST' d['BEST'] 'COST' d['BEST_COST'] 'MARGIN' d['MARGIN'] 'GAIN' d['GAIN']
  if row['speaker_id']=='dev-OOD' then do
    if lo==.nil then lo=d['BEST_COST']
    else lo=min(lo,d['BEST_COST'])
    iterate
  end
  expected='ref-A'
  if row['speaker_id']=='dev-B' then expected='ref-B'
  call check d['BEST']==expected & d['GAIN']>0 & d['MARGIN']>0,'dev acoustic proximity' row['segment_id']
  if mg==.nil then do; mg=d['GAIN']; mm=d['MARGIN']; hi=d['BEST_COST']; end
  else do; mg=min(mg,d['GAIN']); mm=min(mm,d['MARGIN']); hi=max(hi,d['BEST_COST']); end
end
call check lo>hi & mg>0 & mm>0,'development thresholds separable'
if lo<=hi | mg<=0 | mm<=0 then exit 1
gain=mg/2; margin=mm/2; ceiling=(lo+hi)/2
policy=.SpearRoutePolicy~new(20,128,8,gain,margin,ceiling)
say 'FROZEN_SYNTHETIC_POLICY gain='gain 'margin='margin 'maxcost='ceiling
/* Freeze the policy on disk prior to first test feature read. */
policy~save(base||'/frozen_policy.tsv')
loaded=.SpearRoutePolicy~load(base||'/frozen_policy.tsv')
call check loaded~minGain=policy~minGain & loaded~minMargin=policy~minMargin & loaded~maxCost=policy~maxCost,'policy serialization'
router=.SpearProfileRouter~new(u,e,lex,loaded)
u~save(base||'/universal.tsv')
e['ref-A']~save(base||'/expert-A.tsv')
e['ref-B']~save(base||'/expert-B.tsv')
/* The decoder and router receive only audio features. Labels are consulted
   by this fixture evaluator after predictions have been emitted. */
pr=.stream~new(base||'/pred-routing.tsv'); pr~open('WRITE REPLACE')
pr~lineout('segment_id'||'09'x||'status'||'09'x||'hypothesis_normalized')
pu=.stream~new(base||'/pred-pooled.tsv'); pu~open('WRITE REPLACE')
pu~lineout('segment_id'||'09'x||'status'||'09'x||'hypothesis_normalized')
dec=.SpearWordDecoder~new; choices=.directory~new
do id over report['testing']~allIndexes~sort
  g=report['testing'][id]
  data=SpearFeatures(.SpearAudio~slice(g['local_audio_ref'],g['start_ms'],g['end_ms']))
  a=router~recognize(data); d=a['ROUTE']; choices[id]=d
  b=dec~decode(data,u,lex)
  status='OK'; if a['COST']==.nil then status='REJECT'
  pr~lineout(id||'09'x||status||'09'x||a['TEXT'])
  status='OK'; if b[2]==.nil then status='REJECT'
  pu~lineout(id||'09'x||status||'09'x||b[1])
  say 'TEST' id 'ROUTE' d['PROFILE'] d['REASON'] 'COST' d['BEST_COST'] 'TEXT' a['TEXT']
end
pr~close; pu~close
expected=.array~of('ref-A','ref-B','ref-A','ref-B','ref-A','ref-B','@POOLED','@POOLED')
do i=1 to 8
  id='ht'||right(i,2,'0')
  call check choices[id]['PROFILE']==expected[i],'held-out routing' id
end
a=.SpearScorer~new~score(report,base||'/pred-routing.tsv')
b=.SpearScorer~new~score(report,base||'/pred-pooled.tsv')
call check a['errors']~items=0 & b['errors']~items=0,'complete WER for both arms'
if a['errors']~items=0 & b['errors']~items=0 then do
  say 'SYNTHETIC_ONLY routed micro WER' a['metrics']['micro_wer'] 'unseen macro' a['metrics']['unseen_macro_wer']
  say 'SYNTHETIC_ONLY pooled micro WER' b['metrics']['micro_wer'] 'unseen macro' b['metrics']['unseen_macro_wer']
end
/* Explicit policies and edge cases. Don't calibrate with holdout data. */
g=report['testing']['ht01']; f=SpearFeatures(.SpearAudio~slice(g['local_audio_ref'],g['start_ms'],g['end_ms']))
short=.array~of(f[1])
call check router~route(short)['REASON']=='TOO_SHORT','short calibration window fallback'
dup=.directory~new; dup['equal-1']=e['ref-A']; dup['equal-2']=e['ref-A']
other=.SpearProfileRouter~new(u,dup,lex,policy)
call check other~route(f)['REASON']=='AMBIGUOUS','identical experts do not win by sort order'
one=.directory~new; one['single']=e['ref-A']
other=.SpearProfileRouter~new(u,one,lex,policy)
call check other~route(f)['REASON']=='NO_RUNNER_UP','single expert requires comparison'
bad=.directory~new; bad['incomplete']=.SpearAcousticModel~new
other=.SpearProfileRouter~new(u,bad,lex,policy)
call check other~inventory['EXCLUDED']~items=1 & other~route(f)['REASON']=='NO_ELIGIBLE_EXPERT','incomplete inventory fallback'
snap=router~selectedModel('ref-A'); before=router~route(f)['BEST_COST']
/* A returned selectedModel is independent of frozen routing state. */
snap~add('AA',.array~of(f[1]))
call check router~route(f)['BEST_COST']=before,'snapshot isolation'
call check rejected('policy',router),'invalid policy refused'
call check rejected('unknown',router),'unknown expert refused'
call check rejected('empty',router),'empty feature input refused'
call check router~route(f)['SAMPLED']<=128,'bounded deterministic sampling'
call check router~route(f)['BEST_COST']=router~route(f)['BEST_COST'],'deterministic repeated score'
many=.directory~new
do i=1 to 256
  if i//2=0 then many['profile-'||right(i,4,'0')]=e['ref-A']
  else many['profile-'||right(i,4,'0')]=e['ref-B']
end
large=.SpearProfileRouter~new(u,many,lex,policy)
elapsed=time('R'); route=large~route(f); elapsed=time('E')
call check route['SCORES']~items=256 & route['REASON']=='AMBIGUOUS','256-profile bounded exhaustive routing'
say 'SYNTHETIC_SCALE profiles=256 sampled='route['SAMPLED'] 'elapsed_seconds='elapsed
say checks 'checks;' failures 'failures'
exit(failures>0)

check: procedure expose checks failures
  use arg ok,label
  checks+=1
  if ok then say 'PASS' label
  else do; failures+=1; say 'FAIL' label; end
  return
rejected: procedure
  use arg mode,router
  signal on syntax name caught
  select
    when mode=='policy' then x=.SpearRoutePolicy~new(20,128,8,0,0,20)
    when mode=='unknown' then x=router~selectedModel('absent')
    when mode=='empty' then x=router~route(.array~new)
    otherwise return .false
  end
  return .false
caught:
  return .true
::requires 'lib/profile.cls'
::requires 'spearacoustic' LIBRARY
