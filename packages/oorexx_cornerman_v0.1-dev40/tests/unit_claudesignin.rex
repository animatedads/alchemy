/* unit_claudesignin.rex -- dev39: sign in with Claude, against the sealed expectations CL01-CL20, CF01 and CF02
 * (tests/claudesignin/expected.txt, REQ-00015331).  PV18 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-24.
 * Usage: rexx tests/with_crypto.rex tests/unit_claudesignin.rex WORKDIR HOLDPKG BRIDGE
 * Pages are asked over TLS from a live listener with curl.  Anthropic's side is tests/claude_fixture.rex; its key is
 * made in scratch.  Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil; pid = ''; webN = 0
SECRET = 'cls-CLAUDESIGNIN-0123456789-NOT-REAL'
CLIENT = 'clid_01TESTtestTESTtest'
ISS = 'https://identity.anthropic.com/users'
site = 'https://cornerman.rasenfalcon.com'
httpsBridge = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
fd = work'anthropic'
address system 'mkdir -p "'fd'" "'work'policies"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=good Test CA" -keyout "'work'ca.key" -out "'work'ca.pem"'
call putText work'l.ext', 'subjectAltName=DNS:localhost' || '0a'x
call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN=localhost" -keyout "'work'l.key" -out "'work'l.csr"'
call sh 'openssl x509 -req -in "'work'l.csr" -CA "'work'ca.pem" -CAkey "'work'ca.key" -CAcreateserial -days 2 -extfile "'work'l.ext" -out "'work'l.crt"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'
do k over .array~of('k1', 'k2', 'kx'); call sh 'openssl genrsa -out "'work || k'.pem" 2048'; end
call sh 'openssl ecparam -name prime256v1 -genkey -noout -out "'work'ec.pem"'

/* ---- a node ---- */
cfg = config('n1')
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 24, 22, 0, 0)
mailer = .ShRecordedMailer~new
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, clock)

/* ---- CL01: off ---- */
li = .CmListener~new(cfg)
up = li~start(svc)
j = .directory~new
a = go(j, 'GET', '/signin'); b = go(j, 'GET', '/signin/claude'); c = go(j, 'GET', '/signin/claude/callback?state=x'); d = go(j, 'POST', '/signin/claude/create', '')
q0 = register()
e = go(j, 'GET', '/authorize?'q0'&idp_hint=claude')
src = fileBytes(here'cornerman.rex')
loaded = svcLoads('CornermanClaudeNet.cls')
ok = up & a~STATUS = 200 & a~BODY~pos('laude') = 0 & b~STATUS = 404 & c~STATUS = 404 & d~STATUS = 404 & e~STATUS = 200 & e~BODY~pos('laude') = 0 & e~BODY~pos('type="email"') > 0
ok = ok & \loaded & src~pos('if claude~on then do') > 0 & src~pos('CornermanClaudeNet.cls') > src~pos('if claude~on then do') & src~countStr('CornermanClaudeNet') = 1
call report 'CL01', ok, up li~problem a~STATUS b~STATUS c~STATUS d~STATUS e~STATUS loaded
x = li~stop

/* ---- on, with Anthropic on a loopback address ---- */
cfg~claudesignin = 'ON'; cfg~CLAUDECLIENT = CLIENT; cfg~OUTSIDECA = work'ca.pem'
cfg~PRIVACYURL = 'https://www.rasenfalcon.com/privacy'; cfg~TERMSURL = 'https://www.rasenfalcon.com/terms'
call putText cfg~SECRETS'/claude-client.secret', SECRET || '0a'x
address system 'chmod 600 "'cfg~SECRETS'/claude-client.secret"'
settings = .CmClaudeSettings~new(cfg)
CmClaudeCalls = .context~package~loadPackage('CornermanClaudeNet.cls')~findClass('CmClaudeCalls')
net = CmClaudeCalls~new(cfg, settings)
port = fixture()
base = 'https://localhost:'port
real = net~tokenUrl net~discoveryUrl
net~tokenUrl = base'/v1/oauth/token'; net~discoveryUrl = base'/users/.well-known/openid-configuration'
call putText fd'/discovery', '{"issuer":"'ISS'","jwks_uri":"'base'/users/jwks.json"}'
call jwks 'k1'
call mode '200'
cl = svc~claudesignin(settings, net)
li = .CmListener~new(cfg)
up = li~start(svc)
if \up | settings~problem \== '' | net~problem \== '' then say 'setup:' up li~problem settings~problem net~problem

/* ---- CL03 ---- */
j = .directory~new
a = start(j); j3 = .directory~new; b = start(j3)
ch = 'https://auth.claude.com/oauth/authorize?response_type=code&client_id='CLIENT'&redirect_uri=https%3A%2F%2Fcornerman.rasenfalcon.com%2Fsignin%2Fclaude%2Fcallback&scope=openid%20email&state='
ck = a~HEAD~lower
ok = a~STATUS = 303 & a~LOC~left(ch~length) == ch & a~LOC~pos('&code_challenge_method=S256') > 0 & a~STATE~length = 43 & a~NONCE~length = 43 & a~CHALLENGE~length = 43
ok = ok & a~STATE \== b~STATE & a~NONCE \== b~NONCE & a~CHALLENGE \== b~CHALLENGE & a~LOC~pos('verifier') = 0
ok = ok & ck~pos('set-cookie: cm_claude=') > 0 & ck~pos('httponly') > 0 & ck~pos('secure') > 0 & ck~pos('samesite=lax') > 0
f = go(.directory~new, 'GET', '/signin')
ok = ok & f~BODY~pos('href="/signin/claude"') > 0 & f~BODY~pos('Continue with Claude') > 0 & real == 'https://auth.claude.com/v1/oauth/token https://identity.anthropic.com/users/.well-known/openid-configuration'
call report 'CL03', ok, a~STATUS a~LOC '|' a~HEAD

