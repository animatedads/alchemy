/* unit_vendorrules.rex -- dev32: requests by the vendors' published rules, against the sealed expectations
 * VR01-VR11 (tests/vendorrules/expected.txt and addendum1.txt, REQ-00014221).  PV11 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/with_crypto.rex tests/unit_vendorrules.rex WORKDIR HOLDPKG BRIDGE
 * The provider is tests/vendorrules_fixture.rex on 127.0.0.1.  Every key and certificate is scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil; fixPids = ''
t2 = holdDir'tests/test2_haiku/'
KEY = 'VENDORTEST-0123456789-NOT-REAL'
ask = 'Does S add anything beyond the verdict of A?'
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
pki = work'pki'
address system 'mkdir -p "'pki'" "'work'live"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=good Test CA" -keyout "'pki'/good-ca.key" -out "'pki'/good-ca.pem"'
call cert 'good', 'good', 'localhost'

cfg = config('n1', 0)
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = pki'/good-ca.pem'; cfg~OUTSIDETIMEOUT = 20
mailer = .ShRecordedMailer~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 12, 0, 0)
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, clock)
sid = signIn(svc, mailer, 'tom@example.test'); tenant = svc~signin~resolve(sid)~TENANT
all = .array~of('anthropic', 'openai', 'xai', 'deepseek')
do p over all; svc~vault~store(tenant, p, KEY, '1.00', '50.00'); end
call stuck sid
port = provider()
prov = svc~broker~providers
prov~provider('anthropic')~URL = 'https://localhost:'port'/v1/messages'
do p over .array~of('openai', 'xai'); prov~provider(p)~URL = 'https://localhost:'port'/v1/responses'; end
prov~provider('deepseek')~URL = 'https://localhost:'port'/chat/completions'
svc~outside(.CmEgress~new(cfg))
sys = svc~broker~SYSTEM

/* ---- one whole reply from each provider ---- */
call mode 'OK'
q. = ''; s. = ''; b. = ''
do p over all
  q.p = prep(p); s.p = go(q.p['quoteId']); b.p = lastBody()
  h.p = fileBytes(work'live/headers')
end
a = 'anthropic'; o = 'openai'; x = 'xai'; d = 'deepseek'
m = b.a['messages']
ok = b.a['system'] == sys & sys \== '' & m~items = 1
if ok then ok = m[1]['role'] == 'user' & m[1]['content'] == q.a['packet']
call report 'VR01', ok, m~items
ok = h.a~pos('anthropic-version: 2026-10-21') > 0 & h.a~pos('authorization: Bearer' KEY) > 0
do f over .array~of('temperature', 'top_p', 'top_k'); if b.a~hasIndex(f) then ok = .false; end
call report 'VR02', ok, h.a~changeStr(KEY, 'KEY')
/* the fixture's own rules bite: an old-shaped request, one without a version, one without system */
old = '{"model":"m","max_tokens":9,"messages":[{"role":"system","content":"s"},{"role":"user","content":"u"}]}'
good = '{"model":"m","max_tokens":9,"system":"s","messages":[{"role":"user","content":"u"}]}'
bare = '{"model":"m","max_tokens":9,"messages":[{"role":"user","content":"u"}]}'
v = 'anthropic-version: 2026-10-21'
codes = raw(old, v) raw(good, 'x-none: 1') raw(bare, v) raw(good, v)
ok = codes == '400 400 400 200' & s.a['status'] == 'SENT' & s.a['text'] == 'A whole reply.' & s.a['costUsd'] > 0
call report 'VR03', ok, codes s.a['status'] s.a['outcome']
ok = .true
do p over .array~of(o, x)
  if keys(b.p) \== 'input instructions max_output_tokens model store' | b.p['instructions'] \== sys | b.p['input'] \== q.p['packet'] then ok = .false
end
m = b.d['messages']
if keys(b.d) \== 'max_tokens messages model' | m~items \= 2 then ok = .false
else if m[1]['role'] \== 'system' | m[1]['content'] \== sys | m[2]['role'] \== 'user' | m[2]['content'] \== q.d['packet'] then ok = .false
do p over .array~of(o, x, d); if s.p['status'] \== 'SENT' then ok = .false; end
call report 'VR04', ok, keys(b.o) '|' keys(b.x) '|' keys(b.d) '|' s.o['status'] s.x['status'] s.d['status']

