/* unit_exempt.rex -- dev35: tools and doors that are outside the allowance, against the sealed expectations EX01-EX08
 * (tests/exempt/expected.txt, REQ-00014645).  PV14 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Usage: rexx tests/with_crypto.rex tests/unit_exempt.rex WORKDIR HOLDPKG BRIDGE
 * Prints "<id> PASS" or "<id> FAIL <detail>". */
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
CARD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-8', 'PLAN MONTHLY 1', 'RATE DESK.WORK 0.5', 'RATE PROV.LOOKUPS 0.1')
cfg = node('n1', .array~of('desk', 'prov'), CARD); svc = up(cfg)
sid = signIn(svc, mailer, 'tom@example.test'); at = bearer(sid); acc = svc~signin~resolve(sid)
c1 = 'cm_session='sid
KEY = svc~makeProgramKey('p', 'desk', '9', sid)~value['key']
KP = svc~makeProgramKey('q', 'desk', '9', sid)~value['key']
cls = svc~plugins~surfaceClass('desk'); none = .directory~new

/* ---- EX01 ---- */
res = ''
do t over .array~of('tools|OUTSIDE|1', 'tools|INSIDE|0', 'tools|outside|0', 'tools||0', 'tools|true|0', 'tools|list|0', 'tools|absent|1', 'doors|OUTSIDE|1', 'doors|NONE|0', 'doors|true|0', 'doors|absent|1')
  parse var t kind '|' v '|' want
  m = .json~fromJson(fileBytes(here'tests/exempt/fixtures/desk/cornerman.plugin.json')); d = m[kind][1]
  select
    when v == 'true' then d['allowance'] = .JSONBoolean~true
    when v == 'list' then d['allowance'] = .array~of('OUTSIDE')
    when v == 'absent' then nop
    otherwise d['allowance'] = v
  end
  call putText work'm.json', .json~toJson(m)
  pm = .CmPluginManifest~new(work'm.json')
  if pm~ok \= want then res = res '['t pm~problem']'
  else if want = 0 & pm~problem~pos('allowance must be OUTSIDE') = 0 then res = res '['t pm~problem']'
  else if want = 1 then do
    if kind == 'tools' then got = pm~tools[1]['outside']; else got = pm~doors[1]['outside']
    if got \= (v == 'OUTSIDE') then res = res '['t 'read as' got']'
  end
end
call report 'EX01', res == '', res

/* ---- EX04: something is left ---- */
r1 = svc~mcpToolCall('desk.review', none, hdr(at)); r2 = svc~mcpToolCall('desk.review', jd('deep', 'yes'), hdr(at)); a1 = api(svc, KEY, '/api/desk-review/x'); u0 = usage(svc, sid)
log1 = logText(cfg)
r3 = svc~mcpToolCall('desk.paid', none, hdr(at)); u1 = usage(svc, sid)
ok = errCode(r1) == '' & errCode(r2) == '' & a1 = 200 & u0['usedWlu'] == '0' & u0['charges']~items = 0 & errCode(r3) == '' & u1['usedWlu'] == '0.5'
ok = ok & log1~countStr('allowance: desk.review is outside the allowance; its fact DESK.WORK is not charged') = 2 & log1~countStr('desk.review is outside the allowance; its fact PROV.LOOKUPS is not charged') = 1 & log1~countStr('desk.door_review is outside the allowance; its fact DESK.WORK is not charged') = 1
ex4 = ok; ex4d = errCode(r1) errCode(r2) a1 u0['usedWlu'] errCode(r3) u1['usedWlu']

/* ---- EX02, EX03: nothing is left ---- */
a1 = api(svc, KEY, '/api/desk-paid/x'); u2 = usage(svc, sid); before = cls~ran
r1 = svc~mcpToolCall('desk.paid', none, hdr(at)); a2 = api(svc, KEY, '/api/desk-paid/x'); after = cls~ran
r2 = svc~mcpToolCall('desk.review', jd('deep', 'yes'), hdr(at)); a3 = api(svc, KEY, '/api/desk-review/x'); u3 = usage(svc, sid)
call report 'EX02', u2['usedWlu'] == '1' & errCode(r1) == 'ALLOWANCE_USED' & before = after & errCode(r2) == '' & flatOf(r2)~pos('reviewed') > 0, u2['usedWlu'] errCode(r1) before after errCode(r2) flatOf(r2)
call report 'EX03', a1 = 200 & a2 = 429 & a3 = 200, a1 a2 a3
call report 'EX04', ex4 & u3['usedWlu'] == '1' & u3['charges']~items = u2['charges']~items, ex4d u3['usedWlu']

