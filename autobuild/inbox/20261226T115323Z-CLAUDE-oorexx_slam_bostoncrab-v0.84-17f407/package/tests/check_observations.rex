/* check_observations.rex - concept objects and readObservations (v0.40).  */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/* usage: rexx tests/check_observations.rex <dir with the compiled .words> */
/*        <path to wordnet/wn_map.words>                                   */
/* The items here are this test's own classes (Obs, Sense, Coined): the    */
/* Reader only sends them ~string, ~concept, ~senses, ~probability, ~id    */
/* and ~parent, as Topic Follower's objects will be sent.                  */
parse arg dir mapFile
if dir == '' then dir = '.'
fails = 0
checks = 0

/* ---- concept objects -------------------------------------------------- */
r = .Reader~new(dir)
cs = r~cs
rb = cs~concept('river-bank')
call check rb \== .nil, 'river-bank is a concept'
call check rb == cs~concept('river-bank'), 'one instance per concept (== is identity)'
call check rb~id == 'river-bank', '~id is the source name'
call check rb~gloss == 'river-bank', '~gloss is the source name'
call check rb~string == 'river-bank', '~string is the source name: got' rb~string
call check rb~word == 'bank', '~word is the word for it: got' rb~word
call check ('on the' rb) == 'on the river-bank', 'concatenation uses ~string'
call check rb~parent~id == 'shore', '~parent: got' rb~parent~id
call check rb~wholeOf~id == 'body-of-water', '~wholeOf: got' rb~wholeOf~id
call check rb~isA('shore'), '~isA by name'
call check rb~isA(cs~concept('shore')), '~isA by Concept'
call check \rb~isA('bank-building'), 'not ~isA a sibling'
call check rb~isA(.Concept), '~isA(.Concept) is still the class test'
call check cs~concept('no-such-concept') == .nil, 'an unknown name is .nil'
call check rb~cid~left(2) == 'C.', 'the compiled id stays inside (~cid)'
call check cs~concept('oewn:00955670-n') \== .nil, 'a Reader on the package folder loads the synset map itself'
call check cs~loadSynsetMap(mapFile), 'the synset map loads by hand too'
call check cs~concept('oewn:00955670-n')~id == 'battle', 'oewn:00955670-n is battle'
call check cs~concept('oewn:07242871-n')~id == 'betrothal', 'oewn:07242871-n is betrothal'

/* ---- readObservations: no choice, a choice, ranked senses ------------- */
s1 = words('The engagement lasted two hours .')
res = .Reader~new(dir)~readObservations(s1)
call check res['PROPS']~items == 1, 'no choice: one proposition, got' res['PROPS']~items
call check senseRead(dir, s1) == 'battle', 'no choice: the first sense, battle; got' senseRead(dir, s1)

s2 = words('The engagement lasted two hours .')
s2[2]~concept = 'betrothal'
call check senseRead(dir, s2) == 'betrothal', 'chosen by name: betrothal; got' senseRead(dir, s2)

s3 = words('The engagement lasted two hours .')
s3[2]~concept = 'oewn:07242871-n'
call check senseRead(dir, s3) == 'betrothal', 'chosen by synset id; got' senseRead(dir, s3)

s4 = words('The engagement lasted two hours .')
s4[2]~senses = .array~of(.Sense~new('battle', 0.2), .Sense~new('betrothal', 0.8))
call check senseRead(dir, s4) == 'betrothal', 'ranked senses: the likelier, betrothal; got' senseRead(dir, s4)

s5 = words('The engagement lasted two hours .')
s5[2]~senses = .array~of(.Sense~new('battle', 0.7), .Sense~new('betrothal', 0.3))
call check senseRead(dir, s5) == 'battle', 'ranked senses: battle first; got' senseRead(dir, s5)

/* positions: the verb and its role, as item indexes */
s6 = words('The engagement lasted two hours .')
res = .Reader~new(dir)~readObservations(s6)
h = res['PROPS'][1]['HEADS']
call check h['verb'] == 3, 'HEADS verb is item 3, got' h['verb']
found2 = .false
do rn over h~allIndexes
  if rn \== 'verb' then if h[rn] == 2 then found2 = .true
