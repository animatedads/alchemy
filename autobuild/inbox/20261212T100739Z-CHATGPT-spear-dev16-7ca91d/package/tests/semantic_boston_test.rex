/* Actual released Boston Crab Reader/ConceptStore; no fixture extensions. */
parse arg topicRoot phonomRoot bostonRoot work
if topicRoot=='' | phonomRoot=='' | bostonRoot=='' | work=='' then exit 2
numeric digits 18
checks=0
reader=.Reader~new(bostonRoot)
store=reader~cs
model=.TopicModel~load(topicRoot,bostonRoot,store)
mil=store~concept('military-personnel')
combat=store~concept('oewn:00955670-n')
marriage=store~concept('oewn:07242871-n')
if mil==.nil | combat==.nil | marriage==.nil then exit 3
call check combat~id=='battle' & marriage~id=='betrothal','actual Boston names and OEWN aliases'
call check model~conceptBySynset('00955670-n')==combat & model~conceptBySynset('oewn:07242871-n')==marriage,'Topic Follower aliases preserve exact objects'
call check model~conceptStatus(combat~id)=='CANONICAL' & model~conceptStatus(marriage~id)=='CANONICAL','both actual live bindings'
call check model~concepts[combat~id]==combat & model~concepts[marriage~id]==marriage,'exact Reader objects'
call check combat~parent==store~concept('military-action') & marriage~parent==store~concept('promise'),'actual graph parentage'
call check model~ownsConcept(mil),'store-owned military object accepted'
anchor=.SpearFollowerEvidence~new(mil,0,400,'EXTERNAL-CONFIRMATION')
scorer=.SpearGraphTopicScorer~new(model,.array~of(anchor))
wed=.SpearGraphTopicScorer~new(model,.array~of(.SpearFollowerEvidence~new(model~form('wedding'),0,400,'VERIFIED-LEXICAL')))
call check scorer~annotate('engagement',400)[2]~concept==combat,'concept anchor selects original combat object'
call check wed~annotate('engagement',400)[2]~concept==marriage,'lexical anchor selects original marriage object'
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
sha=.SpearAudio~sha256(g)
opts=.array~of(128,2,.5,2,20,1.5,1,4)
paths=.SpearSemanticGraph~decode(phonomRoot,g,sha,scorer,opts)
wpaths=.SpearSemanticGraph~decode(phonomRoot,g,sha,wed,opts)
call check paths[1]~sentence~string=='military engagement' & wpaths[1]~sentence~string==paths[1]~sentence~string,'same continuous phones and words'
call check paths[1]~sentence[2]~concept==combat & wpaths[1]~sentence[2]~concept==marriage,'different live Boston objects from identical phones'
call check paths[1]~words[2]~observation~concept==combat & wpaths[1]~words[2]~observation~concept==marriage,'timed words retain same exact objects'
call check paths[1]~sentence~concepts[2]==store~concept(combat~id) & wpaths[1]~sentence~concepts[2]==store~concept(marriage~id),'arrays contain exact live objects'
call check paths[1]~sentence[2]~senses~items==2 & paths[1]~sentence[2]~senses[2]~concept==marriage,'rejected sense remains live alternative'
call check wpaths[1]~sentence[2]~senses~items==2 & wpaths[1]~sentence[2]~senses[2]~concept==combat,'other rejected sense remains live alternative'
call check scorer~evidence~items==1 & wed~evidence~items==1,'predictions did not mutate evidence'
say checks 'actual Boston Crab v0.40 semantic checks passed'
exit 0
check:
  use strict arg pass,label
  if \pass then do; say 'FAIL' label; exit 1; end
  checks+=1; say 'PASS' label
  return
::requires 'lib/semantic_graph.cls'
::requires 'lib/hypothesis.cls'
::requires 'reader.cls'