/* ---- VR05: the limit and the estimate ---- */
res = ''
do p over all
  want = 2000; if p == a | p == o then want = 16000
  sent = b.p['max_output_tokens']; if sent == .nil then sent = b.p['max_tokens']
  pk = q.p['packet']; tin = (sys~length + pk~length + 3) % 4
  if sent \= want | q.p['maxOutputTokens'] \= want | q.p['estimatedCostUsd'] \= prov~estimate(p, q.p['model'], tin, want) then res = res '['p sent q.p['maxOutputTokens'] q.p['estimatedCostUsd']']'
end
g = prep(a, 777); r = go(g['quoteId'])
if g['maxOutputTokens'] \= 777 | lastBody()['max_tokens'] \= 777 then res = res '[given]'
bad = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', a, 'maxOutputTokens', '0'), sid)
if bad~ok | bad~code \== 'INVALID_ARGUMENT' then res = res '[zero]'
call report 'VR05', res == '', res

/* ---- VR06-VR09: how a reply ended ---- */
res6 = ''; res7 = ''
do p over .array~of(a, o)
  call mode 'CUT'; r = go(prep(p)['quoteId'])
  if \(r['status'] == 'SENT' & r['outcome'] == 'CUT_SHORT' & r['costUsd'] > 0 & r['text'] == 'Half a rep' & r['note']~pos('not whole') > 0) then res6 = res6 '['p flat(r)~left(300)']'
  call mode 'EMPTY'; r = go(prep(p)['quoteId'])
  if \(r['status'] == 'SENT' & r['outcome'] == 'CUT_SHORT' & r['costUsd'] > 0 & r['text'] == '' & r['note']~pos('before it wrote any text') > 0 & r['note']~pos('maxOutputTokens') > 0) then res7 = res7 '['p flat(r)~left(300)']'
end
call report 'VR06', res6 == '', res6
call report 'VR07', res7 == '', res7
call mode 'REFUSE'; r = go(prep(a)['quoteId'])
call report 'VR08', r['status'] == 'SENT' & r['outcome'] == 'REFUSED' & r['costUsd'] > 0, r['status'] r['outcome']
ok = .true
do p over all; if s.p~hasIndex('outcome') then ok = .false; end
call report 'VR09', ok

/* ---- VR10: prices, by the sum for a million tokens of each kind ---- */
now = clock~now
ok = prov~provider(a)~DEFAULT == 'claude-opus-5-6' & q.a['model'] == 'claude-opus-5-6'
do row over .array~of('claude-opus-5-6 4 0.20 20', 'claude-sonnet-5-6 2 0.10 10', 'claude-opus-5-5 4 0.20 20', 'claude-sonnet-5-5 2 0.10 10')
  parse var row id pin pc pout
  if prov~cost(a, id, 1000000, 0, 0, now) \= pin | prov~cost(a, id, 1000000, 1000000, 0, now) \= pc | prov~cost(a, id, 0, 0, 1000000, now) \= pout then ok = .false
end
call report 'VR10', ok, prov~provider(a)~DEFAULT

/* ---- VR11: the node's facts with the two lines ---- */
any = sign('any', 'ANY'); glob = sign('any', 'GLOBAL'); fresh = sign('new', 'GLOBAL')
ok = any~word(1) = 0 & any~word(2) \== 'none' & glob~word(1) = 1 & glob~word(2) == any~word(2) & fresh~word(1) = 1 & fresh~word(2) == 'none'
call report 'VR11', ok, any '|' glob '|' fresh

call stopAll
say 'VERSIONS' .ShCornerman~module_version .ShServiceBroker~module_version .ShServiceBroker~module_lastChanged .ShProviders~module_version .ShProviders~module_lastChanged      /* PV11 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  call stopAll
  exit 1

/* ------------------------------------------------------------------ */
stopAll: procedure expose fixPids
  do p over fixPids~space~makeArray(' ')
    if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
  end
  return

provider: procedure expose work here pki httpsBridge fixPids
  dir = work'live'
  call putText dir'/mode', 'OK' || '0a'x
  ready = work'fix.ready'
  address system 'rexx "'here'tests/vendorrules_fixture.rex" "'pki'/good.crt" "'pki'/good.key" "'ready'" "'dir'" "'httpsBridge'" > "'work'fix.log" 2>&1 & echo $! > "'work'fix.pid"'
  do i = 1 to 200 while \.File~new(ready)~exists; call SysSleep 0.1; end
  fixPids = linein(work'fix.pid')
  if \.File~new(ready)~exists then do; say 'provider did not start:' fileBytes(work'fix.log'); return 0; end
  return linein(ready)

mode: procedure expose work
  use arg line
  call putText work'live/mode', line || '0a'x
  return

