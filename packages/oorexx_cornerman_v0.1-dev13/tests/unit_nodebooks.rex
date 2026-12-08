/* unit_nodebooks.rex -- dev12, the per-node zone.book script
 * (tools/cornerman_books_node.rex) against the sealed expectations NB01-NB16
 * in tests/nodebooks/expected.txt (REQ-00008757). NB17 is run_tests.sh's own.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-08.
 * Usage: rexx tests/with_crypto.rex tests/unit_nodebooks.rex WORKDIR HOLDPKG BRIDGE
 * The script is run as an operator runs it, as its own process, against a
 * scratch checkout built here: a copy of this package plus links to the kit
 * packages in $ALCHEMY_REPO_ROOT. Every key and book is scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
if repo = '' then repo = here'..'sep'..'
outs = .array~new                 /* every run's output, for NB12 */
keys = .array~new                 /* (file, hex, sha, mode) for NB12 */
rexxBin = firstLine('command -v rexx')
today = .DateTime~new~utcIsoDate~left(10)

/* ---- the scratch checkout ---- */
co = work'checkout'
address system 'mkdir -p "'co'/packages"'
pkgName = 'oorexx_cornerman_v0.1-dev13'   /* the script knows a package by this name */
address system 'cp -R "'here'." "'co'/packages/'pkgName'"'
do line over .stream~new(here'integration.json')~arrayIn
  line = line~strip
  if line~pos('"${REPO_ROOT}/packages/') = 1 then do
    parse var line '"${REPO_ROOT}/packages/' name '/' .
    parse var name name '"' .
    if name <> pkgName then if \.File~new(co'/packages/'name)~exists then address system 'ln -s "'repo'/packages/'name'" "'co'/packages/'name'"'
  end
end
if .File~new(repo'/packages/oorexx_cornerman_v0.1-dev11')~isDirectory then address system 'ln -s "'repo'/packages/oorexx_cornerman_v0.1-dev11" "'co'/packages/oorexx_cornerman_v0.1-dev11"'
script = co'/packages/'pkgName'/tools/cornerman_books_node.rex'
loose = work'loose'
address system 'mkdir -p "'loose'"'
address system 'cp "'script'" "'loose'/cornerman_books_node.rex"'
looseScript = loose'/cornerman_books_node.rex'

/* ---- NB01: no checkout; a checkout missing a kit directory ---- */
f = facts('nb01', 'newyork1', 'US', 'US', work'nb01/secrets')
r1 = run(looseScript, f '--repo' work'nowhere', '')
broken = work'broken'
address system 'mkdir -p "'broken'/packages"; cp -R "'co'/packages/'pkgName'" "'broken'/packages/"'
r2 = run(looseScript, f '--repo' broken, '')
ok = r1~rc = 1 & r1~text~pos('STOP no alchemy checkout found') > 0 & r2~rc = 1 & r2~text~pos('STOP missing kit directory') > 0 & \.File~new(work'nb01')~exists
call report 'NB01', ok, r1~rc r2~rc r1~text~left(200) '/' r2~text~left(200)

/* ---- NB02: inside a package; copied out with --repo ---- */
blank = work'blank.facts'
call putLines blank, .array~of('node=', 'zone=US')
r1 = run(script, blank, '')
r2 = run(looseScript, blank '--repo' co, '')
ok = r1~text~pos('PASS checkout' co) > 0 & r1~text~pos('PASS package ' co'/packages/'pkgName) > 0
ok = ok & r2~text~pos('PASS package ' co'/packages/'pkgName) > 0
call report 'NB02', ok, r1~text~left(300) '/' r2~text~left(300)

