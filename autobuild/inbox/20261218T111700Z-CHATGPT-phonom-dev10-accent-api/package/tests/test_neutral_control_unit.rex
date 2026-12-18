/* Isolate the topic bridge with a controlled lexical-provider fixture.
   Architecture: Tom Dyer. Code: ChatGPT. Actual Topic Follower session. */
use strict arg topicRoot
numeric digits 18
model = .TopicModel~load(topicRoot'/data')
session = model~session
p = .PhonomNeutralFixture~new
bridge = .PhonomTopicPredictor~new(p,session)
call check \bridge~topicLock~locked,'initially unlocked'
a = bridge~predict(.nil,'R','',1)
b = bridge~predictNeutral(.nil,'R','',1)
call check a[1]~string == b[1]~string,'unlocked top-K equivalent'
session~observe('military commander army')
call check bridge~topicLock~locked,'confirmed topic lock'
oldEvidence = session~evidence
oldObserved = session~observed
/* The fixture deliberately makes the topic-sensitive choice a lexical
   loser. Both compatible rows must be considered before top-K. */
a = bridge~predict(.nil,'R','',1)
b = bridge~predictNeutral(.nil,'R','',1)
call check a[1]~string == 'engagement','topic can rescue a lower lexical candidate'
call check b[1]~string == 'wedding','neutral shortlist does not inherit topic selection'
call check b[1]~topicFactor = 1 & b[1]~score = b[1]~baseScore,'neutral score factorisation'
c = bridge~predictNeutral(.nil,'R','',2)
call check c[1]~probability = b[1]~probability,'full denominator independent of limit'
call check abs(c[1]~probability+c[2]~probability-1)<.000000001,'full denominator'
call check c[2]~form == model~form('engagement'),'native form retained'
call check c[2]~concept == a[1]~concept & c[2]~concept \== .nil,'native sense retained even in lexical control'
call check c[2]~topicLock == bridge~topicLock,'real lock snapshot retained'
b = bridge~predictNeutral(.nil,'','',1)
call check p~lastFactors~items = 0 & b[1]~string == 'wedding','optimised next-word receives empty factor table'
a = bridge~predict(.nil,'','',1)
call check p~lastFactors~items > 0 & a[1]~string == 'engagement','normal cache not poisoned by neutral call'
b = bridge~predictNeutral(.nil,'','',1)
call check p~lastFactors~items = 0 & b[1]~string == 'wedding','neutral after normal cache'
b = bridge~predictAllophonesNeutral(.nil,'SURFACE','',1)
call check p~lastEvidence == 'R' & b[1]~string == 'wedding','allophone conversion delegated'
slots = .array~of(.table~new)
slots[1]['R'] = .5
b = bridge~predictWeightedAllophonesNeutral(.nil,slots,'',2)
call check b[1]~string == 'wedding' & b[1]~topicFactor = 1,'weighted shortlist neutral'
call check b[1]~acousticFactor = .5 & b[1]~score = b[1]~baseScore*.5,'acoustic weight retained'
call check b[2]~probability = c[2]~probability,'common weight preserves full normalisation'
call check session~observed = oldObserved & session~evidence = oldEvidence,'queries do not train'
signal on syntax name rejected
bad = bridge~predictWeightedAllophonesNeutral(.nil,.nil)
say 'FAIL: accepted nil evidence'; exit 1
rejected:
signal off syntax
call check 1,'nil weighted evidence rejected'
say 'PHONOM_NEUTRAL_CONTROL_UNIT_PASS'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL:' label
    exit 1
  end
  say 'PASS:' label
  return
::class PhonomNeutralFixture
::attribute lastFactors get
::attribute lastEvidence get
::method profileId
  return 'en-GB-RP'
::method hasWord
  use strict arg w
  return w == 'engagement' | w == 'wedding'
::method compatibleCandidates
  expose lastEvidence
  use strict arg history,evidence,keys,phoneMode,keyMode
  lastEvidence = evidence
  return .array~of(self~row('engagement',10),self~row('wedding',11))
::method compatibleWeightedCandidates
  use strict arg history,slots,keys,phoneMode,keyMode,profile
  rows = self~compatibleCandidates(history,'R',keys,phoneMode,keyMode)
  do r over rows
    r['BASE_SCORE'] = r['SCORE']
    r['ACOUSTIC_FACTOR'] = slots[1]['R']
    r['SCORE'] = r['BASE_SCORE']*r['ACOUSTIC_FACTOR']
  end
  return rows
::method allophonesToPhonemes
  use strict arg evidence,profile
  if evidence == 'SURFACE' then return 'R'
  raise syntax 93.900 array('Fixture expects SURFACE')
::method nextWithFactors
  expose lastFactors
  use strict arg history,factors,limit
  numeric digits 18
  lastFactors = factors~copy
  rows = .array~new
  total = 0
  do w over .array~of('engagement','wedding')
    base = 10
    if w == 'wedding' then base = 11
    f = 1
    if factors~hasIndex(w) then f = factors[w]
    rows~append(.array~of(self~row(w,base),base*f,f))
    total += base*f
  end
  if rows[1][2] < rows[2][2] then do
    temp = rows[1]; rows[1] = rows[2]; rows[2] = temp
  end
  return .array~of(rows~section(1,min(limit,2)),total)
::method row private
  use strict arg w,score
  row = .directory~new
  row['WORD'] = w
  row['SCORE'] = score
  row['PHONES'] = 'R'
  row['T9'] = '7'
  return row
::requires 'PhonomTopicPredictor.cls'
