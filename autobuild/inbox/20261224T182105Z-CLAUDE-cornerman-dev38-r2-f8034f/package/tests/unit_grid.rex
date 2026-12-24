/* unit_grid.rex -- the grid contracts C1-C7 and C9-C12, against the sealed
 * expectations G01-G19 in tests/signin/expected.txt (REQ-00008221).
 * Architecture: Tom Dyer; contracts from the grid lane's brief.
 * Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_grid.rex WORKDIR HOLDPKG [BRIDGE]
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPath bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPath, 1) \= sep then holdPath = holdPath || sep
t2 = holdPath || 'tests' || sep || 'test2_haiku' || sep
fx = here || 'tests' || sep || 'opinion' || sep || 'fixtures' || sep
numeric digits 20
apiKey = 'xai-GRIDTESTKEY-0123456789-NOT-REAL'

/* ---- a MAIN service at epoch 3 on newyork1 ---- */
cfg = config('a', 'role=MAIN epoch=3 main=newyork1')
.ShCornerman~provisionSecrets(cfg~SECRETS)
zk = .CmTestZones~write(cfg~SECRETS, cfg~NODE, 'US', .CmTestZones~placed('xai'))   /* dev9: the node's zone file (tests/TestZones.cls) */
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 20, 0, 0)
svc = .ShCornerman~new(cfg, mailer, transport, clock)
sid = signIn(svc, mailer, 'grid@example.test')
tenant = svc~signin~resolve(sid)~TENANT
svc~vault~store(tenant, 'xai', apiKey, '1.00', '10.00')
q = .stream~new(t2 || 'question.txt')~arrayIn~makeString('L', ' ')
cpt = .stream~new(t2 || 'concepts.src')~arrayIn~makeString('L', '0a'x)
r = svc~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'question', q, 'concepts', cpt, 'reply', reply(0)), sid)
do n = 1 to 3
  r = svc~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'reply', reply(n)), sid)
end
ask = 'Does S add anything beyond the verdict of A?'
pr = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), sid)
cr = svc~confirmOpinion(pr~value['quoteId'], sid)
transport~queue(file(fx || 'xai_responses.json'))
sr = svc~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', pr~value['quoteId']), sid)
if \sr~ok then say 'setup: second opinion did not send:' sr~code sr~detail

/* G01: durable state only under the root, one directory per tenant */
stray = 0
do rel over .ShCornerman~filesUnder(work || 'a')
  if rel~pos(sep) = 0 then top = rel
  else top = rel~left(rel~pos(sep) - 1)
  if wordpos(top, 'state secrets logs role') = 0 then stray = stray + 1
end
call report 'G01', stray = 0 & .File~new(cfg~ROOT || sep || 'tenants' || sep || tenant)~isDirectory, stray 'file(s) outside the root, secrets, logs and role file'

/* G11 (before any fence): the health line */
h = svc~health
ok = 1
do k over .array~of('role=MAIN', 'epoch=3', 'version=0.1-dev38', 'schema=1', 'lastSnapshotUtc=', 'lastSnapshotOk=', 'tenantCount=1', 'writable=yes')
  if h~pos(k) = 0 then ok = 0
end
master = .ShKeyVault~masterFromFile(cfg~SECRETS || sep || 'vault.key')
sessionKey = .ShKeyVault~masterFromFile(cfg~SECRETS || sep || 'session.key')
call report 'G11', ok & h~pos(master) = 0 & h~pos(sessionKey) = 0 & h~pos(apiKey) = 0, h

/* G03: snapshot and its manifest */
snaps = work || 'snaps' || sep
address system "mkdir -p '"snaps"'"
good = snaps || 'good.zip'
code = svc~snapshot(good)
un = work || 'unpacked'
.ShCornerman~unpackTo(good, un)
m = .ShCornerman~manifest(un)
ok = code = 'OK' & m \== .nil
if ok then ok = m~SCHEMA = 1 & m~SOFTWARE = '0.1-dev38' & m~EPOCH = 3 & m~UTC~length = 20 & .ShCornerman~verifyDir(un) = 'OK' & m~FILES~items > 0
call report 'G03', ok, code

/* G02: no secret in the snapshot */
leak = 0
do rel over .ShCornerman~filesUnder(un)
  b = file(un || sep || rel)
  if b~pos(master) > 0 | b~pos(sessionKey) > 0 | b~pos(apiKey) > 0 then leak = leak + 1
  if filespec('name', rel) = 'vault.key' | filespec('name', rel) = 'session.key' then leak = leak + 1
