/* unit_outside.rex -- dev30: second opinions that reach the provider (outside=LIVE), against the sealed
 * expectations OU01-OU17 (tests/outside/expected.txt, REQ-00014147).  PV09 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/with_crypto.rex tests/unit_outside.rex WORKDIR HOLDPKG BRIDGE
 * The provider is tests/outside_fixture.rex on 127.0.0.1.  Every key and certificate is made in scratch for this run.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil
t2 = holdDir'tests/test2_haiku/'
fx = here'tests/opinion/fixtures/xai_responses.json'
KEY = 'xai-OUTSIDETEST-0123456789-NOT-REAL'
ask = 'Does S add anything beyond the verdict of A?'
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
fixN = 0; fixPids = ''

/* ---- scratch certificates: the provider's CA, another CA, and a name that does not match ---- */
pki = work'pki'
address system 'mkdir -p "'pki'"'
do ca over .array~of('good', 'other')
  call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN='ca' Test CA" -keyout "'pki'/'ca'-ca.key" -out "'pki'/'ca'-ca.pem"'
end
call cert 'good', 'good', 'localhost'
call cert 'other', 'other', 'localhost'
call cert 'name', 'good', 'provider.example.test'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=localhost -addext "subjectAltName=DNS:localhost"'
address system 'chmod 600 "'work'tls.key"'

/* ---- one MAIN service with two signed-in people, each with a stuck session ---- */
cfg = config('n1', 0)
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = pki'/good-ca.pem'; cfg~OUTSIDETIMEOUT = 5
mailer = .ShRecordedMailer~new
recorded = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 1, 0, 0)
svc = .ShCornerman~new(cfg, mailer, recorded, clock)
sid = signIn(svc, mailer, 'tom@example.test'); tenant = svc~signin~resolve(sid)~TENANT
sid2 = signIn(svc, mailer, 'ann@example.test'); tenant2 = svc~signin~resolve(sid2)~TENANT
svc~vault~store(tenant, 'xai', KEY, '1.00', '10.00')
svc~vault~store(tenant2, 'xai', KEY, '1.00', '10.00')
call stuck sid
call stuck sid2
xai = svc~broker~providers~provider('xai')

/* ---- a SYNC send first, with the same answer, to compare with (OU06) ---- */
q0 = quote(sid)
recorded~queue(fileBytes(fx))
r0 = call1('OPINION.SEND', q0, sid)
st0 = call1('OPINION.STATUS', q0, sid)~value

/* ---- OU01 ---- */
svc~outside('OFF')
p1 = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), sid)
s1 = call1('OPINION.SEND', q0, sid)
st1 = call1('OPINION.STATUS', q0, sid)
cmdSrc = fileBytes(here'cornerman.rex')
ok = r0~ok & r0~code == 'SENT' & \p1~ok & p1~code == 'OUTSIDE_OFF' & \s1~ok & s1~code == 'OUTSIDE_OFF' & st1~ok & st1~value['status'] == 'SENT'
ok = ok & cmdSrc~pos('outsideWay = "OFF"') > 0 & cmdSrc~pos('svc~outside(outsideWay)') > cmdSrc~pos('outsideWay = "OFF"')
call report 'OU01', ok, r0~code p1~code s1~code st1~code

/* ---- a live provider ---- */
port = provider('good')
xai~URL = 'https://localhost:'port'/v1/responses'
eg = .CmEgress~new(cfg)
svc~outside(eg)
say 'egress problem ['eg~problem'] provider port' port

