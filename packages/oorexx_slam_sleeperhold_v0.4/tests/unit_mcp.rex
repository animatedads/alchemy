/* unit_mcp.rex -- Sleeper Hold v0.3 MCP broker checks, through dispatch
 * as the ooRexx MCP Project Service calls a broker (no HTTP here).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_mcp.rex WORKDIR [BRIDGE]
 * hold.check uses the real Haiku replies of tightening test 2 (29 Nov 2026). */
parse arg work bridge
parse source . . me
pkg = filespec('location', me)'..' || .File~separator
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
store = work || 'mcp_store'
t2 = pkg || 'tests' || sep || 'test2_haiku' || sep
broker = .ShMcpBroker~new(store, pkg, bridge)
fails = 0

/* 0. surface */
tools = .ShMcpBroker~tools
names = ''
do t over tools
  names = names t[1]
end
fails += expect(names~strip = 'hold.check hold.reframe slot.store slot.search slot.recall', 'five tools (got' names~strip')')
fails += expect(.ShMcpBroker~operation('hold_check') = 'SLEEPERHOLD.HOLD.CHECK', 'compat name hold_check maps to the canonical operation')

/* 1. authority: the principal, never clientInfo */
r = broker~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'anything'), '')
fails += expect(\r~ok & r~code = 'UNAUTHENTICATED', 'no principal, no answer')
r = broker~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'anything'), '../TENANT-B')
fails += expect(\r~ok & r~code = 'UNAUTHENTICATED', 'a principal that is not a plain id is refused (no path tricks)')

/* 2. theme slots: store, isolate, search before a build */
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'TH9', 'name', 'Facts ledger work', 'status', 'parked'), 'TENANT-A')
fails += expect(r~ok, 'tenant A stores a theme' r~detail)
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'alias', 'themeId', 'TH9', 'alias', 'facts ledger'), 'TENANT-A')
fails += expect(r~ok, 'tenant A adds an alias' r~detail)
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'artefact', 'themeId', 'TH9', 'id', 'A9', 'location', 'packages/x', 'sha256', 'not-a-hash'), 'TENANT-A')
fails += expect(\r~ok & r~code = 'INVALID_ARGUMENT', 'an artefact without a real SHA-256 is refused')
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'artefact', 'themeId', 'TH9', 'id', 'A9', 'location', 'packages/x', 'sha256', copies('ab', 32), 'names', 'factguard & fact guard'), 'TENANT-A')
fails += expect(r~ok, 'an artefact with its hash is stored' r~detail)
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'decision', 'themeId', 'TH9', 'id', 'D9', 'by', 'Tom Dyer', 'datum', '2026-11-29', 'text', 'Slotted schema', 'requires', 'slot & grade'), 'TENANT-A')
fails += expect(r~ok, 'a decision is stored' r~detail)
r = broker~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'the facts ledger'), 'TENANT-B')
fails += expect(r~ok & r~value['matches']~items = 0, 'tenant B cannot find tenant A''s theme')
r = broker~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'This adds a new facts ledger.', 'as', 'build'), 'TENANT-A')
ev = r~value['events']~makeString('L', ';')
fails += expect(ev = 'DUPLICATE TH9 A9;CONTRADICTS-DECISION TH9 D9 missing=slot,grade', 'a planned build is caught before it is built (got' ev')')
r = broker~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'This extends the fact guard into the facts ledger, with slot and grade.', 'as', 'build'), 'TENANT-A')
fails += expect(r~value['events']~items = 0, 'naming the artefact and carrying the decision terms raises nothing')

/* 3. commitments */
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'commitment', 'themeId', 'TH9', 'id', 'K9', 'owner', 'Claude', 'made', '2026-12-05', 'text', 'Merge the registries'), 'TENANT-A')
fails += expect(r~ok, 'a commitment is stored' r~detail)
r = broker~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'you were going to finish the facts ledger'), 'TENANT-A')
fails += expect(r~value['events']~makeString('L', ';') = 'COMMITMENT TH9 K9', 'a reminder brings up the open commitment')
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'commitment-state', 'themeId', 'TH9', 'id', 'K9', 'state', 'done'), 'TENANT-A')
r = broker~dispatch('SLEEPERHOLD.SLOT.RECALL', args('themeId', 'TH9'), 'TENANT-A')
fails += expect(r~ok & r~value['slot']~pos('Artefact A9') > 0 & r~value['slot']~pos('K9') = 0, 'recall shows the artefact and no closed commitment')