end
call report 'G02', leak = 0, leak 'file(s) carry a secret'

/* G05: every SQLite file opens and passes integrity_check */
bad = 0
count = 0
do rel over .ShCornerman~filesUnder(un)
  if rel~right(7) <> '.sqlite' then iterate
  count = count + 1
  if \intact(un || sep || rel) then bad = bad + 1
end
call report 'G05', bad = 0 & count >= 4, bad 'of' count 'databases fail'

/* G04: a write during the snapshot lock is refused */
svc~holdLock
r = svc~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'TH1', 'name', 'Grid test'), sid)
svc~releaseLock
call report 'G04', \r~ok & r~code = 'BUSY_SNAPSHOT', r~code

/* G06: one changed file: BAD_MANIFEST, root untouched */
before = treeHash(cfg~ROOT)
bad6 = snaps || 'changed.zip'
d6 = work || 'd6'
.ShCornerman~unpackTo(good, d6)
call appendText d6 || sep || 'SCHEMA', ' '
call tarDir d6, bad6
code = svc~restore(bad6)
call report 'G06', code = 'BAD_MANIFEST' & treeHash(cfg~ROOT) == before, code

/* G07: a newer schema: SCHEMA_NEWER */
bad7 = snaps || 'newer.zip'
d7 = work || 'd7'
.ShCornerman~unpackTo(good, d7)
mf = d7 || sep || 'MANIFEST'
lines = .stream~new(mf)~arrayIn
do i = 1 to lines~items
  if lines[i]~word(1) = 'schema' then lines[i] = 'schema 2'
end
call writeLines mf, lines
call tarDir d7, bad7
code = svc~restore(bad7)
call report 'G07', code = 'SCHEMA_NEWER' & treeHash(cfg~ROOT) == before, code

/* G08: a good restore swaps the root whole; every tenant store opens */
code = svc~restore(good)
ok = code = 'OK'
if ok then do t over .ShCornerman~filesUnder(cfg~ROOT)
  if t~right(7) = '.sqlite' then if \intact(cfg~ROOT || sep || t) then ok = 0
end
if ok then ok = svc~signin~resolve(sid) \== .nil
call report 'G08', ok, code

/* G13: the log holds no key, no provider response body, no packet text */
prov = 'PREMISE: S adds nothing beyond A only if'
leak = 0
do rel over .ShCornerman~filesUnder(cfg~LOGS)
  b = file(cfg~LOGS || sep || rel)
  if b~pos(apiKey) > 0 | b~pos(prov) > 0 | b~pos('SECOND OPINION REQUEST') > 0 | b~pos(ask) > 0 then leak = leak + 1
end
call report 'G13', leak = 0 & .File~new(cfg~LOGS || sep || 'cornerman.log')~length > 0, leak 'log file(s) leak'

/* G15: no migration without a snapshot */
call report 'G15', svc~migrate('') = 'NO_SNAPSHOT' & svc~migrate(snaps || 'missing.zip') = 'NO_SNAPSHOT', 'migration ran without a snapshot'

/* G16, G17, G18: the drill */
d = svc~drill(good)
call report 'G16', d~RESULT = 'PASS', d~RESULT d~DETAIL
bad17 = snaps || 'corrupt.zip'
d17 = work || 'd17'
.ShCornerman~unpackTo(good, d17)
call corrupt d17 || sep || 'accounts.sqlite'
call remanifest d17
call tarDir d17, bad17
d = svc~drill(bad17)
call report 'G17', d~RESULT = 'FAIL' & d~DETAIL~pos('integrity') > 0, d~RESULT d~DETAIL
d = svc~drill(good, .ShKeyVault~newMasterHex)
logText = file(cfg~LOGS || sep || 'cornerman.log')
call report 'G18', d~RESULT = 'FAIL' & d~DETAIL~pos('vault') > 0 & d~DETAIL~pos(apiKey) = 0 & logText~pos(apiKey) = 0, d~RESULT d~DETAIL

