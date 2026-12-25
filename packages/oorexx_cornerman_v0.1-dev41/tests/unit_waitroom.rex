/* unit_waitroom.rex -- dev37: quiet connections hold no worker, connected programs, /revoke, usage.status and issuer,
 * against the sealed expectations WR01-WR10, CP01, CP02, RV01, UT01, SO01 (tests/waitroom/expected.txt).
 * PV16 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Usage: rexx tests/with_crypto.rex tests/unit_waitroom.rex WORKDIR HOLDPKG BRIDGE
 * The clients are curl, openssl s_client and plain sockets.  Prints "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil; webN = 0
site = 'https://cornerman.rasenfalcon.com'
nl = '0a'x
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)
mailer = .ShRecordedMailer~new
none = .directory~new
CR = '\r\n'
GET = 'GET /health HTTP/1.1'CR'Host: cornerman.rasenfalcon.com'CR || CR
cfg = node('n1', .array~of('judge'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-W', 'PLAN MONTHLY 0.05', 'RATE JUDGE.DECISIONS 0.01')); svc = up(cfg, .ShRecordedTransport~new)
sid = signIn(svc, mailer, 'tom@example.test'); acc = svc~signin~resolve(sid); c1 = 'cm_session='sid
sidA = signIn(svc, mailer, 'ann@example.test'); accA = svc~signin~resolve(sidA); cA = 'cm_session='sidA

/* ==== the listener: 4 workers ==== */
li = listen(cfg, 4, 60, 60)
hash = .SHA256~new(fileBytes(.HttpsServer~package~name))~digest~lower
x = web('GET', '/health', '')

/* ---- WR01 ---- */
quiet = .array~new
do 30; quiet~append(silent()); end
do 6; s = silent(); x = s~send('16030102000100'x); quiet~append(s); end      /* the beginning of a TLS greeting and no more */
do i = 1 to 12; call talk 'tls'i, 'sleep 60'; end
do i = 1 to 8; call talk 'idle'i, "printf '"GET"'; sleep 60"; end
do i = 1 to 6; call talk 'half'i, "printf 'GET /health HTTP/1.1\r\nHost: corner'; sleep 60"; end
x = time('R'); do until time('E') > 4; n = li~pump(.05); end
q = li~server~room~items; act = li~server~activeConnectionCount
worst = 0; good = 0
do 10
  x = time('R'); r = web('GET', '/health', ''); t = time('E')
  if r[1] = 200 then good = good + 1
  if t > worst then worst = t
end
idles = 0; do i = 1 to 8; if fileBytes(work'talk.idle'i)~pos('200 OK') > 0 then idles = idles + 1; end
call report 'WR01', good = 10 & worst < 2 & act = 62 & q = 62 & idles = 8, good worst act q idles

/* ---- WR10 ---- */
a = cpu(); x = time('R'); do until time('E') > 5; n = li~pump(.25); end; b = cpu(); t = time('E')
call report 'WR10', (b - a) / t < .2 & li~server~room~items = 62, (b - a) / t li~server~room~items

/* ---- WR02 ---- */
o = work'two'
r = run1(curl() '-D "'o'.h" -o "'o'.b" -w "%{num_connects} " 'site'/health' '-o "'o'.b2"' site'/health' '> "'o'.n"', o)
call talk 'later', "printf '"GET"'; sleep 3; printf '"GET"'; sleep 1"
x = time('R'); do until time('E') > 5.5; n = li~pump(.05); end
t = fileBytes(work'talk.later')
call report 'WR02', fileBytes(o'.n') == '1 0 ' & t~countStr('HTTP/1.1 200 OK') = 2, fileBytes(o'.n') t~countStr('HTTP/1.1 200 OK')