end
call check found2, 'a role head is item 2 (engagement)'

/* a choice no sense agrees with: kept, unread, noted */
s7 = words('The engagement lasted two hours .')
s7[2]~concept = 'river-bank'
res = .Reader~new(dir)~readObservations(s7)
call check res['PROPS']~items == 0, 'contradicting choice: no proposition'
call check res['UNREAD']~items == 1, 'contradicting choice: the sentence is unread'
call check res['NOTES']~items == 1, 'contradicting choice: one note'
if res['NOTES']~items >= 1 then do
  n1 = res['NOTES'][1]
  call check n1['ITEM'] == 2, 'the note is at item 2'
  call check n1['TEXT']~pos('river-bank') > 0, 'the note names the choice:' n1['TEXT']
end

/* a concept Boston does not know, under one it does: added and used */
s8 = words('The engagement lasted two hours .')
s8[2]~concept = .Coined~new('tf:skirmish', .Coined~new('battle', .nil))
rd = .Reader~new(dir)
res = rd~readObservations(s8)
sk = rd~cs~concept('tf:skirmish')
call check sk \== .nil, 'tf:skirmish is added under battle'
if sk \== .nil then call check sk~isA('battle'), 'tf:skirmish isA battle'
call check senseRead(dir, s8) == 'tf:skirmish', 'the reading carries tf:skirmish; got' senseRead(dir, s8)

/* a concept Boston does not know, with no parent it knows */
s9 = words('The engagement lasted two hours .')
s9[2]~concept = .Coined~new('tf:nothing', .nil)
res = .Reader~new(dir)~readObservations(s9)
call check res['NOTES']~items == 1, 'unknown concept: one note'
if res['NOTES']~items >= 1 then call check res['NOTES'][1]['TEXT']~pos('unknown concept tf:nothing') > 0, 'the note says unknown concept'
call check res['PROPS']~items == 0, 'unknown concept: the word is kept, unread'

/* no final punctuation: read, with a note after the last item (v0.42) */
s11 = words('The engagement lasted two hours')
res = .Reader~new(dir)~readObservations(s11)
call check res['PROPS']~items == 1, 'no final punctuation: still read'
call check res['NOTES']~items == 1, 'no final punctuation: one note'
if res['NOTES']~items >= 1 then call check res['NOTES'][1]['ITEM'] == 6, 'the note is after the last item (6), got' res['NOTES'][1]['ITEM']

/* Topic Follower's vocabulary (v0.42): a homonym chosen by name */
s12 = words('The court was empty .')
s12[2]~concept = 'oewn:03125142-n'
rd = .Reader~new(dir)
rd~readObservations(s12)
got = '(none)'
do id over rd~ents~allIndexes
  c = rd~cs~conceptById(rd~ents[id]~concept)
  if c \== .nil then if c~isA('court') | c~isA('playing-field') then got = c~id
end
call check got == 'court~03125142-n', 'court chosen as the place for a game; got' got

/* ---- observeConcept: what is present decides a sense ------------------ */
sa = words('Mara sat on the bank .')
r1 = .Reader~new(dir)
r1~cast('Mara')
r1~readObservations(sa)
call check bankRead(r1) == 'bank-building', 'no context: bank-building; got' bankRead(r1)
r2 = .Reader~new(dir)
r2~cast('Mara')
call check r2~observeConcept('body-of-water'), 'observeConcept accepts a known concept'
r2~readObservations(words('Mara sat on the bank .'))
call check bankRead(r2) == 'river-bank', 'water observed: river-bank; got' bankRead(r2)
call check \r2~observeConcept('tf:nothing'), 'observeConcept refuses an unknown concept'

/* ---- the example from Topic Follower's request ----------------------- */
s10 = words('The engagement lasted two hours .')
s10[2]~concept = rb~store~concept('battle')
shown = ''
do o over s10
  shown = shown o '-' o~concept';'
end
call check shown~pos('engagement - battle;') > 0, 'do o over sentence; say o "-" o~concept'

