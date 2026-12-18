/* Cross-package regression: actual SPEAR dev15 / Phonom dev7 / Topic dev3.
   Architecture Tom Dyer; fixture ChatGPT. No audio or trained data. */
parse arg phonomRoot topicRoot
if phonomRoot == '' | topicRoot == '' then exit 2
numeric digits 18
model=.TopicModel~load(topicRoot'/data')
p=.PhonomPredictor~new(phonomRoot'/model-gb',phonomRoot'/accents/en-GB-glottal-variants.tsv')
ranker=.SpearFollowerPhonom~new(p,.5,1,4)
root=.SpearFollowerState~new(model)
one=root~observe(.SpearFollowerEvidence~new(model~form('military'),0,1000,'VERIFIED-LEXICAL'))
two=one~observe(.SpearFollowerEvidence~new(model~form('commander'),1000,2000,'VERIFIED-LEXICAL'))
three=two~observe(.SpearFollowerEvidence~new(model~form('army'),2000,3000,'VERIFIED-LEXICAL'))
eng=p~wordToPhonemes('engagement')[1]
span=.SpearPhoneSpan~new(3000,4000,eng~makeArray(' '),0)
spans=.array~of(span)
do state over .array~of(root,one,two)
  bridge=.PhonomTopicPredictor~new(p,state~session)
  call check \bridge~topicLock~locked,'pre-lock state'
  options=ranker~rank(.SpearFollowerHistory~new(state),spans)
  call check options~items>0,'compatible speech evidence'
  do option over options
    call check option~topicBonus=0,'no lexical boost before topic lock'
    call check option~span==span,'original acoustic span retained'
  end
end
bridge=.PhonomTopicPredictor~new(p,three~session)
call check bridge~topicLock~locked,'three confirmed cues acquire lock'
a=ranker~rank(.SpearFollowerHistory~new(three),spans)[1]
call check a~word=='engagement','same lexical form'
call check a~form==model~form('engagement'),'native lexical object'
call check a~concept==model~concepts['battle'],'native warfare concept'
call check a~topicBonus>0,'locked warfare provides lexical boost'
call check a~span==span,'no replacement acoustic arc'
control=.SpearFollowerPhonom~new(p,.5,0,4)~rank(.SpearFollowerHistory~new(three),spans)[1]
call check control~phonomScore=a~phonomScore & control~topicBonus=0,'separate score on same complete pronunciation'
guess=.SpearFollowerHistory~new(three)~extend(a)
call check guess~state~evidence~items=three~evidence~items,'prediction does not train'
expired=three~advance(123001)
later=.SpearPhoneSpan~new(123001,124001,eng~makeArray(' '),0)
b=ranker~rank(.SpearFollowerHistory~new(expired),.array~of(later))[1]
call check b~topicBonus=0,'expired evidence cannot influence ranking'
say 'PHONOM_SPEAR_LOCK_CONTRACT_PASS'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL:' label
    exit 1
  end
  say 'PASS:' label
  return
::requires 'lib/topic_follower.cls'
::requires 'PhonomPredictor.cls'