/* ---- WR05 ---- 3 MiB to a server of the same class that answers the body's hash */
big = copies('0123456789abcdef', 196608); call putText work'big', big
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
ec = .HttpsServerConfig~new; ec~bindAddress = '127.0.0.1'; ec~port = 0; ec~certificateFile = work'tls.crt'; ec~privateKeyFile = work'tls.key'; ec~bridgeDirectory = httpsBridge; ec~maxBodyBytes = 16777216; ec~connectionWorkers = 2
es = .CmHttpsServer~new(ec, 15, 60); es~interceptor(.Echo~new, 'beforeRequest', 'afterResponse'); running = es~start('serve')
do 100 until es~lifecycleState == 'accepting'; call SysSleep .05; end
ecurl = curl()~changeStr('127.0.0.1:'li~port, '127.0.0.1:'es~actualPort)
want = .SHA256~new(big)~digest~lower
o = work'big1'; r = run1(ecurl '--limit-rate 3M -D "'o'.h" -o "'o'.b" --data-binary "@'work'big" -H "Expect:"' site'/echo', o)
o = work'exp1'; r2 = run1(ecurl '-D "'o'.h" -o "'o'.b" --data-binary "@'work'big" -H "Expect: 100-continue"' site'/echo', o); h2 = fileBytes(o'.h')
es~stop
do i = 1 to 6; call talk 'halfbody'i, "printf 'POST /token HTTP/1.1\r\nHost: cornerman.rasenfalcon.com\r\nContent-Length: 50\r\n\r\nabc'; sleep 8"; end
x = time('R'); do until time('E') > 1.5; n = li~pump(.05); end
x = time('R'); rb = web('GET', '/health', ''); tb = time('E')      /* six half bodies, four workers */
call putText work'form', 'grant_type=none&pad='copies('x', 2000)
o = work'exp2'; r3 = run1(curl() '-D "'o'.h" -o "'o'.b" --data-binary "@'work'form" -H "Expect: 100-continue"' site'/token', o); h3 = fileBytes(o'.h')
ok = rb[1] = 200 & tb < 2 & r[1] = 200 & r[2] == want & r2[2] == want & h2~countStr('100 Continue') = 1 & h2~countStr('HTTP/1.1 200') = 1 & h3~countStr('100 Continue') = 1 & h3~countStr('HTTP/1.1 400') = 1 & fileBytes(work'exp2.b')~pos('unsupported_grant_type') > 0
call report 'WR05', ok, rb[1] tb r[1] r[2] h2~countStr('100 Continue') h3~left(200) fileBytes(work'exp2.b')

/* ---- WR06, WR07 ---- */
call talk 'pipe', "printf '"GET || "GET /nothing HTTP/1.1\r\nHost: cornerman.rasenfalcon.com\r\n\r\n"GET"'; sleep 1"
H = 'Host: cornerman.rasenfalcon.com'CR
odd = .array~of('b400|NONSENSE'CR || CR, 'h400|GET /health HTTP/1.1'CR || CR, 'c413|POST /mcp HTTP/1.1'CR || H'Content-Length: 99999999'CR || CR, 'n400|POST /mcp HTTP/1.1'CR || H'Content-Length: 12x'CR || CR, -
  'u414|GET /'copies('u', 9000) 'HTTP/1.1'CR || H || CR, 'l431|GET /health HTTP/1.1'CR || H'X-Long: 'copies('l', 34000), 'e501|POST /mcp HTTP/1.1'CR || H'Transfer-Encoding: chunked'CR || CR, 'v505|GET /health HTTP/2.0'CR || H || CR)
do t over odd; parse var t n '|' what; call talk n, "printf '"what"'; sleep 1"; end
x = time('R'); do until time('E') > 3; n = li~pump(.05); end
t = fileBytes(work'talk.pipe'); res = ''
do o over odd; parse var o n '|' .; if word(fileBytes(work'talk.'n), 2) \== n~substr(2) then res = res '['n fileBytes(work'talk.'n)~left(40)']'; end
p1 = t~pos('"role"'); p2 = t~pos('404'); p3 = t~lastPos('"role"')
call report 'WR06', t~countStr('200 OK') = 2 & p1 > 0 & p2 > p1 & p3 > p2, t~countStr('200 OK') p1 p2 p3
call report 'WR07', res == '', res

