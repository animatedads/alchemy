/* Unmodified dev2 British held-out rows, with ONLY the two recorded
   preceding words supplied to both predictors. No target leakage, tuning,
   or use of this evaluation corpus by Topic Follower. This is a limited
   short-context evaluation, not a test of sustained domain conversation. */
numeric digits 18
use strict arg root
m = .TopicModel~load(root'/data')
p = .PhonomPredictor~new('model-gb')
modes=.array~of('T9_PREFIX3','T9_FULL','PHONE2')
hits=.table~new
do mode over modes
  hits[mode]=.array~of(0,0,0,0)
end
stream=.stream~new('tests/heldout-gb.tsv')
if stream~open('READ') \= 'READY:' then exit 2
tab='09'x
n=0
evidenced=0
locks=0
do while stream~lines > 0
  line=stream~linein
  if line == '' then iterate
  parse var line h (tab) target (tab) pronunciation (tab) keys
  n+=1
  s=m~session~observe(h)
  if s~evidence > 0 then evidenced+=1
  f=.PhonomTopicPredictor~new(p,s)
  if f~topicLock~locked then locks+=1
  do mode over modes
    select
      when mode == 'T9_PREFIX3' then do
        a=p~predict(h,'',left(keys,min(3,length(keys))),5)
        b=f~predict(h,'',left(keys,min(3,length(keys))),5)
      end
      when mode == 'T9_FULL' then do
        a=p~predict(h,'',keys,5,'PREFIX','COMPLETE')
        b=f~predict(h,'',keys,5,'PREFIX','COMPLETE')
      end
      otherwise do
        a=p~predict(h,subword(pronunciation,1,2),'',5)
        b=f~predict(h,subword(pronunciation,1,2),'',5)
      end
    end
    if a~items \= b~items then exit 1
    do i=1 to a~items
      if a[i]['WORD'] \== b[i]~string | a[i]['SCORE'] \== b[i]~score | b[i]~topicFactor \= 1 then do
        say 'FAIL unlocked changed ranking' mode h target
        exit 1
      end
    end
    row=hits[mode]
    do i=1 to a~items
      if a[i]['WORD'] == target then do
        row[2]+=1
        if i=1 then row[1]+=1
        leave
      end
    end
    do i=1 to b~items
      if b[i]~string == target then do
        row[4]+=1
        if i=1 then row[3]+=1
        leave
      end
    end
  end
end
stream~close
say 'TOPIC_HELDOUT_SAMPLES='n
say 'TOPIC_HELDOUT_ROWS_WITH_TOPIC_EVIDENCE='evidenced
say 'TOPIC_HELDOUT_LOCKS='locks
if locks \= 0 then exit 1
say 'mode' tab 'base_top1' tab 'base_top5' tab 'topic_top1' tab 'topic_top5'
do mode over modes
  row=hits[mode]
  say mode tab row[1] tab row[2] tab row[3] tab row[4]
end
::requires 'PhonomTopicPredictor.cls'
