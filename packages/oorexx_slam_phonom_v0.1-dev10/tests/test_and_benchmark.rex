numeric digits 18
call time 'R'
p = .PhonomPredictor~new('model')
say 'COLD_LOAD_SECONDS=' || time('E')
call check p~vocabularySize = 124101, 'vocabulary'
call check p~predict('i would','L','',5)[1]['WORD'] == 'like', 'phoneme prefix and context'
call check p~predict('there are','T UW','',5,'COMPLETE')[1]['WORD'] == 'two', 'homophone two'
call check p~predict('i want','T UW','',5,'COMPLETE')[1]['WORD'] == 'to', 'homophone to'
call check p~predict('at','','4663',5,'PREFIX','COMPLETE')[1]['WORD'] == 'home', 'T9 home'
call check p~predict('i feel','','4663',5,'PREFIX','COMPLETE')[1]['WORD'] == 'good', 'T9 good'
call check p~predict('i would','L','5453',5,'PREFIX','COMPLETE')[1]['WORD'] == 'like', 'combined evidence'
call check p~predict('','K AE T','9999',5,'COMPLETE','COMPLETE')~items = 0, 'contradictory evidence'
a = p~predict('','K AE|EH T','',100,'COMPLETE')
seen = .directory~new
matches = .true
ae = .false
eh = .false
do c over a
  w = c['WORD']
  if seen~hasIndex(w) then matches = .false
  seen[w] = .true
  ph = c['PHONES']
  if ph = 'K AE T' then ae = .true
  else if ph = 'K EH T' then eh = .true
  else matches = .false
end
call check matches & ae & eh, 'ambiguous phone slots: complete filter and dedup'
call check p~predict('there are','t uw1','',5,'COMPLETE')[1]['WORD'] == 'two', 'case and stress normalization'
a = p~predict('i would','L','',10)
b = p~predict('i would','L','',10)
ordered = .true
repeatable = a~items = b~items
do i = 1 to a~items
  if a[i]['WORD'] \== b[i]['WORD'] | a[i]['SCORE'] \== b[i]['SCORE'] then repeatable = .false
  if i > 1 then do
    if a[i]['SCORE'] > a[i-1]['SCORE'] then ordered = .false
    if a[i]['SCORE'] = a[i-1]['SCORE'] & a[i]['WORD'] << a[i-1]['WORD'] then ordered = .false
  end
end
call check repeatable & ordered & a~items = 10, 'sorted deterministic top K'
call check p~predict('','ZH ZH ZH','',5)~items = 0, 'unmatched phoneme'
call check p~predict('','L','',1)~items = 1, 'limit 1'
call check p~predict(.nil,'','',3)[1]['WORD'] == 'the', 'unigram-only explicit baseline'
call check p~predict('','','',3)~items = 3, 'context-only next word'
call check rejected(p,'Q','',5,'PREFIX','PREFIX'), 'invalid phone rejected'
call check rejected(p,'K||AE','',5,'PREFIX','PREFIX'), 'empty alternative rejected'
call check rejected(p,'','101',5,'PREFIX','PREFIX'), 'invalid key rejected'
call check rejected(p,'','',0,'PREFIX','PREFIX'), 'invalid limit rejected'
call check rejected(p,'','',5,'PREFIX COMPLETE','PREFIX'), 'invalid phone mode rejected'
say 'FUNCTIONAL_PASS=20'
/* Compare the optimised ranking to exhaustive ranking, not just expected words. */
f = .stream~new('tests/heldout.tsv')
if f~open('READ') \= 'READY:' then exit 2
tab = '09'x
compared = 0
do sample = 1 to 24
  parse value f~linein with history (tab) target (tab) pronunciation (tab) keys
  do case over .array~of(.array~of('','','PREFIX','PREFIX'), -
    .array~of(word(pronunciation,1),'','PREFIX','PREFIX'), -
    .array~of(subword(pronunciation,1,2),'','PREFIX','PREFIX'), -
    .array~of(pronunciation,'','COMPLETE','PREFIX'), -
    .array~of('',left(keys,min(3,length(keys))),'PREFIX','PREFIX'), -
    .array~of('',keys,'PREFIX','COMPLETE'))
    fast = p~predict(history,case[1],case[2],5,case[3],case[4])
    slow = p~predictExhaustive(history,case[1],case[2],5,case[3],case[4])
    if fast~items \= slow~items then do
      say 'FAIL: optimised count differs' history case[1] case[2]
      exit 1
    end
    do i = 1 to fast~items
      if fast[i]['WORD'] \== slow[i]['WORD'] | fast[i]['SCORE'] \== slow[i]['SCORE'] then do
        say 'FAIL: optimised result differs' history case[1] case[2]
        exit 1
      end
    end
    compared += 1
  end
end
f~close
say 'OPTIMISED_EXHAUSTIVE_EQUIVALENCE=' || compared

/* The held-out documents were excluded completely from training. */
modes = .array~of('NEXT','PHONE1','PHONE2','PHONE_FULL','T9_PREFIX3','T9_FULL','T9_BASELINE','PHONE_BASELINE')
hits1 = .directory~new
hits5 = .directory~new
seconds = .directory~new
do m over modes
  hits1[m] = 0
  hits5[m] = 0
  seconds[m] = 0
end
tab = '09'x
f = .stream~new('tests/heldout.tsv')
if f~open('READ') \= 'READY:' then exit 2
n = 0
do while f~lines > 0
  row = f~linein
  if row = '' then iterate
  parse var row history (tab) target (tab) pronunciation (tab) keys
  n += 1
  do m over modes
    call time 'R'
    select
      when m = 'NEXT' then a = p~predict(history,'','',5)
      when m = 'PHONE1' then a = p~predict(history,word(pronunciation,1),'',5)
      when m = 'PHONE2' then a = p~predict(history,subword(pronunciation,1,2),'',5)
      when m = 'PHONE_FULL' then a = p~predict(history,pronunciation,'',5,'COMPLETE')
      when m = 'T9_PREFIX3' then a = p~predict(history,'',left(keys,min(3,length(keys))),5)
      when m = 'T9_FULL' then a = p~predict(history,'',keys,5,'PREFIX','COMPLETE')
      when m = 'T9_BASELINE' then a = p~predict(.nil,'',keys,5,'PREFIX','COMPLETE')
      when m = 'PHONE_BASELINE' then a = p~predict(.nil,pronunciation,'',5,'COMPLETE')
    end
    seconds[m] += time('E')
    if a~items > 0 then do
      if a[1]['WORD'] == target then hits1[m] += 1
      do c over a
        if c['WORD'] == target then do
          hits5[m] += 1
          leave
        end
      end
    end
  end
end
f~close
say 'HELDOUT_SAMPLES=' || n
say 'mode' tab 'top1_count' tab 'top5_count' tab 'mean_ms'
do m over modes
  say m || tab || hits1[m] || tab || hits5[m] || tab || format(1000*seconds[m]/n, ,3)
end
exit 0

::routine check
  use strict arg condition, label
  if \condition then do
    say 'FAIL:' label
    exit 1
  end
  say 'PASS:' label

::routine rejected
  use strict arg p, phones, keys, limit, pm, km
  signal on syntax name invalid
  a = p~predict('',phones,keys,limit,pm,km)
  return .false
  invalid:
  return .true

::requires 'PhonomPredictor.cls'
