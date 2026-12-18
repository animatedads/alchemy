/* Run from dev6 package root on the dev7 candidate branch. */
numeric digits 18
p = .PhonomPredictor~new('model-gb','accents/en-GB-glottal-variants.tsv')
slots = .array~new
do code over .array~of('B','R','IH','Q','IH','SH')
  t = .table~new
  t[code] = 1
  slots~append(t)
end
slots[4]['Q'] = .2
slots[4]['T'] = .8
e = .PhonomAcousticEvidence~new(p~accentProfile,slots)
call check e~canonical == 'B R IH T IH SH','canonical parents'
call check e~likelihood('B R IH T IH SH','COMPLETE') = .8,'max not sum'
call check e~likelihood('B R IH D IH SH','COMPLETE') = 0,'hard incompatibility'
call check e~likelihood('B R IH T IH SH S','COMPLETE') = 0,'complete length'
call check e~likelihood('B R IH T IH SH S','PREFIX') = .8,'prefix length'
a = p~predictWeightedAllophones(.nil,slots,'',5,'COMPLETE')
call check a~items > 0,'ranked options'
call check a[1]['WORD'] == 'british','British word'
call check a[1]['ACOUSTIC_FACTOR'] = .8,'acoustic factor retained'
call check a[1]['SCORE'] = a[1]['BASE_SCORE'] * .8,'separate scores'
call check p~predictWeightedAllophones(.nil,slots,'999',5,'COMPLETE','COMPLETE')~items = 0,'T9 remains hard'
u = .PhonomPredictor~new('model','accents/en-US-flap-variants.tsv')
t = .table~new
t['FLAP'] = .4
t['T'] = .9
f = .PhonomAcousticEvidence~new(u~accentProfile,.array~of(t))
call check f~likelihood('T') = .9,'ambiguous flap T'
call check f~likelihood('D') = .4,'ambiguous flap D'
call check f~likelihood('K') = 0,'unadmitted parent'
t['T'] = .1
call check f~likelihood('T') = .9,'snapshot independent of caller mutation'

/* Reverse the acoustic preference between two real dictionary words. */
bat = p~wordToPhonemes('bat')[1]
pat = p~wordToPhonemes('pat')[1]
call check subword(bat,2) == subword(pat,2),'minimal pair fixture'
slots = .array~new
first = .table~new
first['B'] = 1
first['P'] = .000000001
slots~append(first)
do i = 2 to words(bat)
  t = .table~new
  t[word(bat,i)] = 1
  slots~append(t)
end
a = p~predictWeightedAllophones(.nil,slots,'',100,'COMPLETE')
call check positionOf(a,'bat') < positionOf(a,'pat'),'B-weight favours bat'
first['B'] = .000000001
first['P'] = 1
b = p~predictWeightedAllophones(.nil,slots,'',100,'COMPLETE')
call check positionOf(b,'pat') < positionOf(b,'bat'),'P-weight favours pat'
first['B'] = 1
first['P'] = 1
a = p~predictWeightedAllophones(.nil,slots,'',100,'COMPLETE')
b = p~predict(.nil,'B|P' subword(bat,2),'',100,'COMPLETE')
call check a~items = b~items,'neutral evidence candidate count'
do i = 1 to a~items
  call check a[i]['WORD'] == b[i]['WORD'] & a[i]['SCORE'] = b[i]['SCORE'],'neutral evidence rank and score'
end
first['B'] = 0
call check rejects(p,slots),'zero weight rejected'
first['B'] = 2
call check rejects(p,slots),'out-of-range weight rejected'
first['B'] = 'not numeric'
call check rejects(p,slots),'non-numeric weight rejected'

/* Check existing topic bridge with actual dev3 model. */
use arg root
if root == '' then do
  say 'FAIL: supply Topic Follower root'
  exit 2
end
m = .TopicModel~load(root'/data')
s = m~session
s~observe('military commander army')
g = .PhonomTopicPredictor~new(p,s)
before = s~observed
slots = .array~new
do code over .array~of('IH','N','G','EY','JH','M','AX','N','Q')
  t = .table~new
  t[code] = 1
  slots~append(t)
end
slots[9]['Q'] = .5
a = g~predictWeightedAllophones(.nil,slots,'3642436368',5,'COMPLETE','COMPLETE')
b = g~predict(.nil,'IH N G EY JH M AX N T','3642436368',5,'COMPLETE','COMPLETE')
call check a~items = 1 & b~items = 1,'same compatible set'
call check a[1]~concept == b[1]~concept,'native concept identity'
call check a[1]~baseScore = b[1]~baseScore,'lexical score unchanged'
call check a[1]~topicFactor = b[1]~topicFactor,'topic factor unchanged'
call check a[1]~acousticFactor = .5,'explicit acoustic factor'
call check a[1]~score = a[1]~baseScore * a[1]~acousticFactor * a[1]~topicFactor,'factorisation'
call check s~observed = before,'queries do not train'
say 'PHONOM_WEIGHTED_EVIDENCE_PASS'
exit 0
check: procedure
  use strict arg ok,msg
  if \ok then do
    say 'FAIL:' msg
    exit 1
  end
  return

positionOf: procedure
  use strict arg a,w
  do i = 1 to a~items
    if a[i]['WORD'] == w then return i
  end
  say 'FAIL: missing minimal pair word' w
  exit 1
rejects: procedure
  use strict arg p,slots
  signal on syntax name rejected
  a = p~predictWeightedAllophones(.nil,slots)
  return .false
rejected:
  return .true

::requires 'PhonomTopicPredictor.cls'
