/* unit_questions.rex -- dev36: a decision may ask an LLM, against the sealed expectations QA01-QA20
 * (tests/questions/expected.txt, REQ-00014779).  PV15 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Usage: rexx tests/with_crypto.rex tests/unit_questions.rex WORKDIR HOLDPKG BRIDGE
 * The live provider is tests/outside_fixture.rex on 127.0.0.1.  Every key and certificate is scratch.
 * Prints "<id> PASS" or "<id> FAIL <detail>". */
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
CARD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-9', 'PLAN MONTHLY 1', 'RATE JUDGE.DECISIONS 0.01', 'RATE QUESTION.SENT 0.1')
KEY = 'xai-QUESTIONTEST-0123456789-NOT-REAL'
fixN = 0; fixPids = ''
fx = here'tests/opinion/fixtures/xai_responses.json'
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
none = .directory~new

/* ==== a node whose transport is recorded: every check before a question, and what a reply can be ==== */
rec = .ShRecordedTransport~new
cfg = node('n1', .array~of('judge', 'desk', 'prov'), CARD); svc = up(cfg, rec)
sid = signIn(svc, mailer, 'tom@example.test'); at = bearer(sid); acc = svc~signin~resolve(sid); ten = acc~TENANT
K = svc~makeProgramKey('p', 'judge', '9', sid)~value['key']
cls = svc~plugins~surfaceClass('judge')

/* ---- QA01 ---- */
res = ''
do t over .array~of('LLM|1', 'llm|0', 'API|0', '|0', 'true|0', 'both|0')
  parse var t v '|' want
  do kind over .array~of('tools', 'doors')
    m = .json~fromJson(fileBytes(here'tests/questions/fixtures/judge/cornerman.plugin.json')); d = m[kind][1]
    select
      when v == 'true' then d['asks'] = .JSONBoolean~true
      when v == 'both' then d['allowance'] = 'OUTSIDE'
      otherwise d['asks'] = v
    end
    call putText work'm.json', .json~toJson(m)
    pm = .CmPluginManifest~new(work'm.json')
    if pm~ok \= want then res = res '['kind t pm~problem']'
  end
end
lg = logText(cfg)
r = svc~mcpToolCall('judge.silent', none, hdr(at))
ok = res == '' & lg~countStr('plugins: judge.askit may ask an LLM') = 1 & lg~countStr('plugins: judge.door_judge may ask an LLM') = 1 & lg~pos('judge.silent may ask') = 0
call report 'QA01', ok & flatOf(r)~pos('NOT_DECLARED') > 0 & rec~last == .nil, res flatOf(r)

/* ---- QA02 ---- */
x = svc~vault~store(ten, 'xai', KEY, '1.00', '10.00')
a1 = ask1('one', 'Is it safe?')
s1 = svc~setQuestionsCap('judge', '0.05', '1', sid); rec~queue(fileBytes(fx)); a2 = ask1('one', 'Is it safe?'); u2 = rec~last
s2 = svc~setQuestionsCap('judge', '0.05', '0', sid); a3 = ask1('one', 'Is it safe now?')
bad = ''
do t over .array~of('x|1', '1|x', '|1', '1|', '-1|1', '2|1', '1001|1001', '0|1', '1e2|900')
  parse var t o '|' dd
  if svc~setQuestionsCap('judge', o, dd, sid)~ok then bad = bad '['t']'
end
b1 = svc~setQuestionsCap('desk', '1', '1', sid)
x = svc~setQuestionsCap('judge', '0.05', '1', sid)
call report 'QA02', why(a1) == 'CAP_NOT_SET' & s1~ok & state(a2) == 'ANSWERED' & u2 \== .nil & s2~ok & why(a3) == 'CAP_NOT_SET' & rec~last == u2 & bad == '' & \b1~ok, a1 a2 a3 bad b1~code

