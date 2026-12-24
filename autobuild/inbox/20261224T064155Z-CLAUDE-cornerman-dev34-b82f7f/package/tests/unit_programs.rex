/* unit_programs.rex -- dev34: program keys and plugin doors, against the sealed expectations PK01-PK09 and
 * DR01-DR14 (tests/programs/expected.txt, addendum1.txt, addendum2.txt; REQ-00014301), and AL20, AP03, AP04 (addendum3.txt).  PV13 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Usage: rexx tests/with_crypto.rex tests/unit_programs.rex WORKDIR HOLDPKG BRIDGE
 * Every page and door is asked over TLS from a live listener with curl.  Prints "<id> PASS" or "<id> FAIL <detail>". */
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
CARD1 = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 1', 'RATE RULER.DECISIONS 0.1')
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)
mailer = .ShRecordedMailer~new
cfg = node('n1', .array~of('ruler', 'second'), CARD1); svc = up(cfg)
sid = signIn(svc, mailer, 'tom@example.test'); at = bearer(sid); acc = svc~signin~resolve(sid)
sid2 = signIn(svc, mailer, 'ann@example.test'); acc2 = svc~signin~resolve(sid2)
c1 = 'cm_session='sid; c2 = 'cm_session='sid2
lc = cfg~copy
lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc)
if \li~start(svc) then say '  listener:' li~problem

/* ---- PK01, PK02 ---- */
w0 = web('GET', '/programs', ''); w1 = web('GET', '/programs', c1)
w2 = web('POST', '/programs', c1, 'action=make&name=x&plugin=ruler&days=5', 'https://evil.example')
w3 = web('POST', '/programs', c1, 'action=make&name=My+%3Cb%3Eprogram&plugin=ruler&days=30')
parse value w3[2] with '<pre>' K1 '</pre>'
w4 = web('GET', '/programs', c1)
ok = w0[1] = 401 & w1[1] = 200 & w1[2]~pos('<option value="ruler">') > 0 & w2[1] = 403 & w3[1] = 200 & K1~length = 69 & K1~left(4) == 'cmk_' & w4[1] = 200
ok = ok & w4[2]~pos(K1) = 0 & w4[2]~pos(K1~substr(22)) = 0 & w4[2]~pos('My &lt;b&gt;program') > 0 & w4[2]~pos('ends 2027-01-22') > 0 & w4[2]~pos('not used yet') > 0
call report 'PK01', ok, w0[1] w1[1] w2[1] w3[1] w4[1] K1~length w4[2]~left(700)
pub = K1~substr(5, 16); secret = K1~substr(22)
r = call2('GET', '/api/decide/echo', K1)
disk = allBytes(cfg~ROOT); logs = logText(cfg)
s = .RexxSqlSqliteSession~open(cfg~ROOT'/programs.sqlite'); h = s~execute('SELECT hash FROM program_key')~rows[1]['HASH']; s~close
ok = r[1] = 200 & disk~pos(secret) = 0 & logs~pos(secret) = 0 & logs~pos(pub) > 0 & h == .SHA256~new(K1)~digest~lower & secret~length = 48 & svc~programsPage(sid)~value~string~pos(secret) = 0
call report 'PK02', ok, r[1] disk~pos(secret) logs~pos(secret) secret~length

/* ---- PK03 ---- */
res = ''
do t over .array~of('name=&plugin=ruler&days=5', 'name='copies('n', 61)'&plugin=ruler&days=5', 'name=a%0ab&plugin=ruler&days=5', 'name=a&plugin=nobody&days=5', 'name=a&plugin=&days=5', 'name=a&plugin=ruler&days=0', 'name=a&plugin=ruler&days=366', 'name=a&plugin=ruler&days=1.5', 'name=a&plugin=ruler&days=x', 'name=a&plugin=ruler&days=', 'name=a&plugin=ruler')
  r = web('POST', '/programs', c1, 'action=make&'t)
  if r[1] \= 400 | r[2]~pos('<pre>') > 0 | r[2]~pos('Nothing was changed') = 0 then res = res '['t~left(40)':' r[1]']'
end
r = web('POST', '/programs', c1, 'action=dance'); if r[1] \= 400 then res = res '[action]'
do i = 1 to 20; m = svc~makeProgramKey('k'i, 'second', '1', sid2); if \m~ok then res = res '['i m~code']'; end
m = svc~makeProgramKey('k21', 'second', '1', sid2)
n1 = svc~programsPage(sid)~value['keys']~items; n2 = svc~programsPage(sid2)~value['keys']~items
call report 'PK03', res == '' & \m~ok & m~detail~pos('20 live keys') > 0 & n1 = 1 & n2 = 20, res m~code n1 n2

