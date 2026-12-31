/* unit_api.rex -- GC01 to GC08: the grounds plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev44, by the Cornerman chat), over TLS from its own
 *  listener and over MCP. The set-up is that of tests/unit_api.rex of the effects plugin, which has it from Cornerman's own tests.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28, and Claude (Fable 5.2), 2026-12-29.
 *  rexx tests/with_crypto.rex <grounds>/tests/unit_api.rex WORKDIR HOLDPKG BRIDGE GROUNDSPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'GROUNDS.TEST.WORK')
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
pdest = cfg~PLUGINS || sep || 'grounds'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=grounds version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=grounds default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE GROUNDS.ANSWERS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'grounds')
if st[1] \== 'AVAILABLE' then do; say 'GC01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0; end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'GC01 FAIL listener:' li~problem; exit 0; end
K1 = keyOf('cm_session='tomSid, 'shop'); KR = keyOf('cm_session='ritaSid, 'reader'); x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
slow = 0; own = 0; ex = .GroundsWords~examples
call report 'GC01', st[1] == 'AVAILABLE' & reg~guardRefusals = 0, st[2] reg~guardRefusals
/* GC02 */
tl = .CmJson~canon(pl~mcpTools(hdr(annAt))['tools']); call report 'GC02', tl~pos('grounds.weigh') > 0 & tl~pos('grounds.revise') > 0 & tl~pos('grounds.words') > 0 & tl~pos('grounds.compare') > 0 & tl~pos('grounds.keep') > 0 & tl~pos('grounds.forget') > 0, tl~left(300)
/* GC03: the refund that falls, and stands again when the record turns up */
n0 = meters(); t = tool('grounds.weigh', ex['weigh']); b = body(t); t2 = tool('grounds.revise', ex['revise']); b2 = body(t2)
call report 'GC03', \isError(t) & b['status'] == 'DONE' & b['decisions'][1]['status'] == 'FALLS' & b['decisions'][1]['because'][1]['on'] == 'TOLD' & \isError(t2) & b2['standAgain'][1] == 'REFUSE', flat(t) flat(t2)
/* GC04 */
r = ask('weigh', ex['weigh']); w = call2('GET', '/api/grounds/words', K1); z = call2('POST', '/api/grounds/weigh', '', ex['weigh']); l = ''
do q over .array~of('POST|/api/grounds/weigh|nonsense', 'POST|/api/grounds/weigh?a=1|{}', 'POST|/api/grounds/none|{}', 'GET|/api/grounds/weigh|', 'POST|/api/grounds/words|{}', 'POST|/api/grounds/weigh|{}'); parse var q verb '|' path '|' text; x = call2(verb, path, K1, text); l = l x[1]; end
call report 'GC04', r[1] = 200 & jt(r[2])['mark'] == b['mark'] & r[2] == .GroundsDoor~ask('2026-12-23T21:00:00Z', 'weigh', ex['weigh'])['body'] & w[1] = 200 & jt(w[2])['examples']~items = 7 & z[1] = 401 & l == ' 400 400 404 405 405 422', r[1] w[1] z[1] l r[2]~left(200)
/* GC05 */
r = call2('POST', '/api/grounds/weigh', KR, ex['weigh']); call report 'GC05', r[1] = 200 & mj['data']['stores']~items = 1 & mj['data']['stores'][1]['name'] == 'matters', r[1] r[2]~left(200)
/* GC06: so far four that were decided (two over MCP, two by program); words, strangers and refusals count nothing */
n1 = meters(); t = tool('grounds.weigh', '{"claims":[{"id":"A","settleAt":"SURE"}]}'); r = ask('weigh', '{"claims":[{"id":"A"}]}'); t3 = pl~mcpToolCall('grounds.words', jargs(), hdr(annAt)); n2 = meters(); r = ask('weigh', '{"claims":[{"id":"A"}],"evidence":[{"id":"E","claim":"A","kind":"SUPPORT","class":"TESTIMONY"}]}'); n3 = meters()
call report 'GC06', n1 - n0 = 4 & n2 = n1 & n3 = n2 + 1 & \isError(t3), n0 n1 n2 n3 flat(t)
/* GC07: the log never has what was asked */
r = ask('weigh', ex['weigh']~changeStr('TOLD', 'ZZMARKER')~changeStr('usage log', 'zzmarker two')); gg = .array~new; address system 'grep -rlai -e zzmarker "'work'tc" | wc -l' with output using (gg); ctl = .array~new; address system 'grep -rla -e "door answered 200" -e "grounds.weigh answered 200" "'work'tc" | wc -l' with output using (ctl)
call report 'GC07', r[1] = 200 & gg[1]~strip = 0 & ctl[1]~strip > 0, r[1] gg[1] ctl[1]
/* the largest request: 1,000 pieces of evidence on 20 claims */
big = '{"claims":['; do i = 1 to 20; big = big || '{"id":"C'i'"},'; end; big = big~left(big~length - 1)'],"evidence":['
do i = 1 to 20; do k = 1 to 50; big = big || '{"id":"E'i'_'k'","claim":"C'i'","kind":"' || word('SUPPORT REBUT', k // 2 + 1) || '","class":"TESTIMONY"},'; end; end; big = big~left(big~length - 1)']}'
own = 0; q = ask('weigh', big); say 'SLOWEST plugin' format(own,, 2) 'round trip' format(slow,, 2) 'bytes' big~length
say 'PLUGIN GUARD refusals' reg~guardRefusals; call report 'GC08', reg~guardRefusals = 0 & q[1] = 200 & own < 60, reg~guardRefusals q[1] own
/* GC09 */
n4 = meters(); t = tool('grounds.compare', ex['compare']); b = body(t); r = ask('compare', ex['compare']); n5 = meters()
call report 'GC09', \isError(t) & b['differsIn'] == 'CATEGORISATION' & b['claims'][1]['turnsOn'][1] == 'NOTE' & r[1] = 200 & jt(r[2])['mark'] == b['mark'] & n5 - n4 = 2, flat(t) r[1] n4 n5
/* GC10: a matter that is kept, changed, read and taken away, in the store of the account; and another account does not see it */
/* GC11: nothing is kept before the company has set its policy; a read-only account cannot set it */
q0 = call2('POST', '/api/groundwork/keep', K1, ex['keep']); q1 = call2('POST', '/api/groundwork/policy_put', KR, ex['policy_put']); n5 = meters(); q2 = call2('POST', '/api/groundwork/policy_put', K1, ex['policy_put']); q3 = call2('POST', '/api/grounds/policy', K1, ''); tp = tool('grounds.policy_put', ex['policy_put'])
n6 = meters(); r0 = call2('POST', '/api/groundwork/keep', K1, ex['keep']~changeStr('TOLD', 'ZZTOLD')); b = jt(r0[2])
r = call2('POST', '/api/groundwork/add', K1, ex['add']~changeStr('TOLD', 'ZZTOLD')); a = jt(r[2]); m = call2('POST', '/api/grounds/matter', K1, '{"matter":"refund-4471"}'); mm = jt(m[2]); n7 = meters()
rr = call2('POST', '/api/grounds/matter', KR, '{"matter":"refund-4471"}'); rk = call2('POST', '/api/groundwork/keep', KR, '{"matter":"x","claims":[{"id":"A"}]}'); ra = call2('POST', '/api/groundwork/add', KR, ex['add']); rf = call2('POST', '/api/groundwork/forget', KR, '{"matter":"refund-4471"}'); tr = pl~mcpToolCall('grounds.keep', jargs('request', '{"matter":"y","claims":[{"id":"A"}]}'), hdr(ritaAt))
/* Ann is in another company: she keeps a matter of her own under the same name, and sees only hers */
t = tool('grounds.keep', '{"matter":"refund-4471","claims":[{"id":"OTHER"}]}'); l = pl~mcpToolCall('grounds.matters', jargs(), hdr(annAt)); ta = tool('grounds.matter', '{"matter":"refund-4471"}'); m1 = jt(call2('POST', '/api/grounds/matter', K1, '{"matter":"refund-4471"}')[2])
gg = .array~new; address system 'grep -rlai -e zztold -e refund-4471 "'work'tc" --include=*.log | wc -l' with output using (gg)
f = call2('POST', '/api/groundwork/forget', K1, '{"matter":"refund-4471"}'); m2 = call2('POST', '/api/grounds/matter', K1, '{"matter":"refund-4471"}'); ta2 = tool('grounds.matter', '{"matter":"refund-4471"}')
say 'READER' rr[1] rk[1] ra[1] rf[1] isError(tr)
call report 'GC10', b['version'] = 1 & b['decisions'][1]['status'] == 'FALLS' & r[1] = 200 & a['standAgain'][1] == 'REFUSE' & a['version'] = 2 & mm['history']~items = 2 & mm['state']['evidence']~items = 4 & n7 - n6 = 2 & wordpos(rr[1], '200 404') > 0 & wordpos(rk[1], '401 403') > 0 & wordpos(ra[1], '401 403') > 0 & wordpos(rf[1], '401 403') > 0 & isError(tr) & \isError(t) & body(l)['matters']~items = 1 & body(ta)['state']['claims'][1]['id'] == 'OTHER' & body(ta)['version'] = 1 & m1['version'] = 2 & m1['state']['claims'][1]['id'] == 'ZZTOLD' & gg[1]~strip = 0 & jt(f[2])['forgotten'] == 1 & jt(m2[2])['status'] == 'NOT_FOUND' & body(ta2)['version'] = 1, r0[1] r0[2]~left(200) r[1] r[2]~left(200) m[1] n6 n7 rr[1] rk[1] ra[1] rf[1] gg[1] flat(l)~left(200) flat(ta)~left(200) f[2] m2[2]
call report 'GC11', jt(q0[2])['status'] == 'POLICY_NEEDED' & wordpos(q1[1], '401 403') > 0 & q2[1] = 200 & jt(q3[2])['keepDays'] = 90 & jt(q3[2])['countFrom'] == 'LAST_CHANGE' & \isError(tp) & n6 = n5 & b['keptUntil'] == '2027-03-23T21:00:00Z' & mm['keptUntil'] == '2027-03-23T21:00:00Z', q0[2] q1[1] q2[1] q3[2] n5 n6 b['keptUntil'] mm['keptUntil']
/* GC12: a newer record in the place of an older one, through the tools of the real core */
t1 = tool('grounds.keep', '{"matter":"kettle","claims":[{"id":"CERT"}],"evidence":[{"id":"E1","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 5 January"},{"id":"E2","claim":"CERT","kind":"REBUT","class":"DOCUMENTARY","source":"letter of the test house"}],"decisions":[{"id":"SHIP","restsOn":["CERT"]}]}')
t2 = tool('grounds.add', '{"matter":"kettle","then":[{"id":"E3","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 9 January","replaces":["E2"]}]}'); tw = call2('GET', '/api/grounds/words', K1)
call report 'GC12', \isError(t1) & body(t1)['decisions'][1]['status'] == 'FALLS' & body(t1)['claims'][1]['ifNewer']~pos('replaces') > 0 & \isError(t2) & body(t2)['standAgain'][1] == 'SHIP' & tw[1] = 200 & tw[2]~pos('replaces') > 0 & tw[2]~pos('REPLACED') > 0 & tl~pos('replaces') > 0, flat(t1) flat(t2)
/* GC13: a new piece that changes nothing is named; a kept claim is worded again */
t3 = tool('grounds.add', '{"matter":"kettle","then":[{"id":"E9","claim":"CERT","kind":"REBUT","class":"TESTIMONY","source":"a caller said the certificate is void"}],"reword":[{"id":"CERT","says":"the kettle K17 has a safety certificate that names it"}]}'); t4 = tool('grounds.matter', '{"matter":"kettle"}')
call report 'GC13', \isError(t3) & body(t3)['noEffect'][1]['id'] == 'E9' & body(t3)['fell']~items = 0 & body(t4)['state']['claims'][1]['says']~pos('names it') > 0 & tl~pos('noEffect') > 0 & tl~pos('reword') > 0, flat(t3) flat(t4)
/* GC14: evidence as another name for then, through the tools of the real core */
t5 = tool('grounds.add', '{"matter":"kettle","evidence":[{"id":"E10","claim":"CERT","kind":"REBUT","class":"PROVENANCE","source":"register of the authority"}]}'); t6 = tool('grounds.add', '{"matter":"kettle","evidence":[{"id":"E11","claim":"CERT","kind":"SUPPORT","class":"PROVENANCE","source":"register of the authority, corrected","replaces":["E10"]}]}')
call report 'GC14', \isError(t5) & body(t5)['fell'][1] == 'SHIP' & \isError(t6) & body(t6)['standAgain'][1] == 'SHIP' & tl~pos('sheet.keep') > 0 & tl~pos('sheet.set') > 0, flat(t5) flat(t6)
x = li~stop; exit 0
ask: procedure expose work li site webN K1 slow own
  use arg what, text; call time 'E'; t0 = time('E'); r = call2('POST', '/api/grounds/'what, K1, text); slow = max(slow, time('E') - t0); t0 = time('E'); x = .GroundsDoor~ask('2026-12-23T21:00:00Z', what, text); own = max(own, time('E') - t0); return r
tool: procedure expose pl annAt
  use arg name, text; return pl~mcpToolCall(name, jargs('request', text), hdr(annAt))
keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=grounds&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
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
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER grounds grounds.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'grounds.answers' then d = d + n; end; s~close
  end
  return d
::routine value_of_work
  return .environment~at('GROUNDS.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "GroundsDoor.cls"