/* ---- WR04 ---- 128 connections at most; the quiet ones that came first go */
do 90; quiet~append(silent()); end
x = time('R'); do until time('E') > 3; n = li~pump(.05); end
act = li~server~activeConnectionCount; r = web('GET', '/health', ''); r2 = web('GET', '/usage', c1)
ends = isEnded(quiet[1]) isEnded(quiet[quiet~items - 1]) isEnded(quiet[quiet~items - 5])      /* the first one went, late ones stay */
call report 'WR04', ends == '1 0 0' & act = 128 & r[1] = 200 & r2[1] = 200 & li~server~activeConnectionCount <= 128 & .CmWaitingRoom~new(1, 1)~oldest == .nil, ends act r[1] r2[1] li~server~activeConnectionCount

/* ==== signing in, programs and usage, over the same listener ==== */
at1 = tokens(sid, 'First <app>'); at2 = tokens(sid, 'Second app'); at3 = tokens(sidA, 'Ann app')
/* ---- CP01 ---- */
w0 = web('GET', '/connected', ''); w1 = web('GET', '/connected', c1); wA = web('GET', '/connected', cA)
ok = w0[1] = 401 & w1[1] = 200 & w1[2]~pos('First &lt;app&gt;') > 0 & w1[2]~pos('Second app') > 0 & w1[2]~pos('Ann app') = 0 & w1[2]~pos('since 2026-12-23 14:00 UTC') > 0 & wA[2]~pos('Ann app') > 0 & wA[2]~pos('Second app') = 0
ok = ok & w1[2]~pos(at1['refresh_token']) = 0 & w1[2]~pos(at1['access_token']) = 0
call report 'CP01', ok, w0[1] w1[1] w1[2]~substr(1200, 500)
/* ---- CP02 ---- */
b0 = errCode(tryTool(at1)); e1 = web('POST', '/connected', c1, 'client='at1['client'], 'https://evil.example'); b1 = errCode(tryTool(at1))
eA = web('POST', '/connected', cA, 'client='at1['client']); b2 = errCode(tryTool(at1))
e2 = web('POST', '/connected', c1, 'client='at1['client']); b3 = tryTool(at1); f1 = refresh(at1); w2 = web('GET', '/connected', c1); b4 = errCode(tryTool(at2))
n = svc~mcpToolCall('oauth.revokeclient', jd('clientId', at2['client']), hdr(at2['access_token']))
ok = b0 == '' & e1[1] = 403 & b1 == '' & eA[1] = 400 & b2 == '' & e2[1] = 303 & b3~hasIndex('STATUS') & f1 == 'invalid_grant' & w2[2]~pos('First') = 0 & w2[2]~pos('Second app') > 0 & b4 == '' & errCode(n) == 'NEEDS_WEB'
call report 'CP02', ok, b0 e1[1] b1 eA[1] b2 e2[1] f1 b4 errCode(n)

/* ---- RV01 ---- */
a = tokens(sid, 'R one'); rb = tokens(sid, 'R two'); d = tokens(sid, 'R three')
r1 = web('POST', '/revoke', '', 'token='a['refresh_token']'&client_id='a['client'], 'none'); g1 = tryTool(a); f1 = refresh(a)
r2 = web('POST', '/revoke', '', 'token='rb['access_token']'&token_type_hint=access_token&client_id='rb['client'], 'none'); g2 = tryTool(rb); f2 = refresh(rb)
r3 = web('POST', '/revoke', '', 'token=no-such-token', 'none'); r4 = web('POST', '/revoke', '', 'token='d['refresh_token']'&client_id=another', 'none'); g4 = tryTool(d)
r5 = web('POST', '/revoke', '', 'x=1', 'none'); r6 = web('GET', '/revoke', ''); m = web('GET', '/.well-known/oauth-authorization-server', '')
ok = r1[1] = 200 & g1~hasIndex('STATUS') & f1 == 'invalid_grant' & r2[1] = 200 & g2~hasIndex('STATUS') & f2 == 'invalid_grant' & r3[1] = 200 & r4[1] = 200 & errCode(g4) == '' & r5[1] = 400 & r6[1] = 405 & m[2]~pos('"revocation_endpoint":"'site'/revoke"') > 0
call report 'RV01', ok, r1[1] f1 r2[1] f2 r3[1] r4[1] errCode(g4) r5[1] r6[1] m[2]~pos('revocation_endpoint')

