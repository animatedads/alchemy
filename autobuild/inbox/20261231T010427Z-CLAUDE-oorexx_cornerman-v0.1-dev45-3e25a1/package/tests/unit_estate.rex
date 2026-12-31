/* unit_estate.rex -- dev17, the estate's own tools: crypto through Foreign
 * Runtime in production (CmCrypto), archives through oorexx_archive
 * (CmArchive), one source of random bytes (ShKeyVault), against the sealed
 * expectations ES01-ES08 in tests/estate/expected.txt (REQ-00009193). ES09
 * is run_tests.sh's own: the 308 before.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-09.
 * Usage: rexx tests/with_crypto.rex tests/unit_estate.rex WORKDIR HOLDPKG BRIDGE
 * cornerman.rex runs as its own process, as an operator runs it.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = qualify(filespec('location', me)'..')
if right(here, 1) \= sep then here = here || sep
if right(work, 1) \= sep then work = work || sep
numeric digits 20
cm = here'cornerman.rex'

/* ---- ES01: cornerman.rex installs the provider; with_crypto the same way ---- */
v1 = run('version')
wc = fileText(here'tests/with_crypto.rex')
ok = hasLine(v1, 'crypto foreign.openssl.crypto') & wc~pos('.CmCrypto~install') > 0 & wc~pos('CryptoForeignRuntimeInstaller~install') = 0
cr = fileText(here'cornerman.rex')
ok = ok & cr~pos('.CmCrypto~install(bridge)') > 0
call report 'ES01', ok, v1

/* ---- ES02: the provider is the one that answers ---- */
d = .SHA256~new('es02 ' || time('L'))~digest
ev = .RuntimeImplementationSwitch~broker~lastEvidence
ok = .CmCrypto~status = 'foreign.openssl.crypto' & ev \== .nil
if ok then ok = ev~operationId = 'crypto.sha256.digest/1' & ev~providerId = 'foreign.openssl.crypto'
ok = ok & hasLine(v1, 'crypto evidence crypto.sha256.digest/1 foreign.openssl.crypto')
call report 'ES02', ok, .CmCrypto~status .CmCrypto~reason

/* ---- ES03: no provider, the pure fallover, said loudly ---- */
good = config('good', 'london1', 'UKEU', '')
pure = config('pure', 'london1', 'UKEU', work'no-such-bridge.json')
v3 = run('version --config "'pure~FILE'"')
h3 = run('health --config "'pure~FILE'"')
hg = run('health --config "'good~FILE'"')
warns = 0
do line over .stream~new(pure~LOGS'/cornerman.log')~arrayIn
  if line~pos('WARN crypto PURE fallover:') > 0 & line~pos('no-such-bridge.json') > 0 then warns = warns + 1
end
goodWarns = fileText(good~LOGS'/cornerman.log')~pos('WARN crypto PURE')
ok = v3~pos('crypto PURE fallover: no Foreign Runtime bridge at' work'no-such-bridge.json') > 0
ok = ok & h3~pos('crypto=PURE') > 0 & warns = 1
ok = ok & hg~pos('crypto=foreign.openssl.crypto') > 0 & goodWarns = 0
call report 'ES03', ok, v3 '/' h3 '/' hg 'warns' warns

/* ---- ES04: ZIP archives written by oorexx_archive ---- */
cfg = config('svc', 'london1', 'UKEU', '')
mailer = .ShRecordedMailer~new
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, .ShClock~new)
sid = signIn(svc, mailer, 'es04@example.test')
tenant = svc~signin~resolve(sid)~TENANT
snap = work'es04.zip'
s1 = svc~snapshot(snap)
zip = .Archive~openZip(snap)
names = zip~names~makeString('L', ' ')
stored = 1
dirsOk = 1
do e over zip~entries
  if e~method \= 0 then stored = 0
  if e~isDirectory & e~name~right(1) \== '/' then dirsOk = 0
end
ok = s1 = 'OK' & fileText(snap)~left(4) == 'PK' || '0304'x & stored & dirsOk
ok = ok & wordpos('MANIFEST', names) > 0 & wordpos('SCHEMA', names) > 0 & wordpos('accounts.sqlite', names) > 0
exp = work'es04-export.zip'
e1 = svc~exportTenant(tenant, exp)
ok = ok & e1 = 'OK' & fileText(exp)~left(4) == 'PK' || '0304'x
call report 'ES04', ok, s1 e1 names

