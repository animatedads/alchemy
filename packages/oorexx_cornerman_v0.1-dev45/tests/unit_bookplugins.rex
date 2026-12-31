/* unit_bookplugins.rex -- dev24, the operator's tool checks, signs and drafts plugins.book,
 * against the sealed expectations BP01-BP08 in tests/bookplugins/expected.txt (REQ-00013727).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-21 (credit corrected in dev25).
 * Usage: rexx tests/with_crypto.rex tests/unit_bookplugins.rex WORKDIR HOLDPKG BRIDGE
 * Nodes: b1 carries most of the battery; b2 holds a book with one byte changed; b3 has a key
 * its group can read; b4 has no key (draft only); b5 is a whole service started after the tool
 * signed its book (BP08). Every key and book is made in scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
fixA = here || 'tests' || sep || 'plugins' || sep || 'fixtures' || sep
fixB = here || 'tests' || sep || 'mcp' || sep || 'fixtures' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400
outs = .array~new          /* every tool's result lines, for BP07 */
HEADER = 'CORNERMAN-PLUGIN-BOOK 1'

b1 = node('b1')
key1 = .ShKeyVault~writeMasterFile(b1~SECRETS || sep || 'zone.key')
keyFile1 = b1~SECRETS || sep || 'zone.key'
keySha = fileSha(keyFile1)
call plug b1, fixA, 'echo'; call plug b1, fixA, 'other'; call plug b1, fixB, 'types'
book1 = b1~SECRETS || sep || 'plugins.book'
lEcho = lineFor(b1, 'echo', 'ON'); lOther = lineFor(b1, 'other', 'ON'); lTypes = lineFor(b1, 'types', 'ON')

/* ---- BP06: a draft from the folder: no key, nothing written; signing it unchanged succeeds ---- */
b4 = node('b4')
call plug b4, fixA, 'other'; call plug b4, fixB, 'types'; call plug b4, fixA, 'echo'
address system "mkdir -p '"b4~PLUGINS"/empty'"
before = listing(b4)
t = tool(b4); rcD = t~draft('plugins')
dl = t~draftLines
ok = rcD = 0 & dl~items = 4 & dl[1] == HEADER & dl[2] == lineFor(b4, 'echo', 'ON') & dl[3] == lineFor(b4, 'other', 'ON') & dl[4] == lineFor(b4, 'types', 'ON')
ok = ok & listing(b4) == before & \.File~new(b4~SECRETS || sep || 'zone.key')~exists
t = tool(b1); rcD1 = t~draft('plugins')
d0 = draft('p0', t~draftLines, '0a'x)
t = tool(b1); rcS0 = t~sign('plugins', d0)
said0 = t~out~makeString('L', ' | ')
bk0 = .CmPluginBook~new(book1, keyFile1)
ok = ok & rcD1 = 0 & rcS0 = 0 & bk0~ok & bk0~entries~items = 3 & said0~pos('SIGNED digest' bk0~digest~left(16) 'was none') > 0
call report 'BP06', ok, rcD dl~makeString('L', ' | ')~left(300) '|' rcS0 said0

/* ---- BP03: sign a draft; the body byte for byte; the earlier book kept; digests; restart ---- */
first = fileBytes(book1)
body2 = .array~of(HEADER, '# second revision', lEcho, lOther~changeStr('default=ON', 'default=OFF'), lTypes)
t = tool(b1); rc3 = t~sign('plugins', draft('p1', body2, '0a'x))
said3 = t~out~makeString('L', ' | ')
bk3 = .CmPluginBook~new(book1, keyFile1)
written = .stream~new(book1)~arrayIn
call stream book1, 'c', 'close'
same = written~items = body2~items + 1
if same then do i = 1 to body2~items
  if written[i] \== body2[i] then same = .false
end
kept = prevFiles(b1, 'plugins.book')
keptOk = kept~items = 1
if keptOk then keptOk = fileBytes(b1~SECRETS || sep || kept[1]) == first & kept[1]~length = 34 & kept[1]~right(1) == 'Z'
ok = rc3 = 0 & bk3~ok & same & keptOk & written[written~items]~word(1) == 'MAC'
ok = ok & said3~pos('SIGNED digest' bk3~digest~left(16) 'was' bk0~digest~left(16)) > 0 & said3~pos('KEPT' kept[1]) > 0 & said3~pos('book plugins RESTART') > 0
call report 'BP03', ok, rc3 same keptOk said3

