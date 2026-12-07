/* Deterministic authored fixture qualification; not a calibrated corpus benchmark. */
parse arg boston
model = .TopicModel~load('data', boston)
checks = 0
failures = 0
call check model~module_version == .TopicModel~module_version, 'version markers'
call check model~concepts['tf:combat-engagement']~parent == model~concepts['tf:combat'], 'object parent identity'
call check model~concepts['tf:combat-engagement']~segment == model~nodes['warfare'], 'inherited graph segment'
form = model~form('engagement')
call check form~isA(.LexicalForm) & form~concepts~items == 2, 'shared word has distinct sense objects'
unseen = model~session
rank = unseen~senses('engagement')
call check abs(rank[1]~probability - 0.5) < 0.000001 & abs(rank[2]~probability - 0.5) < 0.000001, 'no context gives equal senses'
ambiguousSentence = unseen~observeSentence('engagement')
call check ambiguousSentence[1]~concept == .nil, 'ambiguous sense not arbitrarily selected'
call check ambiguousSentence~concepts[1] == .nil, 'unresolved token slot retained'
unseen = model~session
call check unseen~status('subject') == 'UNKNOWN', 'unknown before evidence'
call check unseen~status('register') == 'UNKNOWN', 'unknown register'
military = model~session
observation = military~observeForm(model~form('military'))
call check observation~isA(.TokenObservation), 'observation is an object'
call check observation~form == model~form('military'), 'lexical identity retained'
call check observation~senses[1]~concept == model~concepts['tf:military'], 'observed sense identity'
rank = military~senses('engagement')
call check rank[1]~concept == model~concepts['tf:combat-engagement'], 'military activates combat engagement'
call check rank[1]~probability > 0.8, 'combat sense wins clearly'
say 'military => combat engagement:' format(100*rank[1]~probability,3,2)'%'
conceptSession = model~session
conceptEvent = conceptSession~observeConcept(model~concepts['tf:military'])
call check conceptEvent~isA(.ConceptObservation), 'direct conceptual observation is object'
call check conceptEvent~concept == model~concepts['tf:military'], 'direct observation preserves concept identity'
call check conceptSession~senses('engagement')[1]~concept == model~concepts['tf:combat-engagement'], 'direct graph observation chooses combat sense'
sentence = model~session~observeSentence('military engagement')
o1 = sentence[1]
o2 = sentence[2]
call check o1 o2 == 'military engagement', 'ordinary Rexx blank concatenation prints word forms'
call check o1 || ' ' || o2 == 'military engagement', 'explicit concatenation prints word forms'
call check sentence~string == 'military engagement', 'sentence default string'
call check o1~concept == model~concepts['tf:military'], 'word concept is a real graph object'
call check o2~concept == model~concepts['tf:combat-engagement'], 'sentence context selects concept object'
call check o2~concept~string == 'combat engagement', 'concept default output is human-readable'
lastConcept = o2~concept
call check 'concept:' lastConcept == 'concept: combat engagement', 'concept implicit string concatenation'
call check sentence~concepts[2] == lastConcept, 'array of actual selected concept objects'
caseSentence = model~session~observeSentence('The MILITARY engagement')
call check caseSentence[1]~string == 'The' & caseSentence[2]~string == 'MILITARY', 'original token spelling preserved'
call check caseSentence[2]~form == model~form('military'), 'canonical word identity independent of case'
call check caseSentence~concepts~items == caseSentence~items, 'concept array preserves all positions'
say 'SENTENCE:' o1 o2
do o over sentence
  say o ' - ' o~concept
end
call check conceptSession~status('register') == 'UNKNOWN', 'direct concept does not invent document register'
prefixPredictions = military~predictVocabulary('engag',5)
call check prefixPredictions[1]~form == form, 'vocabulary prefix returns canonical lexical object'
call check military~rank('subject')[1]~node == model~nodes['warfare'], 'military activates warfare topic'
before = military~evidence
pred = military~predict(.array~of(form,model~form('combat'),model~form('wedding')))
call check military~evidence == before, 'prediction does not feed back as evidence'
call check pred[1]~isA(.WordHypothesis), 'word prediction is an object'
call check pred[1]~form == form | pred[2]~form == form, 'returned canonical lexical form'
do item over pred
  if item~form == form then call check item~senses[1]~concept == model~concepts['tf:combat-engagement'], 'prediction retains sense object'
