/* unit_allowance.rex -- dev33: the usage allowance in WLU, and appending to a file, against the sealed
 * expectations AL01-AL19, AP01, AP02 (tests/allowance/expected.txt, REQ-00014269).  PV12 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/with_crypto.rex tests/unit_allowance.rex WORKDIR HOLDPKG BRIDGE
 * The egress is scripted (ScriptedEgress below), so that each kind of failure can be made.  Every rate is a test value.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil; webN = 0
t2 = holdDir'tests/test2_haiku/'
fx = fileBytes(here'tests/opinion/fixtures/xai_responses.json')
KEY = 'xai-ALLOWTEST-0123456789-NOT-REAL'
ask = 'Does S add anything beyond the verdict of A?'
site = 'https://cornerman.rasenfalcon.com'
nl = '0a'x
CARD1 = .array~of('CORNERMAN-WLU-BOOK 1', '# test rates', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 1', 'RATE OPINION.SENT 0.2', 'RATE CALC.STEPS 0.5 PER 1000', 'RATE calc.runs 0.01', 'RATE PROV.LOOKUPS 0.02', 'RATE PLAIN.SAYS 0')
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'

/* ---- AL01: the book ---- */
sec = work'b1'; address system 'mkdir -p "'sec'"'
hex = .ShKeyVault~writeMasterFile(sec'/zone.key')
b = book1(CARD1)
ok = b~ok & b~cardId == 'cornerman-usage' & b~cardVersion == 'TEST-1' & b~monthlyMicro = 1000000 & b~digest~length = 64
ok = ok & b~rated~items = 4 & \b~rated~hasIndex('PLAIN.SAYS') & b~rated~hasIndex('CALC.RUNS')
res = ''
do t over .array~of('CARD x', 'CARD a b c', 'PLAN MONTHLY 5', 'PLAN YEARLY 5', 'RATE CALC.STEPS 1', 'RATE A.B', 'RATE A.B -1', 'RATE A.B 1.2345678', 'RATE A.B 1e3', 'RATE A.B 1 PER 0', 'RATE A.B 1 PER x', 'RATE A.B 1 EACH 3', 'RATE A$B 1', 'PRICE 3')
  c = CARD1~section(1)
  if t~word(1) == 'PLAN' & t~word(2) == 'YEARLY' then c~delete(4)
  if t~word(1) == 'CARD' & t~words = 2 then c~delete(3)
  c~append(t)
  x = book1(c)
  if x~ok | x~problem == '' then res = res '['t']'
end
c = CARD1~section(1); c~delete(3); x = book1(c); if x~ok | x~problem~pos('CARD') = 0 then res = res '[no card]'
c = CARD1~section(1); c~delete(4); x = book1(c); if x~ok | x~problem~pos('PLAN') = 0 then res = res '[no plan]'
call putText sec'/wlu.book', .CmWluBook~signText(CARD1, hex)~changeStr('MONTHLY 1', 'MONTHLY 9')
x = .CmWluBook~new(sec'/wlu.book', sec'/zone.key'); if x~ok | x~problem~pos('MAC') = 0 then res = res '[mac]'
call report 'AL01', ok & res == '', ok b~problem res

/* ---- AL02: the operator's tool, as a process ---- */
cfg2 = config('n2', 0); hexOf2 = linein(cfg2~SECRETS'/zone.key')
call putText work'd1', CARD1~makeString('L', nl) || nl
call putText work'd2', CARD1~makeString('L', nl)~changeStr('MONTHLY 1', 'MONTHLY 2') || nl
call putText work'd3', CARD1~makeString('L', nl) || nl'PRICE 1' || nl
p0 = command('book check wlu', cfg2); p1 = command('book sign wlu' work'd1', cfg2); p2 = command('book check wlu', cfg2)
sha1 = .SHA256~new(fileBytes(cfg2~SECRETS'/wlu.book'))~digest
p3 = command('book sign wlu' work'd3', cfg2); same = sha1 == .SHA256~new(fileBytes(cfg2~SECRETS'/wlu.book'))~digest
p4 = command('book sign wlu' work'd2', cfg2)
call SysFileTree cfg2~SECRETS'/wlu.book.prev.*', 'pv.', 'FO'
ok = p0[1] = 1 & p0[2]~pos('NO_BOOK') > 0 & p1[1] = 0 & p2[1] = 0 & p2[2]~pos('monthly 1 WLU') > 0 & p3[1] = 1 & same & p4[1] = 0 & pv.0 = 1
ok = ok & p4[2]~pos('KEPT') > 0 & (p1[2] p2[2] p3[2] p4[2])~pos(hexOf2) = 0
call report 'AL02', ok, p0[1] p1[1] p2[1] p3[1] same p4[1] pv.0 '|' p1[2]~right(200) '|' p3[2]~right(160)