/* ---- BP01: check a sound book ---- */
t = tool(b1); rc1 = t~check('plugins')
said1 = t~out~makeString('L', ' | ')
ok = rc1 = 0 & t~out[1] == 'book plugins OK digest' bk3~digest~left(16) & t~out[2] == 'book plugins count 3' & t~out~items = 5
ok = ok & t~out[3] == 'book plugins PLUGIN echo version 0.1 default ON manifest MATCH' & t~out[4] == 'book plugins PLUGIN other version 0.1 default OFF manifest MATCH' & t~out[5] == 'book plugins PLUGIN types version 0.1 default ON manifest MATCH'
call report 'BP01', ok, rc1 said1

/* ---- BP02: one byte changed ---- */
b2 = node('b2')
call putBytes b2~SECRETS || sep || 'zone.key', fileBytes(keyFile1)
address system "chmod 600 '"b2~SECRETS || sep || "zone.key'"
call plug b2, fixA, 'echo'; call plug b2, fixA, 'other'; call plug b2, fixB, 'types'
call putBytes b2~SECRETS || sep || 'plugins.book', fileBytes(book1)~changeStr('default=OFF', 'default=ON ')
t = tool(b2); rc2 = t~check('plugins')
said2 = t~out~makeString('L', ' | ')
call report 'BP02', rc2 = 1 & said2~pos('book plugins REFUSED plugins.book MAC does not verify') > 0 & said2~pos(' OK ') = 0, rc2 said2

/* ---- BP04: lines the service would refuse ---- */
call plug b1, fixA, 'ticket'
address system "mkdir -p '"b1~PLUGINS"/ghost'"
liveSha = fileSha(book1)
badSha = .array~of(HEADER, lEcho~changeStr(lEcho~word(4), 'manifest=' || copies('0', 64)), lOther, lTypes)
noMan = .array~of(HEADER, lEcho, 'PLUGIN id=ghost version=0.1 manifest=' || copies('a', 64) 'dir=ghost default=ON')
refMan = .array~of(HEADER, lEcho, lineFor(b1, 'ticket', 'ON'))
ok = .true
detail = ''
do c over .array~of(.array~of(badSha, 'MANIFEST_MISMATCH echo'), .array~of(noMan, 'NO_MANIFEST ghost'), .array~of(refMan, 'MANIFEST_REFUSED ticket'))
  t = tool(b1); rcA = t~sign('plugins', draft('p4', c[1], '0a'x))
  saidA = t~out~makeString('L', ' | ')
  one = rcA = 1 & saidA~pos('book plugins REFUSED' c[2]) > 0 & fileSha(book1) == liveSha & \.File~new(book1 || '.new')~exists & saidA~pos('SIGNED') = 0
  if \one then do; ok = .false; detail = detail '[' || rcA saidA || ']'; end
end
t = tool(b1); rcR = t~sign('plugins', draft('p4', refMan, '0a'x))
okWhy = t~out~makeString('L', ' | ')~pos('ticket: true') > 0
do c over .array~of(.array~of(badSha, 'MANIFEST_MISMATCH echo'), .array~of(noMan, 'NO_MANIFEST ghost'), .array~of(refMan, 'MANIFEST_REFUSED ticket'))
  t = tool(b1); rcA = t~sign('plugins', draft('p4', c[1], '0a'x), .true)
  saidA = t~out~makeString('L', ' | ')
  one = rcA = 0 & saidA~pos('book plugins WARNING' c[2]) > 0 & saidA~pos('SIGNED digest') > 0 & .CmPluginBook~new(book1, keyFile1)~ok
  if \one then do; ok = .false; detail = detail '{' || rcA saidA || '}'; end
end
t = tool(b1); rcBack = t~sign('plugins', draft('p1', body2, '0a'x))
t = tool(b1); rcChk = t~check('plugins')
call report 'BP04', ok & okWhy & rcBack = 0 & rcChk = 0, okWhy rcBack rcChk detail