/* ---- ids past 99 (v0.41): the 101st entity was E01 again ------------- */
rd = .Reader~new(dir)
e1 = rd~newEntity(rd~cs~concept('river-bank')~cid)
do 104
  rd~newEntity(rd~cs~concept('battle')~cid)
end
call check rd~ents~items == 105, '105 entities kept, got' rd~ents~items
call check rd~ents~hasIndex('E100') & rd~ents~hasIndex('E105'), 'E100 and E105 exist'
call check rd~ents[e1~id]~concept == rd~cs~concept('river-bank')~cid, 'E01 is still the first entity'

/* ---- UNREAD spans are the clause, as items (v0.53) -------------------- */
/* "Sam sat down and the thing gibbled the frobnicate ." : items 1 to 10,
   stopped by items 4 to 9 */
res = .Reader~new(dir)~readObservations(words('Sam sat down and the thing gibbled the frobnicate .'))
call check res['UNREAD']~items == 1, 'gibbled: one unread clause, got' res['UNREAD']~items
if res['UNREAD']~items >= 1 then do
  u = res['UNREAD'][1]
  call check u['EXACT'] == .true, 'gibbled: placed among the items'
  call check u['FROM'] == 1 & u['TO'] == 10, 'gibbled: the clause is items 1 to 10, got' u['FROM'] u['TO']
  call check u['CAUSE_FROM'] == 4 & u['CAUSE_TO'] == 9, 'gibbled: stopped by items 4 to 9, got' u['CAUSE_FROM'] u['CAUSE_TO']
  call check u['REASON']~left(13) == 'unread words:', 'gibbled: the reason, got' u['REASON']
end
/* two sentences in one observation, the first unread: items 1 to 4 only */
res = .Reader~new(dir)~readObservations(words('The army gibbled . The reasons demanded more steel .'))
call check res['PROPS']~items == 1, 'two sentences: the second is read, got' res['PROPS']~items
call check res['UNREAD']~items == 1, 'two sentences: one unread, got' res['UNREAD']~items
if res['UNREAD']~items >= 1 then do
  u = res['UNREAD'][1]
  call check u['FROM'] == 1 & u['TO'] == 4, 'two sentences: the unread one is items 1 to 4, got' u['FROM'] u['TO']
  call check u['CAUSE_FROM'] == 0, 'two sentences: no reason names words'
end
/* a comma inside an item: "damned," is one item, two tokens. From v0.60
   the clause after the comma is read ("the army crossed the river") and
   only the front, "Bridges be damned", is unread: items 1 to 3 */
res = .Reader~new(dir)~readObservations(words('Bridges be damned, the army crossed the river .'))
call check res['PROPS']~items == 1, 'damned,: the clause after the comma is read, got' res['PROPS']~items 'propositions'
if res['UNREAD']~items >= 1 then do
  u = res['UNREAD'][1]
  call check u['FROM'] == 1 & u['TO'] == 3, 'damned,: the unread front is items 1 to 3, got' u['FROM'] u['TO']
  call check u['CAUSE_FROM'] == 1 & u['CAUSE_TO'] == 3, 'damned,: its cause is items 1 to 3, got' u['CAUSE_FROM'] u['CAUSE_TO']
  call check u['REASON']~pos('unread front:') = 1, 'damned,: the reason says the front is unread, got' u['REASON']
end
else call check .false, 'damned,: expected an unread front'
/* the contradicting choice above: its clause is the whole sentence */
s7 = words('The engagement lasted two hours .')
s7[2]~concept = 'river-bank'
res = .Reader~new(dir)~readObservations(s7)
if res['UNREAD']~items >= 1 then call check res['UNREAD'][1]['FROM'] == 1 & res['UNREAD'][1]['TO'] == 6, 'contradicting choice: items 1 to 6, got' res['UNREAD'][1]['FROM'] res['UNREAD'][1]['TO']

/* ---- HEADS by where each phrase stood (v0.55) -------------------------- */
/* two items with one concept, each to its own role */
res = .Reader~new(dir)~readObservations(words('The crab saw a small crab .'))
call check res['PROPS']~items == 1, 'crab saw crab: one proposition, got' res['PROPS']~items
if res['PROPS']~items == 1 then do
  h = res['PROPS'][1]['HEADS']
  call check h['agent'] == 2, 'crab saw crab: the agent is item 2, got' h['agent']
  call check h['patient'] == 6, 'crab saw crab: the patient is item 6, got' h['patient']
  call check h['verb'] == 3, 'crab saw crab: the verb is item 3, got' h['verb']
