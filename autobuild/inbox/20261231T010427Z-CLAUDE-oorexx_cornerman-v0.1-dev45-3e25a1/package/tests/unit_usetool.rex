/* unit_usetool.rex -- dev42: a plugin uses another plugin's tool, the core's mark, a yes or no where nothing is sent, and a
 * plugin's data with its owner; against the sealed expectations (tests/usetool/expected.txt, REQ-00015541).  PV21 is
 * run_tests.sh's own.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-26.
 * Usage: rexx tests/with_crypto.rex tests/unit_usetool.rex WORKDIR HOLDPKG BRIDGE
 * The core and the plugin whose tools are used are two processes over Queue Fabric, asked over TLS from a live listener. */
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
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)
mailer = .ShRecordedMailer~new
none = .directory~new
CARD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-O', 'PLAN MONTHLY 100', 'RATE REMO.WORK 0.01', 'RATE TAKER.WORK 1')
LKEY = .ShKeyVault~randomHex(32)
sha = .SHA256~new(fileBytes(here'tests/ownmi/fixtures/remo/cornerman.plugin.json'))~digest~lower
base = 21000 + SysQueryProcess('PID') // 9000 * 4
cp = base; hp = base + 1


/* ==== PT01, PT02: the manifest and the load ==== */
res = ''
do t over .array~of('["remo.echo", "remo.echo"', '["taker.go"', '["remo"', '["remo.Echo"', '["remo.echo", 5', '["Remo.echo"', '["remo.echo;x"')
  got = loadOf(.array~of('remo', 'taker'), 'taker', '"tools": ['nl'   "remo.echo",'nl'   "remo.count",'nl'   "remo.put",'nl'   "remo.breaks"', '"tools": 't)
  if got~pos('REFUSED requires.tools') \= 1 then res = res '['t':' got']'
end
many = '"tools": ["remo.a0"'; do i = 1 to 20; many = many || ', "remo.a'i'"'; end
got = loadOf(.array~of('remo', 'taker'), 'taker', '"tools": ['nl'   "remo.echo",'nl'   "remo.count",'nl'   "remo.put",'nl'   "remo.breaks"', many); if got~pos('more than 20') = 0 then res = res '[many:' got']'
got = loadOf(.array~of('remo', 'taker'), 'taker', '"tools": ['nl'   "remo.echo",'nl'   "remo.count",'nl'   "remo.put",'nl'   "remo.breaks"'nl'  ]', '"tools": "remo.echo"'); if got~pos('must be an array') = 0 then res = res '[text:' got']'
call report 'PT01', res == '', res
res = ''
got = loadOf(.array~of('remo', 'taker')); if got \== 'AVAILABLE' then res = res '[sound:' got']'
got = loadOf(.array~of('taker', 'remo')); if got \== 'AVAILABLE' then res = res '[other order:' got']'
got = loadOf(.array~of('taker')); if got~pos('not loaded') = 0 then res = res '[alone:' got']'
got = loadOf(.array~of('remocore', 'taker')); if got~pos('own MI') = 0 then res = res '[core:' got']'
got = loadOf(.array~of('remo', 'taker'), 'taker', '"remo.breaks"'nl'  ]', '"remo.nothere"'nl'  ]'); if got~pos('does not have') = 0 then res = res '[no tool:' got']'
got = loadOf(.array~of('remo', 'takerown'), 'takerown', '"core": ">=0.1-dev42"', '"core": ">=0.1-dev42", "tools": ["remo.echo"]'); if got~pos('own MI cannot use') = 0 then res = res '[own:' got']'
got = loadOf(.array~of('judge', 'taker'), 'taker', '"remo.breaks"'nl'  ]', '"judge.askit"'nl'  ]'); if got~pos('not loaded') = 0 & got~pos('own MI') = 0 then res = res '[asks:' got']'
cd = node('pd', .array~of('remo', 'taker'), .nil); sd = up(cd, .ShRecordedTransport~new)      /* no link: remo is there and cannot be reached */
if sd~plugins~stateOf('remo') \== 'DEGRADED' | sd~plugins~stateOf('taker') \== 'AVAILABLE' then res = res '[no link:' sd~plugins~stateOf('remo') sd~plugins~stateOf('taker') sd~plugins~reasonOf('taker')']'
xd = signIn(sd, mailer, 'x@example.test'); ad = bearerOf(sd, xd)
r = .CmJson~canon(sd~mcpToolCall('taker.go', jd('calls', one('remo.echo', '{"text":"a"}', 'k')), hdr(ad))['structuredContent']); if r~pos('"why":"PLUGIN_UNAVAILABLE"') = 0 then res = res '[used:' r']'
call report 'PT02', res == '', res
/* ==== dev45, PT11 and PT12: tools that are used only when they are there ==== */
res = ''; opt = '"tools_optional": ['nl'   "ghost.run",'nl'   "remo.page"'
do t over .array~of('["remo.echo"', '["remo.page", "remo.page"', '["taker.go"', '["remo"', '["remo.page", 5', '["Remo.page"')
  got = loadOf(.array~of('remo', 'taker'), 'taker', opt, '"tools_optional": 't)
  if got~pos('REFUSED requires.tools_optional') \= 1 then res = res '['t':' got']'
