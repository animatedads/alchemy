/* unit_pages.rex -- dev43: an export in its own house, a plugin's page, and a word before the host stops; against the sealed
 * expectations (tests/pages/expected.txt, REQ-00015803, and addendum1.txt).  PV22 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-27.
 * Usage: rexx tests/with_crypto.rex tests/unit_pages.rex WORKDIR HOLDPKG BRIDGE
 * The page is asked over TLS from a live listener, with the plugin in the core and in another process.  Where python3 with
 * playwright is there, the page also runs in a real browser (tests/pages/browser.py); where not, a line says so. */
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
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 27, 9, 0, 0)
mailer = .ShRecordedMailer~new
none = .directory~new
CARD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-O', 'PLAN MONTHLY 10', 'RATE HOUSE.WORK 0.01', 'RATE ASKER.WORK 1', 'RATE THIRD.WORK 0.1', 'RATE PAGER.WORK 0.5')
full = directory()'/'; LKEY = .ShKeyVault~randomHex(32)
fx = here'tests/pages/fixtures/'
base = 21000 + SysQueryProcess('PID') // 9000 * 4
cp = base; hp = base + 1
fails. = ''

/* ==== A. exports ==== */
cfg = node('x1', .array~of('asker', 'house', 'third'), CARD); svc = up(cfg, .ShRecordedTransport~new); reg = svc~plugins
do p over .array~of('asker', 'house', 'third'); if reg~stateOf(p) \== 'AVAILABLE' then say '  plugin' p reg~stateOf(p) reg~reasonOf(p); end
sid = signIn(svc, mailer, 'tom@example.test'); acc = svc~signin~resolve(sid); at = bearerOf(svc, sid)
u0 = used(svc, sid)
r = svc~mcpToolCall('asker.go', jd('what', 'note', 'text', 'FROM ASKER'), hdr(at)); s = flatOf(r); u1 = used(svc, sid)
res = ''
do w over .array~of('"got_id":"house"', '"got_account":"'acc~ACCOUNT'"', '"got_tenant":"'acc~TENANT'"', '"got_value":"FROM ASKER"', '"got_theirs":"1"'); if s~pos(w) = 0 & s~pos(w~lower) = 0 then res = res '[missing' w']'; end
parse var s '"got_request":"' rq '"'; if rq == '' then parse var s '"got_REQUEST":"' rq '"'
if rq == '' | s~pos('"request":"'rq'"') = 0 then res = res '[request' rq']'
call report 'EX01', res == '', res s
g = flatOf(svc~mcpToolCall('house.getit', none, hdr(at))); res = ''
if g~pos('FROM ASKER') = 0 then res = res '[house' g']'
if s~pos('"mine":"MINE"') = 0 | s~pos('"id":"asker"') = 0 then res = res '[asker' s']'
f = cfg~ROOT'/plugins_data/'acc~TENANT; address system 'grep -rl "FROM ASKER" "'f'" | sort' with output stem o.
hit = ''; do i = 1 to o.0; if o.i~pos('_journal') = 0 then hit = hit o.i~substr(f~length + 2); end
if hit~words \= 1 | hit~pos('house/') = 0 then res = res '[files' hit']'
call report 'EX02', res == '', res
call report 'EX03', s~pos('"reach":"1"') > 0 | s~pos('"reach":true') > 0 | s~pos('"reach":1') > 0, s
/* asker.work twice (2.00), house.work 3 times 0.01; neither can count for the other */
res = ''; if u1 - u0 \= 2.03 then res = '[used' u0 u1']'
j = fileBytes(f'/_journal.log'); if j~countStr('METER asker asker.work 1') \= 2 | j~countStr('METER house house.work 3') \= 1 | j~countStr('asker.work 5') > 0 | j~countStr('house.work 9') > 0 then res = res '[journal' j']'
call report 'EX04', res == '', res
r = flatOf(svc~mcpToolCall('asker.go', jd('what', 'far'), hdr(at))); u2 = used(svc, sid); res = ''
if r~pos('"value":"THIRD"') = 0 then res = res '[declared' r']'
if u2 - u1 \= 2.1 then res = res '[used' u1 u2']'
c2 = node('x2', .array~of('asker', 'housebare', 'third'), CARD); s2 = up(c2, .ShRecordedTransport~new); y2 = signIn(s2, mailer, 'tom@example.test'); a2 = bearer2(s2, y2)
r = flatOf(s2~mcpToolCall('asker.go', jd('what', 'far'), hdr(a2))); if r~pos('"value":"REFUSED_SCOPE"') = 0 then res = res '[undeclared' s2~plugins~stateOf('asker') s2~plugins~reasonOf('asker') r']'
c3 = node('x3', .array~of('asker', 'house', 'third'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-O', 'PLAN MONTHLY 10', 'RATE THIRD.WORK 0.1')); s3 = up(c3, .ShRecordedTransport~new); y3 = signIn(s3, mailer, 'tom@example.test'); a3 = bearer2(s3, y3)
v0 = used(s3, y3); r = flatOf(s3~mcpToolCall('asker.go', jd('what', 'far'), hdr(a3))); v1 = used(s3, y3); if v1 - v0 \= 0.1 then res = res '[two deep' v0 v1 r']'
call report 'EX05', res == '', res
r = flatOf(svc~mcpToolCall('asker.go', jd('what', 'round'), hdr(at))); res = ''
if r~pos('"code":"CONFLICT"') = 0 | r~pos('8 deep') = 0 then res = res '[round' r']'
got = tryManifest('pagerown', '"core": ">=0.1-dev43"', '"core": ">=0.1-dev43", "exports": [{"capability": "pager.x@1", "method": "look"}]'); if got~pos('own MI cannot have uses or exports') = 0 then res = res '[own MI' got']'
call report 'EX06', res == '', res
u3 = used(svc, sid); r = flatOf(svc~mcpToolCall('asker.go', jd('what', 'boom'), hdr(at))); u4 = used(svc, sid); res = ''
if r~pos('ERROR 42') = 0 then res = res '['r']'
if u4 - u3 \= 2.1 then res = res '[used' u3 u4']'
r = flatOf(svc~mcpToolCall('asker.go', jd('what', 'note', 'text', 'again'), hdr(at))); u5 = used(svc, sid); if u5 - u4 \= 2.03 then res = res '[after' u4 u5']'
call report 'EX07', res == '', res

/* ==== B. the manifest ==== */
res = ''
do t over .array~of('"html": "pager.html"|"html": "pager.htm"|one .html', '"html": "pager.html"|"html": "../pager.html"|not one of package.files', '"html": "pager.html"|"html": "other.html"|not one of package.files', '"pager.js"'nl'  ]|"pager.js", "PagerSurface.cls"'nl'  ]|may name .css and .js', '"pager.js"'nl'  ]|"pager.js", "pager.js"'nl'  ]|names a file twice', '"pager.js"'nl'  ]|"none.js"'nl'  ]|not one of package.files', '"pager.refuse"'nl'  ]|"plain.say"'nl'  ]|does not have', '"pager.refuse"'nl'  ]|"pager.look"'nl'  ]|tool twice', '"html": "pager.html"|"html": "pager.html", "more": 1|field not known')
  parse var t a '|' b '|' why
  got = tryManifest('pager', a, b, 1); if got~word(1) \== 'REFUSED' | got~pos(why) = 0 then res = res '[' || why || ':' got']'
end
got = tryManifest('pager', 'zz', 'zz'); if got \== 'AVAILABLE' then res = res '[sound:' got']'
call report 'PG01', res == '', res

do kind over .array~of('core', 'own'); call suite kind; end
/* PG03, PG06: a plugin that is not switched on for the person, and one that does not run now */
do t over .array~of('off pager NOT_ENABLED', 'down pagerown PLUGIN_UNAVAILABLE')
  parse var t nm d want; c = node(nm'x', .array~of(d), .nil); s = up(c, .ShRecordedTransport~new); y = signIn(s, mailer, 'tom@example.test')
  v = s~pluginPages(y); if \v~ok then call bad 'PG11', nm v~code; else if v~value['pages']~items \= 0 then call bad 'PG11', nm 'is listed'
  v = s~pluginPages(y, 'pager'); if v~ok then if v~value['pages']~items \= 0 then call bad 'PG03', nm 'is shown'
  e = errCode(s~pluginPageCall('pager', 'pager.look', jd('text', 'x'), y)); if e \== want then call bad 'PG03', nm 'the call:' e
  if nm == 'down' then if s~pluginPageFile('pager', 'pager.js') \== .nil then call bad 'PG03', nm 'gives its files'
end
do id over .array~of('PG02', 'PG03', 'PG06', 'PG07', 'PG08', 'PG09', 'PG10', 'PG11', 'PG12', 'PG13', 'PG04', 'PG05'); call report id, fails.id == '', fails.id; end

/* ==== C. the last word ==== */
res = ''
c = .directory~new
do how over .array~of('sound', 'breaks', 'hangs')
  p = startHost('w'how, how); t0 = .DateTime~new~fullDate; call stopHost 'w'how, p
  s = (.DateTime~new~fullDate - t0) / 1000000; w = fileBytes(work'w'how'.word')~changeStr(nl, '|'); lg = fileBytes(work'w'how'/logs/host.log')
  if w \== 'TOLD 0|' then res = res '['how 'word' w']'
  if alive(p) then res = res '['how 'still runs]'
  c[how] = s
  select case how
    when 'sound' then if lg~pos('was told that the host stops') = 0 | s > 5 then res = res '[sound' s lg~right(300)']'
    when 'breaks' then if lg~pos('hostStopping failed: SYNTAX 42') = 0 | s > 4 then c['bad'] = '[breaks' s lg~right(300)']'
    otherwise if lg~pos('did not end in 5 seconds') = 0 | s > 9 then c['bad'] = '[hangs' s lg~right(300)']'
  end
end
call report 'HS01', res == '', res
call report 'HS02', c['bad'] == .nil, c['bad']
d = here'tests/ownmi/fixtures'; p = startHost('wnone', 'sound', 'id=remo'nl'dir=remo'nl'plugins='d || nl'manifest='.SHA256~new(fileBytes(d'/remo/cornerman.plugin.json'))~digest~lower || nl); call stopHost 'wnone', p
lg = fileBytes(work'wnone/logs/host.log'); call report 'HS03', \alive(p) & lg~pos('host STOPPED') > 0 & lg~pos('was told') = 0 & lg~pos('hostStopping') = 0, lg~right(300)
say 'VERSIONS' .ShCornerman~module_version .CmPluginManifest~module_version .CmPluginRegistry~module_version .CmHttpDoor~module_version .CmPluginHost~module_version .CmAuthority~module_version
return 0

/* ==================================================================== */
suite:
  parse arg kind
  dir = 'pager'; if kind == 'own' then dir = 'pagerown'
  cfg = node('n'kind, .array~of(dir, 'plain'), CARD); if kind == 'own' then call linkTo cfg
  call putText cfg~POLICIES'/co.policy', .array~of('ID=co', 'COMPANY=Co Ltd', 'VERSION=1', 'DOMAINS=co.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=US', 'RECIPIENTS=US')~makeString('L', nl) || nl
  svc = up(cfg, .ShRecordedTransport~new); reg = svc~plugins
  if reg~stateOf('pager') \== 'AVAILABLE' then say '  plugin:' reg~stateOf('pager') reg~reasonOf('pager')
  sid = signIn(svc, mailer, 'tom@example.test'); acc = svc~signin~resolve(sid); at = bearerOf(svc, sid)
  sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR); x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
  sidC = signIn(svc, mailer, 'cora@co.example'); atA = bearerOf(svc, signIn(svc, mailer, 'ann@example.test'))
  c = cfg~copy; c~LISTENPORT = 0; c~TLSCERT = work'tls.crt'; c~TLSKEY = work'tls.key'; c~LISTENWORKERS = 16; c~LISTENHOSTS = 'cornerman.rasenfalcon.com'
  li = .CmListener~new(c); if \li~start(svc) then say '  listener:' li~problem
  ck = 'cm_session='sid; ckR = 'cm_session='sidR; ckC = 'cm_session='sidC
  if kind == 'own' then hpid = startHost('h1', 'sound')

  /* PG02: the bytes that were checked, whatever stands on the disk now */
  js = fileBytes(fx'pager/pager.js'); call putText cfg~PLUGINS'/'dir'/pager.js', 'alert("changed")'
  a = web('GET', '/plugin/pager/page/pager.js', ''); if a[1] \= 200 | a[2] \== js then call bad 'PG02', kind a[1] a[2]~left(80)
  call putText cfg~PLUGINS'/'dir'/pager.js', js
  do p over .array~of('PagerSurface.cls', 'cornerman.plugin.json', '../plain/PlainSurface.cls', '%2e%2e/plain/PlainSurface.cls', 'none.js', '', 'pager.js/')
    a = web('GET', '/plugin/pager/page/'p, ck, '', '', '--path-as-is'); if a[1] \= 404 then call bad 'PG02', kind p a[1]
  end

  /* PG03, PG11 */
  a = web('GET', '/plugin/pager/', ''); if a[2]~pos('type="email"') = 0 & a[3]~pos('/signin') = 0 then call bad 'PG03', kind 'no session' a[1]
  a = web('GET', '/plugin/pager/', ck); h = lastHead()
  if a[1] \= 200 | a[2]~pos('sandbox="allow-scripts allow-forms"') = 0 | a[2]~pos('data-page="/plugin/pager/page/pager.html"') = 0 then call bad 'PG03', kind a[1] a[2]~left(300)
  do w over .array~of("default-src 'none'", 'connect-src' site'/plugin/pager/call;', 'frame-src' site'/plugin/pager/page/;', "frame-ancestors 'none'", 'cross-origin-opener-policy: same-origin', 'x-frame-options: deny'); if h~lower~pos(w~lower) = 0 then call bad 'PG04', kind 'the frame' w; end
  do p over .array~of('plain', 'nobody', 'PAGER'); b = web('GET', '/plugin/'p'/', ck); if b[1] \= 404 | b[2]~pos('<iframe') > 0 then call bad 'PG03', kind p b[1]; end
  b = web('GET', '/plugin/', ck); if b[1] \= 200 | b[2]~pos('<a href="/plugin/pager/">') = 0 | b[2]~pos('dev43 test fixture &lt;pager&gt;') = 0 | b[2]~pos('plain') > 0 then call bad 'PG11', kind b[1] b[2]~right(400)
  b = web('GET', '/plugin/', ''); if b[2]~pos('type="email"') = 0 & b[3]~pos('/signin') = 0 then call bad 'PG11', kind 'no session' b[1]
  if web('POST', '/plugin/pager/', ck)[1] \= 405 | web('GET', '/plugin/pager/call', ck)[1] \= 405 | web('POST', '/plugin/', ck)[1] \= 405 | web('GET', '/plugin/pager', ck)[1] \= 404 | web('GET', '/plugin/pager/x', ck)[1] \= 404 then call bad 'PG03', kind 'verbs'
  /* a plugin that an administrator of a company has not switched on is not shown to its people */
  b = web('GET', '/plugin/pager/', ckC); b2 = web('GET', '/plugin/', ckC); m = svc~pluginPageCall('pager', 'pager.look', jd('text', 'x'), sidC)
  vis = reg~toolVisible(viewOf(svc, sidC), reg~manifestOf('pager'), reg~toolByName('pager.look')[2])
  if vis \== '' then do; if b[1] \= 404 | b2[2]~pos('/plugin/pager/') > 0 | errCode(m) \== vis then call bad 'PG03', kind 'company' vis b[1] errCode(m); end
  else if b[1] \= 200 then call bad 'PG03', kind 'company open' b[1]
  a = web('GET', '/plugin/pager/page/pager.html', ''); h = lastHead()~lower
  do w over .array~of("default-src 'none'", 'script-src' site'/plugin/pager/page/;', "connect-src 'none'", "form-action 'none'", "frame-ancestors 'self'", 'sandbox allow-scripts allow-forms', 'x-content-type-options: nosniff'); if h~pos(w~lower) = 0 then call bad 'PG04', kind 'the page' w; end
  if h~pos('allow-same-origin') + h~pos('allow-popups') + h~pos('allow-top') > 0 then call bad 'PG04', kind 'sandbox'

  /* PG06, PG07 */
  a = ask('pager', 'pager.look', '{"text":"<b>x</b>","count":3}', ck); if a[1] \= 200 | a[2]~pos('"isError":false') = 0 | a[2]~pos('"account":"'acc~ACCOUNT'"') = 0 | a[2]~pos('"whole":42') = 0 | a[2]~pos('cornerman/untrusted') = 0 | a[2]~pos('"_meta":{"cornerman/requestId":"R') = 0 then call bad 'PG07', kind 'look' a[1] a[2]
  t = overMcp('pager.look', '{"text":"<b>x</b>","count":3}', at); if strip2('"result":'a[2]) \== strip2('"result":'t) then call bad 'PG07', kind 'not as over MCP' a[2] '##' t
  u0 = used(svc, sid); n0 = ranNow()
  a = ask('pager', 'pager.keep', '{"text":"from the page"}', ck); if a[2]~pos('"kept":"from the page"') = 0 then call bad 'PG07', kind 'keep' a[2]
  u1 = used(svc, sid); if u1 - u0 \= 1 then call bad 'PG07', kind 'charge' u0 u1
  a = ask('pager', 'pager.refuse', '{}', ck); if a[1] \= 200 | a[2]~pos('"isError":true') = 0 | a[2]~pos('"code":"CONFLICT"') = 0 | a[2]~pos('the plugin says <no>') = 0 then call bad 'PG07', kind 'refuse' a[2]
  do t over .array~of('{}', '{"text":5}', '{"text":"'copies('x', 201)'"}', '{"text":"x","count":10}', '{"text":"x","more":"y"}', '{"text":["x"]}'); a = ask('pager', 'pager.look', t, ck); if a[2]~pos('"code":"INVALID_ARGUMENT"') = 0 then call bad 'PG07', kind 'schema' t~left(40) a[1] a[2]~left(200); end
  a = ask('pager', 'pager.slow', '{}', ck); if a[2]~pos('slept') = 0 then call bad 'PG07', kind 'slow' a[2]
  g = journalCount(cfg, acc)
  do n over .array~of('pager.hidden', 'plain.say', 'hold.check', 'pager.approval_answer', 'PLUGIN.PAGER.KEEP', '')
    a = ask('pager', n, '{}', ck); if a[2]~pos('"code":"NOT_FOUND"') = 0 then call bad 'PG06', kind n a[1] a[2]~left(200)
  end
  a = ask('plain', 'plain.say', '{}', ck); if a[2]~pos('"code":"NOT_FOUND"') = 0 then call bad 'PG06', kind 'no page' a[2]
  a = ask('nobody', 'plain.say', '{}', ck); if a[2]~pos('"code":"NOT_FOUND"') = 0 then call bad 'PG06', kind 'no plugin' a[2]
  /* a used-up allowance stops the page as it stops an LLM */
  do i = 1 to 12 until e \== ''; e = errCode2(ask('pager', 'pager.keep', '{"text":"y"}', ck)[2]); end
  if e \== 'ALLOWANCE_USED' then call bad 'PG07', kind 'allowance' e i

  /* PG08 */
  g = keptNow(cfg, acc)
  do o over .array~of('none', 'null', 'https://evil.example', 'https://cornerman.rasenfalcon.com.evil.example', 'http://cornerman.rasenfalcon.com'); a = ask('pager', 'pager.look', '{"text":"x"}', ck, o); if a[1] \= 403 then call bad 'PG08', kind 'origin' o a[1]; end
  if ask('pager', 'pager.look', '{"text":"x"}', ck, '', 'text/plain')[1] \= 415 | ask('pager', 'pager.look', '{"text":"x"}', ck, '', 'application/x-www-form-urlencoded')[1] \= 415 then call bad 'PG08', kind 'type'
  if ask('pager', 'pager.look', '{"text":"x"}', '')[1] \= 401 | ask('pager', 'pager.look', '{"text":"x"}', 'cm_session=0123')[1] \= 401 then call bad 'PG08', kind 'session'
  do b over .array~of('', 'x', '[]', '{"name":5,"arguments":{}}', '{"arguments":{}}', '{"name":"pager.look","arguments":[]}', '{"name":"pager.look","arguments":{"text":"x"},"more":1}', 'ff'x); a = raw('/plugin/pager/call', b, ck); if a[1] \= 400 then call bad 'PG08', kind 'body' b a[1]; end
  a = raw('/plugin/pager/call', '{"name":"pager.look","arguments":{"text":"'copies('x', 1048600)'"}}', ck); if a[1] \= 413 then call bad 'PG08', kind 'size' a[1] a[2]~left(100)

  /* PG09 */
  gw = svc~authority~gateway
  r = gw~web('PLUGIN.PAGER.HIDDEN', args('requestId', 'R1', 'caller', ''), sid, ''); if r~ok then call bad 'PG09', kind 'hidden on the web door' r~code
  r = gw~web('PLUGIN.PLAIN.SAY', args('requestId', 'R1', 'caller', ''), sid, ''); if r~ok then call bad 'PG09', kind 'plain on the web door' r~code
  r = gw~web('PLUGIN.PAGER.LOOK', args('text', 'x', 'requestId', 'R1', 'caller', ''), at, ''); if r~ok then call bad 'PG09', kind 'a bearer on the web door' r~code
  l = .CmJson~canon(svc~mcpTools(hdr(at))['tools']); do n over .array~of('pager.look', 'pager.keep', 'pager.hidden', 'plain.say'); if l~pos('"name":"'n'"') = 0 then call bad 'PG09', kind 'MCP has no' n; end
  t = overMcp('pager.hidden', '{}', atA); if t~pos('"isError":false') = 0 then call bad 'PG09', kind 'hidden over MCP' t

  /* PG13 */
  b = web('GET', '/plugin/pager/', ckR); a = ask('pager', 'pager.look', '{"text":"x"}', ckR); a2 = ask('pager', 'pager.keep', '{"text":"x"}', ckR)
  if b[1] \= 200 | a[2]~pos('"isError":false') = 0 | a2[2]~pos('"code":"REFUSED_SCOPE"') = 0 then call bad 'PG13', kind b[1] a[2]~left(200) a2[2]~left(200)

  /* PG10 */
  if kind == 'own' then do
    if reg~surfaceClass('pager')~hasMethod('RAN') then call bad 'PG10', 'the code is in the core'
    if fileBytes(work'h1/logs/host.log') == '' then call bad 'PG10', 'no host log'
  end

  /* PG04, PG05: a real browser */
  o = work'browser_'kind
  sidB = signIn(svc, mailer, 'bea@example.test'); call putText o'.in', li~port || nl || sidB || nl
  h0 = logText(cfg)~countStr('GET /approvals') + logText(cfg)~countStr('GET /keys')
  address system '(cd "'work'" && timeout 100 python3 "'full'tests/pages/browser.py" "'o'.in" "'o'.out" > "'o'.log" 2>&1; echo done > "'o'.done") >/dev/null 2>&1 &'
  do 2400 until .File~new(o'.done')~exists; x = li~pump(.05); end
  t = fileBytes(o'.out')
  h1 = logText(cfg)~countStr('GET /approvals') + logText(cfg)~countStr('GET /keys'); if h1 \= h0 then call bad 'PG04', kind 'the page reached' h1 - h0 'other pages of the site'
  if t == '' then do; say 'NOTE' kind 'NO BROWSER HERE: PG04 and PG05 were checked by the headers and the script only.' fileBytes(o'.log')~right(160)~translate(' ', nl); end
  else do l over t~makeArray; parse var l id state more; if state \== 'PASS' then call bad id, kind more; else say '  browser' kind id more; end

  /* PG12 */
  lg = logText(cfg)
  if lg~pos('page call plugin pager tool pager.keep code' word('KEPT OK', 1 + (kind == 'own')) 'ms') = 0 | lg~pos('refused NOT_FOUND') = 0 then call bad 'PG12', kind 'no line'
  if lg~pos('from the page') + lg~pos('<b>x</b>') + lg~pos(sid) > 0 then call bad 'PG12', kind 'what the person typed'
  address system 'grep -h "handler failed\|ended with an error\|HANDLER" "'cfg~LOGS'"/* "'work'h1/logs/host.log" 2>/dev/null | sort | uniq -c | head -8 | cut -c1-400'
  x = li~stop; li = .nil
  if kind == 'own' then call stopHost 'h1', hpid
  return

bad:
  parse arg id, why
  fails.id = fails.id '[' || why || ']'
  return

ask: procedure expose work li site webN
  use arg pid, name, a, cook, origin = '', type = 'application/json'
  return raw('/plugin/'pid'/call', '{"name":"'name'","arguments":'a'}', cook, origin, type)
raw: procedure expose work li site webN
  use arg path, body, cook, origin = '', type = 'application/json'
  webN = webN + 1; o = work'web'webN
  if origin == '' then origin = site
  call putText o'.f', body
  cmd = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -X POST -H "Expect:" --data-binary "@'o'.f" -H "Content-Type: 'type'"'
  if cook \== '' then cmd = cmd '-H "Cookie: 'cook'"'
  if origin \== 'none' then cmd = cmd '-H "Origin: 'origin'"'
  return run1(cmd site || path, o)
lastHead: procedure expose work webN
  return fileBytes(work'web'webN'.h')
errCode2: procedure
  use arg t
  if t~pos('"isError":true') = 0 then return ''
  parse var t '"code":"' c '"'
  return c
strip2: procedure
  /* without the request's own number */
  use arg t
  parse var t b '"cornerman/requestId":"' . '"' e
  return b || e
used: procedure
  use arg s, sid
  v = s~usagePage(sid)~value
  return v['usedWlu']
journalCount: procedure
  use arg c, acc
  return fileBytes(c~ROOT'/plugins_data/'acc~TENANT'/_journal.log')~countStr('0a'x)
keptNow: procedure
  use arg c, acc
  return journalCount(c, acc)
ranNow: procedure
  return 0
viewOf: procedure
  use arg s, sid
  return s~viewFor(s~signin~resolve(sid), '')
overMcp: procedure expose work li site webN
  /* the result of the same tool over MCP */
  use arg name, a, at
  webN = webN + 1; o = work'web'webN
  call putText o'.f', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'name'","arguments":'a'}}'
  x = run1('curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-06-18" -H "Authorization: Bearer 'at'"' site'/mcp', o)
  parse value x[2] with '"result":' t
  return t~left(max(t~length - 1, 0))
bearer2: procedure expose site
  use arg svc, sid
  return bearer(sid)
alive: procedure
  use arg pid
  address system 'kill -0' pid '2>/dev/null; echo $?' with output stem o.
  return o.1 = 0
tryManifest: procedure expose work holdDir here bridge mailer clock tryN cp hp LKEY nl fx
  use arg dir, a, b, first = 0
  if \var('TRYN') then tryN = 0
  tryN = tryN + 1
  c = node('ot'tryN, .array~of(dir), .nil, a, b, first); if dir == 'pagerown' then call linkTo c
  s = up(c, .ShRecordedTransport~new); id = 'pager'
  if s~plugins~stateOf(id) == 'REFUSED' then return 'REFUSED' s~plugins~reasonOf(id)
  return s~plugins~stateOf(id)
linkTo: procedure expose work cp hp LKEY nl
  use arg c
  c~PLUGINLINKS = c~ROOT'.links'
  call putText c~PLUGINLINKS, 'LINK id=pager to=127.0.0.1:'hp 'listen=127.0.0.1:'cp 'seconds=8'nl
  call putText c~SECRETS'/link-pager.key', LKEY || nl
  return
node: procedure expose work holdDir here bridge fx
  use arg name, plugs, lines = .nil, a = '', b = '', last = 0
  c = config(name, 'US')
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'fx'." "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    f = c~PLUGINS'/'d'/cornerman.plugin.json'
    if a \== '' then do; t = fileBytes(f); if last then do; i = t~lastPos(a); if i > 0 then t = t~left(i - 1) || b || t~substr(i + a~length); end; else t = t~changeStr(a, b); call putText f, t; end
    id = d; if d == 'pagerown' then id = 'pager'; if d == 'housebare' then id = 'house'
    pb~append('PLUGIN id='id 'version=0.1 manifest='.SHA256~new(fileBytes(f))~digest~lower 'dir='d 'default='word('ON OFF', 1 + (name~left(3) == 'off')))
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c
startHost: procedure expose work here LKEY cp hp nl bridge fx
  use arg name, how, more = ''
  address system 'mkdir -p "'work || name'/state"'
  call putText work'link.key', LKEY || nl
  d = .directory~new
  do l over ('id=pager'nl'manifest='.SHA256~new(fileBytes(fx'pagerown/cornerman.plugin.json'))~digest~lower || nl'plugins='fx~strip('T', '/')nl'dir=pagerown'nl'root='work || name'/state'nl'key='work'link.key'nl'zone=US'nl'listen=127.0.0.1:'hp || nl'to=127.0.0.1:'cp || nl'logs='work || name'/logs'nl'cryptobridge='bridge || nl || more)~makeArray
    if l == '' then iterate
    parse var l k '=' v; d[k] = v
  end
  t = ''; do k over d~allIndexes; t = t || k'='d[k] || nl; end
  call putText work || name'.conf', t
  address system 'cd "'here'"; CM_TEST_WORD="'work || name'.word" CM_TEST_HOW='how 'setsid rexx tools/cornerman_plugin_host.rex --config "'work || name'.conf" > "'work || name'.out" 2>&1 & echo $! > "'work || name'.pid"'
  do 400 until fileBytes(work || name'.out')~pos('host R') > 0 | fileBytes(work || name'.out')~pos('Error') > 0; call SysSleep .05; end
  return strip(fileBytes(work || name'.pid'), , nl)
stopHost: procedure expose work
  use arg name, pid
  call putText work || name'/state/host.stop', 'x'
  do 400 until \alive(pid); call SysSleep .05; end
  return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  address system 'pkill -f "'work'[hw][a-z0-9]*.conf"'
  exit 1

/* ------------------------------------------------------------------ */
callsAt: procedure expose work
  use arg name
  return fileBytes(work || name'/logs/host.log')~countStr('0a'x)
journal: procedure
  use arg c, tenant
  return fileBytes(c~ROOT'/plugins_data/'tenant'/_journal.log')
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
  use arg verb, path, cook, form = '', origin = '', more = ''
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
  return run1(cmd more site || path, o)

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
