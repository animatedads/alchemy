/* Cross-package consumer qualification using Phonom dev3's actual model,
   predictor and bridge. Topic Follower supplies the shared graph objects. */
numeric digits 18
use strict arg phonomRoot
model = .TopicModel~load('data')
predictor = .PhonomPredictor~new(phonomRoot'/model-gb')
neutral = model~session
war = model~session~observe('The military commander ordered the army to prepare for combat')
marriage = model~session~observe('The couple chose a date for their wedding ceremony and announced their betrothal')
nBridge = .PhonomTopicPredictor~new(predictor,neutral)
wBridge = .PhonomTopicPredictor~new(predictor,war)
mBridge = .PhonomTopicPredictor~new(predictor,marriage)
phones = 'IH N G EY JH M AX N T'
a = nBridge~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
b = wBridge~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
c = mBridge~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
call check a~items == 1 & b~items == 1 & c~items == 1, 'joint acoustic/T9 evidence exact'
call check a[1]~concept == .nil, 'word certainty is not sense certainty'
call check b[1]~form == c[1]~form & b[1]~form == model~form('engagement'), 'shared canonical form'
call check b[1]~concept == model~concepts['engagement~00955670-n'], 'combat object identity'
call check c[1]~concept == model~concepts['engagement~07242871-n'], 'marriage object identity'
call check b[1]~senses~items == 2 & c[1]~senses~items == 2, 'sense alternatives retained'
call check b[1]~probability == 1 & c[1]~probability == 1, 'normalised compatible candidate'
call check wBridge~predict(.nil,phones,'999',5,'COMPLETE','COMPLETE')~items == 0, 'hard constraints preserved'
call check predictor~predict(.nil,'','364',1)[1]['WORD'] == 'doing', 'lexical baseline'
call check wBridge~predict(.nil,'','364',1)[1]~string == 'engagement', 'topic can rescue candidate'
call check mBridge~predict(.nil,'','7464',1)[1]~string == 'ring', 'marriage topic promotes ring'
before = war~observed
a = wBridge~predict(.nil,phones,'',1,'COMPLETE')
call check war~observed == before, 'prediction is not observation'
observation = wBridge~accept(a[1])
call check observation~form == model~form('engagement'), 'accept returns actual observed object'
call check war~observed == before + 1, 'one confirmed observation'
say 'PHONOM_DEV3_CROSS_PASS'
exit 0
check:
  use strict arg ok, msg
  if \ok then do
    say 'FAIL:' msg
    exit 1
  end
  return
::requires 'PhonomTopicPredictor.cls'
