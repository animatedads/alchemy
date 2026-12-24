/* unit_doors.rex -- DO01 to DO13 of tests/expected.txt: the HTTP doors of the rules
 *  plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev36, by the Cornerman
 *  chat), over TLS from its own listener. The set-up is that of unit_core.rex; web,
 *  call2 and run1 are Cornerman's own tests/unit_programs.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
 *  rexx tests/with_crypto.rex <rules>/tests/unit_doors.rex WORKDIR HOLDPKG BRIDGE RULESPKG CORNERMANPKG */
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
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE RULES.DECISIONS 1'), zkey)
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
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'DO01 FAIL listener:' li~problem; exit 0; end
do i = 1 to 3; K.i = keyOf('cm_session='tomSid, 'k'i); end; KR = keyOf('cm_session='ritaSid, 'rita')
r = pl~mcpToolCall('rules.rule_put', jargs('group', 'g', 'rule', '{"id":"a","rule":"permitted -> yes"}'), hdr(ritaAt)); r = pl~mcpToolCall('rules.endpoint_put', jargs('definition', '{"endpoint":"checkPermitted","parameters":[{"name":"age","type":"NUMBER"},{"name":"place","type":"STRING"}],"groups":["g"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}]}'), hdr(ritaAt)); r = pl~mcpToolCall('rules.release', jargs('endpoint', 'checkPermitted'), hdr(ritaAt)); do to over .array~of('live', 'prod'); r = pl~mcpToolCall('rules.promote', jargs('endpoint', 'checkPermitted', 'to', to), hdr(ritaAt)); if isError(r) then say 'SETUP' flatv(r); end
 x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY); say 'READ-ONLY account makes a key:' keyOf('cm_session='ritaSid, 'again')~length

/* ---- the endpoints and a chain, made over MCP as a customer does ---- */
do t over .array~of('g|{"id":"a","rule":"if age < 18 then permitted -> no"}', 'g|{"id":"b","rule":"if age >= 18 and place != \"FR\" then permitted -> yes"}', 'm|{"id":"a","rule":"go -> x"}', 'r|{"id":"a","title":"Gold customers go to the page for gold customers, because the terms of the gold card promise them an order in one step, a price that is fixed for a month, and somebody who answers the telephone at the weekend","source":"Terms of the gold card, part 4, as they were on 1 December 2026, and the note of the board on the same day","rule":"if tier = \"gold\" then go -> move"}', 'r|{"id":"b","rule":"if tier = \"none\" then go -> no"}', 'r|{"id":"c","rule":"if tier = \"tell\" then go -> say"}', 'r|{"id":"d","rule":"if tier = \"pass\" then go -> on"}', 'h|{"id":"a","rule":"if s = \"absent\" then go -> x"}', 'w|{"id":"a","rule":"if z = \"UK\" then go -> uk"}', 'w|{"id":"b","rule":"if z = \"EU\" then go -> eu"}')
  parse var t gr '|' ru; r = pl~mcpToolCall('rules.rule_put', jargs('group', gr, 'rule', ru), hdr(tomAt)); if isError(r) then say 'SETUP' flatv(r)
