/* unit_noshell.rex -- dev16, no shell: CornermanFs.cls (CmFs, CmArchive),
 * the guard (tests/NoShellGuard.cls) and the service's snapshots and
 * tenant exports, against the sealed expectations NS01, NS02 and NS04-NS08
 * in tests/noshell/expected.txt (REQ-00009009). NS03 and NS09 are
 * run_tests.sh's own: every battery under the guard, and the 299 before.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-09.
 * Usage: rexx tests/with_crypto.rex tests/unit_noshell.rex WORKDIR HOLDPKG BRIDGE
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = qualify(filespec('location', me)'..')
if right(here, 1) \= sep then here = here || sep
if right(work, 1) \= sep then work = work || sep
numeric digits 20

/* ---- NS01: no command in the package's source ---- */
found = .array~new
call SysFileTree here'*.cls', 'c.', 'FO'
files = .array~new
do i = 1 to c.0
  files~append(c.i)
end
files~append(here'cornerman.rex')
scanned = 0
do f over files
  if filespec('name', f) = 'CornermanKeys.cls' then iterate
  scanned = scanned + 1
  n = 0
  do line over .stream~new(f)~arrayIn
    n = n + 1
    if isCommand(line) then found~append(filespec('name', f)':'n)
  end
end
call report 'NS01', found~items = 0 & scanned = files~items - 1 & scanned > 20, scanned 'files;' found~makeString('L', ' ')

/* ---- NS02: the guard is real ---- */
marker = work'ns02.marker'
src = .array~of('::class NsProbe public', '::method touch class', '  use arg f', "  address system 'touch' f", '  return 0')
probePkg = .Package~new('nsprobe', src)
guard = .CmNoShellGuard~new
probePkg~setSecurityManager(guard)
code = ''
signal on syntax name ns02refused
x = probePkg~findClass('NsProbe')~touch(marker)
code = 'RAN'
signal ns02done
ns02refused:
  code = condition('O')~code
ns02done:
signal off syntax
ok = code = '98.948' & guard~refused~items = 1 & guard~refused[1]~pos(marker) > 0 & \SysFileExists(marker)
call report 'NS02', ok, code guard~refused~items SysFileExists(marker)

/* ---- NS04: CmFs ---- */
fs = work'fs'
ok = .CmFs~makeDirs(fs'/a/b/c') & SysIsFileDirectory(fs'/a/b/c') & .CmFs~makeDirs(fs'/a/b/c')
ok = ok & .CmFs~modeOf(fs'/a/b') = '755'
call putText fs'/a/b/c/key.txt', 'secret-ish'
ok = ok & .CmFs~setMode(fs'/a/b/c/key.txt', '600') & .CmFs~modeOf(fs'/a/b/c/key.txt') = '600'
call putText fs'/a/top.bin', 'x' || '00010203ff'x || 'y'
outside = work'outside'
call SysMkDir outside
call putText outside'/keep.txt', 'keep me'
call linkTo outside, fs'/a/b/outlink'
ok = ok & .CmFs~copyTree(fs'/a', work'fscopy')
ok = ok & sameText(fs'/a/top.bin', work'fscopy/top.bin') & sameText(fs'/a/b/c/key.txt', work'fscopy/b/c/key.txt')
ok = ok & .CmFs~removeTree(fs'/a') & \SysFileExists(fs'/a') & SysFileExists(outside'/keep.txt')
bad = .CmFs~setMode(work'nonexistent/file', '600')
ok = ok & \bad & .CmFs~lastProblem~word(1) = 'FS_CHMOD'
bad2 = .CmFs~copyTree(work'nonexistent', work'x2')
ok = ok & \bad2 & .CmFs~lastProblem~word(1) = 'FS_COPY'
call report 'NS04', ok, .CmFs~lastProblem

/* ---- NS05, as superseded by ES04 (dev17, REQ-00009193): the archive
   is a ZIP written by oorexx_archive, not dev16's CMARCHIVE/1 ---- */
ar = work'ar'
call SysMkDir ar
call SysMkDir ar'/d1'
call SysMkDir ar'/empty'
call putText ar'/d1/one.txt', 'one'
call putText ar'/two.bin', '00ff00'x
a1 = work'one.zip'
w = .CmArchive~write(ar, a1)
t = fileText(a1)
ok = w = 'OK' & t~left(4) == 'PK' || '0304'x & t~pos('d1/one.txt') > 0 & t~pos('empty/') > 0 & \SysFileExists(a1'.tmp')
/* a write that fails leaves no file: the target's directory is missing */
w2 = .CmArchive~write(ar, work'nodir/x.zip')
ok = ok & w2 <> 'OK' & \SysFileExists(work'nodir/x.zip')
call report 'NS05', ok, w w2 c2x(t~left(4))

/* ---- NS06, as superseded by ES05 and ES06 ---- */
ok = .CmArchive~extract(a1, work'ex1') = 'OK' & sameText(ar'/d1/one.txt', work'ex1/d1/one.txt') & SysIsFileDirectory(work'ex1/empty')
r2 = .CmArchive~write(work'ex1', work'again.zip')
ok = ok & r2 = 'OK' & fileText(work'again.zip') == t
codes = ''
codes = codes tryExtract(t~changeStr('one', 'onf'), 'dmg')
codes = codes tryExtract(t~left(t~length - 10), 'cut')
codes = codes tryExtract(zipNamed('/etc/evil'), 'abs')
codes = codes tryExtract(zipNamed('a/../../evil'), 'dot')
codes = codes tryExtract(zipNamed('a//b'), 'emp')
ok = ok & codes~space = 'ARCHIVE_BAD:0 ARCHIVE_BAD:0 ARCHIVE_BAD:0 ARCHIVE_BAD:0 ARCHIVE_BAD:0'
ok = ok & \SysFileExists(work'evil') & \SysFileExists('/etc/evil')
/* a link inside a tree is not followed into an archive */
call linkTo outside, ar'/link'
ok = ok & .CmArchive~write(ar, work'link.zip') = 'ARCHIVE_PATH' & \SysFileExists(work'link.zip')
call SysFileDelete ar'/link'
call report 'NS06', ok, codes