/* ---- CL05, CL09: a new person with a verified address; the other side takes 3 seconds ---- */
call mode '200 3'
call token idt(a~NONCE, 'sub-tom', 'Tom@Example.test', 'true')
n0 = mailer~sent~items
w = goBg(j, 'GET', '/signin/claude/callback?code=CODE-ONE&iss='enc(ISS)'&state='a~STATE)
do i = 1 to 100 until logCount('token') > 0; n = li~pump(.05); end
slow = 0
do i = 1 to 5
  t = time('R'); h = go(.directory~new, 'GET', '/health'); t = time('E')
  if h~STATUS \= 200 | t > 1 then slow = slow + 1
end
stillOut = \.File~new(w'.done')~exists
r = got(j, w)
p = fileBytes(fd'/posted'); parse var p type '0a'x pb
body = .JSON~fromJSON(pb)
ver = body['code_verifier']
ok = slow = 0 & stillOut & logCount('token') = 1 & type~left(16) == 'application/json' & body['grant_type'] == 'authorization_code' & body['code'] == 'CODE-ONE' & body['redirect_uri'] == site'/signin/claude/callback' & body['client_id'] == CLIENT & body['client_secret'] == SECRET & body~items = 6
ok = ok & b64(x2c(.SHA256~new(ver)~digest)) == a~CHALLENGE & ver~length = 43
call report 'CL05', ok, slow stillOut logCount('token') type pb~changeStr(SECRET, 'S')
call mode '200'
none1 = svc~signin~accountCount
other = go(.directory~new, 'POST', '/signin/claude/create', '')
none2 = svc~signin~accountCount
mk = go(j, 'POST', '/signin/claude/create', '')
tom = whoIs(j)
again = go(j, 'POST', '/signin/claude/create', '')
ok = r~STATUS = 200 & r~BODY~pos('tom@example.test') > 0 & r~BODY~pos(cfg~PRIVACYURL) > 0 & r~BODY~pos(cfg~TERMSURL) > 0 & r~HEAD~pos('cm_session') = 0 & none1 = 0 & other~STATUS = 400 & none2 = 0
ok = ok & mk~STATUS = 200 & tom \== .nil & again~STATUS = 400 & svc~signin~accountCount = 1 & mailer~sent~items = n0
if ok then ok = tom~EMAIL == 'tom@example.test'
call report 'CL09', ok, r~STATUS none1 other~STATUS none2 mk~STATUS again~STATUS svc~signin~accountCount

/* ---- CL04 ---- */
res = ''
t0 = logCount('token')
f = .directory~new; a = start(f); g = .directory~new; b = start(g)
call token idt(a~NONCE, 'sub-tom', 'tom@example.test', 'true')
res = res || no4(f, 'unknown state', 'code=C&iss='enc(ISS)'&state='copies('x', 43))
res = res || no4(f, 'no state', 'code=C&iss='enc(ISS))
res = res || no4(g, 'other browser', 'code=C&iss='enc(ISS)'&state='a~STATE)
res = res || no4(.directory~new, 'no cookie', 'code=C&iss='enc(ISS)'&state='a~STATE)
res = res || no4(f, 'no iss', 'code=C&state='a~STATE)
res = res || no4(f, 'used up', 'code=C&iss='enc(ISS)'&state='a~STATE)
a = start(f); res = res || no4(f, 'other iss', 'code=C&iss='enc('https://auth.claude.com')'&state='a~STATE)
a = start(f); res = res || no4(f, 'error', 'error=access_denied&code=C&iss='enc(ISS)'&state='a~STATE)
a = start(f); res = res || no4(f, 'no code', 'iss='enc(ISS)'&state='a~STATE)
a = start(f); clock~fixed = clock~fixed + .TimeSpan~fromSeconds(901)
res = res || no4(f, 'old', 'code=C&iss='enc(ISS)'&state='a~STATE)
/* the order: a wrong iss with an error is a matter of iss */
a = start(f); x = no4(f, 'order', 'error=access_denied&iss=bad&state='a~STATE)
if lastLog('claude signin refused') \== 'ISSUER' then res = res '[order' lastLog('claude signin refused')']'
/* one that is sound, 14 minutes old, for the same person */
a = start(f); clock~fixed = clock~fixed + .TimeSpan~fromSeconds(840)
call token idt(a~NONCE, 'sub-tom', 'tom@example.test', 'true')
if logCount('token') \= t0 then res = res '[sent' logCount('token') - t0']'
r = back(f, a)
if whoIs(f) == .nil then res = res '[sound one refused' r~STATUS']'
call report 'CL04', res == '', res

/* ---- CL06 ---- */
res = ''
do t over .array~of('signature', 'unknown key', 'ES256', 'HS256', 'none', 'iss', 'aud', 'expired', 'early', 'nbf', 'nonce', 'no nonce', 'no sub', 'long sub', 'sub with space', 'two parts', 'no exp')
  f = .directory~new; a = start(f)
  good = '"iss":"'ISS'","aud":"'CLIENT'","sub":"sub-tom","email":"tom@example.test","email_verified":true,"nonce":"'a~NONCE'","iat":'now()',"nbf":'now()',"exp":'now() + 600
  tk = jwt(good)
  select
    when t == 'signature' then tk = tk~left(tk~length - 6) || tk~right(6)~translate('BADC', 'ABCD')~reverse
    when t == 'unknown key' then tk = jwt(good, 'RS256', 'kx', 'kx')
    when t == 'ES256' then tk = jwt(good, 'ES256', 'ec', 'k1')
    when t == 'HS256' then tk = jwt(good, 'HS256', '', 'k1')
    when t == 'none' then tk = jwt(good, 'none', '', 'k1')
    when t == 'iss' then tk = jwt(good~changeStr(ISS, 'https://identity.anthropic.com/user'))
    when t == 'aud' then tk = jwt(good~changeStr(CLIENT, 'clid_other'))
    when t == 'expired' then tk = jwt(good~changeStr('"exp":'now() + 600, '"exp":'now() - 61))
    when t == 'early' then tk = jwt(good~changeStr('"iat":'now(), '"iat":'now() + 120))
    when t == 'nbf' then tk = jwt(good~changeStr('"nbf":'now(), '"nbf":'now() + 120))
    when t == 'nonce' then tk = jwt(good~changeStr(a~NONCE, a~NONCE~reverse))
    when t == 'no nonce' then tk = jwt(good~changeStr('"nonce"', '"nonze"'))
    when t == 'no sub' then tk = jwt(good~changeStr('"sub"', '"sup"'))
    when t == 'long sub' then tk = jwt(good~changeStr('sub-tom', copies('s', 256)))
    when t == 'sub with space' then tk = jwt(good~changeStr('sub-tom', 'sub tom'))
    when t == 'two parts' then tk = tk~left(tk~lastPos('.') - 1)
    when t == 'no exp' then tk = jwt(good~changeStr('"exp"', '"exq"'))
  end
  call token tk
  r = back(f, a)
  if r~STATUS \= 400 | r~HEAD~pos('cm_session') > 0 | r~BODY~pos('type="email"') = 0 | svc~signin~accountCount \= 1 then res = res '['t r~STATUS lastLog('claude signin')']'