/* ---- UT01 ---- */
K = svc~makeProgramKey('p', 'judge', '9', sid)~value['key']; h = .directory~new; h['content-type'] = 'application/json'
do 5; x = svc~apiCall(K, 'POST', '/api/judge/none', '', h, '{}'); end
full = svc~apiCall(K, 'POST', '/api/judge/none', '', h, '{}')['STATUS']
u0 = usage(svc, sid); u = svc~mcpToolCall('usage.status', none, hdr(at2['access_token'])); f = flatOf(u); u1 = usage(svc, sid)
sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR); aR = tokens(sidR, 'Rita app')
x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY); uR = svc~mcpToolCall('usage.status', none, hdr(aR['access_token']))
l = svc~mcpTools(hdr(aR['access_token']))['json']
cfgN = node('n2', .array~of('judge'), .nil); svcN = up(cfgN, .ShRecordedTransport~new); sidN = signIn(svcN, mailer, 'nob@example.test'); uN = svcN~mcpToolCall('usage.status', none, hdr(tokens(sidN, 'N', svcN)['access_token']))
ok = full = 429 & f~pos('"allowanceWlu":"0.05"') > 0 & f~pos('"usedWlu":"0.05"') > 0 & f~pos('"leftWlu":"0"') > 0 & f~pos('"startsAgain":"2027-01-01"') > 0 & f~pos('charges') = 0 & u1['charges']~items = u0['charges']~items & errCode(uR) == '' & l~pos('usage.status') > 0 & flatOf(uN)~pos('"counted":"no"') > 0
call report 'UT01', ok, full f errCode(uR) flatOf(uN)

/* ---- SO01 ---- */
cfgI = node('n3', .array~of('judge'), .nil); cfgI~ISSUER = 'https://test.example.test'; svcI = up(cfgI, .ShRecordedTransport~new)
svcI~outside(.CmEgress~new(cfgI)); ad = .CmMcpAdapter~new(svcI)
o1 = ad~handle('POST', hdr2('https://test.example.test'), '{}')~STATUS; o2 = ad~handle('POST', hdr2(site), '{}')~STATUS
call report 'SO01', svcI~siteOrigin == 'https://test.example.test' & svcI~broker~confirmAt == 'https://test.example.test/opinions' & o1 = 400 & o2 = 403 & svc~siteOrigin == site, svcI~siteOrigin svcI~broker~confirmAt o1 o2 svc~siteOrigin

/* ---- WR09 ---- a request is being read by the service while the listener stops */
q = li~server~room~items
do i = 1 to 3; call background 'stop'i, '/usage', c1; end
do 12; n = li~pump(.05); end
x = time('R'); done = li~stop; t = time('E'); call SysSleep .5
st = ''; do i = 1 to 3; st = st word(fileBytes(work'stop'i'.h'), 2); end
call report 'WR09', q > 60 & done & t < 3 & st~space == '200 200 200', q done t st

