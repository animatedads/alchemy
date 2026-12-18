/* Dev4 speed and exactness qualification. All results compared with full
   dictionary scoring; separate reference sessions also test cache invalidation. */
numeric digits 18
use strict arg root
m = .TopicModel~load(root'/data')
p = .PhonomPredictor~new('model-gb')
contexts = .array~of(.nil,'','i would','the military','the court','computer network','zzz zzz')
seeds = .array~of('', 'The military commander ordered the army to prepare for combat', 'The couple chose a date for their wedding ceremony', 'The client MUST send a protocol packet with a header', 'In my judgment the claimant submitted evidence')
compared = 0
do seed over seeds
  s = m~session~observe(seed)
  f = .PhonomTopicPredictor~new(p,s)
  reference = .PhonomTopicPredictor~new(p,s)
  do h over contexts
    do limit over .array~of(1,5,100)
      a = f~predict(h,'','',limit)
      b = reference~predictExhaustive(h,'','',limit)
      call same a,b
      compared += 1
    end
  end
  /* Check independently computed probability and lexical/sense identity
     after constrained and unconstrained calls share the same cache. */
  do key over .array~of('7','7464','364','3642436368','999999999999999')
    a = f~predict(.nil,'',key,5)
    b = reference~predictExhaustive(.nil,'',key,5)
    call same a,b
    compared += 1
  end
end
say 'TOPIC_EXHAUSTIVE_EQUIVALENCE='compared

/* Direct external updates, including graph observations, and accept() must
   invalidate the previous factors. Unknown observations must be harmless. */
s = m~session
f = .PhonomTopicPredictor~new(p,s)
a = f~predict(.nil,'','',10)
call same a,f~predictExhaustive(.nil,'','',10)
s~observe('The military commander ordered the army to prepare for combat')
a = f~predict(.nil,'','',10)
reference = .PhonomTopicPredictor~new(p,s)
call same a,reference~predictExhaustive(.nil,'','',10)
call check f~predict(.nil,'','364',1)[1]~string == 'engagement','external topic update'
call check f~predict(.nil,'IH N G EY JH M AX N T','',1,'COMPLETE')[1]~concept == m~conceptBySynset('00955670-n'),'combat sense'
before = s~evidence
s~observe('zzzzzzz')
call check s~evidence = before,'unknown does not change topic'
call same a,f~predict(.nil,'','',10)
do i=1 to 4
  s~observeConcept(m~conceptBySynset('07242871-n'))
end
reference = .PhonomTopicPredictor~new(p,s)
call same f~predict(.nil,'','',10),reference~predictExhaustive(.nil,'','',10)
call check f~predict(.nil,'IH N G EY JH M AX N T','',1,'COMPLETE')[1]~concept == m~conceptBySynset('07242871-n'),'graph update changes sense'
a = f~predict(.nil,'','7464',1)
obs = f~accept(a[1])
reference = .PhonomTopicPredictor~new(p,s)
call same f~predict('the engagement','','',10),reference~predictExhaustive('the engagement','','',10)
call check f~predict(.nil,'   ','   ',5)~items = 5,'blank input canonicalised'
call check invalid(f),'fast validates modes'
say 'TOPIC_CACHE_INVALIDATION_PASS'

/* Time fresh and repeated predictions separately. Vary history in the same
   topic; no repeated identical-query result memoisation is needed. */
s = m~session~observe(seeds[2])
f = .PhonomTopicPredictor~new(p,s)
call time 'R'
a = f~predict('the military','','',5)
say 'TOPIC_NEXT_COLD_MS='format(1000*time('E'),,3)
call time 'R'
do j=1 to 100
  h = contexts[1+(j//contexts~items)]
  a = f~predict(h,'','',5)
end
say 'TOPIC_NEXT_WARM_MEAN_MS='format(10*time('E'),,3)
call time 'R'
do j=1 to 10
  h = contexts[1+(j//contexts~items)]
  a = f~predictExhaustive(h,'','',5)
end
say 'TOPIC_NEXT_REFERENCE_MEAN_MS='format(100*time('E'),,3)
s~observe('The bride and groom exchanged vows')
call time 'R'
a = f~predict('the wedding','','',5)
say 'TOPIC_NEXT_AFTER_UPDATE_MS='format(1000*time('E'),,3)
call time 'R'
do j=1 to 100
  a = f~predict(.nil,'','7464',5)
end
say 'TOPIC_T9_WARM_MEAN_MS='format(10*time('E'),,3)
/* An unlocked bridge never builds the sparse topic factors, even when
   nonzero evidence exists. */
s = m~session~observe('military')
f = .PhonomTopicPredictor~new(p,s)
call time 'R'
a = f~predict('the military','','',5)
say 'TOPIC_UNLOCKED_FIRST_MS='format(1000*time('E'),,3)
call time 'R'
do j=1 to 100
  a = f~predict(contexts[1+(j//contexts~items)],'','',5)
end
say 'TOPIC_UNLOCKED_WARM_MEAN_MS='format(10*time('E'),,3)
say 'TOPIC_FAST_PASS' 
exit 0

same:
  use strict arg a,b
  call check a~items = b~items,'candidate count'
  do i=1 to a~items
    x = a[i]
    y = b[i]
    call check x~string == y~string,'word/order:' x~string y~string
    call check x~baseScore == y~baseScore & x~score == y~score,'raw scores'
    call check x~topicFactor == y~topicFactor,'topic factor'
    call check x~phones == y~phones & x~t9 == y~t9,'input evidence'
    /* Different summation order introduces only 18-digit roundoff. */
    call check abs(x~probability-y~probability) < 0.000000000001,'full mass probability'
    call check x~concept == y~concept,'graph concept identity'
    call check x~senses~items = y~senses~items,'sense alternatives'
    do k=1 to x~senses~items
      call check x~senses[k]~concept == y~senses[k]~concept,'sense identity'
      call check x~senses[k]~probability == y~senses[k]~probability,'sense weight'
    end
  end
  return
check:
  use strict arg ok,msg
  if \ok then do
    say 'FAIL:' msg
    exit 1
  end
  return
invalid:
  use strict arg predictor
  signal on syntax name rejected
  a = predictor~predict(.nil,'','',5,'bogus')
  return .false
rejected:
  return .true
::requires 'PhonomTopicPredictor.cls'