end
many = '"tools_optional": ["remo.b0"'; do i = 1 to 15; many = many || ', "remo.b'i'"'; end      /* 16 and remo.absent and the 4 of requires.tools: 21 */
got = loadOf(.array~of('remo', 'taker'), 'taker', opt, many); if got~pos('more than 20') = 0 then res = res '[21:' got']'
many = '"tools_optional": ["remo.b0"'; do i = 1 to 14; many = many || ', "remo.b'i'"'; end      /* 20 */
got = loadOf(.array~of('remo', 'taker'), 'taker', opt, many); if got \== 'AVAILABLE' then res = res '[20:' got']'
got = loadOf(.array~of('remo', 'taker'), 'taker', opt','nl'   "remo.absent"'nl'  ]', '"tools_optional": "remo.page"'); if got~pos('tools_optional must be an array') = 0 then res = res '[text:' got']'
call report 'PT11', res == '', res
res = ''; req = '"tools": ['nl'   "remo.echo",'nl'   "remo.count",'nl'   "remo.put",'nl'   "remo.breaks"'nl'  ],'
got = loadOf(.array~of('taker'), 'taker', req, ''); if got \== 'AVAILABLE' then res = res '[alone:' got']'
got = loadOf(.array~of('remocore', 'taker'), 'taker', req, ''); if got \== 'AVAILABLE' then res = res '[core:' got']'
got = loadOf(.array~of('remo', 'taker')); if got \== 'AVAILABLE' then res = res '[no tool:' got']'      /* the list has remo.absent, which remo does not have */
got = loadOf(.array~of('remo', 'takerown'), 'takerown', '"core": ">=0.1-dev42"', '"core": ">=0.1-dev42", "tools_optional": ["remo.echo"]'); if got~pos('own MI cannot use') = 0 then res = res '[own:' got']'
call report 'PT12', res == '', res

