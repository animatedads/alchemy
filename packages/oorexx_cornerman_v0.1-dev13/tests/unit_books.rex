/* unit_books.rex -- dev11, the operator's tool to check and sign zone.book
 * and services.book, against the sealed expectations BK01-BK15 in
 * tests/books/expected.txt (REQ-00008733). BK16 is reported by run_tests.sh.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-08.
 * Usage: rexx tests/with_crypto.rex tests/unit_books.rex WORKDIR HOLDPKG BRIDGE
 * Nodes: n1 (london1, UKEU) carries most of the battery; n2 has a key file
 * readable by its group; n3 has no key; n4 an empty key; n5 is a whole
 * service started after the tool signs its books (BK15). Every key and book is
 * made in scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
later = .DateTime~new~ticks + 30 * 86400
past = .DateTime~new~ticks - 3600
outs = .array~new          /* every tool's result lines, for BK13 */

/* ---- fixtures ---- */
eps = .array~new
do pair over .array~of(.array~of('eu', 'GB'), .array~of('us', 'US'))
  do e over .array~of('NODE:model-openai-', 'PROVIDER:openai-', 'WORKSPACE:openai-', 'ROUTE:https-openai-')
    eps~append('ENDPOINT' e || pair[1] pair[2] later 'test: placed in' pair[2])
  end
end
zoneBody = .CmTestZones~lines('london1', 'UKEU', later)
do l over eps
  zoneBody~append(l)
end
custEU = 'EGRESS:UKEU,TRANSIT:UKEU,PROCESS:UKEU,RESULT:UKEU,STORAGE:NONE,LOG:UKEU,FALLBACK:NONE,SUBPROCESSOR:NONE,CONTROL:UKEU,BACKUP:NONE,SUPPORT:UKEU'
custUS = custEU~changeStr('UKEU', 'US')
evi = 'quality=950 samples=40 independent=1 evidence=wer-fixture-2026-12 expires='
svcBody = .array~of('CORNERMAN-SERVICE-BOOK 1', -
  dep('openai-transcribe-eu', 'eu', 'https://eu.api.openai.example', custEU), -
  dep('openai-transcribe-us', 'us', 'https://api.openai.example', custUS), -
  'EVIDENCE id=openai-transcribe-eu' evi || later, -
  'EVIDENCE id=openai-transcribe-us' evi || later)

n1 = node('n1')
key1 = .ShKeyVault~writeMasterFile(n1~SECRETS || sep || 'zone.key')
keyFile1 = n1~SECRETS || sep || 'zone.key'
keySha = fileSha(keyFile1)
keyMode = modeOf(keyFile1)
zb = n1~SECRETS || sep || 'zone.book'
sbk = n1~SECRETS || sep || 'services.book'

/* ---- BK04: sign a zone draft; then again, keeping the earlier book ---- */
d1 = draft('z1', zoneBody, '0a'x)
t = tool(n1); rc1 = t~sign('zone', d1)
first = fileBytes(zb)
zoneBody2 = zoneBody~section(1)
zoneBody2~append('# second revision')
d2 = draft('z2', zoneBody2, '0a'x)
t = tool(n1); rc2 = t~sign('zone', d2)
z = .CmZoneFile~new(zb, keyFile1)
written = .stream~new(zb)~arrayIn
same = written~items = zoneBody2~items + 1
if same then do i = 1 to zoneBody2~items
  if written[i] \== zoneBody2[i] then same = .false
end
kept = prevFiles(n1, 'zone.book')
keptOk = kept~items = 1
if keptOk then keptOk = fileBytes(n1~SECRETS || sep || kept[1]) == first
z1digest = .CmZoneFile~new(n1~SECRETS || sep || kept[1], keyFile1)~digest~left(16)
said = t~out~makeString('L', ' | ')
ok = rc1 = 0 & rc2 = 0 & z~ok & same & keptOk & said~pos('SIGNED digest' z~digest~left(16) 'was' z1digest) > 0 & said~pos('RESTART') > 0 & said~pos('KEPT' kept[1]) > 0
call report 'BK04', ok, rc1 rc2 z~ok same keptOk said