/* ---- QA04 ---- the fixture's usage: 1200 in, 400 out, at 2 and 6 USD per million */
c1 = svc~asker~spentToday(ten, 'judge')
rec~queue('{}', 500); a1 = ask1('one', 'q four a'); c2 = svc~asker~spentToday(ten, 'judge')
rec~queue('this is not json'); a2 = ask1('one', 'q four b'); c3 = svc~asker~spentToday(ten, 'judge')
a3 = ask1('one', 'q four c'); c4 = svc~asker~spentToday(ten, 'judge')            /* nothing queued: not sent */
row = lastRow(cfg, ten)
call report 'QA04', c1 = 0.0048 & why(a1) == 'PROVIDER_ERROR' & c2 = c1 & why(a2) == 'UNCERTAIN' & c3 > c2 + 0.012 & c3 < c2 + 0.0125 & why(a3) == 'PROVIDER_ERROR' & c4 = c3 & row['STATUS'] == 'NOT_SENT', c1 c2 c3 c4 a1 a2 a3 row['STATUS']

/* ---- QA03 ---- */
before = rec~last
x = svc~setQuestionsCap('judge', '0.01', '1', sid); a1 = ask1('one', 'q three a')
x = svc~setQuestionsCap('judge', '0.02', '0.02', sid); a2 = ask1('one', 'q three b')          /* today's cost and the estimate pass 0.02 */
x = svc~setQuestionsCap('judge', '0.05', '1', sid)
x = svc~vault~setCaps(ten, 'xai', '0.01', '10'); a3 = ask1('one', 'q three c')
x = svc~vault~setCaps(ten, 'xai', '1', '0.02'); a4 = ask1('one', 'q three d')
x = svc~vault~setCaps(ten, 'xai', '1', '10')
a5 = ask1('raw', , '{"question":"k","prompt":"p","provider":"openai"}')
sidN = signIn(svc, mailer, 'nokey@example.test'); KN = svc~makeProgramKey('n', 'judge', '9', sidN)~value['key']; x = svc~setQuestionsCap('judge', '0.05', '1', sidN)
a6 = ask1('one', 'no key', , KN)
ok = why(a1) == 'CAP' & why(a2) == 'CAP' & why(a3) == 'CAP' & why(a4) == 'CAP' & why(a5) == 'NO_KEY' & why(a6) == 'NO_KEY' & rec~last == before
call report 'QA03', ok & svc~broker~spentOn(ten, 'xai') = svc~asker~spentToday(ten, 'judge'), a1 a2 a3 a4 a5 a6

/* ---- QA11 ---- */
rec~queue('{"error":{"message":"SECRET-PROVIDER-TEXT"}}', 429); a1 = ask1('one', 'q eleven a')
rec~queue(fileBytes(fx)~changeStr('"model":"grok-4.7"', '"model":"grok-4.7","incomplete_details":{"reason":"max_output_tokens"}')); a2 = ask1('one', 'q eleven b')
rec~queue(fileBytes(fx)~changeStr('"model":"grok-4.7"', '"model":"grok-4.7","incomplete_details":{"reason":"content_filter"}')); a3 = ask1('one', 'q eleven c')
rec~queue('{"output":[],"usage":{"input_tokens":5,"output_tokens":5}}'); a4 = ask1('one', 'q eleven d')
ok = why(a1) == 'PROVIDER_ERROR' & a1~pos('SECRET') = 0 & why(a2) == 'CUT_SHORT' & why(a3) == 'REFUSED' & why(a4) == 'UNCERTAIN' & logText(cfg)~pos('SECRET-PROVIDER') = 0
call report 'QA11', ok, a1 a2 a3 a4

/* ---- QA19 ---- */
res = ''; before = rec~last
do t over .array~of('{"prompt":"p"}', '{"question":"a b","prompt":"p"}', '{"question":"a"}', '{"question":"a","prompt":"  "}', '{"question":"a","prompt":"p","system":"s"}', '{"question":"a","prompt":"p","model":"no-such"}', '{"question":"a","prompt":"p","maxOutputTokens":"x"}', '{"question":"a","prompt":"p","maxOutputTokens":0}', '{"question":"'copies('n', 65)'","prompt":"p"}')
  a = ask1('raw', , t); if why(a) \== 'BAD_QUESTION' then res = res '['t~left(60) why(a)']'
