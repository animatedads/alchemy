/* unit_userpages.rex -- dev31: the person's own pages, /keys and /opinions, against the sealed expectations
 * KP01-KP13 (tests/userpages/expected.txt, REQ-00014199).  PV10 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/with_crypto.rex tests/unit_userpages.rex WORKDIR HOLDPKG BRIDGE
 * Every page is asked over TLS from a live listener with curl.  The provider is tests/outside_fixture.rex.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil
t2 = holdDir'tests/test2_haiku/'
fx = here'tests/opinion/fixtures/xai_responses.json'
KEY = 'xai-USERPAGES-0123456789-NOT-REAL'
ask = 'Does S add <b>anything</b> beyond the verdict of A?'
site = 'https://cornerman.rasenfalcon.com'
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
fixN = 0; fixPids = ''; webN = 0
pki = work'pki'
address system 'mkdir -p "'pki'"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=good Test CA" -keyout "'pki'/good-ca.key" -out "'pki'/good-ca.pem"'
call cert 'good', 'good', 'localhost'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'

cfg = config('n1', 0)
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = pki'/good-ca.pem'; cfg~OUTSIDETIMEOUT = 30
cfg~LISTENPORT = 0; cfg~TLSCERT = work'tls.crt'; cfg~TLSKEY = work'tls.key'; cfg~LISTENWORKERS = 4
mailer = .ShRecordedMailer~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 11, 0, 0)
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, clock)
port = provider('good')
svc~broker~providers~provider('xai')~URL = 'https://localhost:'port'/v1/responses'
svc~outside(.CmEgress~new(cfg))
li = .CmListener~new(cfg)
up = li~start(svc)

/* ---- KP01: signed out ---- */
a = web('GET', '/keys', '')
b = web('GET', '/opinions', '')
c = web('POST', '/keys', '', 'action=store&provider=xai&key='KEY'&percall=1&daily=2')
ok = a[1] = 401 & b[1] = 401 & c[1] = 401 & a[2]~pos('action="/signin"') > 0 & b[2]~pos('action="/signin"') > 0 & a[2]~pos('xai') = 0 & a[2]~pos('type="password"') = 0
call report 'KP01', ok, a[1] b[1] c[1]

/* ---- two people sign in, over the site ---- */
w = web('POST', '/signin', '', 'email=tom%40example.test')
parse value mailer~sent[mailer~sent~items]~TEXT with . '?t=' tok '0a'x .
w = web('POST', '/signin/confirm', '', 't='tok~strip)
tomC = w[4]; signedIn = w[2]
sid = tomC~substr(tomC~pos('=') + 1)
annS = signIn(svc, mailer, 'ann@example.test'); annC = 'cm_session='annS
tenant = svc~signin~resolve(sid)~TENANT; tenant2 = svc~signin~resolve(annS)~TENANT

/* ---- KP02, KP03 ---- */
p0 = web('GET', '/keys', tomC)
s1 = web('POST', '/keys', tomC, 'action=store&provider=xai&key=first-key-to-replace&percall=0.50&daily=1')
s2 = web('POST', '/keys', tomC, 'action=store&provider=xai&key='KEY'&percall=1.00&daily=10.00')
p2 = web('GET', '/keys', tomC)
pA = web('GET', '/keys', annC)
ok = p0[1] = 200 & p0[2]~countStr(': no key') = svc~broker~providers~order~items & p2[1] = 200 & p2[2]~pos('xai: key stored') > 0 & p2[2]~pos('1.00 USD for one call and 10.00 USD a day') > 0
do i = 1 to KEY~length - 9; if p2[2]~pos(KEY~substr(i, 10)) > 0 then ok = .false; end
call report 'KP02', ok, p0[1] p2[1] p2[2]~right(900)
ok = s1[1] = 303 & s1[3] == '/keys' & s2[1] = 303 & svc~vault~reveal(tenant, 'xai') == KEY & svc~vault~reveal(tenant2, 'xai') == .nil & pA[2]~pos('key stored') = 0
call report 'KP03', ok, s1[1] s1[3] s2[1]

/* ---- KP04 ---- */
res = ''
do t over .array~of('provider=nobody&key=goodkey-123&percall=1&daily=2', 'provider=xai&key=&percall=1&daily=2', 'provider=xai&key=short12&percall=1&daily=2', 'provider=xai&key='copies('k', 513)'&percall=1&daily=2', 'provider=xai&key=has%20space-123&percall=1&daily=2', 'provider=xai&key=bell%07-1234567&percall=1&daily=2', 'provider=xai&key=goodkey-123&percall=0&daily=2', 'provider=xai&key=goodkey-123&percall=1&daily=1001', 'provider=xai&key=goodkey-123&percall=1e2&daily=200', 'provider=xai&key=goodkey-123&percall=-1&daily=2', 'provider=xai&key=goodkey-123&percall=3&daily=2', 'provider=xai&key=goodkey-123&daily=2')
  r = web('POST', '/keys', tomC, 'action=store&'t)
  parse var t 'key=' k '&'
  if r[1] \= 400 | (k~length > 7 & r[2]~pos(k) > 0) then res = res '['t~left(60)':' r[1]']'