/* ---- OU03, OU04: a 3 second answer, with the listener serving others meanwhile ---- */
lc = cfg~copy
lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'localhost'
li = .CmListener~new(lc)
up = li~start(svc)
call mode 'OK 3'
q3 = quote(sid)
t0 = .DateTime~new
s3 = call1('OPINION.SEND', q3, sid)
ms3 = (.DateTime~new - t0)~totalMicroseconds % 1000
flat3 = flat(s3~value)
ok = s3~ok & s3~code == 'DISPATCHED' & ms3 < 1000 & s3~value['quoteId'] == q3 & s3~value['provider'] == 'xai' & s3~value['model'] \== .nil
ok = ok & s3~value['note']~pos('opinion.status') > 0 & \s3~value~hasIndex('body') & flat3~pos(KEY) = 0 & flat3~lower~pos('authorization') = 0 & flat3~pos(ask) = 0
call report 'OU03', ok, s3~code ms3 'ms' flat3~left(200)
address system 'rm -f "'work'health.out"; (curl --noproxy "*" -s -m 10 --cacert "'work'tls.crt" -w " %{time_total}" https://localhost:'li~port'/health > "'work'health.tmp" 2>&1; mv "'work'health.tmp" "'work'health.out") &'
do i = 1 to 100 until .File~new(work'health.out')~exists
  n = li~pump(.05)
end
mid = call1('OPINION.STATUS', q3, sid)~value
parse value fileBytes(work'health.out') with health '} ' secs
ok = up & health~pos('"status":"ok"') > 0 & datatype(secs, 'N') & mid['status'] == 'DISPATCHED' & mid['note'] \== .nil
if ok then ok = secs < 1
call report 'OU04', ok, up li~problem health secs mid['status']

/* ---- OU05, OU06 ---- */
do i = 1 to 200 while call1('OPINION.STATUS', q3, sid)~value['status'] == 'DISPATCHED'
  n = li~pump(.05)
end
st3 = call1('OPINION.STATUS', q3, sid)~value
req = requests()
ok = req~items = 1
if ok then ok = req[1] == st3['requestSha256'] 'Bearer' KEY
call report 'OU05', ok, req~items req~makeString('L', ' / ')~changeStr(KEY, 'KEY') st3['requestSha256']
ok = st3['status'] == 'SENT'
do k over .array~of('tokensIn', 'tokensCached', 'tokensOut', 'costUsd', 'replySha256')
  if st3[k] \== st0[k] then ok = .false
end
folder = cfg~ROOT'/tenants/'tenant'/sessions/s3/'
parse value fileBytes(folder || st0['storedAs']) with h0 '0a'x b0
parse value fileBytes(folder || st3['storedAs']) with h3 '0a'x b3
ok = ok & b0 == b3 & b3 \== '' & h0~changeStr(q0, 'Q') == h3~changeStr(q3, 'Q')
ok = ok & st3['text'] == r0~value['text'] & st3['references']~items = r0~value['references']~items & st3['note']~pos('testimony') > 0 & st0['text'] == .nil
call report 'OU06', ok, st3['status'] st3['costUsd'] st0['costUsd'] b0 == b3

/* ---- OU07: not 200 ---- */
call mode 'STATUS 429'
q7 = quote(sid); x = call1('OPINION.SEND', q7, sid); st7 = settle(q7, sid)
ok = st7['status'] == 'FAILED' & st7['outcome'] == 'PROVIDER_ERROR 429' & st7['costUsd'] == '' & st7['note']~pos('nothing was recorded as billed') > 0 & flat(st7)~pos('SECRET-PROVIDER') = 0
call report 'OU07', ok, st7['status'] st7['outcome']

/* ---- OU08: nothing reached the provider ---- */
call mode 'OK'
res = ''
n0 = requests()~items
xai~URL = 'https://localhost:1/v1/responses'
q8 = quote(sid); x = call1('OPINION.SEND', q8, sid); res = res || not8(settle(q8, sid), 'closed port')
pO = provider('other', 'other'); xai~URL = 'https://localhost:'pO'/v1/responses'
q8 = quote(sid); x = call1('OPINION.SEND', q8, sid); res = res || not8(settle(q8, sid), 'other CA')
pN = provider('name', 'name'); xai~URL = 'https://localhost:'pN'/v1/responses'
q8 = quote(sid); x = call1('OPINION.SEND', q8, sid); res = res || not8(settle(q8, sid), 'other name')
again8 = call1('OPINION.SEND', q8, sid)
ok = res == '' & requests()~items = n0 & \.File~new(work'other/requests')~exists & \.File~new(work'name/requests')~exists & \again8~ok
call report 'OU08', ok, res requests()~items n0
xai~URL = 'https://localhost:'port'/v1/responses'