end
f = .directory~new; a = start(f); call token jwt(good~changeStr(',"nonce"', ',"was"')~changeStr('}', '') || ',"nonce":"'a~NONCE'"'); r = back(f, a)
if whoIs(f) == .nil then res = res '[the good one' r~STATUS lastLog('claude signin')']'
call report 'CL06', res == '', res

/* ---- CL07 ---- */
n1 = logCount('discovery') logCount('jwks')
f = .directory~new; r = signC(f, 'sub-tom', 'tom@example.test', 'true')
n2 = logCount('discovery') logCount('jwks')
call jwks 'k1 k2'
f = .directory~new; a = start(f); call token idt(a~NONCE, 'sub-tom', 'tom@example.test', 'true', 'k2'); r = back(f, a)
n3 = logCount('discovery') logCount('jwks')
ok = n1 == n2 & whoIs(f) \== .nil & n3 == n2~word(1) + 1 n2~word(2) + 1
/* another host */
net2 = CmClaudeCalls~new(cfg, settings); net2~tokenUrl = net~tokenUrl; net2~discoveryUrl = net~discoveryUrl
call putText fd'/discovery', '{"issuer":"'ISS'","jwks_uri":"https://127.0.0.1:'port'/users/jwks.json"}'
tk = .directory~new; tk~CODE = 'C'; tk~VERIFIER = 'V'; tk~REDIRECT = 'R'; tk~CLIENT = CLIENT
o = net2~exchange(tk)
call putText fd'/discovery', '{"issuer":"https://identity.example","jwks_uri":"'base'/users/jwks.json"}'
o2 = net2~exchange(tk)
call putText fd'/discovery', '{"issuer":"'ISS'","jwks_uri":"'base'/users/jwks.json"}'
o3 = net2~exchange(tk)
n4 = logCount('jwks')
o4 = net2~exchange(tk); keptN = logCount('jwks') - n4
netSrc = fileBytes(here'CornermanClaudeNet.cls')
ok = ok & o~CODE == 'KEYS_ELSEWHERE' & o~KEYS == .nil & o2~CODE == 'KEYS_ELSEWHERE' & o3~CODE == '' & o4~CODE == '' & keptN = 0 & net2~KEEP_SECONDS = 86400 & netSrc~pos('- fetched < self~KEEP_SECONDS') > 0
call report 'CL07', ok, n1 '|' n2 '|' n3 '|' o~CODE o2~CODE o3~CODE keptN

/* ---- CL08 ---- */
f = .directory~new; r = signC(f, 'sub-tom', 'new-address@example.test', 'true')
w = whoIs(f)
f2 = .directory~new; r2 = signC(f2, 'sub-tom', '', '')
ok = w \== .nil & whoIs(f2) \== .nil
if ok then ok = w~ACCOUNT == tom~ACCOUNT & w~EMAIL == 'tom@example.test' & svc~signin~accountCount = 1
call report 'CL08', ok, r~STATUS r2~STATUS

/* ---- CL10 ---- */
annS = signIn(svc, mailer, 'ann@example.test'); ann = svc~signin~resolve(annS)
nm = mailer~sent~items
f = .directory~new; r = signC(f, 'sub-ann', 'Ann@example.test', 'true')
w = whoIs(f)
f2 = .directory~new; r2 = signC(f2, 'sub-ann', 'elsewhere@example.test', 'true'); w2 = whoIs(f2)
ok = w \== .nil & w2 \== .nil
if ok then ok = w~ACCOUNT == ann~ACCOUNT & w2~ACCOUNT == ann~ACCOUNT & mailer~sent~items = nm
call report 'CL10', ok, r~STATUS r2~STATUS