/* ---- ES05: read through extractFresh; refusals named, nothing left ---- */
t = fileText(snap)
codes = ''
codes = codes tryRestore(svc, cfg, t~changeStr('SCHEMA' || '0a'x, 'SCHEMB' || '0a'x), 'dmg')
codes = codes tryRestore(svc, cfg, t~left(t~length - 30), 'cut')
codes = codes tryRestore(svc, cfg, zipNamed('/etc/evil'), 'abs')
codes = codes tryRestore(svc, cfg, zipNamed('a/../../evil'), 'dot')
codes = codes tryRestore(svc, cfg, zipNamed('a//b'), 'emp')
codes = codes tryRestore(svc, cfg, zipTwice('dup.txt'), 'dup')
reasons = .array~new
ok = codes~space = 'ARCHIVE_BAD:clean ARCHIVE_BAD:clean ARCHIVE_BAD:clean ARCHIVE_BAD:clean ARCHIVE_BAD:clean ARCHIVE_BAD:clean'
/* the reason is oorexx_archive's own */
x = .CmArchive~extract(work'try-abs.zip', work'reason-abs')
ok = ok & x = 'ARCHIVE_BAD' & .CmArchive~lastReason~pos('absolute ZIP entry path') > 0 & \SysFileExists(work'reason-abs')
x = .CmArchive~extract(work'try-dup.zip', work'reason-dup')
ok = ok & x = 'ARCHIVE_BAD' & .CmArchive~lastReason~pos('Duplicate ZIP entry name') > 0
/* the good snapshot still restores, through extractFresh */
r = svc~restore(snap, work'es05-restored')
ok = ok & r = 'OK' & SysFileExists(work'es05-restored/accounts.sqlite')
call report 'ES05', ok, codes .CmArchive~lastReason

/* ---- ES06: links refused on write; old formats refused by name ---- */
tree = work'linktree'
call SysMkDir tree
call putText tree'/a.txt', 'a'
address system 'ln -s /etc/hostname "'tree'/link"'
lw = .CmArchive~write(tree, work'link.zip')
legacyTgz = work'legacy.tar.gz'
call putText legacyTgz, '1f8b0800'x || 'old'
legacyCm = work'legacy.cmar'
call putText legacyCm, 'CMARCHIVE/1' || '0a'x || 'END 0' || '0a'x
before = treeText(cfg~ROOT)
c1 = svc~restore(legacyTgz)
c2 = svc~restore(legacyCm)
c3 = svc~importTenant(legacyCm)
after = treeText(cfg~ROOT)
ok = lw = 'ARCHIVE_PATH' & \SysFileExists(work'link.zip') & c1 = 'SNAPSHOT_FORMAT' & c2 = 'SNAPSHOT_FORMAT' & c3 = 'SNAPSHOT_FORMAT' & before == after
call report 'ES06', ok, lw c1 c2 c3 (before == after)

/* ---- ES07: one source of random bytes ---- */
hits = .array~new
call SysFileTree here'*.cls', 'c.', 'FO'
do i = 1 to c.0
  n = filespec('name', c.i)
  if n = 'CornermanKeys.cls' then iterate
  if fileText(c.i)~pos('/dev/urandom') > 0 then hits~append(n)
end
if fileText(here'cornerman.rex')~pos('/dev/urandom') > 0 then hits~append('cornerman.rex')
b = .ShKeyVault~randomBytes(16)
hx = .ShKeyVault~randomHex(8)
ok = hits~items = 1 & hits[1] = 'SleeperHoldVault.cls' & b~length = 16 & hx~length = 16 & hx~verify('0123456789abcdef') = 0
vsrc = fileText(here'SleeperHoldVault.cls')
ok = ok & vsrc~pos('raise syntax 98.948 array("CSPRNG_UNAVAILABLE') > 0
/* the sign-in token, the customer handle and an OAuth value still come out well formed */
tok = .ShSignin~token
hd = .ShFronted~handle
ok = ok & tok~length = 43 & hd~left(4) = 'CUS-' & hd~length = 10
call report 'ES07', ok, hits~makeString('L', ' ') tok hd

/* ---- ES08: kit and versions ---- */
integ = fileText(here'integration.json')
ok = integ~pos('${REPO_ROOT}/packages/oorexx_archive_v0.1-dev1/src"') > 0 & integ~pos('${REPO_ROOT}/packages/oorexx_compress_v0.1-dev5/src"') > 0
ok = ok & integ~pos('"CORNERMAN_CRYPTO_BRIDGE"') > 0
ok = ok & .CmCrypto~module_version = '0.1-dev17' & .CmCrypto~module_lastChanged = '2026-12-09'
/* As superseded by RS11 (dev18, REQ-00009793), FR10 (dev19, REQ-00010467), OF10 (dev20, REQ-00010541) and NL10
   (dev21, REQ-00011123) and AS12 (dev22, REQ-00011261): ShCornerman changed again in dev18 (the health line for
   mail=REMOTE), dev19 (the B14 operations), dev20, dev21 and dev22 (version only) and answers 0.1-dev22; the other
   classes changed in dev17 still answer 0.1-dev17. As superseded by PV01 (dev23, tests/plugins/versions.txt):
   ShCornerman and ShOAuth changed in dev23 (the plugin catalogue, clientIdOf) and answer 0.1-dev23. As superseded
   again by PV02 (dev24, tests/mcp/versions.txt): ShCornerman changed in dev24. By PV03 (dev25,
   tests/listener/versions.txt) it answered 0.1-dev25. By PV04 and PV05 (dev26, tests/jsontext) ShCornerman and
   ShOAuth answer 0.1-dev26 and 2026-12-22. By PV06 (dev27, tests/selftest) ShCornerman answered 0.1-dev27; by PV07 (dev28, tests/mailsubmit) it answered 0.1-dev28; by PV08 (dev29, tests/clientmeta) ShCornerman and ShOAuth answer 0.1-dev29, ShOAuth with 2026-12-23; by PV09 (dev30, tests/outside) ShCornerman answers 0.1-dev30; by PV16 (dev37, tests/waitroom) both answer 0.1-dev37, ShOAuth with 2026-12-24; by PV18 (dev39, tests/claudesignin) ShCornerman, ShOAuth and ShSignin answer 0.1-dev39; by PV19 (dev40, tests/approvals) ShCornerman answers 0.1-dev40; by PV20 (dev41, tests/linked) it answers 0.1-dev41; by PV21 (dev42, tests/usetool) it answers 0.1-dev42; by PV22 (dev43, tests/pages) it answers 0.1-dev44. */