end
/* a pronoun is its own item; the second sentence's verb is its own */
res = .Reader~new(dir)~readObservations(words('Sam saw the dog . It saw the cat .'))
call check res['PROPS']~items == 2, 'it saw: two propositions, got' res['PROPS']~items
if res['PROPS']~items == 2 then do
  h = res['PROPS'][2]['HEADS']
  call check h['agent'] == 6, 'it saw: the agent is the pronoun, item 6, got' h['agent']
  call check h['verb'] == 7, 'it saw: the verb is item 7, not the first "saw"; got' h['verb']
  call check h['patient'] == 9, 'it saw: the patient is item 9, got' h['patient']
end
/* a place is found too: "in the box" */
res = .Reader~new(dir)~readObservations(words('Sam took the key . He put it in the box .'))
if res['PROPS']~items == 2 then do
  h = res['PROPS'][2]['HEADS']
  call check h['at'] == 11, 'put it in the box: the place is item 11, got' h['at']
  call check h['patient'] == 8, 'put it in the box: the patient is "it", item 8, got' h['patient']
end
else call check .false, 'put it in the box: two propositions, got' res['PROPS']~items
/* no SPANS left on a proposition */
call check \res['PROPS'][1]~hasIndex('SPANS'), 'the working SPANS entry is removed'

/* ---- a name and "the" noun after gave (v0.55) -------------------------- */
rd = .Reader~new(dir)
res = rd~readObservations(words('Mara gave Liam the lantern .'))
call check res['PROPS']~items == 1, 'gave Liam the lantern: one proposition, got' res['PROPS']~items
if res['PROPS']~items == 1 then do
  pr = res['PROPS'][1]
  h = pr['HEADS']
  call check h['recipient'] == 3, 'gave Liam the lantern: Liam is the recipient, item 3; got' h['recipient']
  call check h['patient'] == 5, 'gave Liam the lantern: the lantern is the patient, item 5; got' h['patient']
end
/* an apposition that says what the named one is stays one */
rd = .Reader~new(dir)
res = rd~readObservations(words('Sal gave Barnaby the crab a shrimp .'))
if res['PROPS']~items == 1 then do
  h = res['PROPS'][1]['HEADS']
  call check h['recipient'] == 3, 'gave Barnaby the crab a shrimp: Barnaby is the recipient; got' h['recipient']
  call check h['patient'] == 7, 'gave Barnaby the crab a shrimp: the shrimp is the patient, item 7; got' h['patient']
end
else call check .false, 'gave Barnaby the crab a shrimp: one proposition, got' res['PROPS']~items

/* ---- two clauses joined by "and", each with its subject (v0.55) -------- */
res = .Reader~new(dir)~readObservations(words('A crab carried a key and a crab carried a jar .'))
call check res['PROPS']~items == 2 & res['UNREAD']~items == 0, 'S and S: two propositions, none unread; got' res['PROPS']~items res['UNREAD']~items
if res['PROPS']~items == 2 then do
  call check res['PROPS'][1]['HEADS']['agent'] == 2 & res['PROPS'][1]['HEADS']['patient'] == 5, 'S and S: first clause items 2 and 5'
  call check res['PROPS'][2]['HEADS']['agent'] == 8 & res['PROPS'][2]['HEADS']['patient'] == 11, 'S and S: second clause items 8 and 11'
end
res = .Reader~new(dir)~readObservations(words('Barnaby pulled , and the driftwood key stayed in the clock .'))
call check res['PROPS']~items == 2 & res['UNREAD']~items == 0, 'S, and S: two propositions; got' res['PROPS']~items res['UNREAD']~items
/* not cut when what follows "and" is no clause: unread whole, as before */
res = .Reader~new(dir)~readObservations(words('Sam took the key and the thing gibbled .'))
call check res['PROPS']~items == 0 & res['UNREAD']~items == 1, 'and the thing gibbled: unread whole; got' res['PROPS']~items res['UNREAD']~items
if res['UNREAD']~items == 1 then call check res['UNREAD'][1]['FROM'] == 1 & res['UNREAD'][1]['TO'] == 9, 'and the thing gibbled: items 1 to 9'