/* ---- CL11 ---- */
res = ''
bobS = signIn(svc, mailer, 'bob@example.test'); bob = svc~signin~resolve(bobS)
/* not verified, with an account here; the link confirmed in another browser joins nothing */
f = .directory~new; nm = mailer~sent~items; r = signC(f, 'sub-bob', 'bob@example.test', '')
if whoIs(f) \== .nil | mailer~sent~items \= nm + 1 | r~BODY~pos('sign-in link') = 0 then res = res '[bob 1' r~STATUS']'
g = .directory~new; x = confirmLast(g)
if whoIs(g) == .nil then res = res '[bob elsewhere not signed in]'
f = .directory~new; r = signC(f, 'sub-bob', 'bob@example.test', '')
if whoIs(f) \== .nil then res = res '[bob joined from elsewhere]'
/* another address confirmed in this browser joins nothing */
x = svc~signin~request('ann@example.test'); f9 = f~copy; x = confirmLast(f9)
if svc~signin~identityAccount(ISS, 'sub-bob') \== '' then res = res '[ann got it]'
/* now the same browser */
x = svc~signin~request('bob@example.test'); x = confirmLast(f)
w = whoIs(f); f2 = .directory~new; r = signC(f2, 'sub-bob', 'bob@example.test', ''); w2 = whoIs(f2)
if w == .nil | w2 == .nil then res = res '[bob 2]'
else if w~ACCOUNT \== bob~ACCOUNT | w2~ACCOUNT \== bob~ACCOUNT then res = res '[bob 3]'
/* "true" as a text is not verified, and there is no account yet */
nA = svc~signin~accountCount
f = .directory~new; r = signC(f, 'sub-eve', 'victim@example.test', '"true"')
if whoIs(f) \== .nil | svc~signin~accountCount \= nA | go(f, 'POST', '/signin/claude/create', '')~STATUS \= 400 then res = res '[victim]'
f = .directory~new; r = signC(f, 'sub-eve', 'victim2@example.test', 'false')
if whoIs(f) \== .nil | svc~signin~accountCount \= nA then res = res '[victim2]'
/* verified, but the account has another Claude identity */
f = .directory~new; nm = mailer~sent~items; r = signC(f, 'sub-bob-2', 'bob@example.test', 'true')
if whoIs(f) \== .nil | mailer~sent~items \= nm + 1 | svc~signin~identityAccount(ISS, 'sub-bob-2') \== '' then res = res '[second identity]'
x = confirmLast(f)
if svc~signin~identityAccount(ISS, 'sub-bob-2') \== bob~ACCOUNT | svc~signin~identityAccount(ISS, 'sub-bob') \== '' then res = res '[second not in place]'
/* what waits is over after 15 minutes */
f = .directory~new; r = signC(f, 'sub-bob-3', 'bob@example.test', 'true')
clock~fixed = clock~fixed + .TimeSpan~fromSeconds(901)
x = svc~signin~request('bob@example.test'); x = confirmLast(f)
if svc~signin~identityAccount(ISS, 'sub-bob-3') \== '' then res = res '[late]'
call report 'CL11', res == '', res

/* ---- CL12 ---- */
res = ''
do m over .array~of('', 'nobody', 'a b@example.test')
  f = .directory~new; r = signC(f, 'sub-none', m, 'true')
  if r~STATUS \= 400 | r~BODY~pos('type="email"') = 0 | r~BODY~pos('no e-mail address') = 0 | whoIs(f) \== .nil then res = res '['m r~STATUS']'
end
call report 'CL12', res == '', res

/* ---- CL13, CL14 ---- */
res = ''
q1 = register()
f = .directory~new
p1 = go(f, 'GET', '/authorize?'q1)
if p1~BODY~pos('href="/signin/claude"') = 0 | p1~BODY~pos('type="email"') = 0 then res = res '[no hint]'
f = .directory~new
p2 = go(f, 'GET', '/authorize?'q1'&idp_hint=claude')
if p2~STATUS \= 303 | p2~LOC \== '/signin/claude' | f['cm_tx'] == .nil then res = res '[hint' p2~STATUS p2~LOC']'
r = signC(f, 'sub-tom', 'tom@example.test', 'true')
if r~STATUS \= 303 | r~LOC \== '/authorize/continue' then res = res '[after' r~STATUS r~LOC']'
c1 = go(f, 'GET', '/authorize/continue')
if c1~BODY~pos('name="decision"') = 0 then res = res '[consent' c1~STATUS']'
p3 = go(f, 'GET', '/authorize?'q1'&idp_hint=claude')
if p3~STATUS \= 200 | p3~BODY~pos('name="decision"') = 0 then res = res '[signed in' p3~STATUS']'
call report 'CL13', res == '', res
/* a new person on the same way lands there too */
res = ''
ok = c1~BODY~pos('Test client') > 0 & c1~BODY~pos('client.example.com') > 0 & c1~BODY~pos('tom@example.test') > 0
if \ok then res = '[names]' c1~BODY~right(900)
fields = hidden(c1~BODY)
/* ann signs in in this browser meanwhile */
r = signC(f, 'sub-ann', 'ann@example.test', 'true')
d1 = go(f, 'POST', '/authorize', fields'&decision=allow')
if d1~STATUS \= 200 | d1~BODY~pos('ann@example.test') = 0 | d1~BODY~pos('name="decision"') = 0 | d1~LOC \== '' then res = res '[not shown again' d1~STATUS d1~LOC']'
d2 = go(f, 'POST', '/authorize', hidden(d1~BODY)'&decision=allow')
if d2~STATUS \= 303 | d2~LOC~pos('https://client.example.com/cb?code=') \= 1 | d2~LOC~pos('state=ST1') = 0 then res = res '[allow' d2~STATUS d2~LOC']'
if tokenFor(d2~LOC) \== ann~ACCOUNT then res = res '[whose token]'
call report 'CL14', res == '', res

/* ---- CL15 ---- */
call putText work'policies/abc.policy', .array~of('ID=abc', 'COMPANY=ABC Holdings Ltd', 'VERSION=3', 'DOMAINS=abc.example', 'PAYER=ABC pays', 'SUMMARIES=REQUIRED', 'ZONE.PERSONAL=UKEU', 'ZONE.CUSTOMER=UKEU', 'PROTECTION=UK GDPR, EU GDPR', 'CUSTOMER_PREFIX=ABC-', 'RECIPIENTS=GB')~makeString('L', '0a'x) || '0a'x
x = svc~reloadPolicies
nA = svc~signin~accountCount; nm = mailer~sent~items
f = .directory~new; r = signC(f, 'sub-carol', 'carol@abc.example', 'true')
f2 = .directory~new; r2 = signC(f2, 'sub-carol', 'carol@abc.example', '')
m = go(.directory~new, 'POST', '/signin', 'email=carol%40abc.example')
m2 = go(.directory~new, 'POST', '/signin', 'email=zoe%40example.test')
ok = r~STATUS = 200 & r~BODY~pos('ABC Holdings Ltd accounts sign in at') > 0 & r2~BODY~pos('ABC Holdings Ltd accounts sign in at') > 0 & m~BODY~pos('ABC Holdings Ltd accounts sign in at') > 0
ok = ok & whoIs(f) == .nil & svc~signin~accountCount = nA & svc~signin~identityAccount(ISS, 'sub-carol') == '' & mailer~sent~items = nm + 1 & m2~BODY~pos('on its way') > 0
call report 'CL15', ok, r~STATUS r~BODY~right(200) m~BODY~right(200) mailer~sent~items - nm