end
PEOPLE = '"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT","contact":"rights@shop.example.org","purpose":"To decide on your order, on the way in which it is sent to you, and on the price that you pay for that, with what you told us in the form and with nothing that others told us about you. We do not use it for anything else, and we do not give it to anybody who does not need it to send you your order."}'
do t over .array~of('{"endpoint":"checkPermitted","parameters":[{"name":"age","type":"NUMBER","min":0,"max":120,"required":true},{"name":"place","type":"STRING","values":["UK","FR"]}],"groups":["g"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}]}',,
    '{"endpoint":"move","parameters":[{"name":"v","type":"STRING"},{"name":"p","type":"STRING"}],"groups":["m"],"returns":[{"name":"go","type":"STRING","values":["x"]}],"gateway":{"read":{"v":{"from":"header.x-client","ifAbsent":"none"},"p":{"from":"path.1","ifAbsent":"none"}},"do":{"x":{"action":"REDIRECT","target":"m"}},"targets":{"m":{"url":"https://move.example.org/to/{v}/end?w={v}&p={p}","query":true}}}}',,
    '{"endpoint":"order","parameters":[{"name":"tier","title":"The kind of customer that you are with us, as it stands on your card and in your account on the day of the order","type":"STRING","values":["gold","none","tell","pass"],"required":true}],"groups":["r"],"returns":[{"name":"go","type":"STRING","values":["move","no","say","on"]}],"gateway":{"read":{"tier":"query.tier"},"do":{"move":{"action":"REDIRECT","target":"m"},"no":{"action":"REFUSE","status":403,"message":"Not for you"},"say":{"action":"ANSWER"},"on":{"action":"PASS","target":"m"}},"targets":{"m":{"url":"https://shop.example.org/{tier}"}}},' || PEOPLE || '}',,
    '{"endpoint":"sauce","parameters":[{"name":"s","type":"STRING"}],"groups":["h"],"returns":[{"name":"go","type":"STRING","values":["x"]}],"gateway":{"read":{"s":{"from":"header.x-secret-sauce","ifAbsent":"absent"}},"do":{"x":{"action":"ANSWER"}}}}',,
    '{"endpoint":"twice","parameters":[{"name":"z","type":"STRING"}],"groups":["w"],"returns":[{"name":"go","type":"STRING","values":["uk","eu"]}],"gateway":{"read":{"z":"header.x-region"},"do":{"uk":{"action":"ANSWER"},"eu":{"action":"ANSWER"}}}}')
  r = pl~mcpToolCall('rules.endpoint_put', jargs('definition', t), hdr(tomAt)); if isError(r) then say 'SETUP' flatv(r); parse var t '"endpoint":"' en '"'; r = pl~mcpToolCall('rules.release', jargs('endpoint', en), hdr(tomAt)); if isError(r) then say 'SETUP' flatv(r)
  do to over .array~of('live', 'prod'); a = jargs('endpoint', en, 'to', to); a['accept_gaps'] = .JSONBoolean~true; r = pl~mcpToolCall('rules.promote', a, hdr(tomAt)); if isError(r) then say 'SETUP' en flatv(r)~left(400); end
end
do t over .array~of('lend|,{"id":"pay","do":"bank","with":{"age":"input.age"}}', 'look|'); parse var t pn '|' more; r = pl~mcpToolCall('rules.process_put', jargs('definition', '{"process":"'pn'","parameters":[{"name":"age","type":"NUMBER","required":true}],"steps":[{"id":"ok","ask":"checkPermitted","with":{"age":"input.age","place":{"is":"UK"}},"go":["yes"]},{"id":"see","person":"Is this right?","go":["yes"]}'more'],"targets":{"bank":{"url":"https://bank.example.org/pay"}}}'), hdr(tomAt)); if isError(r) then say 'SETUP' flatv(r); end