/* ---- BK01: check a sound zone book ---- */
t = tool(n1); rc = t~check('zone')
said = t~out~makeString('L', ' | ')
want = 'book zone OK digest' z~digest~left(16)
want2 = 'book zone zones 2 roles 3 domains 2 models 0 endpoints' 7 + eps~items 'this NODE:london1 zone UKEU earliest expiry' .DateTime~fromTicks(later)~utcIsoDate~left(10)
call report 'BK01', rc = 0 & t~out[1] == want & t~out[2] == want2, rc said

/* ---- BK02: one byte changed ---- */
saved = fileBytes(zb)
call putBytes zb, saved~changeStr('ZONE US GLOBAL', 'ZONE US GLOBAm')
t = tool(n1); rc = t~check('zone')
said = t~out~makeString('L', ' | ')
call putBytes zb, saved
call report 'BK02', rc = 1 & said~pos('book zone REFUSED zone.book MAC does not verify') > 0 & said~pos(' OK') = 0, rc said

/* ---- BK05: a stale MAC line, CRLF, trailing blank lines ---- */
lfDigest = z~digest
crlf = fileBytes(zb)~changeStr('0a'x, '0d0a'x) || '0d0a0d0a'x
call putBytes work || 'z3', crlf
t = tool(n1); rc = t~sign('zone', work || 'z3')
z5 = .CmZoneFile~new(zb, keyFile1)
said = t~out~makeString('L', ' | ')
call report 'BK05', rc = 0 & z5~ok & z5~digest == lfDigest & fileBytes(zb) == saved & said~pos("MAC line was dropped") > 0, rc z5~ok said

/* ---- BK06: a control character ---- */
before = fileSha(zb)
bad = zoneBody~section(1); bad[3] = bad[3] || '09'x || 'x'
t = tool(n1); rc = t~sign('zone', draft('z4', bad, '0a'x))
said = t~out~makeString('L', ' | ')
call report 'BK06', rc = 1 & said~pos('REFUSED DRAFT_CHARACTER line 3') > 0 & fileSha(zb) == before & \.File~new(zb || '.new')~exists, rc said

/* ---- BK07: drafts the loader refuses ---- */
bad = zoneBody~section(1); bad~append('FOO bar')
t = tool(n1); rcA = t~sign('zone', draft('z5', bad, '0a'x)); saidA = t~out~makeString('L', ' | ')
bad = zoneBody~section(1)
do i = 1 to bad~items
  if bad[i]~word(1) = 'THIS' then bad[i] = bad[i]~subword(1, 5) 'XX'
end
t = tool(n1); rcB = t~sign('zone', draft('z6', bad, '0a'x)); saidB = t~out~makeString('L', ' | ')
ok = rcA = 1 & saidA~pos('unknown entry FOO') > 0 & rcB = 1 & saidB~pos('XX is not defined') > 0 & fileSha(zb) == before & \.File~new(zb || '.new')~exists
call report 'BK07', ok, rcA saidA '/' rcB saidB

/* ---- BK10: sign a services book ---- */
t = tool(n1); rc = t~sign('services', draft('s1', svcBody, '0a'x))
sb = .CmServiceBook~new(sbk, keyFile1, .CmZoneFile~new(zb, keyFile1))
said = t~out~makeString('L', ' | ')
call report 'BK10', rc = 0 & sb~ok & sb~deployments~items = 2 & sb~refused~items = 0 & said~pos('SIGNED digest' sb~digest~left(16) 'was none deployments 2') > 0, rc sb~ok said

/* ---- BK11: a deployment the loader would refuse ---- */
svcBad = svcBody~section(1)
svcBad~append(dep('openai-transcribe-bad', 'us', 'https://bad.api.openai.example', custEU))
svcBad~append('EVIDENCE id=openai-transcribe-bad' evi || later)
sBefore = fileSha(sbk)
t = tool(n1); rcA = t~sign('services', draft('s2', svcBad, '0a'x)); saidA = t~out~makeString('L', ' | ')
unchanged = fileSha(sbk) == sBefore & \.File~new(sbk || '.new')~exists
t = tool(n1); rcB = t~sign('services', draft('s2', svcBad, '0a'x), .true); saidB = t~out~makeString('L', ' | ')
ok = rcA = 1 & saidA~pos('REFUSED BOOK_REFUSES openai-transcribe-bad CUSTODY_DISAGREES') > 0 & unchanged & rcB = 0 & saidB~pos('WARNING BOOK_REFUSES openai-transcribe-bad') > 0
call report 'BK11', ok, rcA saidA '/' rcB saidB