end
pg = .CmAskProbe~new(svc, acc)
b1 = pg~ask(copies('p', 65537)); b2 = pg~ask('ff'x); same = rec~last == before; b3 = pg~ask(copies('p', 65536))      /* the longest one is sent; nothing answers it here */
call report 'QA19', res == '' & b1 == 'BAD_QUESTION' & b2 == 'BAD_QUESTION' & b3 == 'PROVIDER_ERROR' & same, res b1 b2 b3 same
before = rec~last

/* ---- QA12 ---- */
x = svc~vault~store(ten, 'openai', 'sk-QUESTIONTEST-NOT-REAL', '1', '10')
a1 = ask1('raw', , '{"question":"z","prompt":"p","provider":"openai"}')
x = svc~vault~remove(ten, 'openai')
ukC = node('uk', .array~of('judge'), .nil, 'UK'); uk = up(ukC, .ShRecordedTransport~new)
sidZ = signIn(uk, mailer, 'ann@zz.example'); annZ = uk~signin~resolve(sidZ); sidS = signIn(uk, mailer, 'solo@elsewhere.example'); solo = uk~signin~resolve(sidS)
z = uk~authority~zones
got = z~mayAsk(annZ, 'xai') z~mayAsk(annZ, 'openai') z~mayAsk(solo, 'openai') z~mayAsk(annZ, 'deepseek')
call report 'QA12', why(a1) == 'ZONE' & rec~last == before & got == '1 0 1 0', a1 got

/* ---- QA13 ---- */
sidR = signIn(svc, mailer, 'rita@example.test'); rita = svc~signin~resolve(sidR); atR = bearer(sidR)
x = svc~authority~revokeUser(rita~ACCOUNT); x = svc~authority~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
a1 = flatOf(svc~mcpToolCall('judge.askit', jd('prompt', 'p'), hdr(atR)))
svc~outside('OFF'); a2 = ask1('one', 'q thirteen'); svc~broker~opinionMode = 'SYNC'
call report 'QA13', a1~pos('READ_ONLY') > 0 & why(a2) == 'OFF' & rec~last == before, a1 a2