/* ---- the nodes: counted, not counted, unsound ---- */
eg = .ScriptedEgress~new(fx)
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)
mailer = .ShRecordedMailer~new
cfg = node('n1', CARD1); svc = up(cfg)
n0 = node('n0', .nil); svc0 = up(n0)
nx = node('nx', 'bad'); svcX = up(nx)

/* ---- AL03 ---- */
sid0 = person(svc0, 'zoe@example.test'); at0 = bearerOf(svc0, sid0)
p = prep(svc0, sid0); s = sendIt(svc0, sid0, p, 'OK')
r = svc0~mcpToolCall('calc.work', num(1000), hdr(at0))
call SysFileTree n0~ROOT'/usage.sqlite', 'uf.', 'FSO'
ok = p~ok & \p~value~hasIndex('wlu') & s['status'] == 'SENT' & \isErr(r) & uf.0 = 0 & svc0~usagePage(sid0)~value['counted'] == 'no'
call report 'AL03', ok, p~code s['status'] isErr(r) uf.0

/* ---- AL04 ---- */
sidX = person(svcX, 'xen@example.test'); atX = bearerOf(svcX, sidX)
p = prep(svcX, sidX)
r = svcX~mcpToolCall('calc.work', num(1000), hdr(atX))
h = svcX~mcpToolCall('slot.search', num2('text', 'basket'), hdr(atX))
f1 = selfLines(nx); f2 = selfLines(cfg); f3 = selfLines(n0)
ok = \p~ok & p~code == 'ALLOWANCE_UNAVAILABLE' & errCode(r) == 'ALLOWANCE_UNAVAILABLE' & \isErr(h)
ok = ok & f1~pos('selftest FAIL book wlu') > 0 & f2~pos('selftest PASS book wlu') > 0 & f3~pos('book wlu') = 0
call report 'AL04', ok, p~code errCode(r) isErr(h) f1~pos('FAIL book wlu') f2~pos('PASS book wlu') f3~pos('book wlu')

/* ---- the counted node ---- */
sid = person(svc, 'tom@example.test'); at = bearerOf(svc, sid); tenant = svc~signin~resolve(sid)~TENANT
sid2 = person(svc, 'ann@example.test'); at2 = bearerOf(svc, sid2); tenant2 = svc~signin~resolve(sid2)~TENANT

/* ---- AL05, AL06 ---- */
p = prep(svc, sid); u5 = usage(svc, sid)
call report 'AL05', p~ok & p~value['wlu'] == '0.2' & u5['usedWlu'] == '0' & u5['charges']~items = 0, p~code p~value['wlu'] u5['usedWlu']
q = p~value['quoteId']
x = svc~confirmOpinion(q, sid)
eg~next = 'OK'
eg~watch(svc~broker~allowance, tenant, 'opinion:'q)
r = opSend(svc, sid, q); during = usage(svc, sid)
x = svc~outsideTick; st = opStatus(svc, sid, q); after = usage(svc, sid)
ok = r~code == 'DISPATCHED' & eg~heldAtSend == 1 & during['charges'][1]['state'] == 'HELD' & during['usedWlu'] == '0.2'
ok = ok & st['status'] == 'SENT' & after['charges'][1]['state'] == 'SETTLED' & after['usedWlu'] == '0.2' & after['charges'][1]['facts'] == 'OPINION.SENT=1' & after['charges']~items = 1
call report 'AL06', ok, r~code eg~heldAtSend during['usedWlu'] st['status'] after['usedWlu']