/* ---- PK04 ---- */
K2 = make(sid, 'second one', 'second', 10)
w = web('GET', '/programs', c1)
a = web('POST', '/programs', c2, 'action=end&id='K2~substr(5, 16))              /* ann cannot end tom's */
b = call2('GET', '/api/second/x', K2)
c = web('POST', '/programs', c1, 'action=end&id='K2~substr(5, 16))
d = call2('GET', '/api/second/x', K2)
ok = w[2]~pos('second one') > 0 & w[2]~pos('last used 2026-12-23T14:00:00Z') > 0 & w[2]~pos('k20') = 0 & a[1] = 400 & b[1] = 200 & c[1] = 303 & d[1] = 401 & web('GET', '/programs', c1)[2]~pos('second one') = 0
call report 'PK04', ok, a[1] b[1] c[1] d[1] w[2]~pos('last used')

/* ---- PK05 ---- */
a = svc~mcpToolCall('programs.create', jd('name', 'x', 'plugin', 'ruler', 'days', '5'), hdr(at)); b = svc~mcpToolCall('programs.revoke', jd('id', pub), hdr(at))
g = svc~authority~gateway~web('PROGRAMS.CREATE', jd('name', 'x', 'plugin', 'ruler', 'days', '5'), sid, '')
g2 = svc~authority~gateway~web('PROGRAMS.REVOKE', jd('id', pub), sid, '')
call report 'PK05', errCode(a) == 'NEEDS_WEB' & errCode(b) == 'NEEDS_WEB' & \g~ok & \g2~ok & svc~programsPage(sid)~value['keys']~items = 1, errCode(a) errCode(b) g~code g2~code

/* ---- PK06 ---- */
K3 = make(sid, 'for second', 'second', 10)
ran = .context~package~findClass('CMPLUGINSURFACE')
r1 = call2('GET', '/api/decide/echo', K3); r2 = call2('GET', '/api/second/x', K3); r3 = call2('GET', '/api/decide/echo', at)
r4 = web('GET', '/api/decide/echo', c1)
m1 = svc~mcpToolCall('ruler.say', .directory~new, hdr(K1)); m2 = svc~mcpToolCall('slot.search', jd('text', 'x'), hdr(K1))
r5 = web('GET', '/usage', 'cm_session='K1); x5 = svc~authority~gateway~web('KEYS.LIST', .directory~new, K1)
ok = r1[1] = 403 & r2[1] = 200 & r3[1] = 401 & r4[1] = 401 & m1~hasIndex('KIND') & m2~hasIndex('KIND') & r5[1] = 401 & \x5~ok
call report 'PK06', ok, r1[1] r2[1] r3[1] r4[1] m1~hasIndex('KIND') r5[1] x5~code

/* ---- PK07 ---- */
wrong = K1~left(68)translate(K1~right(1), '1032547698badcfe', '0123456789abcdef')
K4 = make(sid, 'short', 'ruler', 1)
keep = clock~fixed; clock~fixed = .DateTime~new(2026, 12, 24, 13, 59, 59); e0 = call2('GET', '/api/decide/echo', K4)
clock~fixed = .DateTime~new(2026, 12, 24, 14, 0, 0); e1 = call2('GET', '/api/decide/echo', K4); clock~fixed = keep
none = call2('GET', '/api/decide/echo', ''); bad = call2('GET', '/api/decide/echo', wrong); gone = call2('GET', '/api/decide/echo', K2); odd = call2('GET', '/api/decide/echo', 'cmk_x'); long = call2('GET', '/api/decide/echo', K1'0')
same = bare(none[2]) == bare(bad[2]) & bare(bad[2]) == bare(gone[2]) & bare(gone[2]) == bare(e1[2]) & bare(odd[2]) == bare(bad[2]) & none[2] \== ''
q1 = call2('GET', '/api/decide/echo?key='K1, ''); q2 = call2('GET', '/api/decide/'K1, K1); q3 = call2('GET', '/api/decide/echo?key='K1~changeStr('_', '%5F'), K1)
logs = logText(cfg)
ok = e0[1] = 200 & e1[1] = 401 & none[1] = 401 & bad[1] = 401 & gone[1] = 401 & odd[1] = 401 & long[1] = 401 & same & q1[1] = 400 & q2[1] = 400 & q3[1] = 400 & logs~pos(secret) = 0
call report 'PK07', ok, e0[1] e1[1] none[1] bad[1] gone[1] odd[1] long[1] same q1[1] q2[1] q3[1] none[2]