/* ---- BP05: a control character; drafts the loader refuses ---- */
liveSha = fileSha(book1)
nPrev = prevFiles(b1, 'plugins.book')~items
tab = .array~of(HEADER, lEcho, lOther~changeStr(' dir=', '09'x || 'dir='), lTypes)
twice = .array~of(HEADER, lEcho, lOther, lEcho)
kind = .array~of(HEADER, lEcho, 'WIDGET id=x')
t = tool(b1); rcT = t~sign('plugins', draft('p5', tab, '0a'x)); saidT = t~out~makeString('L', ' | ')
t = tool(b1); rcW = t~sign('plugins', draft('p5', twice, '0a'x)); saidW = t~out~makeString('L', ' | ')
t = tool(b1); rcK = t~sign('plugins', draft('p5', kind, '0a'x)); saidK = t~out~makeString('L', ' | ')
ok = rcT = 1 & saidT~pos('REFUSED DRAFT_CHARACTER line 3 ') > 0 & rcW = 1 & saidW~pos('REFUSED line 4: plugin listed twice: echo') > 0 & rcK = 1 & saidK~pos('REFUSED line 3: unknown kind WIDGET') > 0
ok = ok & fileSha(book1) == liveSha & \.File~new(book1 || '.new')~exists & prevFiles(b1, 'plugins.book')~items = nPrev
call report 'BP05', ok, rcT saidT '|' rcW saidW '|' rcK saidK

/* ---- BP07: the key, the log ---- */
b3 = node('b3')
key3 = .ShKeyVault~writeMasterFile(b3~SECRETS || sep || 'zone.key')
address system "chmod 640 '"b3~SECRETS || sep || "zone.key'"
call plug b3, fixA, 'echo'
t = tool(b3); rcA = t~check('plugins'); saidA = t~out~makeString('L', ' | ')
t = tool(b3); rcB = t~sign('plugins', draft('p7', .array~of(HEADER, lineFor(b3, 'echo', 'ON')), '0a'x)); saidB = t~out~makeString('L', ' | ')
refusals = rcA = 1 & saidA~pos('REFUSED KEY_MODE') > 0 & rcB = 1 & saidB~pos('REFUSED KEY_MODE') > 0 & \.File~new(b3~SECRETS || sep || 'plugins.book')~exists
leaks = ''
do o over outs
  if o~pos(key1) > 0 | o~pos(key3) > 0 then leaks = leaks 'output'
end
do n over .array~of(b1, b2, b3, b4)
  do f over filesIn(n~SECRETS)~union(filesIn(n~LOGS))
    if filespec('name', f) = 'zone.key' then iterate
    b = fileBytes(f)
    if b~pos(key1) > 0 | b~pos(key3) > 0 then leaks = leaks f
  end
end
logText = fileBytes(b1~LOGS || sep || 'cornerman-books.log')
missing = ''
do w over .array~of('book sign plugins draft', 'book check plugins', 'book draft plugins lines 4', 'draft lines 5 sha256' .SHA256~new(body2~makeString('L', '0a'x))~digest~lower, 'SIGNED digest', 'KEPT plugins.book.prev.', 'REFUSED MANIFEST_MISMATCH echo', 'WARNING NO_MANIFEST ghost', 'REFUSED DRAFT_CHARACTER')
  if logText~pos(w) = 0 then missing = missing '[' || w || ']'
end
call report 'BP07', refusals & leaks = '' & missing = '' & fileSha(keyFile1) == keySha, refusals 'leaks' leaks 'missing' missing