/* ---- AL08: once ---- */
r2 = opSend(svc, sid, q); x = svc~broker~allowance~settle(tenant, 'opinion:'q); y = svc~broker~allowance~hold(tenant, 'opinion:'q, 'k', .array~of(.array~of('OPINION.SENT', 1)))
one = usage(svc, sid)
p = prep(svc, sid); q2 = p~value['quoteId']; x = svc~confirmOpinion(q2, sid); eg~next = 'OK'
r = opSend(svc, sid, q2)
svcB = up(cfg)                       /* the node starts again while the call runs */
mid = usage(svcB, sid)
x = svcB~outsideTick; stB = opStatus(svcB, sid, q2); two = usage(svcB, sid)
ok = r2~code == 'ALREADY_SENT' & one['usedWlu'] == '0.2' & one['charges']~items = 1 & mid['usedWlu'] == '0.4' & stB['status'] == 'SENT' & two['usedWlu'] == '0.4' & two['charges']~items = 2
call report 'AL08', ok, r2~code one['usedWlu'] mid['usedWlu'] stB['status'] two['usedWlu'] two['charges']~items
svc = svcB

/* ---- AL07 ---- */
res = ''
do k over .array~of('NOT_SENT FAILED', 'REFUSED FAILED', 'UNCERTAIN UNCERTAIN', 'LOST UNCERTAIN')
  p = prep(svc, sid); s = sendIt(svc, sid, p, k~word(1))
  u = usage(svc, sid)
  if s['status'] \== k~word(2) | u['usedWlu'] \== '0.4' | u['charges']~items \= 2 then res = res '['k':' s['status'] u['usedWlu']']'
end
p = prep(svc, sid); q7 = p~value['quoteId']; x = svc~confirmOpinion(q7, sid)
eg~full = .true; r = opSend(svc, sid, q7); eg~full = .false; u = usage(svc, sid)
if r~code \== 'BUSY' | u['charges']~items \= 2 then res = res '[busy' r~code u['charges']~items']'
svc~vault~store(tenant, 'xai', KEY, '1.00', '0.000001'); r = opSend(svc, sid, q7); u = usage(svc, sid)
if r~code \== 'OVER_CAP' | u['charges']~items \= 2 then res = res '[cap' r~code u['charges']~items']'
x = svc~vault~remove(tenant, 'xai'); r = opSend(svc, sid, q7); u = usage(svc, sid)
if r~code \== 'NO_KEY' | u['charges']~items \= 2 then res = res '[key' r~code u['charges']~items']'
svc~vault~store(tenant, 'xai', KEY, '1.00', '500.00')
call report 'AL07', res == '', res

/* ---- AL09, AL10, AL11 on the second person ---- */
r = svc~mcpToolCall('calc.work', num(100), hdr(at2)); u9 = usage(svc, sid2)
names = ''
s9 = .CmPluginContext~methods(.CmPluginContext)
do while s9~available; names = names s9~index; s9~next; end
bad = ''
do w over .array~of('ALLOWANCE', 'RATE', 'CARD', 'PRICE', 'BALANCE', 'WLU', 'BOOK', 'REGISTRY'); if names~pos(w) > 0 then bad = bad w; end
ok = \isErr(r) & u9['usedWlu'] == '0.06' & u9['charges'][1]['facts'] == 'CALC.RUNS=1 CALC.STEPS=100 CALC.UNRATED=7' & u9['charges'][1]['kind'] == 'plugin.calc.work' & bad == '' & flatOf(r)~pos('0.06') = 0
call report 'AL09', ok, isErr(r) u9['usedWlu'] u9['charges'][1]['facts'] u9['charges'][1]['kind'] bad
f = svc~mcpToolCall('calc.fail', .directory~new, hdr(at2)); uf = usage(svc, sid2)
g = svc~mcpToolCall('calc.both', .directory~new, hdr(at2)); ug = usage(svc, sid2)
h = svc~mcpToolCall('calc.work', num(0), hdr(at2))
logs = logText(cfg)
ok = isErr(f) & uf['usedWlu'] == '0.06' & \isErr(g) & ug['usedWlu'] == '0.6' & ug['charges']~items = 2 & ug['charges'][1]['facts'] == 'CALC.STEPS=1000 PROV.LOOKUPS=2' & flatOf(g)~pos('"after":"a0"') > 0
starts = logs~countStr('wlu book ')
ok = ok & starts = 2 & logs~countStr('fact CALC.UNRATED has no rate') = starts      /* once for each start (dev34, AL20), and not again when a call reports it */
call report 'AL10', ok, isErr(f) uf['usedWlu'] ug['usedWlu'] ug['charges'][1]['facts'] flatOf(g) logs~countStr('fact CALC.UNRATED has no rate')
b11 = usage(svc, sid2)
r = svc~mcpToolCall('calc.odd', .directory~new, hdr(at2)); a11 = usage(svc, sid2)
call report 'AL11', flatOf(r)~pos('a00000') > 0 & a11['usedWlu'] == b11['usedWlu'], flatOf(r) b11['usedWlu'] a11['usedWlu']

