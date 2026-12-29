/* unit_opinion.rex -- second opinion and key vault, against the sealed
 * expectations in tests/opinion/expected.txt (REQ-00008207).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_opinion.rex WORKDIR HOLDPKG [BRIDGE]
 *   HOLDPKG: packages/oorexx_slam_sleeperhold_v0.3 (session replies, seeds)
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
t2 = holdPkg || 'tests' || sep || 'test2_haiku' || sep
fx = here || 'tests' || sep || 'opinion' || sep || 'fixtures' || sep
numeric digits 20

vaultFile = work || 'vault.sqlite'
call SysFileDelete vaultFile
vault = .ShKeyVault~new(vaultFile, .ShKeyVault~newMasterHex)
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
transport = .ShRecordedTransport~new
broker = .ShServiceBroker~new(work || 'store', holdPkg, here, vault, transport, clock, bridge)
results = .array~new      /* every broker result, for V05 */
ta = 'TENANT-A'
xaiKey = 'xai-TESTKEY-0123456789abcdef-NOT-REAL'
antKey = 'ant-TESTKEY-fedcba9876543210-NOT-REAL'

/* ---- vault ---- */
vault~store(ta, 'xai', xaiKey, '1.00', '10.00')
vault~store(ta, 'anthropic', antKey, '1.00', '10.00')
call report 'V01', vault~reveal(ta, 'xai') == xaiKey, 'round trip'
s = .stream~new(vaultFile); s~open('read'); bytes = s~charIn(1, s~chars); s~close
call report 'V02', bytes~pos(xaiKey) = 0 & bytes~pos(antKey) = 0, 'key text found in the vault file'
db = .RexxSqlSqliteSession~open(vaultFile)
r = db~executeBound("SELECT cipher FROM vault_key WHERE tenant = ? AND provider = 'xai'", .array~of(.array~of('TEXT', ta)))
c = r~rows[1]['CIPHER']
flipped = translate(c~left(1), '10fedcba98765432', '0123456789abcdef') || c~substr(2)
rr = db~executeBound("UPDATE vault_key SET cipher = ? WHERE tenant = ? AND provider = 'xai'", .array~of(.array~of('TEXT', flipped), .array~of('TEXT', ta)))
db~close
call report 'V03', vault~reveal(ta, 'xai') == .nil, 'a tampered key was decrypted'
vault~store(ta, 'xai', xaiKey, '1.00', '10.00')
call report 'V04', vault~reveal('TENANT-B', 'xai') == .nil, 'tenant B read tenant A''s key'

/* ---- sessions: s0 after reply_0; s3 after replies 0..3 ---- */
q = .stream~new(t2 || 'question.txt')~arrayIn~makeString('L', ' ')
cpt = .stream~new(t2 || 'concepts.src')~arrayIn~makeString('L', '0a'x)
call keep broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's0', 'question', q, 'concepts', cpt, 'reply', reply(0)), ta)
call keep broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'question', q, 'concepts', cpt, 'reply', reply(0)), ta)
do n = 1 to 3
  call keep broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'reply', reply(n)), ta)
end
ask = 'Does S add anything beyond A''s verdict, and which reading of the 90% accuracy should the answer use?'

/* ---- gate ---- */
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's0', 'ask', ask, 'callerFamily', 'anthropic'), ta))
call report 'G01', \r~ok & r~code = 'GATE_NOT_MET', r~code r~detail
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'callerFamily', 'anthropic'), ta))
call report 'G02', r~ok & r~value['status'] = 'PENDING_CONFIRMATION', r~code r~detail
quote1 = r
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 'nosuch', 'ask', ask), ta))
call report 'G03', \r~ok & r~code = 'NOT_FOUND', r~code

/* ---- packet ---- */
pkt = ''
if quote1~ok then pkt = quote1~value['packet']
call report 'P01', pkt~pos('S adds nothing beyond A') > 0, 'premise missing'
call report 'P02', pkt~pos('[C') > 0 & (pkt~pos('VERIFIED:') > 0 | pkt~pos('ASSUMED:') > 0 | pkt~pos('CALCULATED:') > 0), 'no ledger claims with status'
call report 'P03', pkt~pos('F1:') > 0 & pkt~pos('F2:') > 0 & pkt~pos('gov.uk') > 0 & pkt~pos('Words_of_estimative_probability') > 0, 'fact slots or references missing'
call report 'P04', pkt~pos('Question:') > 0 & pkt~pos(ask) > 0, 'question or clarification missing'
call report 'P05', pkt~pos('AGREE, DISAGREE or CANNOT TELL') > 0, 'reply specification missing'
call report 'P06', pkt~length < 6220, 'packet is' pkt~length 'bytes'
ok = 0
if quote1~ok then ok = quote1~value['packetSha256']~length = 64 & quote1~value['packetSha256'] == .SHA256~new(pkt)~digest~lower & quote1~value['provider'] <> '' & quote1~value['model'] <> '' & datatype(quote1~value['estimatedCostUsd'], 'N')
call report 'P07', ok, 'quote fields'

/* ---- provider choice and caps ---- */
call report 'C01', quote1~ok & quote1~value['provider'] = 'xai', 'chose' quote1~value['provider']
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'deepseek'), ta))
call report 'C02', \r~ok & r~code = 'NO_KEY', r~code
vault~setCaps(ta, 'xai', '0.001', '10.00')
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), ta))
call report 'C03', \r~ok & r~code = 'OVER_CAP', r~code r~detail
vault~setCaps(ta, 'xai', '1.00', '10.00')