/* ---- OU09: it may have reached the provider ---- */
res = ''
call mode 'OK 9'                                 /* longer than outsidetimeout */
q9 = quote(sid); x = call1('OPINION.SEND', q9, sid); res = res || not9(settle(q9, sid), 'time limit')
n9 = requests()~items
a9 = call1('OPINION.SEND', q9, sid)
if a9~ok | a9~code \== 'UNCERTAIN' | requests()~items \= n9 then res = res '[sent again:' a9~code']'
call mode 'NOTJSON'
q9 = quote(sid); x = call1('OPINION.SEND', q9, sid); res = res || not9(settle(q9, sid), 'not JSON')
pC = provider('good', 'cut'); xai~URL = 'https://localhost:'pC'/v1/responses'
call mode 'OK 4', 'cut'
q9 = quote(sid); x = call1('OPINION.SEND', q9, sid)
do i = 1 to 100 while \.File~new(work'cut/requests')~exists; n = li~pump(.05); end
address system 'kill -9' lastPid
res = res || not9(settle(q9, sid), 'cut')
call report 'OU09', res == '', res
xai~URL = 'https://localhost:'port'/v1/responses'

/* ---- OU10: the process that made the call is gone ---- */
call mode 'OK 2'
r10 = requests()~items
q10 = quote(sid); x = call1('OPINION.SEND', q10, sid)
n10 = waitRequests(r10)
svc~outside(.CmEgress~new(cfg))
st10 = call1('OPINION.STATUS', q10, sid)~value
call SysSleep 2.5
n = li~pump(.05)
b10 = call1('OPINION.SEND', q10, sid)
late = requests()~items - r10                    /* one POST in all */
ok = st10['status'] == 'UNCERTAIN' & st10['outcome'] == 'SERVICE_RESTARTED' & b10~code == 'UNCERTAIN' & late = 1
call report 'OU10', ok, st10['status'] st10['outcome'] b10~code late

/* ---- OU11: at most outsidecalls at once ---- */
c11 = cfg~copy; c11~OUTSIDECALLS = 2; c11~OUTSIDETIMEOUT = 60
call mode 'OK 6'                                 /* the calls must outlast the sends, also on a slow machine */
svc~outside(.CmEgress~new(c11))
qa = quote(sid); qb = quote(sid); qc = quote(sid)
xa = call1('OPINION.SEND', qa, sid); xb = call1('OPINION.SEND', qb, sid); xc = call1('OPINION.SEND', qc, sid)
stc = call1('OPINION.STATUS', qc, sid)~value
sa = settle(qa, sid); sb = settle(qb, sid)
xd = call1('OPINION.SEND', qc, sid); sd = settle(qc, sid)
ok = xa~code == 'DISPATCHED' & xb~code == 'DISPATCHED' & \xc~ok & xc~code == 'BUSY' & stc['status'] == 'CONFIRMED'
ok = ok & sa['status'] == 'SENT' & sb['status'] == 'SENT' & xd~code == 'DISPATCHED' & sd['status'] == 'SENT'
/* the default is 8 */
c8 = cfg~copy; c8~OUTSIDETIMEOUT = 60
svc~outside(.CmEgress~new(c8))
call mode 'OK 12'
qs = .array~new
do i = 1 to 9; qs~append(quote(sid)); end
n8 = 0; last8 = ''
do q over qs; x = call1('OPINION.SEND', q, sid); if x~code == 'DISPATCHED' then n8 = n8 + 1; else last8 = x~code; end
sentAll = 0
do i = 1 to 8; if settle(qs[i], sid)['status'] == 'SENT' then sentAll = sentAll + 1; end
call mode 'OK 2'
svc~outside(.CmEgress~new(cfg))
call report 'OU11', ok & n8 = 8 & last8 == 'BUSY' & sentAll = 8, xa~code xb~code xc~code stc['status'] sa['status'] sb['status'] sd['status'] '|' n8 last8 sentAll