/* ---- QA14 ---- used so far: one answered question and the decisions */
cfgA = node('n2', .array~of('judge'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-A', 'PLAN MONTHLY 0.2', 'RATE QUESTION.SENT 0.1')); recA = .ShRecordedTransport~new; svcA = up(cfgA, recA)
sidA = signIn(svcA, mailer, 'al@example.test'); tenA = svcA~signin~resolve(sidA)~TENANT; KA = svcA~makeProgramKey('a', 'judge', '9', sidA)~value['key']
x = svcA~vault~store(tenA, 'xai', KEY, '1', '10'); x = svcA~setQuestionsCap('judge', '0.05', '1', sidA)
recA~queue(fileBytes(fx)); a1 = ask1('one', 'w1', , KA, svcA); w1 = usage(svcA, sidA)
recA~queue('{}', 500); a2 = ask1('one', 'w2', , KA, svcA); w2 = usage(svcA, sidA)
recA~queue(fileBytes(fx)); a3 = ask1('one', 'w3', , KA, svcA); w3 = usage(svcA, sidA)
a4 = ask1('one', 'w4', , KA, svcA)
cfgB = node('n3', .array~of('judge'), .nil); recB = .ShRecordedTransport~new; svcB = up(cfgB, recB)
sidB = signIn(svcB, mailer, 'bo@example.test'); tenB = svcB~signin~resolve(sidB)~TENANT; KB = svcB~makeProgramKey('b', 'judge', '9', sidB)~value['key']
x = svcB~vault~store(tenB, 'xai', KEY, '1', '10'); x = svcB~setQuestionsCap('judge', '0.05', '1', sidB); recB~queue(fileBytes(fx)); a5 = ask1('one', 'w5', , KB, svcB)
cfgE = node('n4', .array~of('judge'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-E', 'PLAN MONTHLY 1', 'RATE SOME.OTHER 1')); svcE = up(cfgE, .ShRecordedTransport~new)
ok = state(a1) == 'ANSWERED' & w1['usedWlu'] == '0.1' & why(a2) == 'PROVIDER_ERROR' & w2['usedWlu'] == '0.1' & w3['usedWlu'] == '0.2' & why(a4) == 'ALLOWANCE' & state(a5) == 'ANSWERED'
ok = ok & w1['charges'][1]['kind'] == 'question judge' & logText(cfgE)~countStr('fact QUESTION.SENT has no rate') = 1
call report 'QA14', ok, a1 w1['usedWlu'] a2 w2['usedWlu'] a3 w3['usedWlu'] a4 a5

/* ---- QA20 ---- */
q0 = svc~broker~quotesFor(ten)
r = svc~mcpToolCall('opinion.prepare', jd('sessionId', 'none', 'ask', 'x'), hdr(at))
body0 = .json~fromJson(rec~last~BODY)
call report 'QA20', q0['waiting']~items = 0 & q0['past']~items = 0 & errCode(r) \== '' & svcB~broker~spentOn(tenA, 'openai') = 0 & body0['store']~string == '0', q0['past']~items errCode(r) body0['store']~string

/* ==== a live node: a loopback provider over TLS, and a real listener ==== */
pki = work'pki'
address system 'mkdir -p "'pki'"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=good Test CA" -keyout "'pki'/good-ca.key" -out "'pki'/good-ca.pem"'
call cert 'good', 'good', 'localhost'
port = provider('good')
cfgL = node('n5', .array~of('judge'), .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-L', 'PLAN MONTHLY 100', 'RATE JUDGE.DECISIONS 0.01', 'RATE QUESTION.SENT 0.1')); cfgL~OUTSIDE = 'LIVE'; cfgL~OUTSIDECA = pki'/good-ca.pem'; cfgL~OUTSIDETIMEOUT = 20; cfgL~ASKTIMEOUT = 30
live = up(cfgL, .ShRecordedTransport~new)
live~broker~providers~provider('xai')~URL = 'https://localhost:'port'/v1/responses'
eg = .CmEgress~new(cfgL); live~outside(eg)
sidL = signIn(live, mailer, 'tom@example.test'); accL = live~signin~resolve(sidL); tenL = accL~TENANT; KL = live~makeProgramKey('l', 'judge', '9', sidL)~value['key']; atL = bearerOf(live, sidL)
sidM = signIn(live, mailer, 'ann@example.test'); KM = live~makeProgramKey('m', 'judge', '9', sidM)~value['key']; tenM = live~signin~resolve(sidM)~TENANT
x = live~vault~store(tenL, 'xai', KEY, '1', '10'); x = live~setQuestionsCap('judge', '0.05', '5', sidL)
clsL = live~plugins~surfaceClass('judge')
lc = cfgL~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 8; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc); if \li~start(live) then say '  listener:' li~problem
call report 'READY', eg~problem == '' & live~asker~slots = 2 & live~asker~seconds = 30, eg~problem live~asker~slots live~asker~seconds

/* ---- QA05 ---- */
n0 = requests()~items; ran0 = clsL~ran
r = door('one', '{"prompt":"PROMPTWORD five"}')
q = requests(); ran1 = clsL~ran
ok = r[1] = 200 & state(r[2]) == 'ANSWERED' & r[2]~pos('AGREE') > 0 & r[2]~pos('xai grok-4.7') > 0 & r[2]~pos('WAIT') = 0 & q~items = n0 + 1 & q[q~items]~pos('Bearer' KEY) > 0 & ran1 = ran0 + 2 & live~asker~waitingCalls = 0
/* the second pass is the same call: a key with one call left in this minute still gets its answer */
do 119; x = live~programs~take(KM~substr(5, 16)); end
x = live~vault~store(tenM, 'xai', KEY, '1', '10'); x = live~setQuestionsCap('judge', '0.05', '5', sidM)
rl = finish(start('one', '{"prompt":"last of the minute"}', KM)); rn = finish(start('one', '{"prompt":"one more"}', KM)); x = live~setQuestionsCap('judge', '0', '0', sidM)
ok = ok & rl[1] = 200 & state(rl[2]) == 'ANSWERED' & rn[1] = 429
call report 'QA05', ok, rl[1] rn[1] r[1] r[2]~left(200) q~items ran1 - ran0 live~asker~waitingCalls

/* ---- QA07 ---- the first pass left nothing: one count, one charge of the plugin, one line of each kind */
j = fileBytes(cfgL~ROOT'/plugins_data/'tenL'/_journal.log'); u1 = usage(live, sidL)
ok = r[2]~pos('"count":"1"') > 0 & j~countStr('METER') = 1 & j~countStr('EVENT') = 1 & u1['usedWlu'] == '0.11' & u1['charges']~items = 2
rf = door('fail', '{"prompt":"fails"}'); u2 = usage(live, sidL)
ok = ok & rf[1] = 409 & rf[2]~pos('state ANSWERED') > 0 & u2['usedWlu'] == '0.21'      /* the question, and nothing of the plugin */
call report 'QA07', ok, rf[1] u2['usedWlu'] r[2]~right(20) j~countStr('METER') j~countStr('EVENT') u1['usedWlu'] u1['charges']~items

/* ---- QA06 ---- (since dev38 the time limits here leave room for a busy machine; what they show is the same) */
call mode 'OK 4'
n0 = requests()~items; ran0 = clsL~ran; x = time('R'); r2 = door('two', '{"prompt":"six"}'); t2 = time('E'); n1 = requests()~items; ran1 = clsL~ran
call mode 'OK'
r3 = door('chain', '{"prompt":"seven","n":2}'); n2 = requests()~items; ran2 = clsL~ran
r4 = door('chain', '{"prompt":"eight","n":9}'); n3 = requests()~items; ran3 = clsL~ran
r5 = door('many', '{"prompt":"nine","n":9}'); n4 = requests()~items
ok = r2[2]~countStr('"state":"ANSWERED"') = 2 & n1 = n0 + 2 & ran1 = ran0 + 2 & t2 < 7.5 &  r3[2]~countStr('"state":"ANSWERED"') = 2 & n2 = n1 + 2 & ran2 = ran1 + 3
ok = ok & r4[2]~countStr('"state":"ANSWERED"') = 3 & r4[2]~pos('TOO_MANY') > 0 & ran3 = ran2 + 4 & n3 = n2 + 3 & r5[2]~countStr('"state":"ANSWERED"') = 8 & r5[2]~countStr('TOO_MANY') = 1 & n4 = n3 + 8
call report 'QA06', ok, r2[2]~countStr('ANSWERED') n1 - n0 ran1 - ran0 t2 '|' r3[2]~countStr('ANSWERED') n2 - n1 ran2 - ran1 '|' r4[2]~countStr('ANSWERED') n3 - n2 ran3 - ran2 '|' r5[2]~countStr('ANSWERED') n4 - n3

/* ---- QA09 ---- */
n0 = requests()~items
r1 = door('one', '{"prompt":"again"}', '-H "Idempotency-Key: k1"'); r2 = door('one', '{"prompt":"again"}', '-H "Idempotency-Key: k1"'); n1 = requests()~items
call mode 'OK 1'
p1 = start('one', '{"prompt":"both"}', KL, '-H "Idempotency-Key: k2"'); p2 = start('one', '{"prompt":"both"}', KL, '-H "Idempotency-Key: k2"')
b1 = finish(p1); b2 = finish(p2); n2 = requests()~items
call mode 'OK'
clock~fixed = .DateTime~new(2026, 12, 23, 14, 16, 0); r3 = door('one', '{"prompt":"again"}', '-H "Idempotency-Key: k1"'); n3 = requests()~items; clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)
ok = state(r1[2]) == 'ANSWERED' & state(r2[2]) == 'ANSWERED' & n1 = n0 + 1 & state(b1[2]) == 'ANSWERED' & state(b2[2]) == 'ANSWERED' & n2 = n1 + 1 & state(r3[2]) == 'ANSWERED' & n3 = n2 + 1
call report 'QA09', ok, state(r1[2]) state(r2[2]) n1 - n0 state(b1[2]) state(b2[2]) n2 - n1 state(r3[2]) n3 - n2

/* ---- QA10 ---- 8 workers: 2 may wait; a third call goes on without; others are served meanwhile */
call mode 'OK 8'
p1 = start('one', '{"prompt":"ten a"}'); p2 = start('one', '{"prompt":"ten b"}')
do 40 while live~asker~waitingCalls < 2; n = li~pump(.05); end
w = live~asker~waitingCalls
x = time('R'); r3 = door('one', '{"prompt":"ten c"}'); t3 = time('E'); h = web('GET', '/usage', 'cm_session='sidM); t4 = time('E')
b1 = finish(p1); b2 = finish(p2); call mode 'OK'
call report 'QA10', w = 2 & why(r3[2]) == 'BUSY' & t3 < 4 & h[1] = 200 & t4 < 7 & state(b1[2]) == 'ANSWERED' & state(b2[2]) == 'ANSWERED' & live~asker~waitingCalls = 0, w r3[2]~left(120) t3 h[1] t4 state(b1[2]) state(b2[2])

/* ---- QA08 ---- */
live~asker~seconds = 1; call mode 'OK 7'
c0 = live~asker~spentToday(tenL, 'judge'); x = time('R'); r1 = door('one', '{"prompt":"eight late"}', '-H "Idempotency-Key: k3"'); t1 = time('E'); c1 = live~asker~spentToday(tenL, 'judge')
do 400 while live~outsideBusy > 0; n = li~pump(.05); end; n = li~pump(.05)
c2 = live~asker~spentToday(tenL, 'judge'); row = lastRow(cfgL, tenL); n0 = requests()~items
live~asker~seconds = 30; r2 = door('one', '{"prompt":"eight late"}', '-H "Idempotency-Key: k3"'); n1 = requests()~items; call mode 'OK'
ok = why(r1[2]) == 'TIMEOUT' & t1 >= 1 & t1 < 6 & c1 > c0 + 0.012 & abs(c2 - c0 - 0.0048) < 0.0000001 & row['STATUS'] == 'ANSWERED' & state(r2[2]) == 'ANSWERED' & n1 = n0
call report 'QA08', ok, r1[2]~left(100) t1 c0 c1 c2 row['STATUS'] state(r2[2]) n1 - n0

/* ---- QA11, live ---- */
call mode 'STATUS 500'; r1 = door('one', '{"prompt":"l1"}'); call mode 'NOTJSON'; r2 = door('one', '{"prompt":"l2"}'); call mode 'OK'
call report 'LIVE11', why(r1[2]) == 'PROVIDER_ERROR' & why(r2[2]) == 'UNCERTAIN' & (r1[2] r2[2] logText(cfgL))~pos('SECRET-PROVIDER') = 0, r1[2] r2[2]

/* ---- QA17 ---- */
call mode 'OK 1'; n0 = requests()~items
t1 = mcp('judge.askit', '{"prompt":"mcp one"}', atL, '2025-11-25'); t2 = mcp('judge.askit', '{"prompt":"mcp two"}', atL, '2026-07-28'); n1 = requests()~items; call mode 'OK'
call report 'QA17', t1~pos('"state":"ANSWERED"') > 0 & t2~pos('"state":"ANSWERED"') > 0 & n1 = n0 + 2, t1~left(200) '|' t2~left(200) n1 - n0

/* ---- QA15 ---- */
c1 = 'cm_session='sidL
w0 = web('GET', '/questions', ''); w1 = web('GET', '/questions', c1); w2 = web('POST', '/questions', c1, 'plugin=judge&one=0.04&day=3', 'https://evil.example'); w3 = web('POST', '/questions', c1, 'plugin=judge&one=0.04&day=3'); w4 = web('GET', '/questions', c1); w5 = web('POST', '/questions', c1, 'plugin=judge&one=9&day=3')
w6 = web('GET', '/questions', 'cm_session='sidM)
t = live~mcpToolCall('questions.cap', jd('plugin', 'judge', 'one', '1', 'day', '9'), hdr(atL)); g = live~authority~gateway~web('QUESTIONS.CAP', jd('plugin', 'judge', 'one', '1', 'day', '9'), sidL, '')
ok = w0[1] = 401 & w1[1] = 200 & w2[1] = 403 & w3[1] = 303 & w4[2]~pos('at most 0.04 USD for one question and 3 USD a day') > 0 & w5[1] = 400 & w6[2]~pos('Off. It asks nothing') > 0
ok = ok & w1[2]~pos('Test plugin &lt;judge&gt;') > 0 & w1[2]~countStr('xai grok-4.7:') = 20 & w1[2]~pos('refused by the provider, no cost') > 0 & w1[2]~pos('answered, 0.0048') > 0 & w1[2]~pos('PROMPTWORD') = 0 & w1[2]~pos('AGREE') = 0 & w6[2]~countStr('grok') = 1
call report 'QA15', ok & errCode(t) == 'NEEDS_WEB' & \g~ok, w0[1] w1[1] w2[1] w3[1] w5[1] w1[2]~countStr('xai grok-4.7:') errCode(t) g~code w4[2]~substr(700, 300)

/* ---- QA16 ---- */
all = allBytes(cfgL~ROOT) || logText(cfgL)
m0 = svcB~asker~keeps(tenB); x = svcB~purgeTenant(svcB~signin~resolve(sidB)); m1 = svcB~asker~keeps(tenB)
call report 'QA16', m0 = 1 & m1 = 0 & all~pos('PROMPTWORD') = 0 & all~pos('mcp one') = 0 & all~pos('AGREE: the base rate') = 0 & all~pos('danger') > 0, all~pos('PROMPTWORD') all~pos('mcp one') all~pos('AGREE: the base rate')

/* ---- QA18 ---- a service that ends while the provider is asked */
s = .RexxSqlSqliteSession~open(cfgL~ROOT'/tenants/'tenL'/service.sqlite')
x = s~execute("INSERT INTO question (id, plugin, tool, name, provider, model, estimate, status, at) VALUES ('Alost', 'judge', 'judge.door_judge', 'lost', 'xai', 'grok-4.7', '0.5', 'DISPATCHED', '2026-12-23T14:00:00Z')"); s~close
al = live~broker~allowance; x = al~hold(tenL, 'question:Alost', 'question judge', .array~of(.array~of('QUESTION.SENT', 1))); h0 = al~held(tenL, 'question:Alost')
x = li~stop; li = .nil
c0 = live~asker~spentToday(tenL, 'judge')
again = up(cfgL, .ShRecordedTransport~new); n0 = requests()~items
w = again~questionsPage(sidL)~value['plugins'][1]; row = lastRow(cfgL, tenL)
ok = h0 & \again~broker~allowance~held(tenL, 'question:Alost') & w['recent'][1]['status'] == 'UNCERTAIN' & abs(w['todayUsd'] - c0) < 0.0000001 & c0 > 0.5 & requests()~items = n0
call report 'QA18', ok, h0 w['recent'][1]['status'] w['todayUsd'] c0
call stopProviders
say 'VERSIONS' .ShCornerman~module_version .CmPluginManifest~module_version .CmHttpDoor~module_version .CmAskDesk~module_version      /* PV15 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  call stopProviders
  exit 1

/* ------------------------------------------------------------------ */
stopProviders: procedure expose fixPids
  do p over fixPids~space~makeArray(' ')
    if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
  end
  return

ask1: procedure expose svc K
  /* one decision through the service itself (the recorded transport answers at once); answers the body */
  use arg what, prompt = '', body = '', key = (K), s = (svc)
  if body == '' then body = '{"prompt":"'prompt'"}'
  h = .directory~new; h['content-type'] = 'application/json'
  a = s~apiCall(key, 'POST', '/api/judge/'what, '', h, body)
  if a~isA(.CmAskWait) then return 'it waits'
  return a['STATUS'] a['BODY']

state: procedure
  use arg t
  parse var t '"state":"' x '"'
  return x

why: procedure
  use arg t
  parse var t '"why":"' x '"'
  return x

lastRow: procedure
  use arg c, tenant
  s = .RexxSqlSqliteSession~open(c~ROOT'/tenants/'tenant'/service.sqlite')
  r = s~execute('SELECT * FROM question ORDER BY rowid DESC LIMIT 1')~rows[1]; s~close
  return r

start: procedure expose work li webN KL
  /* a program's call that runs while this activity serves; answers the name of its files */
  use arg what, body, key = (KL), more = ''
  webN = webN + 1; o = work'web'webN
  call putText o'.f', body
  cmd = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -X POST -H "Authorization: Bearer 'key'" -H "Content-Type: application/json" --data-binary "@'o'.f"' more 'https://cornerman.rasenfalcon.com/api/judge/'what
  address system '(' || cmd '; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  return o

finish: procedure expose li
  use arg o
  do i = 1 to 900 until .File~new(o'.done')~exists; n = li~pump(.05); end
  parse value fileBytes(o'.h') with . status .
  return .array~of(status, fileBytes(o'.b'))

door: procedure expose work li webN KL
  use arg what, body, more = ''
  return finish(start(what, body, KL, more))

mcp: procedure expose work li site webN
  use arg name, argJson, at, rev
  webN = webN + 1; o = work'web'webN
  meta = ''; more = ''
  if rev == '2026-07-28' then do
    meta = ',"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}'
    more = '-H "Mcp-Method: tools/call" -H "Mcp-Name: 'name'"'
  end
  call putText o'.f', '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"'name'","arguments":'argJson || meta'}}'
  cmd = 'curl --noproxy "*" -s -m 40 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" --data-binary "@'o'.f" -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 'rev'" -H "Authorization: Bearer 'at'"' more
  r = run1(cmd site'/mcp', o)
  return r[2]~changeStr('\"', '"')

node: procedure expose work holdDir here bridge
  /* a node with test plugins; lines: .nil no wlu.book, 'bad' one that is not sound, or the lines to sign */
  use arg name, plugs, lines = .nil, where = 'US'
  c = config(name, where)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/programs/fixtures/." "'here'tests/exempt/fixtures/." "'here'tests/questions/fixtures/." "'here'tests/allowance/fixtures/prov" "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    pb~append('PLUGIN id='d 'version=0.1 manifest='.SHA256~new(fileBytes(c~PLUGINS'/'d'/cornerman.plugin.json'))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines == 'bad' then call putText c~SECRETS'/wlu.book', 'CORNERMAN-WLU-BOOK 1'
  else if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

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

allBytes: procedure
  use arg dir
  t = ''
  call SysFileTree dir'/*', 'f.', 'FSO'
  do i = 1 to f.0; t = t || fileBytes(f.i); end
  return t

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



::class CmAskProbe
/* asks the desk itself, with a prompt that JSON in a door's body cannot carry; answers why */
::constant module_version "0.1-dev36"
::constant module_lastChanged "2026-12-24"
::method init
  expose svc acc
  use strict arg svc, acc
::method ask
  expose svc acc
  use strict arg prompt
  m = svc~plugins~manifestOf("judge")
  svc~asker~begin(acc, m, m~tools[1], "PROBE", "USER", .nil)
  q = .directory~new
  q["question"] = "probe"
  q["prompt"] = prompt
  r = svc~asker~ask(q)
  x = svc~asker~finish
  return r["why"]

::requires "CornermanAllowance.cls"

::requires "CornermanService.cls"
::requires "CornermanSelfTest.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "CornermanPluginProbe.cls"