/* ---- BK03: check a services book, sound and not ---- */
t = tool(n1); rcA = t~check('services'); saidA = t~out~makeString('L', ' | ')
t = tool(n1); x = t~sign('services', draft('s1', svcBody, '0a'x))
sb = .CmServiceBook~new(sbk, keyFile1, .CmZoneFile~new(zb, keyFile1))
t = tool(n1); rcB = t~check('services'); saidB = t~out~makeString('L', ' | ')
ok = rcA = 1 & saidA~pos('book services REFUSED openai-transcribe-bad CUSTODY_DISAGREES') > 0 & rcB = 0 & saidB~pos('book services OK digest' sb~digest~left(16)) > 0 & saidB~pos('deployments 2 refused 0') > 0
call report 'BK03', ok, rcA saidA '/' rcB saidB

/* ---- BK12: duplicate id, orphan evidence, expired evidence ---- */
dup = svcBody~section(1); dup~append(svcBody[2])
sBefore = fileSha(sbk)
t = tool(n1); rcA = t~sign('services', draft('s3', dup, '0a'x)); saidA = t~out~makeString('L', ' | ')
unchanged = fileSha(sbk) == sBefore
warn = svcBody~section(1)
warn[4] = 'EVIDENCE id=openai-transcribe-eu' evi || past
warn~append('EVIDENCE id=openai-transcribe-gone' evi || later)
t = tool(n1); rcB = t~sign('services', draft('s4', warn, '0a'x)); saidB = t~out~makeString('L', ' | ')
ok = rcA = 1 & saidA~pos('REFUSED DUPLICATE_ID openai-transcribe-eu') > 0 & unchanged & rcB = 0 & saidB~pos('WARNING ORPHAN_EVIDENCE openai-transcribe-gone') > 0 & saidB~pos('WARNING EVIDENCE_EXPIRED openai-transcribe-eu') > 0
call report 'BK12', ok, rcA saidA '/' rcB saidB
t = tool(n1); x = t~sign('services', draft('s1', svcBody, '0a'x))

/* ---- BK08: expired endpoints ---- */
before = fileSha(zb)
exp1 = zoneBody~section(1)
do i = 1 to exp1~items
  if exp1[i]~word(2) = 'NODE:london1' then exp1[i] = exp1[i]~changeStr(later, past)
end
t = tool(n1); rcA = t~sign('zone', draft('z7', exp1, '0a'x)); saidA = t~out~makeString('L', ' | ')
unchanged = fileSha(zb) == before & \.File~new(zb || '.new')~exists
exp2 = zoneBody~section(1)
do i = 1 to exp2~items
  if exp2[i]~word(2) = 'RECIPIENT:CLIENT:other.example.com' then exp2[i] = exp2[i]~changeStr(later, past)
end
t = tool(n1); rcB = t~sign('zone', draft('z8', exp2, '0a'x)); saidB = t~out~makeString('L', ' | ')
ok = rcA = 1 & saidA~pos('REFUSED THIS_EXPIRED NODE:london1') > 0 & unchanged & rcB = 0 & saidB~pos('WARNING EXPIRED RECIPIENT:CLIENT:other.example.com') > 0
call report 'BK08', ok, rcA saidA '/' rcB saidB

/* ---- BK09: a zone draft that would break the live services book ---- */
t = tool(n1); x = t~sign('zone', d1)
before = fileSha(zb)
cut = .array~new
do l over zoneBody
  if l~pos('openai-eu') = 0 then cut~append(l)