/* ---- AL13, AL14: tom has 0.4 of 1 used ---- */
r = svc~mcpToolCall('calc.work', num(1000), hdr(at)); u = usage(svc, sid)     /* 0.51: 0.91 */
p13 = prep(svc, sid)                                                          /* 0.2 does not fit */
r14 = svc~mcpToolCall('calc.work', num(4000), hdr(at)); u14 = usage(svc, sid) /* 2.01: 2.92, finished in full */
call report 'AL14', u['usedWlu'] == '0.91' & \isErr(r14) & u14['usedWlu'] == '2.92' & u14['leftWlu'] == '0', u['usedWlu'] isErr(r14) u14['usedWlu']
r13 = svc~mcpToolCall('calc.work', num(1), hdr(at)); d13 = flatOf(r13)
s13 = svc~mcpToolCall('slot.search', num2('text', 'basket'), hdr(at)); t13 = svc~mcpToolCall('plain.say', .directory~new, hdr(at))
/* a quote confirmed while there was room, sent when there is none */
x = svc~setUsageCap('5', sid); px = prep(svc, sid); x = svc~confirmOpinion(px~value['quoteId'], sid); x = svc~setUsageCap('0', sid)
n = eg~sent; sx = opSend(svc, sid, px~value['quoteId']); e13 = usage(svc, sid)
ok = \p13~ok & p13~code == 'ALLOWANCE_USED' & errCode(r13) == 'ALLOWANCE_USED' & \isErr(s13) & \isErr(t13) & sx~code == 'ALLOWANCE_USED' & eg~sent = n & e13['usedWlu'] == '2.92'
do w over .array~of('allowance of 1 WLU', '2027-01-01', site'/usage', 'nothing was charged'); if d13~pos(w) = 0 | p13~detail~pos(w) = 0 then ok = .false; end
call report 'AL13', ok, p13~code errCode(r13) isErr(s13) isErr(t13) sx~code eg~sent n e13['usedWlu'] d13

/* ---- AL15: 1 + 2.5 = 3.5; used 2.92 ---- */
z = usage(svc, sid2)['extraWlu']
x = svc~setUsageCap('2.5', sid); a = prep(svc, sid); r1 = svc~mcpToolCall('calc.work', num(1500), hdr(at)); r2 = svc~mcpToolCall('calc.work', num(1), hdr(at)); u15 = usage(svc, sid)
res = ''
do t over .array~of('', '-1', 'x', '1e3', '1000001', '1.1234567', '.'); y = svc~setUsageCap(t, sid); if y~ok then res = res '['t']'; end
ok = z == '0' & x~ok & a~ok & \isErr(r1) & errCode(r2) == 'ALLOWANCE_USED' & flatOf(r2)~pos('limit of 2.5 WLU') > 0 & u15['usedWlu'] == '3.68' & u15['extraWlu'] == '2.5' & res == '' & usage(svc, sid)['extraWlu'] == '2.5'
call report 'AL15', ok, z x~code a~code isErr(r1) errCode(r2) u15['usedWlu'] res

/* ---- AL12: a new month; a held charge counts ---- */
clock~fixed = .DateTime~new(2026, 12, 31, 23, 59, 59); l12 = usage(svc, sid)['usedWlu']
clock~fixed = .DateTime~new(2027, 1, 1, 0, 0, 0); n12 = usage(svc, sid); x = svc~setUsageCap('0', sid)
do i = 1 to 5; p = prep(svc, sid); if p~ok then do; x = svc~confirmOpinion(p~value['quoteId'], sid); eg~next = 'HANG'; x = opSend(svc, sid, p~value['quoteId']); end; end
f12 = usage(svc, sid); p6 = prep(svc, sid)
ok = l12 == '3.68' & n12['usedWlu'] == '0' & n12['month'] == '2027-01' & n12['startsAgain'] == '2027-02-01' & n12['charges']~items = 0 & f12['usedWlu'] == '1' & f12['charges'][1]['state'] == 'HELD' & p6~code == 'ALLOWANCE_USED'
call report 'AL12', ok, l12 n12['usedWlu'] n12['month'] f12['usedWlu'] f12['charges']~items p6~code

