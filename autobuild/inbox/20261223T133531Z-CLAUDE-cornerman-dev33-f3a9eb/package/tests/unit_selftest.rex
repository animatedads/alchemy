/* unit_selftest.rex -- dev27, the selftest command and the MI manifest, against the sealed expectations
 * ST01-ST11 in tests/selftest/expected.txt (REQ-00013929). Architecture: Tom Dyer. Code: Claude (Fable 5.2).
 * Usage: rexx tests/with_crypto.rex tests/unit_selftest.rex WORKDIR HOLDPKG BRIDGE
 * Each case makes its own node with scratch keys. No service is started.
 * Prints one line per id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
fix = here || 'tests' || sep || 'plugins' || sep || 'fixtures' || sep
fix2 = here || 'tests' || sep || 'listener' || sep || 'fixtures' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
CID2 = 'https://other.example.com/oauth/client.json'; RURI2 = 'https://other.example.com/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400
V26 = '2026-07-28'; V25B = '2025-11-25'; V25A = '2025-06-18'

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE')
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client', 'ENDPOINT RECIPIENT:CLIENT:other.example.com US' later 'test client')

REQ = .array~of('vault.key', 'zone.key', 'zone.book', 'attribution.key', 'access.key', 'oauth.key')
nodeNo = 0
allOut = .array~new

/* ---- ST01 ---- */
c = node()
before = listing(c~ROOT)
t = run(c)
o = t~out~makeString('L', ' | ')
ok = t~exitCode = 0 & t~out[t~out~items] == 'selftest OK' & o~pos('selftest FAIL') = 0
do w over .array~of('PASS version ' || .ShCornerman~VERSION, 'PASS crypto', 'PASS config node newyork1 zone US', 'PASS book zone digest', 'PASS state', 'PASS logs')
  if o~pos('selftest' w) = 0 then ok = .false
end
do s over REQ
  if o~pos('selftest PASS secret' s) = 0 then ok = .false
end
call report 'ST01', ok, t~exitCode o

/* ---- ST06 (the sound node's root is as it was) and ST07's PASS line ---- */
st6a = listing(c~ROOT) == before & o~pos('selftest PASS state sqlite journal_mode wal, file replaced by rename') > 0
fileRoot = node()
address system "rm -rf '"fileRoot~ROOT"'; echo x > '"fileRoot~ROOT"'"
t = run(fileRoot)
st12 = st6a
call report 'ST12', st12, o~left(10)
call report 'ST06', st6a & t~exitCode = 1 & t~out~makeString('L', ' | ')~pos('selftest FAIL state root is not a folder') > 0, st6a t~out~makeString('L', ' | ')~right(300)
c7 = node(); c7~BRIDGE = work || 'no-such-bridge.json'
t = run(c7); o7 = t~out~makeString('L', ' | ')
call report 'ST07', o~pos('selftest PASS crypto foreign.openssl.crypto') > 0 & t~exitCode = 1 & o7~pos('selftest FAIL crypto') > 0 & o7~pos('PASS crypto') = 0, o7~left(300)

/* ---- ST02 ---- */
ok = .true; det = ''
do s over REQ
  c = node()
  call SysFileDelete c~SECRETS || sep || s
  t = run(c); o = t~out~makeString('L', ' | ')
  if t~exitCode \= 1 | o~pos('selftest FAIL secret' s 'missing') = 0 | t~out[t~out~items]~left(16) \== 'selftest FAILED ' | t~out[t~out~items]~word(3) < 1 then do; ok = .false; det = det s t~exitCode; end
end
call report 'ST02', ok, det

/* ---- ST03 ---- */
ok = .true; det = ''
do s over REQ
  c = node()
  address system "chmod 640 '"c~SECRETS || sep || s"'"
  t = run(c); o = t~out~makeString('L', ' | ')
  if s == 'zone.book' then one = t~exitCode = 0
  else one = t~exitCode = 1 & o~pos('selftest FAIL secret' s 'KEY_MODE') > 0
  if \one then do; ok = .false; det = det s t~exitCode; end
end
c = node()
address system "chmod 644 '"c~SECRETS || sep || "zone.book'"
t = run(c)
call report 'ST03', ok & t~exitCode = 0, det t~exitCode

