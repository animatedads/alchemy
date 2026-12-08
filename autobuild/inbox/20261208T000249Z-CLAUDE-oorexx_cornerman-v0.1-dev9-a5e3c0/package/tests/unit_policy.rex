/* unit_policy.rex -- the corporate policy, residency and tenant-move
 * expectations P01-P06, A01-A05, R01-R04, U01-U04, Z01-Z08, T01-T07 in
 * tests/policy/expected.txt (sealed before the code, REQ-00008237).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_policy.rex WORKDIR HOLDPKG [BRIDGE]
 * Two nodes in one process: newyork1 (zone US) and london1 (zone UKEU),
 * joined by a local peer. The statement and transfer keys are made in the
 * scratch directory and deleted with it; they are test keys only.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
t2 = holdPkg || 'tests' || sep || 'test2_haiku' || sep
numeric digits 20
apiKey = 'xai-POLICYTESTKEY-0123456789-NOT-REAL'
storedText = 'Wicker basket provenance ledger'
UKEP = 'https://cornerman-sovereign.rasenfalcon.com/mcp'

/* ---- keys (test only) and policies ---- */
keys = work || 'keys'
address system "mkdir -p '"keys"'"
seed = .ShKeyVault~writeMasterFile(keys || sep || 'statement.key')
xfer = .ShKeyVault~writeMasterFile(keys || sep || 'transfer.key')
pub = .Ed25519~keypair(seed)['public']~lower
pdir = work || 'policies'
address system "mkdir -p '"pdir"'"
abcLines = .array~of('# ABC Holdings test policy', 'ID=abc', 'COMPANY=ABC Holdings Ltd', 'VERSION=3', 'DOMAINS=abc.example', -
  'PAYER=ABC Holdings Ltd pays for Cornerman and the LLM accounts using it', 'FORBID=CV JOB_SEARCH', 'SUMMARIES=REQUIRED', -
  'ZONE.PERSONAL=UKEU', 'ZONE.CUSTOMER=UKEU', 'PROTECTION=UK GDPR, EU GDPR', 'CUSTOMER_PREFIX=ABC-', -
  'RECIPIENTS=GB')   /* dev9: its members use the user channel (tests/doors readings) */
call writeLines pdir || sep || 'xyz.policy', .array~of('ID=xyz', 'COMPANY=XYZ plc', 'VERSION=1', 'DOMAINS=xyz.example', 'SUMMARIES=REQUIRED')
call writeLines pdir || sep || 'pqr.policy', .array~of('ID=pqr', 'COMPANY=PQR LLP', 'VERSION=1', 'DOMAINS=pqr.example', 'SUMMARIES=NONE')

/* ---- the US node, before ABC's policy exists ---- */
usCfg = config('us', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US')
ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', 'UKEU')
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 21, 0, 0)
us = .ShCornerman~new(usCfg, mailer, transport, clock)
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
peer = .TestPeer~new(uk, usCfg~ROOT)
us~peer = peer
uk~peer = .ShLocalPeer~new(us)

bobSid = signIn(us, mailer, 'bob@abc.example')
bob = us~signin~resolve(bobSid)
zedSid = signIn(us, mailer, 'zed@other.example')
zed = us~signin~resolve(zedSid)
us~vault~store(bob~TENANT, 'xai', apiKey, '1.00', '10.00')
us~vault~store(zed~TENANT, 'xai', apiKey || '-ZED', '1.00', '10.00')
r = us~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'TH1', 'name', storedText, 'status', 'open'), bobSid)
if \r~ok then say 'setup: slot.store' r~code r~detail
q = .stream~new(t2 || 'question.txt')~arrayIn~makeString('L', ' ')
cpt = .stream~new(t2 || 'concepts.src')~arrayIn~makeString('L', '0a'x)
r = us~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 'sb1', 'question', q, 'concepts', cpt, 'reply', reply(0)), bobSid)
do n = 1 to 3
  r = us~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 'sb1', 'reply', reply(n)), bobSid)
end
r = us~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'TZ', 'name', 'Zed own work', 'status', 'open'), zedSid)
address system "mkdir -p '"usCfg~SNAPSHOTS"'"
snapCode = us~snapshot(usCfg~SNAPSHOTS || sep || 'retained-1.tar.gz')
if snapCode <> 'OK' then say 'setup: snapshot' snapCode

