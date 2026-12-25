/* unit_approvals.rex -- dev40: a person's yes or no to what waits in a plugin, against the sealed expectations YN01-YN18
 * (tests/approvals/expected.txt, REQ-00015417).  PV19 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-25.
 * Usage: rexx tests/with_crypto.rex tests/unit_approvals.rex WORKDIR HOLDPKG BRIDGE
 * Every expectation about the page runs twice: with the plugin in the core, and with the same plugin in the plugin host,
 * another process.  The page is asked over TLS from a live listener. */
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
CARD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-O', 'PLAN MONTHLY 1', 'RATE YESNO.WORK 0.01', 'RATE REMO.WORK 1')
LKEY = .ShKeyVault~randomHex(32)
sha = .SHA256~new(fileBytes(here'tests/approvals/fixtures/yesno/cornerman.plugin.json'))~digest~lower
base = 21000 + SysQueryProcess('PID') // 9000 * 4
cp = base + 2; hp = base + 3
fails. = ''; pages. = ''
RLO = 'e280ae'x; ZW = 'e2808b'x

/* ---- YN01 ---- */
res = ''
do t over .array~of('"answer": "takeAnswer"|"answer": "takeAnswer", "more": "x"', '"scope": "yesno.use",'nl'  "list"|"scope": "yesno.none",'nl'  "list"', '"scope": "yesno.use",'nl'  "list"|"scope": "yesno.read",'nl'  "list"', '"list": "listWaiting"|"list": "list waiting"', '"list": "listWaiting"|"list": "takeAnswer"', '"list": "listWaiting"|"list": "SLOW"', '"list": "listWaiting"|"list": "notThere"', '"list": "listWaiting"|"list": "module_version"', '"list": "listWaiting",|')
  parse var t a '|' b
  got = tryManifest('yesnocore', a, b)
  if got~word(1) \== 'REFUSED' then res = res '[' || b || ':' got']'
end
got = tryManifest('yesnocore', 'zzz', 'zzz'); if got~word(1) \== 'AVAILABLE' then res = res '[sound:' got']'
got = tryManifest('yesnocore', 'takeAnswer', 'takeAnswer', '::method TAKEANSWER protected|::method TAKEANSWER'); if got~word(1) \== 'REFUSED' then res = res '[open method:' got']'
call report 'YN01', res == '', res

do kind over .array~of('core', 'own')
  call suite kind
end
do id over .array~of('YN02', 'YN03', 'YN04', 'YN05', 'YN06', 'YN07', 'YN08', 'YN09', 'YN10', 'YN11', 'YN12', 'YN13', 'YN14', 'YN15', 'YN16')
  call report id, fails.id == '', fails.id
end
call report 'YN17', pages.['core'] \== '' & pages.['core'] == pages.['own'], pages.['core'] '##' pages.['own']
rm = fileBytes(here'README.md'); res = ''
do w over .array~of('"approvals"', '"waiting"', '"expires"', 'SENT, DECLINED, GONE or FAILED', 'once', 'It only reads') ; if rm~pos(w) = 0 then res = res '['w']'; end
call report 'YN18', res == '', res
say 'VERSIONS' .ShCornerman~module_version .CmApprovalDesk~module_version .CmPluginManifest~module_version .CmAuthority~module_version .CmPluginHost~module_version .CmHttpDoor~module_version
return 0