/* ---- CF01, CF02 ---- */
t2 = holdDir'tests/test2_haiku/'
svc~vault~store(ann~TENANT, 'xai', 'xai-CONFIRMBY-0123456789', '1.00', '10.00')
sid = signIn(svc, mailer, 'ann@example.test')
call stuck sid
svc~broker~confirmAt = site'/opinions'
p0 = prep(sid); p1 = prep(sid, 'client'); p2 = prep(sid, 'model'); nq = quotes(ann~TENANT)
ok = p1~ok
if ok then ok = \p1~value~hasIndex('confirmAt') & p1~value['confirmation']~pos('opinion.send') = 0 & p1~value['confirmation']~pos('http') = 0 & p1~value['confirmation']~pos('client asks the person') > 0 & p1~value['estimatedCostUsd'] == p0~value['estimatedCostUsd'] & p1~value['packetSha256'] == p0~value['packetSha256']
if ok then do
  s1 = svc~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', p1~value['quoteId']), sid)
  ok = \s1~ok & s1~code == 'NOT_CONFIRMED' & svc~confirmOpinion(p1~value['quoteId'], sid)~ok
end
call report 'CF01', ok, p1~code p1~detail
ok = \p2~ok & p2~code == 'INVALID_ARGUMENT' & nq = 2 & p0~ok
if ok then ok = p0~value['confirmAt'] == site'/opinions' & p0~value['confirmation'] == 'Give the user this address to confirm the billed call:' site'/opinions. A model cannot confirm it. After the user says it is confirmed, call opinion.send.'
call report 'CF02', ok, p2~code nq

/* ---- CL18 ---- */
res = ''
call mode '200 3'
f = .directory~new; a = start(f); call token idt(a~NONCE, 'sub-tom', 'tom@example.test', 'true')
g = .directory~new; b = start(g)
n = logCount('token')
w = goBg(f, 'GET', '/signin/claude/callback?code=C&iss='enc(ISS)'&state='a~STATE)
do i = 1 to 100 until logCount('token') > n; k = li~pump(.05); end
r2 = back(g, b)
r1 = got(f, w)
if net~places \= 1 | r2~STATUS \= 503 | r2~HEAD~lower~pos('retry-after') = 0 | whoIs(f) == .nil then res = res '[room' net~places r2~STATUS r1~STATUS']'
call mode '200'
call token idt(b~NONCE, 'sub-tom', 'tom@example.test', 'true')
r2 = back(g, b)
if whoIs(g) == .nil then res = res '[used up' r2~STATUS']'
/* an error of the other side */
call mode '400'
f = .directory~new; a = start(f); call token '{"error":"invalid_grant","error_description":"SECRET-OTHER-TEXT"}', .true; r = back(f, a)
if r~STATUS \= 400 | r~BODY~pos('SECRET-OTHER') > 0 | lastLog('claude signin refused') \== 'EXCHANGE_400 invalid_grant' then res = res '[400' r~STATUS lastLog('claude signin refused')']'
call mode '200'
/* nobody there; and one that takes too long */
net~tokenUrl = 'https://localhost:1/v1/oauth/token'
f = .directory~new; a = start(f); r = back(f, a)
if r~STATUS \= 503 | r~BODY~pos('cannot be reached') = 0 then res = res '[closed' r~STATUS']'
net~tokenUrl = base'/v1/oauth/token'
call mode '200 14'
f = .directory~new; a = start(f); t = time('R'); r = back(f, a); t = time('E')
if r~STATUS \= 503 | r~BODY~pos('cannot be reached') = 0 | t > 13.5 then res = res '[slow' r~STATUS t']'
call mode '200'
/* every place is free again */
f = .directory~new; r = signC(f, 'sub-tom', 'tom@example.test', 'true')
if whoIs(f) == .nil then res = res '[place not given back' r~STATUS']'
call report 'CL18', res == '', res

/* ---- CL16 ---- */
address system 'mkdir -p "'cfg~SNAPSHOTS'"'
s1 = svc~snapshot(cfg~SNAPSHOTS'/retained.zip')
e1 = svc~exportTenant(ann~TENANT, work'ann.zip')
cfg2 = config('n2')
address system 'cp "'cfg~SECRETS'/transfer.key" "'cfg2~SECRETS'/transfer.key"'
svc2 = .ShCornerman~new(cfg2, mailer, .ShRecordedTransport~new, clock)
i2 = svc2~importTenant(work'ann.zip')
there = svc2~signin~identityAccount(ISS, 'sub-ann')
pg = svc~purgeTenant(ann)
x = svc~restore(cfg~SNAPSHOTS'/retained.zip', work'peek')
inSnap = idRows(work'peek/accounts.sqlite', 'sub-ann') idRows(work'peek/accounts.sqlite', 'sub-tom')
ok = s1 == 'OK' & e1 == 'OK' & i2 == 'OK' & there == ann~ACCOUNT & pg & svc~signin~identityAccount(ISS, 'sub-ann') == '' & svc~signin~identityAccount(ISS, 'sub-tom') == tom~ACCOUNT & inSnap == '0 1'
call report 'CL16', ok, s1 e1 i2 there pg inSnap

