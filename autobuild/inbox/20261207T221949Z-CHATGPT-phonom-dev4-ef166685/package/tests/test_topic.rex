/* Integrated qualification against the published Topic Follower package. */
numeric digits 18
use strict arg root
m = .TopicModel~load(root'/data')
p = .PhonomPredictor~new('model-gb')
neutral = m~session
war = m~session~observe('The military commander ordered the army to prepare for combat')
marriage = m~session~observe('The couple chose a date for their wedding ceremony and announced their betrothal')
/* Keep the same histories and evidence; only the session changes. */
n = .PhonomTopicPredictor~new(p,neutral)
w = .PhonomTopicPredictor~new(p,war)
j = .PhonomTopicPredictor~new(p,marriage)
call check p~compatibleCandidates(.nil,'','')~items = p~vocabularySize, 'whole vocabulary'
a = p~compatibleCandidates(.nil,'','7464')
seen = .set~new
do row over a
  call check left(row['T9'],4) == '7464', 'complete pool preserves prefix'
  call check \seen~hasIndex(row['WORD']), 'pool no duplicate'
  seen~put(row['WORD'])
end
a = p~predict(.nil,'','7464',5)
b = n~predict(.nil,'','7464',5)
do i=1 to a~items
  call check a[i]['WORD'] == b[i]~string, 'neutral ordering'
  call check a[i]['SCORE'] == b[i]~baseScore & b[i]~topicFactor = 1, 'neutral scoring'
end
call check b[1]~string == 'single', 'neutral single'
call check j~predict(.nil,'','7464',1)[1]~string == 'ring', 'marriage rescues ring'
call check w~predict(.nil,'','364',1)[1]~string == 'engagement', 'warfare rescues engagement'
call check p~predict(.nil,'','364',1)[1]['WORD'] == 'doing', 'lexical top one would lose engagement'
phones = 'IH N G EY JH M AX N T'
a = n~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
b = w~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
c = j~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
call check a~items = 1 & b~items = 1 & c~items = 1, 'exact joint evidence'
call check a[1]~string == 'engagement' & a[1]~concept == .nil, 'unresolved ambiguity preserved'
call check b[1]~hypothesis~isA(.WordHypothesis), 'native hypothesis'
call check b[1]~form == m~form('engagement'), 'native lexical form identity'
call check b[1]~concept == m~concepts['tf:combat-engagement'], 'combat graph identity'
call check c[1]~concept == m~concepts['tf:marriage-engagement'], 'marriage graph identity'
call check b[1]~senses~items = 2 & c[1]~senses~items = 2, 'all senses retained'
call check b[1]~probability = 1 & c[1]~probability = 1, 'one compatible word'
call check b[1]~phones == phones & b[1]~t9 == '3642436368', 'evidence preserved'
call check w~predict(.nil,phones,'999','5','COMPLETE','COMPLETE')~items = 0, 'no incompatible word'
call check j~predict(.nil,'','7464',10,'PREFIX','COMPLETE')[1]~t9 == '7464', 'exact T9'
a = w~predict(.nil,'','364',1)
b = w~predict(.nil,'','364',100)
call check a[1]~probability == b[1]~probability, 'normalisation independent of top K'
total = 0
do o over b
  total += o~probability
  call check o~topicFactor >= .125 & o~topicFactor <= 8, 'bounded topic multiplier'
  if o~string == 'dog' then call check o~topicFactor = 1, 'unknown word remains neutral'
end
call check abs(total-1) < .000000001, 'normalised complete candidate set'
before = war~observed
evidence = war~evidence
count = m~forms~items
a = w~predict('i would','L','',8)
call check war~observed = before & war~evidence = evidence & m~forms~items = count, 'prediction side effect free'
call check rejects(j,a[1]), 'cross-session acceptance rejected'
obs = w~accept(a[1])
call check war~observed = before+1 & obs~string == a[1]~string, 'confirmed word observed once'
call check obs~isA(.TokenObservation), 'native observation returned'
s = m~session
s~observeConcept(m~concepts['tf:combat-engagement'])
f = .PhonomTopicPredictor~new(p,s)
call check f~predict(.nil,phones,'',1,'COMPLETE')[1]~concept == m~concepts['tf:combat-engagement'], 'explicit graph observation'
say 'TOPIC_INTEGRATION_PASS'
call time 'R'
do i = 1 to 100
  a = w~predict(.nil,'','7464',5)
end
say 'TOPIC_T9_PREFIX_100_SECONDS='time('E')
call time 'R'
a = w~predict('','','',5)
say 'TOPIC_NEXT_WORD_SECONDS='time('E')
exit 0
check:
  use strict arg ok,msg
  if \ok then do
    say 'FAIL:' msg
    exit 1
  end
  return
rejects:
  use strict arg predictor,candidate
  signal on syntax name rejected
  a = predictor~accept(candidate)
  return .false
rejected:
  return .true
::requires 'PhonomTopicPredictor.cls'