/* ---- NB03: facts refused ---- */
cases = .array~new
cases~append(.array~of('blank node', .array~of('node=', 'zone=US', 'country=US', 'provider=p', 'evidence=e', 'expires=2030-01-01'), 'node is not filled in'))
cases~append(.array~of('blank evidence', .array~of('node=n1', 'zone=US', 'country=US', 'provider=p', 'expires=2030-01-01'), 'evidence is not filled in'))
cases~append(.array~of('zone', .array~of('node=n1', 'zone=EU', 'country=DE', 'provider=p', 'evidence=e', 'expires=2030-01-01'), 'zone must be US or UKEU'))
cases~append(.array~of('ukeu country', .array~of('node=n1', 'zone=UKEU', 'country=US', 'provider=p', 'evidence=e', 'expires=2030-01-01'), 'must be in the UK or the EU'))
cases~append(.array~of('past', .array~of('node=n1', 'zone=US', 'country=US', 'provider=p', 'evidence=e', 'expires=2020-01-01'), 'is already past'))
cases~append(.array~of('not a date', .array~of('node=n1', 'zone=US', 'country=US', 'provider=p', 'evidence=e', 'expires=next year'), 'must be a date YYYY-MM-DD'))
cases~append(.array~of('node chars', .array~of('node=n_1', 'zone=US', 'country=US', 'provider=p', 'evidence=e', 'expires=2030-01-01'), 'node must be letters, digits and -'))
cases~append(.array~of('client words', .array~of('node=n1', 'zone=US', 'country=US', 'provider=p', 'evidence=e', 'expires=2030-01-01', 'client=claude.ai US'), 'client= needs HOST COUNTRIES EVIDENCE'))
cases~append(.array~of('model words', .array~of('node=n1', 'zone=US', 'country=US', 'provider=p', 'evidence=e', 'expires=2030-01-01', 'model=openai'), 'model= needs PROVIDERID COUNTRIES EVIDENCE'))
bad = ''
do c over cases
  lines = c[2]~section(1)
  lines~append('secrets='work'nb03/secrets')
  lines~append('logs='work'nb03/logs')
  ff = work'nb03.facts'
  call putLines ff, lines
  r = run(script, ff, '')
  if r~rc \= 1 | r~text~pos('STOP facts file') = 0 | r~text~pos(c[3]) = 0 then bad = bad '['c[1]':' r~rc r~text~right(120)']'
end
if .File~new(work'nb03')~exists then bad = bad '[something written]'
call report 'NB03', bad = '', bad

/* ---- NB04: no secrets directory ---- */
f = facts('nb04', 'newyork1', 'US', 'US', work'nb04/secrets')
r = run(script, f, '')
lines = r~text~makeArray('0a'x)
ok = r~rc = 1 & r~text~pos('STOP no secrets directory') > 0 & hasLine(lines, 'mkdir -p' work'nb04/secrets') & hasLine(lines, 'chmod 700' work'nb04/secrets')
call report 'NB04', ok, r~rc r~text~right(300)

/* ---- NB05: no key; a key readable by others ---- */
sec5 = work'nb05/secrets'
address system 'mkdir -p "'sec5'"; chmod 700 "'sec5'"'
f = facts('nb05', 'newyork1', 'US', 'US', sec5)
rA = run(script, f, '')
la = rA~text~makeArray('0a'x)
k5 = sec5'/zone.key'
okA = rA~rc = 1 & rA~text~pos('STOP NO_KEY') > 0 & hasLine(la, 'umask 077') & hasLine(la, 'openssl rand -hex 32 >' k5) & hasLine(la, 'chmod 600' k5) & \.File~new(k5)~exists
call newKey k5
address system 'chmod 644 "'k5'"'
keys[keys~items][4] = '644'
rB = run(script, f, '')
okB = rB~rc = 1 & rB~text~pos('STOP KEY_MODE') > 0 & hasLine(rB~text~makeArray('0a'x), 'chmod 600' k5)
call report 'NB05', okA & okB, rA~rc rA~text~right(250) '/' rB~rc rB~text~right(150)

