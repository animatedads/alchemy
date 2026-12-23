/* unit_datedopinion.rex -- dev20, the second-opinion packet carries Sleeper Hold check B14,
 * against the sealed expectations OF01-OF09 in tests/datedopinion/expected.txt (REQ-00010541).
 * OF10 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 2026-12-12.
 * Usage: rexx tests/with_crypto.rex tests/unit_datedopinion.rex WORKDIR HOLDPKG BRIDGE
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
t2 = holdPkg'tests'sep'test2_haiku'sep
fx = here'tests'sep'opinion'sep'fixtures'sep
numeric digits 20

clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
vault = .ShKeyVault~new(work'vault.key', .ShKeyVault~newMasterHex)
address system 'mkdir -p "'work'logs"'
transport = .ShRecordedTransport~new
b = .ShCornermanBroker~new(work'store/', holdPkg, here, vault, transport, clock, bridge, work'logs')
ta = 'TENANT-A'
tb = 'TENANT-B'
vault~store(ta, 'xai', 'xai-TESTKEY-0123456789abcdef-NOT-REAL', '1.00', '10.00')
vault~store(tb, 'xai', 'xai-TESTKEY-0123456789abcdef-NOT-REAL', '1.00', '10.00')
q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
ask = 'Does S add anything beyond A''s verdict, and which reading of the 90% accuracy should the answer use?'
fxS = 'The pound is trading at about 43.97 THB.'

/* ---- OF01, OF03, OF08 (packet part), OF09: the fixture session ---- */
call session b, ta, 'p1', q
r1 = prepare(b, ta, 'p1')
pkt1 = ''
if r1~ok then pkt1 = r1~value['packet']
l1 = lineOf(pkt1, 'Time:')
call report 'OF01', l1 == 'Time: packet prepared 2026-12-05 18:00 UTC; no message in this session was stamped with turn.stamp.', r1~code '|' l1

/* ---- OF02: a stamp three hours before the quote ---- */
clock~fixed = .DateTime~new(2026, 12, 5, 15, 0, 0)
x = b~dispatch('SLEEPERHOLD.TURN.STAMP', args('sessionId', 'p2'), ta)
call session b, ta, 'p2', q
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
r2 = prepare(b, ta, 'p2')
l2 = ''
if r2~ok then l2 = lineOf(r2~value['packet'], 'Time:')
call report 'OF02', l2 == 'Time: packet prepared 2026-12-05 18:00 UTC; the last stamped message was 3 hours before that.', r2~code '|' l2

/* ---- OF03: the seventh reply item ---- */
l3 = lineOf(pkt1, '7. DATES:')
ok = l3 <> '' & l3~pos('date of your source') > 0 & l3~pos('model knowledge') > 0 & l3~pos('training cutoff') > 0
ok = ok & pkt1~pos('6. LIKELIHOOD:') > 0 & pkt1~pos('6. LIKELIHOOD:') < pkt1~pos('7. DATES:')
call report 'OF03', ok, l3

/* ---- OF04: a volatile figure in the question, unsourced then sourced ---- */
call session b, ta, 'p4', q fxS
r4 = prepare(b, ta, 'p4')
p4 = ''
if r4~ok then p4 = r4~value['packet']
blockAt = p4~pos('Figures that change over time, dated by Cornerman (B14):')
v4 = lineOf(p4, '[V1]')
ok = blockAt > 0 & p4~pos('As of (Cornerman, checked 2026-12-05):') > blockAt & v4~pos('[V1] FX,') = 1 & v4~pos('from model knowledge (date unknown)') > 0
x = b~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'fact', 'slot', 'F910', 'subject', 'FX.GBP_THB', 'predicate', 'midRate', 'object', '43.97', -
     'text', 'GBP to THB mid-market rate', 'reference', 'https://rates.example.test/gbp-thb', 'datum', '2026-12-04', 'grade', 'A1', 'scope', 'mid-market', 'via', 'TOOL'), tb)
call session b, tb, 'p4', q fxS
r4b = prepare(b, tb, 'p4')
v4b = ''
if r4b~ok then v4b = lineOf(r4b~value['packet'], '[V1]')
ok = ok & v4b~pos('[V1] FX, source 2026-12-04 (fact F910)') = 1
call report 'OF04', ok, r4~code r4b~code x~code '|' v4 '|' v4b

/* ---- OF05: sent ten minutes later, with a turn stamped in between ---- */
call session b, ta, 'p5', q
r5 = prepare(b, ta, 'p5')
q5 = r5~value['quoteId']
x = b~confirm(q5, ta, 'user-a@example.test')
clock~fixed = .DateTime~new(2026, 12, 5, 18, 5, 0)
x = b~dispatch('SLEEPERHOLD.TURN.STAMP', args('sessionId', 'p5'), ta)
clock~fixed = .DateTime~new(2026, 12, 5, 18, 10, 0)
transport~queue(file(fx'xai_responses.json'))
s5 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q5), ta)
st5 = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q5), ta)
call report 'OF05', s5~ok & s5~code \== 'STALE' & st5~value['status'] == 'SENT', s5~code s5~detail st5~value['status']