/* ==== the core, and remo in another process ==== */
cfg = node('u1', .array~of('remo', 'taker', 'judge'), CARD); call linkTo cfg, 8
call putText cfg~POLICIES'/co.policy', .array~of('ID=co', 'COMPANY=Co Ltd', 'VERSION=1', 'DOMAINS=co.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=US', 'RECIPIENTS=US')~makeString('L', nl) || nl
svc = up(cfg, .ShRecordedTransport~new); reg = svc~plugins
sid = signIn(svc, mailer, 'tom@example.test'); acc = svc~signin~resolve(sid); at = bearerOf(svc, sid)
sidA = signIn(svc, mailer, 'ann@example.test'); accA = svc~signin~resolve(sidA); atA = bearerOf(svc, sidA)
sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR); atR = bearerOf(svc, sidR); x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
sidC = signIn(svc, mailer, 'cora@co.example'); atC = bearerOf(svc, sidC)
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 16; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc); if \li~start(svc) then say '  listener:' li~problem
hpid = startHost('h1', '')
/* ---- PT03 ---- */
r = go(one('remo.echo', '{"text":"42"}', 'k1'), at); n0 = hostRuns('h1')
r2 = go(one('remo.get', '{"name":"n"}', 'k1'), at); r3 = go(one('judge.askit', '{}', 'k1'), at); r4 = go(one('remo.breaks', '{"how":"refuse"}', 'k2'), at); r5 = go(one('remo.echo', '{"text":"a"}', ''), at); n1 = hostRuns('h1'); r6 = go(one('remo.echo', '{"text":"42"}', 'k7'), at, 'plain')
call report 'PT03', r~pos('"state":"ANSWERED"') > 0 & r~pos('"ok":true') > 0 & r~pos('"whole":42') > 0 & r~pos('"text":"42"') > 0 & r2~pos('"why":"NOT_DECLARED"') > 0 & r3~pos('NOT_DECLARED') > 0 & n1 = n0 & r4~pos('"code":"NOT_FOUND"') > 0 & r4~pos('no such thing here') > 0 & r4~pos('"ok":false') > 0 & r5~pos('INVALID_ARGUMENT') > 0 & r6~pos('"text":"42"') > 0, r6 '|' r '|' r2 '|' r3 '|' r4 '|' r5
/* ---- dev45, PT13 and PT14 ---- */
n0 = hostRuns('h1'); o1 = go(one('ghost.run', '{}', 'g1'), at); n1 = hostRuns('h1'); o2 = go(one('remo.page', '{}', 'g2'), at); n2 = hostRuns('h1')
call report 'PT13', o1~pos('"why":"NOT_THERE"') > 0 & o1~pos('plugin ghost is not loaded') > 0 & n1 = n0 & go(one('remo.absent', '{}', 'g3'), at)~pos('which remo does not have') > 0 & o2~pos('"state":"ANSWERED"') > 0 & o2~pos('"ok":true') > 0, o1 '|' o2~left(300) n0 n1 n2
o3 = go('['inner('remo.page', '{}', 'h1')','inner('ghost.run', '{}', 'h2')','inner('remo.echo', '{}', 'h3')','inner('remo.get', '{}', 'h4')','inner('remo.absent', '{}', 'h5')']', at, 'has'); n3 = hostRuns('h1')
call report 'PT14', o3~pos('{"there":true,"tool":"remo.page"}') > 0 & o3~pos('{"there":false,"tool":"ghost.run"}') > 0 & o3~pos('{"there":true,"tool":"remo.echo"}') > 0 & o3~pos('{"there":false,"tool":"remo.get"}') > 0 & o3~pos('{"there":false,"tool":"remo.absent"}') > 0 & n3 = n2, o3 n2 n3
/* ---- PT04 ---- */
n0 = callsAt('h1'); res = ''
r = go(one('remo.put', '{"name":"a","text":"b"}', 'k3'), atR); if r~pos('"why":"REFUSED_SCOPE"') = 0 then res = res '[read-only' r']'
r = go(one('remo.echo', '{"text":"x","more":"y"}', 'k4'), at); if r~pos('"why":"INVALID_ARGUMENT"') = 0 then res = res '[schema' r']'
r = go(one('remo.echo', '{}', 'k4'), at); if r~pos('"why":"INVALID_ARGUMENT"') = 0 then res = res '[missing' r']'
x = reg~setEntitled(accA~TENANT, 'remo', .false); r = go(one('remo.echo', '{"text":"x"}', 'k5'), atA); if r~pos('"why":"NOT_ENTITLED"') = 0 then res = res '[entitled' r']'; x = reg~setEntitled(accA~TENANT, 'remo', .true)
x = reg~setEnabled('co', 'remo', .false); r = go(one('remo.echo', '{"text":"x"}', 'k5'), atC); if r~pos('"why":"NOT_ENABLED"') = 0 then res = res '[company' r']'
if callsAt('h1') \= n0 then res = res '[left]'
r = go(one('remo.echo', '{"text":"x"}', 'k6'), atR); if r~pos('ANSWERED') = 0 then res = res '[rita may read' r']'
call report 'PT04', res == '', res
/* ---- PT05, PT07 ---- */
x = go('[]', at); p0 = noteOf('passes', at)~length; j0 = journal(cfg, acc~TENANT); w0 = usage(svc, sid)['usedWlu']; k0 = hostRuns('h1')
x = time('R')
r = go('['inner('remo.count', '{"seconds":"1"}', 'm1')','inner('remo.echo', '{"text":"second"}', 'm2')','inner('remo.count', '{"seconds":"0.1"}', 'm3')']', at)
t = time('E'); p1 = noteOf('passes', at)~length; j1 = journal(cfg, acc~TENANT); w1 = usage(svc, sid)['usedWlu']
/* all three were sent before one was answered: the host has the last before the first is over */
ev = j1~countStr('EVENT taker') - j0~countStr('EVENT taker'); me = j1~countStr('METER') - j0~countStr('METER')
ok5 = r~countStr('ANSWERED') = 6 & p1 = p0 + 1 & ev = 1 & me = 4; d5 = r~left(300) 'passes' p0 p1 'events' ev 'meters' me 'time' t
r1 = go('['inner('remo.count', '{"seconds":"0.1"}', 'n1')','inner('remo.count', '{"seconds":"0.1"}', 'n1')']', at); w2 = usage(svc, sid)['usedWlu']      /* one use twice in a pass */
r2 = go(one('remo.count', '{"seconds":"0.1"}', 'n2'), at, 'fail'); w3 = usage(svc, sid)['usedWlu']
r3 = go(one('remo.breaks', '{"how":"refuse"}', 'n3'), at); w4 = usage(svc, sid)['usedWlu']
call report 'PT07', w1 - w0 = 1.04 & w2 - w1 = 1.01 & w3 = w2 & r2~pos('CONFLICT') > 0 & w4 - w3 = 1, w0 w1 w2 w3 w4 r2~left(200)
/* ---- PT10 ---- uses that wait for one another: seven answers fit in 8 passes, an eighth does not */
c7 = ''; do i = 1 to 8; if i > 1 then c7 = c7 || ','; c7 = c7 || inner('remo.echo', '{"text":"'i'"}', 'c'i); if i = 7 then seven = '['c7']'; end
r7 = go(seven, at, 'chain'); r8 = go('['c7~changeStr('"key":"c', '"key":"d')']', at, 'chain')
call report 'PT10', r7~countStr('"state":"ANSWERED"') = 14 & r7~pos('"state":"NONE"') = 0 & r8~countStr('"state":"ANSWERED"') = 14 & r8~pos('has not answered in time') > 0, r7~right(300) '|' r8~right(300)
/* ---- PT06 ---- */
a1 = go(one('remo.count', '{"seconds":"0"}', 'same'), at); a2 = go(one('remo.count', '{"seconds":"0"}', 'same'), at); a3 = go(one('remo.count', '{"seconds":"0"}', 'other'), at); a4 = go(one('remo.count', '{"seconds":"0"}', 'same'), atA)
ok6 = nOf(a1) \== '' & nOf(a1) = nOf(a2) & nOf(a3) = nOf(a1) + 1 & nOf(a4) = nOf(a3) + 1; d6 = nOf(a1) nOf(a2) nOf(a3) nOf(a4)