/* ---- EX06: the other refusals stay ---- */
b1 = svc~mcpToolCall('desk.review', jd('other', 'x'), hdr(at)); b2 = svc~mcpToolCall('desk.review', none, hdr('nobody')); b3 = api(svc, 'cmk_nobody', '/api/desk-review/x')
x = svc~pluginEntitle(acc~TENANT, 'desk', .false); b4 = svc~mcpToolCall('desk.review', none, hdr(at)); b5 = api(svc, KEY, '/api/desk-review/x'); x = svc~pluginEntitle(acc~TENANT, 'desk', .true)
x = svc~pluginSetState('desk', 'DEGRADED', 'test'); b6 = svc~mcpToolCall('desk.review', none, hdr(at)); b7 = api(svc, KEY, '/api/desk-review/x'); x = svc~pluginSetState('desk', 'AVAILABLE', '')
do 120; b8 = api(svc, KP, '/api/desk-review/x'); end; b9 = api(svc, KP, '/api/desk-review/x')
b10 = svc~mcpToolCall('desk.review', none, hdr(at))
cfgO = node('n2', .array~of('desk', 'prov', 'ruler'), .nil); svcO = up(cfgO); sidO = signIn(svcO, mailer, 'oda@example.test'); KO = svcO~makeProgramKey('o', 'ruler', '9', sidO)~value['key']; b11 = api(svcO, KO, '/api/desk-review/x')
ok = errCode(b1) == 'INVALID_ARGUMENT' & b2~hasIndex('KIND') & b3 = 401 & wordpos(errCode(b4), 'NOT_ENTITLED NOT_FOUND') > 0 & b5 = 403 & errCode(b6) \== '' & b7 = 503 & b8 = 200 & b9 = 429 & errCode(b10) == '' & b11 = 403
call report 'EX06', ok, errCode(b1) b2~hasIndex('KIND') b3 errCode(b4) b5 errCode(b6) b7 b8 b9 errCode(b10) b11

/* ---- EX05: a book that is not sound ---- */
cfgX = node('n3', .array~of('desk', 'prov'), 'bad'); svcX = up(cfgX); sidX = signIn(svcX, mailer, 'xan@example.test'); atX = bearerOf(svcX, sidX); KX = svcX~makeProgramKey('x', 'desk', '9', sidX)~value['key']
r1 = svcX~mcpToolCall('desk.paid', none, hdr(atX)); r2 = svcX~mcpToolCall('desk.review', jd('deep', 'yes'), hdr(atX)); a1 = api(svcX, KX, '/api/desk-paid/x'); a2 = api(svcX, KX, '/api/desk-review/x')
call report 'EX05', errCode(r1) == 'ALLOWANCE_UNAVAILABLE' & errCode(r2) == '' & a1 = 503 & a2 = 200, errCode(r1) errCode(r2) a1 a2

/* ---- EX07 ---- */
lg = logText(cfg); say1 = lg~countStr('plugins: desk.review is outside the allowance'); say2 = lg~countStr('plugins: desk.door_review is outside the allowance')
cfgT = node('n4', .array~of('desk', 'prov'), CARD); f = cfgT~PLUGINS'/desk/cornerman.plugin.json'
m = .json~fromJson(fileBytes(f)); m['tools'][1]['allowance'] = 'OUTSIDE'; call putText f, .json~toJson(m); svcT = up(cfgT)
ok = say1 = 1 & say2 = 1 & lg~pos('plugins: desk.paid is outside') = 0 & lg~pos('plugins: desk.door_paid is outside') = 0 & svcT~plugins~stateOf('desk') \== 'AVAILABLE'
call report 'EX07', ok, say1 say2 svcT~plugins~stateOf('desk') svcT~plugins~reasonOf('desk')

/* ---- EX08 ---- */
sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR)
x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc); x = li~start(svc)
w1 = web('GET', '/programs', 'cm_session='sidR); w2 = web('POST', '/programs', 'cm_session='sidR, 'action=make&name=x&plugin=desk&days=5'); w3 = web('POST', '/programs', 'cm_session='sidR, 'action=end&id=0123456789abcdef'); w4 = web('GET', '/programs', c1); w5 = web('GET', '/programs', '')
x = li~stop
ok = w1[1] = 403 & w2[1] = 403 & w3[1] = 403 & w4[1] = 200 & w5[1] = 401 & w1[2]~pos('Your account is read-only') > 0 & w2[2]~pos('Your account is read-only') > 0 & w2[2]~pos('cmk_') = 0 & svc~programs~list(rita~ACCOUNT)~items = 0
call report 'EX08', ok, w1[1] w2[1] w3[1] w4[1] w5[1]
say 'VERSIONS' .ShCornerman~module_version .CmPluginManifest~module_version .CmHttpDoor~module_version      /* PV14 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  exit 1

/* ------------------------------------------------------------------ */
node: procedure expose work holdDir here bridge
  /* a node with test plugins; lines: .nil no wlu.book, 'bad' one that is not sound, or the lines to sign */
  use arg name, plugs, lines = .nil
  c = config(name, 0)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/programs/fixtures/." "'here'tests/exempt/fixtures/." "'here'tests/allowance/fixtures/prov" "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    pb~append('PLUGIN id='d 'version=0.1 manifest='.SHA256~new(fileBytes(c~PLUGINS'/'d'/cornerman.plugin.json'))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines == 'bad' then call putText c~SECRETS'/wlu.book', 'CORNERMAN-WLU-BOOK 1'
  else if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

bearerOf: procedure expose site
  use arg svc, s
  return bearer(s)

up: procedure expose mailer clock
  use arg c
  return .ShCornerman~new(c, mailer, .ShRecordedTransport~new, clock)

api: procedure
  /* the status of one call, asked of the service itself */
  use arg s, key, path
  return s~apiCall(key, 'GET', path, '', .directory~new, '')['STATUS']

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



::requires "CornermanAllowance.cls"

::requires "CornermanService.cls"
::requires "CornermanSelfTest.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "CornermanPluginProbe.cls"