end
r = web('POST', '/keys', tomC, 'action=other&provider=xai')
if r[1] \= 400 then res = res '[action' r[1]']'
c4 = svc~vault~caps(tenant, 'xai')
call report 'KP04', res == '' & svc~vault~reveal(tenant, 'xai') == KEY & c4~DAILY_CAP == '10.00' & svc~vault~providers(tenant)~items = 1, res

/* ---- KP05 ---- */
x = web('POST', '/keys', tomC, 'action=store&provider=openai&key=openai-not-real-1&percall=1&daily=2')
x5 = web('POST', '/keys', tomC, 'action=remove&provider=openai')
ok = x[1] = 303 & x5[1] = 303 & svc~vault~reveal(tenant, 'openai') == .nil & svc~vault~reveal(tenant, 'xai') == KEY
call report 'KP05', ok, x[1] x5[1]

/* ---- a program connects as an MCP client for Tom ---- */
tomAt = bearer(sid)
call stuckMcp tomAt
svc~vault~store(tenant2, 'xai', KEY, '1.00', '10.00')
call stuck annS

/* ---- KP12, KP06 ---- */
m = tool('opinion.prepare', '{"sessionId":"s3","ask":' || .CmJson~quote(ask) || ',"provider":"xai"}', tomAt)
parse var m '"quoteId":"' q1 '"'
ap = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', 'ANNS-OWN-QUESTION', 'provider', 'xai'), annS)
q2 = ap~value['quoteId']
ok = m~pos('"confirmAt":"'site'/opinions"') > 0 & m~pos('call opinion.send') > 0 & signedIn~pos('href="/keys"') > 0 & signedIn~pos('href="/opinions"') > 0
svc~outside('OFF')
svc~broker~opinionMode = 'SYNC'; svc~broker~confirmAt = ''
sy = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', 'sync', 'provider', 'xai'), annS)
ok = ok & sy~ok & \sy~value~hasIndex('confirmAt')
svc~outside(.CmEgress~new(cfg))
call report 'KP12', ok, m~left(300)
o1 = web('GET', '/opinions', tomC)
oA = web('GET', '/opinions', annC)
packet = ap~value['packet']
ok = o1[1] = 200 & o1[2]~pos('value="'q1'"') > 0 & o1[2]~pos('xai') > 0 & o1[2]~pos('USD, billed to your key') > 0 & o1[2]~pos('>Confirm</button>') > 0
ok = ok & o1[2]~pos('ANNS-OWN') = 0 & o1[2]~pos(q2) = 0 & oA[2]~pos(q2) > 0 & oA[2]~pos(q1) = 0 & oA[2]~pos(esc(packet)) > 0 & packet~length > 500
call report 'KP06', ok, o1[1] oA[2]~pos(esc(packet)) o1[2]~left(700)

/* ---- KP07 ---- */
n1 = web('POST', '/opinions', tomC, 'quote='q2)
n2 = web('POST', '/opinions', tomC, 'quote=QNOSUCH')
stillA = svc~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q2), annS)~value['status']
y1 = web('POST', '/opinions', tomC, 'quote='q1)
y2 = web('POST', '/opinions', tomC, 'quote='q1)
stT = svc~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q1), sid)~value['status']
ok = n1[1] = 400 & n2[1] = 400 & stillA == 'PENDING_CONFIRMATION' & y1[1] = 303 & y1[3] == '/opinions' & y2[1] = 400 & stT == 'CONFIRMED'
call report 'KP07', ok, n1[1] n2[1] stillA y1[1] y2[1] stT

/* ---- KP13: send over MCP, and the reply comes back over MCP ---- */
s13 = tool('opinion.send', '{"quoteId":"'q1'"}', tomAt)
do i = 1 to 60
  st = tool('opinion.status', '{"quoteId":"'q1'"}', tomAt)
  if st~pos('"status":"DISPATCHED"') = 0 then leave
  n = li~pump(.1)
end
first = .CmJsonProbe~reply(fileBytes(fx))~left(40)
req = fileBytes(work'live/requests')
ok = up & s13~pos('"status":"DISPATCHED"') > 0 & st~pos('"status":"SENT"') > 0 & first~length = 40 & st~pos(first) > 0 & req~pos('Bearer' KEY) > 0 & req~countStr('Bearer') = 1
call report 'KP13', ok, s13~left(200) '|' st~left(500) '|' first

/* ---- KP08 ---- */
do i = 1 to 11
  z = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', 'old' i, 'provider', 'xai'), sid)