/* ---- WR03 ---- short limits */
li = listen(cfg, 4, 2, 4)
s1 = silent(); call talk 'cutt', "printf 'GET /health HTTP/1.1\r\nHost: corner'; sleep 30"; call talk 'cuti', "printf '"GET"'; sleep 30"; call talk 'cutb', "printf 'POST /token HTTP/1.1\r\nHost: cornerman.rasenfalcon.com\r\nContent-Length: 50\r\n\r\nabc'; sleep 40"
x = time('R'); do until time('E') > 1; n = li~pump(.05); end; a1 = li~server~activeConnectionCount
do until time('E') > 3.4; n = li~pump(.05); end; a2 = li~server~activeConnectionCount; r = web('GET', '/health', '')
do until time('E') > 6.5; n = li~pump(.05); end; a3 = li~server~activeConnectionCount
do until time('E') > 18; n = li~pump(.05); end; a4 = li~server~activeConnectionCount
ok = a1 = 4 & a2 = 2 & r[1] = 200 & a3 = 1 & a4 = 0 & word(fileBytes(work'talk.cutt'), 2) = 408 & fileBytes(work'talk.cuti')~countStr('HTTP/1.1') = 1 & word(fileBytes(work'talk.cutb'), 2) = 408
call report 'WR03', ok, a1 a2 r[1] a3 a4 fileBytes(work'talk.cutt')~left(30) fileBytes(work'talk.cutb')~left(30)
x = li~stop; li = .nil

/* ---- WR08 ---- another server: one that lost a method, in a process of its own */
call putText work'other.rex', ".HttpsConnection~delete('READREQUEST'); say .CmServerParts~check"nl"c = .directory~new; c~LISTENPORT = 0; c~TLSCERT = '"work"tls.crt'; c~TLSKEY = '"work"tls.key'; l = .CmListener~new(c); say l~start(.Dummy~new) l~problem"nl'::class Dummy'nl'::method unknown'nl"  return ''"nl'::requires "CornermanListener.cls"'nl
address system 'timeout -s KILL 20 rexx "'work'other.rex"' with output stem o.
call report 'WR08', o.0 >= 2 & o.1~pos('has no method READREQUEST') > 0 & o.2~word(1) = 0 & o.2~pos('SERVER_PARTS') > 0 & .CmServerParts~check == '' & hash == .SHA256~new(fileBytes(.HttpsServer~package~name))~digest~lower, o.0 o.1 '|' o.2
do s over quiet; s~close; end; s1~close
call killTalks
say 'VERSIONS' .ShCornerman~module_version .CmHttpDoor~module_version .CmListener~module_version .CmWaitingRoom~module_version      /* PV16 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  call killTalks
  exit 1

/* ------------------------------------------------------------------ */
listen: procedure expose work svc
  use arg cfg, workers, first, idle
  lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = workers; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'; lc~WAITFIRST = first; lc~WAITIDLE = idle
  l = .CmListener~new(lc)
  if \l~start(svc) then say '  listener:' l~problem
  return l

isEnded: procedure
  /* 1 when the other side has closed this connection */
  use arg s
  reads = .array~of(s); n = s~select(reads, .array~new, .array~new, .1)
  return n > 0

silent: procedure expose li
  /* a connection that says nothing */
  s = .Socket~new; x = s~connect(.InetAddress~new('127.0.0.1', li~server~actualPort)); return s

talk: procedure expose work li
  /* what a shell writes, over TLS, in the background; what comes back is in work/talk.NAME */
  use arg name, script
  call putText work'talk.'name'.sh', '('script') | openssl s_client -connect 127.0.0.1:'li~port '-servername cornerman.rasenfalcon.com -quiet -ign_eof > "'work'talk.'name'" 2>/dev/null'
  address system 'setsid sh "'work'talk.'name'.sh" >/dev/null 2>&1 & echo $! >> "'work'talk.pids"'
  return

killTalks: procedure expose work
  if .File~new(work'talk.pids')~exists then do p over fileBytes(work'talk.pids')~makeArray
    if datatype(p, 'W') then address system 'kill -- -'p '2>/dev/null; true'
  end
  return