/* ==================================================================== */
suite:
  parse arg kind
  dirs = 'yesnocore'; if kind == 'own' then dirs = 'yesno'
  cfg = node('n'kind, .array~of(dirs, 'judge'), CARD)
  call putText cfg~POLICIES'/co.policy', .array~of('ID=co', 'COMPANY=Co Ltd', 'VERSION=1', 'DOMAINS=co.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=US', 'RECIPIENTS=US')~makeString('L', nl) || nl
  if kind == 'own' then call linkTo cfg, 8
  svc = up(cfg, .ShRecordedTransport~new); reg = svc~plugins
  if reg~stateOf('yesno') \== 'AVAILABLE' then say '  plugin:' reg~stateOf('yesno') reg~reasonOf('yesno')
  sid = signIn(svc, mailer, 'tom@example.test'); acc = svc~signin~resolve(sid); at = bearerOf(svc, sid)
  sidA = signIn(svc, mailer, 'ann@example.test'); accA = svc~signin~resolve(sidA); atA = bearerOf(svc, sidA)
  sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR); x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
  sidC = signIn(svc, mailer, 'cora@co.example')
  c = cfg~copy; c~LISTENPORT = 0; c~TLSCERT = work'tls.crt'; c~TLSKEY = work'tls.key'; c~LISTENWORKERS = 16; c~LISTENHOSTS = 'cornerman.rasenfalcon.com'
  li = .CmListener~new(c); if \li~start(svc) then say '  listener:' li~problem
  ck = 'cm_session='sid; ckA = 'cm_session='sidA
  if kind == 'own' then hpid = startHost('h1', '')

  /* YN03 */
  a = web('GET', '/approvals', ''); r = web('GET', '/approvals', 'cm_session='sidR); e = web('GET', '/approvals', ck)
  if a[2]~pos('type="email"') = 0 & a[3]~pos('/signin') = 0 then call bad 'YN03', 'no session' a[1]
  if r[1] \= 403 | r[2]~pos('read-only') = 0 then call bad 'YN03', 'read-only' r[1]
  if e[1] \= 200 | e[2]~pos('Nothing waits here') = 0 | e[2]~pos('Test &lt;plugin&gt; yesno') = 0 then call bad 'YN03', 'empty' e[1] e[2]~right(300)
  if e[2]~pos('cannot be asked') > 0 then do      /* the plugin gives no list at all: every page below would only wait */
    call bad 'YN11', 'no list'
    x = li~stop; li = .nil
    if kind == 'own' then x = stopHost('h1', hpid)
    return
  end
  if kind == 'core' then do
    cn = node('nn', .array~of('judge'), .nil); sn = up(cn, .ShRecordedTransport~new); sx = signIn(sn, mailer, 'x@example.test')
    v = sn~approvalsPage(sx); if \v~ok then call bad 'YN03', 'none' v~code
    else if v~value['plugins']~items \= 0 then call bad 'YN03', 'none has'
    if fileBytes(here'CornermanListener.cls')~pos('No plugin here asks for a yes or no') = 0 then call bad 'YN03', 'text'
  end

  /* YN04, YN05 */
  call waits item('w1', 'send a form', 'https://Shop.example:8443/order?x=1&y=<2>'~changeStr('<2>', '2'), 'name|Quill Marsh|note|a <script>alert(1)</script>'RLO'txt.exe'ZW'|two|line one'nl'line two|empty|')
  x = mcpT('yesno.set', jset('waiting', '{"waiting":['item('a1', 'send a letter', 'http://ann.example/', 'secret|only for ann')']}'), atA)
  p = web('GET', '/approvals', ck); pA = web('GET', '/approvals', ckA)
  do w over .array~of('send a form', 'goes to <strong>shop.example:8443</strong>', 'https://Shop.example:8443/order?x=1&amp;y=2', '<pre>name</pre><pre>Quill Marsh</pre>', 'line one'nl'line two', 'empty', 'until 2026-12-23 14:10 UTC', 'value="yes"', 'value="no"')
    if p[2]~pos(w) = 0 then call bad 'YN04', kind 'missing' w p[2]~right(900)
  end
  if p[2]~pos('only for ann') > 0 | pA[2]~pos('only for ann') = 0 | pA[2]~pos('Quill Marsh') > 0 | pA[2]~pos('not encrypted') = 0 | p[2]~pos('not encrypted') > 0 then call bad 'YN04', kind 'whose'
  if p[2]~pos('<script') > 0 | p[2]~pos('&lt;script&gt;') = 0 | p[2]~pos(RLO) > 0 | p[2]~pos(ZW) > 0 | p[2]~pos('[U+202E]') = 0 | p[2]~pos('[U+200B]') = 0 | p[2]~pos('written by a web site or a program') = 0 then call bad 'YN05', kind p[2]~right(900)
  parse value p[2] with '<h2>' part '</body>'
  parse value part with b4 'name="digest" value="' dg '"' . ; pages.kind = part~changeStr(dg, 'D')

  /* YN02 */
  ls = .CmJson~canon(svc~mcpTools(hdr(at))['tools'])
  if ls~pos('approval') > 0 | ls~pos('yesno.set') = 0 then call bad 'YN02', 'listed'
  do n over .array~of('yesno.approval_answer', 'yesno.approval_list', 'yesno.takeAnswer', 'plugin.yesno.approval_answer', 'approvals.view')
    r = svc~mcpToolCall(n, jd('id', 'w1', 'answer', 'yes'), hdr(at)); if errCode(r) \== 'NOT_FOUND' then call bad 'YN02', n errCode(r)
  end
  f = args('id', 'w1', 'answer', 'yes', 'requestId', 'R1', 'caller', '')
  do n over .array~of('PLUGIN.YESNO.APPROVAL_ANSWER', 'PLUGIN.YESNO.APPROVAL_LIST')
    r = svc~authority~gateway~mcpSession(at)~toolsCall(n, f); if r~ok then call bad 'YN02', 'mcp door' n r~code
    r = svc~authority~gateway~mcp(n, f, at, ''); if r~ok then call bad 'YN02', 'gateway' n r~code
    /* and with the action mapped there on purpose, the ceiling of that door still refuses the method */
    m = 'TAKEANSWER'; if n~right(4) == 'LIST' then m = 'LISTWAITING'
    pr = svc~authority~probe(.CmRoles~MCP, 'mcp', 'PROBE.X', 'P_YESNO', m)~session(at, 'mcp')~toolsCall('PROBE.X', .directory~new); if pr~ok | pr~code == 'SECURED_ACTION_HANDLED' then call bad 'YN02', 'ceiling' pr~code
  end
  r = svc~authority~gateway~web('PLUGIN.YESNO.APPROVAL_LIST', args('requestId', 'R2'), at, ''); if r~ok then call bad 'YN02', 'bearer on the web door' r~code
  mk = svc~makeProgramKey('p', 'yesno', '9', sid); if mk~ok then call bad 'YN02', 'a program key'
  if runs() \== '' then call bad 'YN02', 'ran' runs()

  /* YN10 */
  yes = form(p[2], 'yes')
  a = web('POST', '/approvals', ck, yes, 'https://evil.example'); b = web('POST', '/approvals', ck, yes, 'none'); c = web('GET', '/approvals?'yes, ck)
  if a[1] \= 403 | b[1] \= 403 | runs() \== '' then call bad 'YN10', a[1] b[1] c[1] runs()
  a = web('POST', '/approvals', '', yes); if runs() \== '' then call bad 'YN10', 'no session' a[1]

  /* YN09 */
  no = 0
  a = web('POST', '/approvals', ck, yes~changeStr('id=w1', 'id=w9')); if a[1] \= 400 | a[2]~pos('Nothing was done') = 0 then call bad 'YN09', 'not shown' a[1]
  a = web('POST', '/approvals', ckA, yes); if a[1] \= 400 then call bad 'YN09', 'another person' a[1]
  a = web('POST', '/approvals', ck, form(pA[2], 'yes')); if a[1] \= 400 then call bad 'YN09', 'id of another person' a[1]
  call waits item('w1', 'send a form', 'https://other.example/', 'name|Tom')
  p2 = web('GET', '/approvals', ck); a = web('POST', '/approvals', ck, yes); if a[1] \= 400 | a[2]~pos('changed since') = 0 then call bad 'YN09', 'changed' a[1]
  call waits item('w2', 'send a form', 'https://shop.example/', 'a|b', '2026-12-23T14:01:00Z')
  p2 = web('GET', '/approvals', ck); clock~fixed = clock~fixed + .TimeSpan~fromSeconds(61); a = web('POST', '/approvals', ck, form(p2[2], 'yes')); if a[1] \= 400 | a[2]~pos('time for it was over') = 0 then call bad 'YN09', 'expired' a[1] a[2]~right(400)
  if a[2]~pos('value="yes"') > 0 then call bad 'YN09', 'an expired one is shown'
  call waits item('w3', 'send a form', 'https://shop.example/', 'a|b', '2026-12-23T14:50:00Z')
  p2 = web('GET', '/approvals', ck); clock~fixed = clock~fixed + .TimeSpan~fromSeconds(901); a = web('POST', '/approvals', ck, form(p2[2], 'yes')); if a[1] \= 400 | a[2]~pos('too old') = 0 then call bad 'YN09', 'old page' a[1]
  if runs() \== '' then call bad 'YN09', 'reached the plugin' runs()
  clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)

  /* YN06 */
  many = 'f|v'; do i = 2 to 201; many = many'|f'i'|v'; end
  k = 0
  do t over .array~of(item('u1', 'x', 'javascript:alert(1)', 'a|b'), item('u2', 'x', 'https://shop.example@evil.example/', 'a|b'), item('u3', 'x', 'https://sh\\op.example/', 'a|b'), item('u4', 'x', 'https://shöp.example/', 'a|b'), item('u5', 'x', '', 'a|b'), item('u6', 'x', 'https://shop.example/', many), item('u7', 'x', 'https://shop.example/', 'a|'copies('v', 4001)), item('u8', 'x', 'https://shop.example/', 'a|b', '2026-12-23T15:00:01Z'), item('u9', 'x', 'https://shop.example/', 'a|b', 'soon'), item('u10', '', 'https://shop.example/', 'a|b'), '{"id":"u11","what":"x","address":"https://shop.example/","expires":"2026-12-23T14:10:00Z"}', '{"id":"u12","what":"x","address":"https://shop.example/","expires":"2026-12-23T14:10:00Z","fields":[{"name":"a","value":5}]}', item('u13', 'x', 'https:///path', 'a|b'), item('u15', 'x', 'ftp://shop.example/', 'a|b'), item('u16', 'x', 'file://shop.example/a', 'a|b'), item('u14', 'x', 'https://shop.example:99999999/', 'a|b'))
    k = k + 1
    call waits t
    p2 = web('GET', '/approvals', ck)
    if p2[1] \= 200 | p2[2]~pos('cannot be approved') = 0 | p2[2]~pos('value="yes"') > 0 | p2[2]~pos('value="no"') = 0 then call bad 'YN06', 'thing' k p2[1]
    a = web('POST', '/approvals', ck, form(p2[2], 'no')~changeStr('answer=no', 'answer=yes')); if a[1] \= 400 | a[2]~pos('cannot be approved') = 0 then call bad 'YN06', 'yes to' k a[1]
  end
  do t over .array~of(item('', 'x', 'https://shop.example/', 'a|b'), item('a b', 'x', 'https://shop.example/', 'a|b'), item(copies('i', 65), 'x', 'https://shop.example/', 'a|b'), '"text"', item('t1', 'x', 'https://shop.example/', 'a|b')','item('t1', 'y', 'https://shop.example/', 'a|b'))
    call waits t
    p2 = web('GET', '/approvals', ck)
    if p2[1] \= 200 | p2[2]~pos('cannot be approved') = 0 then call bad 'YN06', 'id' t~left(40) p2[1]
    if t~pos('"t1"') = 0 then if p2[2]~pos('<form') > 0 then call bad 'YN06', 'a form for no id' t~left(40)
  end
  do t over .array~of('[]', '{"waiting":5}', '"x"')
    x = mcpT('yesno.set', jset('waiting', t), at); p2 = web('GET', '/approvals', ck); if p2[1] \= 200 | p2[2]~pos('cannot be asked') = 0 then call bad 'YN06', 'list' t p2[1]
  end
  call waits item('s1', 'x', 'https://[2001:db8::1]:8443/a', 'a|'copies('v', 4000), '2026-12-23T15:00:00Z')
  p2 = web('GET', '/approvals', ck); if p2[2]~pos('value="yes"') = 0 | p2[2]~pos('[2001:db8::1]:8443') = 0 then call bad 'YN06', 'a sound one at the limits'
  call waits item('s2', 'x', 'https://shop.example/', 'a|'copies('cf80'x, 4000)); p2 = web('GET', '/approvals', ck); if p2[2]~pos('value="yes"') = 0 | p2[2]~pos('(4000 characters)') = 0 then call bad 'YN06', '4000 Greek letters'
  call waits item('s3', 'x', 'https://shop.example/', 'a|'copies('cf80'x, 4001)); p2 = web('GET', '/approvals', ck); if p2[2]~pos('value="yes"') > 0 then call bad 'YN06', '4001 Greek letters'
  if runs() \== '' then call bad 'YN06', 'reached the plugin' runs()

  /* YN07, YN08, YN14, YN15: the allowance is used up by now */
  used0 = svc~usagePage(sid)~value['usedWlu']
  x = svc~broker~allowance~charge(acc~TENANT, 'FILL', 'fill', .array~of(.array~of('YESNO.WORK', 100)))
  full = svc~usagePage(sid)~value['usedWlu']; blocked = mcpT('yesno.get', '{"name":"runs"}', at)
  if blocked~pos('ALLOWANCE_USED') = 0 then call bad 'YN15', 'not used up' full blocked~left(200)
  reached = ''
  call waits item('y1', 'send a form', 'https://shop.example/buy', 'card|kept-secret-value')','item('n1', 'send another', 'https://shop.example/no', 'a|b')
  p2 = web('GET', '/approvals', ck); y1 = form(p2[2], 'yes', 'y1'); n1 = form(p2[2], 'no', 'n1')
  a = web('POST', '/approvals', ck, y1); b = web('POST', '/approvals', ck, n1)
  if a[1] \= 200 | a[2]~pos('It was sent') = 0 | b[1] \= 200 | b[2]~pos('It was not sent') = 0 | runs() \== 'y1 yes;n1 no;' then call bad 'YN07', a[1] b[1] runs() a[2]~right(400)
  if a[2]~pos('<b>') > 0 | a[2]~pos('[U+202E]') = 0 then call bad 'YN05', 'the detail'
  a2 = web('POST', '/approvals', ck, y1); b2 = web('POST', '/approvals', ck, y1~changeStr('answer=yes', 'answer=no')); c2 = web('POST', '/approvals', ck, n1~changeStr('answer=no', 'answer=yes'))
  if a2[2] \== a[2] | b2[1] \= 400 | b2[2]~pos('answered this already') = 0 | c2[1] \= 400 | runs() \== 'y1 yes;n1 no;' then call bad 'YN08', a2[1] b2[1] c2[1] runs()
  p3 = web('GET', '/approvals', ck); if p3[2]~pos('value="no"') = p3[2]~lastPos('value="no"') & p3[2]~countStr('value="yes"') = 1 then nop; else call bad 'YN08', 'the page offers the other answer'
  if svc~usagePage(sid)~value['usedWlu'] \== full then call bad 'YN15', 'charged' full svc~usagePage(sid)~value['usedWlu']
  jr = fileBytes(cfg~ROOT'/plugins_data/'acc~TENANT'/_journal.log'); dg = field(y1, 'digest'); dn = field(n1, 'digest')
  if jr~countStr('APPROVAL yesno yes' dg) \= 1 | jr~countStr('APPROVAL yesno no' dn) \= 1 | dg~length \= 64 then call bad 'YN14', 'journal' jr~right(400)
  do s over .array~of('GONE|no longer waited', 'FAILED|did not work', 'junk|outcome is not known', 'die|outcome is not known')
    parse var s how '|' says
    call waits item('z'how, 'x', 'https://shop.example/', 'a|b'); call note 'how', how
    p2 = web('GET', '/approvals', ck); z = form(p2[2], 'yes'); n0 = runs(); a = web('POST', '/approvals', ck, z); b = web('POST', '/approvals', ck, z)
    if a[2]~pos(says) = 0 | b[2]~pos(says) = 0 | runs() \== n0'z'how 'yes;' then call bad 'YN07', how a[1] a[2]~right(300) runs()
  end
  call note 'how', ''

  /* YN13 */
  svc~broker~allowance~book~rated~empty      /* the tools may run again */
  a = svcTool('yesno.wants', '{"code":"NEEDS_APPROVAL"}'); b = svcTool('yesno.wants', '{"code":"DONE"}')
  if a~pos('"cornerman/approvals":"The user can say yes or no at 'site'/approvals') = 0 | a~pos('evil') > 0 | b~pos('cornerman/approvals') > 0 | b~pos('evil') > 0 then call bad 'YN13', a~left(500) '|' b~left(300)

  /* YN16 */
  pc = web('GET', '/approvals', 'cm_session='sidC); x = reg~setEnabled('co', 'yesno', .false); pd = web('GET', '/approvals', 'cm_session='sidC)
  xc = svc~signin~resolve(sidC); a = svc~answerApproval('yesno', 'w1', 'x', 'yes', sidC); b = svc~approvalsOf('yesno', sidC)
  if pc[2]~pos('yesno') = 0 | pd[2]~pos('yesno') > 0 | codeOf(a) \== 'NOT_ENABLED' | codeOf(b) \== 'NOT_ENABLED' then call bad 'YN16', pc[1] pd[1] codeOf(a) codeOf(b) pd[2]~right(300)

  /* YN11, YN12 */
  if kind == 'own' then call slowly
  else do      /* in the core nothing may wait: a list that ends with a fault is named and the page stands */
    call note 'listhow', 'die'; p2 = web('GET', '/approvals', ck); if p2[1] \= 200 | p2[2]~pos('cannot be asked just now') = 0 then call bad 'YN11', 'core' p2[1]
    call note 'listhow', ''
  end
  lg = logText(cfg)
  if kind == 'own' then lg = lg || fileBytes(work'h1/logs/host.log')
  do s over .array~of('shop.example', 'kept-secret', 'Quill Marsh', ' y1', 'ann.example', dg, 'evil')
    if lg~pos(s) > 0 then call bad 'YN14', kind 'the log has' s
  end
  if lg~pos('approval plugin yesno yes SENT') = 0 then call bad 'YN14', 'no line'
  x = li~stop; li = .nil
  if kind == 'own' then x = stopHost('h1', hpid)
  return

