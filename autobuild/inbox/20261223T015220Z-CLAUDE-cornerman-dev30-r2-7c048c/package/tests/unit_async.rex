/* unit_async.rex -- dev22, outside calls in two halves and identifiers from the request, against the sealed
 * expectations AS01-AS11 in tests/async/expected.txt (REQ-00011261).  AS12 is run_tests.sh's own.
 * Architecture: Tom Dyer (REQ-00011259 A and B, approved 13 Dec 2026 11:22).  Code: Claude (Opus 5.5), Cornerman chat.
 * Keys here are scratch test values only.
 * Usage: rexx tests/with_crypto.rex tests/unit_async.rex WORKDIR HOLDPKG BRIDGE
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
t2 = holdDir'tests'sep'test2_haiku'sep
fx = here'tests'sep'opinion'sep'fixtures'sep
numeric digits 20

clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
vault = .ShKeyVault~new(work'vault.key', .ShKeyVault~newMasterHex)
address system 'mkdir -p "'work'logs"'
transport = .ShRecordedTransport~new
b = .ShCornermanBroker~new(work'store/', holdDir, here, vault, transport, clock, bridge, work'logs')
testKey = 'xai-TESTKEY-0123456789abcdef-NOT-REAL'
do t over .array~of('TENANT-A', 'TENANT-C', 'TENANT-D', 'TENANT-E')
  vault~store(t, 'xai', testKey, '1.00', '10.00')
end
ta = 'TENANT-A'
q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
ask = 'Does S add anything beyond A''s verdict, and which reading of the 90% accuracy should the answer use?'
answer = file(fx'xai_responses.json')

/* ---- AS01: sync, as dev21 ---- */
y1 = quoteFor(b, ta, 'y1')
transport~queue(answer)
s1 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', y1), ta)
lastAfterSync = transport~last
call report 'AS01.sync', s1~ok & s1~code = 'SENT', s1~code   /* folded into AS01 below */

/* ---- AS02-AS04: async dispatch ---- */
b~opinionMode = 'ASYNC'
z1 = quoteFor(b, ta, 'z1')
d1 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', z1), ta)
v = .directory~new
if d1~ok then v = d1~value
canon = flat(v)
ok = d1~ok & d1~code = 'DISPATCHED' & v['quoteId'] == z1 & v['provider'] == 'xai' & v['model'] \== .nil & v['url'] \== .nil & v['body'] \== .nil
if ok then ok = v['requestSha256'] == .SHA256~new(v['body'])~digest~lower
ok = ok & \v~hasIndex('headers') & canon~pos(testKey) = 0 & canon~pos('TESTKEY') = 0 & canon~lower~pos('authorization') = 0
call report 'AS02', ok, d1~code '| keys:' v~allIndexes~sort~makeString('L', ',')
st = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', z1), ta)~value
ok = st['status'] == 'DISPATCHED' & st['dispatchedAt'] \== '' & st['costUsd'] == '' & st['tokensIn'] == '' & st['storedAs'] == ''
ok = ok & \.File~new(sessionFolder(work, ta, 'z1')'opinion_1.txt')~exists & transport~last == lastAfterSync
call report 'AS03', ok, st['status'] st['dispatchedAt'] '| cost' st['costUsd'] '| transport untouched' (transport~last == lastAfterSync)
d2 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', z1), ta)
call report 'AS04', \d2~ok & d2~code = 'ALREADY_DISPATCHED', d2~code

/* ---- AS05: an expired quote, async ---- */
z5 = quoteFor(b, ta, 'z5')
clock~fixed = .DateTime~new(2026, 12, 5, 18, 16, 0)
d5 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', z5), ta)
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
call report 'AS05', \d5~ok & d5~code = 'EXPIRED', d5~code

/* ---- AS06 and AS01: receive records what sync records ---- */
r1 = b~receive(z1, ta, v['requestSha256'], 200, answer)
ok = r1~ok & r1~code = 'SENT'
same = 0
if ok & s1~ok then do
  a = s1~value; c = r1~value
  same = a['text'] == c['text'] & a['tokensIn'] = c['tokensIn'] & a['tokensOut'] = c['tokensOut'] & a['tokensCached'] = c['tokensCached'] -
       & a['costUsd'] = c['costUsd'] & a['asOf'] == c['asOf'] & a['volatileFigures'] = c['volatileFigures'] & a['unsourcedFigures'] = c['unsourcedFigures']
  fs = bodyOf(sessionFolder(work, ta, 'y1')'opinion_1.txt')
  fa = bodyOf(sessionFolder(work, ta, 'z1')'opinion_1.txt')
  same = same & fs == fa & fs \== ''
