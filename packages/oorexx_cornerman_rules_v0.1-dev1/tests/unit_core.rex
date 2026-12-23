/* unit_core.rex -- the rules plugin in the REAL Cornerman core (oorexx_cornerman
 *  v0.1-dev29, by the Cornerman chat): the signed plugins.book, the manifest and
 *  source checks, OAuth, roles, the gateway and the plugin guard. BR24, BR25.
 *  The node set-up and its small helpers are Teach's tests/unit_core.rex, which
 *  follows Cornerman's own tests/unit_plugins.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
 *  rexx tests/with_crypto.rex <rules>/tests/unit_core.rex WORKDIR HOLDPKG BRIDGE RULESPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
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
pdest = cfg~PLUGINS || sep || 'rules'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=rules version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=rules default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'rules')
if st[1] \== 'AVAILABLE' then do
  say 'BR24 FAIL the plugin did not load:' mf~problem st[1] st[2]; say 'BR25 FAIL the plugin did not load'; exit 0
end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
x = au~revokeUser(rita~ACCOUNT)
x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
errors = .array~new


loan = '{"endpoint":"loan","version":"1","fields":[{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true},{"name":"country","type":"STRING","values":["UK","IE","FR"]}],"outputs":[{"name":"decision","type":"STRING","values":["REJECT","REFER","APPROVE"],"combine":"SEVEREST"},{"name":"rate","type":"NUMBER"}],"rules":[{"id":"t","language":"DECISION-TABLE","output":"decision","definition":"age | country || decision\n< 18 | - || \"REJECT\"\n>= 18 | \"UK\",\"IE\" || \"APPROVE\""},{"id":"f","language":"FEEL","output":"decision","definition":"if age > 75 then \"REFER\" else \"NONE\""},{"id":"r","language":"FEEL","output":"rate","definition":"age / 10 + 1"}]}'
bad = ''

/* the tools a user and a read-only user are shown */
tn = names(pl~mcpTools(hdr(tomAt))); rn = names(pl~mcpTools(hdr(ritaAt)))
if tn \== ' rules.check rules.convert_dmn rules.decide rules.languages rules.list rules.publish rules.select' then bad = bad 'tools:' tn
if rn \== ' rules.check rules.convert_dmn rules.decide rules.languages rules.list rules.select' then bad = bad 'read-only tools:' rn