/* ---- AL18: a new card ---- */
clock~fixed = .DateTime~new(2026, 12, 23, 14, 30, 0)
card2 = CARD1~section(1); card2[3] = 'CARD cornerman-usage TEST-2'; card2[7] = 'RATE CALC.RUNS 0.3'
before = usage(svc, sid2)
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(card2, linein(cfg~SECRETS'/zone.key'))
svc = up(cfg)
r = svc~mcpToolCall('calc.work', num(0), hdr(at2)); u18 = usage(svc, sid2)
s = .RexxSqlSqliteSession~open(cfg~ROOT'/tenants/'tenant2'/usage.sqlite'); rows = s~execute('SELECT card, card_version, facts, request, micro FROM wlu_use ORDER BY rowid')~rows; s~close
ok = before['usedWlu'] == '0.61' & u18['usedWlu'] == '0.91' & rows[1]['CARD_VERSION'] == 'TEST-1' & rows[1]['MICRO'] = 60000 & rows[rows~items]['CARD_VERSION'] == 'TEST-2' & rows[1]['CARD'] == 'cornerman-usage' & rows[1]['REQUEST']~left(1) == 'R' & u18['card'] == 'cornerman-usage TEST-2'
call report 'AL18', ok, before['usedWlu'] u18['usedWlu'] rows[1]['CARD_VERSION'] rows[rows~items]['CARD_VERSION'] rows[1]['REQUEST'] flatOf(r)

/* ---- AL16, AL17: the page, over TLS ---- */
lc = cfg~copy
lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc)
up16 = li~start(svc)
c1 = 'cm_session='sid; c2 = 'cm_session='sid2
w1 = web('GET', '/usage', ''); w2 = web('GET', '/usage', c2)
w3 = web('POST', '/usage', c2, 'extra=3', 'https://evil.example')
w3b = web('POST', '/usage', '', 'extra=3')
w4 = web('POST', '/usage', c2, 'extra=lots')
mid = usage(svc, sid2)['extraWlu']
w5 = web('POST', '/usage', c2, 'extra=3'); w6 = web('GET', '/usage', c2)
cap = svc~mcpToolCall('usage.cap', num2('extraWlu', '9'), hdr(at2))
noTicket = svc~authority~gateway~web('USAGE.CAP', num2('extraWlu', '9'), sid2, '')
ok = up16 & w1[1] = 401 & w2[1] = 200 & w3[1] = 403 & w3b[1] = 401 & w4[1] = 400 & mid == '0' & w5[1] = 303 & w5[3] == '/usage' & usage(svc, sid2)['extraWlu'] == '3' & errCode(cap) == 'NEEDS_WEB' & \noTicket~ok
do t over .array~of('allowance 1 WLU', 'used 0.91', 'left 0.09', 'TEST-2', 'CALC.STEPS=1000 PROV.LOOKUPS=2', '2027-01-01'); if w2[2]~pos(t) = 0 then ok = .false; end
if w6[2]~pos('Your limit: 3 WLU') = 0 then ok = .false
call report 'AL16', ok, up16 w1[1] w2[1] w3[1] w3b[1] w4[1] mid w5[1] errCode(cap) noTicket~code w2[2]~left(900)
t17 = web('GET', '/usage', c1)
ok = t17[2]~pos('used 3.68') > 0 & w2[2]~pos('3.68') = 0 & usage(svc, sid)['extraWlu'] == '0'
ok = ok & usage(svc, sid)['charges']~items \= usage(svc, sid2)['charges']~items
call report 'AL17', ok, t17[1] usage(svc, sid)['extraWlu']
x = li~stop

/* ---- AL19 ---- */
logs = logText(cfg)
ok = logs~pos('allowance charged tenant' tenant '0.2 WLU facts OPINION.SENT=1') > 0 & logs~pos('allowance charged tenant' tenant2) > 0 & logs~pos('CALC.STEPS=100') > 0
ok = ok & logs~pos(ask) = 0 & logs~pos(KEY) = 0 & logs~pos('premise is not established') = 0
call report 'AL19', ok, logs~pos('allowance charged') 