background: procedure expose work li site
  use arg name, path, cook
  address system curl() '-D "'work || name'.h" -o /dev/null -H "Cookie: 'cook'"' site || path '>/dev/null 2>&1 &'
  return

curl: procedure expose work li
  return 'curl --noproxy "*" -s -m 30 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port

cpu: procedure
  /* this process's processor seconds */
  parse value linein('/proc/'SysQueryProcess('PID')'/stat') with . ')' rest
  call lineout '/proc/'SysQueryProcess('PID')'/stat'
  return (word(rest, 12) + word(rest, 13)) / 100

tokens: procedure expose svc site
  /* a program that registers itself and this person's consent; answers its tokens, and client */
  use arg s, name, v = (svc)
  back = 'https://client.example.com/cb'; verifier = copies('v3rif1er', 8)
  cl = v~oauth~register(args('redirect_uris', .array~of(back), 'client_name', name, 'token_endpoint_auth_method', 'none'))~BODY['client_id']
  a = v~oauth~authorize(args('client_id', cl, 'redirect_uri', back, 'response_type', 'code', 'code_challenge', .Pkce~challenge(verifier), 'code_challenge_method', 'S256', 'resource', site'/mcp', 'scope', 'cornerman', 'state', 'st'), s)
  ap = v~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  parse value ap~LOCATION with 'code=' code '&'
  t = v~oauth~token(args('grant_type', 'authorization_code', 'code', code, 'client_id', cl, 'redirect_uri', back, 'code_verifier', verifier, 'resource', site'/mcp'))~BODY
  t['client'] = cl
  return t

refresh: procedure expose svc
  use arg t
  b = svc~oauth~token(args('grant_type', 'refresh_token', 'refresh_token', t['refresh_token'], 'client_id', t['client']))~BODY
  if b['error'] == .nil then return 'fresh'
  return b['error']

tryTool: procedure expose svc
  use arg t
  return svc~mcpToolCall('policy.statement', .directory~new, hdr(t['access_token']))

hdr2: procedure
  use arg origin
  d = .directory~new; d['origin'] = origin; d['Origin'] = origin; return d