/* ---- ST04 ---- */
c = node()
f = c~SECRETS || sep || 'zone.book'
text = fileText(f)
call SysFileDelete f
call charout f, text~changeStr('newyork1', 'newyorkX'); call charout f
t = run(c); o1 = t~out~makeString('L', ' | ')
other = node('boston1')
t2 = run(other); o2 = t2~out~makeString('L', ' | ')
ok = t~exitCode = 1 & o1~pos('selftest FAIL book zone') > 0 & o1~pos('does not verify') > 0
ok = ok & t2~exitCode = 1 & o2~pos('selftest FAIL book zone the book is signed for node boston1 and the config says node newyork1') > 0
call report 'ST04', ok, o1~right(200) '||' o2~right(260)

/* ---- ST05 ---- */
c = node()
do s over .array~of('statement.key', 'transfer.key')
  call SysFileDelete c~SECRETS || sep || s
end
t = run(c); o = t~out~makeString('L', ' | ')
ok = t~exitCode = 0
do s over .array~of('statement.key', 'transfer.key', 'services.book', 'plugins.book', 'mail.key', 'mail.crt')
  if o~pos('selftest NOTE' s 'absent (optional)') = 0 then ok = .false
end
call charout c~SECRETS || sep || 'plugins.book', 'CORNERMAN-PLUGIN-BOOK 1' || '0a'x || 'MAC ' || copies('0', 128) || '0a'x; call charout c~SECRETS || sep || 'plugins.book'
t = run(c); o5 = t~out~makeString('L', ' | ')
call report 'ST05', ok & t~exitCode = 1 & o5~pos('selftest FAIL book plugins') > 0, o~left(200) '||' o5~right(200)

/* ---- ST08 ---- */
crt = work || 'tls.crt'; key = work || 'tls.key'
address system "openssl req -x509 -newkey rsa:2048 -nodes -keyout '"key"' -out '"crt"' -days 2 -subj /CN=cornerman.rasenfalcon.com >/dev/null 2>&1; chmod 600 '"key"'; cp '"key"' '"work"open.key'; chmod 640 '"work"open.key'"
c = node(); t = run(c); oN = t~out~makeString('L', ' | ')
okNote = t~exitCode = 0 & oN~pos('selftest NOTE listener') > 0
c~LISTENPORT = 443; c~TLSCERT = crt; c~TLSKEY = key
t = run(c); oG = t~out~makeString('L', ' | ')
okGood = t~exitCode = 0 & oG~pos('selftest PASS listener port 443') > 0
bad = ''
c~TLSKEY = work || 'absent.key'; t = run(c); if t~exitCode \= 1 | t~out~makeString('L', ' | ')~pos('selftest FAIL listener NO_TLSKEY') = 0 then bad = bad 'nokey'
c~TLSKEY = work || 'open.key'; t = run(c); if t~exitCode \= 1 | t~out~makeString('L', ' | ')~pos('selftest FAIL listener KEY_MODE') = 0 then bad = bad 'openkey'
c~TLSKEY = key; c~TLSCERT = work || 'absent.crt'; t = run(c); if t~exitCode \= 1 | t~out~makeString('L', ' | ')~pos('selftest FAIL listener NO_TLSCERT') = 0 then bad = bad 'nocert'
call report 'ST08', okNote & okGood & bad == '', okNote okGood bad

/* ---- ST09 ---- */
c = node()
sums = sumsOf(c~SECRETS)
t = run(c)
logText = fileText(c~LOGS || sep || 'cornerman-selftest.log')
ok = sumsOf(c~SECRETS) == sums
do l over t~out
  if logText~pos(l) = 0 then ok = .false
end
leak = ''
call SysFileTree c~SECRETS || sep || '*', 'kf.', 'FO'
do i = 1 to kf.0
  if kf.i~right(4) \== '.key' then iterate
  k = linein(kf.i)~strip; call stream kf.i, 'c', 'close'
  if k~length < 16 then iterate
  if logText~pos(k) > 0 then leak = leak 'log'
  do l over allOut
    if l~pos(k) > 0 then leak = leak 'out'
  end