end
o8a = web('GET', '/opinions', tomC)
clock~fixed = clock~fixed + .TimeSpan~fromMinutes(16)
o8b = web('GET', '/opinions', tomC)
ok = o8a[2]~countStr('>Confirm</button>') = 11 & o8a[2]~pos(': SENT,') > 0 & o8b[2]~countStr('>Confirm</button>') = 0 & o8b[2]~countStr(': EXPIRED') = 10 & o8b[2]~pos('No second opinion waits') > 0
call report 'KP08', ok, o8a[2]~countStr('>Confirm</button>') o8b[2]~countStr(': EXPIRED')

/* ---- KP09 ---- */
g1 = web('POST', '/keys', tomC, 'action=remove&provider=xai', 'https://evil.example')
g2 = web('POST', '/keys', tomC, 'action=remove&provider=xai', 'none')
g3 = web('POST', '/opinions', tomC, 'quote='q1, 'https://evil.example')
g4 = web('POST', '/keys', tomC, 'action=remove&provider=xai&provider=openai')
ok = g1[1] = 403 & g2[1] = 403 & g3[1] = 403 & g4[1] = 400 & svc~vault~reveal(tenant, 'xai') == KEY
ok = ok & o1[2]~pos('<b>anything</b>') = 0 & o1[2]~pos('&lt;b&gt;anything&lt;/b&gt;') > 0
call report 'KP09', ok, g1[1] g2[1] g3[1] g4[1]

/* ---- KP10 ---- */
au = svc~authority
res = ''
wf = au~webFields; se = au~sensitive
do k over .array~of('KEYS.LIST', 'KEYS.STORE', 'KEYS.REMOVE', 'OPINION.PENDING')
  if \wf~hasIndex(k) then res = res '['k 'no action]'
  if (k~pos('KEYS.STORE') + k~pos('KEYS.REMOVE') > 0) \= se~hasIndex(k) then res = res '['k 'ticket]'
end
f10 = args('provider', 'xai', 'apiKey', 'other-key-123456', 'perCallCap', '1', 'dailyCap', '2')
nt = au~gateway~web('KEYS.STORE', f10, sid, '')
rt = au~gateway~web('KEYS.REMOVE', args('provider', 'xai'), sid, 'NOTATICKET')
if nt~ok | rt~ok then res = res '[without a ticket:' nt~code rt~code']'
do k over .array~of('keys.list', 'keys.store', 'keys.remove', 'opinion.pending', 'opinion.confirm')
  r = tool(k, '{"provider":"xai","apiKey":"other-key-123456","perCallCap":"1","dailyCap":"2","quoteId":"'q1'"}', tomAt)
  if r~pos('"isError":true') = 0 & r~pos('"error"') = 0 then res = res '['k 'over MCP:' r~left(120)']'
  if r~pos('key stored') + r~pos('hasKey') > 0 then res = res '['k 'told]'
end
ev = au~webDoor~auditEvents
seen = ''
do e over ev; if seen~wordPos(e['METHOD']) = 0 then seen = seen e['METHOD']; end
do k over .array~of('KEYSLIST', 'KEYSSTORE', 'KEYSREMOVE', 'OPINIONPENDING'); if seen~wordPos(k) = 0 then res = res '['k 'not audited]'; end
call report 'KP10', res == '' & svc~vault~reveal(tenant, 'xai') == KEY, res

/* ---- KP11 ---- */
x = li~stop
text = ''
address system 'find "'cfg~LOGS'" -type f' with output using (files. )
do i = 1 to files.0; text = text || fileBytes(files.i); end
do e over ev; do k over e~allIndexes; text = text e[k]~string; end; end
address system 'grep -r -l -a "'KEY'" "'cfg~ROOT'"' with output using (hits. )
part = KEY~substr(5, 12)
ok = text~pos(KEY) = 0 & text~pos(part) = 0 & text~pos('first-key-to') = 0 & text~pos('goodkey-123') = 0 & text~pos('provider key stored by user; provider xai') > 0 & hits.0 = 0
call report 'KP11', ok, hits.0

do p over fixPids~space~makeArray(' ')
  if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
end
say 'VERSIONS' .ShCornerman~module_version .CmListener~module_version .CmListener~module_lastChanged .CmUserSurface~module_version .CmUserSurface~module_lastChanged      /* PV10 reads this (run_tests.sh) */
return 0

died:
  /* a fault in this test: say where, stop what was started, and let the run end */
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  do p over fixPids~space~makeArray(' ')
    if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
  end
  exit 1

/* ------------------------------------------------------------------ */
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