end
t = tool(n1); rcA = t~sign('zone', draft('z9', cut, '0a'x)); saidA = t~out~makeString('L', ' | ')
unchanged = fileSha(zb) == before & \.File~new(zb || '.new')~exists
t = tool(n1); rcB = t~sign('zone', draft('z9', cut, '0a'x), .true); saidB = t~out~makeString('L', ' | ')
ok = rcA = 1 & saidA~pos('REFUSED SERVICES_WOULD_BREAK openai-transcribe-eu ENDPOINT_NOT_IN_ZONE_BOOK') > 0 & unchanged & rcB = 0 & saidB~pos('WARNING SERVICES_DROPPED openai-transcribe-eu') > 0
call report 'BK09', ok, rcA saidA '/' rcB saidB
t = tool(n1); x = t~sign('zone', d1)

/* ---- BK13: the key ---- */
n2 = node('n2')
k2 = n2~SECRETS || sep || 'zone.key'
key2 = .ShKeyVault~writeMasterFile(k2)
address system 'chmod 640 "'k2'"'
k2sha = fileSha(k2)
t = tool(n2); rcA = t~sign('zone', d1); saidA = t~out~makeString('L', ' | ')
t = tool(n2); rcA2 = t~check('zone'); saidA2 = t~out~makeString('L', ' | ')
n3 = node('n3')
t = tool(n3); rcB = t~sign('zone', d1); saidB = t~out~makeString('L', ' | ')
n4 = node('n4')
call putBytes n4~SECRETS || sep || 'zone.key', ''
address system 'chmod 600 "'n4~SECRETS || sep || 'zone.key"'
t = tool(n4); rcC = t~check('zone'); saidC = t~out~makeString('L', ' | ')
refusals = rcA = 1 & saidA~pos('REFUSED KEY_MODE') > 0 & rcA2 = 1 & saidA2~pos('REFUSED KEY_MODE') > 0 & \.File~new(n2~SECRETS || sep || 'zone.book')~exists
refusals = refusals & rcB = 1 & saidB~pos('REFUSED NO_KEY') > 0 & rcC = 1 & saidC~pos('REFUSED NO_KEY') > 0
keysIntact = fileSha(keyFile1) == keySha & modeOf(keyFile1) == keyMode & fileSha(k2) == k2sha & modeOf(k2) = '640'
leaks = ''
do o over outs
  if o~pos(key1) > 0 | o~pos(key2) > 0 then leaks = leaks 'output'
end
do n over .array~of(n1, n2)
  do f over filesIn(n~SECRETS)~union(filesIn(n~LOGS))
    if filespec('name', f) = 'zone.key' then iterate
    b = fileBytes(f)
    if b~pos(key1) > 0 | b~pos(key2) > 0 then leaks = leaks f
  end
end
call report 'BK13', refusals & keysIntact & leaks = '', refusals keysIntact leaks

/* ---- BK14: the log ---- */
logText = fileBytes(n1~LOGS || sep || 'cornerman-books.log')
need = .array~of('book sign zone draft', 'book check zone', 'draft lines' zoneBody~items 'sha256', 'REFUSED DRAFT_CHARACTER', 'WARNING EXPIRED', 'SIGNED digest', 'KEPT zone.book.prev.', 'REFUSED SERVICES_WOULD_BREAK')
missing = ''
do w over need
  if logText~pos(w) = 0 then missing = missing '['w']'
end
evidenceWords = .array~of('test hosting contract', 'test: placed in', 'test OAuth client', 'no attested location', 'wer-fixture')
leaked = ''
do w over evidenceWords
  if logText~pos(w) > 0 then leaked = leaked '['w']'
end
shaOk = logText~pos('draft lines' zoneBody~items 'sha256' .SHA256~new(zoneBody~makeString('L', '0a'x))~digest~lower) > 0
call report 'BK14', missing = '' & leaked = '' & shaOk, 'missing' missing 'leaked' leaked 'sha' shaOk