end
call report 'ST09', ok & leak == '' & logText~length > 0, leak logText~length

/* ---- ST10: as a command ---- */
c = node()
conf = work || 'good.conf'
call writeConf conf, c
roleBefore = fileText(c~ROLEFILE)
rootBefore = listing(c~ROOT)
r1 = command(conf)
okA = r1[1] = 0 & r1[2]~pos('selftest OK') > 0 & listing(c~ROOT) == rootBefore & fileText(c~ROLEFILE) == roleBefore & \.File~new(c~ROOT || sep || '.snapshot.lock')~exists
call SysFileDelete c~SECRETS || sep || 'access.key'
r2 = command(conf)
okB = r2[1] = 1 & r2[2]~pos('selftest FAIL secret access.key missing') > 0 & r2[2]~pos('selftest FAILED 1') > 0
c2 = node(); c2~CRYPTOBRIDGE = work || 'no-such-crypto-bridge.json'
conf2 = work || 'nocrypto.conf'
call writeConf conf2, c2
r3 = command(conf2)
okC = r3[1] = 1 & r3[2]~pos('selftest FAIL crypto') > 0
call report 'ST10', okA & okB & okC, okA okB okC r1[1] r2[1] r3[1] r3[2]~left(300)

/* ---- ST11: the manifest ---- */
m = .stream~new(here || 'tools' || sep || 'mi' || sep || 'MANIFEST.txt')~arrayIn
/* the kit is under the repository's packages folder; Autobuild stages the package under test elsewhere */
kitDir = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT') || sep || 'packages' || sep
if \.File~new(kitDir)~isDirectory then kitDir = here || '..' || sep
integ = .json~fromJson(fileText(here || 'integration.json'))
want = .array~new
ver = fileText(here || 'VERSION.txt')~strip~translate('', '0a0d'x)~strip
do e over integ['environment']['rexx_path']['entries']
  want~append(e~changeStr('${PACKAGE_ROOT}', '/srv/alchemy/packages/oorexx_cornerman_v' || ver)~changeStr('${REPO_ROOT}/packages/', '/srv/alchemy/packages/'))
end
got = .array~new; okFiles = .true; nFiles = 0; verLine = ''; secrets = ''
do l over m
  select
    when l~word(1) == 'rexxpath' then got~append(l~subword(2))
    when l~word(1) == 'version' then verLine = l~word(2)
    when l~word(1) == 'secret' then if l~pos('| required') > 0 & l~pos('for listen') = 0 then secrets = secrets l~word(2)
    when l~word(1) == 'files' then do
      nFiles = nFiles + 1
      parse var l . 'packages/' name ' -> ' target
      if target \== '/srv/alchemy/packages/' || name then okFiles = .false
      if name == 'oorexx_cornerman_v' || ver then iterate
      if \.File~new(kitDir || name)~isDirectory then okFiles = .false
    end
    otherwise nop
  end
end
same = got~items = want~items
if same then do i = 1 to want~items
  if got[i] \== want[i] then same = .false
end
okSecrets = .true
do s over REQ
  if wordpos(s, secrets) = 0 then okSecrets = .false
end
call report 'ST11', verLine == ver & same & okFiles & nFiles > 20 & okSecrets & secrets~words = 6, verLine same okFiles nFiles secrets
say 'VERSIONS' .ShCornerman~module_version .ShCornerman~module_lastChanged .CmSelfTest~module_version .CmSelfTest~module_lastChanged .ShOAuth~module_version .CmJson~module_version      /* PV06 reads this (run_tests.sh) */
exit 0