end
call check military~probability(model~nodes['society']) >= military~probability(model~nodes['warfare']), 'parent probability aggregates children'
call check abs(military~probability(model~nodes['knowledge'])-1) < 0.000001, 'subject distribution normalised'
call check abs(military~probability(model~nodes['document'])-1) < 0.000001, 'register distribution normalised'
marriage = model~session~observe('The bride accepted the wedding ring')
rank = marriage~senses('engagement')
call check rank[1]~concept == model~concepts['tf:marriage-engagement'], 'wedding activates marriage engagement'
call check rank[1]~probability > 0.8, 'marriage sense wins clearly'
say 'wedding => marriage engagement:' format(100*rank[1]~probability,3,2)'%'
observation = marriage~observeForm(form)
call check observation~senses[1]~concept == model~concepts['tf:marriage-engagement'], 'observed ambiguity resolved contextually'
military~observe('The bride and groom celebrated their wedding ceremony with their family and ring')
call check military~senses('engagement')[1]~concept == model~concepts['tf:marriage-engagement'], 'topic switch recovers from warfare'
unknown = model~session~observe('xyzquux the a and')
call check unknown~status('subject') == 'UNKNOWN', 'open world unknown words and function words'
call check unknown~observations~items == 4, 'unknown evidence retained as observations'
call check unknown~observations[1]~senses~items == 0, 'unknown carries no invented concept'
formCount = model~forms~items
unknown~predict(.array~of('unknownwordx','unknownwordx','military'))
call check model~forms~items == formCount, 'prediction does not mutate vocabulary'
pred = unseen~predict(.array~of('combat','wedding','combat'),8)
call check pred~items == 2, 'same form deduplicated'
call check abs(pred[1]~probability + pred[2]~probability - 1) < 0.000001, 'candidate distribution normalised'
priors = .table~new
priors['combat'] = 0
priors['wedding'] = 1
pred = unseen~predict(.array~of('combat','wedding'),2,priors)
call check pred[1]~form~text == 'wedding' & pred[1]~probability == 1, 'acoustic or T9 candidate prior fused'
repeatSession = model~session~observe('military military military military military')
call check repeatSession~evidence == 2, 'adjacent repetition capped'
call document 'The authority may prescribe regulations under this Act and amend the requirements in subsection five.', 'statute','legislation'
call document 'The claimant relies on counsel and submits that the court should allow the appeal.', 'judgment','litigation'
call document 'A receiver MUST discard malformed octets in the message header before decoding the packet.', 'rfc','protocols'
call document 'My assistant keeps giving unhelpful answers and refuses ordinary prompts even after I asked again.', 'complaint','llm-behaviour'
call document 'The client MUST verify authentication credentials before access to the resource is granted.', 'rfc','authentication'
call document 'The claimant disputes the authentication credentials and the judge considers the evidence.', 'judgment','authentication'
call document 'An authorised person must verify identity in accordance with authentication regulations under this section.', 'statute','authentication'
call document 'My authentication code keeps being rejected and I cannot sign in to my account.', 'complaint','authentication'
call document 'The army dispatched infantry to the front line and advanced against enemy forces.', 'conversation','warfare'
call document 'The bride and groom read their vows at the wedding reception with family.', 'conversation','marriage'
call document 'We bought bread and milk at the shop and walked home in the rain.', 'conversation','general'
if boston <> '' then do
  call check model~imported > 100, 'Boston source lexicon imported'
  rel = model~concepts['body-part']~relations[1]
  call check rel~isA(.TopicRelation), 'Boston relation is an object'
  call check rel~source == model~concepts['body-part'] & rel~target == model~concepts['animal'], 'Boston relation retains endpoint object identities'
  call check rel~kind == 'part-of', 'Boston typed relation retained'
  call check model~concepts['military-unit']~segment == model~nodes['warfare'], 'Boston graph anchored to warfare'
  call check model~concepts['army-unit']~parent == model~concepts['military-unit'], 'Boston parent object identity'
  call check model~concepts['army-unit']~segment == model~nodes['warfare'], 'Boston concept descends to warfare'
  importedSession = model~session
  importedObservation = importedSession~observeConcept(model~concepts['army-unit'])
  call check importedObservation~segment == model~nodes['warfare'], 'imported concept observation uses actual parent graph'
  call check importedSession~senses('engagement')[1]~concept == model~concepts['tf:combat-engagement'], 'imported concept biases downstream sense'
  say 'Boston Crab imported lexical mappings:' model~imported
end
do axis over .array~of('subject','register')
  do n over model~leaves(axis)
    mass = model~likelihood(n,'__OOV__')
    do token over model~background~allIndexes
      mass += model~likelihood(n,token)
    end
    call check abs(mass-1) < 0.00001, 'normalised learned word distribution:' n~id
  end
end
say 'ASSERTIONS' checks 'FAILED' failures
exit (failures > 0)
check:
  use strict arg condition, label
  checks += 1
  if \condition then do
    say 'FAIL:' label
    failures += 1
  end
  return
document:
  use strict arg text, expectedR, expectedS
  docSession = model~session~observe(text)
  gotR = docSession~rank('register')[1]~node~id
  gotS = docSession~rank('subject')[1]~node~id
  say 'HOLDOUT' expectedR expectedS '=>' gotR gotS
  call check gotR == expectedR, 'holdout register:' expectedR expectedS
  call check gotS == expectedS, 'holdout subject:' expectedR expectedS
  return
::requires 'TopicFollower.cls'