/* ---- AP01, AP02 ---- */
res = ''
call SysFileTree here'*.cls', 'c.', 'FO'
do i = 1 to c.0
  t = fileBytes(c.i)~lower
  if t~pos('write append') > 0 | t~pos('append write') > 0 then res = res filespec('name', c.i)
end
use3 = 0
do f over .array~of('CornermanFresh.cls', 'CornermanMailSubmit.cls', 'CornermanPlugins.cls'); use3 = use3 + (fileBytes(here || f)~pos('.CmFs~appendLine(') > 0); end
call report 'AP01', res == '' & use3 = 3 & c.0 > 20, res use3 c.0
a = work'app.txt'
x1 = .CmFs~appendLine(a, 'one'); x2 = .CmFs~appendLine(a, ''); x3 = .CmFs~appendLine(a, 'three' || 'e29c93'x)
call putText work'app.rex', 'parse arg f; do i = 1 to 50; x = .CmFs~appendLine(f, "p" i); end; exit 0' || nl'::requires "CornermanFs.cls"' || nl
address system 'rexx "'work'app.rex" "'a'"'
x4 = .CmFs~appendLine(a, 'last')
want = 'one'nl || nl'three' || 'e29c93'x || nl
do i = 1 to 50; want = want'p' i || nl; end
want = want'last'nl
no = .CmFs~appendLine(work'no/such/folder/f', 'x')
no = no | .CmFs~appendLine('/dev/full', 'x')          /* a full disk */
fr = work'turns/'; address system 'mkdir -p "'fr'"'
sh = .ShFresh~new(here'volatile.src')
s1 = sh~stamp(fr, .DateTime~new(2026, 12, 23, 10, 0, 0)); s2 = sh~stamp(fr, .DateTime~new(2026, 12, 23, 13, 0, 0))
t2l = fileBytes(fr'turns.log')
jf = cfg~ROOT'/plugins_data/'tenant2'/_journal.log'
prev = copies('0', 64); chain = .true; jn = 0
do l over fileBytes(jf)~makeArray(nl)
  parse var l h rest
  if .SHA256~new(prev || nl || rest)~digest~lower \== h then chain = .false
  prev = h; jn = jn + 1
end
ok = x1 & x2 & x3 & x4 & fileBytes(a) == want & \no & t2l~countStr(nl) = 2 & s2~pos('3 hours after') > 0 & chain & jn > 8
call report 'AP02', ok, x1 x2 x3 x4 fileBytes(a) == want no t2l~countStr(nl) s2 chain jn
say 'VERSIONS' .ShCornerman~module_version .ShServiceBroker~module_version .ShServiceBroker~module_lastChanged .CmHttpDoor~module_version .CmHttpDoor~module_lastChanged .CmAllowance~module_version      /* PV12 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  exit 1

/* ------------------------------------------------------------------ */
book1: procedure expose sec hex
  use arg lines
  call putText sec'/wlu.book', .CmWluBook~signText(lines, hex)
  return .CmWluBook~new(sec'/wlu.book', sec'/zone.key')

node: procedure expose work holdDir here bridge
  /* a node with the three test plugins; lines: a wlu.book's, .nil for none, 'bad' for one whose MAC fails */
  use arg name, lines
  c = config(name, 0)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/allowance/fixtures/." "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over .array~of('calc', 'prov', 'plain')
    pb~append('PLUGIN id='d 'version=0.1 manifest='.SHA256~new(fileBytes(c~PLUGINS'/'d'/cornerman.plugin.json'))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines == 'bad' then call putText c~SECRETS'/wlu.book', 'CORNERMAN-WLU-BOOK 1' || '0a'x || 'CARD a b' || '0a'x || 'PLAN MONTHLY 1' || '0a'x || 'MAC' copies('0', 128) || '0a'x
  else if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  c~OUTSIDE = 'LIVE'
  return c

up: procedure expose mailer clock eg
  use arg c
  s = .ShCornerman~new(c, mailer, .ShRecordedTransport~new, clock)
  s~outside(eg)
  if s~pluginList~items \= 3 then say '  plugins:' s~pluginList~items
  return s

person: procedure expose mailer KEY t2 svc
  use arg s, who
  id = signIn(s, mailer, who)
  s~vault~store(s~signin~resolve(id)~TENANT, 'xai', KEY, '1.00', '500.00')
  keep = svc; svc = s; call stuck id; svc = keep
  return id

bearerOf: procedure expose site
  use arg svc, s
  return bearer(s)

prep: procedure expose ask
  use arg s, sid
  return s~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), sid)