/* ---- confirmation ---- */
q1 = quote1~value['quoteId']
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q1), ta))
call report 'K01', \r~ok & r~code = 'NOT_CONFIRMED', r~code
r = keep(broker~confirm(q1, 'TENANT-B', 'someone-else'))
call report 'K02', \r~ok & r~code = 'NOT_FOUND', r~code
r = keep(broker~confirm(q1, ta, 'user-a@example.test'))
st = keep(broker~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q1), ta))
call report 'K03', r~ok & st~value['status'] = 'CONFIRMED' & st~value['confirmedBy'] = 'user-a@example.test' & st~value['confirmedAt'] <> '', st~value['status']

/* ---- send and bill ---- */
facts0 = factCount(broker, ta)
transport~queue(file(fx || 'xai_responses.json'))
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q1), ta))
call report 'B01', r~ok & r~value['costUsd'] = 0.0048, r~code r~detail r~value~string
sent1 = r
sessionDir = work || 'store' || sep || ta || sep || 'sessions' || sep || 's3' || sep
op = ''
if .File~new(sessionDir || 'opinion_1.txt')~exists then op = .stream~new(sessionDir || 'opinion_1.txt')~arrayIn[1]
call report 'R01', op~pos('SECOND OPINION') = 1 & op~pos('xai') > 0 & op~pos('grok-4.7') > 0, 'opinion_1.txt:' op
refs = ''
if sent1~ok then refs = sent1~value['references']~makeString('L', ' ')
call report 'R02', refs = 'https://www.gov.uk/government/publications/explaining-uncertainty-in-uk-intelligence-assessment https://example.org/fixture-source', 'references:' refs
call report 'R03', factCount(broker, ta) = facts0, 'fact slots changed'
st = keep(broker~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q1), ta))
v = st~value
ok = v['provider'] = 'xai' & v['model'] = 'grok-4.7' & v['tokensIn'] = 1200 & v['tokensOut'] = 400 & v['costUsd'] = 0.0048 & v['packetSha256']~length = 64 & v['replySha256']~length = 64 & v['confirmedBy'] <> '' & v['confirmedAt'] <> ''
call report 'B07', ok, 'billing record incomplete'
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q1), ta))
call report 'B08', \r~ok & r~code = 'ALREADY_SENT', r~code

call report 'B02', sendWith('xai', '', fx || 'xai_chat_usage.json') = 0.0048, 'chat usage shape'
vault~store(ta, 'deepseek', 'ds-TESTKEY-NOT-REAL', '1.00', '10.00')
vault~store(ta, 'openai', 'oai-TESTKEY-NOT-REAL', '1.00', '10.00')
call report 'B03', sendWith('deepseek', 'deepseek-v4-pro', fx || 'deepseek.json') = 0.00165, 'off-peak'
clock~fixed = .DateTime~new(2026, 12, 7, 2, 0, 0)
b4 = sendWith('deepseek', 'deepseek-v4-pro', fx || 'deepseek.json')
call report 'B04', b4 = 0.0033, 'peak:' b4
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
call report 'B05', sendWith('anthropic', 'claude-opus-5-5', fx || 'anthropic.json') = 0.014, 'anthropic'
call report 'B06', sendWith('openai', 'gpt-6.2-sol', fx || 'openai.json') = 0.007, 'openai'

/* ---- stale and expired ---- */
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), ta))
qs = r~value['quoteId']
call keep broker~confirm(qs, ta, 'user-a@example.test')
call keep broker~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'reply', reply(4)), ta)
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', qs), ta))
call report 'K04', \r~ok & r~code = 'STALE', r~code
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), ta))
qe = r~value['quoteId']
call keep broker~confirm(qe, ta, 'user-a@example.test')
clock~fixed = clock~fixed~addMinutes(16)
r = keep(broker~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', qe), ta))
call report 'K05', \r~ok & r~code = 'EXPIRED', r~code

/* ---- no key text in any result ---- */
leak = 0
do res over results
  t = res~code res~detail
  if res~value \== .nil then t = t .json~toJSON(res~value)
  if t~pos(xaiKey) > 0 | t~pos(antKey) > 0 | t~pos('TESTKEY') > 0 then leak = leak + 1
end
call report 'V05', leak = 0, leak 'result(s) carried key text'
vault~close
exit 0

/* prepare, confirm and send a quote with a recorded response; answers the cost */
sendWith:
  use arg prov, mdl, fixture
  sa = args('sessionId', 's3', 'ask', ask, 'provider', prov)
  if mdl <> '' then sa['model'] = mdl
  pr = keep(broker~dispatch('SLEEPERHOLD.OPINION.PREPARE', sa, ta))
  if \pr~ok then return 'prepare' pr~code pr~detail
  call keep broker~confirm(pr~value['quoteId'], ta, 'user-a@example.test')
  transport~queue(file(fixture))
  sr = keep(broker~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', pr~value['quoteId']), ta))
  if \sr~ok then return 'send' sr~code sr~detail
  return sr~value['costUsd']

keep:
  use arg kr
  results~append(kr)
  return kr

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

reply:
  use arg rn
  return .stream~new(t2 || 'reply_' || rn || '.txt')~arrayIn~makeString('L', '0a'x)

file: procedure
  use arg fn
  return .stream~new(fn)~charIn(1, .stream~new(fn)~chars)

factCount: procedure
  use arg b, tenant
  r = b~dispatch('SLEEPERHOLD.SLOT.RECALL', args2('slot', 'F1'), tenant)
  /* count slots through a fresh store open: the registry's in-memory table after readAll */
  st = .ShSlots~new(b~storeDir || tenant || .File~separator || 'slots.sqlite', '', .false)
  n = st~registry~facts~items
  st~close
  return n

args2: procedure
  d = .directory~new
  d[arg(1)] = arg(2)
  return d

::requires "SleeperHoldOpinion.cls"