/* ---- BP08: a service started after the tool signed the book ---- */
keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client')
b5 = config('b5', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(b5~SECRETS, 'newyork1', 'US', clients)
call plug b5, fixA, 'echo'; call plug b5, fixA, 'other'; call plug b5, fixB, 'types'
t = tool(b5); rcD5 = t~draft('plugins')
t2 = tool(b5); rcS5 = t2~sign('plugins', draft('p8', t~draftLines, '0a'x))
mailer = .ShRecordedMailer~new
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
svc = .ShCornerman~new(b5, mailer, .ShRecordedTransport~new)
svc~oauth~fetcher = fetch
sid = signIn(svc, mailer, 'tom@example.test')
at = token(svc, sid, CID, RURI, RES)
names = listNames(svc, at)
ok = rcD5 = 0 & rcS5 = 0 & stateOf(svc, 'echo')[1] == 'AVAILABLE' & stateOf(svc, 'other')[1] == 'AVAILABLE' & stateOf(svc, 'types')[1] == 'AVAILABLE'
ok = ok & names~pos(' echo.say ') > 0 & names~pos(' other.get ') > 0 & names~pos(' types.show ') > 0
say 'VERSION CmBookTool' .CmBookTool~module_version      /* PV02 reads this line (run_tests.sh) */
call report 'BP08', ok, rcD5 rcS5 stateOf(svc, 'echo')~makeString('L', ' ') names~right(120)
exit 0

/* ---- helpers ---- */
node: procedure expose work sep
  use arg name
  c = .directory~new
  c~ROOT = work || name || sep || 'state'
  c~SECRETS = work || name || sep || 'secrets'
  c~LOGS = work || name || sep || 'logs'
  c~PLUGINS = work || name || sep || 'plugins'
  address system "mkdir -p '"c~SECRETS"' '"c~LOGS"' '"c~PLUGINS"'"
  return c

plug: procedure
  use arg c, from, dir
  address system "mkdir -p '"c~PLUGINS"' && cp -r '"from || dir"' '"c~PLUGINS"/'"
  return

lineFor: procedure expose sep
  use arg c, dir, def
  mf = c~PLUGINS || sep || dir || sep || 'cornerman.plugin.json'
  m = .json~fromJson(fileBytes(mf))
  return 'PLUGIN id=' || m['id'] 'version=' || m['version'] 'manifest=' || fileSha(mf) 'dir=' || dir 'default=' || def

listing: procedure
  use arg c
  call SysFileTree c~SECRETS || '/*', 's.', 'FSL'
  call SysFileTree c~PLUGINS || '/*', 'p.', 'BSL'
  out = ''
  do i = 1 to s.0; out = out || s.i || '0a'x; end
  do i = 1 to p.0; out = out || p.i || '0a'x; end
  return out

tool: procedure expose outs
  use arg c
  return .CmBookToolProbe~new(c, outs)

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

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

listNames: procedure
  use arg svc, at
  return namesOf(svc~mcpTools(hdr(at)))

namesOf: procedure
  use arg l
  if \l~isA(.directory) | \l~hasIndex('tools') then return ''
  out = ''
  do t over l['tools']
    out = out t['name']
  end
  return out' '

token: procedure expose verifier
  use arg svc, s, client, ruri, res
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', res, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', res))
  return t~BODY['access_token']

config:
  use arg name, roleLine, nodeName, zoneName, policyDir
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~PLUGINS = nodeDir || sep || 'plugins'
  c~POLICIES = policyDir
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  call mkdir nodeDir
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"keys"/oauth.key' '"c~SECRETS"/'"
  return c

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

hdr: procedure
  use arg tok
  d = .directory~new
  d['Authorization'] = 'Bearer' tok
  return d

qp: procedure
  use arg loc, name
  parse var loc . '?' q
  do p over q~makeArray('&')
    parse var p k '=' v
    if k = name then return .AuthUriCodec~decodeComponent(v)
  end
  return ''

mkdir: procedure
  use arg d
  address system "mkdir -p '"d"'"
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

fileText: procedure
  use arg f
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

/* the tool, with each command's result lines kept for BP07 */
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
::method draft
  expose kept
  use strict arg kind
  r = self~draft:super(kind)
  do l over self~out
    kept~append(l)
  end
  do l over self~draftLines
    kept~append(l)
  end
  return r

::class RecordedFetcher
::attribute calls
::method init
  expose docs
  docs = .directory~new
  self~calls = 0
::method put
  expose docs
  use strict arg url, status, body
  d = .directory~new
  d~STATUS = status
  d~BODY = body
  d~MAXAGE = 3600
  docs[url] = d
::method get
  expose docs
  use strict arg url
  self~calls = self~calls + 1
  if docs~hasIndex(url) then return docs[url]
  d = .directory~new
  d~STATUS = 404
  d~BODY = ''
  return d

::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "CornermanBooks.cls"
::requires "json.cls"
