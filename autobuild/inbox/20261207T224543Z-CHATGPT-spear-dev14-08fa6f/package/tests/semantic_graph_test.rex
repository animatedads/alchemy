/* Pure authored phone graph; no speech recording or ground truth leakage. */
parse arg topicRoot phonomRoot work
if topicRoot=='' | phonomRoot=='' | work=='' then exit 2
numeric digits 18
model=.TopicModel~load(topicRoot)
checks=0
g=work||'/semantic.tsv'
header=.SpearHypothesis~header
neutral=.SpearGraphTopicScorer~new(model)
mil=.SpearFollowerEvidence~new(model~form('military'),0,400,'VERIFIED-LEXICAL')
wed=.SpearFollowerEvidence~new(model~form('wedding'),0,400,'VERIFIED-LEXICAL')
war=.SpearGraphTopicScorer~new(model,.array~of(mil))
marriage=.SpearGraphTopicScorer~new(model,.array~of(wed))
call check war~annotate('engagement',0)[2]~concept==.nil,'future anchor cannot affect earlier word'
call check war~annotate('engagement',400)[2]~concept==model~concepts['engagement~00955670-n'],'canonical combat concept at observed time'
call check marriage~annotate('engagement',400)[2]~concept==model~concepts['engagement~07242871-n'],'canonical marriage concept'
call check war~annotate('engagement',120401)[2]~concept==.nil,'anchor expires after rolling context'
call check war~annotate('<unk>',400)[1]=0,'unknown form has neutral gain'
call writeGraph 'M IH L IH T AH R IY IH N G EY JH M AH N T',0,0
sha=.SpearAudio~sha256(g)
options=.array~of(128,2,.5,2,20,1.5,1,4)
paths=.SpearSemanticGraph~decode(phonomRoot,g,sha,war,options)
say 'WAR PATH:' paths[1]~sentence~string
call check paths[1]~sentence~string=='military engagement','word boundaries inferred across uninterrupted phone stream'
call check paths[1]~sentence[2]~concept==model~concepts['engagement~00955670-n'],'native graph object inside recognition path'
call check paths[1]~words[2]~wordStartMs=400 & paths[1]~words[2]~endMs=850,'inferred word interval no supplied boundary'
call check paths[1]~events~items=17,'every observed phone event preserved'
call check paths~items>=2,'competing completed object paths retained'
do p over paths
  call check p~sentence~isA(.TopicSentence),'native sentence for competing path'
  call check p~events[p~events~items]~endMs=850,'competing path covers entire timeline'
end
other=.SpearSemanticGraph~decode(phonomRoot,g,sha,marriage,options)
call check other[1]~sentence[2]~concept==model~concepts['engagement~07242871-n'],'identical acoustics with independently supplied marriage context'
call check paths[1]~sentence[2]~concept==model~concepts['engagement~00955670-n'],'other path cannot mutate concept history'
call check war~evidence~items=1 & marriage~evidence~items=1,'recognition never feeds predictions back'
a=paths[1]~sentence[2]~senses; a[1]=.nil
call check paths[1]~sentence[2]~concept==model~concepts['engagement~00955670-n'],'export sense-array mutation isolated'
offOpts=options~copy; offOpts[7]=0
off=.SpearSemanticGraph~decode(phonomRoot,g,sha,war,offOpts)
do e over off[1]~events
  call check e~topicBonus=0,'semantic-off costs neutral'
end
/* Unbroken ambiguous phones can be segmented in more than one way. */
call writeGraph 'AY S K R IY M',0,0
sha=.SpearAudio~sha256(g)
seg=.SpearSemanticGraph~decode(phonomRoot,g,sha,neutral,.array~of(256,0,.1,0,20,0,0,8))
boundaries=.set~new
do p over seg
  key=''
  do e over p~words
    key=key e~endMs
  end
  boundaries~put(key)
  say 'SEGMENTATION:' p~sentence~string key
end
call check boundaries~items>1,'different latent word boundaries survive'
/* Ring has a real marriage likelihood advantage in Topic Follower.
   The observed S wins without topic; R is a measured, nearby alternative. */
call writeGraph 'SIL SIL SIL SIL SIL SIL SIL SIL S IH NG',1,0,9,'R',.2
sha=.SpearAudio~sha256(g)
onOpts=.array~of(128,0,0,1,20,1.5,1,4)
noOpts=onOpts~copy; noOpts[7]=0
noTopic=.SpearSemanticGraph~decode(phonomRoot,g,sha,marriage,noOpts)
withTopic=.SpearSemanticGraph~decode(phonomRoot,g,sha,marriage,onOpts)
say 'TOPIC OFF:' noTopic[1]~sentence~string ' TOPIC ON:' withTopic[1]~sentence~string
call check noTopic[1]~events[9]~phone=='S','acoustic winner without topic'
call check withTopic[1]~sentence~string=='ring' & withTopic[1]~events[9]~phone=='R','topic changes word and close acoustic alternative'
call check withTopic[1]~events[9]~selected=0 & withTopic[1]~events[9]~acousticDelta=.2,'revised phoneme is real acoustic candidate'
call check withTopic[1]~words[1]~topicBonus>0,'topic contribution remains separately visible'
noRev=onOpts~copy
/* Selected-only mode prohibits revision. */
noRev[4]=-1
only=.SpearSemanticGraph~decode(phonomRoot,g,sha,marriage,noRev)
call check only[1]~events[9]~phone=='S','selected-only control cannot change observed arc'
/* Selected SIL and seam-ineligible alternatives may never be revised. */
call writeGraph 'SIL R IH NG SIL',1,1
sha=.SpearAudio~sha256(g)
out=.SpearSemanticGraph~decode(phonomRoot,g,sha,marriage,options)
call check out[1]~events[1]~phone=='SIL' & out[1]~events[5]~phone=='SIL','observed silence unchanged'
call check out[1]~events[2]~phone=='R' & out[1]~events[2]~selected,'seam-ineligible alternative cannot revise'
call writeGraph 'ZH ZH ZH',0,0
sha=.SpearAudio~sha256(g)
out=.SpearSemanticGraph~decode(phonomRoot,g,sha,neutral,options)
call check out[1]~events~items=3 & out[1]~sentence[1]~concept==.nil,'unknown acoustic events preserved'
call check out[1]~sentence[1]~string=='<unk>','unknown explicit'
say checks 'semantic graph checks passed'
exit 0
writeGraph:
  procedure expose g header
  use strict arg seq,alternate,ineligible,alternateAt=2,alternatePhone='S',alternateDelta=.1
  f=.stream~new(g)
  if f~open('WRITE REPLACE')\=='READY:' then exit 3
  f~lineout(header)
  do i=1 to words(seq)
    st=(i-1)*50; en=i*50; ph=word(seq,i)
    valid=1; e=st
    if alternate & i=alternateAt & ineligible then do; valid=0; e=st+5; end
    row=.array~of(st,en,e,ph,ph||'.01',0,0,0,0,0,0,1,1,valid)
    f~lineout(row~toString('L','09'x))
    if alternate & i=alternateAt then f~lineout(.array~of(st,en,e,alternatePhone,alternatePhone||'.01',alternateDelta,0,0,0,alternateDelta,alternateDelta,2,0,valid)~toString('L','09'x))
  end
  f~close
  return
check:
  use strict arg pass,label
  if \pass then do; say 'FAIL' label; exit 1; end
  checks+=1; say 'PASS' label
  return
::requires 'lib/semantic_graph.cls'
::requires 'lib/hypothesis.cls'