/* ---- PK09 ---- */
K5 = make(sid, 'busy', 'second', 10); K6 = make(sid, 'calm', 'second', 10)
clock~fixed = .DateTime~new(2026, 12, 23, 14, 10, 20)
n = 0
do i = 1 to 120; a = svc~apiCall(K5, 'GET', '/api/second/x', '', .directory~new, ''); if a['STATUS'] = 200 then n = n + 1; end
r1 = call2('GET', '/api/second/x', K5, '', '', 'i'); r2 = call2('GET', '/api/second/x', K6)
clock~fixed = .DateTime~new(2026, 12, 23, 14, 11, 0); r3 = call2('GET', '/api/second/x', K5); clock~fixed = keep
call report 'PK09', n = 120 & r1[1] = 429 & r1[3]~lower~pos('retry-after: 40') > 0 & r2[1] = 200 & r3[1] = 200, n r1[1] r2[1] r3[1] r1[3]

/* ---- DR01: manifests, as data ---- */
res = ''
good = .json~fromJson(fileBytes(here'tests/programs/fixtures/ruler/cornerman.plugin.json'))
m = manifest('ok', .nil, ''); if \m~ok | m~doors~items \= 2 | m~otherDoors~items \= 1 then res = res '[good' m~problem']'
if m~doors[1]['maxBytes'] \= 65536 | m~doors[2]['maxBytes'] \= 10 then res = res '[max]'
do t over .array~of('auth|OPEN', 'auth|', 'path|/api/decide', 'path|/api//', 'path|/other/decide/', 'path|/api/De/', 'path|/api/a/b/', 'path|/api/look/', 'method|TRACE', 'method|get', 'method|', 'handler|', 'handler|1x', 'maxBytes|65537', 'maxBytes|x', 'scope|ruler.none', 'scope|ruler.read', 'effect|MAYBE', 'name|', 'name|Bad', 'name|look', 'surprise|1')
  parse var t k '|' v
  m = manifest('bad', k, v)
  if m~ok | m~problem == '' then res = res '['t']'
end
do hn over .array~of('authorization', 'cookie', 'Decision', 'access-control-allow-origin', 'host', 'x y')
  m = manifest('bad', 'requestHeaders', .array~of(hn)); if m~ok then res = res '[req' hn']'
  m = manifest('bad', 'responseHeaders', .array~of(hn)); if m~ok then res = res '[resp' hn']'
end
m = manifest('bad', 'responseHeaders', .array~of('set-cookie')); if m~ok then res = res '[set-cookie]'
cfgB = node('n2', .array~of('ruler', 'second'), .nil, 'CLASH'); svcB = up(cfgB)
cfgC = node('n3', .array~of('ruler', 'second'), .nil, 'PUBLIC'); svcC = up(cfgC)
sb = svcB~plugins~reasonOf('second'); sc = svcC~plugins~reasonOf('second')
ok = res == '' & svcB~plugins~stateOf('second') == 'REFUSED' & sb~pos('already plugin ruler') > 0 & svcC~plugins~stateOf('second') == 'REFUSED' & sc~pos('not PROTECTED') > 0 & svcB~plugins~stateOf('ruler') == 'AVAILABLE'
ok = ok & logText(cfg)~pos('INDEXED /ruler/sync is recorded') > 0 & web('POST', '/ruler/sync', c1, 'a=b')[1] = 404
call report 'DR01', ok, res '|' sb '|' sc

/* ---- DR02 ---- */
body = '{"a":"h' || 'c3a9'x || '", "b" : 1 }'
r = call2('POST', '/api/decide/echo?a=%2F&b=%20x&a=2', K1, body, '-H "Decision-Stage: dev" -H "X-Three: no" -H "Cookie: cm_session=abc" -H "X-Two: 2"')
e = .json~fromJson(r[2])
ok = r[1] = 200 & e['verb']~string == 'POST' & e['path']~string == '/api/decide/echo' & e['query']~string == 'a=%2F&b=%20x&a=2' & e['body']~string == body & e['headers']~string == '[["decision-stage","dev"],["x-two","2"]]' & e['requestId']~string~left(1) == 'R'
ok = ok & r[2]~pos('cmk_') = 0 & r[2]~pos('cm_session') = 0 & e['count']~string = 5
r2 = call2('GET', '/api/decide/echo', K1); e2 = .json~fromJson(r2[2])
call report 'DR02', ok & e2['body']~string == '' & e2['count']~string = 5 & e2['headers']~string == '[]', r[1] r[2] r2[2]