/* ==== SL ==== */
m1 = val(mcp('taker.sealit', '{"text":"one"}', at)); mA = val(mcp('taker.sealit', '{"text":"one"}', atA)); res = ''
if holds('one', m1, at) \== 'true' then res = res '[same]'
if holds('one', mA, at) \== 'false' then res = res '[tenant]'
if holds('two', m1, at) \== 'false' then res = res '[text]'
if reg~sealHolds('remo', acc~TENANT, 'one', m1) | \reg~sealHolds('taker', acc~TENANT, 'one', m1) then res = res '[plugin]'
do b over .array~of('x', 't1:', 't1:'copies('0', 128), 'v1:'m1~substr(4), m1~upper, m1'0', 't2:'m1~substr(4), 't1:'copies('g', 128)); if holds('one', b, at) \== 'false' then res = res '[mark' b~left(12)']'; end
call report 'SL01', m1~left(3) == 't1:' & m1~length = 131 & m1 \== mA & res == '', m1 res
other = node('u2', .array~of('remo', 'taker'), .nil); so = up(other, .ShRecordedTransport~new)
alone = node('u3', .array~of('remo', 'taker'), .nil); call SysFileDelete alone~SECRETS'/transfer.key'; sa = up(alone, .ShRecordedTransport~new); mv = sa~plugins~sealMark('taker', 'T1', 'x')
ctx = .CmPluginContext~new(reg, reg~manifestOf('taker'), acc, 'R', clock, 'x'); open = ''
do n over .array~of('sealer', 'registry', 'markKey', 'acc', 'root'); if ctx~hasMethod(n) then open = open n; end
keyT = .ShKeyVault~masterFromFile(cfg~SECRETS'/transfer.key'); keyV = .ShKeyVault~masterFromFile(cfg~SECRETS'/vault.key')
call report 'SL02', \so~plugins~sealHolds('taker', acc~TENANT, 'one', m1) & mv~left(3) == 'v1:' & sa~plugins~sealHolds('taker', 'T1', 'x', mv) & \so~plugins~sealHolds('taker', 'T1', 'x', mv) & open == '' & logText(cfg)~lower~pos(keyT~lower) = 0 & logText(cfg)~lower~pos(keyV~lower) = 0 & m1~pos(keyT~lower) = 0, open mv~left(10)
/* ---- PD02, SL03 ---- the other node of the pair */
x = mcp('taker.putit', '{"name":"big","text":"L\u00e4nge 'copies('z', 3000)'"}', at); x = mcp('taker.putit', '{"name":"mine","text":"anns"}', atA)
t0 = treeSum(cfg~ROOT'/plugins_data/'acc~TENANT); x = reg~setProfile(acc~TENANT, 'client', 'taker')
uk = node('u4', .array~of('remo', 'taker'), .nil, 'UK'); call putText uk~SECRETS'/transfer.key', fileBytes(cfg~SECRETS'/transfer.key'); address system 'chmod 600 "'uk~SECRETS'/transfer.key"'; su = up(uk, .ShRecordedTransport~new)
sn1 = svc~snapshot(cfg~SNAPSHOTS'/a.zip')
e = svc~exportTenant(acc~TENANT, work'move.zip'); i = su~importTenant(work'move.zip'); t1 = treeSum(uk~ROOT'/plugins_data/'acc~TENANT)
held = su~plugins~sealHolds('taker', acc~TENANT, 'one', m1); pg = svc~purgeTenant(acc); there = .File~new(cfg~ROOT'/plugins_data/'acc~TENANT)~exists
call report 'PD02', e == 'OK' & i == 'OK' & t0 \== '' & t0 == t1 & \there, e i t0 t1 there
call report 'SL03', held & su~signin~accountOf(acc~TENANT)~ACCOUNT == acc~ACCOUNT, held
/* ---- PD01, PD03 ---- */
un = work'unpacked'; c1 = .ShCornerman~unpackTo(cfg~SNAPSHOTS'/a.zip', un); left = ''
do d over .array~of('plugins_data', 'plugins_state/profiles', 'plugins_state/entitlement'); if .File~new(un'/'d'/'acc~TENANT)~exists | .File~new(cfg~ROOT'/'d'/'acc~TENANT)~exists then left = left d; end
annIn = .File~new(un'/plugins_data/'accA~TENANT)~exists; annNow = val(mcp('taker.getit', '{"name":"mine"}', atA))
call report 'PD01', sn1 == 'OK' & pg & c1 == 'OK' & .ShCornerman~verifyDir(un) == 'OK' & left == '' & annIn & annNow == 'anns', sn1 pg c1 left annIn annNow
call report 'PD03', logText(cfg)~pos('remo runs in its own MI: what it keeps for tenant' acc~TENANT 'is not erased') > 0, ''