/* ---- NB06: the draft, line for line (answered no, so the draft stays) ---- */
sec6 = scratchNode('nb06')
f = facts('nb06', 'newyork1', 'US', 'US', sec6)
r = run(script, f, 'no')
got = readLines(sec6'/zone.book.draft')
e = .DateTime~fromIsoDate('2030-06-30T00:00:00.000000')~ticks + 86399
ev = 'scratch evidence for nb06'
want = .array~of('CORNERMAN-ZONE-BOOK 1', '#2', '#3', 'ZONE UKEU EUUK', 'ZONE US GLOBAL', 'ROLE CORNERMAN.COMPANY.ADMIN GLOBAL', 'ROLE CORNERMAN.USER GLOBAL', 'ROLE CORNERMAN.USER.READONLY GLOBAL', 'DOMAIN CORNERMAN.MCP GLOBAL', 'DOMAIN CORNERMAN.WEB GLOBAL', -
  'THIS NODE:newyork1 PROVIDER:prov-newyork1 WORKSPACE:newyork1-state ROUTE:https-newyork1 US', -
  'ENDPOINT NODE:newyork1 US' e ev, 'ENDPOINT PROVIDER:prov-newyork1 US' e ev, 'ENDPOINT WORKSPACE:newyork1-state US' e 'the state volume on newyork1;' ev, 'ENDPOINT ROUTE:https-newyork1 US' e 'TLS to newyork1.rasenfalcon.com;' ev, 'ENDPOINT RECIPIENT:UNDECLARED ANY' e 'no attested location')
diffs = compareDraft(got, want, 'newyork1', 'nb06.facts', '2030-06-30')
/* UKEU: admin EUUK; admin_countries= overrides; client= and model= */
sec6b = scratchNode('nb06b')
f = facts('nb06b', 'london1', 'UKEU', 'GB', sec6b, .array~of('client=claude.ai US attested by scratch', 'model=openai US scratch placement'))
r = run(script, f, 'no')
gotB = readLines(sec6b'/zone.book.draft')
wantB = want~section(1)
do i = 1 to wantB~items
  wantB[i] = wantB[i]~changeStr('newyork1', 'london1')~changeStr('nb06', 'nb06b')
  if wantB[i]~word(1) = 'ENDPOINT' then if wantB[i]~word(2) \= 'RECIPIENT:UNDECLARED' then wantB[i] = wantB[i]~subword(1, 2) 'GB' wantB[i]~subword(4)
end
wantB[6] = 'ROLE CORNERMAN.COMPANY.ADMIN EUUK'
wantB[11] = 'THIS NODE:london1 PROVIDER:prov-london1 WORKSPACE:london1-state ROUTE:https-london1 UKEU'
wantB~append('ENDPOINT RECIPIENT:CLIENT:claude.ai US' e 'attested by scratch')
wantB~append('MODEL openai NODE:model-openai PROVIDER:openai WORKSPACE:openai-api ROUTE:https-openai')
do id over .array~of('NODE:model-openai', 'PROVIDER:openai', 'WORKSPACE:openai-api', 'ROUTE:https-openai')
  wantB~append('ENDPOINT' id 'US' e 'scratch placement')
end
diffs = diffs compareDraft(gotB, wantB, 'london1', 'nb06b.facts', '2030-06-30')
sec6c = scratchNode('nb06c')
f = facts('nb06c', 'newyork1', 'US', 'US', sec6c, .array~of('admin_countries=EUUK'))
r = run(script, f, 'no')
gotC = readLines(sec6c'/zone.book.draft')
if gotC~items < 6 then diffs = diffs '[admin override: no draft]'
else if gotC[6] \== 'ROLE CORNERMAN.COMPANY.ADMIN EUUK' then diffs = diffs '[admin override:' gotC[6]']'
call report 'NB06', diffs~strip = '', diffs

/* ---- NB07: any answer but yes ---- */
sec7 = scratchNode('nb07')
f = facts('nb07', 'newyork1', 'US', 'US', sec7)
r = run(script, f, 'yes please')
ok = r~rc = 1 & r~text~pos('STOP not signed') > 0 & \.File~new(sec7'/zone.book')~exists & .File~new(sec7'/zone.book.draft')~exists & modeOf(sec7'/zone.book.draft') = '600'
call report 'NB07', ok, r~rc r~text~right(200)