/* ABC's policy arrives */
call writeLines pdir || sep || 'abc.policy', abcLines
us~reloadPolicies
uk~reloadPolicies

/* P01: a policy loads; a malformed line is refused with its line number */
good = .ShPolicy~new(abcLines)
bad = .ShPolicy~new(.array~of('ID=bad', 'COMPANY=Bad', 'this line has no equals sign', 'VERSION=1', 'DOMAINS=bad.example'))
bdir = work || 'badpolicies'
address system "mkdir -p '"bdir"'"
call writeLines bdir || sep || 'bad.policy', .array~of('ID=bad', 'COMPANY=Bad', 'VERSION=1', 'DOMAINS=bad.example', 'ZONE.PERSONAL=MARS')
book = .ShPolicyBook~new(bdir)
ok = good~error = '' & good~zones['PERSONAL'] = 'UKEU' & bad~error~pos('line 3') = 1 & book~policies~items = 0 & book~errors~items = 1
if ok then ok = book~errors[1]~pos('line 5') > 0
call report 'P01', ok, good~error '|' bad~error '|' book~errors~makeString('L', ';')

/* ---- the UKEU node: alice (abc), xavier (xyz), petra (pqr) ---- */
aliceSid = signIn(uk, mailer, 'alice@abc.example')
alice = uk~signin~resolve(aliceSid)
xavSid = signIn(uk, mailer, 'xavier@xyz.example')
petSid = signIn(uk, mailer, 'petra@pqr.example')
noneSid = signIn(uk, mailer, 'nina@nowhere.example')

/* P02, P03, P04 */
st = uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, aliceSid)
v = st~value
text = v['statement']
need = .array~of('ABC Holdings Ltd', 'pays for Cornerman', 'CV, JOB_SEARCH', 'chat summaries: REQUIRED', 'PERSONAL in UKEU', 'CUSTOMER in UKEU', 'UK GDPR, EU GDPR', 'UKEU data -> ' || UKEP)
missing = ''
do s over need
  if text~pos(s) = 0 then missing = missing '[' || s || ']'
end
do f over 'hold.check hold.reframe slot.store slot.search slot.recall opinion.prepare opinion.send opinion.status policy.statement policy.record'~makeArray(' ')
  if text~pos(' ' || f || ':') = 0 then missing = missing f
end
call report 'P02', st~ok & missing = '', st~code missing
call report 'P03', v['version'] = 3 & v['sha256'] = .SHA256~new(text)~digest~lower & v['publicKey'] = pub & .Ed25519~verify(text, v['signature'], pub) == .true, v['version'] v['publicKey']
tampered = text~overlay('X', text~pos('UKEU'))
call report 'P04', .Ed25519~verify(tampered, v['signature'], pub) \== .true
sn = uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, noneSid)
nt = sn~value['statement']
call report 'P05', sn~ok & nt~pos('no corporate policy applies') > 0 & .Ed25519~verify(nt, sn~value['signature'], pub) == .true, sn~code

/* P06: a node without the statement key fails closed */
nkCfg = config('nokey', 'role=MAIN epoch=1 main=london2', 'london2', 'UKEU')
call SysFileDelete nkCfg~SECRETS || sep || 'statement.key'
nk = .ShCornerman~new(nkCfg, mailer, transport, clock)
nkSid = signIn(nk, mailer, 'ann@abc.example')
r1 = nk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, nkSid)
r2 = nk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'anything'), nkSid)
call report 'P06', r1~code = 'NO_SIGNING_KEY' & r2~code = 'POLICY_UNAVAILABLE', r1~code r2~code