/* ---- OF06: the reply's volatile figures ---- */
ok = 0
if s5~ok then ok = s5~value['volatileFigures'] = 0 & s5~value['unsourcedFigures'] = 0 & s5~value['asOf'] == ''
plain = ''
if s5~ok then plain = s5~value['volatileFigures'] s5~value['unsourcedFigures'] '['s5~value['asOf']']'
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
call session b, ta, 'p6', q
r6 = prepare(b, ta, 'p6')
q6 = r6~value['quoteId']
x = b~confirm(q6, ta, 'user-a@example.test')
rateReply = file(fx'xai_responses.json')~changeStr('do not pick one.', 'do not pick one. The Bank of England base rate is 3.75%.')
transport~queue(rateReply)
s6 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q6), ta)
rate = ''
if s6~ok then do
  ok = ok & s6~value['volatileFigures'] = 1 & s6~value['unsourcedFigures'] = 1 & s6~value['asOf']~pos('As of (Cornerman, checked 2026-12-05):') = 1
  rate = s6~value['volatileFigures'] s6~value['unsourcedFigures'] s6~value['asOf']~left(60)
end
else ok = 0
call report 'OF06', ok, 'plain' plain '| rate' s6~code rate

/* ---- OF07: the base broker's packet is dev19's ---- */
b0 = .ShServiceBroker~new(work'store0', holdPkg, here, vault, .ShRecordedTransport~new, clock, bridge)
vault~store(ta, 'xai', 'xai-TESTKEY-0123456789abcdef-NOT-REAL', '1.00', '10.00')
call session b0, ta, 's3', q
a = .directory~new; a['sessionId'] = 's3'; a['ask'] = ask
r7 = b0~dispatch('SLEEPERHOLD.OPINION.PREPARE', a, ta)
sha7 = ''; len7 = 0
if r7~ok then do; sha7 = r7~value['packetSha256']; len7 = r7~value['packet']~length; end
call report 'OF07', sha7 == 'c0d1fe8fcf84b0e9cb63847485f11bc8265bbcd06a77643683fe51ba4a9328c6' & len7 = 3258, r7~code sha7 len7

/* ---- OF08: no claim from these, and none from a withdrawn ledger claim ---- */
bad = ''
do g over .array~of('Intermediate dependence yields a posterior between 32% and 81%.', 'That is approximately 30% of cases.', -
                    'The taxonomy lists 12 classes.', 'Use a decision threshold of 0.5 for the test.', 'In April 40% of the panel agreed.')
  rc = b~dispatch('SLEEPERHOLD.FRESH.CHECK', args('text', g), ta)
  if \rc~ok then bad = bad '['rc~code']'
  else if rc~value['claims']~items \= 0 then bad = bad '['g']'
end
withdrawn = pkt1~pos('WITHDRAWN:') > 0
call report 'OF08', bad == '' & withdrawn & pkt1~pos('Figures that change over time') = 0, 'claims from:' bad '| withdrawn claim in packet:' withdrawn

/* ---- OF09: P06's size limit ---- */
call report 'OF09', pkt1~length > 0 & pkt1~length < 6220, 'packet is' pkt1~length 'bytes'
exit 0

/* ------------------------------------------------------------------ */
session: procedure expose t2 cpt
  /* replies 0..3 of test2_haiku: the hold escalates at round 3 */
  use arg br, tenant, sid, question
  do n = 0 to 3
    a = .directory~new
    a['sessionId'] = sid
    a['reply'] = .stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x)
    if n = 0 then do; a['question'] = question; a['concepts'] = cpt; end
    r = br~dispatch('SLEEPERHOLD.HOLD.CHECK', a, tenant)
  end
  return

prepare: procedure expose ask
  use arg br, tenant, sid
  a = .directory~new
  a['sessionId'] = sid
  a['ask'] = ask
  a['provider'] = 'xai'
  return br~dispatch('SLEEPERHOLD.OPINION.PREPARE', a, tenant)

lineOf: procedure
  /* the first line of text that begins with head, or '' */
  use arg text, head
  do l over text~makeArray('0a'x)
    if l~pos(head) = 1 then return l
  end
  return ''

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

file: procedure
  use arg fn
  s = .stream~new(fn)
  t = s~charIn(1, s~chars)
  s~close
  return t

report: procedure
  use arg id, ok, detail = ''
  if ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanService.cls"