end
st = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', z1), ta)~value
call report 'AS06', ok & same & st['status'] == 'SENT', r1~code '| same as sync' same '|' st['status']
call report 'AS01', s1~ok & s1~code = 'SENT' & same, s1~code '| same as async' same

/* ---- AS07: receive refuses ---- */
z7 = quoteFor(b, ta, 'z7')
d7 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', z7), ta)
m7 = b~receive(z7, ta, copies('ab', 32), 200, answer)
s7 = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', z7), ta)~value['status']
c7 = quoteFor(b, ta, 'c7')                        /* confirmed, never dispatched */
n7 = b~receive(c7, ta, v['requestSha256'], 200, answer)
a7 = b~receive(z1, ta, v['requestSha256'], 200, answer)
f7 = .File~new(sessionFolder(work, ta, 'z7')'opinion_1.txt')~exists | .File~new(sessionFolder(work, ta, 'c7')'opinion_1.txt')~exists | .File~new(sessionFolder(work, ta, 'z1')'opinion_2.txt')~exists
ok = m7~code = 'MISMATCH' & s7 == 'DISPATCHED' & n7~code = 'NOT_DISPATCHED' & a7~code = 'ALREADY_SENT' & \f7
call report 'AS07', ok, m7~code s7 '|' n7~code '|' a7~code '| files' f7

/* ---- AS08: a provider error after dispatch ---- */
z8 = quoteFor(b, ta, 'z8')
d8 = b~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', z8), ta)
e8 = b~receive(z8, ta, d8~value['requestSha256'], 500, '{"error":"overloaded"}')
st8 = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', z8), ta)~value
call report 'AS08', \e8~ok & e8~code = 'PROVIDER_ERROR' & st8['status'] == 'FAILED' & st8['costUsd'] == '', e8~code st8['status'] st8['costUsd']

/* ---- AS09: receive is not a tool ---- */
u1 = b~dispatch('SLEEPERHOLD.OPINION.RECEIVE', args('quoteId', z8, 'requestSha', d8~value['requestSha256'], 'status', '200', 'body', answer), ta)
cfg = config('svc', 'ed209m', 'UK')
mailer = .ShRecordedMailer~new
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, clock)
sid = signIn(svc, mailer, 'ann@example.test')
u2 = svc~dispatch('SLEEPERHOLD.OPINION.RECEIVE', args('quoteId', z8), sid)
names = ''
do t over .ShCornermanBroker~tools; names = names t[1]; end
st8b = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', z8), ta)~value['status']
call report 'AS09', u1~code = 'UNKNOWN_OPERATION' & u2~code = 'UNKNOWN_OPERATION' & names~lower~pos('receive') = 0 & st8b == 'FAILED', u1~code '|' u2~code '|' st8b

/* ---- AS10: identifiers ---- */
b~opinionMode = 'SYNC'
i1 = quoteFor(b, 'TENANT-C', 'i1')
i2 = quoteFor(b, 'TENANT-C', 'i2')
ok = i1 \== i2 & isQ(i1) & isQ(i2)
key5a = copies('5a', 32)
b~idSource = .ShRequestIds~new(key5a, 'CORNERMAN/r12')
j1 = quoteFor(b, 'TENANT-C', 'j1')
b~idSource = .ShRequestIds~new(key5a, 'CORNERMAN/r12')       /* replay: a fresh source, the same request */
j2 = quoteFor(b, 'TENANT-D', 'j2')
b~idSource = .ShRequestIds~new(key5a, 'CORNERMAN/r13')
j3 = quoteFor(b, 'TENANT-E', 'j3')
b~idSource = .ShRequestIds~new(copies('5b', 32), 'CORNERMAN/r12')
j4 = quoteFor(b, 'TENANT-E', 'j4')
b~idSource = .nil
/* expected values computed independently (Python hmac, SHA-512) before the code was written */
ok = ok & j1 == 'Q4001288b4a6b8f4f' & j2 == j1 & j3 == 'Q57ffc0eba5750383' & j4 == 'Q7884635173c6fa4b'
call report 'AS10', ok, i1 i2 '|' j1 j2 j3 j4