/* ---- CL19 ---- */
c19 = .CmClaudeSignin~new(svc, settings, clock)
first = c19~begin('')
parse value first~COOKIE with '=' ck ';'
parse value first~LOCATION with '&state=' st '&'
do 2000; x = c19~begin(ck); end
parse var x . ; last = c19~begin(ck)
parse value last~LOCATION with '&state=' st2 '&'
t1 = c19~take(ck, args('state', st, 'iss', ISS, 'code', 'C')); t2c = c19~take(ck, args('state', st2, 'iss', ISS, 'code', 'C'))
claudeSrc = fileBytes(here'CornermanClaude.cls')
ok = c19~kept == '1999 0' & t1~KIND == 'REFUSED' & t2c~KIND == 'TICKET' & claudeSrc~pos('Sql') = 0 & claudeSrc~pos('charout') = 0 & claudeSrc~pos('lineout') = 0
clock~fixed = clock~fixed + .TimeSpan~fromSeconds(901)
x = c19~begin(ck)
ok = ok & c19~kept == '1 0'
call report 'CL19', ok, c19~kept t1~KIND t2c~KIND

/* ---- CL17 ---- */
x = li~stop
logs = ''
address system 'find "'cfg~LOGS'" -type f' with output using (files. )
do i = 1 to files.0; logs = logs || fileBytes(files.i); end
res = ''
do t over .array~of(SECRET, 'CODE-ONE', ver, 'eyJ', 'sub-tom', 'sub-bob', 'sub-ann', 'tom@example', 'bob@example', 'victim', 'SECRET-OTHER', first~COOKIE, a~STATE, a~NONCE, '?code', '&state')
  if logs~pos(t) > 0 then res = res '['t~left(20)']'
end
do t over .array~of('claude signin refused STATE', 'claude signin refused ISSUER', 'claude signin refused TOKEN_NONCE', 'claude signin refused TOKEN_ALGORITHM_REJECTED', 'to RS256 in the Claude Console', 'claude signin finish SIGNED_IN KNOWN', 'claude signin refused NOT_REACHED', '/signin/claude/callback')
  if logs~pos(t) = 0 then res = res '[missing' t']'
end
call report 'CL17', res == '', res

/* ---- CL02 ---- */
res = ''
good = cfg~copy; good~LISTENPORT = 1
if selfLines(cfg)~pos('selftest PASS claudesignin') = 0 then res = res '[sound]'
c = cfg~copy; x = c~remove('CLAUDESIGNIN'); if selfLines(c)~pos('selftest NOTE claudesignin') = 0 then res = res '[off]'
sf = cfg~SECRETS'/claude-client.secret'
do t over .array~of('CLAUDECLIENT', 'CLAUDECLIENT=a b', 'OUTSIDECA', 'OUTSIDECA='work'nothing.pem', 'PRIVACYURL', 'PRIVACYURL=http://x.example/p', 'TERMSURL', 'TERMSURL=https://x.example/"x', 'CLAUDESIGNIN=MAYBE', 'secret gone', 'secret empty', 'secret mode')
  c = cfg~copy
  want = 'CLAUDE_CONFIG'
  select
    when t == 'secret gone' then do; address system 'mv "'sf'" "'sf'.x"'; want = 'CLAUDE_SECRET'; end
    when t == 'secret empty' then do; address system 'mv "'sf'" "'sf'.x"; echo > "'sf'"; chmod 600 "'sf'"'; want = 'CLAUDE_SECRET'; end
    when t == 'secret mode' then do; address system 'chmod 640 "'sf'"'; want = 'CLAUDE_SECRET'; end
    when t~pos('=') = 0 then x = c~remove(t)
    otherwise do; parse var t k '=' v; c[k] = v; if v~pos('nothing') > 0 then want = 'CLAUDE_CA_MISSING'; end
  end
  s = selfLines(c)
  if s~pos('selftest FAIL claudesignin' want) = 0 then res = res '[selftest' t']'
  a = command('listen', c)
  if a[1] \= 1 | a[2]~pos('listen REFUSED' want) = 0 then res = res '['t':' a[1] a[2]~right(120)']'
  if t~word(1) == 'secret' then do; address system 'test -f "'sf'.x" && mv -f "'sf'.x" "'sf'"; chmod 600 "'sf'"'; end
end
parse value fileBytes(here'CornermanSelfTest.cls') with '::method checkClaude' body2 '::method checkListener'
if body2~pos('.Socket') > 0 | body2~pos('ClaudeNet') > 0 | claudeSrc~pos('.Socket') > 0 then res = res '[it reaches the net]'
call report 'CL02', res == '', res

/* ---- CL20 ---- */
man = fileBytes(here'tools/mi/MANIFEST.txt')
ok = .true
do w over .array~of('config claudesignin=ON', 'config claudeclient=', 'config privacyurl=', 'config termsurl=', 'secret claude-client.secret | 600', 'outbound tcp 443 auth.claude.com', 'outbound tcp 443 identity.anthropic.com', 'optional claudesignin claudesignin claudeclient privacyurl termsurl')
  if man~pos(w) = 0 then do; ok = .false; say '  missing in the manifest:' w; end
end
call report 'CL20', ok

if pid \== '' then address system 'kill' pid '2>/dev/null'
say 'VERSIONS' .ShCornerman~module_version .CmClaudeSignin~module_version CmClaudeCalls~module_version .CmHttpDoor~module_version .ShSignin~module_version .ShOAuth~module_version
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  if pid \== '' then address system 'kill' pid '2>/dev/null'
  exit 1

/* ------------------------------------------------------------------ */
fixture: procedure expose work here fd httpsBridge pid
  ready = work'fix.ready'
  address system 'rexx "'here'tests/claude_fixture.rex" "'work'l.crt" "'work'l.key" "'ready'" "'fd'" "'httpsBridge'" > "'work'fix.log" 2>&1 & echo $! > "'work'fix.pid"'
  do i = 1 to 200 while \.File~new(ready)~exists; call SysSleep 0.1; end
  pid = linein(work'fix.pid')
  if \.File~new(ready)~exists then do; say 'the stand-in did not start:' fileBytes(work'fix.log'); return 0; end
  return linein(ready)

