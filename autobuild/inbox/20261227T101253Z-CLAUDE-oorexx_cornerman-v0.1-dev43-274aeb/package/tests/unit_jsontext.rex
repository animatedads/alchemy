/* unit_jsontext.rex -- dev26, JSON text read correctly, against the sealed expectations JT01-JT08 in
 * tests/jsontext/expected.txt (REQ-00013829). Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-22.
 * Usage: rexx tests/with_crypto.rex tests/unit_jsontext.rex WORKDIR HOLDPKG BRIDGE
 * One node (US, newyork1), as unit_listener.rex makes it, with the test plugins unia (manifest written with
 * escapes), unib (the same with the characters) and badutf (a manifest that is not UTF-8).
 * Prints one line per id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
fix = here || 'tests' || sep || 'plugins' || sep || 'fixtures' || sep
fix2 = here || 'tests' || sep || 'jsontext' || sep || 'fixtures' || sep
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

inBook = .array~of('echo', 'other', 'unia', 'unib', 'badutf')
plCfg = config('pl', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(plCfg~SECRETS, 'newyork1', 'US', clients)
call copyFixtures plCfg~PLUGINS, .array~of('echo', 'other')
fix = fix2
call copyFixtures plCfg~PLUGINS, .array~of('unia', 'unib', 'badutf')
call book plCfg, inBook, zkey, ''

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 21, 22, 0, 0)
fetch = .RecordedFetcher~new
do c over .array~of(.array~of(CID, RURI), .array~of(CID2, RURI2))
  fetch~put(c[1], 200, '{"client_id":"' || c[1] || '","client_name":"Test Client","redirect_uris":["' || c[2] || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
end
pl = .ShCornerman~new(plCfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
reg = pl~plugins
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
tomAt2 = token(pl, tomSid, CID2, RURI2, RES)
annAt = token(pl, annSid, CID, RURI, RES)

SITE = 'https://cornerman.rasenfalcon.com'; HOST = 'cornerman.rasenfalcon.com'
opt = .directory~new
opt['holdSeconds'] = 3; opt['workers'] = 4; opt['hosts'] = .array~of('localhost')
door = .CmHttpDoor~new(pl, opt)
E2 = 'C3A9'x; Q3 = 'E28099'x; S4 = 'F09F9880'x
V26 = '2026-07-28'; V25B = '2025-11-25'; V25A = '2025-06-18'
uni = reg~surfaceClass('unia')
badBytes = .array~of('80', 'C3', 'E282', 'FF', 'C0AF', 'E080AF', 'EDA080', 'F4908080')
goodBytes = .array~of('C3A9', 'E28099', 'F09F9880', 'F48FBFBF', 'ED9FBF')

/* ---- JT01 ---- */
esc = '{"text":"a\u00e9b\u2019c\ud83d\ude00d"}'
raw = '{"text":"a' || E2 || 'b' || Q3 || 'c' || S4 || 'd"}'
ok = .true; det = ''
do v over .array~of(V26, V25B, V25A)
  a = res(call(v, 'unia.show', esc)); b = res(call(v, 'unia.show', raw))
  one = a['structuredContent']['text'] == 'a' || E2 || 'b' || Q3 || 'c' || S4 || 'd' & a['isError']~value = 0
  one = one & .CmJson~canon(a['structuredContent']) == .CmJson~canon(b['structuredContent']) & .CmJson~canon(a['content']) == .CmJson~canon(b['content'])
  if \one then do; ok = .false; det = det v a['structuredContent']['text']~c2x; end
end
call report 'JT01', ok, det

/* ---- JT02 ---- */
a = res(call(V25B, 'unia.show', '{"text":"\u0041\u0022\u005c\u000a\/|\\u00e9|\u00E9\u00e9|\u004A\u004a"}'))
want = 'A"\' || '0a'x || '/|\u00e9|' || E2 || E2 || '|JJ'
call report 'JT02', a['isError']~value = 0 & a['structuredContent']['text'] == want, a['structuredContent']['text']~c2x

/* ---- JT03 ---- */
c0 = uni~calls
ok = .true; det = ''
do t over .array~of('x\ud83dy', 'x\ude00y', '\ud83d\u0041', 'a\u0000b', '\ud83d\ud83d\ude00')
  r = call(V25B, 'unia.show', '{"text":"' || t || '"}')
  if r~status \= 400 | ecode(r) \= -32700 then do; ok = .false; det = det t r~status ecode(r); end
  r = call(V26, 'unia.show', '{"text":"' || t || '"}')
  if r~status \= 400 | ecode(r) \= -32700 then do; ok = .false; det = det 'v26' t r~status ecode(r); end
end
call report 'JT03', ok & uni~calls = c0, det uni~calls - c0

/* ---- JT04 ---- */
c0 = uni~calls
ok = .true; det = ''
do bx over badBytes
  r = call(V25B, 'unia.show', '{"text":"a' || bx~x2c || 'z"}')
  if r~status \= 400 | ecode(r) \= -32700 then do; ok = .false; det = det bx r~status ecode(r); end
end
ok = ok & uni~calls = c0
do gx over goodBytes
  r = call(V25B, 'unia.show', '{"text":"a' || gx~x2c || 'z"}')
  one = r~status = 200
  if one then one = res(r)['structuredContent']['text'] == 'a' || gx~x2c || 'z'
  if \one then do; ok = .false; det = det gx r~status; end
end
call report 'JT04', ok & uni~calls = c0 + goodBytes~items, det uni~calls - c0

