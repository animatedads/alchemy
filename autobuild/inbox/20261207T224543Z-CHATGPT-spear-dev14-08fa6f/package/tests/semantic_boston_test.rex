/* Released Boston Crab canonical-store integration, not a substitute graph. */
parse arg topicRoot phonomRoot bostonRoot work
if topicRoot=='' | phonomRoot=='' | bostonRoot=='' | work=='' then exit 2
numeric digits 18
store=.ConceptStore~new(bostonRoot||'/concepts.words')
model=.TopicModel~load(topicRoot,bostonRoot,store)
mil=store~concept('military-personnel')
if mil==.nil then exit 3
call check model~ownsConcept(mil),'published military object is live'
call check model~conceptStatus('engagement~00955670-n')=='PENDING_IMPORT','missing combat synset honestly marked pending'
call check model~conceptStatus('engagement~07242871-n')=='PENDING_IMPORT','missing marriage synset honestly marked pending'
pendingAnchor=.SpearFollowerEvidence~new(mil,0,400,'EXTERNAL-CONFIRMATION')
pendingScorer=.SpearGraphTopicScorer~new(model,.array~of(pendingAnchor))
pendingConcept=pendingScorer~annotate('engagement',400)[2]~concept
call check pendingConcept==model~concepts['engagement~00955670-n'] & pendingConcept~isA(.TopicConcept),'pending selection is source fallback, not live graph object'
/* Isolated in-memory extensions exercise actual Boston Crab object binding;
   they do not amend the published Boston Crab graph or pretend OEWN import. */
combat=store~extend('engagement~00955670-n','battle')
/* Marriage remains explicitly pending. */
if combat==.nil then exit 3
model=.TopicModel~load(topicRoot,bostonRoot,store)
call check model~conceptStatus(combat~id)=='CANONICAL','canonical combat binding'
call check model~concepts[combat~id]==combat,'store owns exact concept object'
call check model~ownsConcept(mil),'store-owned military object accepted'
anchor=.SpearFollowerEvidence~new(mil,0,400,'EXTERNAL-CONFIRMATION')
scorer=.SpearGraphTopicScorer~new(model,.array~of(anchor))
call check scorer~annotate('engagement',400)[2]~concept==combat,'concept anchor selects original combat object'
g=work||'/semantic-boston.tsv'
f=.stream~new(g)
if f~open('WRITE REPLACE')\=='READY:' then exit 4
f~lineout(.SpearHypothesis~header)
seq='M IH L IH T AH R IY IH N G EY JH M AH N T'
do i=1 to words(seq)
  st=(i-1)*50; en=i*50; ph=word(seq,i)
  row=.array~of(st,en,st,ph,ph||'.01',0,0,0,0,0,0,1,1,1)
  f~lineout(row~toString('L','09'x))
end
f~close
paths=.SpearSemanticGraph~decode(phonomRoot,g,.SpearAudio~sha256(g),scorer,.array~of(128,2,.5,2,20,1.5,1,4))
call check paths[1]~sentence~string=='military engagement','continuous path from phones'
call check paths[1]~sentence[2]~concept==combat,'unflattened Boston Crab object in result'
call check paths[1]~words[2]~observation~concept==combat,'timed word retains same canonical object'
call check paths[1]~sentence~concepts[2]==store~concept(combat~id),'array contains exact live object'
say '12 live Boston Crab v0.40 semantic checks passed'
exit 0
check:
  use strict arg pass,label
  if \pass then do; say 'FAIL' label; exit 1; end
  say 'PASS' label
  return
::requires 'lib/semantic_graph.cls'
::requires 'lib/hypothesis.cls'
::requires 'reader.cls'