/* G10: MAIN writes at epoch 3; after the role moves to epoch 4 elsewhere, FENCED and SPARE */
r1 = svc~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'TH1', 'name', 'Grid test'), sid)
call writeLines cfg~ROLEFILE, .array~of('role=MAIN epoch=4 main=london1')
r2 = svc~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'TH2', 'name', 'After the flip'), sid)
call report 'G10', r1~ok & \r2~ok & r2~code = 'FENCED' & svc~health~pos('role=SPARE') > 0, r1~code r2~code

/* G12: drain */
svc~drain
r = svc~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'anything'), sid)
call report 'G12', \r~ok & r~code = 'DRAINING' & \svc~storesOpen, r~code

/* G09: a SPARE refuses MCP calls */
cfgB = config('b', 'role=SPARE epoch=3 main=newyork1')
.ShCornerman~provisionSecrets(cfgB~SECRETS)
zk = .CmTestZones~write(cfgB~SECRETS, cfgB~NODE, 'US')   /* dev9: the node's zone file (tests/TestZones.cls) */
mailB = .ShRecordedMailer~new
svcB = .ShCornerman~new(cfgB, mailB, .ShRecordedTransport~new, clock)
sidB = signIn(svcB, mailB, 'spare@example.test')
r = svcB~dispatch('SLEEPERHOLD.SLOT.SEARCH', args('text', 'anything'), sidB)
call report 'G09', \r~ok & r~code = 'STANDBY', r~code

/* G14: a newer schema refuses to start */
cfgC = config('c', 'role=MAIN epoch=1 main=newyork1')
.ShCornerman~provisionSecrets(cfgC~SECRETS)
zk = .CmTestZones~write(cfgC~SECRETS, cfgC~NODE, 'US')   /* dev9: the node's zone file (tests/TestZones.cls) */
address system "mkdir -p '"cfgC~ROOT"'"
call writeLines cfgC~ROOT || sep || 'SCHEMA', .array~of('2')
svcC = .ShCornerman~new(cfgC, .ShRecordedMailer~new, .ShRecordedTransport~new, clock)
call report 'G14', svcC~startCode = 'SCHEMA_NEWER', svcC~startCode

/* G19: cornerman version */
address system 'rexx "'here'cornerman.rex" version > "'work'version.txt" 2>&1'
v = .stream~new(work || 'version.txt')~lineIn
call report 'G19', v = 'cornerman 0.1-dev38', v
exit 0

/* ---- helpers ---- */
config:
  use arg name, roleLine
  base = work || name
  c = .directory~new
  c~ROOT = base || sep || 'state'
  c~SECRETS = base || sep || 'secrets'
  c~LOGS = base || sep || 'logs'
  c~ROLEFILE = base || sep || 'role'
  c~NODE = 'newyork1'
  c~HOLDPKG = holdPath
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  address system "mkdir -p '"base"'"
  call writeLines c~ROLEFILE, .array~of(roleLine)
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

file: procedure
  use arg fn
  s = .stream~new(fn)
  s~open('read')
  b = s~charIn(1, s~chars)
  s~close
  return b

intact: procedure
  use arg db
  s = .RexxSqlSqliteSession~open(db)
  r = s~execute('PRAGMA integrity_check')
  s~close
  if r~status = 'ERROR' then return 0
  if r~rowCount = 0 then return 0
  return r~rows[1]['INTEGRITY_CHECK'] = 'ok'

treeHash: procedure
  use arg dir
  t = ''
  do rel over .ShCornerman~filesUnder(dir)
    t = t || rel .ShCornerman~fileSha(dir || .File~separator || rel) || '0a'x
  end
  return .SHA256~new(t)~digest

tarDir: procedure
  use arg dir, dest
  x = .CmArchive~write(dir, dest)
  return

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

corrupt: procedure
  /* overwrite the database header: the file no longer opens as SQLite */
  use arg f
  s = .stream~new(f)
  s~open('write')
  s~charOut(copies('X', 100), 1)
  s~close
  return

remanifest: procedure
  /* recompute file hashes so the manifest verifies: the drill must find the damage itself */
  use arg dir
  mf = dir || .File~separator || 'MANIFEST'
  out = .array~new
  do l over .stream~new(mf)~arrayIn
    parse var l a rel
    if a~length = 64 & a~verify('0123456789abcdef') = 0 then out~append(.ShCornerman~fileSha(dir || .File~separator || rel) rel)
    else out~append(l)
  end
  call writeLines mf, out
  return

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanService.cls"
::requires "CornermanFs.cls"
::requires "TestZones.cls"