/* A01, R02, A02, A03, A04 */
a1 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basket'), aliceSid)
ok = a1~code = 'POLICY_NOTICE'
if ok then ok = a1~value['statement'] = text
call report 'A01', ok, a1~code
r2 = uk~dispatch('SLEEPERHOLD.POLICY.RECORD', args('chatId', 'c0', 'summary', 'early'), aliceSid)
call report 'R02', r2~code = 'POLICY_NOTICE' & uk~companyExport('abc')~items = 0, r2~code
a2 = uk~dispatch('SLEEPERHOLD.POLICY.ACKNOWLEDGE', args('sha256', v['sha256']), aliceSid)
call report 'A02', a2~code = 'UNKNOWN_OPERATION', a2~code
a3 = uk~acknowledgePolicy(copies('0', 64), aliceSid)
call report 'A03', a3~code = 'STALE', a3~code
a4 = uk~acknowledgePolicy(v['sha256'], aliceSid)
a4b = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basket'), aliceSid)
call report 'A04', a4~code = 'ACKNOWLEDGED' & a4b~ok, a4~code a4b~code a4b~detail

/* R01, R03, R04 */
x = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, xavSid)~value['sha256'], xavSid)
x = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, petSid)~value['sha256'], petSid)
r1 = uk~dispatch('SLEEPERHOLD.POLICY.RECORD', args('chatId', 'chat-17', 'summary', 'Discussed the quarterly supplier list.', 'provider', 'anthropic', 'model', 'claude-opus-5-5'), aliceSid)
rows = uk~companyExport('abc')
ok = r1~code = 'RECORDED' & rows~items = 1
if ok then ok = rows[1]['STATUS'] = 'TESTIMONY' & rows[1]['ACCOUNT'] = alice~ACCOUNT & rows[1]['CHAT'] = 'chat-17' & rows[1]['PROVIDER'] = 'anthropic' & rows[1]['MODEL'] = 'claude-opus-5-5' & rows[1]['AT'] <> ''
call report 'R01', ok, r1~code rows~items
r3 = uk~dispatch('SLEEPERHOLD.POLICY.RECORD', args('chatId', 'p1', 'summary', 'PQR chat'), petSid)
call report 'R03', r3~code = 'NOT_REQUIRED' & uk~companyExport('pqr')~items = 0, r3~code
r4 = uk~dispatch('SLEEPERHOLD.POLICY.RECORD', args('chatId', 'x1', 'summary', 'XYZ chat summary'), xavSid)
ra = uk~companyExport('abc')
ok = r4~code = 'RECORDED' & ra~items = 1 & uk~companyExport('xyz')~items = 1
if ok then ok = ra[1]['TEXT']~pos('XYZ') = 0
call report 'R04', ok, r4~code ra~items

/* U01, U02, U03, U04 */
u1 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'my profile', 'purpose', 'CV'), aliceSid)
ok = u1~code = 'PURPOSE_FORBIDDEN'
if ok then ok = u1~detail~pos('FORBID CV JOB_SEARCH') > 0 & u1~value['basis'] = 'DECLARED'
call report 'U01', ok, u1~code u1~detail
u2 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'help me write a cover letter for a job application'), aliceSid)
ok = u2~code = 'PURPOSE_FORBIDDEN'
if ok then ok = u2~value['basis'] = 'DETECTED'
call report 'U02', ok, u2~code
before = uk~events('POLICY_OVERRIDE')~items
ref = u1~value['callRef']
o1 = uk~overridePolicy(ref, aliceSid)
u3a = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'my profile', 'purpose', 'CV', 'overrideRef', ref), aliceSid)
u3b = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'my profile', 'purpose', 'CV', 'overrideRef', ref), aliceSid)
ev = uk~events('POLICY_OVERRIDE')
ok = o1~code = 'OVERRIDDEN' & u3a~ok & u3b~code = 'PURPOSE_FORBIDDEN' & ev~items = before + 1
if ok then do
  e = ev[ev~items]
  ok = e['COMPANY'] = 'abc' & e['ACCOUNT'] = alice~ACCOUNT & e['DETAIL']~pos('rule=FORBID CV') > 0 & e['OPERATION'] = 'sleeperhold.slot.search' & e['AT'] <> ''
end
u3c = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'my old profile', 'purpose', 'CV'), aliceSid)
ref2 = u3c~value['callRef']
clock~fixed = clock~fixed~addSeconds(901)
o2 = uk~overridePolicy(ref2, aliceSid)
call report 'U03', ok & o2~code = 'EXPIRED', o1~code u3a~code u3b~code ev~items o2~code
nEv = uk~events~items
u4 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'my profile', 'purpose', 'CV'), xavSid)
call report 'U04', u4~ok & uk~events~items = nEv, u4~code