node:
  /* a sound node of its own, never started */
  use arg bookNode = 'newyork1'      /* not nodeName: config: is not a procedure and sets that name */
  nodeNo = nodeNo + 1
  nc = config('s' || nodeNo, 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
  zk = .CmTestZones~write(nc~SECRETS, bookNode, 'US', clients)
  call mkdir nc~ROOT
  return nc
run:
  use arg rc
  rt = .CmSelfTest~new(rc, .ShCornerman~VERSION, .false)
  rx = rt~run
  do rl over rt~out; allOut~append(rl); end
  return rt
listing: procedure
  use arg dir
  call SysFileTree dir || '/*', 'f.', 'BSL'
  o = ''
  do i = 1 to f.0; o = o || f.i || '0a'x; end
  return o
sumsOf: procedure
  use arg dir
  call SysFileTree dir || '/*', 'f.', 'FSO'
  o = ''
  do i = 1 to f.0; o = o || f.i .SHA256~new(fileText(f.i))~digest || '0a'x; end
  return o
writeConf: procedure
  use arg file, c
  call SysFileDelete file
  do k over c~allIndexes~sort
    call lineout file, k~lower || '=' || c[k]
  end
  call lineout file
  return
command:
  /* the command as a process of its own: (exit code, output) */
  use arg cf
  co = .array~new
  address system 'rexx' here || 'cornerman.rex selftest --config' cf with output using (co) error using (co)
  crc = rc
  do cl over co; allOut~append(cl); end
  return .array~of(crc, co~makeString('L', ' | '))

/* ---- callers ---- */
req: procedure
  use arg verb, target, body, h = (.directory~new)
  parse var target path '?' query
  hh = .directory~new
  do k over h~allIndexes; hh[k~lower] = h[k]; end
  if \hh~hasIndex('host') then hh['host'] = 'cornerman.rasenfalcon.com'
  return .HttpRequest~new(verb, target, path, query, 'HTTP/1.1', hh, body, .true)
go:
  use arg gv, gt, gb, gh = (.directory~new)
  return door~beforeRequest(req(gv, gt, gb, gh))
post:
  use arg pt, pb, pc = ''
  ph = ctype('application/x-www-form-urlencoded')
  ph['origin'] = 'https://cornerman.rasenfalcon.com'
  if pc \== '' then ph['cookie'] = pc
  return door~beforeRequest(req('POST', pt, pb, ph))
ctype: procedure
  use arg t
  h = .directory~new; h['content-type'] = t
  return h
cookieHdr: procedure
  use arg c
  h = .directory~new; h['cookie'] = c
  return h
mcpHdr: procedure
  use arg t
  h = ctype('application/json'); h['mcp-protocol-version'] = '2025-11-25'
  if t \== '' then h['authorization'] = 'Bearer' t
  return h
js: procedure
  use arg r
  return .json~fromJson(r~body)
enc: procedure
  use arg t
  return .AuthUriCodec~encodeComponent(t)
lastLink: procedure
  use arg mbox
  parse value mbox~sent[mbox~sent~items]~TEXT with . '?t=' t '0a'x .
  return t~strip
listenBody: procedure
  use arg id
  return '{"jsonrpc":"2.0","id":' || id || ',"method":"subscriptions/listen","params":{"notifications":{"toolsListChanged":true},"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}'
listenReq: procedure
  use arg t, id
  h = mcpHdr(t); h['mcp-protocol-version'] = '2026-07-28'; h['mcp-method'] = 'subscriptions/listen'
  return req('POST', '/mcp', listenBody(id), h)
listenGo:
  use arg lt, lid
  return door~beforeRequest(listenReq(lt, lid))
frames: procedure
  use arg t
  out = .array~new
  do while t \== ''
    parse var t f '0a0a'x t
    out~append(f)
  end
  return out
tool:
  use arg tw
  return door~beforeRequest(req('POST', '/mcp', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"typed.give","arguments":{"what":"' || tw || '"}}}', mcpHdr(tomAt)))~body
allLogs: procedure
  use arg dir
  out = ''
  call SysFileTree dir || '/*', 'f.', 'FSO'
  do i = 1 to f.0; out = out || fileText(f.i); end
  return out
mcpArgs: procedure
  use arg t
  return "-H 'Authorization: Bearer "t"' -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' -H 'MCP-Protocol-Version: 2025-11-25'"
curl:
  use arg cArgs
  if .false then return waitLi(.HttpsCall~new(curlCmd cArgs)~start('run'))
  return .HttpsCall~new(curlCmd cArgs)~run

/* this activity owns the service, so it runs the workers' jobs while it waits */
pumpFor:
  use arg pSec
  pEnd = .DateTime~new~addSeconds(pSec)
  do while .DateTime~new < pEnd; pn = jobs~pump(.05); end
  return
waitFor:
  use arg wm
  do until wm~completed; pn = jobs~pump(.05); end
  return wm~result
liFor:
  use arg pSec
  pEnd = .DateTime~new~addSeconds(pSec)
  do while .DateTime~new < pEnd; pn = li~pump(.05); end
  return
waitLi:
  use arg wm
  do until wm~completed; pn = li~pump(.05); end
  return wm~result

copyFixtures:
  use arg dest, dirs
  call mkdir dest
  do d over dirs
    address system "cp -r '"fix || d"' '"dest"/'"
  end
  return

book:
  /* sign a plugins.book for the dirs; "wrong" gets a wrong manifest sha */
  use arg cfg, dirs, keyHex, wrong
  lines = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over dirs
    mf = cfg~PLUGINS || sep || d || sep || 'cornerman.plugin.json'
    h = .SHA256~new(fileText(mf))~digest~lower
    if d == wrong then h = copies('0', 64)
    m = .json~fromJson(fileText(mf))
    lines~append('PLUGIN id=' || bookId(d, m) 'version=' || m['version'] 'manifest=' || h 'dir=' || d 'default=ON')
  end
  call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, keyHex)
  call charout cfg~SECRETS || sep || 'plugins.book'
  return