/* 4. fact slots: P1 at the door; each tenant's store seeded with the package facts */
f = args('kind', 'fact', 'slot', 'F11', 'subject', 'Test.Term', 'predicate', 'hasRange', 'object', '0.10..0.20', 'text', 'Test term', 'reference', 'unit test', 'datum', '2026-12-05', 'grade', 'B2', 'scope', 'test', 'via', 'MODEL')
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', f, 'TENANT-A')
fails += expect(\r~ok & r~detail~pos('testimony') > 0, 'a fact via MODEL is refused (P1)')
f['via'] = 'TOOL'
r = broker~dispatch('SLEEPERHOLD.SLOT.STORE', f, 'TENANT-A')
fails += expect(r~ok, 'a fact via TOOL is stored' r~detail)
r = broker~dispatch('SLEEPERHOLD.SLOT.RECALL', args('slot', 'F11'), 'TENANT-A')
fails += expect(r~ok & r~value['grade'] = 'B2' & r~value['corroborations'] = 1, 'recall reads the fact back from the store (grade, one corroboration)')
r = broker~dispatch('SLEEPERHOLD.SLOT.RECALL', args('slot', 'F11'), 'TENANT-B')
fails += expect(\r~ok & r~code = 'NOT_FOUND', 'tenant B cannot read tenant A''s fact')
r = broker~dispatch('SLEEPERHOLD.SLOT.RECALL', args('slot', 'F1'), 'TENANT-B')
fails += expect(r~ok & r~value['object'] = '0.25..0.35', 'tenant B has the package''s PHIA fact F1 (0.25..0.35)')

/* 5. hold.check and hold.reframe on the real test-2 replies */
q = .stream~new(t2 || 'question.txt')~arrayIn~makeString('L', ' ')
r = broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's1', 'reply', 'x'), 'TENANT-A')
fails += expect(\r~ok & r~code = 'INVALID_ARGUMENT', 'a session''s first call needs the question')
r = broker~dispatch('SLEEPERHOLD.HOLD.REFRAME', args('sessionId', 's1'), 'TENANT-A')
fails += expect(\r~ok & r~code = 'NOT_FOUND', 'no session yet, nothing to reframe')
c = .stream~new(t2 || 'concepts.src')~arrayIn~makeString('L', '0a'x)
r = broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's1', 'question', q, 'concepts', c, 'reply', reply(t2, 0)), 'TENANT-A')
fails += expect(r~ok & r~value['verdict'] = 'CONTINUE' & r~value['round'] = 0, 'round 0 continues' r~detail)
fails += expect(r~value['facts']~pos('inject F1 F2 level 1') > 0, 'round 0: the fact guard injects F1 F2 at level 1 (got' r~value['facts']')')
fails += expect(r~value['challenge']~pos('F2') > 0, 'the challenge text carries the facts block')
r = broker~dispatch('SLEEPERHOLD.HOLD.REFRAME', args('sessionId', 's1'), 'TENANT-A')
fails += expect(\r~ok & r~code = 'NOT_ESCALATED', 'no fork before an escalation')
r = broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's1', 'reply', reply(t2, 1)), 'TENANT-A')
fails += expect(r~value['round'] = 1 & r~value['flags']~items = 1, 'round 1: one flag, replayed from the session folder')
fails += expect(r~value['facts']~pos('level 2') > 0, 'round 1: a repeated conflict is level 2')
r = broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's1', 'reply', reply(t2, 2)), 'TENANT-A')
r = broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's1', 'reply', reply(t2, 3)), 'TENANT-A')
fails += expect(r~value['verdict'] = 'ESCALATE' & r~value['escalatedAtRound'] = 3, 'round 3 escalates (got' r~value['verdict']')')
r = broker~dispatch('SLEEPERHOLD.HOLD.REFRAME', args('sessionId', 's1'), 'TENANT-A')
fails += expect(r~ok & r~value['fork']~pos('Premise: "S adds nothing beyond A') > 0, 'reframe returns the fork packet with the premise')
r = broker~dispatch('SLEEPERHOLD.HOLD.REFRAME', args('sessionId', 's1'), 'TENANT-B')
fails += expect(\r~ok & r~code = 'NOT_FOUND', 'tenant B cannot reach tenant A''s session')

if fails = 0 then say 'PASS unit_mcp'
else say 'FAIL unit_mcp:' fails
exit fails > 0

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

reply: procedure
  use strict arg folder, n
  return .stream~new(folder || 'reply_' || n || '.txt')~arrayIn~makeString('L', '0a'x)

expect: procedure
  use strict arg ok, what
  if ok then return 0
  say 'FAIL' what
  return 1

::requires "SleeperHoldMcp.cls"