/* A05: a new policy version needs a new acknowledgement */
abcLines[4] = 'VERSION=4'
call writeLines pdir || sep || 'abc.policy', abcLines
uk~reloadPolicies
us~reloadPolicies
a5 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basket'), aliceSid)
v4 = uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, aliceSid)~value
a5b = uk~acknowledgePolicy(v4['sha256'], aliceSid)
call report 'A05', a5~code = 'POLICY_NOTICE' & v4['version'] = 4 & a5b~code = 'ACKNOWLEDGED', a5~code v4['version']

/* Z02, Z03: the detectors */
d = .ShDetect~scan('Patient dave@client.example, PA1 2BE, NI AB 12 34 56 C, tel 07700 900123, account ABC-55120.', good)
ok = d~VERDICT = 'FOUND' & d~CATEGORIES~makeString('L', ',') = 'CUSTOMER,PERSONAL'
do nm over .array~of('EMAIL', 'POSTCODE', 'NINO', 'PHONE_UK', 'CUSTOMER')
  if \d~NAMES~hasIndex(nm) then ok = .false
end
clean = .ShDetect~scan('The basket weave uses willow from 2019 and 2 dozen rods.', good)
call report 'Z02', ok & clean~VERDICT = 'CLEAR', d~VERDICT d~CATEGORIES~makeString('L', ',') clean~VERDICT
blob = copies('QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVo', 3)
d3 = .ShDetect~scan('attachment' blob, good)
n3 = uk~events('SOVEREIGN_DATA')~items
z3 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'attachment' blob), aliceSid, 'anthropic/us')
e3 = uk~events('SOVEREIGN_DATA')
ok = d3~VERDICT = 'CANNOT_TELL' & e3~items = n3 + 1
if ok then ok = e3[e3~items]['DETAIL']~pos('basis=CANNOT_TELL') > 0
call report 'Z03', ok, d3~VERDICT e3~items

/* Z04, Z05, Z06 at the UKEU node */
n4 = uk~events('SOVEREIGN_DATA')~items
z4 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'write to dave@client.example at PA1 2BE'), aliceSid, 'anthropic/us')
e4 = uk~events('SOVEREIGN_DATA')
ok = z4~ok & e4~items = n4 + 1
if ok then do
  det = e4[e4~items]['DETAIL']
  ok = det~pos('categories=PERSONAL') > 0 & det~pos('basis=DETECTED') > 0 & det~pos('hops=CALLER anthropic/us') > 0 & det~pos('NODE') = 0
end
call report 'Z04', ok, z4~code e4~items
z5 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'willow basket weave'), aliceSid, 'anthropic/us')
call report 'Z05', z5~ok & uk~events('SOVEREIGN_DATA')~items = n4 + 1, z5~code
z6 = uk~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'ring 07700 900123'), aliceSid)
e6 = uk~events('SOVEREIGN_DATA')
ok = z6~ok & e6~items = n4 + 2
if ok then ok = e6[e6~items]['DETAIL']~pos('hops=CALLER unknown/unknown') > 0
call report 'Z06', ok, z6~code e6~items

/* T01, T02: an export inspected by hand, then one tampered */
xf = work || 'manual' || sep || 'bob.tar.gz'
c1 = us~exportTenant(bob~TENANT, xf)
xs = work || 'manual' || sep || 'x'
address system "mkdir -p '"xs"' && tar -xzf '"xf"' -C '"xs"'"
files = .ShCornerman~filesUnder(xs)
ok = c1 = 'OK' & .ShCornerman~verifyDir(xs) = 'OK' & files~index('account.sqlite') \== .nil & files~index('vault_transfer.sqlite') \== .nil
others = ''
do rel over files
  if wordpos(rel, 'MANIFEST account.sqlite vault_transfer.sqlite') > 0 then iterate
  if rel~left(('tenants' || sep || bob~TENANT || sep)~length) <> 'tenants' || sep || bob~TENANT || sep then others = others rel