slowly:
  /* a tool call of 4 seconds runs; the list comes all the same */
  o = start('', '', '', '', '/mcp', 'yesno.slow', '{"seconds":"4"}', at); call pumpFor 1
  call waits2 item('q1', 'x', 'https://shop.example/', 'a|b')
  x = time('R'); p2 = web('GET', '/approvals', ck); t = time('E')
  if p2[2]~pos('Nothing waits') = 0 & p2[2]~pos('Wants to') = 0 | t > 2.5 | .File~new(o'.done')~exists then call bad 'YN11', 'beside a tool' t p2[2]~right(200)
  x = finish(o)
  /* a list that takes 40 seconds; others are served, and the page comes with the other plugin's part */
  call note 'listhow', 'sleep 3'
  o = goWeb('GET', '/approvals', ck); call pumpFor .5; worst = 0
  do 5; x = time('R'); h = web('GET', '/health', ''); worst = max(worst, time('E')); end
  if worst > 1.5 | .File~new(o'.done')~exists then call bad 'YN11', 'others wait' worst
  r = waitWeb(o); if r[2]~pos('Wants to') = 0 & r[2]~pos('Nothing waits') = 0 then call bad 'YN11', 'three seconds' r[1] r[2]~right(300)
  call note 'listhow', ''
  /* an answer that takes longer than the link's 8 seconds */
  call waits item('l1', 'x', 'https://shop.example/', 'a|b'); call note 'how', 'sleep 10'
  p2 = web('GET', '/approvals', ck); l1 = form(p2[2], 'yes'); n0 = runs()
  a = web('POST', '/approvals', ck, l1); if a[1] \= 200 | a[2]~pos('may have gone out already') = 0 | a[2]~pos('Ask for the outcome') = 0 then call bad 'YN12', 'late' a[1] a[2]~right(300)
  call pumpFor 3
  b = web('POST', '/approvals', ck, form(a[2], 'yes')); c = runs()
  if b[2]~pos('It was sent') = 0 | c \== n0'l1 yes;' then call bad 'YN12', 'asked again' b[1] b[2]~right(300) c
  call note 'how', ''
  /* the host is gone */
  x = stopHost('h1', hpid); call pumpFor .5
  x = time('R'); p2 = web('GET', '/approvals', ck); t = time('E'); if p2[1] \= 200 | p2[2]~pos('cannot be asked just now') = 0 | t > 16 then call bad 'YN11', 'gone' p2[1] t
  src = fileBytes(here'CornermanPlugins.cls'); if src~pos('d["most"] = 15') = 0 | fileBytes(here'CornermanAsk.cls')~pos('min(now["most"], now["seconds"])') = 0 then call bad 'YN11', 'the limit'
  return