/* ---- NB08: yes, typed and --yes ---- */
rA = run(script, f, 'yes')
zA = .CmZoneFile~new(sec7'/zone.book', sec7'/zone.key')
bodyOk = zA~ok
if bodyOk then do
  wrote = readLines(sec7'/zone.book')
  bodyOk = wrote~items = 17 & wrote[11]~word(2) = 'NODE:newyork1'
end
okA = rA~rc = 0 & zA~ok & bodyOk & rA~text~pos('DONE newyork1') > 0 & rA~text~pos('book zone OK digest' zA~digest~left(16)) > 0 & \.File~new(sec7'/zone.book.draft')~exists
sec8 = scratchNode('nb08')
f8 = facts('nb08', 'newyork1', 'US', 'US', sec8)
rB = run(script, f8 '--yes', '')
okB = rB~rc = 0 & .CmZoneFile~new(sec8'/zone.book', sec8'/zone.key')~ok & rB~text~pos('DONE newyork1') > 0
call report 'NB08', okA & okB, rA~rc rA~text~right(200) '/' rB~rc rB~text~right(120)

/* ---- NB09: a second run with one fact changed ---- */
f9 = facts('nb07', 'newyork1', 'US', 'US', sec7, .array~of(), '2030-07-31')
r = run(script, f9, 'yes')
kept = .array~new
call SysFileTree sec7'/zone.book.prev.*', 'p.', 'FO'
ok = r~rc = 0 & r~text~pos('changes against the live zone.book') > 0 & r~text~pos('-ENDPOINT NODE:newyork1 US' e) > 0 & p.0 = 1
call report 'NB09', ok, r~rc p.0 r~text~left(200)

/* ---- NB10: the tool refuses (a live services.book would break) ---- */
sec10 = scratchNode('nb10')
f10 = facts('nb10', 'newyork1', 'US', 'US', sec10, .array~of('model=openai US scratch placement'))
r = run(script, f10 '--yes', '')
cust = 'EGRESS:US,TRANSIT:US,PROCESS:US,RESULT:US,STORAGE:NONE,LOG:US,FALLBACK:NONE,SUBPROCESSOR:NONE,CONTROL:US,BACKUP:NONE,SUPPORT:US'
svcLines = .array~of('CORNERMAN-SERVICE-BOOK 1', 'DEPLOYMENT id=openai-transcribe-us adapter=openai-transcribe service=openai-audio provider=openai model=gpt-4o-transcribe family=openai revision=1 base=https://api.openai.example node=NODE:model-openai endpoint=PROVIDER:openai workspace=WORKSPACE:openai-api route=ROUTE:https-openai tariff=6000/MINUTE maxBytes=26214400 latency=60000 languages=en-GB:en custody='cust, 'EVIDENCE id=openai-transcribe-us quality=950 samples=40 independent=1 evidence=scratch expires='e)
call putLines work'nb10.services', svcLines
c10 = .directory~new
c10~SECRETS = sec10
c10~LOGS = work'nb10/logs'
t = .CmBookTool~new(c10)
rs = t~sign('services', work'nb10.services')
before = fileSha(sec10'/zone.book')
f10b = facts('nb10', 'newyork1', 'US', 'US', sec10)
r = run(script, f10b '--yes', '')
ok = rs = 0 & r~rc = 1 & r~text~pos('SERVICES_WOULD_BREAK openai-transcribe-us') > 0 & fileSha(sec10'/zone.book') == before
call report 'NB10', ok, rs r~rc r~text~right(250)

/* ---- NB11: a service on a script-signed book, US and UKEU ---- */
res = ''
do n over .array~of(.array~of('nb11us', 'newyork1', 'US', 'US'), .array~of('nb11uk', 'london1', 'UKEU', 'GB'))
  c = svcNode(n[1], n[2], n[3])
  f = facts(n[1], n[2], n[3], n[4], c~SECRETS)
  r = run(script, f '--yes', '')
  z = .CmZoneFile~new(c~SECRETS'/zone.book', c~SECRETS'/zone.key')
  svc = .ShCornerman~new(c, .ShRecordedMailer~new, .ShRecordedTransport~new)
  one = r~rc = 0 & z~ok & svc~doorsReady & logHas(c, 'zone book' z~digest~left(16))
  if \one then res = res '['n[1] r~rc z~ok svc~doorsReady']'