end
if others <> '' then ok = .false
if ok then ok = grepDir(xs, zed~TENANT) = 0 & grepDir(xs, apiKey) = 0
if ok then do
  tv = .ShKeyVault~new(xs || sep || 'vault_transfer.sqlite', xfer)
  k = tv~reveal(bob~TENANT, 'xai')
  tv~close
  ok = k = apiKey
  wrong = .ShKeyVault~new(xs || sep || 'vault_transfer.sqlite', .ShKeyVault~masterFromFile(usCfg~SECRETS || sep || 'vault.key'))
  ok = ok & wrong~verifyAll~BAD > 0
  wrong~close
end
call report 'T01', ok, c1 'others:' others
acct = xs || sep || 'account.sqlite'
call appendText xs || sep || 'tenants' || sep || bob~TENANT || sep || 'slots.sqlite', 'X'
tf = work || 'manual' || sep || 'bob-tampered.tar.gz'
address system 'tar -czf "'tf'" -C "'xs'" .'
c2 = uk~importTenant(tf)
call report 'T02', c2 = 'BAD_MANIFEST' & .File~new(usCfg~ROOT || sep || 'tenants' || sep || bob~TENANT)~isDirectory & \.File~new(ukCfg~ROOT || sep || 'tenants' || sep || bob~TENANT)~exists & uk~signin~resolve(bobSid) == .nil, c2
address system 'rm -rf "'work'manual"'

/* Z01, Z07, T03-T07: bob's first call at the US node after ABC's policy */
nUk = uk~events('SOVEREIGN_DATA')~items
nUs = us~events~items
z1 = us~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'call Mrs Ferguson on 07700 900123 about the basket'), bobSid, 'anthropic/us')
ok = z1~code = 'REFER'
if ok then ok = z1~value['endpoint'] = UKEP & z1~value['zone'] = 'UKEU'
call report 'Z01', ok, z1~code z1~detail
e7 = uk~events('SOVEREIGN_DATA')
ok = e7~items = nUk + 1 & us~events~items = nUs
if ok then do
  det = e7[e7~items]['DETAIL']
  ok = det~pos('CALLER anthropic/us') > 0 & det~pos('NODE newyork1/US') > 0 & e7[e7~items]['ACCOUNT'] = bob~ACCOUNT
end
call report 'Z07', ok, e7~items us~events~items

ok = z1~value['moved'] = 'MOVED' & peer~result = 'OK' & peer~sourcePresent & uk~lastImportDetail~pos('drill PASS') = 1 & uk~lastImportDetail~pos('replayed 1 session') > 0 & uk~lastImportDetail~pos('1 keys open') > 0
call report 'T03', ok, z1~value['moved'] peer~result peer~sourcePresent uk~lastImportDetail

/* T04, T05 */
usLog = .stream~new(usCfg~LOGS || sep || 'cornerman.log')~arrayIn~makeString('L', '0a'x)
snapAfter = work || 'snapcheck'
address system "mkdir -p '"snapAfter"' && tar -xzf '"usCfg~SNAPSHOTS || sep || "retained-1.tar.gz' -C '"snapAfter"'"
ok = \.File~new(usCfg~ROOT || sep || 'tenants' || sep || bob~TENANT)~exists & us~vault~providers(bob~TENANT)~items = 0 & us~signin~accountOf(bob~TENANT) == .nil
ok = ok & \.File~new(usCfg~LOGS || sep || 'tenants' || sep || bob~TENANT)~exists
ok = ok & usLog~pos('purge tenant') > 0 & usLog~pos('snapshots rebuilt 1 of 1') > 0
ok = ok & .ShCornerman~verifyDir(snapAfter) = 'OK' & \.File~new(snapAfter || sep || 'tenants' || sep || bob~TENANT)~exists & .File~new(snapAfter || sep || 'tenants' || sep || zed~TENANT)~isDirectory
ok = ok & us~vault~reveal(zed~TENANT, 'xai') = apiKey || '-ZED' & us~signin~resolve(zedSid) \== .nil
call report 'T04', ok, usLog~substr(max(1, usLog~pos('purge tenant')), 160)
hits = ''
do needle over .array~of(bob~TENANT, 'bob@abc.example', storedText)
  do d over .array~of(usCfg~ROOT, snapAfter, usCfg~SNAPSHOTS)
    if grepDir(d, needle) > 0 then hits = hits '[' || needle 'in' filespec('name', d) || ']'
  end