/* ==== DC ==== */
ck = 'cm_session='sidA; res = ''
x = waits('{"id":"p1","kind":"DECIDE","what":"Seal the plan <b>x</b>","fields":[{"name":"Step S1","value":"sort\nit"},{"name":"Test","value":""}],"expires":"2026-12-23T14:30:00Z"}')
p = web('GET', '/approvals', ck)
do w over .array~of('For you to decide', 'Seal the plan &lt;b&gt;x', 'Nothing is sent anywhere', 'Step S1', 'sort'nl'it', '(0 characters)', '>Yes</button>', '>No</button>', 'until 2026-12-23 14:30 UTC'); if p[2]~pos(w) = 0 then res = res '['w']'; end
do w over .array~of('Wants to', 'Whole address', 'It goes to', 'Yes, send it'); if p[2]~pos(w) > 0 then res = res '[!'w']'; end
call report 'DC01', res == '', res p[2]~right(600)
res = ''
do t over .array~of('"address":"https://a.example/",|names an address', '"address":"",|names an address', '"kind":"OTHER",|in a known way', '"kind":5,|in a known way', '"kind":"SEND",|not a sound web address')
  parse var t a '|' why
  kd = '"kind":"DECIDE",'; if a~left(6) == '"kind"' then kd = ''
  x = waits('{"id":"p2",'kd || a'"what":"Seal","fields":[],"expires":"2026-12-23T14:30:00Z"}'); q = web('GET', '/approvals', ck)
  if q[2]~pos(why) = 0 | q[2]~pos('value="yes"') > 0 then res = res '['a q[2]~right(500)']'
end
call report 'DC02', res == '', res
res = ''; n = 10
do t over .array~of('DONE|It is done.', 'GONE|no longer waited', 'FAILED|did not work', 'SENT|outcome is not known', 'junk|outcome is not known')
  parse var t how '|' says; n = n + 1
  x = mcp('taker.putit', '{"name":"how","text":"'how'"}', atA); x = waits('{"id":"q'n'","kind":"DECIDE","what":"Seal","fields":[],"expires":"2026-12-23T14:30:00Z"}')
  o = web('POST', '/approvals', ck, form(web('GET', '/approvals', ck)[2], 'yes')); main = o[2]; parse var main . '</p>' main
  if o[1] \= 200 | o[2]~pos(says) = 0 | main~pos('sent') > 0 | main~pos('web site') > 0 then res = res '['how o[1] main']'
end
x = waits('{"id":"q30","kind":"DECIDE","what":"Seal","fields":[],"expires":"2026-12-23T14:30:00Z"}'); o = web('POST', '/approvals', ck, form(web('GET', '/approvals', ck)[2], 'no')); if o[2]~pos('You said no') = 0 then res = res '[no]'
runs = val(mcp('taker.getit', '{"name":"runs"}', atA)); if runs \== 'q11 yes;q12 yes;q13 yes;q14 yes;q15 yes;q30 no;' then res = res '['runs']'
call report 'DC03', res == '', res
/* DC04 is unit_approvals.rex, unchanged since dev40 */
call report 'DC04', .SHA256~new(fileBytes(here'tests/unit_approvals.rex'))~digest~lower == '4f6b2d123497c7c10fda10bbce15d3764e930fa0a6aa91841f747e685e4d23d2', ''
/* ---- WD01 ---- */
u = web('GET', '/usage', ck); call report 'WD01', u[2]~pos('to your key or to the account that you linked') > 0 & u[2]~pos('to your key separately') = 0, u[2]~right(500)

/* ==== PT08: an answer that is not in order ==== */
x = stopHost('h1', hpid)
fake = .Fake~new; fw = .CmWire~new('HOST.remo', 'CORE', LKEY, '127.0.0.1:'hp, '127.0.0.1:'cp, fake); x = fw~open; fake~wire = fw; res = ''
do t over .array~of('state', 'schema', 'json', 'number', 'meters', 'novalue', 'object')
  fake~how = t; r = go(one('remo.echo', '{"text":"'t'"}', 'f't), atA); if r~pos('"code":"INTERNAL"') = 0 | r~pos('LEAK') > 0 then res = res '['t r~left(200)']'
