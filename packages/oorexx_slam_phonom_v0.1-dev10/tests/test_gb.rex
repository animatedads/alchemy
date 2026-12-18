numeric digits 18
call time 'R'
p = .PhonomPredictor~new('model-gb')
say 'GB_COLD_LOAD_SECONDS=' || time('E')
call check p~profileId == 'en-GB-RP', 'British profile ID'
call check p~vocabularySize = 15147, 'British vocabulary'
call check wordpos('LO',p~phonemeInventory)>0 & wordpos('AX',p~phonemeInventory)>0, 'British phone inventory'
call check contains(p~predict(.nil,'B AA TH','',100,'COMPLETE'),'bath'), 'BATH broad vowel'
call check \contains(p~predict(.nil,'B AE TH','',100,'COMPLETE'),'bath'), 'RP model does not claim Northern BATH'
call check contains(p~predict(.nil,'B AE T','',100,'COMPLETE'),'bat'), 'TRAP vowel preserved'
call check contains(p~predict(.nil,'K LO T','',100,'COMPLETE'),'cot'), 'LOT preserved'
call check \contains(p~predict(.nil,'K LO T','',100,'COMPLETE'),'caught'), 'LOT distinct from THOUGHT'
call check contains(p~predict(.nil,'K AO T','',100,'COMPLETE'),'caught'), 'THOUGHT preserved'
call check contains(p~predict(.nil,'K AA','',100,'COMPLETE'),'car'), 'non-rhotic CAR'
call check \contains(p~predict(.nil,'K AA R','',100,'COMPLETE'),'car'), 'post-vocalic R not required'
call check contains(p~predict(.nil,'N Y UW','',100,'COMPLETE'),'new'), 'British yod'
call check contains(p~predict(.nil,'HH IA','',100,'COMPLETE'),'here'), 'NEAR diphthong'
call check contains(p~predict(.nil,'HH EA','',100,'COMPLETE'),'hair'), 'SQUARE diphthong'
call check contains(p~predict(.nil,'T UA','',100,'COMPLETE'),'tour'), 'CURE diphthong'
call check contains(p~predict(.nil,'HH AE P IX','',100,'COMPLETE'),'happy'), 'happY vowel'
call check contains(p~predict(.nil,'SH EH JH UW L','',100,'COMPLETE'),'schedule'), 'British schedule'
call check contains(p~predict(.nil,'L EH F T EH N AX N T','',100,'COMPLETE'),'lieutenant'), 'British lieutenant'
call check contains(p~predict(.nil,'T AX M AA T OW','',100,'COMPLETE'),'tomato'), 'British tomato'
call check p~predict(.nil,'K AH L AX','',5,'COMPLETE')[1]['WORD'] == 'colour', 'colour spelling priority'
call check p~predict(.nil,'S EH N T AX','',5,'COMPLETE')[1]['WORD'] == 'centre', 'centre spelling priority'
call check p~predict(.nil,'TH IA T AX','',5,'COMPLETE')[1]['WORD'] == 'theatre', 'theatre spelling priority'
call check p~predict(.nil,'F EY V AX R IH T','',5,'COMPLETE')[1]['WORD'] == 'favourite', 'favourite spelling priority'
call check p~predict(.nil,'K AH L AX','26567',5,'COMPLETE','COMPLETE')[1]['WORD'] == 'color', 'explicit T9 evidence not rewritten'
call check p~predict('i am','B R IH Q IH SH','',5,'COMPLETE')[1]['WORD'] == 'british', 'brit-ish glottal T'
call check contains(p~predict(.nil,'B AH Q AX N','',100,'COMPLETE'),'button'), 'button glottal T'
call check contains(p~predict(.nil,'W AO Q AX','',100,'COMPLETE'),'water'), 'water glottal T'
a = p~predict(.nil,'B R IH T|Q IH SH','',5,'COMPLETE')
b = p~predict(.nil,'B R IH T IH SH','',5,'COMPLETE')
call check same(a,b), 'glottal alias deduplicated'
call check rejected(p,'UNSUPPORTED','',5,'PREFIX','PREFIX'), 'unrecognised phone rejected'
call check rejected(p,'B||Q','',5,'PREFIX','PREFIX'), 'empty slot rejected'
call check p~predict('','K LO T','9999',5,'COMPLETE','COMPLETE')~items=0, 'contradictory evidence'
call check p~predict('','','',5)~items=5, 'context-only candidates'
a = p~predict('i would','L','',5)
b = p~predict('i would','L','',5)
call check same(a,b), 'deterministic replay'
say 'GB_FUNCTIONAL_PASS=33'

/* Compare the optimised ranking to exhaustive ranking, not just expected words. */
f = .stream~new('tests/heldout-gb.tsv')
if f~open('READ') \= 'READY:' then exit 2
tab = '09'x
compared = 0
do sample = 1 to 48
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
f = .stream~new('tests/heldout-gb.tsv')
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

::routine contains
  use strict arg candidates, desired
  do c over candidates
    if c['WORD'] == desired then return .true
  end
  return .false

::routine same
  use strict arg a,b
  if a~items \= b~items then return .false
  do i=1 to a~items
    if a[i]['WORD'] \== b[i]['WORD'] | a[i]['PHONES'] \== b[i]['PHONES'] | a[i]['SCORE'] \== b[i]['SCORE'] then return .false
  end
  return .true

::requires 'PhonomPredictor.cls'