/* ---- NS07: the service's snapshots and exports ---- */
cfg = config('svc', 'london1', 'UKEU')
zk = .CmTestZones~write(cfg~SECRETS, cfg~NODE, 'UKEU')
mailer = .ShRecordedMailer~new
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, .ShClock~new)
sid = signIn(svc, mailer, 'ns07@example.test')
tenant = svc~signin~resolve(sid)~TENANT
snap = work'ns07.zip'
s1 = svc~snapshot(snap)
st = fileText(snap)
ok = s1 = 'OK' & st~left(4) == 'PK' || '0304'x & st~pos('MANIFEST') > 0
exp = work'ns07-export.zip'
e1 = svc~exportTenant(tenant, exp)
ok = ok & e1 = 'OK' & fileText(exp)~left(4) == 'PK' || '0304'x
/* a dev15 snapshot: gzip, refused by name, the state root untouched */
legacy = work'legacy.tar.gz'
call putText legacy, '1f8b0800'x || 'not read'
before = treeText(cfg~ROOT)
r1 = svc~restore(legacy)
i1 = svc~importTenant(legacy)
d1 = svc~drill(legacy)
after = treeText(cfg~ROOT)
ok = ok & r1 = 'SNAPSHOT_FORMAT' & i1 = 'SNAPSHOT_FORMAT' & d1~RESULT = 'FAIL' & d1~DETAIL~pos('SNAPSHOT_FORMAT') > 0 & before == after
/* restore of the ZIP snapshot still works */
r2 = svc~restore(snap, work'ns07-restored')
ok = ok & r2 = 'OK' & SysFileExists(work'ns07-restored/accounts.sqlite') & SysFileExists(work'ns07-restored/SCHEMA')
call report 'NS07', ok, s1 e1 r1 i1 d1~DETAIL r2 (before == after) before~length after~length

/* ---- NS08: kit, versions, gate ---- */
integ = fileText(here'integration.json')
ok = integ~pos('${REPO_ROOT}/packages/oorexx_posix_v0.1-dev1/src"') > 0 & integ~pos('${REPO_ROOT}/packages/oorexx_posix_v0.1-dev1/src/providers"') > 0
/* each answers dev16, or the later version in which it changed again */
do c over .array~of(.CmFs, .CmArchive, .ShCornerman, .ShCornermanBroker, .CmBookTool, .CmMail, .CmServiceDesk, .ShKeyVault)
  if \atLeast16(c~module_version) | c~module_lastChanged < '2026-12-09' then ok = .false
end
gate = .array~new
address system 'rexx "'here'tests/module_versions.rex" "'here'"' with output using (gate) error using (gate)
g = gate~makeString('L', ' ')
ok = ok & g~pos('MV PASS') > 0 & g~pos('classes, 0 held') > 0
call report 'NS08', ok, g~left(200)
exit 0

/* ------------------------------------------------------------------ */
isCommand: procedure
  /* an ADDRESS instruction, or a clause that is only a string (a command) */
  use arg line
  s = line~strip
  if s = '' then return .false
  if s~left(2) = '/*' | s~left(1) = '*' | s~left(2) = '--' then return .false
  w = s~word(1)~lower
  if w = 'address' then return .true
  if wordpos(w, 'when then else otherwise do') > 0 then do
    rest = s~subword(2)
    if rest~word(1)~lower = 'address' then return .true
  end
  p = s~pos(' then address ')
  if p = 0 then p = s~pos(' else address ')
  return p > 0

tryExtract: procedure expose work
  use arg text, tag
  f = work'try-'tag'.zip'
  call putText f, text
  d = work'try-'tag
  r = .CmArchive~extract(f, d)
  n = 0
  if SysIsFileDirectory(d) then n = 'LEFT'
  return r':'n

zipNamed: procedure
  /* a well-formed ZIP of one file whose name breaks the path rules: written
     under a harmless name of the same length, then renamed in the bytes */
  use arg name
  harmless = translate(name, 'xx', './')
  w = .Archive~zipWriter
  w~addBytes(harmless, 'evil', 0)
  return w~bytes~changeStr(harmless, name)

atLeast16: procedure
  use arg v
  parse var v '0.1-dev' n
  return datatype(n, 'W') & n >= 16

sha: procedure
  use arg b
  return .SHA256~new(b)~digest~lower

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
  do k over .array~of('statement', 'transfer', 'oauth', 'zone')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  return c

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

treeText: procedure
  /* every file's path and bytes under dir, in order */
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

linkTo: procedure
  use arg target, link
  address system 'ln -s "'target'" "'link'"'
  return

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

sameText: procedure
  use arg a, b
  return fileText(a) == fileText(b) & SysFileExists(b)

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanService.cls"
::requires "CornermanFs.cls"
::requires "CornermanBooks.cls"
::requires "CornermanMail.cls"
::requires "TestZones.cls"
::requires "NoShellGuard.cls"
::requires "crypto.cls"
::requires "Archive.cls"