end
fake~how = 'good'; r = go(one('remo.echo', '{"text":"good"}', 'fg'), atA); if r~pos('GOOD') = 0 then res = res '[good' r']'
c = fake~last; flat = ''; do v over c['args']; flat = flat v; end
if c['tool'] \== 'remo.echo' | c['method'] \== 'ECHO' | c['requestId']~left(1) \== 'U' | flat~pos('fg') > 0 | c['args']~items \= 3 then res = res '[call' c['tool'] c['requestId'] flat']'
call report 'PT08', res == '', res
/* PT06: the id, made here by hand; another plugin's or a person's own id cannot be the same text */
h = .SHA256~new(accA~TENANT || nl || accA~ACCOUNT || nl || 'taker' || nl || 'fg')~digest~upper~left(32)
call report 'PT06', ok6 & c['requestId'] == 'U'h, d6 c['requestId'] h
/* PT05: nothing is answered before all three have come */
fw~stop; call SysSleep .4; hold = .Hold~new; hw = .CmWire~new('HOST.remo', 'CORE', LKEY, '127.0.0.1:'hp, '127.0.0.1:'cp, hold); x = hw~open; hold~wire = hw
r = go('['inner('remo.echo', '{"text":"1"}', 'h1')','inner('remo.echo', '{"text":"2"}', 'h2')','inner('remo.echo', '{"text":"3"}', 'h3')']', atA)
call report 'PT05', ok5 & r~countStr('HELD') = 6, d5 '|' r~left(300)
hw~stop; x = li~stop; li = .nil
/* ==== PT09, SL04: the same class in a plugin's own MI ==== */
sha = .SHA256~new(fileBytes(here'tests/usetool/fixtures/takerown/cornerman.plugin.json'))~digest~lower
co = node('u5', .array~of('takerown'), .nil); call linkTo co, 8; call putText co~PLUGINLINKS, fileBytes(co~PLUGINLINKS)~changeStr('remo', 'taker'); call putText co~SECRETS'/link-taker.key', LKEY || nl
svc = up(co, .ShRecordedTransport~new); sid = signIn(svc, mailer, 'tom@example.test'); at = bearerOf(svc, sid)
lc = co~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 16; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'; li = .CmListener~new(lc); if \li~start(svc) then say '  listener:' li~problem
hpid = startHost('h5', 'id=taker'nl'manifest='sha || nl'plugins='here'tests/usetool/fixtures'nl'dir=takerown'nl)
r = go(one('remo.echo', '{"text":"x"}', 'k'), at); call report 'PT09', r~pos('"why":"OFF"') > 0, r fileBytes(work'h5.out')
s1 = mcp('taker.sealit', '{"text":"x"}', at); s2 = holds('x', m1, at); call report 'SL04', val(s1) == '' & s1~pos('"value":""') > 0 & s2 == 'false', s1 s2
x = stopHost('h5', hpid); x = li~stop; li = .nil
say 'VERSIONS' .ShCornerman~module_version .CmPluginSchema~module_version .CmPluginManifest~module_version .CmPluginContext~module_version .CmPluginRegistry~module_version .CmAskDesk~module_version .CmApprovalDesk~module_version .CmHttpDoor~module_version      /* PV21 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  address system 'pkill -f "'work'h[0-9x].conf"'
  exit 1

/* ------------------------------------------------------------------ */
inner: procedure
  use arg tool, a, key
  return '{"tool":"'tool'","args":'a',"key":"'key'"}'
one: procedure
  use arg tool, a, key
  return '['inner(tool, a, key)']'
go: procedure expose work li webN lastO
  use arg calls, at, how = 'on'
  return mcp('taker.go', '{"calls":'.CmJson~quote(calls)',"how":"'how'"}', at)
val: procedure
  /* a tool's plain value */
  use arg t
  parse var t '"structuredContent":' . '"value":' v '}'
  return v~strip('B', '"')
holds: procedure expose work li webN lastO
  use arg text, mark, at
  return val(mcp('taker.holds', '{"text":"'text'","mark":"'mark'"}', at))
noteOf: procedure expose work li webN lastO
  use arg name, at
  return val(mcp('taker.getit', '{"name":"'name'"}', at))
nOf: procedure
  use arg t
  parse var t '"n":' n ','
  if \datatype(n, 'W') then parse var t '"n":' n '}'
  return n
callsAt: procedure expose work
  use arg name
  return fileBytes(work || name'/logs/host.log')~countStr('0a'x)
journal: procedure
  use arg c, tenant
  return fileBytes(c~ROOT'/plugins_data/'tenant'/_journal.log')
treeSum: procedure expose work
  use arg dir
  address system 'cd "'dir'" 2>/dev/null && find . -type f | LC_ALL=C sort | xargs sha256sum | sha256sum' with output stem o.
  if o.0 = 0 then return ''
  return o.1~word(1)
waits: procedure expose work li webN lastO atA
  use arg item
  return mcp('taker.putit', '{"name":"waiting","text":'.CmJson~quote('{"waiting":['item']}')'}', atA)
form: procedure
  use arg page, answer
  parse var page 'name="plugin" value="' pid '"' . 'name="id" value="' id '"' . 'name="digest" value="' dg '"'
  return 'plugin='pid'&id='id'&digest='dg'&answer='answer
loadOf: procedure expose work holdDir here bridge cp hp LKEY nl mailer clock tryN
  /* taker's state after a load with one change to a manifest, or REFUSED and why */
  use arg plugs, dir = '', a = '', b = ''
  if \var('TRYN') then tryN = 0
  tryN = tryN + 1
  c = node('ot'tryN, plugs, .nil, 'US', a, b); call linkTo c, 6
  s = up(c, .ShRecordedTransport~new)
  if s~plugins~stateOf('taker') == 'REFUSED' then return 'REFUSED' s~plugins~reasonOf('taker')
  return s~plugins~stateOf('taker')