/* ---- v0.57: "and" with a shared subject, a free adjunct, "all the" ---- */
res = .Reader~new(dir)~readObservations(words('The blue jar slipped and rolled under a flowerpot .'))
call check res['PROPS']~items == 2 & res['UNREAD']~items == 0, 'slipped and rolled: two propositions, none unread; got' res['PROPS']~items res['UNREAD']~items
if res['PROPS']~items == 2 then call check res['PROPS'][2]['HEADS']['verb'] == 6, 'slipped and rolled: the second verb is item 6; got' res['PROPS'][2]['HEADS']['verb']
res = .Reader~new(dir)~readObservations(words('Barnaby thought , sniffing the cool autumn air .'))
call check res['PROPS']~items == 1 & res['UNREAD']~items == 1, 'free adjunct: one proposition and one unread part; got' res['PROPS']~items res['UNREAD']~items
if res['UNREAD']~items == 1 then do
  u = res['UNREAD'][1]
  call check u['REASON']~left(15) == 'unread adjunct:', 'free adjunct: its reason; got' u['REASON']
  call check u['CAUSE_FROM'] == 0, 'free adjunct: the reason is not "unread words"'
end
res = .Reader~new(dir)~readObservations(words('Pippa needed three matches to light all the lanterns .'))
call check res['UNREAD']~items == 0, 'all the lanterns: read; got' res['UNREAD']~items 'unread'
res = .Reader~new(dir)~readObservations(words('He jumped up and down .'))
call check res['PROPS']~items == 1 & res['UNREAD']~items == 0, 'up and down: read since v0.81 (no verb after "and"); got' res['PROPS']~items res['UNREAD']~items

say 'check_observations:' checks 'checks,' fails 'failed'
if fails > 0 then exit 1
exit 0

check: procedure expose fails checks
  use arg ok, what
  checks = checks + 1
  if ok then return
  fails = fails + 1
  say 'FAIL' what
  return

/* the items for a sentence: one Obs per blank-separated word */
words: procedure
  use arg text
  a = .Array~new
  do w over text~subWords
    a~append(.Obs~new(w))
  end
  return a

/* the source name of the concept "engagement" was read as */
senseRead: procedure
  use arg dir, sentence
  rd = .Reader~new(dir)
  rd~readObservations(sentence)
  do id over rd~ents~allIndexes
    c = rd~cs~conceptById(rd~ents[id]~concept)
    if c == .nil then iterate
    if c~isA('military-action') | c~isA(rd~cs~concept('oewn:07241205-n')) then return c~id
  end
  return '(none)'

bankRead: procedure
  use arg rd
  do id over rd~ents~allIndexes
    c = rd~cs~conceptById(rd~ents[id]~concept)
    if c == .nil then iterate
    if wordpos(c~id, 'river-bank bank-building') > 0 then return c~id
  end
  return '(none)'

::requires 'reader.cls'

::class Obs
::method module_version class
  return "0.42"
::method module_lastChanged class
  return "2026-12-07"
::method module_version
  return "0.42"
::method module_lastChanged
  return "2026-12-07"
::attribute string
::attribute concept
::attribute senses
::method init
  expose string concept senses
  use arg string
  concept = .nil
  senses = .nil
::method makeString
  expose string
  return string

::class Sense
::method module_version class
  return "0.42"
::method module_lastChanged class
  return "2026-12-07"
::method module_version
  return "0.42"
::method module_lastChanged
  return "2026-12-07"
::attribute concept
::attribute probability
::method init
  expose concept probability
  use arg concept, probability

::class Coined
::method module_version class
  return "0.42"
::method module_lastChanged class
  return "2026-12-07"
::method module_version
  return "0.42"
::method module_lastChanged
  return "2026-12-07"
::attribute id
::attribute parent
::method init
  expose id parent
  use arg id, parent