/* ---- DR03 ---- */
reg = svc~plugins; kit = svc~authority~kit
direct = .CmPluginProbe~new~call(reg~surfaceClass('ruler')~new(kit~SEALER, kit~CAPABILITIES, .CmPluginBinding~new(reg, reg~available[1], acc)), 'DOORDECIDE')
t1 = svc~mcpToolCall('ruler.door_decide', .directory~new, hdr(at)); t2 = svc~mcpCall('PLUGIN.RULER.DOOR_DECIDE', .directory~new, hdr(at)); t3 = svc~mcpTools(hdr(at))['json']
ev = svc~authority~mcpDoor~auditEvents
seen = .false
do x over ev; if x['CLASS'] = 'RULERSURFACE' & x['METHOD'] = 'DOORDECIDE' & x['ALLOWED'] = 1 & x['DOMAIN'] = 'CORNERMAN.MCP' then seen = .true; end
ok = direct == '98.948' & errCode(t1) == 'NOT_FOUND' & \t2~ok & t2~code == 'UNKNOWN_OPERATION' & t3~pos('door_') = 0 & t3~pos('ruler.say') > 0 & seen & svc~authority~pluginLockVerified
call report 'DR03', ok, direct errCode(t1) t2~code seen

/* ---- DR04, DR05 ---- */
res = ''
do s over (200 201 202 302 303 307 400 403 404 405 406 409 410 412 415 422 429 500 501 502 503 504)~makeArray(' ')
  what = 'x'; if wordpos(s, '302 303 307') > 0 then what = 'goto'
  r = call2('GET', '/api/decide/make-'s'-'what, K6x(s), '', '', 'i')
  if r[1] \= s | (what == 'x' & r[2] \== '{"made":"'s'"}') then res = res '['s r[1]']'
  if what == 'goto' then if r[3]~pos('https://example.org/there?x=1') = 0 then res = res '['s 'location]'
end
r = call2('GET', '/api/decide/make-204-x', K6x(204)); if r[1] \= 204 | r[2] \== '' then res = res '[204' r[1]']'
do t over .array~of('100-x', '301-goto', '401-x', '200-type', '200-cookie', '200-split', '200-goto', '302-http', '302-x', '200-text', '200-none', 'abc-x', '-x')
  r = call2('GET', '/api/decide/make-'t, K6x(t), '', '', 'i')
  if r[1] \= 500 | r[2]~pos('made') > 0 | r[3]~lower~pos('set-cookie') > 0 | r[2]~pos('could not be used') = 0 then res = res '['t r[1]']'
end
p = call2('GET', '/api/decide/make-422-problem', K6x('p'), '', '', 'i'); rel = call2('GET', '/api/decide/make-200-release', K6x('r'), '', '', 'i')
ok = res == '' & p[1] = 422 & p[3]~lower~pos('application/problem+json') > 0 & rel[3]~lower~pos('decision-release: 7') > 0 & logText(cfg)~pos('api answer refused door ruler.door_decide: type not allowed') > 0
call report 'DR04', ok, res p[1] rel[3]
hd = rel[3]~lower; kp = call2('GET', '/api/decide/make-200-keep', K6x('k'), '', '', 'i')[3]~lower
ok = hd~countStr('nosniff') = 1 & hd~pos('cache-control: no-store') > 0 & hd~pos('x-content-type-options: nosniff') > 0 & hd~pos('set-cookie') = 0 & hd~pos('access-control') = 0 & kp~pos('cache-control: max-age=60') > 0 & kp~pos('no-store') = 0
call report 'DR05', ok, hd '|' kp

/* ---- DR06, DR07 ---- */
r1 = call2('GET', '/api/nothing/x', K1); r2 = call2('GET', '/api/nothing/x', ''); r3 = call2('DELETE', '/api/decide/x', K1, '', '', 'i'); r4 = call2('HEAD', '/api/look/x', K1, '', '', 'i'); r5 = call2('GET', '/api/', K1); r6 = call2('GET', '/api/decide', K1)
ok = r1[1] = 404 & r2[1] = 401 & r3[1] = 405 & r3[3]~lower~pos('allow: get, post') > 0 & r4[1] = 200 & r4[2] == '' & r5[1] = 404 & r6[1] = 404
call report 'DR06', ok, r1[1] r2[1] r3[1] r4[1] r5[1] r6[1] r3[3]
b1 = call2('POST', '/api/decide/echo', K1, copies('a', 65536)); b2 = call2('POST', '/api/decide/echo', K1, copies('a', 65537)); b3 = call2('POST', '/api/decide/echo', K1, 'a=b', '', '', 'application/x-www-form-urlencoded'); b4 = call2('POST', '/api/decide/echo', K1, '{"a":"' || 'ff'x || '"}'); b5 = call2('POST', '/api/decide/echo', K1, '{}', '', '', 'application/json; charset=utf-8'); b6 = call2('GET', '/api/look/x', K1, copies('a', 11))
call report 'DR07', b1[1] = 200 & b2[1] = 413 & b3[1] = 415 & b4[1] = 400 & b5[1] = 200 & b6[1] = 413, b1[1] b2[1] b3[1] b4[1] b5[1] b6[1]

