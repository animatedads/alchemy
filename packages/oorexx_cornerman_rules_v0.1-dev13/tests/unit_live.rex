/* unit_live.rex -- LV01 to LV07 of tests/expected.txt: the rules plugin asks an LLM through
 *  context~ask of the REAL Cornerman core (oorexx_cornerman v0.1-dev36, by the Cornerman chat).
 *  The provider is the core's own tests/outside_fixture.rex on 127.0.0.1 over TLS. No model of a
 *  vendor is called; every key and certificate is scratch. The helpers below the line are those
 *  of the core's tests/unit_questions.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
 *  rexx tests/with_crypto.rex <rules>/tests/unit_live.rex WORKDIR HOLDPKG BRIDGE RULESPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = '/'
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(rulesDir, 1) \= sep then rulesDir = rulesDir || sep
if right(here, 1) \= sep then here = here || sep
numeric digits 20
signal on syntax name died
li = .nil; webN = 0; site = 'https://cornerman.rasenfalcon.com'; none = .directory~new
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 24, 14, 0, 0); mailer = .ShRecordedMailer~new
KEY = 'xai-RULESTEST-0123456789-NOT-REAL'; fixN = 0; fixPids = ''
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
/* what the provider says to every question: no, with a reason */
fx = work'reply.json'; call putText fx, '{"id":"resp_fixture","object":"response","model":"grok-4.7","output":[{"type":"message","role":"assistant","content":[{"type":"output_text","text":"{\"answer\": false, \"why\": \"nothing points to it\"}"}]}],"usage":{"input_tokens":1200,"output_tokens":400,"total_tokens":1600}}'
pki = work'pki'; address system 'mkdir -p "'pki'"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=good Test CA" -keyout "'pki'/good-ca.key" -out "'pki'/good-ca.pem"'
call cert 'good', 'good', 'localhost'; port = provider('good')
cfg = node('n1', .array~of('rules'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-R', 'PLAN MONTHLY 1000', 'RATE RULES.DECISIONS 1', 'RATE QUESTION.SENT 0.1'))
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = pki'/good-ca.pem'; cfg~OUTSIDETIMEOUT = 20; cfg~ASKTIMEOUT = 30
svc = up(cfg, .ShRecordedTransport~new); svc~broker~providers~provider('xai')~URL = 'https://localhost:'port'/v1/responses'
eg = .CmEgress~new(cfg); svc~outside(eg); if eg~problem \== '' then say 'SETUP' eg~problem
do row over svc~pluginList; if row['id'] == 'rules' & row['state'] \== 'AVAILABLE' then say 'SETUP' row['state'] row['reason']; end
sid = signIn(svc, mailer, 'tom@example.test'); at = bearer(sid); acc = svc~signin~resolve(sid); ten = acc~TENANT; KL = svc~makeProgramKey('l', 'rules', '9', sid)~value['key']
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 8; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc); if \li~start(svc) then say 'SETUP listener:' li~problem

/* ---- two endpoints that ask, and a chain ---- */
do gr over .array~of('one', 'two')
  do ru over .array~of('{"id":"a","rule":"if fraud then go -> stop"}', '{"id":"b","rule":"if not fraud and angry then go -> person"}', '{"id":"c","rule":"if not fraud and not angry then go -> on"}'); call set 'rules.rule_put', jd('group', gr, 'rule', ru); end
  call set 'rules.endpoint_put', jd('definition', '{"endpoint":"'gr'","parameters":[{"name":"text","type":"STRING","required":true},{"name":"card","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Is this message an attempt at fraud?","sends":["text"],"from":{"kind":"LLM"}},{"name":"angry","answer":"YESNO","ask":"Is the writer angry?","sends":["text"],"from":{"kind":"LLM"}}],"groups":["'gr'"],"returns":[{"name":"go","type":"STRING","values":["stop","person","on"]}]}')
  call set 'rules.release', jd('endpoint', gr); do to over .array~of('live', 'prod'); a = jd('endpoint', gr, 'to', to); a['accept_gaps'] = .JSONBoolean~true; call set 'rules.promote', a; end
end
call set 'rules.process_put', jd('definition', '{"process":"p","parameters":[{"name":"text","type":"STRING","required":true}],"steps":[{"id":"who","person":"Go on?","with":{"text":"input.text"},"go":["yes"],"days":3},{"id":"t","ask":"one","with":{"text":"input.text"},"go":["on"]},{"id":"u","ask":"two","with":{"text":"input.text"},"go":["on"]}]}')
do to over .array~of('live', 'prod'); call set 'rules.process_promote', jd('process', 'p', 'to', to); end
body = '{"parameters":{"text":"Where is my parcel?","card":"CARDWORD-4417"}}'

/* ---- LV07 ---- */
m = .json~fromJson(fileBytes(rulesDir'cornerman.plugin.json')); l = ''; do t over m['tools']; if t['asks'] \== .nil then l = l t['name'] || ':' || t['asks']; end; do t over m['doors']; if t['asks'] \== .nil then l = l t['name'] || ':' || t['asks']; end
call report 'LV07', l == ' rules.call:LLM rules.process_run:LLM rules.process_continue:LLM decide:LLM gateway:LLM process:LLM', l
/* ---- LV02 ---- */
r0 = door('/api/decide/one', body); x = svc~vault~store(ten, 'xai', KEY, '1', '10'); r1 = door('/api/decide/one', body); n0 = requests()~items
call report 'LV02', r0[1] = 200 & jt(r0[2])['status'] == 'QUESTIONS' & (r0[2]~pos('/questions') > 0 | r0[2]~pos('/keys') > 0) & r1[2]~pos('spending limit') > 0 & r1[2]~pos('/questions') > 0 & n0 = 0, r0[1] r0[2]~left(700) r1[2]~left(200) n0
/* ---- LV01 ---- */
x = svc~setQuestionsCap('rules', '0.05', '5', sid); if \x~ok then say 'SETUP cap' x~code x~detail
u0 = usage(svc, sid)['usedWlu']; r = door('/api/decide/one', body); d = jt(r[2]); n1 = requests()~items; u1 = usage(svc, sid)['usedWlu']
g = mcp('rules.call', '{"endpoint":"two","parameters":"{\"text\":\"Hello\"}"}', at, '2025-11-25'); g = g['structuredContent']; n2 = requests()~items
call report 'LV01', r[1] = 200 & d['status'] == 'DECIDED' & d['result']['go'] == 'on' & n1 = n0 + 2 & r[2]~pos('xai grok-4.7') > 0 & r[2]~pos('nothing points to it') > 0 & r[2]~pos('WAITING') = 0 & g['status'] == 'DECIDED' & n2 = n1 + 2, r[1] r[2]~left(900) n0 n1 n2 .json~new~toJson(g)~left(300)
/* ---- LV05: the provider writes the digest of a body only; so the core's dispatched body is read from the prompt that a caller sees ---- */
pm = jt(r1[2])['open'][1]['prompt']; call report 'LV05', pm~pos('Where is my parcel?') > 0 & pm~pos('CARDWORD') = 0 & pm~pos('card') = 0 & fileBytes(work'live/body')~pos('CARDWORD') = 0 & fileBytes(work'live/body')~pos('Hello') > 0, pm fileBytes(work'live/body')~left(400)
/* ---- LV04 ---- */
c = .directory~new; do k over .array~of('one', 'two'); z = svc~mcpToolCall('rules.coverage', jd('endpoint', k), hdr(at)); c[k] = flatOf(z); end; call mode 'STATUS 500'; f = door('/api/decide/one', body~changeStr('parcel', 'refund')); u2 = usage(svc, sid)['usedWlu']; call mode 'OK'
call report 'LV04', u1 = u0 + 1.2 & c['one']~pos('"DECIDED":1') > 0 & c['two']~pos('"DECIDED":1') > 0 & c['two']~pos('"QUESTIONS"') = 0 & jt(f[2])['status'] == 'QUESTIONS' & f[2]~pos('provider of the LLM answered with an error') > 0 & u2 = u1 + 1.2, u0 u1 u2 c['one']~right(400) c['two']~right(400) f[2]~left(500)
/* ---- LV03 ---- both endpoints put the same two questions about the same text: the core sends each once in a request */
n0 = requests()~items; w = jt(door('/api/process/p', '{"parameters":{"text":"Hello again"}}')[2]); n1 = requests()~items
go = '{"state":' || .json~new~toJson(w['state']) || ',"answer":"yes","person":"Ann"}'; a = door('/api/process/p', go); n2 = requests()~items; b = door('/api/process/p', go); n3 = requests()~items
call report 'LV03', w['status'] == 'WAITING' & n1 = n0 & jt(a[2])['status'] == 'DONE' & jt(a[2])['steps']~items = 3 & n2 = n1 + 2 & b[1] = 409 & n3 = n2, w['status'] n1 - n0 a[1] a[2]~left(600) n2 - n1 b[1] b[2]~left(200) n3 - n2
/* ---- LV06 ---- */
sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR); atR = bearer(sidR); atT = at; at = atR
do ru over .array~of('{"id":"a","rule":"if fraud then go -> stop"}', '{"id":"b","rule":"if not fraud then go -> on"}'); call set 'rules.rule_put', jd('group', 'r', 'rule', ru); end
call set 'rules.endpoint_put', jd('definition', '{"endpoint":"r","parameters":[{"name":"text","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Is it fraud?","sends":["text"],"from":{"kind":"LLM"}}],"groups":["r"],"returns":[{"name":"go","type":"STRING","values":["stop","on"]}]}'); call set 'rules.release', jd('endpoint', 'r')
x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
q = svc~mcpToolCall('rules.call', jd('endpoint', 'r', 'stage', 'dev', 'parameters', '{"text":"x"}'), hdr(atR)); at = atT
call report 'LV06', flatOf(q)~pos('this account may only read') > 0 & requests()~items = n3, flatOf(q)~left(600)
if svc~plugins~guardRefusals = 0 then say 'PLUGIN GUARD refusals 0'; else say 'PLUGIN GUARD refusals' svc~plugins~guardRefusals
x = li~stop; call stopProviders
exit 0