prep: procedure expose svc ask sid
  /* a confirmed quote */
  use arg p, limit = ''
  a = args('sessionId', 's3', 'ask', ask, 'provider', p)
  if limit \== '' then a['maxOutputTokens'] = limit
  r = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', a, sid)
  if \r~ok then do; say '  prepare:' p r~code r~detail; return .directory~new; end
  c = svc~confirmOpinion(r~value['quoteId'], sid)
  return r~value

go: procedure expose svc sid
  /* send, and wait for the outcome as a node without a listener does; answers the status */
  use arg id
  r = call1('OPINION.SEND', id, sid)
  if \r~ok then say '  send:' r~code r~detail
  do i = 1 to 400
    n = svc~outsideTick
    v = call1('OPINION.STATUS', id, sid)~value
    if v['status'] \== 'DISPATCHED' then return v
    call SysSleep 0.05
  end
  return v

lastBody: procedure expose work
  return .json~fromJSON(fileBytes(work'live/body'))

raw: procedure expose work port pki KEY
  /* the fixture asked directly, to show that its rules bite */
  use arg body, header
  call putText work'raw.json', body
  address system 'curl --noproxy "*" -s -m 20 --cacert "'pki'/good-ca.pem" -o /dev/null -w "%{http_code}" -H "content-type: application/json" -H "authorization: Bearer x" -H "'header'" --data-binary "@'work'raw.json" https://localhost:'port'/v1/messages' with output stem o.
  return o.1

keys: procedure
  use arg d
  return d~allIndexes~sort~makeString('L', ' ')

sign: procedure expose work here
  /* sign facts/newyork1.facts with two model lines in a scratch node; answers the exit code and the book's sha */
  use arg name, countries
  sec = work'sec'name
  if \.File~new(sec)~exists then do
    address system 'mkdir -p "'sec'" "'work'log'name'"; chmod 700 "'sec'"'
    x = .ShKeyVault~writeMasterFile(sec'/zone.key')
    address system 'chmod 600 "'sec'/zone.key"'
  end
  nl = '0a'x
  t = fileBytes(here'facts/newyork1.facts') || nl || 'secrets='sec || nl || 'logs='work'log'name || nl
  t = t || 'model=openai' countries 'scratch evidence' || nl || 'model=anthropic' countries 'scratch evidence' || nl
  call putText work'my.facts', t
  /* dev33: from a scratch checkout with this package under its own name.  A build machine unpacks it under another name
     and holds only published versions; the script then took the kit of the version before. */
  root = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
  if root == '' then root = here'../..'
  pkgName = 'oorexx_cornerman_v'linein(here'VERSION.txt')~strip; call lineout here'VERSION.txt'
  co = work'checkout'
  if \.File~new(co)~exists then do
    address system 'mkdir -p "'co'/packages"; for p in "'root'"/packages/*; do ln -s "$(cd "$p" && pwd)" "'co'/packages/"; done; rm -f "'co'/packages/'pkgName'"; ln -s "$(cd "'here'" && pwd)" "'co'/packages/'pkgName'"'
  end
  address system 'rexx "'co'/packages/'pkgName'/tools/cornerman_books_node.rex" "'work'my.facts" --repo "'co'" --yes > "'work'sign.out" 2>&1'
  code = rc
  if \.File~new(sec'/zone.book')~exists then return code 'none'
  return code .SHA256~new(fileBytes(sec'/zone.book'))~digest~lower

cert: procedure expose pki
  use arg name, ca, host
  call putText pki'/'name'.ext', 'subjectAltName=DNS:'host || '0a'x
  call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN='host'" -keyout "'pki'/'name'.key" -out "'pki'/'name'.csr"'
  call sh 'openssl x509 -req -in "'pki'/'name'.csr" -CA "'pki'/'ca'-ca.pem" -CAkey "'pki'/'ca'-ca.key" -CAcreateserial -days 2 -extfile "'pki'/'name'.ext" -out "'pki'/'name'.crt"'
  return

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

call1: procedure expose svc
  use arg op, id, s
  return svc~dispatch('SLEEPERHOLD.'op, args('quoteId', id), s)

settle: procedure expose svc li
  /* pump the listener as the node does until the quote is no longer DISPATCHED; answers its status */
  use arg id, s
  do i = 1 to 1200
    v = call1('OPINION.STATUS', id, s)~value
    if v['status'] \== 'DISPATCHED' then return v
    n = li~pump(.05)
  end
  return v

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

flat: procedure
  use arg d
  if d == .nil then return ''
  t = ''
  do k over d~allIndexes; t = t k'='d[k]~string; end
  return t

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
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', .CmTestZones~placed('xai openai anthropic google deepseek mistral'))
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

::requires "CornermanService.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "CornermanSelfTest.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
