/* unit_api.rex -- EC01 to EC11, EF12: the effects plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev44, by the Cornerman chat), over TLS from its own
 *  listener and over MCP. The set-up is that of tests/unit_doors.rex of the rules plugin, which has it from Cornerman's own tests.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
 *  rexx tests/with_crypto.rex <effects>/tests/unit_api.rex WORKDIR HOLDPKG BRIDGE EFFECTSPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'EFFECTS.TEST.WORK')
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(rulesDir, 1) \= sep then rulesDir = rulesDir || sep
if right(here, 1) \= sep then here = here || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE')
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client')

cfg = config('tc', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(cfg~SECRETS, 'newyork1', 'US', clients)
/* the plugin folder: the manifest and the files it pins, nothing else */
pdest = cfg~PLUGINS || sep || 'effects'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=effects version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=effects default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE EFFECTS.ANSWERS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'effects')
if st[1] \== 'AVAILABLE' then do; say 'EC01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0; end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'EC01 FAIL listener:' li~problem; exit 0; end
K1 = keyOf('cm_session='tomSid, 'shop'); KR = keyOf('cm_session='ritaSid, 'reader'); x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
slow = 0; own = 0; NOW_ = '2026-12-23T21:00:00Z'; ex = .EffectsWords~examples; l = ''; same = .true; m = .true; ks = .EffectsDoor~kinds~makeArray(' ')
do k over ks; r = ask(k, ex[k]); l = l r[1]; if r[2] \== .EffectsDoor~ask(NOW_, k, ex[k])['body'] then same = .false; t = tool('effects.'k, ex[k]); if isError(t) then m = .false; else if body(t)['status'] \== jt(r[2])['status'] then m = .false; end
say 'MODELS' .LegalEffectBuild~package~name .ReputationEffectBuild~package~name .SecurityEffectBuild~package~name .SecurityEffectBuild~RELEASE; call report 'EC01', st[1] == 'AVAILABLE' & reg~guardRefusals = 0, st[2] reg~guardRefusals
call report 'EC02', l == ' 200 200 200 200 200' & same, l same
call report 'EC03', m, m
r = call2('GET', '/api/effects/words', K1); t = pl~mcpToolCall('effects.words', jargs(), hdr(annAt)); w = jt(r[2]); call report 'EC04', r[1] = 200 & \isError(t) & w['words']['tone']~items = 4 & w['examples']~items = 5 & \w['words']~hasIndex('finding'), r[1] r[2]~left(300)
t = pl~mcpToolCall('effects.words', jargs('question', 'customer'), hdr(annAt)); r = pl~mcpToolCall('effects.words', jargs('question', 'weather'), hdr(annAt)); call report 'EC12', \isError(t) & isError(r) & (.CmJson~canon(t))~pos('usedSensitiveToSell') > 0 & (.CmJson~canon(t))~pos('PURCHASE') = 0, flat(t)~left(300) flat(r)~left(200)
l = ''; do t over .array~of('POST|/api/effects/legal|nonsense', 'POST|/api/effects/legal|[1]', 'POST|/api/effects/legal|{"action":"A","action":"B"}', 'POST|/api/effects/legal?a=1|{}', 'POST|/api/effects/none|{}', 'POST|/api/effects/|{}', 'GET|/api/effects/legal|', 'POST|/api/effects/words|{}', 'POST|/api/effects/customer|{}', 'POST|/api/effects/customer|{"events":[{"id":"a","kind":"AGENT_REPLY","tone":{"sarcasm":90}}]}'); parse var t vb '|' pa '|' bo; r = call2(vb, pa, K1, bo); l = l r[1]; end
z = call2('POST', '/api/effects/legal', '', ex['legal']); call report 'EC05', l == ' 400 400 400 400 404 404 405 405 422 422' & z[1] = 401, l z[1]
r = call2('POST', '/api/effects/legal', KR, ex['legal']); call report 'EC06', r[1] = 200 & mj['data']['stores']~items = 0, r[1] r[2]~left(200)
/* one meter: three questions that were decided, by program and over MCP. Words, refusals, strangers and what stays open do not count */
/* no charge for no decision: the legal example lacks a fact, so three times nothing */
n = meters(); call report 'EC07', n = 6, n
/* the log never has what was asked */
r = ask('legal', ex['legal']~changeStr('RATE_CHANGE', 'ZZMARKER')); gg = .array~new; address system 'grep -rlai -e zzmarker "'work'tc" | wc -l' with output using (gg); ctl = .array~new; address system 'grep -rla -e "effects.legal answered" "'work'tc" | wc -l' with output using (ctl); call report 'EC08', gg[1]~strip = 0 & ctl[1]~strip > 0, gg[1] ctl[1]
big = '{"action":"ACT","facts":{'; do i = 1 to 60; big = big || '"f'i'":null'; if i < 60 then big = big','; end; big = big'},"sources":[{"id":"S","kind":"POLICY"}],"rules":['
do i = 1 to 60; big = big || '{"id":"r'i'","source":"S","about":"ACT","effect":"REVIEW","when":[{"fact":"f'i'","is":true}]}'; if i < 60 then big = big','; end; big = big']}'
q1 = ask('legal', big); ev = ''; do i = 1 to 100; ev = ev || '{"id":"e'i'","kind":"AGENT_REPLY","tone":{"sass":90,"abruptness":90,"dismissiveness":90,"closure":90},"sells":true}'; if i < 100 then ev = ev','; end; q2 = ask('customer', '{"events":['ev']}')
/* security: EF21 what is open is free, what is decided counts once. EF22 the largest question */
n = meters(); r = ask('security', ex['security']); n1 = meters(); r2 = ask('security', ex['security']~changeStr('"UNKNOWN"', '"CONCERN"')); n2 = meters(); call report 'EC10', n1 = n & n2 = n + 1 & jt(r[2])['actions'][3]['status'] == 'ALLOW' & jt(r2[2])['actions'][2]['status'] == 'HOLD', n n1 n2
big = '{"actions":['; do i = 1 to 20; big = big || '{"id":"a'i'","does":"D","details":{"N":'i'}},'; end; big = big~left(big~length - 1)'],"findings":['; do i = 1 to 100; big = big || '{"id":"f'i'","what":"W'i // 50'","state":"CONCERN","confidence":80},'; end; big = big~left(big~length - 1)'],"rules":['
do i = 1 to 60; big = big || '{"id":"r'i'","about":"D","then":"HOLD","findings":[{"what":"W'i // 50'","atLeast":70},{"what":"W' || (i + 1) // 50 || '"}],"details":[{"name":"N","atLeast":1}],"require":["X'i'"]},'; end; big = big~left(big~length - 1)']}'; t0 = own; own = 0; q3 = ask('security', big); call report 'EC11', q3[1] = 200 & own < 60 & jt(q3[2])['actions']~items = 20, q3[1] own q3[2]~left(300); say 'LARGEST security' own 's,' big~length 'bytes'; own = max(own, t0)
say 'SLOWEST plugin' own 'round trip' slow; call report 'EC09', own < 60 & slow < 120 & q1[1] = 200 & q2[1] = 200, own slow q1[1] q1[2]~left(300) q2[1]
say 'PLUGIN GUARD refusals' reg~guardRefusals; x = li~stop; exit 0
ask: procedure expose work li site webN K1 slow own
  use arg kind, text; call time 'E'; t0 = time('E'); r = call2('POST', '/api/effects/'kind, K1, text); slow = max(slow, time('E') - t0); t0 = time('E'); x = .EffectsDoor~ask('2026-12-23T21:00:00Z', kind, text); mine = time('E') - t0; own = max(own, mine); say 'TIME' kind 'plugin' format(mine,, 3) 'with curl and TLS' format(slow,, 3)'at most'; return r
