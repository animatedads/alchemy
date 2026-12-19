/* Real released GB model and Topic Follower: topic-neutral lexical control. */
numeric digits 18
use strict arg root
m = .TopicModel~load(root'/data')
p = .PhonomPredictor~new('model-gb','accents/en-GB-glottal-variants.tsv')
s = m~session
f = .PhonomTopicPredictor~new(p,s)
s~observe('military commander army')
call check f~topicLock~locked,'warfare lock'
call check f~predict(.nil,'','364',1)[1]~string == 'engagement','ordinary locked prediction preserved'
before = s~observed
revision = s~evidence
lock = f~topicLock
checks = 0
do query over .array~of(.array~of(.nil,'','364'),.array~of(.nil,'','7464'),.array~of(.nil,'IH N',''),.array~of('i want','T UW',''),.array~of(.nil,'',''),.array~of('i would','',''))
  do limit over .array~of(1,5,32)
    a = p~predict(query[1],query[2],query[3],limit)
    b = f~predictNeutral(query[1],query[2],query[3],limit)
    call parity a,b,lock
    checks += 1
  end
end
call check f~predict(.nil,'','364',1)[1]~string == 'engagement','control does not disable ordinary topic prediction'
phones = 'IH N G EY JH M AX N T'
variant = 'IH N G EY JH M AX N Q'
a = p~predictAllophones(.nil,variant,'3642436368',5,'COMPLETE','COMPLETE')
b = f~predictAllophonesNeutral(.nil,variant,'3642436368',5,'COMPLETE','COMPLETE')
call parity a,b,lock
call check b~items = 1 & b[1]~concept == m~conceptBySynset('00955670-n'),'native sense retained independently of lexical control'
call check b[1]~probability = 1,'singleton probability'
call check f~predictAllophonesNeutral(.nil,variant,'999',5,'COMPLETE','COMPLETE')~items = 0,'hard T9 exclusion'
slots = .array~new
do code over variant~makeArray(' ')
  t = .table~new
  t[code] = 1
  slots~append(t)
end
slots[9]['Q'] = .5
a = p~predictWeightedAllophones(.nil,slots,'3642436368',5,'COMPLETE','COMPLETE')
b = f~predictWeightedAllophonesNeutral(.nil,slots,'3642436368',5,'COMPLETE','COMPLETE')
call parity a,b,lock
call check b[1]~acousticFactor = .5 & b[1]~concept == m~conceptBySynset('00955670-n'),'weighted acoustic factor and sense retained'
call check f~predictWeightedAllophonesNeutral(.nil,slots,'999',5,'COMPLETE','COMPLETE')~items = 0,'weighted hard T9 exclusion'
/* Multiple compatible words: compare weighted top-K before any topic gain. */
slots = .array~of(.table~new)
slots[1]['B'] = .7
slots[1]['P'] = .2
do limit over .array~of(1,5,32)
  a = p~predictWeightedAllophones(.nil,slots,'',limit)
  b = f~predictWeightedAllophonesNeutral(.nil,slots,'',limit)
  call parity a,b,lock
  if limit = 1 then first = b[1]~probability
  else call check b[1]~probability = first,'weighted full denominator independent of K'
  checks += 1
end
call check s~observed = before & s~evidence = revision & f~topicLock == lock,'all control queries preserve evidence and lock'
say 'PHONOM_NEUTRAL_REAL_MODEL_PASS' checks 'top-K comparisons plus allophone checks'
exit 0
parity: procedure
  use strict arg a,b,lock
  call check a~items = b~items,'compatible count'
  do i = 1 to a~items
    call check a[i]['WORD'] == b[i]~string & a[i]['SCORE'] = b[i]~score,'lexical membership order and score'
    call check b[i]~topicFactor = 1 & b[i]~topicLock == lock,'neutral weight and actual lock identity'
    call check a[i]['PHONES'] == b[i]~phones,'canonical pronunciation retained'
    if a[i]~hasIndex('ACOUSTIC_FACTOR') then do
      call check a[i]['ACOUSTIC_FACTOR'] = b[i]~acousticFactor & a[i]['BASE_SCORE'] = b[i]~baseScore,'acoustic factor parity'
    end
    else call check b[i]~acousticFactor = 1 & b[i]~baseScore = a[i]['SCORE'],'base score parity'
  end
  return
check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL:' label
    exit 1
  end
  return
::requires 'PhonomTopicPredictor.cls'
