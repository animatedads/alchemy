/* Authored diagnostic passages not copied from training; targets withheld
   from topic observations. Not a representative independent corpus. */
numeric digits 18
use strict arg root
m=.TopicModel~load(root'/data')
p=.PhonomPredictor~new('model-gb')
tab='09'x
f=.stream~new('tests/domain-context.tsv')
if f~open('READ') \= 'READY:' then exit 2
modes=.array~of('NEXT','T9_PREFIX3','PHONE2')
all=.table~new
locked=.table~new
do mode over modes
  all[mode]=.array~of(0,0,0,0)
  locked[mode]=.array~of(0,0,0,0)
end
n=0
locks=0
correct=0
do while f~lines > 0
  row=f~linein
  if row == '' then iterate
  parse var row domain (tab) context (tab) h (tab) target (tab) keys (tab) phones
  n+=1
  do token over m~tokens(context)
    if token~lower == target then do
      say 'FAIL target leakage:' target
      exit 1
    end
  end
  s=m~session~observe(context)
  bridge=.PhonomTopicPredictor~new(p,s)
  lock=bridge~topicLock
  if lock~locked then do
    locks+=1
    if lock~node~id == domain then correct+=1
  end
  say 'DOMAIN_CASE' domain target lock~state lock~leader~id lock~probability lock~evidence
  do mode over modes
    evidence=''
    digits=''
    select
      when mode == 'T9_PREFIX3' then digits=left(keys,min(3,length(keys)))
      when mode == 'PHONE2' then evidence=subword(phones,1,2)
      otherwise nop
    end
    a=p~predict(h,evidence,digits,5)
    b=bridge~predict(h,evidence,digits,5)
    tally=.array~of(0,0,0,0)
    do i=1 to a~items
      if a[i]['WORD'] == target then do
        tally[2]=1
        if i=1 then tally[1]=1
        leave
      end
    end
    do i=1 to b~items
      if b[i]~string == target then do
        tally[4]=1
        if i=1 then tally[3]=1
        leave
      end
    end
    do i=1 to 4
      all[mode][i]+=tally[i]
      if lock~locked then locked[mode][i]+=tally[i]
    end
  end
end
f~close
say 'AUTHORED_DOMAIN_CASES='n
say 'AUTHORED_DOMAIN_LOCKS='locks
say 'AUTHORED_DOMAIN_CORRECT_LOCKS='correct
say 'mode' tab 'base_top1' tab 'base_top5' tab 'topic_top1' tab 'topic_top5'
do mode over modes
  r=all[mode]
  say 'ALL' mode tab r[1] tab r[2] tab r[3] tab r[4]
  r=locked[mode]
  say 'LOCKED' mode tab r[1] tab r[2] tab r[3] tab r[4]
end
exit 0
::requires 'PhonomTopicPredictor.cls'