tool: procedure expose pl annAt
  use arg name, text; return pl~mcpToolCall(name, jargs('request', text), hdr(annAt))
keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=effects&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
jt: procedure
  use arg t; d = .json~new~fromJson(t); if d == .nil then return .directory~new; return d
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


call2: procedure expose work li site webN
  /* one call of a program with curl; answers (status, body, header text) */
  use arg verb, path, key, body = '', more = '', how = '', type = 'application/json'
  webN = webN + 1
  o = work'web'webN
  cmd = 'curl --noproxy "*" -s -m 20 --path-as-is --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b"' more
  if verb == 'HEAD' then cmd = cmd '-I'
  else cmd = cmd '-X' verb
  if key \== '' then cmd = cmd '-H "Authorization: Bearer 'key'"'
  if body \== '' then do; call putText o'.f', body; cmd = cmd '--data-binary "@'o'.f" -H "Content-Type: 'type'"'; end
  r = run1(cmd "'"site || path"'", o)
  b = r[2]; if verb == 'HEAD' then b = ''
  return .array~of(r[1], b, fileBytes(o'.h')~changeStr('0d'x, ''))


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


usage: procedure
  use arg s, sid
  return s~usagePage(sid)~value


body: procedure
  use arg r
  if \r~hasIndex('structuredContent') then return r
  return .json~new~fromJson(.CmJson~canon(r['structuredContent']))
flat: procedure
  use arg r
  return .CmJson~canon(r)~left(500)
copyFile: procedure
  use arg f, destDir
  address system "cp '"f"' '"destDir"/'"
  return

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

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
  use arg r
  if isError(r) then errors~append(r)
  return

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = .JsonString~new(arg(i + 1))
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
  if ok then say id 'PASS'; else say id 'FAIL' detail
  return
::class RecordedFetcher
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-28"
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
/* the core's own METER lines */
::routine meters
  call SysFileTree value_of_work() || '*_journal.log', 'jf.', 'FOS'; d = 0
  do i = 1 to jf.0
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER effects effects.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'effects.answers' then d = d + n; end; s~close
  end
  return d
::routine value_of_work
  return .environment~at('EFFECTS.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "EffectsDoor.cls"
