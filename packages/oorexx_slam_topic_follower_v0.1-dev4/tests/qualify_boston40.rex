/* Direct native interoperation with Boston Crab v0.40, no fixture classes. */
sourceRoot = value('BC_ROOT',,'ENVIRONMENT')
compiledRoot = value('BC_COMPILED_ROOT',,'ENVIRONMENT')
checks = 0
fails = 0
reader = .Reader~new(compiledRoot)
model = .TopicModel~load('data',sourceRoot,reader~cs)
battle = reader~cs~concept('oewn:00955670-n')
betrothal = reader~cs~concept('oewn:07242871-n')
call check battle~id == 'battle' & betrothal~id == 'betrothal', 'actual source names'
call check model~conceptBySynset('00955670-n') == battle, 'unprefixed alias is exact object'
call check model~conceptBySynset('oewn:07242871-n') == betrothal, 'prefixed alias is exact object'
call check model~conceptBySynset('00000000-n') == .nil, 'unknown synset is nil'
call check model~conceptStatus('battle') == 'CANONICAL', 'live store binding'
call check model~conceptStatus('betrothal') == 'CANONICAL', 'live store binding'
call check model~concepts['battle'] == battle & model~concepts['betrothal'] == betrothal, 'native identities'
call check battle~parent == reader~cs~concept('military-action'), 'actual graph parent'
call check betrothal~parent == reader~cs~concept('promise'), 'actual graph parent'
call check model~segmentFor(battle) == model~nodes['warfare'], 'local topic sidecar'
call check model~segmentFor(betrothal) == model~nodes['marriage'], 'local topic sidecar'
session = model~session~observe('military')
sentence = session~observeSentence('The engagement lasted two hours.')
call check sentence[2]~concept == battle, 'military selects actual Boston battle object'
call check sentence[2]~senses~items == 2, 'both senses retained'
call check sentence[2]~senses[2]~concept == betrothal, 'alternative is actual Boston object'
call check sentence[2]~concept~isA(.Concept), 'real Boston concept class'
call check sentence[6]~string == '.' & sentence[6]~concept == .nil, 'punctuation remains object slot'
call check sentence[1] sentence[2] == 'The engagement', 'ordinary Rexx print conversion'
call check sentence[2] '-' sentence[2]~concept == 'engagement - battle', 'requested display'
res = reader~readObservations(sentence)
call check res['NOTES']~items == 0, 'Boston accepts military observation without qualification notes'
call check res['UNREAD']~items == 0, 'Boston reads military sentence'
call check res['PROPS']~items == 1, 'Boston produces proposition'
call check hasMeaning(reader,battle), 'Boston proposition entity carries same battle concept'
if res['PROPS']~items > 0 then call check res['PROPS'][1]['HEADS']['verb'] == 3, 'Boston head index refers to input object'
reader2 = .Reader~new(compiledRoot)
model2 = .TopicModel~load('data',sourceRoot,reader2~cs)
session2 = model2~session~observe('bride wedding')
sentence2 = session2~observeSentence('The engagement lasted two hours.')
chosen = reader2~cs~concept('betrothal')
call check sentence2[2]~concept == chosen, 'wedding selects exact concept in second Reader store'
call check \model~ownsConcept(chosen), 'no cross-store object conflation'
call check sentence2[2] '-' sentence2[2]~concept == 'engagement - betrothal', 'requested display marriage'
res2 = reader2~readObservations(sentence2)
call check res2['NOTES']~items == 0, 'Boston accepts marriage observation'
call check res2['UNREAD']~items == 0, 'Boston reads marriage sentence'
call check res2['PROPS']~items == 1, 'Boston produces marriage proposition'
call check hasMeaning(reader2,chosen), 'Boston proposition entity carries exact betrothal concept'
neutral = model~session~observeSentence('engagement')
call check neutral[1]~concept == .nil, 'unresolved sense remains nil'
call check neutral[1]~senses~items == 2, 'both ranked alternatives available to Boston'
say 'BOSTON40_CROSS' checks 'checks' fails 'failed'
exit (fails > 0)
check:
  use strict arg ok, msg
  checks += 1
  if \ok then do
    say 'FAIL:' msg
    fails += 1
  end
  return
hasMeaning: procedure
  use strict arg reader, target
  do id over reader~ents~allIndexes
    c = reader~cs~conceptById(reader~ents[id]~concept)
    if c == target then return .true
  end
  return .false
::requires 'TopicFollower.cls'
::requires 'reader.cls'