mode: procedure expose fd
  use arg line
  call putText fd'/mode.new', line || '0a'x
  address system 'mv "'fd'/mode.new" "'fd'/mode"'
  return

token: procedure expose fd
  /* what the token endpoint answers next: an ID token, or a whole body */
  use arg t, whole = .false
  if whole \== .true then t = '{"access_token":"at-1","token_type":"Bearer","expires_in":3600,"scope":"openid email","id_token":"'t'"}'
  call putText fd'/token', t
  return

jwks: procedure expose fd work
  use arg names
  t = ''
  do k over names~makeArray(' ')
    address system 'openssl rsa -in "'work || k'.pem" -noout -modulus' with output stem o.
    parse var o.1 '=' hex
    t = t || ',{"kty":"RSA","use":"sig","alg":"RS256","kid":"'k'","n":"'b64(x2c(hex))'","e":"AQAB"}'
  end
  call putText fd'/jwks', '{"keys":['t~substr(2)']}'
  return

jwt: procedure expose work
  /* a signed token; claims without their braces */
  use arg claims, alg = 'RS256', key = 'k1', kid = 'k1'
  in = b64('{"alg":"'alg'","typ":"JWT","kid":"'kid'"}')'.'b64('{'claims'}')
  if alg == 'none' then return in'.'
  if alg == 'HS256' then return in'.'b64(copies('h', 32))
  call putText work'jwt.in', in
  call sh 'openssl dgst -sha256 -sign "'work || key'.pem" -out "'work'jwt.sig" "'work'jwt.in"'
  return in'.'b64(fileBytes(work'jwt.sig'))

idt: procedure expose work clock ISS CLIENT
  use arg nonce, sub, mail, verified, key = 'k1'
  numeric digits 20
  c = '"iss":"'ISS'","aud":"'CLIENT'","sub":"'sub'","nonce":"'nonce'","iat":'now()',"nbf":'now()',"exp":'now() + 600
  if mail \== '' then c = c',"email":"'mail'"'
  if verified \== '' then c = c',"email_verified":'verified
  return jwt(c, 'RS256', key, key)