bookId: procedure
  /* the book names a plugin by its manifest's id; a fixture with an id the
     book format cannot carry is listed by its folder                       */
  use arg d, m
  id = m['id']
  if .CmPluginManifest~goodId(id) | id == 'hold' then return id
  return d

tamper: procedure
  use arg f
  t = fileText(f)
  call SysFileDelete f
  call charout f, t~changeStr('default=ON', 'default=OFF')
  call charout f
  return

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

isError: procedure
  use arg r
  if \r~isA(.directory) then return .false
  if \r~hasIndex('isError') then return .false
  return r['isError']~value = 1

errCode: procedure
  use arg r
  if \isError(r) then return ''
  return r['structuredContent']['code']

note:
  /* keep every error body for PM08 */
  use arg r
  if isError(r) then errors~append(r)
  return

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

rfc3339: procedure
  use arg t
  t = t~string
  if t~length \= 20 then return .false
  return t~verify('0123456789', 'N') > 0 & t~substr(5, 1) == '-' & t~substr(11, 1) == 'T' & t~right(1) == 'Z' & datatype(t~left(4), 'W') & t~left(4) >= 2026

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    v = arg(i + 1)
    if v~isA(.String) & \datatype(v, 'N') then v = .JsonString~new(v)
    d[arg(i)] = v
  end
  return d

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

::class HttpsCall
::method init
  expose cmd
  use strict arg cmd
::method run
  expose cmd
  out = .array~new
  address system cmd with output using (out) error using (.array~new)
  return out~makeString('L', '0a'x)
::class Ask
::method init
  expose door r
  use strict arg door, r
::method run
  expose door r
  return door~beforeRequest(r)
::class Caller
::method init
  expose door n h
  use strict arg door, n, h
::method run
  expose door n h
  good = 0
  do i = 1 to 5
    word = 'caller' || n || 'call' || i
    b = '{"jsonrpc":"2.0","id":' || i || ',"method":"tools/call","params":{"name":"echo.say","arguments":{"text":"' || word || '"}}}'
    hh = h~copy; hh['host'] = 'localhost'
    r = door~beforeRequest(.HttpRequest~new('POST', '/mcp', '/mcp', '', 'HTTP/1.1', hh, b, .true))
    if r~status = 200 & r~body~pos('"structuredContent":{"text":"' || word || '"}') > 0 then good = good + 1
  end
  return good
/* a service whose one entry fails, for HL14 */
::class Broken
::method init
  expose real
  use strict arg real
::method mcpCaller
  raise syntax 88.900 array('hidden reason')
::method unknown
  expose real
  use strict arg n, a
  forward message (n) arguments (a) to (real)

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
::requires "CornermanListener.cls"
::requires "CornermanSelfTest.cls"
::requires "json.cls"