node: procedure expose work holdDir here bridge
  /* a node with test plugins; lines: .nil no wlu.book, 'bad' one that is not sound, or the lines to sign */
  use arg name, plugs, lines = .nil, where = 'US'
  c = config(name, where)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/programs/fixtures/." "'here'tests/exempt/fixtures/." "'here'tests/questions/fixtures/." "'here'tests/allowance/fixtures/prov" "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    pb~append('PLUGIN id='d 'version=0.1 manifest='.SHA256~new(fileBytes(c~PLUGINS'/'d'/cornerman.plugin.json'))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines == 'bad' then call putText c~SECRETS'/wlu.book', 'CORNERMAN-WLU-BOOK 1'
  else if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

up: procedure expose mailer clock
  use arg c, transport
  return .ShCornerman~new(c, mailer, transport, clock)

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end
  return d

usage: procedure
  use arg s, sid
  return s~usagePage(sid)~value

hdr: procedure
  use arg tok
  d = .directory~new; d['Authorization'] = 'Bearer' tok; return d
isErr: procedure
  use arg r
  if \r~hasIndex('isError') then return .true
  return r['isError']~value = 1
errCode: procedure
  use arg r
  if \isErr(r) then return ''
  return r['structuredContent']['code']~string
flatOf: procedure
  use arg r
  return .CmJson~canon(r['structuredContent'])
logText: procedure
  use arg c
  t = ''
  address system 'find "'c~LOGS'" -type f' with output using (files. )
  do i = 1 to files.0; t = t || fileBytes(files.i); end
  return t
web: procedure expose work li site webN
  /* one request with curl while this activity serves; answers (status, body, Location, session cookie) */
  use arg verb, path, cook, form = '', origin = ''
  webN = webN + 1
  o = work'web'webN
  if origin == '' then origin = site
  cmd = 'curl --noproxy "*" -s -m 20 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -X' verb
  if cook \== '' then cmd = cmd '-H "Cookie: 'cook'"'
  if verb == 'POST' then do
    call putText o'.f', form
    cmd = cmd '--data-binary "@'o'.f" -H "Content-Type: application/x-www-form-urlencoded"'
    if origin \== 'none' then cmd = cmd '-H "Origin: 'origin'"'
  end
  return run1(cmd site || path, o)

run1: procedure expose li
  use arg cmd, o
  address system '(' || cmd '; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  do i = 1 to 500 until .File~new(o'.done')~exists; n = li~pump(.05); end
  h = fileBytes(o'.h')~changeStr('0d'x, '')
  parse var h . status .
  loc = ''; sc = ''
  do l over h~makeArray
    parse var l n ':' v
    if n~lower == 'location' then loc = v~strip
    if n~lower == 'set-cookie' & v~strip~left(11) == 'cm_session=' then parse value v~strip with sc ';'
  end
  return .array~of(status, fileBytes(o'.b'), loc, sc)

signIn: procedure
  use arg s, mbox, who
  x = s~signin~request(who)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  return s~signin~confirm(tok~strip)~SESSION

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = arg(i + 1); end
  return d

fileBytes: procedure
  use arg file
  s = .stream~new(file)
  if s~open('read shared') \== 'READY:' then return ''
  t = s~charin(1, s~chars)
  s~close
  return t

putText: procedure
  use arg file, text
  s = .stream~new(file)
  s~open('write replace')
  s~charout(text)
  s~close
  return

config: procedure expose work holdDir here bridge
  /* where: US (newyork1), or UK (london1), whose people of zz.example have data that stays in the EU and the UK */
  use arg name, where
  d = work || name
  c = .directory~new
  c~ROOT = d'/state'
  c~SECRETS = d'/secrets'
  c~LOGS = d'/logs'
  c~ROLEFILE = d'/role'
  c~SNAPSHOTS = d'/snapshots'
  c~POLICIES = d'/policies'
  c~NODE = 'newyork1'
  c~ZONE = 'US'
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  c~CRYPTOBRIDGE = bridge
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main=newyork1' || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  till = .DateTime~new~ticks + 30 * 86400
  at = 'US'; nodeName = 'newyork1'; zone = 'US'
  if where == 'UK' then do
    at = 'GB'; nodeName = 'london1'; zone = 'UKEU'; c~NODE = nodeName; c~ZONE = zone
    call putText c~ROLEFILE, 'role=MAIN epoch=1 main=london1' || '0a'x
    call putText c~POLICIES'/zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')~makeString('L', '0a'x) || '0a'x
  end
  placed = .array~new
  do m over .array~of('xai' at, 'openai US')
    parse var m id country
    if id == 'openai' & where \== 'UK' then iterate      /* a US node here does not place it */
    placed~append('MODEL' id 'NODE:model-'id 'PROVIDER:'id 'WORKSPACE:'id'-api ROUTE:https-'id)
    do e over .array~of('NODE:model-'id, 'PROVIDER:'id, 'WORKSPACE:'id'-api', 'ROUTE:https-'id)
      placed~append('ENDPOINT' e country till 'test provider terms')
    end
  end
  x = .CmTestZones~write(c~SECRETS, nodeName, zone, placed)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  return c


sh: procedure
  use arg cmd
  address system cmd '>/dev/null 2>&1'
  return rc

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return



::requires "CornermanAllowance.cls"

::requires "CornermanService.cls"
::requires "CornermanSelfTest.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "CornermanPluginProbe.cls"

::class Echo
::method beforeRequest unguarded
  use arg request
  r = .HttpResponse~text(.SHA256~new(request~body)~digest~lower)
  return r
::method afterResponse unguarded
  use arg request, response
  return response
