/* Confirmed subject lock gates lexical prediction; native sense resolution
   is an independent Topic Follower contract. */
numeric digits 18
use strict arg root
m = .TopicModel~load(root'/data')
p = .PhonomPredictor~new('model-gb')
s = m~session
f = .PhonomTopicPredictor~new(p,s)
neutral = .PhonomTopicPredictor~new(p,m~session)
phones = 'IH N G EY JH M AX N T'
accent = p~loadAccentProfile('accents/en-GB-glottal-variants.tsv')
variant = 'IH N G EY JH M AX N Q'
call check \f~topicLock~locked & f~topicLock~node == .nil,'no evidence no lock'
call baseline f,neutral
s~observe('military')
call check f~topicLock~leader == m~nodes['warfare'],'actual leading topic object'
call check f~topicLock~probability > .75 & \f~topicLock~locked,'one high posterior insufficient'
call baseline f,neutral
/* Topic Follower still owns meaning selection and may resolve a sense
   before the lexical weighting gate opens. */
call check f~predict(.nil,phones,'',1,'COMPLETE')[1]~concept == m~conceptBySynset('00955670-n'),'single cue can resolve meaning'
s~observe('commander')
call check \f~topicLock~locked,'two observations insufficient'
call baseline f,neutral
s~observe('army')
lock = f~topicLock
call check lock~locked & lock~node == m~nodes['warfare'],'third observation acquires warfare lock'
x = f~predictAllophones(.nil,variant,'3642436368',5,'COMPLETE','COMPLETE')
y = f~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
call check x~items = 1 & x[1]~concept == m~conceptBySynset('00955670-n'),'allophone prediction preserves native warfare concept'
call check x[1]~score == y[1]~score & x[1]~topicLock == lock,'allophone rank and locked topic identical'
call check lock~evidence = 3 & lock~probability >= .75 & lock~margin >= .25,'lock threshold'
a = f~predict(.nil,'','364',5)
call check a[1]~string == 'engagement','locked subject promotes engagement'
call check a[1]~topicLock == lock & a[1]~topicFactor > 1,'candidate carries exact lock snapshot'
before = s~observed
do i=1 to 10
  b = f~predict(.nil,'','364',5)
  call check b[1]~topicLock == lock,'queries do not change lock'
end
call check s~observed = before,'prediction nonmutation'
s~observe('combat infantry')
call check f~topicLock~node == m~nodes['warfare'],'lock strengthened'
s~observe('unrecognisedzz the')
call check f~topicLock~node == m~nodes['warfare'],'unknown/stopword does not release lock'
s~observe('wedding')
call check \f~topicLock~locked & f~topicLock~node == .nil,'contradictory cue loses lock'
call baseline f,neutral
call check a[1]~topicLock == lock & lock~node == m~nodes['warfare'],'old prediction retains old lock'
s~observe('bride')
call check f~topicLock~locked & f~topicLock~node == m~nodes['marriage'],'new topic acquires lock'
s~observe('groom vows marriage ceremony')
call check f~topicLock~node == m~nodes['marriage'],'marriage stable'
call check f~predict(.nil,'','7464',1)[1]~string == 'ring','marriage promotes ring'
b = f~predict(.nil,phones,'3642436368',5,'COMPLETE','COMPLETE')
call check b~items = 1 & b[1]~concept == m~conceptBySynset('07242871-n'),'canonical marriage meaning'
call check b[1]~senses~items = 2 & b[1]~probability = 1,'word certainty and sense alternatives'
call check f~predict(.nil,phones,'999',5,'COMPLETE','COMPLETE')~items = 0,'hard constraints cannot be overridden'
before = s~observed
x = f~predictAllophones(.nil,variant,'3642436368',5,'COMPLETE','COMPLETE',accent)
call check x~items = 1 & x[1]~concept == b[1]~concept & x[1]~score == b[1]~score,'allophone prediction preserves marriage concept and score'
call check f~predictAllophones(.nil,variant,'999',5,'COMPLETE','COMPLETE')~items = 0,'allophone cannot override T9'
call check s~observed = before,'allophone queries do not mutate topic session'
obs = f~accept(b[1])
call check obs~concept == b[1]~concept & obs~form == b[1]~form,'accept preserves native observation'
call check f~topicLock~node == m~nodes['marriage'],'accepted word maintains current subject'

/* Lock result must depend only on evidence, not frequency of searches.
   Batch observation and stepwise prediction give the same snapshot. */
batched = m~session~observe('military commander army combat infantry wedding bride groom vows marriage ceremony engagement')
g = .PhonomTopicPredictor~new(p,batched)
call check g~topicLock~node == f~topicLock~node & g~topicLock~probability == f~topicLock~probability,'batch and stepwise same posterior'
call check g~topicLock~evidence == f~topicLock~evidence,'batch evidence count'
strict = .PhonomTopicPredictor~new(p,s,.PhonomTopicLockPolicy~new(99,.9,.5))
call check \strict~topicLock~locked,'custom policy'
call baseline strict,neutral
say 'TOPIC_LOCK_TRANSITION_PASS'
exit 0

baseline: procedure
  use strict arg f,n
  do query over .array~of(.array~of('364',''),.array~of('7464',''),.array~of('','IH N'),.array~of('',''))
    a = f~predict(.nil,query[2],query[1],5)
    b = n~predict(.nil,query[2],query[1],5)
    call check a~items = b~items,'unlocked count'
    do i=1 to a~items
      call check a[i]~string == b[i]~string & a[i]~score == b[i]~score,'unlocked lexical ranking'
      call check a[i]~topicFactor = 1 & a[i]~probability == b[i]~probability,'unlocked normalisation'
      call check \a[i]~topicLock~locked,'candidate unlocked provenance'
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
::requires 'PhonomTopicPredictor.cls'
