/* Actual Phonom and Topic Follower dev7: no replacement graph or tracker. */
use strict arg root
numeric digits 18
m = .TopicModel~load(root'/data')
p = .PhonomPredictor~new('model-gb','accents/en-GB-glottal-variants.tsv')
s = m~session
f = .PhonomTopicPredictor~new(p,s,.PhonomProviderTopicLockPolicy~new)
call check \f~topicLock~locked,'initial neutral'
s~observe('military xyz military xyz military xyz military xyz military')
call check s~context('subject')~support == 1,'one distinct cue'
call check \f~topicLock~locked,'repetition never acquires provider lock'
a = f~predict(.nil,'','364',5)
b = f~predictNeutral(.nil,'','364',5)
call check a~items = b~items,'neutral candidate count'
do i = 1 to a~items
  call check a[i]~string == b[i]~string & a[i]~topicFactor = 1,'neutral ranking'
end
s~observe('commander army combat infantry troops armed conflict')
ctx = s~context('subject')
lock = f~topicLock
call check ctx~state == 'LOCKED' & lock~locked,'provider lock acquired'
call check lock~node == ctx~node & lock~node == m~nodes['warfare'],'actual provider node'
call check lock~probability == ctx~probability & lock~margin == ctx~margin & lock~evidence == ctx~evidence,'snapshot parity'
before = s~observed
rev = s~evidence
slots = .array~new
do code over 'IH N G EY JH M AX N Q'~makeArray(' ')
  t = .table~new
  t[code] = 1
  slots~append(t)
end
slots[9]['Q'] = .5
a = f~predictWeightedAllophones(.nil,slots,'3642436368',5,'COMPLETE','COMPLETE')
b = f~predictWeightedAllophonesNeutral(.nil,slots,'3642436368',5,'COMPLETE','COMPLETE')
call check a~items = 1 & b~items = 1,'same hard evidence'
call check a[1]~acousticFactor = .5 & b[1]~acousticFactor = .5,'acoustic unchanged'
call check a[1]~concept == m~conceptBySynset('00955670-n') & b[1]~concept == a[1]~concept,'native concept retained'
call check a[1]~topicFactor > 1 & b[1]~topicFactor = 1,'separate topic weighting'
call check s~observed = before & s~evidence = rev & f~topicLock == lock,'queries do not train'
s~observe('bride wedding groom ceremony marriage vows ring reception family')
ctx = s~context('subject')
call check ctx~state == 'LOCKED' & f~topicLock~node == m~nodes['marriage'],'provider topic switch'
call check lock~node == m~nodes['warfare'],'old snapshot intact'
a = f~predictWeightedAllophones(.nil,slots,'3642436368',5,'COMPLETE','COMPLETE')
call check a[1]~concept == m~conceptBySynset('07242871-n'),'new native meaning'
say 'PHONOM_PROVIDER_LOCK_PASS'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL:' label
    exit 1
  end
  say 'PASS:' label
  return
::requires 'PhonomProviderTopicLockPolicy.cls'