/* ---- DR08 ---- */
r1 = call2('GET', '/api/decide/bad', K1); r2 = call2('GET', '/api/decide/missing', K1); r3 = call2('GET', '/api/decide/clash', K1); r4 = call2('GET', '/api/decide/crash', K1)
x = svc~pluginEntitle(acc~TENANT, 'ruler', .false); r5 = call2('GET', '/api/decide/x', K1); x = svc~pluginEntitle(acc~TENANT, 'ruler', .true)
x = svc~pluginSetState('ruler', 'DEGRADED', 'test'); r6 = call2('GET', '/api/decide/x', K1); x = svc~pluginSetState('ruler', 'AVAILABLE', '')
e1 = .json~fromJson(r1[2])
ok = r1[1] = 400 & r2[1] = 404 & r3[1] = 409 & r4[1] = 500 & r5[1] = 403 & r6[1] = 503 & e1['code']~string == 'INVALID_ARGUMENT' & e1['detail']~string == 'that will not do' & e1['requestId']~string \== '' & r4[2]~pos('SECRET') = 0
call report 'DR08', ok, r1[1] r2[1] r3[1] r4[1] r5[1] r6[1] r1[2]

/* ---- DR11, DR12: rate 0.1, allowance 1; ann has used nothing ---- */
x = svc~programsPage(sid2)~value['keys']; x = svc~endProgramKey(x[1]['id'], sid2)
A1 = make(sid2, 'counted', 'ruler', 10)
do p over .array~of('echo', 'bad', 'make-500-x', 'make-503-x', 'make-200-type'); r = call2('GET', '/api/decide/'p, A1); end
u0 = usage(svc, sid2)
r1 = call2('POST', '/api/decide/loan', A1, '{}'); r2 = call2('GET', '/api/decide/make-422-x', A1); u1 = usage(svc, sid2)
ok11 = u0['usedWlu'] == '0' & r1[1] = 200 & r2[1] = 422 & u1['usedWlu'] == '0.2' & u1['charges'][1]['kind'] == 'plugin.ruler.door_decide' & u1['charges'][1]['facts'] == 'RULER.DECISIONS=1'
i1 = idem('one', '/api/decide/loan', '{}'); i2 = idem('one', '/api/decide/loan', '{}'); u2 = usage(svc, sid2)
i3 = idem('one', '/api/decide/loan', '{"a":1}'); i4 = idem('one', '/api/decide/other', '{}'); u3 = usage(svc, sid2)
clock~fixed = .DateTime~new(2026, 12, 24, 14, 0, 0); i5 = idem('one', '/api/decide/loan', '{}'); u4 = usage(svc, sid2); clock~fixed = keep
i6 = call2('GET', '/api/decide/x', A1, '', '-H "Idempotency-Key: a b"'); i7 = call2('GET', '/api/decide/x', A1, '', '-H "Idempotency-Key: '||copies('k', 65)||'"')
ok = i1[1] = 200 & i2[1] = 200 & i2[2] == i1[2] & u2['usedWlu'] == '0.3' & u3['usedWlu'] == '0.5' & i5[1] = 200 & u4['usedWlu'] == '0.6' & i6[1] = 400 & i7[1] = 400
call report 'DR12', ok, i1[1] i2[1] u2['usedWlu'] u3['usedWlu'] u4['usedWlu'] i6[1] i7[1]
do 4; r = call2('GET', '/api/decide/x', A1); end
u5 = usage(svc, sid2); cls = svc~plugins~surfaceClass('ruler'); before = cls~ran; r = call2('GET', '/api/decide/x', A1); after = cls~ran; u6 = usage(svc, sid2)
ok = ok11 & u5['usedWlu'] == '1' & r[1] = 429 & r[2]~pos('"code":"ALLOWANCE_USED"') > 0 & before = after & u6['usedWlu'] == '1'
call report 'DR11', ok, u0['usedWlu'] r1[1] r2[1] u1['usedWlu'] u5['usedWlu'] r[1] before after r[2]