/* ---- OU12: the day's cap, for the second person ---- */
u1 = quoteDir(sid2); est = u1['estimatedCostUsd']
u2 = quoteDir(sid2)
svc~vault~store(tenant2, 'xai', KEY, '1.00', est * 1.5)
y1 = call1('OPINION.SEND', u1['quoteId'], sid2)
y2 = call1('OPINION.SEND', u2['quoteId'], sid2)
y3 = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), sid2)
z1 = settle(u1['quoteId'], sid2)
/* an UNCERTAIN quote counts too */
svc~vault~store(tenant2, 'xai', KEY, '1.00', est * 1.5 + z1['costUsd'])
call mode 'NOTJSON'
y4 = call1('OPINION.SEND', u2['quoteId'], sid2); z4 = settle(u2['quoteId'], sid2)
y5 = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), sid2)
ok = y1~code == 'DISPATCHED' & y2~code == 'OVER_CAP' & y3~code == 'OVER_CAP' & z1['status'] == 'SENT' & y4~code == 'DISPATCHED' & z4['status'] == 'UNCERTAIN' & y5~code == 'OVER_CAP'
call report 'OU12', ok, y1~code y2~code y3~code z1['status'] y4~code z4['status'] y5~code

/* ---- OU13: the logs ---- */
x = li~stop
logs = ''
address system 'find "'cfg~LOGS'" -type f' with output using (files. )
do i = 1 to files.0; logs = logs || fileBytes(files.i); end
piece = st3['text']~left(40)
ok = logs~pos(KEY) = 0 & logs~pos('OUTSIDETEST') = 0 & logs~pos(ask) = 0 & logs~pos(piece) = 0 & logs~pos('SECRET-PROVIDER') = 0
parse var logs 'outside quote' (q3) line3 '0a'x
ok = ok & line3~pos('provider xai outcome SENT status 200') > 0 & line3~pos(' ms ') > 0
call report 'OU13', ok, line3

/* ---- OU14 ---- */
src = fileBytes(here'CornermanEgress.cls')
parse var src '::class CmEgressResolver public' res14 '::class CmEgressConnector' conn14 '::class CmEgress public'
ok = res14~pos('::method lookup class') > 0 & res14~pos('unguarded') = 0 & conn14~pos('.CmEgressResolver~lookup(') > 0 & src~countStr('InetAddress~new') = 1
ok = ok & twoLookups()
call report 'OU14', ok

/* ---- OU15: selftest ---- */
res = ''
c15 = cfg~copy; c15~LISTENPORT = 0; c15~TLSCERT = work'tls.crt'; c15~TLSKEY = work'tls.key'
if selfLines(c15)~pos('selftest PASS outside') = 0 then res = res '[complete]'
c = c15~copy; x = c~remove('OUTSIDE'); if selfLines(c)~pos('selftest NOTE outside') = 0 then res = res '[no line]'
c = c15~copy; x = c~remove('OUTSIDECA'); if selfLines(c)~pos('selftest FAIL outside') = 0 then res = res '[no ca]'
c = c15~copy; c~OUTSIDECA = pki'/nothing.pem'; if selfLines(c)~pos('selftest FAIL outside') = 0 then res = res '[ca file]'
c = c15~copy; c~OUTSIDETIMEOUT = 4; if selfLines(c)~pos('selftest FAIL outside') = 0 then res = res '[timeout]'
c = c15~copy; c~OUTSIDECALLS = 33; if selfLines(c)~pos('selftest FAIL outside') = 0 then res = res '[calls]'
parse value fileBytes(here'CornermanSelfTest.cls') with '::method checkOutside' body15 '::method checkListener'
if body15~pos('.Socket') > 0 | body15~pos('CornermanEgress') > 0 then res = res '[it reaches the client]'
call report 'OU15', res == '', res