bad:
  parse arg bid, btext
  fails.bid = fails.bid '['kind btext']'
  return

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  address system 'pkill -f "'work'h[0-9x].conf"'
  exit 1

/* ------------------------------------------------------------------ */
item: procedure
  /* one thing that waits, as JSON; fields: name|value|name|value */
  use arg id, what, address, fields, expires = '2026-12-23T14:10:00Z'
  fs = ''
  a = fields~makeArray('|')
  do i = 1 to a~items by 2
    v = ''; if i < a~items then v = a[i + 1]
    fs = fs',{"name":'.CmJson~quote(a[i])',"value":'.CmJson~quote(v)'}'
  end
  return '{"id":'.CmJson~quote(id)',"what":'.CmJson~quote(what)',"address":'.CmJson~quote(address)~changeStr('\\\\', '\\')',"expires":"'expires'","fields":['fs~substr(2)']}'

jset: procedure
  use arg name, text
  return '{"name":"'name'","text":'.CmJson~quote(text)'}'

/* the plugin's own store, past the allowance and the doors: in the core by its file, in the other MI by the host's */
note: procedure expose svc acc clock kind work
  use arg name, text
  x = storeOf()~put(name, text)
  return

storeOf: procedure expose svc acc clock kind work
  root = svc~plugins~contextFor(svc~plugins~manifestOf('yesno'), acc, 'R0')
  if kind == 'core' then return root~store('notes')
  return .CmPluginStore~new(work'h1/state/plugins_data/'acc~TENANT'/yesno/notes', 'notes', clock, svc~plugins)