/* ---- JT05 ---- */
r1 = register('Caf\u00e9 \ud83d\ude00')
n1 = .CmJson~parse(r1~body)['client_name']
r2 = register(copies(E2, 61))
n2 = .CmJson~parse(r2~body)['client_name']
r3 = register('a' || copies(E2, 60))
n3 = .CmJson~parse(r3~body)['client_name']
r4 = register('a' || copies('\u00e9', 60))
n4 = .CmJson~parse(r4~body)['client_name']
r5 = register('caf' || 'E9'x)
ok = r1~status = 201 & n1 == 'Caf' || E2 || ' ' || S4 & r1~body~pos('\u') = 0
ok = ok & n2 == copies(E2, 60) & n3 == 'a' || copies(E2, 59) & n4 == n3 & .CmJson~utf8(r2~body) & .CmJson~utf8(r3~body) & r5~status = 400
r6 = register('Plain App')
call report 'JT09', .CmJson~parse(r6~body)['client_name'] == 'Plain App' & n1~length = 10 & pl~oauth~resolveClient(.CmJson~parse(r6~body)['client_id'])~NAME == 'Plain App', .CmJson~parse(r6~body)['client_name']~length
call report 'JT05', ok, r1~status n1~c2x n2~length n3~length n4~length r5~status

/* ---- JT06 ---- */
tl = res(go('POST', '/mcp', '{"jsonrpc":"2.0","id":1,"method":"tools/list"}', mcpHdr(tomAt)))
ta = .nil; tb = .nil; names = ''
do t over tl['tools']
  names = names t['name']
  if t['name'] == 'unia.show' then ta = t
  if t['name'] == 'unib.show' then tb = t
end
ok = ta \== .nil & tb \== .nil
if ok then do
  ok = ta['title'] == tb['title'] & ta['description'] == tb['description'] & ta['title'] == 'Caf' || E2 || ' ' || Q3 || ' ' || S4 || ' show' & ta['description']~pos('\') = 0 & ta['description']~pos(S4) > 0
end
why = reg~reasonOf('badutf')
ok = ok & reg~stateOf('badutf') \== 'AVAILABLE' & why~pos('not UTF-8') > 0 & reg~stateOf('echo') == 'AVAILABLE' & reg~stateOf('unib') == 'AVAILABLE' & names~pos('badutf.') = 0
call report 'JT06', ok, reg~stateOf('badutf') why '|' names

/* ---- JT07 ---- */
g = call(V25B, 'unia.give', '{"what":"good"}')
b = call(V25B, 'unia.give', '{"what":"bad"}')
rb = res(b)
logs = allLogs(plCfg~LOGS)
ok = res(g)['structuredContent']['text'] == 'e' || E2 || 'q' || Q3 || 's' || S4 & res(g)['isError']~value = 0
ok = ok & b~status = 200 & rb['isError']~value = 1 & rb['structuredContent']['code'] == 'INTERNAL' & b~body~pos('E9'x) = 0 & .CmJson~utf8(b~body)
ok = ok & logs~pos('plugin answer refused plugin.unia.give the answer holds text that is not UTF-8') > 0
call report 'JT07', ok, g~body~left(200) '|' b~body~left(300)

/* ---- JT08 ---- */
t = '{"a":"' || copies('x\u00e9', 100000)
t = t || copies('z', 1048576 - t~length - 2) || '"}'
v = .CmJson~parse(t)['a']
ok = t~length = 1048576 & v~length = 300000 + 348568 & v~left(300000) == copies('x' || E2, 100000) & v~substr(300001) == copies('z', 348568)
do bx over badBytes
  if .CmJson~utf8('a' || bx~x2c) | .CmJson~utf8(bx~x2c || 'z') | .CmJson~utf8('a' || bx~x2c || 'z') then ok = .false
end
do gx over goodBytes
  if \.CmJson~utf8('a' || gx~x2c || 'z') | \.CmJson~utf8(gx~x2c) then ok = .false
end
call report 'JT08', ok, t~length v~length
say 'VERSION ShOAuth' .ShOAuth~module_version .ShOAuth~module_lastChanged     /* PV05 */
say 'VERSIONS' .ShCornerman~module_version .ShCornerman~module_lastChanged .CmJson~module_version .CmJson~module_lastChanged .CmPluginSurface~module_version      /* PV04 reads this (run_tests.sh) */
exit 0

call:
  /* one tools/call in the named revision */
  use arg cv, cn, cargs
  ch = mcpHdr(tomAt); ch['mcp-protocol-version'] = cv
  cp = '"name":"' || cn || '","arguments":' || cargs
  if cv == '2026-07-28' then do
    ch['mcp-method'] = 'tools/call'; ch['mcp-name'] = cn
    cp = cp || ',"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}'
  end
  return door~beforeRequest(req('POST', '/mcp', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{' || cp || '}}', ch))
register:
  use arg rn
  return door~beforeRequest(req('POST', '/register', '{"client_name":"' || rn || '","redirect_uris":["https://app.example/cb"],"token_endpoint_auth_method":"none"}', ctype('application/json')))
res: procedure
  use arg r
  if r~body == '' then return .directory~new
  j = .CmJson~parse(r~body)
  if j['result'] == .nil then return .directory~new
  return j['result']
ecode: procedure
  use arg r
  if r~body == '' then return 0
  signal on syntax name none
  j = .json~fromJson(r~body)
  if j['error'] == .nil then return 0
  return j['error']['code']
none:
  return 0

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
::requires "json.cls"