/* ---- OU02: listen is refused; as a process ---- */
res = ''
do t over .array~of('OUTSIDECA', 'OUTSIDECA='pki'/nothing.pem', 'OUTSIDETIMEOUT=4', 'OUTSIDETIMEOUT=601', 'OUTSIDECALLS=0', 'OUTSIDECALLS=33', 'OUTSIDE=MAYBE')
  c = c15~copy
  parse var t k '=' v
  if v == '' then x = c~remove(k); else c[k] = v
  want = 'OUTSIDE_CONFIG'; if v~pos('nothing') > 0 then want = 'OUTSIDE_CA_MISSING'
  a = command('listen', c)
  if a[1] \= 1 | a[2]~pos('listen REFUSED' want) = 0 then res = res '['t':' a[1] a[2]~right(100)']'
end
call report 'OU02', res == '', res

/* ---- OU16: outsidecheck, as a process, with a providers file of its own ---- */
svcDir = work'svcpkg/'
address system 'mkdir -p "'svcDir'"; cp "'here'"*.src "'svcDir'"'
n16 = requests()~items
call providersFile svcDir'providers.src', .array~of('alpha' port, 'beta' port)
c = c15~copy; c~SERVICEPKG = svcDir
a = command('outsidecheck', c)
call providersFile svcDir'providers.src', .array~of('alpha' port, 'beta' pO)
b = command('outsidecheck', c)
call providersFile svcDir'providers.src', .array~of('alpha' 1)
d = command('outsidecheck', c)
ok = a[1] = 0 & a[2]~pos('outsidecheck PASS alpha TLSv1.') > 0 & a[2]~pos('outsidecheck PASS beta TLSv1.') > 0
ok = ok & b[1] = 1 & b[2]~pos('outsidecheck PASS alpha') > 0 & b[2]~pos('outsidecheck FAIL beta TLS_HANDSHAKE_FAILED') > 0
ok = ok & d[1] = 1 & d[2]~pos('outsidecheck FAIL alpha CONNECT_FAILED') > 0 & requests()~items = n16
call report 'OU16', ok, a[1] a[2] '|' b[1] b[2] '|' d[1] d[2]

/* ---- OU17: the manifest ---- */
man = fileBytes(here'tools/mi/MANIFEST.txt')
ok = .true
do w over .array~of('files packages/oorexx_api_client_v0.4.1 ->', 'config outside=LIVE', 'config outsideca=', 'optional outside outsideca outsidebridge outsidetimeout outsidecalls' || '0a'x, 'outside-ca.pem | 644', 'outbound tcp 443 api.openai.com', 'outsidecheck /usr/local/bin/rexx')
  if man~pos(w) = 0 then do; ok = .false; say '  missing in the manifest:' w; end
end
call report 'OU17', ok

do p over fixPids~space~makeArray(' ')
  if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
end
say 'VERSIONS' .ShCornerman~module_version .CmEgress~module_version .CmEgress~module_lastChanged      /* PV09 reads this (run_tests.sh) */
return 0

died:
  /* a fault in this test: say where, stop what was started, and let the run end */
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  do p over fixPids~space~makeArray(' ')
    if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
  end
  exit 1

/* ------------------------------------------------------------------ */
cert: procedure expose pki
  use arg name, ca, host
  call putText pki'/'name'.ext', 'subjectAltName=DNS:'host || '0a'x
  call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN='host'" -keyout "'pki'/'name'.key" -out "'pki'/'name'.csr"'
  call sh 'openssl x509 -req -in "'pki'/'name'.csr" -CA "'pki'/'ca'-ca.pem" -CAkey "'pki'/'ca'-ca.key" -CAcreateserial -days 2 -extfile "'pki'/'name'.ext" -out "'pki'/'name'.crt"'
  return