waits: procedure expose svc acc clock kind work
  use arg items
  x = storeOf()~put('waiting', '{"waiting":['items']}')
  return

waits2: procedure expose svc acc clock kind work
  use arg items
  x = storeOf()~put('waiting', '{"waiting":['items']}')
  return

runs: procedure expose svc acc clock kind work
  t = storeOf()~get('runs')
  if t == .nil then return ''
  return t

mcpT: procedure expose work li webN lastO
  use arg tool, argJson, at
  return mcp(tool, argJson, at)

svcTool: procedure expose work li webN lastO at
  use arg tool, argJson
  return mcp(tool, argJson, at)

form: procedure
  /* the form of a page with this answer, as a browser sends it; id: which thing */
  use arg page, answer, id = ''
  t = page
  do while t~pos('<form method="post" action="/approvals">') > 0
    parse var t '<form method="post" action="/approvals">' f '</form>' t
    if f~pos('value="'answer'"') = 0 then iterate
    if id \== '' then if f~pos('name="id" value="'id'"') = 0 then iterate
    parse var f 'name="plugin" value="' p '"' . 'name="id" value="' i '"' . 'name="digest" value="' d '"'
    return 'plugin='p'&id='i'&digest='d'&answer='answer
  end
  return 'plugin=yesno&id=none&digest=none&answer='answer