/* ---- DO01 ---- */
BD = '{"parameters":{"age":44,"place":"UK"}}'; r = call2('POST', '/api/decide/checkPermitted', K.1, BD); m = pl~mcpToolCall('rules.call', jargs('endpoint', 'checkPermitted', 'parameters', '{"age":44,"place":"UK"}'), hdr(tomAt)); d = jt(r[2]); g = call2('GET', '/api/decide/checkPermitted', K.1)
l = ''; do t over .array~of('POST|/api/decide/none|'BD, 'POST|/api/decide/checkPermitted|{"parameters":{"age":"x"}}', 'POST|/api/decide/checkPermitted|[1]', 'POST|/api/decide/checkPermitted?age=44|'BD, 'POST|/api/decide/checkPermitted|{"parameters":{"age":44},"extra":1}', 'POST|/api/decide/checkPermitted|{"parameters":{"age":44,"place":"FR"}}'); parse var t v1 '|' p1 '|' b1; z = call2(v1, p1, K.1, b1); l = l z[1]; end
call report 'DO01', r[1] = 200 & d['result']['permitted'] == 'yes' & d['digest'] == body(m)['digest'] & g[1] = 200 & g[2]~pos('"parameters"') > 0 & l == ' 404 422 400 400 400 200', r[1] r[2]~left(300) g[1] l
/* ---- DO03 ---- */
r1 = call2('GET', '/api/gateway/order?tier=gold', K.1, '', '', 'i'); r2 = call2('GET', '/api/gateway/order?tier=none', K.1); r3 = call2('GET', '/api/gateway/order?tier=tell', K.1); r4 = call2('GET', '/api/gateway/order', K.1, '', '', 'i'); r5 = call2('GET', '/api/gateway/order?tier=pass', K.1)
n4 = jt(r4[2]); call report 'DO03', r1[1] = 307 & r1[3]~lower~pos('location: https://shop.example.org/gold') > 0 & r2[1] = 403 & r2[2]~pos('Not for you') > 0 & r3[1] = 200 & r3[2]~pos('"go":"say"') > 0 & r4[1] = 422 & r4[3]~lower~pos('application/problem+json') > 0 & n4['needs'][1]['name'] == 'tier' & n4['needs'][1]['in'] \== .nil & r5[1] = 503 & r5[2]~pos('cannot-carry') > 0, r1[1] r1[3]~left(300) r2[1] r2[2]~left(200) r3[1] r3[2]~left(200) r4[1] r4[2]~left(400) r5[1] r5[2]~left(200)
/* ---- DO04 ---- */
r = call2('GET', '/api/gateway/sauce', K.1, '', '-H "X-Secret-Sauce: hot"'); call report 'DO04', r[1] = 501 & r[2]~pos('x-secret-sauce') > 0 & r[2]~pos('"go"') = 0, r[1] r[2]
/* ---- DO05 ---- */
seal = ''; many_ = 0; long = 0; do i = 1 to 6; nm = 'decision-receipt'; if i > 1 then nm = nm'-'i; do h over r1[3]~makeArray; parse var h hn ':' hv; if hn~lower == nm then do; seal = seal || hv~strip; many_ = many_ + 1; long = max(long, hv~strip~length); end; end; end
why = ''; do rc over .array~of(seal~decodeBase64, .json~new~toJson(jt(r2[2])['receipt']), .json~new~toJson(jt(r3[2])['receipt']), .json~new~toJson(jt(r5[2])['receipt'])); z = pl~mcpToolCall('rules.receipt_check', jargs('receipt', rc), hdr(tomAt)); if isError(z) then why = why flatv(z)~left(200); else if \body(z)['same']~value then why = why 'not same'; end
call report 'DO05', why == '' & many_ > 1 & long <= 2048 & jt(r2[2])['notice']~pos('rights@shop.example.org') > 0, why many_ long
/* ---- DO06, DO07 ---- */
P = '{"stage":"dev","parameters":{"age":44}'; q1 = call2('POST', '/api/process/lend', K.1, P'}'); q2 = call2('POST', '/api/process/lend', K.1, P',"key":"order-7"}'); s2 = .json~new~toJson(jt(q2[2])['state']); q3 = call2('POST', '/api/process/lend', K.1, '{"state":'s2',"answer":"yes"}'); q4 = call2('POST', '/api/process/look', K.1, '{"state":'s2',"answer":"yes","person":"Ann"}'); q5 = call2('POST', '/api/process/lend', K.1, '{"state":'s2',"answer":"yes","person":"Ann of the branch in Leith"}'); q6 = call2('POST', '/api/process/look', K.1, P'}'); q7 = call2('POST', '/api/process/look', K.1, '{"stage":"dev","parameters":{"age":4}}'); q8 = call2('POST', '/api/process/look', K.1, '{"stage":"dev","parameters":{}}'); q9 = call2('POST', '/api/process/lend', K.1, P',"try":true}')
call report 'DO06', q1[1] = 400 & q1[2]~pos('key') > 0 & jt(q2[2])['status'] == 'WAITING' & q3[1] = 400 & q3[2]~pos('person') > 0 & q4[1] = 400 & jt(q5[2])['steps'][2]['person'] == 'Ann of the branch in Leith' & jt(q6[2])['status'] == 'WAITING' & q9[1] = 200, q1[1] q1[2]~left(200) q2[2]~left(200) q3[2]~left(200) q4[2]~left(200) q5[2]~left(500) q6[1] q9[2]~left(200)
call report 'DO07', q5[1] = 200 & jt(q5[2])['status'] == 'NOT_DONE' & q7[1] = 200 & jt(q7[2])['status'] == 'STOPPED' & q8[1] = 422, q5[1] q5[2]~left(300) q7[1] q8[1]
/* ---- DO09 ---- */
r1 = call2('POST', '/api/decide/checkPermitted', KR, BD); r2 = call2('POST', '/api/process/look', KR, P'}'); r3 = call2('GET', '/programs', K.1); r4 = call2('POST', '/mcp', K.1, '{}'); r5 = call2('POST', '/api/decide/checkPermitted', '', BD)
call report 'DO09', r1[1] = 200 & r1[2]~pos('"permitted":"yes"') > 0 & r2[1] = 403 & r3[1] = 401 & wordpos(r4[1], '400 401') > 0 & r5[1] = 401, r1[1] r1[2]~left(200) r2[1] r3[1] r4[1] r5[1]
/* ---- DO10 ---- */
u0 = usage(pl, tomSid)['usedWlu']; r = call2('POST', '/api/decide/checkPermitted', K.2, BD); u1 = usage(pl, tomSid)['usedWlu']; r = call2('POST', '/api/decide/checkPermitted', K.2, '{"parameters":{"age":"x"}}'); r = call2('GET', '/api/gateway/order', K.2); r = call2('GET', '/api/gateway/order?tier=pass', K.2); u2 = usage(pl, tomSid)['usedWlu']; r = call2('POST', '/api/decide/checkPermitted', K.2, '{"parameters":{"age":97,"place":"UK"}}'); logs = ''; call SysFileTree cfg~LOGS'/*', 'lf.', 'FOS'; do i = 1 to lf.0; logs = logs fileBytes(lf.i); end
call report 'DO10', u1 = u0 + 1 & u2 = u1 & logs~pos('door rules.door_decide status 200') > 0 & logs~pos('tier=') = 0 & logs~pos('checkPermitted') = 0, u0 u1 u2 logs~pos('tier=') logs~pos('checkPermitted')
/* ---- DO02, DO08, DO11: programs of a customer ---- */
do lg over 'python javascript php oorexx curl'~makeArray(' '); z = pl~mcpToolCall('rules.snippet', jargs('endpoint', 'checkPermitted', 'language', lg), hdr(tomAt)); if isError(z) then say 'SNIPPET' flatv(z); call putText work'snip.'lg, body(z)['code']~string; end
address system 'cp "'rulesDir'tests/roads_doors.txt" "'work'roads.txt"'
o = work'clients'; address system '(python3 "'rulesDir'tests/door_clients.py" "'work~strip('T', '/')'" 'li~port K.1 K.2 K.3 '"'work'tls.crt" > "'o'.out" 2>&1; echo done > "'o'.done") &'
do i = 1 to 6000 until .File~new(o'.done')~exists; n = li~pump(.05); end; t = fileBytes(o'.out'); rd = ''; sn = ''; tw = ''; tm = ''; do l over t~makeArray; parse var l w rest; select; when w == 'SNIPPETS' then sn = rest; when w == 'ROADS' then rd = rest; when w == 'TWICE' then tw = rest; when w == 'TIME' then tm = rest; when w == 'SKIP' then say l; otherwise nop; end; end
call report 'DO02', sn == 'ok', sn t~left(900)
call report 'DO08', rd~left(10) == 'calls 200 ' & rd~right(23) == 'broken out or changed 0', rd t~right(600); say 'ROADS' rd
call report 'DO11', tw~pos('ambiguous') > 0 | tw~pos('"uk"') + tw~pos('"eu"') > 0 | tw~pos('GAP') + tw~pos('no-decision') > 0, tw; say 'TWICE' tw; say 'TIME' tm
/* ---- DO12: a value that may be two ---- */
h1 = call2('GET', '/api/gateway/twice', K.1, '', '-H "X-Region: UK,EU"'); h2 = call2('GET', '/api/gateway/twice', K.1, '', '-H "X-Region: UK" -H "X-Region: EU"'); h3 = call2('GET', '/api/gateway/twice', K.1, '', '-H "X-Region: UK"')
call report 'DO12', h1[1] = 400 & h2[1] = 400 & h1[2]~pos('x-region has a comma') > 0 & h3[2]~pos('comma') = 0 & h3[1] \= 400, h1[1] h1[2]~left(200) h2[1] h3[1] h3[2]~left(200)
/* ---- DO13: the allowance is used up: a review goes on, a decision does not ---- */
rc = .json~new~toJson(jt(call2('GET', '/api/gateway/order?tier=none', K.1)[2])['receipt'])
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-2', 'PLAN MONTHLY 1', 'RATE RULES.DECISIONS 1'), zkey); pl2 = .ShCornerman~new(cfg, mailer, transport, clock); pl2~oauth~fetcher = fetch
u1 = usage(pl2, tomSid)['usedWlu']; x1 = pl2~mcpToolCall('rules.call', jargs('endpoint', 'checkPermitted', 'parameters', '{"age":44,"place":"UK"}'), hdr(tomAt)); l = ''
x2 = pl2~mcpToolCall('rules.receipt_check', jargs('receipt', rc), hdr(tomAt)); if isError(x2) then l = l 'check' flatv(x2)
x3 = pl2~mcpToolCall('rules.review_open', jargs('receipt', rc, 'received', '2026-12-23'), hdr(tomAt)); if isError(x3) then l = l 'open' flatv(x3); rv = ''; if \isError(x3) then rv = body(x3)['review']~string
x4 = pl2~mcpToolCall('rules.review_delay', jargs('review', rv, 'months', '1', 'reason', 'many papers'), hdr(tomAt)); if isError(x4) then l = l 'delay' flatv(x4)
x5 = pl2~mcpToolCall('rules.reviews', .directory~new, hdr(tomAt)); if isError(x5) then l = l 'list' flatv(x5)
x6 = pl2~mcpToolCall('rules.review_close', jargs('review', rv, 'outcome', 'UPHELD', 'reason', 'I read the order and the card again: the customer has no gold card, so the rule was right'), hdr(tomAt)); if isError(x6) then l = l 'close' flatv(x6)
/* AL01 */
x7 = pl2~mcpToolCall('rules.snippet', jargs('endpoint', 'checkPermitted', 'language', 'python'), hdr(tomAt)); x8 = pl2~mcpToolCall('rules.describe', jargs('endpoint', 'checkPermitted', 'of', 'prod'), hdr(tomAt)); if isError(x7) | isError(x8) then l = l 'snippet' flatv(x7) flatv(x8)
do t over .array~of('rules.release|endpoint|checkPermitted', 'rules.holes|endpoint|checkPermitted', 'rules.cases|endpoint|checkPermitted', 'rules.rule_put|group|g|rule|{"id":"zz","rule":"permitted -> yes"}'); parse var t tn '|' k1 '|' v1 '|' k2 '|' v2; if k2 == '' then z = pl2~mcpToolCall(tn, jargs(k1, v1), hdr(tomAt)); else z = pl2~mcpToolCall(tn, jargs(k1, v1, k2, v2), hdr(tomAt)); if flatv(z)~pos('ALLOWANCE_USED') = 0 then l = l tn 'went through' flatv(z)~left(100); end
u2 = usage(pl2, tomSid)['usedWlu']; call report 'DO13', l == '' & isError(x1) & u1 = u2, l isError(x1) flatv(x1)~left(200) u1 u2
if reg~guardRefusals = 0 then say 'PLUGIN GUARD refusals 0'; else say 'PLUGIN GUARD refusals' reg~guardRefusals
x = li~stop
exit 0

keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=rules&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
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
::constant module_version "0.1-dev13"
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
/* the core's own METER lines: decisions, rules evaluated */
::routine metered
  call SysFileTree value_of_work() || '*_journal.log', 'jf.', 'FOS'; d = 0; v = 0
  do i = 1 to jf.0
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER rules rules.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'rules.decisions' then d = d + n; if id == 'rules.evaluated' then v = v + n; end; s~close
  end
  return d v
::routine value_of_work
  return .environment~at('RULES.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