ok = ok & .ShCornerman~module_version = '0.1-dev45' & .ShOAuth~module_version = '0.1-dev39' & .ShSignin~module_version = '0.1-dev39' & .ShOAuth~module_lastChanged = '2026-12-24'
ok = ok & .ShKeyVault~module_version = '0.1-dev41' & .ShKeyVault~module_lastChanged = '2026-12-25'      /* by PV20 (dev41): the vault keeps links too */
do c over .array~of(.CmArchive, .ShFronted, .ShPolicyStore)
  if c~module_version \= '0.1-dev17' | c~module_lastChanged \= '2026-12-09' then ok = .false
end
gate = .array~new
address system 'rexx "'here'tests/module_versions.rex" "'here'"' with output using (gate) error using (gate)
g = gate~makeString('L', ' ')
ok = ok & g~pos('MV PASS') > 0 & g~pos('classes, 0 held') > 0
call report 'ES08', ok, g~left(200)
exit 0

/* ------------------------------------------------------------------ */
run: procedure expose cm
  use arg args
  out = .array~new
  address system 'rexx "'cm'"' args with output using (out) error using (out)
  return out~makeString('L', '0a'x)

tryRestore: procedure expose work
  /* a damaged or hostile snapshot: refused, and nothing it would fill left */
  use arg svc, cfg, bytes, tag
  f = work'try-'tag'.zip'
  call putText f, bytes
  before = treeText(cfg~ROOT)
  r = svc~restore(f)
  after = treeText(cfg~ROOT)
  left = 'clean'
  if SysIsFileDirectory(cfg~ROOT'.restore') | before \== after then left = 'LEFT'
  return r':'left

zipNamed: procedure
  /* a well-formed ZIP of one file whose name breaks the path rules: written
     under a harmless name of the same length, then renamed in the bytes */
  use arg name
  harmless = translate(name, 'xx', './')
  w = .Archive~zipWriter
  w~addBytes(harmless, 'evil', 0)
  return w~bytes~changeStr(harmless, name)

zipTwice: procedure
  /* two entries with one name: written as two names, then made equal */
  use arg name
  other = name~left(name~length - 1) || 'X'
  w = .Archive~zipWriter
  w~addBytes(name, 'one', 0)
  w~addBytes(other, 'two', 0)
  return w~bytes~changeStr(other, name)

config: procedure expose work holdDir here bridge
  use arg name, nodeName, zoneName, cryptoBridge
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
  x = .CmFs~makeDirs(c~POLICIES)
  x = .CmFs~makeDirs(c~LOGS)
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main='nodeName || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth', 'zone')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  zk = .CmTestZones~write(c~SECRETS, nodeName, zoneName)
  lines = .array~new
  do k over .array~of('ROOT', 'SECRETS', 'LOGS', 'ROLEFILE', 'SNAPSHOTS', 'POLICIES', 'NODE', 'ZONE', 'HOLDPKG', 'SERVICEPKG', 'BRIDGE')
    lines~append(k~lower || '=' || c[k])
  end
  if cryptoBridge \== '' then lines~append('cryptobridge=' || cryptoBridge)
  c~FILE = d'.conf'
  call putText c~FILE, lines~makeString('L', '0a'x) || '0a'x
  return c

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

treeText: procedure
  use arg dir
  call SysFileTree dir'/*', 'f.', 'FSO'
  list = .array~new
  do i = 1 to f.0
    list~append(f.i)
  end
  out = ''
  do f over list~sort
    out = out || f || '=' || fileText(f) || '0a'x
  end
  return out

hasLine: procedure
  use arg text, line
  do l over text~makeArray('0a'x)
    if l == line then return .true
  end
  return .false

putText: procedure
  use arg f, text
  call SysFileDelete f
  s = .stream~new(f)
  s~open('write replace')
  s~charOut(text)
  s~close
  return

fileText: procedure
  use arg f
  if \SysFileExists(f) then return ''
  s = .stream~new(f)
  s~open('read')
  t = s~charIn(1, s~chars)
  s~close
  return t

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanService.cls"
::requires "CornermanFs.cls"
::requires "CornermanCrypto.cls"
::requires "CornermanFronted.cls"
::requires "CornermanOAuth.cls"
::requires "CornermanPolicy.cls"
::requires "TestZones.cls"
::requires "Archive.cls"
::requires "crypto.cls"