end
call report 'NB11', res = '', res

/* ---- NB14: by full path, rexx not on PATH ---- */
sec14 = scratchNode('nb14')
f = facts('nb14', 'newyork1', 'US', 'US', sec14)
r = run(script, f '--yes', '', 'env PATH=/usr/bin:/bin' rexxBin)
ok = r~rc = 0 & r~text~space~pos('PASS rexx' rexxBin) > 0 & r~text~pos('DONE newyork1') > 0
call report 'NB14', ok, rexxBin r~rc r~text~left(300)

/* ---- NB15: facts/newyork1.facts as shipped ---- */
sec15 = scratchNode('nb15')
shipped = readLines(here'facts/newyork1.facts')
shipped~append('secrets='sec15)
shipped~append('logs='work'nb15/logs')
call putLines work'nb15.facts', shipped
r = run(script, work'nb15.facts --yes', '')
ok = r~rc = 0 & r~text~pos('DONE newyork1') > 0 & r~text~pos('earliest expiry 2027-11-26') > 0
call report 'NB15', ok, r~rc r~text~right(250)

/* ---- NB16: the console, superseding DZ14's byte-for-byte clause ---- */
csrc = readLines(here'CornermanConsole.cls')
dev8 = repo'/packages/oorexx_cornerman_v0.1-dev8/CornermanConsole.cls'
stripped = .array~new
do l over csrc
  if l~strip~left(18) \== '::constant module_' then stripped~append(l)
end
same = 0
if .File~new(dev8)~exists then same = .SHA256~new(stripped~makeString('L', '0a'x) || '0a'x)~digest = .SHA256~new(fileBytes(dev8))~digest
ok = same = 1 & csrc~items = stripped~items + 2 & csrc[24] = '::constant module_version "0.1-dev8"' & csrc[25] = '::constant module_lastChanged "2026-12-07"'
ok = ok & csrc[106]~pos('dispatchSemanticAction:super') > 0 & csrc[108]~pos('dispatchSemanticAction:super') > 0
ok = ok & .CmAdminConsole~module_version = '0.1-dev8' & .CmAdminConsole~module_lastChanged = '2026-12-07'
mv = .array~new
address system 'rexx "'here'tests/module_versions.rex" "'here'"' with output using (mv) error using (mv)
mvText = mv~makeString('L', ' ')
ok = ok & mvText~pos('MV PASS') > 0 & mvText~pos(', 0 held') > 0 & mvText~pos('MV HELD') = 0
call report 'NB16', ok, same csrc[24] mvText~left(200)

/* ---- NB12 and NB13, over everything above ---- */
leaks = ''
do k over keys
  do o over outs
    if o~pos(k[2]) > 0 then leaks = leaks '[output]'
  end
end
call SysFileTree work'*', 'a.', 'FOS'
do i = 1 to a.0
  if filespec('name', a.i) = 'zone.key' then iterate
  if a.i~pos(co'/') = 1 | a.i~pos(loose'/') = 1 then iterate
  b = fileBytes(a.i)
  do k over keys
    if b~pos(k[2]) > 0 then leaks = leaks '['a.i']'
  end
end
intact = ''
do k over keys
  if fileSha(k[1]) \== k[3] | modeOf(k[1]) \== k[4] then intact = intact '['k[1]']'
end
call report 'NB12', leaks = '' & intact = '', 'leaks' leaks 'changed' intact
logText = fileBytes(work'nb07/logs/cornerman-books.log')
need = .array~of('cornerman_books_node: node newyork1 zone US facts' work'nb07.facts', 'PASS zone.key present', 'draft written' sec7'/zone.book.draft lines 16', 'STOP not signed: the operator answered yes please', 'operator confirmed signing for newyork1', 'book zone SIGNED digest', 'book zone OK digest')
missing = ''
do w over need
  if logText~pos(w) = 0 then missing = missing '['w']'
