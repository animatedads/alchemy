/* unit_api.rex -- SC01 to SC06: the sheet plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev44, by the Cornerman chat), over TLS from its own
 *  listener and over MCP. The set-up is that of tests/unit_api.rex of the effects plugin, which has it from Cornerman's own tests.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28 (the set-up), and Claude (Fable 5.2), 2026-12-31.
 *  rexx tests/with_crypto.rex <sheet>/tests/unit_api.rex WORKDIR HOLDPKG BRIDGE SHEETPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'SHEET.TEST.WORK')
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
pdest = cfg~PLUGINS || sep || 'sheet'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=sheet version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=sheet default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE SHEET.ANSWERS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'sheet')
if st[1] \== 'AVAILABLE' then do; say 'SC01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0; end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'SC01 FAIL listener:' li~problem; exit 0; end
K1 = keyOf('cm_session='tomSid, 'shop'); KR = keyOf('cm_session='ritaSid, 'reader'); x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
slow = 0; own = 0; ex = .SheetWords~examples
call report 'SC01', st[1] == 'AVAILABLE' & reg~guardRefusals = 0, st[2] reg~guardRefusals
/* SC02 */
tl = .CmJson~canon(pl~mcpTools(hdr(annAt))['tools']); ok = 1; do n over .array~of('keep', 'set', 'read', 'sheets', 'forget', 'policy', 'policy_put', 'words'); if tl~pos('sheet.'n) = 0 then ok = 0; end
call report 'SC02', ok, tl~left(300)
/* SC03: over MCP, as Ann */
n0 = meters(); t0 = tool('sheet.keep', ex['keep']); tp = tool('sheet.policy_put', ex['policy_put']); t1 = tool('sheet.keep', ex['keep']); t2 = tool('sheet.set', ex['set']); t3 = tool('sheet.read', ex['read']); t4 = pl~mcpToolCall('sheet.sheets', jargs(), hdr(annAt)); t5 = pl~mcpToolCall('sheet.words', jargs(), hdr(annAt)); n1 = meters()
call report 'SC03', \isError(t0) & body(t0)['status'] == 'POLICY_NEEDED' & \isError(tp) & \isError(t1) & body(t1)['version'] = 1 & body(t1)['decisions'][3]['state'] == 'STANDS' & \isError(t2) & body(t2)['fell']~items = 3 & body(t2)['standAgain']~items = 0 & body(t3)['history'][2]['facts'][1]['by']~pos('count sheet') > 0 & body(t3)['keptUntil'] == '2027-03-23T21:00:00Z' & body(t4)['sheets']~items = 1 & \isError(t5) & n1 - n0 = 2, flat(t0) flat(t1) flat(t2) flat(t3) n0 n1
/* SC04: by program, as Tom, who is in another company */
q0 = call2('POST', '/api/sheetwork/keep', K1, ex['keep']); q1 = call2('POST', '/api/sheetwork/policy_put', K1, ex['policy_put']); n2 = meters()
r1 = call2('POST', '/api/sheetwork/keep', K1, ex['keep']); r2 = call2('POST', '/api/sheetwork/set', K1, ex['set']); r3 = call2('POST', '/api/sheet/read', K1, ex['read']); r4 = call2('POST', '/api/sheet/sheets', K1, ''); r5 = call2('POST', '/api/sheet/policy', K1, ''); w = call2('GET', '/api/sheet/words', K1); z = call2('POST', '/api/sheet/read', '', ex['read']); l = ''
do q over .array~of('POST|/api/sheet/none|{}', 'GET|/api/sheet/read|', 'POST|/api/sheetwork/read|{}', 'POST|/api/sheet/keep|{}', 'POST|/api/sheet/read?a=1|{}', 'POST|/api/sheet/read|nonsense'); parse var q verb '|' path '|' text; x = call2(verb, path, K1, text); l = l x[1]; end
n3 = meters()
call report 'SC04', jt(q0[2])['status'] == 'POLICY_NEEDED' & q1[1] = 200 & r1[1] = 200 & jt(r1[2])['version'] = 1 & r2[1] = 200 & jt(r2[2])['fell']~items = 3 & jt(r3[2])['version'] = 2 & jt(r3[2])['history']~items = 2 & jt(r4[2])['sheets']~items = 1 & jt(r5[2])['keepDays'] = 90 & w[1] = 200 & jt(w[2])['examples']~items = 5 & z[1] = 401 & l == ' 404 405 404 404 400 400' & n3 - n2 = 2, q0[2] q1[1] r1[1] r2[1] r3[1] r4[1] r5[1] w[1] z[1] l n2 n3
/* SC05: an account that may only read; and Ann does not see Tom's sheet */
r6 = call2('POST', '/api/sheetwork/set', K1, '{"matter":"order-812","facts":[{"id":"STOCK","holds":true,"by":"delivery note of 6 May"}]}')
rr = call2('POST', '/api/sheet/read', KR, ex['read']); rk = call2('POST', '/api/sheetwork/keep', KR, ex['keep']~changeStr('812', '900')); rs = call2('POST', '/api/sheetwork/set', KR, ex['set']); rf = call2('POST', '/api/sheetwork/forget', KR, ex['forget']); rp = call2('POST', '/api/sheetwork/policy_put', KR, ex['policy_put'])
tr = pl~mcpToolCall('sheet.keep', jargs('request', ex['keep']~changeStr('812', '901')), hdr(ritaAt)); ta = tool('sheet.read', ex['read']); m1 = jt(call2('POST', '/api/sheet/read', K1, ex['read'])[2])
say 'READER' rr[1] rk[1] rs[1] rf[1] rp[1] isError(tr)
call report 'SC05', r6[1] = 200 & jt(r6[2])['standAgain']~items = 3 & wordpos(rr[1], '200 404') > 0 & wordpos(rk[1], '401 403') > 0 & wordpos(rs[1], '401 403') > 0 & wordpos(rf[1], '401 403') > 0 & wordpos(rp[1], '401 403') > 0 & isError(tr) & body(ta)['version'] = 2 & body(ta)['decisions'][1]['state'] == 'FALLS' & m1['version'] = 3 & m1['decisions'][1]['state'] == 'STANDS', r6[1] rr[1] rk[1] rs[1] rf[1] rp[1] flat(ta)
/* SC06: what counted, and what the log has */
n4 = meters(); gg = .array~new; address system 'grep -rlai -e "bank statement" -e "count sheet" -e "order-812" "'work'tc" --include=*.log | wc -l' with output using (gg)
f = call2('POST', '/api/sheetwork/forget', K1, ex['forget']); m2 = call2('POST', '/api/sheet/read', K1, ex['read']); ta2 = tool('sheet.read', ex['read']); n5 = meters()
say 'PLUGIN GUARD refusals' reg~guardRefusals
call report 'SC06', n4 - n0 = 5 & n5 = n4 & gg[1]~strip = 0 & jt(f[2])['forgotten'] == 1 & jt(m2[2])['status'] == 'NOT_FOUND' & body(ta2)['version'] = 2 & reg~guardRefusals = 0, n0 n4 n5 gg[1] f[2] m2[2]
x = li~stop; exit 0
tool: procedure expose pl annAt
  use arg name, text; return pl~mcpToolCall(name, jargs('request', text), hdr(annAt))
keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=sheet&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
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
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-29"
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
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER sheet sheet.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'sheet.answers' then d = d + n; end; s~close
  end
  return d
::routine value_of_work
  return .environment~at('SHEET.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "SheetDoor.cls"