end
call report 'T05', hits = '', hits
address system 'rm -rf "'snapAfter'"'

/* T06 */
nMail = mailer~sent~items
t6 = us~signinRequest('carol@abc.example')
t6b = us~signinRequest('zoe@other.example')
call report 'T06', t6~code = 'REFER' & t6~value['endpoint'] = UKEP & mailer~sent~items = nMail + 1 & t6b~code = 'SENT', t6~code t6b~code

/* T07 */
ba = uk~signin~resolve(bobSid)
ok = ba \== .nil
if ok then ok = ba~TENANT = bob~TENANT & uk~vault~reveal(bob~TENANT, 'xai') = apiKey
if ok then do
  rr = uk~broker~dispatch('SLEEPERHOLD.SLOT.RECALL', args('themeId', 'TH1'), bob~TENANT)
  ok = rr~ok
  if ok then ok = asText(rr~value)~pos(storedText) > 0
end
call report 'T07', ok, ba \== .nil

/* Z08: no event or log line holds matched text */
leaks = ''
do needle over .array~of('dave@client.example', 'PA1 2BE', 'AB 12 34 56 C', '07700 900123', 'ABC-55120', 'Ferguson')
  do e over uk~events~union(us~events)
    if e['DETAIL']~pos(needle) > 0 then leaks = leaks '[event' needle || ']'
  end
  do d over .array~of(usCfg~LOGS, ukCfg~LOGS)
    if grepDir(d, needle) > 0 then leaks = leaks '[log' needle 'in' d || ']'
  end
end
call report 'Z08', leaks = '', leaks

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
config:
  use arg name, roleLine, nodeName, zoneName
  base = work || name
  c = .directory~new
  c~ROOT = base || sep || 'state'
  c~SECRETS = base || sep || 'secrets'
  c~LOGS = base || sep || 'logs'
  c~ROLEFILE = base || sep || 'role'
  c~SNAPSHOTS = base || sep || 'snapshots'
  c~POLICIES = pdir
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdPkg
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  address system "mkdir -p '"base"'"
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  /* dev9: the zone file this node's operator would sign (tests/TestZones.cls) */
  zk = .CmTestZones~write(c~SECRETS, c~NODE, c~ZONE)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"c~SECRETS"/'"
  return c

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

reply:
  use arg rn
  return .stream~new(t2 || 'reply_' || rn || '.txt')~arrayIn~makeString('L', '0a'x)

grepDir: procedure
  /* how many files under dir hold the text (binary files included) */
  use arg dir, needle
  if \.File~new(dir)~exists then return 0
  tmp = dir || '.needle'
  call writeLines tmp, .array~of(needle)
  address system 'grep -r -l -a -F -f "'tmp'" "'dir'" > "'tmp'.out" 2>/dev/null'
  n = .stream~new(tmp || '.out')~arrayIn~items
  call SysFileDelete tmp
  call SysFileDelete tmp || '.out'
  return n

asText: procedure
  use arg v
  if v == .nil then return ''
  if v~isA(.string) then return v
  t = ''
  if v~isA(.collection) then do i over v~allIndexes
    t = t asText(v[i])
  end
  return t

appendText: procedure
  use arg f, text
  s = .stream~new(f)
  s~open('write append')
  s~charOut(text)
  s~close
  return

writeLines: procedure
  use arg f, lines
  s = .stream~new(f)
  s~open('write replace')
  do l over lines
    s~lineOut(l)
  end
  s~close
  return

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::class TestPeer
/* the local peer, recording what T03 needs: at the moment the zone node
   answered, was the tenant still at the source?                         */
::attribute result
::attribute sourcePresent
::method init
  expose target sourceRoot
  use strict arg target, sourceRoot
  self~result = ''
  self~sourcePresent = .false
::method importTenant
  expose target sourceRoot
  use strict arg file
  parse value filespec('name', file) with tenant '.tar.gz'
  self~result = target~importTenant(file)
  self~sourcePresent = .File~new(sourceRoot || .File~separator || 'tenants' || .File~separator || tenant)~isDirectory
  return self~result
::method event
  expose target
  use strict arg ev
  return target~receiveEvent(ev)

::requires "CornermanService.cls"
::requires "TestZones.cls"