end
call report 'NB13', missing = '', missing

exit 0

/* ---- helpers ---- */
run: procedure expose outs rexxBin
  /* the script as its own process; answer goes to its standard input */
  use arg scriptFile, args, answer, launcher = (rexxBin)
  inp = .array~new
  if answer <> '' then inp~append(answer)
  out = .array~new
  address system launcher '"'scriptFile'"' args with input using (inp) output using (out) error using (out)
  r = .directory~new
  r~rc = rc
  r~text = out~makeString('L', '0a'x)
  outs~append(r~text)
  return r

facts: procedure expose work
  use arg name, node, zone, country, secrets, extra = (.array~new), expires = '2030-06-30'
  l = .array~of('node='node, 'zone='zone, 'country='country, 'provider=prov-'node, 'evidence=scratch evidence for' name, 'expires='expires, 'secrets='secrets, 'logs='work || name'/logs')
  do x over extra
    l~append(x)
  end
  f = work || name'.facts'
  call putLines f, l
  return f

scratchNode: procedure expose work keys
  use arg name
  s = work || name'/secrets'
  address system 'mkdir -p "'s'"; chmod 700 "'s'"'
  call newKey s'/zone.key'
  return s

newKey: procedure expose keys
  /* a scratch key, as the operator would make one */
  use arg f
  hex = .ShKeyVault~writeMasterFile(f)
  address system 'chmod 600 "'f'"'
  keys~append(.array~of(f, hex, fileSha(f), '600'))
  return

svcNode: procedure expose work holdDir here bridge keys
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
  call putLines c~ROLEFILE, .array~of('role=MAIN epoch=1 main='nodeName)
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  call newKey c~SECRETS'/zone.key'
  return c

compareDraft: procedure
  use arg got, want, node, factsName, date
  d = ''
  if got~items \= want~items then return '['node': lines' got~items 'not' want~items']'
  do i = 1 to want~items
    select
      when want[i] = '#2' then do
        if got[i]~word(1) \== '#' | got[i]~pos(node'.rasenfalcon.com') = 0 | got[i]~pos(factsName) = 0 then d = d '['node' line 2:' got[i]']'
      end
      when want[i] = '#3' then do
        if got[i]~word(1) \== '#' | got[i]~pos('expiry' date 'end of day UTC') = 0 then d = d '['node' line 3:' got[i]']'
      end
      otherwise if got[i] \== want[i] then d = d '['node' line' i':' got[i] '<>' want[i]']'
    end
  end
  return d

hasLine: procedure
  use arg lines, text
  do l over lines
    if l == text then return 1
  end
  return 0

readLines: procedure
  use arg f
  if \.File~new(f)~exists then return .array~new
  a = .stream~new(f)~arrayIn
  call stream f, 'c', 'close'
  return a

putLines: procedure
  use arg f, lines
  call SysFileDelete f
  s = .stream~new(f)
  s~open('write replace')
  do l over lines
    s~lineOut(l)
  end
  s~close
  return

fileBytes: procedure
  use arg f
  if \.File~new(f)~exists then return ''
  s = .stream~new(f)
  b = s~charIn(1, s~chars)
  s~close
  if b == .nil then return ''
  return b

fileSha: procedure
  use arg f
  return .SHA256~new(fileBytes(f))~digest~lower

modeOf: procedure
  use arg f
  out = .array~new
  address system 'stat -c %a "'f'"' with output using (out) error using (.array~new)
  if out~items = 0 then return ''
  return out[1]~strip

firstLine: procedure
  use arg cmd
  out = .array~new
  address system cmd with output using (out) error using (.array~new)
  if out~items = 0 then return 'rexx'
  return out[1]~strip

logHas: procedure
  use arg c, text
  f = c~LOGS'/cornerman.log'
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

::requires "CornermanService.cls"
::requires "CornermanBooks.cls"
::requires "CornermanConsole.cls"