allPackages: procedure
  /* the names of every package that this one reaches */
  use arg p, seen
  if seen~hasIndex(p~name) then return seen
  seen~put(p~name)
  do q over p~importedPackages; x = allPackages(q, seen); end
  return seen

linkTo: procedure expose work cp hp LKEY nl
  use arg c, secs
  c~PLUGINLINKS = c~ROOT'.links'
  call putText c~PLUGINLINKS, '# test'nl'LINK id=remo to=127.0.0.1:'hp 'listen=127.0.0.1:'cp 'seconds='secs || nl'LIMIT id=remo steps=5 bytes=9'nl'LIMIT id=remo tenant=Tnobody steps=1'nl'LIMIT id=judge steps=3'nl
  call putText c~PLUGINLINKS, fileBytes(c~PLUGINLINKS)~changeStr('steps=5', 'steps=7')
  call putText c~SECRETS'/link-remo.key', LKEY || nl
  return

startHost: procedure expose work here LKEY sha cp hp nl bridge
  /* the host program as an operator starts it; answers its pid.  more: lines that replace */
  use arg name, more
  address system 'mkdir -p "'work || name'"; rm -f "'work || name'.out"'
  call putText work'link.key', LKEY || nl
  d = .directory~new
  do l over ('id=remo'nl'manifest='sha || nl'plugins='here'tests/ownmi/fixtures'nl'dir=remo'nl'root='work || name'/state'nl'key='work'link.key'nl'zone=US'nl'listen=127.0.0.1:'hp || nl'to=127.0.0.1:'cp || nl'logs='work || name'/logs'nl'cryptobridge='bridge || nl || more)~makeArray
    if l == '' then iterate
    parse var l k '=' v; d[k] = v
  end
  t = ''; do k over d~allIndexes; t = t || k'='d[k] || nl; end
  call putText work || name'.conf', t
  address system 'cd "'here'"; setsid rexx tools/cornerman_plugin_host.rex --config "'work || name'.conf" > "'work || name'.out" 2>&1 & echo $! > "'work || name'.pid"'
  do 400 until fileBytes(work || name'.out')~pos('host R') > 0 | fileBytes(work || name'.out')~pos('Error') > 0; call SysSleep .05; end
  address system 'ps -ef | grep "[c]ornerman_plugin_host" > "'work || name'.ps"; true'
  return strip(fileBytes(work || name'.pid'), , nl)

stopHost: procedure expose work
  use arg name, pid
  call putText work || name'/state/host.stop', 'x'
  do 100 until fileBytes(work || name'.out')~pos('host STOPPED') > 0; call SysSleep .05; end
  call SysSleep .7
  return 0

hostRuns: procedure expose work
  use arg name
  return fileBytes(work || name'/logs/host.log')~countStr('echo ran')

openCore: procedure expose svc
  /* directCalls and wrongCalls closed the core's end */
  svc~openLinks
  return

upTo: procedure
  use arg s, n
  do 200 until s~got~items >= n; call SysSleep .05; end
  return

pumpFor: procedure expose li
  use arg secs
  x = time('R'); do until time('E') >= secs; n = li~pump(.05); end
  return

ctype: procedure
  d = .directory~new; d['content-type'] = 'application/json'; return d

start: procedure expose work li webN lastO
  use arg what, body, key, more = '', path = '', tool = '', argJson = '', at = ''
  webN = webN + 1; o = work'web'webN; lastO = o
  curl = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json"'
  if path == '' then do
    call putText o'.f', body
    cmd = curl '-X POST -H "Authorization: Bearer 'key'"' more 'https://cornerman.rasenfalcon.com/api/remo/'what
  end
  else do
    call putText o'.f', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'tool'","arguments":'argJson'}}'
    cmd = curl '-H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-06-18" -H "Authorization: Bearer 'at'" https://cornerman.rasenfalcon.com/mcp'
  end
  address system '(' || cmd '; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  return o

door: procedure expose work li webN KL lastO
  use arg what, body, key = (KL), more = ''
  return finish(start(what, body, key, more))

mcp: procedure expose work li webN lastO
  use arg tool, argJson, at
  r = finish(start('', '', '', '', '/mcp', tool, argJson, at))
  return r[2]~changeStr('\"', '"')

together: procedure
  /* did two runs of remo.count overlap?  By the plugin's own clock, so a slow machine does not matter */
  use arg a, b
  numeric digits 20
  parse value a~changeStr('\\', '') with '"from":"' f1 '"' . '"to":"' t1 '"'
  parse value b~changeStr('\\', '') with '"from":"' f2 '"' . '"to":"' t2 '"'
  if f1 == '' | f2 == '' then return 'no answer'
  if f1 < t2 & f2 < t1 then return 'together'
  return 'apart'

cut: procedure
  /* the structured part of an MCP answer */
  use arg t
  parse var t '"structuredContent":' rest
  return rest~left(rest~length - 2)

