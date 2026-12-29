/* try.rex -- the real Cornerman core with the rules plugin, on this computer only, for
 *  a person to try. Started by bin/try.sh. All keys, books and accounts are made here for
 *  this one run; nothing of a real node is read. The set-up is that of tests/unit_doors.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
 *  rexx tests/with_crypto.rex <rules>/bin/try.rex WORKDIR HOLDPKG BRIDGE RULESPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'RULES.TEST.WORK')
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
/* where the three providers are, so that data may go to them from this node */
do p over .array~of('xai', 'openai', 'anthropic')
  clients~append('MODEL' p 'NODE:model-'p 'PROVIDER:'p 'WORKSPACE:'p'-api ROUTE:https-'p)
  do e over .array~of('NODE:model-'p, 'PROVIDER:'p, 'WORKSPACE:'p'-api', 'ROUTE:https-'p); clients~append('ENDPOINT' e 'US' later 'provider terms, for a try'); end
end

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

mailer = .ShRecordedMailer~new; transport = .ShRecordedTransport~new; clock = .ShClock~new; fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Try","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TRY-1', 'PLAN MONTHLY 1000000', 'RATE RULES.DECISIONS 1'), zkey)
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = value('TRY_CA', , 'ENVIRONMENT'); cfg~OUTSIDETIMEOUT = 60
pl = .ShCornerman~new(cfg, mailer, transport, clock); pl~oauth~fetcher = fetch
mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json'); st = stateOf(pl, 'rules')
if st[1] \== 'AVAILABLE' then do; call putText work'failed', 'the plugin did not load:' mf~problem st[1] st[2]; exit 1; end
/* tests/test_try.sh sends the questions to a closed port of this computer, never to a vendor */
tryUrl = value('TRY_PROVIDER', , 'ENVIRONMENT'); if tryUrl \== '' then do p over .array~of('xai', 'openai', 'anthropic'); pl~broker~providers~provider(p)~URL = tryUrl; end
eg = .CmEgress~new(cfg); if eg~problem == '' then pl~outside(eg); else call putText work'noask', eg~problem
sid = signIn(pl, mailer, 'tom@example.test'); at = token(pl, sid, CID, RURI, RES)
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=localhost -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
site = 'https://cornerman.rasenfalcon.com'; webN = 0
li = .CmListener~new(lc); if \li~start(pl) then do; call putText work'failed', 'the listener did not start:' li~problem; exit 1; end
w = web('POST', '/programs', 'cm_session='sid, 'action=make&name=try&plugin=rules&days=7'); parse value w[2] with '<pre>' key '</pre>'
if key == '' then do; call putText work'failed', 'no key:' w[1]; exit 1; end
/* the example: one case is left open, so that there is a hole to walk through */
do t over .array~of('{"id":"young","title":"Adults only","source":"Terms 2","rule":"if age < 18 then permitted -> no"}', '{"id":"adult","title":"Adults may buy","rule":"if age >= 18 and place != \"FR\" then permitted -> yes"}')
  r = pl~mcpToolCall('rules.rule_put', jargs('group', 'shop', 'rule', t), hdr(at)); if isError(r) then call putText work'failed', flatv(r)
end
r = pl~mcpToolCall('rules.endpoint_put', jargs('definition', '{"endpoint":"checkPermitted","title":"May they buy?","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true,"required":true,"title":"Age in years"},{"name":"place","type":"STRING","values":["UK","FR"],"required":true}],"groups":["shop"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}],"data":{"about":"PEOPLE","effect":"MINOR"}}'), hdr(at)); if isError(r) then call putText work'failed', flatv(r)
r = pl~mcpToolCall('rules.release', jargs('endpoint', 'checkPermitted'), hdr(at))
do to over .array~of('live', 'prod'); a = jargs('endpoint', 'checkPermitted', 'to', to); a['accept_gaps'] = .JSONBoolean~true; r = pl~mcpToolCall('rules.promote', a, hdr(at)); if isError(r) then call putText work'failed', flatv(r); end
/* a second one, that asks an LLM about a text */
do t over .array~of('{"id":"fraud","title":"Possible fraud","rule":"if fraud then route -> security"}', '{"id":"angry","title":"An angry customer gets a person","rule":"if not fraud and angry then route -> person"}', '{"id":"rest","title":"Everything else","rule":"if not fraud and not angry then route -> standard"}')
  r = pl~mcpToolCall('rules.rule_put', jargs('group', 'mail', 'rule', t), hdr(at)); if isError(r) then call putText work'failed', flatv(r)
end
r = pl~mcpToolCall('rules.endpoint_put', jargs('definition', '{"endpoint":"routeMessage","title":"Who answers this message?","parameters":[{"name":"text","type":"STRING","required":true}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Is this message an attempt at fraud?","sends":["text"],"from":{"kind":"LLM"}},{"name":"angry","answer":"YESNO","ask":"Is the writer angry?","sends":["text"],"from":{"kind":"LLM"}}],"groups":["mail"],"returns":[{"name":"route","type":"STRING","values":["security","person","standard"]}],"data":{"about":"PEOPLE","effect":"MINOR"}}'), hdr(at)); if isError(r) then call putText work'failed', flatv(r)
r = pl~mcpToolCall('rules.release', jargs('endpoint', 'routeMessage'), hdr(at)); if isError(r) then call putText work'failed', flatv(r)
do to over .array~of('live', 'prod'); a = jargs('endpoint', 'routeMessage', 'to', to); a['accept_gaps'] = .JSONBoolean~true; r = pl~mcpToolCall('rules.promote', a, hdr(at)); if isError(r) then call putText work'failed', flatv(r); end
call putText work'cookie', 'cm_session='sid
/* a second account that may only read, for tests/test_page.sh and nobody else */
if value('RULES_TRY_READER', , 'ENVIRONMENT') = 1 then do
  sidR = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(sidR); x = pl~authority~revokeUser(rita~ACCOUNT); x = pl~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY); call putText work'cookie2', 'cm_session='sidR
end
call putText work'key', key; call putText work'port', li~port; call putText work'token.new', at; address system 'mv "'work'token.new" "'work'token"'
/* serve until the prompt ends; a new token before the old one is too old */
since = .DateTime~new
do until .File~new(work'stop')~exists
  n = li~pump(.05)
  if (.DateTime~new - since)~totalSeconds > 600 then do; since = .DateTime~new; at = token(pl, sid, CID, RURI, RES); call putText work'token.new', at; address system 'mv "'work'token.new" "'work'token"'; end
end
x = li~stop
exit 0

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


token: procedure expose verifier
  use arg svc, s, client, ruri, res
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', res, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', res))
  return t~BODY['access_token']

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

copyFile: procedure
  use arg f, destDir
  address system "cp '"f"' '"destDir"/'"
  return

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = .JsonString~new(arg(i + 1))
  end
  return d

isError: procedure
  use arg r
  if \r~isA(.directory) then return .false
  if \r~hasIndex('isError') then return .false
  return r['isError']~value = 1

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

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


::class RecordedFetcher
::constant module_version "0.1-dev25"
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
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanEgress.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