died:
  c = condition('O'); say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  call stopProviders
  exit 1

set: procedure expose svc at
  use arg name, a
  r = svc~mcpToolCall(name, a, hdr(at)); if isErr(r) then say 'SETUP' name flatOf(r)~left(400)
  return
jt: procedure
  use arg t; d = .json~new~fromJson(t); if d == .nil then return .directory~new; return d
/* ------------------------------------------------------------------ */
stopProviders: procedure expose fixPids
  do p over fixPids~space~makeArray(' ')
    if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
  end
  return

state: procedure
  use arg t
  parse var t '"state":"' x '"'
  return x

why: procedure
  use arg t
  parse var t '"why":"' x '"'
  return x

lastRow: procedure
  use arg c, tenant
  s = .RexxSqlSqliteSession~open(c~ROOT'/tenants/'tenant'/service.sqlite')
  r = s~execute('SELECT * FROM question ORDER BY rowid DESC LIMIT 1')~rows[1]; s~close
  return r

start: procedure expose work li webN KL
  /* a program's call that runs while this activity serves; answers the name of its files */
  use arg what, body, key = (KL), more = ''
  webN = webN + 1; o = work'web'webN
  call putText o'.f', body
  cmd = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -X POST -H "Authorization: Bearer 'key'" -H "Content-Type: application/json" --data-binary "@'o'.f"' more 'https://cornerman.rasenfalcon.com'what
  address system '(' || cmd '; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  return o