node: procedure expose work holdDir here bridge
  use arg name, plugs, lines = .nil, where = 'US', a = '', b = ''
  c = config(name, where)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/questions/fixtures/." "'here'tests/ownmi/fixtures/." "'here'tests/usetool/fixtures/." "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    f = c~PLUGINS'/'d'/cornerman.plugin.json'
    if a \== '' then call putText f, fileBytes(f)~changeStr(a, b)
    id = d; if d == 'remocore' then id = 'remo'; if d == 'takerown' then id = 'taker'
    pb~append('PLUGIN id='id 'version=0.1 manifest='.SHA256~new(fileBytes(f))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

finish: procedure expose li
  use arg o
  do i = 1 to 900 until .File~new(o'.done')~exists; n = li~pump(.05); end
  parse value fileBytes(o'.h') with . status .
  return .array~of(status, fileBytes(o'.b'))

up: procedure expose mailer clock
  use arg c, transport
  return .ShCornerman~new(c, mailer, transport, clock)

bearerOf: procedure expose site
  use arg svc, s
  return bearer(s)

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end
  return d

usage: procedure
  use arg s, sid
  return s~usagePage(sid)~value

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
  /* where: US (newyork1), or UK (london1), whose people of zz.example have data that stays in the EU and the UK */
  use arg name, where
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
  till = .DateTime~new~ticks + 30 * 86400
  at = 'US'; nodeName = 'newyork1'; zone = 'US'
  if where == 'UK' then do
    at = 'GB'; nodeName = 'london1'; zone = 'UKEU'; c~NODE = nodeName; c~ZONE = zone
    call putText c~ROLEFILE, 'role=MAIN epoch=1 main=london1' || '0a'x
    call putText c~POLICIES'/zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')~makeString('L', '0a'x) || '0a'x
  end
  placed = .array~new
  do m over .array~of('xai' at, 'openai US')
    parse var m id country
    if id == 'openai' & where \== 'UK' then iterate      /* a US node here does not place it */
    placed~append('MODEL' id 'NODE:model-'id 'PROVIDER:'id 'WORKSPACE:'id'-api ROUTE:https-'id)
    do e over .array~of('NODE:model-'id, 'PROVIDER:'id, 'WORKSPACE:'id'-api', 'ROUTE:https-'id)
      placed~append('ENDPOINT' e country till 'test provider terms')
    end
  end
  x = .CmTestZones~write(c~SECRETS, nodeName, zone, placed)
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





/* the host's place on the link, with answers that no honest host gives */
::class Fake
::attribute wire unguarded
::attribute how unguarded
::attribute last get unguarded
::attribute failed get unguarded
::method init
  expose how last failed
  how = 'good'; last = .nil; failed = 0
::method notSent
  expose failed
  failed = failed + 1
::method arrived
  expose how last wire
  use arg c
  last = c
  a = .directory~new; a['schema'] = 'cornerman.plugin.answer/1'; a['id'] = c['id']; a['state'] = 'OK'; a['code'] = 'OK'; a['detail'] = ''; a['value'] = '{"text":"GOOD"}'; a['meters'] = .array~new
  if c['tool'] == 'remo.door_remo' then a['value'] = '{"body":"LEAK","headers":[],"status":200}'
  select case how
    when 'state' then a['state'] = 'LEAK'
    when 'schema' then a['schema'] = 'LEAK'
    when 'json' then a['value'] = '{"LEAK":'
    when 'number' then a['value'] = '{"LEAK":0x1}'
    when 'meters' then a['meters'] = 'LEAK'
    when 'meterlist' then a['meters'] = .array~of(.array~of('remo.work', 'many'))
    when 'novalue' then a~remove('value')
    when 'long' then a['value'] = '"LEAK'copies('x', 1100000)'"'
    when 'object' then a['value'] = .array~of('LEAK')
    when 'doorstatus' then a['value'] = '{"body":"LEAK","headers":[],"status":999}'
    when 'doorheader' then a['value'] = '{"body":"LEAK","headers":[["set-cookie","a"]],"status":200}'
    when 'badmeter' then a['meters'] = .array~of(.array~of('REMO.NONE', '5'))
    otherwise nop
  end
  x = wire~post(a)
  if how == 'twice' then do
    x = wire~post(a)
    b = a~copy; b['id'] = 'unknown'; x = wire~post(b)
  end

/* the host's place on the link: silent until three calls are there */
::class Hold
::attribute wire unguarded
::method init
  expose got
  got = .array~new
::method notSent
  nop
::method arrived
  expose got wire
  use arg c
  got~append(c)
  if got~items \= 3 then return
  do g over got
    a = .directory~new; a['schema'] = 'cornerman.plugin.answer/1'; a['id'] = g['id']; a['state'] = 'OK'; a['code'] = 'OK'; a['detail'] = ''; a['value'] = '{"text":"HELD"}'; a['meters'] = .array~new
    x = wire~post(a)
  end

::requires "CornermanHost.cls"
::requires "CornermanAllowance.cls"

::requires "CornermanService.cls"
::requires "CornermanSelfTest.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "CornermanPluginProbe.cls"