codeOf: procedure
  use arg r
  if r~isA(.WireUIResult) then return r~code
  return r~class~id

field: procedure
  use arg f, name
  parse value '&'f'&' with ('&'name'=') v '&'
  return v

tryManifest: procedure expose work holdDir here bridge cp hp LKEY nl mailer clock tryN
  /* the plugin with one change in its manifest, or one in its code (from|to), signed again; the state, and the reason */
  use arg dir, a, b, code = ''
  if \var('TRYN') then tryN = 0
  tryN = tryN + 1
  c = node('ot'tryN, .array~of(dir), .nil, 'US', a, b)
  if code \== '' then do
    parse var code c1 '|' c2
    p = c~PLUGINS'/'dir'/'; old = fileBytes(p'YesnoSurface.cls'); neu = old~changeStr(c1, c2); call putText p'YesnoSurface.cls', neu
    call putText p'cornerman.plugin.json', fileBytes(p'cornerman.plugin.json')~changeStr(.SHA256~new(old)~digest~lower, .SHA256~new(neu)~digest~lower)
    key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
    call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(.array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=yesno version=0.1 manifest='.SHA256~new(fileBytes(p'cornerman.plugin.json'))~digest~lower 'dir='dir 'default=ON'), key)
  end
  s = up(c, .ShRecordedTransport~new)
  return s~plugins~stateOf('yesno') s~plugins~reasonOf('yesno')

goWeb: procedure expose work li site webN
  use arg verb, path, cook
  webN = webN + 1; o = work'web'webN
  address system '(curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -H "Cookie: 'cook'"' site || path'; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  return o

waitWeb: procedure expose li
  use arg o
  return finish(o)

linkTo: procedure expose work cp hp LKEY nl
  use arg c, secs
  c~PLUGINLINKS = c~ROOT'.links'
  call putText c~PLUGINLINKS, '# test'nl'LINK id=yesno to=127.0.0.1:'hp 'listen=127.0.0.1:'cp 'seconds='secs || nl'LIMIT id=yesno steps=5 bytes=9'nl'LIMIT id=yesno tenant=Tnobody steps=1'nl'LIMIT id=judge steps=3'nl
  call putText c~PLUGINLINKS, fileBytes(c~PLUGINLINKS)~changeStr('steps=5', 'steps=7')
  call putText c~SECRETS'/link-yesno.key', LKEY || nl
  return

startHost: procedure expose work here LKEY sha cp hp nl bridge
  /* the host program as an operator starts it; answers its pid.  more: lines that replace */
  use arg name, more
  address system 'mkdir -p "'work || name'"; rm -f "'work || name'.out"'
  call putText work'link.key', LKEY || nl
  d = .directory~new
  do l over ('id=yesno'nl'manifest='sha || nl'plugins='here'tests/approvals/fixtures'nl'dir=yesno'nl'root='work || name'/state'nl'key='work'link.key'nl'zone=US'nl'listen=127.0.0.1:'hp || nl'to=127.0.0.1:'cp || nl'logs='work || name'/logs'nl'cryptobridge='bridge || nl || more)~makeArray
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

pumpFor: procedure expose li
  use arg secs
  x = time('R'); do until time('E') >= secs; n = li~pump(.05); end
  return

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

mcp: procedure expose work li webN lastO
  use arg tool, argJson, at
  r = finish(start('', '', '', '', '/mcp', tool, argJson, at))
  return r[2]~changeStr('\"', '"')

node: procedure expose work holdDir here bridge
  use arg name, plugs, lines = .nil, where = 'US', a = '', b = ''
  c = config(name, where)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/questions/fixtures/." "'here'tests/approvals/fixtures/." "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    f = c~PLUGINS'/'d'/cornerman.plugin.json'
    if a \== '' then call putText f, fileBytes(f)~changeStr(a, b)
    id = d; if d == 'yesnocore' then id = 'yesno'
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
  cmd = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -X' verb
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
  do i = 1 to 900 until .File~new(o'.done')~exists; n = li~pump(.05); end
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