/* ---- BK15: a service started after the tool signed both books ---- */
n5 = svcNode('n5', 'london1', 'UKEU')
x = .ShKeyVault~writeMasterFile(n5~SECRETS || sep || 'zone.key')
t = tool(n5); rcZ = t~sign('zone', d1)
t = tool(n5); rcS = t~sign('services', draft('s1', svcBody, '0a'x))
z15 = .CmZoneFile~new(n5~SECRETS || sep || 'zone.book', n5~SECRETS || sep || 'zone.key')
s15 = .CmServiceBook~new(n5~SECRETS || sep || 'services.book', n5~SECRETS || sep || 'zone.key', z15)
svc = .ShCornerman~new(n5, .ShRecordedMailer~new, .ShRecordedTransport~new)
ok = rcZ = 0 & rcS = 0 & svc~doorsReady & logHas(n5, 'zone book' z15~digest~left(16)) & logHas(n5, 'services: book' s15~digest~left(16) 'deployments 2 refused 0')
call report 'BK15', ok, rcZ rcS svc~doorsReady logHas(n5, 'zone book' z15~digest~left(16)) logHas(n5, 'services: book' s15~digest~left(16))

exit 0

/* ---- helpers ---- */
dep: procedure
  use arg id, where, base, custody
  return 'DEPLOYMENT id=' || id 'adapter=openai-transcribe service=openai-audio provider=openai model=gpt-4o-transcribe family=openai revision=1 base=' || base -
    'node=NODE:model-openai-' || where 'endpoint=PROVIDER:openai-' || where 'workspace=WORKSPACE:openai-' || where 'route=ROUTE:https-openai-' || where -
    'tariff=6000/MINUTE maxBytes=26214400 latency=60000 languages=en-GB:en,fr-FR:fr custody=' || custody

node: procedure expose work sep
  use arg name
  c = .directory~new
  c~SECRETS = work || name || sep || 'secrets'
  c~LOGS = work || name || sep || 'logs'
  address system "mkdir -p '"c~SECRETS"' '"c~LOGS"'"
  return c

svcNode: procedure expose work sep holdDir here bridge
  use arg name, nodeName, zoneName
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~POLICIES = nodeDir || sep || 'policies'
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putBytes c~ROLEFILE, 'role=MAIN epoch=1 main=' || nodeName || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS || sep || k || '.key')
  end
  return c

tool: procedure expose outs
  /* a fresh tool per command, as each cornerman.rex run makes one */
  use arg c
  t = .CmBookToolProbe~new(c, outs)
  return t

draft: procedure expose work
  use arg name, lines, eol
  f = work || name
  call putBytes f, lines~makeString('L', eol) || eol
  return f

prevFiles: procedure expose sep
  use arg c, book
  res = .array~new
  do f over filesIn(c~SECRETS)
    n = filespec('name', f)
    if n~left(length(book) + 6) == book || '.prev.' then res~append(n)
  end
  return res

filesIn: procedure
  use arg dir
  call SysFileTree dir || '/*', 'f.', 'FO'
  s = .set~new
  do i = 1 to f.0
    s~put(f.i)
  end
  return s

fileBytes: procedure
  use arg f
  if \.File~new(f)~exists then return ''
  s = .stream~new(f)
  b = s~charIn(1, s~chars)
  s~close
  if b == .nil then return ''
  return b

putBytes: procedure
  use arg f, bytes
  call SysFileDelete f
  s = .stream~new(f)
  s~open('write replace')
  if bytes \== '' then s~charOut(bytes)
  s~close
  return

fileSha: procedure
  use arg f
  return .SHA256~new(fileBytes(f))~digest~lower

modeOf: procedure
  use arg f
  out = .array~new
  address system 'stat -c %a "'f'"' with output using (out) error using (.array~new)
  if out~items = 0 then return ''
  return out[1]~strip

logHas: procedure expose sep
  use arg c, text
  f = c~LOGS || sep || 'cornerman.log'
  if \.File~new(f)~exists then return 0
  do line over .stream~new(f)~arrayIn
    if line~pos(text) > 0 then return 1
  end
  return 0

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

/* the tool, with each command's result lines kept for BK13 */
::class CmBookToolProbe subclass CmBookTool
::method init
  expose kept
  use strict arg cfg, kept
  self~init:super(cfg)
::method check
  expose kept
  use strict arg kind
  r = self~check:super(kind)
  do l over self~out
    kept~append(l)
  end
  return r
::method sign
  expose kept
  use strict arg kind, draft, accept = .false
  r = self~sign:super(kind, draft, accept)
  do l over self~out
    kept~append(l)
  end
  return r

::requires "CornermanService.cls"
::requires "CornermanBooks.cls"
::requires "TestZones.cls"
