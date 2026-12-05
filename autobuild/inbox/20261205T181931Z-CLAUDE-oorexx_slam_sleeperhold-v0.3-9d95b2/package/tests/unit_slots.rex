/* unit_slots.rex -- Sleeper Hold v0.3 knowledge-slot checks.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_slots.rex WORKDIR [BRIDGE]
 * Uses the lost-thread fixture's themes.src as the register. */
parse arg work bridge
parse source . . me
pkg = filespec('location', me)'..' || .File~separator
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
fixture = pkg || 'tests' || sep || 'lost_threads' || sep
db = work || 'unit_slots.sqlite'
call SysFileDelete db
fails = 0

/* 1. a slot store outlives the session that wrote it */
a = .ShSlots~new(db, work || 'unit_slots.log', .false, bridge)
seeded = a~seed(fixture)
fails += expect(seeded~THEMES = 4, 'four theme slots seeded (got' seeded~THEMES')')
h2 = a~themes~theme('TH2')~HASH
a~close
b = .ShSlots~new(db, work || 'unit_slots.log', .false, bridge)
fails += expect(b~themes~order~makeString('L', ' ') = 'TH1 TH2 TH3 TH4', 'a new session reads the four themes back, in id order')
fails += expect(b~themes~theme('TH2')~HASH == h2, 'slot hash unchanged after reopening')
fails += expect(b~themes~theme('TH2')~ARTEFACTS[1]~SHA256 = 'bf7a36389a2dcc763f5809c447c0c7343abc0d42df3a052154d260215aaa1a44', 'artefact hash read back in full')
fails += expect(b~themes~theme('TH2')~DECISIONS[1]~REQUIRES~makeString('L', ',') = 'slot,datum,grade,scope,hash', 'decision terms read back in order')

/* 2. matching: weight, not recency; one weak word is not enough */
t = b~themes
fails += expect(t~matching('after we had discussed legislation')~items = 0, 'one weight-1 alias does not match (legislation)')
fails += expect(t~matching('push sleeperhold')~makeString('L', ' ') = 'TH4', 'an alias weighted 2 matches alone (sleeperhold=2)')
fails += expect(t~matching('Haiku clarified it')~makeString('L', ' ') = 'TH1', 'two weight-1 aliases add up to a match')
fails += expect(t~weigh('the optimising LLM queries thread')['TH1'] = 3, 'longest alias first: "llm queries" inside it is not counted again')

/* 3. commitments: stored, surfaced on reload, closed */
c = .ShThemeRegister~commitmentEntry('K2', 'Claude', 'open', '2026-12-05', 'Publish the v0.3 sphere')
t~add('TH4', 'COMMITMENT', c)
ev = t~beforeModel('back to sleeper hold')
fails += expect(ev~items = 1 & ev[1]~LINE = 'RELOAD TH4 artefacts=A4 commitments=K2', 'reload lists the new open commitment (got' ev[1]~LINE')')
fails += expect(t~reloadLines('TH4')~makeString('L', ' ')~pos('Open commitment K2') > 0, 'reload block carries the commitment text')
t~setCommitment('TH4', 'K2', 'done')
fails += expect(t~openCommitments('TH4')~items = 0, 'a done commitment is no longer open')
ev = t~beforeModel('you were going to publish something')
fails += expect(ev~items = 0, 'no open commitment, no COMMITMENT event (got' ev~items')')

/* 4. replies: a promise is a candidate, never a commitment by itself */
ev = t~afterModel('Want me to write the query tightening checks as code?')
fails += expect(ev~items = 1 & ev[1]~LINE = 'COMMITMENT-CANDIDATE TH1', 'an offer in a theme is a candidate (got' ev~makeString('L', ';')')')
fails += expect(t~openCommitments('TH1')~items = 1, 'the candidate is not recorded until the user accepts')
ev = t~afterModel('I fixed a typo in the legislative bill.')
fails += expect(ev~items = 0, 'a reply naming a theme without building or promising raises nothing')

/* 5. fact slots: one door, P1 at the door */
f = fact('F11', 'MODEL')
fails += expect(b~storeFact(f)~pos('testimony') > 0, 'a fact via MODEL is refused as testimony')
f = fact('F11', 'TOOL')
f['REFERENCE'] = ''
fails += expect(b~storeFact(f) = 'missing REFERENCE', 'a fact without a reference is refused')
f = fact('F11', 'TOOL')
f['GRADE'] = 'Z9'
fails += expect(b~storeFact(f)~pos('Admiralty') > 0, 'a grade outside A1..F6 is refused')
f = fact('F11', 'HUMAN')
fails += expect(b~storeFact(f) = '', 'a fact via HUMAN with a reference is stored')
fails += expect(b~registry~verifyHash('F11'), 'the stored fact slot verifies against its hash')

/* 6. the SLOTS block: third cached block, stable until a reload */
templates = .ShTemplates~new~load(pkg || 'templates.src')
lexicon = .ShLexicon~new~load(pkg || 'concepts.src')
sources = .ShSources~new~load(pkg || 'sources.src')
b~close
s3 = .ShSlots~new(db, work || 'unit_slots.log', .false, bridge)
hold = .ShHold~new('A question.', lexicon, sources, templates)
builder = .ShContextBuilder~new(hold, templates, '0.3', 'TENANT-A')
builder~themes = s3~themes
r0 = builder~request('A question.', .nil, 0)
names = ''
do blk over r0
  names = names blk~name || '/' || word('no yes', blk~cached + 1)
end
fails += expect(names~strip = 'POLICY/yes SESSION/yes SLOTS/yes TURN/no', 'block order and breakpoints: POLICY, SESSION, SLOTS cached; TURN not (got' names~strip')')
h0 = r0[3]~sha256
fails += expect(builder~request('A question.', .nil, 0)[3]~sha256 == h0, 'SLOTS hash stable with no reload')
s3~themes~beforeModel('the facts ledger again')
r1 = builder~request('A question.', .nil, 0)
fails += expect(r1[3]~sha256 \== h0, 'SLOTS hash changes when a theme is reloaded')
fails += expect(r1[3]~text~pos('Artefact A1') > 0, 'the reloaded slot is in the SLOTS block')
s3~close

if fails = 0 then say 'PASS unit_slots'
else say 'FAIL unit_slots:' fails
exit fails > 0

fact: procedure
  use strict arg slot, via
  f = .directory~new
  f['SLOT'] = slot
  f['SUBJECT'] = 'Test.Term'
  f['PREDICATE'] = 'hasRange'
  f['OBJECT'] = '0.10..0.20'
  f['TEXT'] = 'Test term is 10% to 20%'
  f['REFERENCE'] = 'unit test'
  f['DATUM'] = '2026-12-05'
  f['GRADE'] = 'B2'
  f['SCOPE'] = 'unit test'
  f['VIA'] = via
  return f

expect: procedure
  use strict arg ok, what
  if ok then return 0
  say 'FAIL' what
  return 1

::requires "SleeperHoldSlots.cls"