now: procedure expose clock
  numeric digits 20
  return (clock~now~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000

b64: procedure
  use arg bytes
  return bytes~encodeBase64~changeStr('0d0a'x, '')~changeStr('0a'x, '')~translate('-_', '+/')~strip('T', '=')

enc: procedure
  use arg t
  return .AuthUriCodec~encodeComponent(t)

start: procedure expose work li site webN
  /* the way out: the answer, with STATE, NONCE and CHALLENGE */
  use arg jar
  a = go(jar, 'GET', '/signin/claude')
  parse value a~LOC with '&state=' s '&nonce=' n '&code_challenge=' c '&'
  a~STATE = s; a~NONCE = n; a~CHALLENGE = c
  return a

back: procedure expose work li site webN ISS
  use arg jar, a
  return go(jar, 'GET', '/signin/claude/callback?code=C&iss='enc(ISS)'&state='a~STATE)

signC: procedure expose work li site webN ISS CLIENT clock fd
  /* the whole way for one person */
  use arg jar, sub, mail, verified
  a = start(jar)
  call token idt(a~NONCE, sub, mail, verified)
  return back(jar, a)

no4: procedure expose work li site webN svc fd
  /* a callback that must come to nothing; a sound token is ready, so only the check stops it */
  use arg jar, label, query
  n = logCount('token')
  r = go(jar, 'GET', '/signin/claude/callback?'query)
  if r~STATUS = 400 & r~HEAD~pos('cm_session') = 0 & logCount('token') = n & r~BODY~pos('href="/signin/claude"') > 0 & r~BODY~pos('type="email"') > 0 & svc~signin~accountCount = 1 then return ''
  return ' ['label':' r~STATUS logCount('token') - n']'

logCount: procedure expose fd
  use arg w
  n = 0
  do l over fileBytes(fd'/log')~makeArray; if l == w then n = n + 1; end
  return n

lastLog: procedure expose cfg
  /* what follows the given words in the last log line that has them */
  use arg words
  address system 'grep -rhF "'words'" "'cfg~LOGS'" | grep -v "Claude Console" | sort | tail -1' with output stem o.
  if o.0 = 0 then return ''
  t = o.1~substr(o.1~pos(words) + words~length)
  parse var t t '"'
  return t~strip

confirmLast: procedure expose work li site webN mailer
  /* the last sign-in link, confirmed in the browser of this jar */
  use arg jar
  parse value mailer~sent[mailer~sent~items]~TEXT with . '?t=' tok '0a'x .
  return go(jar, 'POST', '/signin/confirm', 't='tok~strip)

whoIs: procedure expose svc
  use arg jar
  if jar['cm_session'] == .nil then return .nil
  return svc~signin~resolve(jar['cm_session'])

register: procedure expose work li site webN
  /* a client of the MCP kind; answers the query of its /authorize */
  webN = webN + 1
  o = work'web'webN
  call putText o'.f', '{"client_name":"Test client","redirect_uris":["https://client.example.com/cb"]}'
  w = run0(curl() '-X POST --data-binary "@'o'.f" -H "Content-Type: application/json" -D "'o'.h" -o "'o'.b"' site'/register', o)
  parse value fileBytes(o'.b') with '"client_id":"' id '"'
  return 'response_type=code&client_id='id'&redirect_uri=https%3A%2F%2Fclient.example.com%2Fcb&state=ST1&code_challenge='b64(x2c(.SHA256~new(copies('v', 43))~digest))'&code_challenge_method=S256&resource='enc(site'/mcp')

tokenFor: procedure expose svc site q1
  /* the account that a code of the client's address stands for */
  use arg loc
  parse var loc '?' q; parse value '&'q with '&code=' code '&'
  t = svc~oauth~token(args('grant_type', 'authorization_code', 'code', code, 'client_id', clientOf(), 'redirect_uri', 'https://client.example.com/cb', 'resource', site'/mcp', 'code_verifier', copies('v', 43)))
  if t~STATUS \= 200 then return 'no token' t~BODY['error']
  h = .directory~new; h['Authorization'] = 'Bearer' t~BODY['access_token']
  return svc~oauth~bearer(h)

clientOf: procedure expose q1
  parse var q1 'client_id=' id '&'
  return id

hidden: procedure
  /* the hidden fields of a page's form */
  use arg t
  out = ''
  do while t~pos('type="hidden"') > 0
    parse var t 'type="hidden" name="' n '" value="' v '"' t
    out = out'&'n'='v
  end
  return out~substr(2)

curl: procedure expose work li
  return 'curl --noproxy "*" -s -m 25 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port

run0: procedure expose li
  use arg cmd, o
  address system '(' || cmd '; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  do i = 1 to 600 until .File~new(o'.done')~exists; n = li~pump(.05); end
  return o

goBg: procedure expose work li site webN
  /* a request that runs while this activity serves; answers its file name for got() */
  use arg jar, verb, path, form = ''
  webN = webN + 1
  o = work'web'webN
  cmd = curl() '-D "'o'.h" -o "'o'.b" -X' verb
  ck = ''
  do n over jar~allIndexes~sort; ck = ck'; 'n'='jar[n]; end
  if ck \== '' then cmd = cmd '-H "Cookie: 'ck~substr(3)'"'
  if verb == 'POST' then do
    call putText o'.f', form
    cmd = cmd '--data-binary "@'o'.f" -H "Content-Type: application/x-www-form-urlencoded" -H "Origin: 'site'"'
  end
  address system '(' || cmd '"'site || path'"; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  return o

got: procedure expose li
  use arg jar, o
  do i = 1 to 600 until .File~new(o'.done')~exists; n = li~pump(.05); end
  r = .directory~new
  r~HEAD = fileBytes(o'.h')~changeStr('0d'x, '')
  r~BODY = fileBytes(o'.b')
  r~LOC = ''
  parse value r~HEAD with . status .
  r~STATUS = status
  do l over r~HEAD~makeArray
    parse var l n ':' v
    if n~lower == 'location' then r~LOC = v~strip
    if n~lower == 'set-cookie' then do
      parse value v~strip with cn '=' cv ';' rest
      if rest~pos('Max-Age=0') > 0 then x = jar~remove(cn)
      else jar[cn] = cv
    end
  end
  return r

go: procedure expose work li site webN
  use arg jar, verb, path, form = ''
  return got(jar, goBg(jar, verb, path, form))

svcLoads: procedure
  /* is a file loaded in this process as part of the service or the listener? */
  use arg name
  do p over .array~of(.ShCornerman~package, .CmListener~package)
    do q over p~importedPackages; if filespec('name', q~name) == name then return .true; end
  end
  return .false

idRows: procedure
  use arg file, sub
  if \.File~new(file)~exists then return 'NOFILE'
  s = .RexxSqlSqliteSession~open(file)
  r = s~executeBound('SELECT count(*) AS n FROM account_identity WHERE subject = ?', .array~of(.array~of('TEXT', sub)))
  s~close
  return r~rows[1]['N']

quotes: procedure expose cfg
  use arg tenant
  address system 'find "'cfg~ROOT'/tenants/'tenant'" -name "*.sqlite"' with output stem o.
  do i = 1 to o.0
    s = .RexxSqlSqliteSession~open(o.i)
    r = s~execute('SELECT count(*) AS n FROM quote')
    s~close
    if r~status \= 'ERROR' then return r~rows[1]['N']
  end
  return 'NONE'

prep: procedure expose svc
  use arg s, by = ''
  a = args('sessionId', 's3', 'ask', 'Does S add anything beyond the verdict of A?', 'provider', 'xai')
  if by \== '' then a['confirmBy'] = by
  return svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', a, s)

stuck: procedure expose svc t2
  use arg s
  q = .stream~new(t2'question.txt')~arrayIn~makeString('L', ' ')
  cpt = .stream~new(t2'concepts.src')~arrayIn~makeString('L', '0a'x)
  do n = 0 to 3
    a = args('sessionId', 's3', 'reply', .stream~new(t2'reply_'n'.txt')~arrayIn~makeString('L', '0a'x))
    if n = 0 then do; a['question'] = q; a['concepts'] = cpt; end
    r = svc~dispatch('SLEEPERHOLD.HOLD.CHECK', a, s)
  end
  return

command:
  use arg cmdWord, cc
  cmdFile = work'cmd.conf'
  call SysFileDelete cmdFile
  do ck over cc~allIndexes~sort; call lineout cmdFile, ck~lower || '=' || cc[ck]; end
  call lineout cmdFile
  co = .array~new
  address system 'timeout -s KILL 60 rexx' here || 'cornerman.rex' cmdWord '--config' cmdFile with output using (co) error using (co)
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
  use arg name
  d = work || name
  c = .directory~new
  c~ROOT = d'/state'; c~SECRETS = d'/secrets'; c~LOGS = d'/logs'; c~ROLEFILE = d'/role'; c~SNAPSHOTS = d'/snapshots'
  c~POLICIES = work'policies'
  c~NODE = 'newyork1'; c~ZONE = 'US'
  c~HOLDPKG = holdDir; c~SERVICEPKG = here; c~BRIDGE = bridge; c~CRYPTOBRIDGE = bridge
  c~LISTENPORT = 0; c~TLSCERT = work'tls.crt'; c~TLSKEY = work'tls.key'; c~LISTENWORKERS = 4
  address system "mkdir -p '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main=newyork1' || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', .CmTestZones~placed('xai'))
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
::requires "CornermanListener.cls"
::requires "CornermanClaude.cls"
::requires "CornermanSelfTest.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "json.cls"