provider: procedure expose work here pki fx httpsBridge fixN fixPids lastPid
  /* starts a provider with a certificate; answers its port.  Its folder is work/NAME (default live). */
  use arg certName, name = 'live'
  dir = work || name
  address system 'mkdir -p "'dir'"'
  call putText dir'/mode', 'OK' || '0a'x
  fixN = fixN + 1
  ready = work'fix'fixN'.ready'
  address system 'rexx "'here'tests/outside_fixture.rex" "'pki'/'certName'.crt" "'pki'/'certName'.key" "'ready'" "'dir'" "'fx'" "'httpsBridge'" > "'work'fix'fixN'.log" 2>&1 & echo $! > "'work'fix'fixN'.pid"'
  do i = 1 to 200 while \.File~new(ready)~exists; call SysSleep 0.1; end
  lastPid = linein(work'fix'fixN'.pid')
  fixPids = fixPids lastPid
  if \.File~new(ready)~exists then do; say 'provider did not start:' fileBytes(work'fix'fixN'.log'); return 0; end
  return linein(ready)

mode: procedure expose work
  use arg line, name = 'live'
  call putText work || name'/mode.new', line || '0a'x
  address system 'mv "'work || name'/mode.new" "'work || name'/mode"'
  return

requests: procedure expose work
  /* the lines the live provider wrote, one for each POST */
  if \.File~new(work'live/requests')~exists then return .array~new
  return fileBytes(work'live/requests')~makeArray

waitRequests: procedure expose work
  use arg before
  do i = 1 to 60 while requests()~items <= before; call SysSleep 0.05; end
  return requests()~items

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

quoteDir: procedure expose svc ask
  /* a confirmed quote */
  use arg s
  p = svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), s)
  if \p~ok then do; say '  prepare:' p~code p~detail; return .directory~new; end
  c = svc~confirmOpinion(p~value['quoteId'], s)
  return p~value

quote: procedure expose svc ask
  use arg s
  return quoteDir(s)['quoteId']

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

not8: procedure
  use arg v, label
  if v['outcome'] == .nil then return ' ['label':' v['status']']'
  if v['status'] == 'FAILED' & v['outcome']~word(1) == 'NOT_SENT' & v['costUsd'] == '' & v['note']~pos('nothing was billed') > 0 then return ''
  return ' ['label':' v['status'] v['outcome']']'

not9: procedure
  use arg v, label
  if v['outcome'] == .nil then return ' ['label':' v['status']']'
  if v['status'] == 'UNCERTAIN' & v['costUsd'] == '' & v['note']~pos('may have been billed') > 0 then return ''
  return ' ['label':' v['status'] v['outcome']']'

twoLookups: procedure
  /* 200 lookups on 8 activities through the resolver: each its own address, and no crash */
  ms = .array~new
  do i = 1 to 8; ms~append(.Looker~new~start('go', i)); end
  ok = .true
  do m over ms; if m~result \== 25 then ok = .false; end
  return ok

providersFile: procedure
  use arg file, rows
  t = ''
  do row over rows
    parse var row id port
    t = t || 'PROVIDER:' id || '0a'x || 'FAMILY:' id || '0a'x || 'URL: https://localhost:'port'/v1/responses' || '0a'x || 'SHAPE: responses' || '0a'x || 'AUTH: Authorization: Bearer' || '0a'x
    t = t || 'MODEL: m | 1 | 1 | 1' || '0a'x || 'DEFAULT: m' || '0a'x || '0a'x
  end
  call putText file, t
  return

command:
  use arg cmdWord, cc
  cmdFile = work'cmd.conf'
  call SysFileDelete cmdFile
  do ck over cc~allIndexes~sort; call lineout cmdFile, ck~lower || '=' || cc[ck]; end
  call lineout cmdFile
  co = .array~new
  address system 'timeout 60 rexx' here || 'cornerman.rex' cmdWord '--config' cmdFile with output using (co) error using (co)
  crc = rc
  return .array~of(crc, co~makeString('L', ' '))

selfLines: procedure
  use arg c
  t = .CmSelfTest~new(c, .ShCornerman~VERSION, .false)
  x = t~run
  return t~out~makeString('L', '0a'x)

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

::class Looker
::method go unguarded
  use strict arg n
  good = 0
  r = .context~package~findClass('CmEgressResolver')
  do i = 1 to 25
    a = r~lookup('localhost', 1000 + n)
    if a~address == '127.0.0.1' & a~port = 1000 + n then good = good + 1
  end
  return good

::requires "CornermanService.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "CornermanSelfTest.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