/* ---- DR13 ---- */
r = call2('POST', '/api/decide/PATHWORD?q=QUERYWORD', K1, '{"b":"BODYWORD"}')
logs = logText(cfg); parse value logs~substr(logs~lastPos('api call key')) with line '0a'x
ok = r[1] = 200 & line~pos('api call key' pub 'door ruler.door_decide status 200 ms') = 1
do w over .array~of('PATHWORD', 'QUERYWORD', 'BODYWORD', secret); if logs~pos(w) > 0 then ok = .false; end
call report 'DR13', ok, line logs~pos('PATHWORD') logs~pos('QUERYWORD') logs~pos('BODYWORD')

/* ---- DR14 ---- */
w = web('POST', '/programs', c1, 'action=make&name=curl&plugin=ruler&days=7'); parse value w[2] with '<pre>' K9 '</pre>'
r = call2('POST', '/api/decide/checkPermitted', K9, '{"parameters":{"age":44}}', '', 'i')
call report 'DR14', r[1] = 200 & r[2] == '{"endpoint":"checkPermitted","status":"DECIDED"}' & r[3]~lower~pos('content-type: application/json') > 0, r[1] r[2] r[3]

/* ---- PK08 ---- */
address system 'mkdir -p "'cfg~SNAPSHOTS'"'; zipFile = cfg~SNAPSHOTS'/s1.zip'; snap = svc~snapshot(zipFile)
hash1 = .SHA256~new(K1)~digest~lower; in0 = fileBytes(zipFile)~pos(hash1) > 0      /* the archive is stored, not packed */
before = count(cfg, acc~ACCOUNT)
x = svc~purgeTenant(acc); after = count(cfg, acc~ACCOUNT); ann = count(cfg, acc2~ACCOUNT)
g = call2('GET', '/api/decide/echo', K1)
zipText = fileBytes(zipFile); in1 = zipText~pos(hash1) > 0; annIn = zipText~pos(acc2~ACCOUNT) > 0
exp = fileBytes(here'CornermanService.cls'); parse var exp '::method exportTenant' ex '::method importTenant'
call report 'PK08', before > 0 & after = 0 & ann > 0 & g[1] = 401 & bare(g[2]) == bare(none[2]) & snap == 'OK' & in0 & \in1 & annIn & ex~pos('programs') = 0 & ex \== '', before after ann g[1] snap in0 in1 annIn ex~pos('programs')
x = li~stop

/* ---- DR09: a drained node, a spare from its start, and a node that another one replaced ---- */
sidB = signIn(svcB, mailer, 'bob@example.test'); KB = svcB~makeProgramKey('b', 'ruler', '5', sidB)~value['key']
sidC = signIn(svcC, mailer, 'cat@example.test'); KC = svcC~makeProgramKey('c', 'ruler', '5', sidC)~value['key']
a1 = api(svcB, KB, '/api/decide/echo'); a2 = api(svcC, KC, '/api/decide/echo')
x = svcB~drain; b1 = api(svcB, KB, '/api/decide/echo'); b2 = api(svcB, KB, '/api/look/x')
call putText cfgC~ROLEFILE, 'role=MAIN epoch=9 main=elsewhere'nl; c1s = api(svcC, KC, '/api/decide/echo'); c2s = api(svcC, KC, '/api/decide/echo')
cfgS = node('n5', .array~of('ruler', 'second')); call putText cfgS~ROLEFILE, 'role=SPARE epoch=1 main=elsewhere'nl
svcS = up(cfgS); d1 = api(svcS, KC, '/api/decide/echo')
ok = a1 = 200 & a2 = 200 & b1 = 503 & b2 = 503 & c1s = 503 & c2s = 503 & d1 = 503 & svcB~hasDoors & svcS~hasDoors
call report 'DR09', ok, a1 a2 b1 b2 c1s c2s d1 svcB~hasDoors svcS~hasDoors