/* ---- AS11: an earlier version's quote table ---- */
old = work'store/TENANT-OLD/'
address system 'mkdir -p "'old'"'
s = .RexxSqlSqliteSession~open(old'service.sqlite')
x = s~execute("CREATE TABLE quote (id TEXT PRIMARY KEY, session TEXT, provider TEXT, model TEXT, ask TEXT, caller_family TEXT, max_out TEXT, packet TEXT, packet_sha TEXT, estimate TEXT, status TEXT, created_us TEXT, created TEXT, confirmed_by TEXT, confirmed_at TEXT, sent_at TEXT, tokens_in TEXT, tokens_cached TEXT, tokens_out TEXT, cost TEXT, reply_sha TEXT, reply_file TEXT)")
x = s~execute("INSERT INTO quote (id, session, provider, status, created) VALUES ('QOLD0000000000001', 'old1', 'xai', 'SENT', '2026-12-01T10:00:00Z')")
s~close
o = b~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', 'QOLD0000000000001'), 'TENANT-OLD')
s = .RexxSqlSqliteSession~open(old'service.sqlite')
x = s~execute("SELECT dispatched_at, request_sha FROM quote WHERE id = 'QOLD0000000000001'")
s~close
ok = o~ok & o~value['status'] == 'SENT' & x~status \= 'ERROR' & o~value~hasIndex('dispatchedAt')
call report 'AS11', ok, o~code x~status
exit 0

/* ------------------------------------------------------------------ */
quoteFor: procedure expose t2 cpt q ask
  /* a stuck session from test2_haiku, a quote for it, confirmed by the user: answers the quote ID */
  use arg br, tenant, sid
  do n = 0 to 3
    a = .directory~new
    a['sessionId'] = sid
    a['reply'] = .stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x)
    if n = 0 then do; a['question'] = q; a['concepts'] = cpt; end
    r = br~dispatch('SLEEPERHOLD.HOLD.CHECK', a, tenant)
  end
  a = .directory~new
  a['sessionId'] = sid; a['ask'] = ask; a['provider'] = 'xai'
  p = br~dispatch('SLEEPERHOLD.OPINION.PREPARE', a, tenant)
  if \p~ok then return 'PREPARE-' || p~code
  c = br~confirm(p~value['quoteId'], tenant, 'user@example.test')
  return p~value['quoteId']

isQ: procedure
  use arg id
  return id~length = 17 & id~left(1) == 'Q' & verify(id~substr(2), '0123456789abcdef') = 0

flat: procedure
  /* every index and value of a directory, as one string */
  use arg d
  out = ''
  do k over d~allIndexes
    out = out k'='d[k]~string';'
  end
  return out

sessionFolder: procedure
  use arg work, tenant, sid
  return work'store/'tenant'/sessions/'sid'/'

bodyOf: procedure
  /* a stored opinion without its first line (which names the quote) */
  use arg fn
  if \.File~new(fn)~exists then return ''
  t = file(fn)
  parse var t . '0a'x rest
  return rest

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

putText: procedure
  use arg fn, text
  s = .stream~new(fn)
  s~open('write replace')
  s~charOut(text)
  s~close
  return

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

config: procedure expose work holdDir here bridge
  use arg name, nodeName, zoneName
  d = work || name
  c = .directory~new
  c~ROOT = d'/state'
  c~SECRETS = d'/secrets'
  c~LOGS = d'/logs'
  c~ROLEFILE = d'/role'
  c~SNAPSHOTS = d'/snapshots'
  c~POLICIES = d'/policies'
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main='nodeName || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  x = .CmTestZones~write(c~SECRETS, nodeName, zoneName, .array~new)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  return c

report: procedure
  use arg id, ok, detail = ''
  if id~pos('.') > 0 then return             /* an intermediate note, not an expectation line */
  if ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanService.cls"
::requires "TestZones.cls"