/* check, publish, decide, select, list, languages, convert */
c1 = body(pl~mcpToolCall('rules.check', jargs('declaration', loan), hdr(tomAt)))
if c1['status'] \== 'COMPATIBLE_WITH_GAPS' then bad = bad 'check:' flat(c1)
p1 = body(pl~mcpToolCall('rules.publish', jargs('declaration', loan), hdr(tomAt)))
if \p1~hasIndex('published') then do; say 'BR25 FAIL publish:' flat(p1) 'check:' flat(c1) 'tools:' tn '/' rn; exit 0; end
if p1['published']~value then bad = bad 'published with gaps not accepted'
a = jargs('declaration', loan); a['accept_gaps'] = .JSONBoolean~true
p2 = body(pl~mcpToolCall('rules.publish', a, hdr(tomAt)))
if \p2['published']~value then bad = bad 'not published:' flat(p2)
d1 = pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(tomAt)); t1 = flatv(d1)
if t1~pos('"value":"APPROVE"') = 0 | t1~pos('"value":4}') + t1~pos('"value":4,') = 0 then bad = bad 'decide:' t1
if t1~pos(p2['digest']) = 0 then bad = bad 'no digest'
d2 = body(pl~mcpToolCall('rules.decide', jargs('facts', '{"age":30,"country":"FR"}'), hdr(tomAt)))
if d2['status'] \== 'GAP' | d2['endpoint'] \== 'loan' then bad = bad 'gap:' flat(d2)
d3 = body(pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"country":"UK"}'), hdr(tomAt)))
if d3['status'] \== 'CLARIFY' then bad = bad 'clarify:' flat(d3)
s1 = body(pl~mcpToolCall('rules.select', jargs('endpoint', 'loan', 'facts', '{"age":30}'), hdr(tomAt)))
if s1['rules']~items \= 3 then bad = bad 'select:' flat(s1)
l1 = body(pl~mcpToolCall('rules.list', jargs(), hdr(tomAt)))
if l1['endpoints']~items \= 1 then bad = bad 'list:' flat(l1)
g1 = body(pl~mcpToolCall('rules.languages', jargs(), hdr(tomAt)))
if g1['languages']~items \= 6 then bad = bad 'languages:' flat(g1)
v1 = pl~mcpToolCall('rules.convert_dmn', jargs('model', '<definitions name="m"><inputData name="a"><variable typeRef="number"/></inputData><decision name="d" id="d"><variable typeRef="string"/><decisionTable><input><inputExpression><text>a</text></inputExpression></input><output/><rule><inputEntry><text>&gt;1</text></inputEntry><outputEntry><text>"X"</text></outputEntry></rule></decisionTable></decision></definitions>', 'endpoint', 'm', 'version', '1'), hdr(tomAt))
if isError(v1) then bad = bad 'convert:' flatv(v1)
else do; v2 = body(pl~mcpToolCall('rules.decide', jargs('declaration', body(v1)['text'], 'facts', '{"a":5}'), hdr(tomAt))); if v2['outputs']['d']['value'] \== 'X' then bad = bad 'converted:' flat(v2); end
/* what the core or the plugin must refuse */
codes = ''
do b over .array~of(pl~mcpToolCall('rules.check', jargs('declaration', 'not json'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('facts', '[1]', 'endpoint', 'loan'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{}', 'x', '1'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('endpoint', 'other', 'facts', '{}'), hdr(tomAt)), pl~mcpToolCall('rules.publish', jargs('declaration', loan~changeStr('"REFER\"', '"REJECT\"')), hdr(tomAt)))
  codes = codes errCode(b)
end
if codes \== ' INVALID_ARGUMENT INVALID_ARGUMENT INVALID_ARGUMENT INVALID_ARGUMENT NOT_FOUND CONFLICT' then bad = bad 'codes:' codes
w1 = pl~mcpToolCall('rules.publish', jargs('declaration', loan), hdr(ritaAt))
if errCode(w1) == '' then bad = bad 'a read-only user published'
if reg~guardRefusals \= 0 then bad = bad 'guard refusals' reg~guardRefusals

/* ---- BR24: another customer ---- */
ann1 = body(pl~mcpToolCall('rules.list', jargs(), hdr(annAt)))
ann2 = pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(annAt))
ann3 = body(pl~mcpToolCall('rules.decide', jargs('facts', '{"age":30,"country":"UK"}'), hdr(annAt)))
hers = loan~changeStr('APPROVE', 'ACCEPTED'); a = jargs('declaration', hers); a['accept_gaps'] = .JSONBoolean~true
ann4 = body(pl~mcpToolCall('rules.publish', a, hdr(annAt)))
ann5 = flatv(pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(annAt)))
tom5 = flatv(pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(tomAt)))
ok = tom~TENANT \== ann~TENANT & ann1['endpoints']~items = 0 & errCode(ann2) == 'NOT_FOUND' & ann3['status'] == 'NO_ENDPOINT' & ann4['published']~value
ok = ok & ann5~pos('"value":"ACCEPTED"') > 0 & tom5~pos('"value":"APPROVE"') > 0
call report 'BR24', ok, flat(ann1) errCode(ann2) flat(ann3) flat(ann4) ann5~left(300)
if reg~guardRefusals \= 0 then bad = bad 'guard refusals' reg~guardRefusals
call report 'BR25', bad == '', bad
say 'PLUGIN GUARD refusals' reg~guardRefusals
exit 0

names: procedure
  use arg l
  out = .array~new
  do t over l['tools']; if t['name']~left(6) == 'rules.' then out~append(t['name']); end
  s = ''; do n over out~sort; s = s n; end
  return s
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
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-23"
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
::requires "json.cls"
