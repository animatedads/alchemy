/* unit_api.rex -- AP01 to AP09: the VAT plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev43, by the Cornerman chat), over TLS from its own
 *  listener and over MCP. The set-up is that of tests/unit_doors.rex of the rules plugin, which has it from Cornerman's own tests.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27.
 *  rexx tests/with_crypto.rex <vat>/tests/unit_api.rex WORKDIR HOLDPKG BRIDGE VATPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'VAT.TEST.WORK')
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
pdest = cfg~PLUGINS || sep || 'vat'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=vat version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=vat default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE VAT.ANSWERS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'vat')
if st[1] \== 'AVAILABLE' then do; say 'AP01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0; end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'AP01 FAIL listener:' li~problem; exit 0; end
K1 = keyOf('cm_session='tomSid, 'shop'); KR = keyOf('cm_session='ritaSid, 'reader'); x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
slow = 0; own = 0; SALE = '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"GB","goodsAt":"ELSEWHERE","exciseOrGift":false,"value":80,"marketplace":false,"customerVatNumber":false,"prices":"GROSS","lines":[{"price":45,"category":"STANDARD"},{"price":35,"category":"CHILD_CLOTHES"}],"supplied":"2027-01-15","registeredFrom":"2026-06-01","periods":"QUARTERLY","ends":2}'
CARD = '{"sellerInBusiness":true,"buyerIn":"GB","viewerIn":"AU","buyerIsBusiness":false,"buyerVatNumber":false,"marketplace":false}'; INV = '{"country":"SE","lines":[{"price":0.33,"rate":25},{"price":0.33,"rate":25},{"price":0.33,"rate":25}],"stated":{"vat":0.24}}'
d1 = ask('sale', SALE); d2 = ask('digital', CARD); d3 = ask('invoice', INV)
here_ = .array~of(.VatDoor~ask('2026-12-23T21:00:00Z', 'sale', SALE), .VatDoor~ask('2026-12-23T21:00:00Z', 'digital', CARD), .VatDoor~ask('2026-12-23T21:00:00Z', 'invoice', INV))
call report 'AP01', st[1] == 'AVAILABLE' & reg~guardRefusals = 0, st[2] reg~guardRefusals
call report 'AP02', d1[1] = 200 & d1[2] == here_[1]['body'] & d2[2] == here_[2]['body'] & d3[2] == here_[3]['body'] & jt(d1[2])['vat'] == '7.50' & jt(d1[2])['parts'][1]['period']['due'] == '2027-04-07' & jt(d2[2])['countries'][1]['answer'] == 'SELLER' & jt(d3[2])['fault'] == 'ROUNDED_BY_LINE', d1[1] d1[2]~left(400) d2[2]~left(300) d3[2]~left(300)
m1 = tool('vat.sale', SALE); m2 = tool('vat.digital', CARD); m3 = tool('vat.invoice', INV); m4 = pl~mcpToolCall('vat.rules', jargs(), hdr(annAt)); call report 'AP03', \isError(m1) & body(m1)['vat'] == '7.50' & body(m2)['status'] == 'DONE' & body(m3)['verdict'] == 'WRONG' & body(m4)['list']~items > 80, flatv(m1)~left(300) flatv(m2)~left(300) flatv(m3)~left(200) flatv(m4)~left(200)
r = call2('GET', '/api/vat/rules', K1); w = .true; do x over jt(r[2])['list']; if x['source']~string~length < 5 then w = .false; end; call report 'AP04', r[1] = 200 & w & r[2]~pos('ANNOUNCED') > 0 & r[2]~pos('2027-04-01') > 0, r[1] r[2]~left(300)
l = ''; do t over .array~of('POST|/api/vat/sale|nonsense', 'POST|/api/vat/sale|[1]', 'POST|/api/vat/sale|{"value":1,"value":2}', 'POST|/api/vat/sale?a=1|{}', 'POST|/api/vat/none|{}', 'GET|/api/vat/sale|', 'POST|/api/vat/sale|{}', 'POST|/api/vat/invoice|{"country":"XX","lines":[{"price":1,"rate":20}]}'); parse var t v1 '|' p1 '|' b1; z = call2(v1, p1, K1, b1); l = l z[1]; end
z = call2('POST', '/api/vat/sale', '', SALE); g = ask('sale', '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"NI","goodsAt":"ELSEWHERE","exciseOrGift":true,"value":1,"marketplace":false,"customerVatNumber":false,"lines":[{"price":1,"category":"FOOD"}],"supplied":"2027-01-01"}'); n = ask('sale', '{"lines":[{"price":1,"category":"FOOD"}],"supplied":"2027-01-01"}')
call report 'AP05', l == ' 400 400 400 400 404 405 422 422' & z[1] = 401 & g[1] = 200 & jt(g[2])['status'] == 'GAP' & \jt(g[2])~hasIndex('vat') & jt(n[2])['status'] == 'NEEDS' & \jt(n[2])~hasIndex('vat'), l z[1] g[1] g[2]~left(200) n[2]~left(200)
r = call2('POST', '/api/vat/sale', KR, SALE); call report 'AP06', r[1] = 200 & jt(r[2])['vat'] == '7.50' & mj['data']['stores']~items = 0, r[1] r[2]~left(200)
i = jt(d1[2])['rules']; call report 'AP07', i['version'] == mj['version'] & i['digest']~length = 64 & i['checkedBy']~pos('nobody') = 1, d1[2]~right(300)
D = '{"sellerInBusiness":true,"buyerIn":"GB","buyerIsBusiness":true,"buyerVatNumber":false}'; a1 = jt(ask('digital', D)[2])['countries'][1]; clock~fixed = .DateTime~new(2027, 4, 1, 9, 0, 0); a2 = jt(tool2('digital', D))['countries'][1]; clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0); call report 'AP08', a1['answer'] == 'CUSTOMER' & a2['answer'] == 'SELLER' & a2['state'] == 'ANNOUNCED', a1['answer'] a2['answer']
inv_ = '{"price":4.5,"quantity":3,"rate":20},'; many_ = ('{"price":4.5,"quantity":3,"category":"STANDARD"},')~copies(200); q1 = ask('sale', '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"GB","goodsAt":"GB","marketplace":false,"supplied":"2027-01-01","lines":['many_~strip('T', ',')']}'); q2 = ask('sale', '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"GB","goodsAt":"GB","marketplace":false,"supplied":"2027-01-01","lines":['many_ || '{"price":1,"category":"FOOD"}]}'); q3 = ask('invoice', '{"country":"GB","stated":{"vat":1},"lines":['inv_~copies(200)~strip('T', ',')']}')
/* no charge for no decision: of these seven only the sale and the invoice count */
m0 = metered(); x = ask('sale', SALE); x = tool('vat.invoice', INV); x = ask('sale', '{"lines":[{"price":1,"category":"FOOD"}],"supplied":"2027-01-01"}'); x = tool('vat.sale', '{"lines":[{"price":1,"category":"FOOD"}],"supplied":"2027-01-01"}'); x = ask('sale', '{"sellerInBusiness":true,"supply":"GOODS","deliveredTo":"NI","goodsAt":"ELSEWHERE","exciseOrGift":true,"value":1,"marketplace":false,"customerVatNumber":false,"lines":[{"price":1,"category":"FOOD"}],"supplied":"2027-01-01"}'); x = call2('GET', '/api/vat/rules', K1); x = pl~mcpToolCall('vat.rules', jargs(), hdr(annAt))
call report 'AP10', metered() - m0 = 2, metered() m0
say 'SLOWEST plugin' own 'round trip' slow; call report 'AP09', own < 1 & slow < 5 & q1[1] = 200 & q2[1] = 422 & q3[1] = 200, own slow q1[1] q2[1] q3[1]
say 'PLUGIN GUARD refusals' reg~guardRefusals; x = li~stop; exit 0
ask: procedure expose work li site webN K1 slow own
  use arg kind, text; call time 'E'; t0 = time('E'); r = call2('POST', '/api/vat/'kind, K1, text); slow = max(slow, time('E') - t0); t0 = time('E'); x = .VatDoor~ask('2026-12-23T21:00:00Z', kind, text); mine = time('E') - t0; own = max(own, mine); say 'TIME' kind 'plugin' format(mine,, 3) 'with curl and TLS' format(slow,, 3)'at most'; return r
tool: procedure expose pl annAt
  use arg name, text; return pl~mcpToolCall(name, jargs('request', text), hdr(annAt))
tool2: procedure expose pl annAt
  use arg kind, text; return .VatDoor~ask('2027-04-01T09:00:00Z', kind, text)['body']
keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=vat&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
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
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-27"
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
/* the core's own METER lines: decisions, rules evaluated */
::routine metered
  call SysFileTree value_of_work() || '*_journal.log', 'jf.', 'FOS'; d = 0
  do i = 1 to jf.0
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER vat vat.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'vat.answers' then d = d + n; end; s~close
  end
  return d
::routine value_of_work
  return .environment~at('VAT.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "VatDoor.cls"
