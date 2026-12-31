/* unit_listener.rex -- dev25, the HTTPS listener and typed plugin answers, against the sealed
 * expectations in tests/listener/expected.txt (REQ-00013745): HL01-HL14, LV02-LV06 and TV01-TV02
 * here; LV01 in run_tests.sh's live_listener.sh. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
 * Usage: rexx tests/with_crypto.rex tests/unit_listener.rex WORKDIR HOLDPKG BRIDGE
 * One node (US, newyork1), as unit_mcp.rex makes it. The LV ids open a loopback port with a
 * scratch certificate and use curl. Prints one line per id: "<id> PASS" or "<id> FAIL <detail>". */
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

inBook = .array~of('echo', 'other', 'typed')
plCfg = config('pl', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(plCfg~SECRETS, 'newyork1', 'US', clients)
call copyFixtures plCfg~PLUGINS, .array~of('echo', 'other')
fix = fix2
call copyFixtures plCfg~PLUGINS, .array~of('typed')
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
door = .CmHttpDoor~new(pl, opt)          /* this activity owns the service */
qdoor = .nil
jobs = .CmServiceQueue~new
opt['queue'] = jobs
qdoor = .CmHttpDoor~new(pl, opt)         /* for calls from other activities */
secretsSeen = .array~of(tomAt, tomAt2, annAt, tomSid, annSid)     /* HL13, LV06 */
crlf = '0d0a'x

/* ---- HL01 ---- */
b = '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
rpcList = b
r = go('POST', '/mcp', b, mcpHdr(tomAt))
direct = .CmMcpAdapter~new(pl)~handle('POST', mcpHdr(tomAt), b)
g = go('GET', '/mcp', '', mcpHdr(tomAt))
n = go('POST', '/mcp', b, mcpHdr(''))
ok = r~status = 200 & r~body == direct~BODY & r~headers['Content-Type'] == 'application/json' & g~status = 405 & g~headers['Allow'] == 'POST'
ok = ok & n~status = 401 & n~headers['WWW-Authenticate']~left(7) == 'Bearer ' & n~body == ''
call report 'HL01', ok, r~status g~status n~status

/* ---- HL02 ---- */
h = mcpHdr(tomAt); h['host'] = 'evil.example'
w = go('POST', '/mcp', b, h)
h = .directory~new; h['host'] = HOST || ':8443'
p = go('GET', '/health', '', h)
h = .directory~new; h['host'] = 'LOCALHOST:99'
p2 = go('GET', '/health', '', h)
u = go('GET', '/nothing/here', '')
m1 = go('POST', '/health', ''); m2 = go('GET', '/token', ''); m3 = go('DELETE', '/signin', '')
ok = w~status = 421 & p~status = 200 & p2~status = 200 & u~status = 404 & m1~status = 405 & m1~headers['Allow'] == 'GET'
ok = ok & m2~status = 405 & m2~headers['Allow'] == 'POST' & m3~status = 405 & m3~headers['Allow'] == 'GET, POST'
call report 'HL02', ok, w~status p~status p2~status u~status m1~status m2~status m3~status

/* ---- HL03 ---- */
a1 = go('GET', '/.well-known/oauth-protected-resource', ''); a2 = go('GET', '/.well-known/oauth-protected-resource/mcp', ''); a3 = go('GET', '/.well-known/oauth-authorization-server', '')
j1 = js(a1); j2 = js(a2); j3 = js(a3)
ok = a1~status = 200 & a2~body == a1~body & a3~status = 200 & a1~headers['Content-Type'] == 'application/json'
ok = ok & j1['resource'] == SITE || '/mcp' & j1['authorization_servers'][1] == SITE & j3['token_endpoint'] == SITE || '/token' & j3['client_id_metadata_document_supported']~value = 1 & j3['code_challenge_methods_supported'][1] == 'S256'
call report 'HL03', ok, a1~body a3~body

/* ---- HL04 ---- */
hOk = go('GET', '/health', '')
jh = js(hOk)
ok = hOk~status = 200 & jh~items = 3 & jh['status'] == 'ok' & jh['role'] == 'MAIN' & jh['version'] == .ShCornerman~VERSION
spCfg = config('sp', 'role=SPARE epoch=1 main=newyork1', 'newyork9', 'US', pdir)
xk = .CmTestZones~write(spCfg~SECRETS, 'newyork9', 'US', clients)
sp = .ShCornerman~new(spCfg, mailer, transport, clock)
hSp = .CmHttpDoor~new(sp)~beforeRequest(req('GET', '/health', ''))
js2 = js(hSp)
ok = ok & hSp~status = 503 & js2['status'] == 'unavailable' & js2~items = 3
call report 'HL04', ok, hOk~body hSp~status hSp~body

/* ---- HL05 ---- */
s1 = post('/signin', 'email=' || enc('tom@example.test'))
s2 = post('/signin', 'email=' || enc('brand.new@example.test'))
link = lastLink(mailer)
secretsSeen~append(link)
gp = go('GET', '/signin/confirm?t=' || link, ''); gp2 = go('GET', '/signin/confirm?t=' || link, '')
c1 = post('/signin/confirm', 't=' || link)
c2 = post('/signin/confirm', 't=' || link)
ck = c1~headers['Set-Cookie']
if ck == .nil then ck = ''
ok = s1~status = 200 & s1~body == s2~body & gp~status = 200 & gp2~body == gp~body & c1~status = 200 & c2~status = 400 & c2~headers['Set-Cookie'] == .nil
ok = ok & ck~left(11) == 'cm_session=' & ck~pos('; HttpOnly') > 0 & ck~pos('; Secure') > 0 & ck~pos('; SameSite=Lax') > 0
parse var ck '=' sid ';' .
secretsSeen~append(sid)
ok = ok & pl~signin~resolve(sid)~EMAIL == 'brand.new@example.test'
call report 'HL05', ok, s1~status s2~status gp~status c1~status c2~status ck~left(11)

/* ---- HL06: a whole connection in one browser ---- */
reg1 = go('POST', '/register', '{"client_name":"Bad <b>& Co\"</b>","redirect_uris":["https://app.example/cb?x=1"],"token_endpoint_auth_method":"none"}', ctype('application/json'))
cid3 = js(reg1)['client_id']
q = 'client_id=' || enc(cid3) || '&redirect_uri=' || enc('https://app.example/cb?x=1') || '&response_type=code&code_challenge=' || .Pkce~challenge(verifier) || '&code_challenge_method=S256&resource=' || enc(RES) || '&scope=cornerman&state=' || enc('s t&1')
az = go('GET', '/authorize?' || q, '')
parse value az~headers['Set-Cookie'] with 'cm_tx=' tx ';' .
s = post('/signin', 'email=' || enc('tom@example.test'), 'cm_tx=' || tx)
link = lastLink(mailer); secretsSeen~append(link)
cf = post('/signin/confirm', 't=' || link, 'cm_tx=' || tx)
parse value cf~headers['Set-Cookie'] with 'cm_session=' sid ';' .
secretsSeen~append(sid)
jar = 'cm_tx=' || tx || '; cm_session=' || sid
cp = go('GET', cf~headers['Location'], '', cookieHdr(jar))
yes = post('/authorize', 'tx=' || tx || '&decision=allow', jar)
loc = yes~headers['Location']; if loc == .nil then loc = ''
code = qp(loc, 'code')
secretsSeen~append(code)
tk = go('POST', '/token', 'grant_type=authorization_code&code=' || enc(code) || '&client_id=' || enc(cid3) || '&redirect_uri=' || enc('https://app.example/cb?x=1') || '&code_verifier=' || verifier || '&resource=' || enc(RES), ctype('application/x-www-form-urlencoded; charset=utf-8'))
jt = js(tk)
okA = reg1~status = 201 & az~status = 200 & az~body~pos('name="email"') > 0 & cf~status = 303 & cf~headers['Location'] == '/authorize/continue' & cp~status = 200 & cp~body~pos('value="allow"') > 0
okB = yes~status = 303 & loc~left(27) == 'https://app.example/cb?x=1&' & qp(loc, 'state') == 's t&1' & code~length > 20 & tk~status = 200 & tk~body~pos('"expires_in":3600') > 0
okC = .false
if tk~status = 200 then do
  secretsSeen~append(jt['access_token']); secretsSeen~append(jt['refresh_token'])
  okC = go('POST', '/mcp', b, mcpHdr(jt['access_token']))~status = 200
end
az2 = go('GET', '/authorize?' || q, '', cookieHdr(jar))        /* signed in: straight to consent */
parse value az2~body with 'name="tx" value="' tx2 '"'
no = post('/authorize', 'tx=' || tx2 || '&decision=deny', jar)
okD = az2~status = 200 & no~status = 303 & qp(no~headers['Location'], 'error') == 'access_denied' & qp(no~headers['Location'], 'code') == ''
call report 'HL06', okA & okB & okC & okD, okA okB okC okD reg1~status az~status cf~status cp~status yes~status tk~status no~status loc~left(40)

/* ---- HL07 ---- */
az3 = go('GET', '/authorize?' || q, '', cookieHdr(jar))
parse value az3~body with 'name="tx" value="' tx3 '"'
sent0 = mailer~sent~items
bad = .array~new
do o over .array~of('https://evil.example', 'null', '-', SITE || '.evil.example')
  h = ctype('application/x-www-form-urlencoded'); h['cookie'] = jar
  if o \== '-' then h['origin'] = o
  bad~append(go('POST', '/authorize', 'tx=' || tx3 || '&decision=allow', h)~status)
  bad~append(go('POST', '/signin', 'email=x%40example.test', h)~status)
end
h = ctype('application/x-www-form-urlencoded'); h['referer'] = SITE || '.evil.example/x'
bad~append(go('POST', '/signin', 'email=x%40example.test', h)~status)
all403 = .true
do s over bad
  if s \= 403 then all403 = .false
end
h = ctype('application/x-www-form-urlencoded'); h['cookie'] = jar; h['referer'] = SITE || '/authorize'
still = go('POST', '/authorize', 'tx=' || tx3 || '&decision=deny', h)
h = ctype('application/x-www-form-urlencoded'); h['origin'] = 'https://evil.example'
prog = go('POST', '/token', 'grant_type=nothing', h)
call report 'HL07', all403 & mailer~sent~items = sent0 & still~status = 303 & prog~status = 400, bad~makeString('L', ' ') still~status prog~status mailer~sent~items - sent0

/* ---- HL08 ---- */
ok = cp~body~pos('<b>') = 0 & cp~body~pos('Bad &lt;b&gt;&amp; Co&quot;') > 0
ev = post('/signin', 'email=' || enc('"><script>x</script>@e.test'))
ok = ok & ev~body~pos('<script') = 0
where = ''
do pg over .array~of(az, cp, gp, c1, c2, s1, ev, go('GET', '/signin', ''), go('GET', '/authorize?client_id=nope', ''), go('GET', '/signin/confirm?t=%3Cb%3E', ''))
  csp = pg~headers['Content-Security-Policy']
  if csp == .nil then csp = ''
  one = csp~pos("default-src 'none'") > 0 & csp~pos("frame-ancestors 'none'") > 0 & pg~headers['X-Frame-Options'] == 'DENY' & pg~headers['Cache-Control'] == 'no-store'
  one = one & wordpos(pg~headers['Referrer-Policy'], 'no-referrer same-origin') > 0 & pg~body~pos('<script') = 0
  if \one then do; ok = .false; where = where pg~status csp~left(30); end
end
call report 'HL08', ok, where cp~body

/* ---- HL09 ---- */
t1 = go('POST', '/token', '{"grant_type":"x"}', ctype('application/json'))
t2 = go('POST', '/register', 'a=b', ctype('application/x-www-form-urlencoded'))
t3 = go('POST', '/token', 'grant_type=a&grant_type=b', ctype('application/x-www-form-urlencoded'))
t4 = post('/signin', 'email=a%40b.test&email=c%40d.test')
t5 = go('POST', '/register', 'not json', ctype('application/json'))
call report 'HL09', t1~status = 415 & t2~status = 415 & t3~status = 400 & t4~status = 400 & t5~status = 400, t1~status t2~status t3~status t4~status t5~status

/* ---- HL10 ---- */
x = time('R')
quiet = listenGo(annAt, 1)
tQuiet = time('E')
sender = .Ask~new(qdoor, listenReq(annAt, 2))
m = sender~start('run')
call pumpFor .5
x = time('R')
during = go('POST', '/mcp', b, mcpHdr(tomAt))~status
tDuring = time('E')
x = pl~companyPluginSet('zz', 'other', .false)
changed = waitFor(m)
tEarly = time('E')
x = pl~companyPluginSet('zz', 'other', .true)
fq = frames(quiet~body); fc = frames(changed~body)
ok = quiet~status = 200 & quiet~headers['Content-Type'] == 'text/event-stream' & fq~items = 2 & fq[1]~pos('subscriptions/acknowledged') > 0 & fq[2]~pos('"id":1,"result"') > 0
ok = ok & tQuiet >= 2.9 & tQuiet < 5 & during = 200 & tDuring < 1.5 & tEarly < 2.2
ok = ok & fc~items = 3 & fc[2]~pos('notifications/tools/list_changed') > 0 & fc[3]~pos('"id":2,"result"') > 0
call report 'HL10', ok, tQuiet tDuring tEarly during fq~items fc~items

/* ---- HL11 ---- */
gAt = token(pl, tomSid, CID, RURI, RES); secretsSeen~append(gAt)
m = .Ask~new(qdoor, listenReq(gAt, 3))~start('run')
call pumpFor .5
x = pl~oauth~revokeClient(tom~ACCOUNT, CID)
rv = waitFor(m)
m1 = .Ask~new(qdoor, listenReq(annAt, 4))~start('run')
m2 = .Ask~new(qdoor, listenReq(annAt, 5))~start('run')
call pumpFor .5
over = waitFor(.Ask~new(qdoor, listenReq(annAt, 6))~start('run'))
rA = waitFor(m1); rB = waitFor(m2)
left = pl~mcpCloseSubscriptions
ok = rv~status = 401 & rv~body == '' & rv~headers['WWW-Authenticate'] \== .nil & over~status = 503 & over~headers['Retry-After'] == '5' & rA~status = 200 & rB~status = 200 & left = 0 & qdoor~holds = 0
call report 'HL11', ok, rv~status over~status rA~status rB~status 'left' left 'holds' qdoor~holds
tomAt = token(pl, tomSid, CID, RURI, RES); secretsSeen~append(tomAt)

/* ---- HL12 ---- */
x = pl~companyPluginSet('zz', 'other', .true)
ms = .array~new
do i = 1 to 8
  ms~append(.Caller~new(qdoor, i, mcpHdr(tomAt2))~start('run'))
end
good = 0
x = time('R')
do m over ms
  good = good + waitFor(m)
end
call report 'HL12', good = 40 & time('E') < 60, good time('E')

/* ---- HL14 ---- */
boom = .CmHttpDoor~new(.Broken~new(pl))
bm = boom~beforeRequest(req('POST', '/mcp', b, mcpHdr(tomAt)))
logs = allLogs(plCfg~LOGS)
call report 'HL14', bm~status = 500 & bm~body~pos('hidden reason') = 0 & logs~pos('hidden reason') = 0 & logs~pos('http handler failed POST /mcp 88.900') > 0 & logs~pos('at unit_listener.rex line') > 0, bm~status bm~body

say 'VERSIONS' .ShCornerman~module_version .CmPluginSurface~module_version      /* PV03 reads this (run_tests.sh) */

/* ---- TV01, TV02 ---- */
v = tool('types')
want = '{"count":42,"digits":"0042","list":[1,"1",true,{"n":1}],"no":false,"none":null,"ratio":-2.5,"yes":true}'
num = tool('number')
call report 'TV01', v~pos('"structuredContent":' || want) > 0 & num~pos('"structuredContent":{"value":7}') > 0, v '|' num
lg = tool('long')
ok = lg~pos(',5999,6000]') > 0 & lg~pos('"isError":false') > 0
where = lg~length
do bad over .array~of('huge', 'object', 'raw')
  z = tool(bad)
  if z~pos('"isError":true') = 0 | z~pos('"code":"INTERNAL"') = 0 | z~pos('File') > 0 | z~pos('1048576') > 0 then do; ok = .false; where = where bad z~left(300); end
end
logs = allLogs(plCfg~LOGS)
ok = ok & logs~pos('plugin answer refused plugin.typed.give the answer holds an object that is not data') > 0 & logs~pos('the limit is 1048576') > 0 & logs~pos('plugin answer refused plugin.typed.give not JSON') > 0
call report 'TV02', ok, where

/* ---- LV02-LV06: over TLS ---- */
crt = work || 'tls.crt'; key = work || 'tls.key'
address system "openssl req -x509 -newkey rsa:2048 -nodes -keyout '"key"' -out '"crt"' -days 2 -subj /CN="HOST" -addext 'subjectAltName=DNS:"HOST"' >/dev/null 2>&1; chmod 600 '"key"'"
lcfg = .directory~new
lcfg~ROOT = plCfg~ROOT; lcfg~LISTENPORT = 0; lcfg~TLSCERT = crt; lcfg~TLSKEY = key; lcfg~LISTENWORKERS = 4; lcfg~LISTENHOLD = 8
srvOut = work || 'server_output.txt'
os = .stream~new(srvOut); os~open('write replace')
.output~destination(os)
li = .CmListener~new(lcfg)
up = li~start(pl)
.output~destination
port = li~port
stopped = .false
if \up then say 'LV START' li~problem
curlCmd = "env -u HTTPS_PROXY -u https_proxy curl --noproxy '*' -s -m 30 --cacert '"crt"' --resolve "HOST":"port":127.0.0.1"
BASE = 'https://' || HOST || ':' || port
ok = up
det = ''
do ver over .array~of('--tlsv1.2 --tls-max 1.2', '--tlsv1.3')
  c1 = curl(ver '-w "|%{http_code}|%{ssl_verify_result}"' BASE || '/health')
  c2 = curl(ver '-w "|%{http_code}"' mcpArgs(tomAt) "-d '"rpcList"'" BASE || '/mcp')
  c3 = curl(ver '-w "|%{http_code}"' mcpArgs(tomAt) "-d '" || '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"echo.say","arguments":{"text":"over tls"}}}' || "'" BASE || '/mcp')
  if c1~right(6) \== '|200|0' | c2~right(4) \== '|200' | c2~pos('"echo.say"') = 0 | c3~right(4) \== '|200' | c3~pos('over tls') = 0 then do; ok = .false; det = det ver c1 c2~right(60) c3~left(200); end
end
call report 'LV02', ok, det port

/* LV03: as a new application and a new person would */
jarF = work || 'jar.txt'
F = "-H 'Origin: "SITE"' -b '"jarF"' -c '"jarF"'"
e1 = curl("-i -X POST -H 'Content-Type: application/json' -H 'MCP-Protocol-Version: 2025-11-25' -d '"rpcList"'" BASE || '/mcp')
e2 = curl(BASE || '/.well-known/oauth-protected-resource/mcp') curl(BASE || '/.well-known/oauth-authorization-server')
e3 = curl("-H 'Content-Type: application/json' -d '" || '{"client_name":"Live App","redirect_uris":["http://127.0.0.1:9/cb"]}' || "'" BASE || '/register')
cid4 = .json~fromJson(e3)['client_id']
q = 'client_id=' || enc(cid4) || '&redirect_uri=' || enc('http://127.0.0.1:9/cb') || '&response_type=code&code_challenge=' || .Pkce~challenge(verifier) || '&code_challenge_method=S256&resource=' || enc(RES) || '&state=live'
e4 = curl(F "'" || BASE || '/authorize?' || q || "'")
e5 = curl(F "--data-urlencode email=live@example.test" BASE || '/signin')
link = lastLink(mailer); secretsSeen~append(link)
e6 = curl(F "'" || BASE || '/signin/confirm?t=' || link || "'")
e7 = curl(F "-i -d t="link BASE || '/signin/confirm')
e8 = curl(F BASE || '/authorize/continue')
parse var e8 'name="tx" value="' tx '"'
e9 = curl(F "-i -d tx="tx "-d decision=allow" BASE || '/authorize')
parse var e9 'Location: ' loc (crlf)
code = qp(loc, 'code'); if code \== '' then secretsSeen~append(code)
e10 = curl("-d grant_type=authorization_code -d code="code "--data-urlencode client_id="cid4 "--data-urlencode redirect_uri=http://127.0.0.1:9/cb -d code_verifier="verifier "--data-urlencode resource="RES BASE || '/token')
at = ''
if e10~pos('access_token') > 0 then at = .json~fromJson(e10)['access_token']
if at \== '' then do; secretsSeen~append(at); secretsSeen~append(.json~fromJson(e10)['refresh_token']); end
e11 = curl(mcpArgs(at) "-d '"rpcList"'" BASE || '/mcp')
ok = e1~pos(' 401 ') > 0 & e1~pos('WWW-Authenticate: Bearer') > 0 & e2~pos(SITE || '/authorize') > 0 & cid4 \== .nil & e4~pos('name="email"') > 0 & e6~pos('Sign in to Cornerman') > 0
ok = ok & e7~pos(' 303 ') > 0 & e8~pos('Live App') > 0 & e9~pos(' 303 ') > 0 & qp(loc, 'state') == 'live' & at \== '' & e11~pos('"echo.say"') > 0
call report 'LV03', ok, e1~left(30) '|' e4~length e6~length '|' e7~left(40) '|' e8~length '|' e9~left(40) '|' e10~left(60) '|' e11~left(60)

/* LV04 */
bodyF = work || 'listen.json'
call charout bodyF, listenBody(9); call charout bodyF
outF = work || 'held.txt'
lcmd = "-o '"outF"' -w '%{http_code} %{time_total}' -H 'Mcp-Method: subscriptions/listen' -H 'MCP-Protocol-Version: 2026-07-28' -H 'Content-Type: application/json' -H 'Authorization: Bearer "annAt"' --data-binary @'"bodyF"'" BASE || '/mcp'
m = .HttpsCall~new(curlCmd lcmd)~start('run')
call liFor 2
x = pl~companyPluginSet('zz', 'other', .false)
res = waitLi(m)
x = pl~companyPluginSet('zz', 'other', .true)
held = fileText(outF)
call report 'LV04', res~word(1) = 200 & res~word(2) < 7 & held~pos('list_changed') > 0 & held~pos('"id":9,"result"') > 0, res held

/* LV05 */
m = .HttpsCall~new(curlCmd lcmd)~start('run')
call liFor 1.5
x = time('R')
.output~destination(os)
stopped = li~stop
.output~destination
tStop = time('E')
res = m~result
held = fileText(outF)
after = curl("-w '%{http_code}'" BASE || '/health')
call report 'LV05', stopped & tStop < 7 & res~word(1) = 200 & held~pos('"id":9,"result"') > 0 & after == '000' & li~server~activeConnectionCount = 0 & li~server~lifecycleState == 'stopped', stopped tStop res after li~server~lifecycleState
os~close

/* ---- HL13, LV06 ---- */
logs = allLogs(plCfg~LOGS)
sout = fileText(srvOut)
leak = ''
do s over secretsSeen
  if s == '' | s~length < 16 then do; leak = leak 'EMPTY'; iterate; end
  if logs~pos(s) > 0 then leak = leak 'log:' || s~left(6)
  if sout~pos(s) > 0 then leak = leak 'out:' || s~left(6)
end
keyLine = .stream~new(key)~arrayIn[2]
tick = go('GET', '/fronted/download/SECRETTICKET123', '')
logs = allLogs(plCfg~LOGS)
httpBad = ''
do l over logs~makeArray('0a'x)
  p = l~pos(': http ')
  if p = 0 then iterate
  t = l~substr(p + 2)
  if t~words \= 4 & t~left(12) \== 'http handler' then httpBad = httpBad '[' || t || ']'
  if t~pos('?') > 0 & t~word(3) \== '?' then httpBad = httpBad '[' || t || ']'
  if t~pos('example.test') > 0 then httpBad = httpBad '[' || t || ']'
end
ok = leak == '' & httpBad == '' & logs~pos('SECRETTICKET123') = 0 & logs~pos('http GET /fronted/download/... 404') > 0 & logs~pos('http POST /token 200') > 0 & sout~pos('ACCESS ') = 0
call report 'HL13', ok, 'leak' leak 'bad' httpBad tick~status
call report 'LV06', leak == '' & sout~length > 0 & sout~pos(keyLine) = 0 & logs~pos(keyLine) = 0 & sout~pos('ERROR') = 0, leak sout~left(300)
exit 0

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
  if up & \stopped then return waitLi(.HttpsCall~new(curlCmd cArgs)~start('run'))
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
