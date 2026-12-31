/* unit_api.rex -- CC01 to CC13, CA13: the cases plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev44, by the Cornerman chat), over TLS from its own
 *  listener and over MCP. The set-up is that of tests/unit_doors.rex of the rules plugin, which has it from Cornerman's own tests.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
 *  rexx tests/with_crypto.rex <cases>/tests/unit_api.rex WORKDIR HOLDPKG BRIDGE CASESPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'CASES.TEST.WORK')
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
pdest = cfg~PLUGINS || sep || 'cases'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=cases version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=cases default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE CASES.DECISIONS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'cases')
if st[1] \== 'AVAILABLE' then do; say 'CC01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0; end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'CC01 FAIL listener:' li~problem; exit 0; end
K1 = keyOf('cm_session='tomSid, 'shop'); KR = keyOf('cm_session='ritaSid, 'reader'); x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
slow = 0; own = 0; ex = .CasesWords~examples; m = .true
call report 'CC01', st[1] == 'AVAILABLE' & reg~guardRefusals = 0, st[2] reg~guardRefusals
/* a policy over MCP, a case by a program, and the other way round */
t = tool('cases.policy_put', '{"by":"T-1","policy":'ex['COMPLAINTS']'}', tomAt); l = body(t)['status']; W = '"case":"K-1","by":"B-1","role":"COMPLAINTS"'
r = go('work', 'open', '{"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE","key":"k1"}'); l = l r[1] jt(r[2])['status']; r2 = go('work', 'open', '{"case":"K-1","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE","key":"k1"}'); l = l jt(r2[2])~hasIndex('again')
do q over .array~of('"id":"e1","what":"SUBJECT","sort":"CUSTOMER","system":"CRM","ref":"ZZMARKER"', '"id":"e2","what":"CONVERSATION","sort":"CALL","system":"PHONE","ref":"P-1"'); l = l body(tool('cases.attach', '{'W','q'}', tomAt))['status']; end
r = go('ask', 'next', '{"case":"K-1","role":"COMPLAINTS"}'); l = l jt(r[2])['open'][1]['do']; r = go('work', 'step', '{'W',"do":"TAKE_UP"}'); l = l jt(r[2])['state']; call report 'CC02', l == 'PUBLISHED 200 OPENED 1 ATTACHED ATTACHED TAKE_UP LOOKING', l
l = body(tool('cases.step', '{'W',"do":"JUDGE"}', tomAt))['status'] body(tool('cases.step', '{'W',"do":"FLY"}', tomAt))['status'] body(tool('cases.step', '{"case":"K-1","by":"S","role":"SERVICE","do":"JUDGE"}', tomAt))['status'] body(tool('cases.get', '{"case":"K-1","role":"SERVICE"}', tomAt))['history']~items body(tool('cases.find', '{"role":"SERVICE","system":"CRM","ref":"ZZMARKER"}', tomAt))['cases']~items; call report 'CC03', l == 'MISSING NO_RULE OTHER_ROLE 4 1', l
/* another account sees nothing of it */
z = tool('cases.get', '{"case":"K-1","role":"COMPLAINTS"}', annAt); z2 = tool('cases.policies', '{}', annAt); call report 'CC04', isError(z) & body(z2)['policies']~items = 0, flatv(z)~left(200) flatv(z2)~left(200)
/* a read-only account looks and does not change; no key, no answer; wrong addresses */
r = call2('POST', '/api/cases/policies', KR, '{}'); r2 = call2('POST', '/api/casework/open', KR, '{}'); r3 = call2('POST', '/api/cases/get', '', '{}'); r4 = call2('POST', '/api/cases/open', K1, '{}'); r5 = call2('GET', '/api/cases/get', K1); r6 = call2('POST', '/api/casework/step', K1, 'x'); r7 = call2('GET', '/api/cases/words', K1); z = tool('cases.open', '{"case":"R","policy":"COMPLAINTS","kind":"COMPLAINT","by":"R","role":"X"}', ritaAt)
call report 'CC05', r[1] = 200 & wordpos(r2[1], '401 403') > 0 & r3[1] = 401 & r4[1] = 404 & r5[1] = 405 & r6[1] = 400 & r7[1] = 200 & isError(z), r[1] r2[1] r3[1] r4[1] r5[1] r6[1] r7[1] flatv(z)~left(200)
/* one step was decided. A second one: forbidden by a rule. Everything else is free */
n = meters(); z = tool('cases.attach', '{"case":"K-1","by":"S","role":"SERVICE","id":"e9","what":"ANSWER","sort":"SENT","system":"M","ref":"M"}', tomAt); n2 = meters(); call report 'CC06', n = 1 & n2 = 2 & body(z)['status'] == 'FORBIDDEN', n n2 flatv(z)~left(200)
/* the log has no case, no person, no reference. The control: it has the operation */
gg = .array~new; address system 'find "'work'tc" -name "*.e" -prune -o -type f -print0 | xargs -0 grep -lai -e zzmarker -e "K-1" | wc -l' with output using (gg); ctl = .array~new; address system 'grep -rla -e "cases.step answered" "'work'tc" | wc -l' with output using (ctl); call report 'CC07', gg[1]~strip = 0 & ctl[1]~strip > 0, gg[1] ctl[1]
/* erased for good. The tool asks for it as the core wants it */
r = go('work', 'erase', '{'W'}'); r2 = go('ask', 'get', '{"case":"K-1","role":"COMPLAINTS"}'); gg = .array~new; address system 'grep -rlai zzmarker "'work'tc" | wc -l' with output using (gg); call report 'CC08', jt(r[2])['status'] == 'ERASED' & r2[1] = 404 & gg[1]~strip = 0, r[1] r[2]~left(200) r2[1] gg[1]
/* a full policy and a full case */
big = '{"name":"BIG","ends":["S30"],"opens":[{"id":"o","kind":"K","state":"S1"}],"attach":[{"id":"a"}],"views":[{"id":"v","upTo":"INTERNAL"}],"steps":['; do i = 1 to 60; f_ = (i - 1) // 29 + 1; big = big || '{"id":"s'i'","from":"S'f_'","do":"D'i % 30'","to":"S'f_ + 1'","by":"R'i // 15'","needs":[{"what":"W"}]}'; if i < 60 then big = big','; end; big = big']}'
r = go('work', 'policy', '{"by":"T","policy":'big'}'); l = r[1] jt(r[2])['status']; r = go('work', 'open', '{"case":"B-1","policy":"BIG","kind":"K","by":"X","role":"R1"}'); l = l jt(r[2])['status']; do i = 1 to 60; z = tool('cases.attach', '{"case":"B-1","by":"X","role":"R1","id":"x'i'","what":"W","sort":"Y","system":"S","ref":"'i'"}', tomAt); end; r = go('ask', 'next', '{"case":"B-1","role":"R1"}'); r = go('ask', 'get', '{"case":"B-1","role":"R1"}'); l = l jt(r[2])['attached']~items jt(r[2])['chainWhole']; r = go('ask', 'find', '{"role":"R1","limit":50}')
/* promises over the wire, and what they cost: CC10. Many at the same moment for one case: CC11 */
n = meters(); r = go('work', 'open', '{"case":"K-2","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}'); V = '"case":"K-2","by":"S-1","role":"SERVICE"'; today = date('B', clock~fixed~isoDate~left(10), 'I'); soon = date('I', today + 1, 'B'); far = date('I', today + 90, 'B')
l10 = body(tool('cases.promise', '{'V',"id":"p1","what":"CALLBACK","due":"'soon'"}', tomAt))['status']; z = tool('cases.due', '{"role":"SERVICE","limit":2}', tomAt); l10 = l10 body(z)['due']~items body(z)['more']~string; n1 = meters(); r = go('work', 'promise', '{'V',"id":"p2","what":"CALLBACK","due":"'far'"}'); n2 = meters(); l10 = l10 r[1] jt(r[2])['status']
r = go('work', 'settle', '{'V',"id":"p1","do":"KEEP"}'); l10 = l10 jt(r[2])['status']; r = go('ask', 'due', '{"role":"SERVICE"}'); l10 = l10 jt(r[2])['due']~items; z = tool('cases.promise', '{'V',"id":"p3","what":"CALLBACK","due":"'soon'"}', ritaAt); r = call2('POST', '/api/casework/settle', KR, '{}')
call report 'CC10', l10 == 'PROMISED 2 1 200 FORBIDDEN KEPT 2' & n1 = n & n2 = n + 1 & isError(z) & wordpos(r[1], '401 403') > 0, l10 n n1 n2 r[1]
sh_ = ''; do i = 1 to 12; call putText work'par'i, '{'V',"id":"par'i'","what":"NOTE","sort":"X","system":"S","ref":"'i'"}'; sh_ = sh_ || 'curl --noproxy "*" -s -m 60 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-H "Authorization: Bearer 'K1'" -H "Content-Type: application/json" --data-binary "@'work'par'i'" "'site'/api/casework/attach" -o "'work'parout'i'" & '; end
call putText work'par.sh', sh_ 'wait; echo done > "'work'par.done"'; address system 'sh "'work'par.sh" >/dev/null 2>&1 &'; do i = 1 to 900 until .File~new(work'par.done')~exists; n = li~pump(.05); end; r = go('ask', 'get', '{"case":"K-2","role":"SERVICE"}'); n = 0; do i = 1 to 12; if fileBytes(work'parout'i)~pos('"ATTACHED"') > 0 then n = n + 1; end; call report 'CC11', n = 12 & jt(r[2])['attached']~items = 12 & jt(r[2])['chainWhole']~string = 1, n jt(r[2])['attached']~items
/* reminders: CC12 by hand, CC13 with bin/remind.rex as a customer starts it */
r = go('ask', 'due', '{"role":"SERVICE"}'); today = jt(r[2])['asOf']~left(10); say 'CLOCK' jt(r[2])['asOf']; V = '"case":"K-3","by":"S-1","role":"SERVICE"'; r = go('work', 'open', '{"case":"K-3","policy":"COMPLAINTS","kind":"COMPLAINT","by":"S-1","role":"SERVICE"}'); do i = 1 to 3; r = go('work', 'promise', '{'V',"id":"q'i'","what":"CALLBACK","due":"'today'"}'); end
n = meters(); z = tool('cases.reminders', '{"role":"SERVICE"}', tomAt); a = body(z)['reminders']; if a~items = 0 then say 'NONE' flatv(z)~left(600) r[1] r[2]~left(300); l12 = a~items a[1]['rule'] a[1]['what']; one = '{"by":"M","role":"SERVICE","reminders":[{"case":"K-3","id":"'a[1]['id']'"}]}'; r = call2('POST', '/api/casework/reminded', KR, one); l12 = l12 (wordpos(r[1], '401 403') > 0); r = go('work', 'reminded', one); l12 = l12 jt(r[2])['acknowledged']; r = go('ask', 'reminders', '{"role":"SERVICE"}'); l12 = l12 jt(r[2])['reminders']~items (meters() - n); call report 'CC12', l12 == '3 CALL-TODAY CALLBACK 1 1 2 0', l12
call putText work'the.key', K1 || '0a'x; address system 'chmod 600 "'work'the.key"; mkdir -p "'work'home"'
start = 'HOME="'work'home" CORNERMAN_KEY_FILE="'work'the.key" CORNERMAN_CACERT="'work'tls.crt" CORNERMAN_URL=https://localhost:'li~port 'REMIND_LOG="'work'remind.log" rexx bin/remind.rex SERVICE,NOBODY'
call putText work's1.sh', start 'false; echo $? > "'work'o1"; ' || start "'cat >> ""$SENT""; echo ""$REMIND_CASE $REMIND_ITEM $REMIND_TO"" >> ""$SENT""; ps axww | grep -v grep | grep -c ""$PART"" >> ""$SENT""; sleep 1' & sleep 1;" start 'true; echo $? > "'work'o2"; wait; ' || start 'false; echo $? > "'work'o3"; echo done > "'work'o.done"'
address system 'SENT="'work'sent" PART="'K1~right(20)'" sh "'work's1.sh" > "'work's1.out" 2>&1 &'; do i = 1 to 900 until .File~new(work'o.done')~exists; n = li~pump(.05); end
l13 = fileBytes(work'o1')~strip('B', '0a'x) fileBytes(work'o2')~strip('B', '0a'x) fileBytes(work'o3')~strip('B', '0a'x); t = fileBytes(work'sent'); g = fileBytes(work'remind.log')
call report 'CC13', l13 == '1 2 0' & t~countStr('Case K-3 (COMPLAINT, state NEW): the promise q') = 2 & t~countStr('SERVICE' || '0a0a'x) = 0 & t~countStr('0a'x || '0' || '0a'x) = 2 & g~pos(K1~right(20)) = 0 & g~pos('another one is at work') > 0 & g~pos('2 arrived') > 0, l13 t g fileBytes(work's1.out')~left(400)
say 'SLOWEST plugin' own 'round trip' slow; call report 'CC09', own < 1 & slow < 5 & l == '200 PUBLISHED OPENED 60 1', own slow l
say 'PLUGIN GUARD refusals' reg~guardRefusals; x = li~stop; exit 0
/* one call by a program. own: how long the plugin alone takes, in a store beside the real one */
go: procedure expose work li site webN K1 slow own ghost
  use arg what, op, text; if \var('ghost') then ghost = .MemoryStore~new; where = 'cases'; if what == 'work' then where = 'casework'; call time 'E'; t0 = time('E'); r = call2('POST', '/api/'where'/'op, K1, text); slow = max(slow, time('E') - t0); t0 = time('E'); x = .CasesDoor~ask(ghost, '2026-12-23T21:00:00Z', op, text); own = max(own, time('E') - t0); return r
tool: procedure expose pl
  use arg name, text, who; return pl~mcpToolCall(name, jargs('request', text), hdr(who))
keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=cases&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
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
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER cases cases.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'cases.decisions' then d = d + n; end; s~close
  end
  return d
::routine value_of_work
  return .environment~at('CASES.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "CasesDoor.cls"
::requires "MemoryStore.cls"