/* ---- DR10: no door anywhere ---- */
li = .nil
cfgD = node('n4', .array~of('plain'), .nil); svcD = up(cfgD)
lc = cfgD~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc); x = li~start(svcD)
r1 = call2('GET', '/api/decide/x', K1); r2 = call2('GET', '/api/decide/x', ''); sidD = signIn(svcD, mailer, 'dee@example.test'); w = web('GET', '/programs', 'cm_session='sidD)
/* the policy digest (addendum 2): an empty list of doors changes nothing, a door does */
e1 = digestOf('d1', 'plain', 'LIST'); e2 = digestOf('d2', 'ruler', ''); e3 = digestOf('d3', 'ruler', 'NODOOR'); digests = ''
if e1 \== svcD~authority~policyDigest | e1~length \= 64 | e2 == e3 | e2~length \= 64 | e3~length \= 64 then digests = 'digests' e1~left(8) svcD~authority~policyDigest~left(8) e2~left(8) e3~left(8)
call report 'DR10', r1[1] = 404 & r2[1] = 404 & r1[2]~pos('Not found') > 0 & w[2]~pos('No plugin on this node has a door') > 0 & \svcD~hasDoors & digests == '', r1[1] r2[1] w[1] svcD~hasDoors digests
x = li~stop
/* ---- AL20, AP03, AP04 (addendum 3) ---- */
cfgU = node('n6', .array~of('ruler', 'plain'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-6', 'PLAN MONTHLY 1', 'RATE SOME.OTHER 1')); svcU = up(cfgU); lu = logText(cfgU)
cfgZ = node('n7', .array~of('ruler'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-7', 'PLAN MONTHLY 0', 'RATE RULER.DECISIONS 0', 'RATE OPINION.SENT 0')); svcZ = up(cfgZ); lz = logText(cfgZ)
sidU = signIn(svcU, mailer, 'una@example.test'); KU = svcU~makeProgramKey('u', 'ruler', '5', sidU)~value['key']
sidZ = signIn(svcZ, mailer, 'zed@example.test'); KZ = svcZ~makeProgramKey('z', 'ruler', '5', sidZ)~value['key']
g1 = api(svcU, KU, '/api/decide/x'); g2 = api(svcZ, KZ, '/api/decide/x'); lu2 = logText(cfgU)
ok = lu~countStr('fact RULER.DECISIONS has no rate in card test CARD-6') = 1 & lu~countStr('fact OPINION.SENT has no rate') = 1 & lu~countStr('fact PLAIN.SAYS has no rate') = 1 & lz~pos('has no rate') = 0 & lz~pos('wlu book') > 0
ok = ok & g1 = 200 & g2 = 200 & lu2~countStr('has no rate') = 3 & logText(cfg)~countStr('fact RULER.DECISIONS has no rate') = 0
call report 'AL20', ok, lu~countStr('has no rate') lz~pos('has no rate') g1 g2 lu2~countStr('has no rate')
f3 = work'half.txt'; call putText f3, 'whole'nl'hal'
y1 = .CmFs~appendLine(f3, 'next'); y2 = .CmFs~appendLine(f3, 'last'); f4 = work'new.txt'; y3 = .CmFs~appendLine(f4, 'a'); f5 = work'empty.txt'; call putText f5, ''; y4 = .CmFs~appendLine(f5, 'b')
f6 = work'one.txt'; call putText f6, 'x'; y5 = .CmFs~appendLine(f6, '')
ok = y1 & y2 & y3 & y4 & y5 & fileBytes(f3) == 'whole'nl'hal'nl'next'nl'last'nl & fileBytes(f4) == 'a'nl & fileBytes(f5) == 'b'nl & fileBytes(f6) == 'x'nl || nl
call report 'AP03', ok, y1 y2 y3 y4 y5 c2x(fileBytes(f3)) c2x(fileBytes(f6))
fr = work'turns/'; address system 'mkdir -p "'fr'"'; sh = .ShFresh~new(here'volatile.src')
x = sh~stamp(fr, .DateTime~new(2026, 12, 23, 10, 0, 0)); call putText fr'turns.log', fileBytes(fr'turns.log')'2026-12-23T11:3'
s1 = sh~stamp(fr, .DateTime~new(2026, 12, 23, 13, 0, 0)); s2 = sh~stamp(fr, .DateTime~new(2026, 12, 23, 15, 0, 0))
call putText fr'turns.log', '2026-12-'; s3 = sh~stamp(fr, .DateTime~new(2026, 12, 23, 16, 0, 0)); s4 = sh~stamp(fr, .DateTime~new(2026, 12, 23, 16, 5, 0))
call report 'AP04', s1~pos('3 hours after') > 0 & s2~pos('2 hours after') > 0 & s3~pos('first message') > 0 & s4~pos('5 minutes after') > 0, s1 s2 s3 s4

say 'VERSIONS' .ShCornerman~module_version .CmHttpDoor~module_version .CmPluginManifest~module_version .CmProgramKeys~module_version      /* PV13 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  exit 1

/* ------------------------------------------------------------------ */
node: procedure expose work holdDir here bridge
  /* a node with test plugins.  twist: CLASH gives "second" ruler's path; PUBLIC makes its handler unprotected */
  use arg name, plugs, lines = .nil, twist = ''
  c = config(name, 0)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/programs/fixtures/." "'here'tests/allowance/fixtures/plain" "'c~PLUGINS'/"'
  f = c~PLUGINS'/second/cornerman.plugin.json'; g = c~PLUGINS'/second/SecondSurface.cls'
  if twist == 'CLASH' then call putText f, fileBytes(f)~changeStr('/api/second/', '/api/decide/')
  if twist == 'PUBLIC' then do
    old = .SHA256~new(fileBytes(g))~digest~lower
    call putText g, fileBytes(g)~changeStr('::method doorOpen protected', '::method doorOpen')
    call putText f, fileBytes(f)~changeStr(old, .SHA256~new(fileBytes(g))~digest~lower)
  end
  if twist == 'LIST' | twist == 'NODOOR' then do d over plugs
    q = c~PLUGINS'/'d'/cornerman.plugin.json'
    m = .json~fromJson(fileBytes(q)); m['doors'] = .array~new
    call putText q, .json~toJson(m)
  end
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    pb~append('PLUGIN id='d 'version=0.1 manifest='.SHA256~new(fileBytes(c~PLUGINS'/'d'/cornerman.plugin.json'))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

up: procedure expose mailer clock
  use arg c
  return .ShCornerman~new(c, mailer, .ShRecordedTransport~new, clock)

digestOf: procedure expose work holdDir here bridge mailer clock
  /* the policy digest of a node with one plugin; LIST gives it an empty doors list, NODOOR takes its doors out */
  use arg name, id, how
  c = node(name, .array~of(id), .nil, how)
  s = up(c)
  if s~plugins~stateOf(id) \== 'AVAILABLE' then return 'plugin' s~plugins~reasonOf(id)
  return s~authority~policyDigest

manifest: procedure expose work here
  /* the ruler manifest with one field of its first door changed ("" removes it), read as data */
  use arg name, field, v
  m = .json~fromJson(fileBytes(here'tests/programs/fixtures/ruler/cornerman.plugin.json'))
  d = m['doors'][1]
  if field \== .nil then do
    if v~isA(.Array) then d[field] = v
    else if v == '' then x = d~remove(field)
    else d[field] = v
  end
  f = work'manifest.json'
  call putText f, .json~toJson(m)
  return .CmPluginManifest~new(f)

api: procedure
  /* the status of one call, asked of the service itself */
  use arg s, key, path
  return s~apiCall(key, 'GET', path, '', .directory~new, '')['STATUS']

make: procedure expose svc
  use arg s, name, plugin, days
  r = svc~makeProgramKey(name, plugin, days, s)
  if \r~ok then do; say '  make:' r~code r~detail; return ''; end
  return r~value['key']

K6x: procedure expose svc sid
  /* a fresh key for each try, so that neither the minute's count nor the allowance decides a test of answers */
  use arg what
  x = svc~setUsageCap('1000', sid)
  do k over svc~programsPage(sid)~value['keys']; if k['name'] == 'try' then x = svc~endProgramKey(k['id'], sid); end
  return svc~makeProgramKey('try', 'ruler', '1', sid)~value['key']

idem: procedure expose work li site webN A1
  use arg ik, path, body
  return call2('POST', path, A1, body, '-H "Idempotency-Key: 'ik'"')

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

bare: procedure
  /* an error body without its request id */
  use arg t
  parse var t a '"requestId":"' . '"' b
  return a || b

count: procedure
  use arg c, account
  s = .RexxSqlSqliteSession~open(c~ROOT'/programs.sqlite')
  n = s~executeBound('SELECT id FROM program_key WHERE account = ?', .array~of(.array~of('TEXT', account)))~rowCount
  s~close
  return n

allBytes: procedure
  use arg dir
  t = ''
  call SysFileTree dir'/*', 'f.', 'FSO'
  do i = 1 to f.0; t = t || fileBytes(f.i); end
  return t

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end
  return d

usage: procedure
  use arg s, sid
  return s~usagePage(sid)~value

num: procedure
  use arg howMany
  d = .directory~new; d['n'] = .JsonString~new(howMany); return d
num2: procedure
  use arg argName, v
  d = .directory~new; d[argName] = .JsonString~new(v); return d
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

tool: procedure expose work li site webN
  /* a tools/call over TLS (protocol 2025-11-25); answers the body, with the tool's own JSON text unescaped */
  use arg name, argJson, at
  webN = webN + 1
  o = work'web'webN
  call putText o'.f', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'name'","arguments":'argJson'}}'
  cmd = 'curl --noproxy "*" -s -m 20 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-11-25" -H "Authorization: Bearer 'at'"'
  r = run1(cmd site'/mcp', o)
  return r[2]~changeStr('\"', '"')

esc: procedure
  use arg text
  return text~changeStr('&', '&amp;')~changeStr('<', '&lt;')~changeStr('>', '&gt;')~changeStr('"', '&quot;')~changeStr("'", '&#39;')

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