opSend: procedure
  use arg s, sid, q
  return s~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q), sid)
opStatus: procedure
  use arg s, sid, q
  return s~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q), sid)~value
sendIt: procedure expose eg
  /* confirm and send a quote whose call ends as HOW; answers the last status */
  use arg s, sid, p, how
  q = p~value['quoteId']
  x = s~confirmOpinion(q, sid)
  eg~next = how
  r = opSend(s, sid, q)
  if \r~ok then say '  send:' r~code r~detail
  x = s~outsideTick
  return opStatus(s, sid, q)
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
selfLines: procedure
  use arg c
  t = .CmSelfTest~new(c, .ShCornerman~VERSION, .false)
  x = t~run
  return t~out~makeString('L', '0a'x)
command: procedure expose work here
  use arg words, cc
  f = work'cmd.conf'
  call SysFileDelete f
  do ck over cc~allIndexes~sort; call lineout f, ck~lower || '=' || cc[ck]; end
  call lineout f
  co = .array~new
  address system 'timeout 60 rexx' here || 'cornerman.rex' words '--config' f with output using (co) error using (co)
  crc = rc
  return .array~of(crc, co~makeString('L', ' '))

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

stuckMcp: procedure expose work li site webN t2
  /* session s3, stuck, over MCP */
  use arg at
  q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
  cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
  do n = 0 to 3
    j = '{"sessionId":"s3","reply":' || .CmJson~quote(.stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x))
    if n = 0 then j = j || ',"question":' || .CmJson~quote(q) || ',"concepts":' || .CmJson~quote(cpt)
    r = tool('hold.check', j'}', at)
  end
  return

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

stuck: procedure expose svc t2
  /* session s3 of test2_haiku, stuck */
  use arg s
  q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
  cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
  do n = 0 to 3
    a = args('sessionId', 's3', 'reply', .stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x))
    if n = 0 then do; a['question'] = q; a['concepts'] = cpt; end
    r = svc~dispatch('SLEEPERHOLD.HOLD.CHECK', a, s)
  end
  return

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



/* the egress, scripted: each send ends as NEXT says, at the next tick */
::class ScriptedEgress
::attribute next
::attribute full
::attribute sent get
::attribute heldAtSend get
::method init
  expose answer next full sent done open heldAtSend watch
  use strict arg answer
  next = 'OK'; full = .false; sent = 0; heldAtSend = ''; watch = .nil
  done = .array~new; open = .set~new
::method watch
  /* at the next send, is this request's charge held already? */
  expose watch
  watch = arg(1, 'A')
::method free
  expose full
  return \full
::method busy
  return 0
::method knows
  expose open
  use strict arg name
  return open~hasIndex(name)
::method send
  expose answer next sent done open heldAtSend watch
  use strict arg t
  sent = sent + 1
  if watch \== .nil then heldAtSend = watch[1]~held(watch[2], watch[3])
  watch = .nil
  o = .directory~new
  o~TENANT = t~TENANT; o~QUOTE = t~QUOTE; o~PROVIDER = t~PROVIDER; o~SHA = t~SHA; o~CODE = ''; o~STATUS = 200; o~BODY = ''; o~MS = 1; o~KIND = 'ANSWERED'
  select
    when next == 'OK' then o~BODY = answer
    when next == 'NOT_SENT' then do; o~KIND = 'NOT_SENT'; o~CODE = 'CONNECT_FAILED'; o~STATUS = 0; end
    when next == 'REFUSED' then o~STATUS = 429
    when next == 'UNCERTAIN' then do; o~KIND = 'UNCERTAIN'; o~CODE = 'READ_TIMEOUT'; o~STATUS = 0; end
    when next == 'HANG' then do; open~put(t~NAME); return .true; end
    otherwise return .true          /* LOST: nobody knows this call any more */
  end
  done~append(o)
  return .true
::method collect
  expose done
  if done~items = 0 then return .nil
  o = done[1]; done~delete(1)
  return o

::requires "CornermanAllowance.cls"

::method reply class
  /* the first text in a recorded responses body */
  use strict arg json
  parse var json '"output_text"' . '"text":' rest
  parse value rest~strip with '"' t '\'
  return t

::requires "CornermanService.cls"
::requires "CornermanSelfTest.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