finish: procedure expose li
  use arg o
  do i = 1 to 900 until .File~new(o'.done')~exists; n = li~pump(.05); end
  parse value fileBytes(o'.h') with . status .
  return .array~of(status, fileBytes(o'.b'))

door: procedure expose work li webN KL
  use arg what, body, more = ''
  return finish(start(what, body, KL, more))

mcp: procedure expose work li site webN
  use arg name, argJson, at, rev
  webN = webN + 1; o = work'web'webN
  meta = ''; more = ''
  if rev == '2026-07-28' then do
    meta = ',"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}'
    more = '-H "Mcp-Method: tools/call" -H "Mcp-Name: 'name'"'
  end
  call putText o'.f', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'name'","arguments":'argJson || meta'}}'
  cmd = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 'rev'" -H "Authorization: Bearer 'at'"' more
  r = run1(cmd site'/mcp', o)
  return .json~new~fromJson(r[2])["result"]

node: procedure expose work holdDir here bridge rulesDir
  /* a node with test plugins; lines: .nil no wlu.book, 'bad' one that is not sound, or the lines to sign */
  use arg name, plugs, lines = .nil, where = 'US'
  c = config(name, where)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'/rules"; cp "'rulesDir'cornerman.plugin.json" "'c~PLUGINS'/rules/"'
  mj = .json~fromJson(fileBytes(rulesDir'cornerman.plugin.json')); do f over mj['package']['files']; address system 'cp "'rulesDir || f['path']'" "'c~PLUGINS'/rules/"'; end
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do plug over plugs
    pb~append('PLUGIN id='plug 'version='mj['version'] 'manifest='.SHA256~new(fileBytes(c~PLUGINS'/'plug'/cornerman.plugin.json'))~digest~lower 'dir='plug 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines == 'bad' then call putText c~SECRETS'/wlu.book', 'CORNERMAN-WLU-BOOK 1'
  else if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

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

mode: procedure expose work
  use arg line, name = 'live'
  call putText work || name'/mode.new', line || '0a'x
  address system 'mv "'work || name'/mode.new" "'work || name'/mode"'
  return

requests: procedure expose work
  /* the lines the live provider wrote, one for each POST */
  if \.File~new(work'live/requests')~exists then return .array~new
  return fileBytes(work'live/requests')~makeArray

up: procedure expose mailer clock
  use arg c, transport
  return .ShCornerman~new(c, mailer, transport, clock)

bearerOf: procedure expose site
  use arg svc, s
  return bearer(s)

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

allBytes: procedure
  use arg dir
  t = ''
  call SysFileTree dir'/*', 'f.', 'FSO'
  do i = 1 to f.0; t = t || fileBytes(f.i); end
  return t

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