tool: procedure expose work li site webN
  /* a tools/call over TLS (protocol 2025-11-25); answers the body, with the tool's own JSON text unescaped */
  use arg name, argJson, at
  webN = webN + 1
  o = work'web'webN
  call putText o'.f', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'name'","arguments":'argJson'}}'
  cmd = 'curl --noproxy "*" -s -m 20 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-11-25" -H "Authorization: Bearer 'at'"'
  r = run1(cmd site'/mcp', o)
  return r[2]~changeStr('\"', '"')

esc: procedure
  use arg text
  return text~changeStr('&', '&amp;')~changeStr('<', '&lt;')~changeStr('>', '&gt;')~changeStr('"', '&quot;')~changeStr("'", '&#39;')

stuckMcp: procedure expose work li site webN t2
  /* session s3, stuck, over MCP */
  use arg at
  q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
  cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
  do n = 0 to 3
    j = '{"sessionId":"s3","reply":' || .CmJson~quote(.stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x))
    if n = 0 then j = j || ',"question":' || .CmJson~quote(q) || ',"concepts":' || .CmJson~quote(cpt)
    r = tool('hold.check', j'}', at)
  end
  return

bearer: procedure expose svc site
  /* a client that registers itself, as a real one does, and Tom's consent; answers the access token */
  use arg s
  back = 'https://client.example.com/cb'
  verifier = copies('v3rif1er', 8)
  cl = svc~oauth~register(args('redirect_uris', .array~of(back), 'client_name', 'A real client', 'token_endpoint_auth_method', 'none'))~BODY['client_id']
  a = svc~oauth~authorize(args('client_id', cl, 'redirect_uri', back, 'response_type', 'code', 'code_challenge', .Pkce~challenge(verifier), 'code_challenge_method', 'S256', 'resource', site'/mcp', 'scope', 'cornerman', 'state', 'st'), s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  parse value ap~LOCATION with 'code=' code '&'
  return svc~oauth~token(args('grant_type', 'authorization_code', 'code', code, 'client_id', cl, 'redirect_uri', back, 'code_verifier', verifier, 'resource', site'/mcp'))~BODY['access_token']

cert: procedure expose pki
  use arg name, ca, host
  call putText pki'/'name'.ext', 'subjectAltName=DNS:'host || '0a'x
  call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN='host'" -keyout "'pki'/'name'.key" -out "'pki'/'name'.csr"'
  call sh 'openssl x509 -req -in "'pki'/'name'.csr" -CA "'pki'/'ca'-ca.pem" -CAkey "'pki'/'ca'-ca.key" -CAcreateserial -days 2 -extfile "'pki'/'name'.ext" -out "'pki'/'name'.crt"'
  return

provider: procedure expose work here pki fx httpsBridge fixN fixPids lastPid
  /* starts a provider with a certificate; answers its port.  Its folder is work/NAME (default live). */
  use arg certName, name = 'live'
  dir = work || name
  address system 'mkdir -p "'dir'"'
  call putText dir'/mode', 'OK' || '0a'x
  fixN = fixN + 1
  ready = work'fix'fixN'.ready'
  address system 'rexx "'here'tests/outside_fixture.rex" "'pki'/'certName'.crt" "'pki'/'certName'.key" "'ready'" "'dir'" "'fx'" "'httpsBridge'" > "'work'fix'fixN'.log" 2>&1 & echo $! > "'work'fix'fixN'.pid"'
  do i = 1 to 200 while \.File~new(ready)~exists; call SysSleep 0.1; end
  lastPid = linein(work'fix'fixN'.pid')
  fixPids = fixPids lastPid
  if \.File~new(ready)~exists then do; say 'provider did not start:' fileBytes(work'fix'fixN'.log'); return 0; end
  return linein(ready)

stuck: procedure expose svc t2
  /* session s3 of test2_haiku, stuck */
  use arg s
  q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
  cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
  do n = 0 to 3
    a = args('sessionId', 's3', 'reply', .stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x))
    if n = 0 then do; a['question'] = q; a['concepts'] = cpt; end
    r = svc~dispatch('SLEEPERHOLD.HOLD.CHECK', a, s)
  end
  return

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
  use arg name, port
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
  /* the provider is placed, as facts/newyork1.facts does with a model= line (DZ09): without it opinion.send is refused */
  till = .DateTime~new~ticks + 30 * 86400
  placed = .array~of('MODEL xai NODE:model-xai PROVIDER:xai WORKSPACE:xai-api ROUTE:https-xai')
  do e over .array~of('NODE:model-xai', 'PROVIDER:xai', 'WORKSPACE:xai-api', 'ROUTE:https-xai')
    placed~append('ENDPOINT' e 'US' till 'test provider terms')
  end
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', placed)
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


::class CmJsonProbe
::method reply class
  /* the first text in a recorded responses body */
  use strict arg json
  parse var json '"output_text"' . '"text":' rest
  parse value rest~strip with '"' t '\'
  return t

::requires "CornermanService.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
