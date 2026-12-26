/* unit_linked.rex -- dev41: a customer's own Claude organization pays, against the sealed expectations LB01-LB22
 * (tests/linked/expected.txt, REQ-00015451).  PV20 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-25.
 * Usage: rexx tests/with_crypto.rex tests/unit_linked.rex WORKDIR HOLDPKG BRIDGE
 * Pages are asked over TLS from a live listener with curl.  Anthropic's side is tests/linked_fixture.rex: this shows what
 * Cornerman sends and does, and not that the real side takes it.  Prints "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
signal on syntax name died
li = .nil; pid = ''; webN = 0
SECRET = 'cls-LINKED-0123456789-NOT-REAL'; OPKEY = 'sk-ant-OPERATOR-0123456789-NOT-REAL'
CLIENT = 'clid_01TESTtestTESTtest'
ISS = 'https://identity.anthropic.com/users'
KEY = 'sk-ant-CUSTOMER-0123456789-NOT-REAL'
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
t2 = holdDir'tests/test2_haiku/'
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 25, 21, 0, 0)
mailer = .ShRecordedMailer~new

/* ---- a node with one plugin that may ask; not set up for links ---- */
cfg = config('n1')
cfg~PLUGINS = work'n1/plugins'
address system 'mkdir -p "'cfg~PLUGINS'"; cp -r "'here'tests/questions/fixtures/." "'cfg~PLUGINS'/"'
zk = linein(cfg~SECRETS'/zone.key'); call lineout cfg~SECRETS'/zone.key'
call putText cfg~SECRETS'/plugins.book', .CmPluginBook~signText(.array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=judge version=0.1 manifest='.SHA256~new(fileBytes(cfg~PLUGINS'/judge/cornerman.plugin.json'))~digest~lower 'dir=judge default=ON'), zk)
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = work'ca.pem'; cfg~OUTSIDETIMEOUT = 20; cfg~ASKTIMEOUT = 40
CmEgress = .context~package~loadPackage('CornermanEgress.cls')~findClass('CmEgress')
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, clock)
svc~outside(CmEgress~new(cfg))
sidTom = signIn(svc, mailer, 'tom@example.test'); tom = svc~signin~resolve(sidTom)
sidAnn = signIn(svc, mailer, 'ann@example.test'); ann = svc~signin~resolve(sidAnn)
jt = .directory~new; jt['cm_session'] = sidTom
ja = .directory~new; ja['cm_session'] = sidAnn
call stuck sidTom; call stuck sidAnn

/* ---- LB01, LB03 ---- */
li = .CmListener~new(cfg)
up = li~start(svc)
a = go(jt, 'GET', '/keys'); b = go(jt, 'GET', '/keys/claude/callback?state=x'); c = go(jt, 'POST', '/keys', 'action=link&provider=anthropic&percall=1&daily=10')
src = fileBytes(here'cornerman.rex')
loaded = svcLoads('CornermanLinkedNet.cls')
ok = up & a~STATUS = 200 & a~BODY~pos('Link your') = 0 & b~STATUS = 404 & c~STATUS = 400 & \loaded & src~pos('if billing~on then do') > 0 & src~countStr('CornermanLinkedNet') = 1 & src~pos('CornermanLinkedNet') > src~pos('if billing~on then do')
call report 'LB01', ok, up li~problem a~STATUS b~STATUS c~STATUS loaded
x = li~stop

cfg~claudebilling = 'ON'; cfg~CLAUDECLIENT = CLIENT
call secretFile 'claude-client.secret', SECRET; call secretFile 'claude-operator.key', OPKEY
settings = .CmLinkedSettings~new(cfg)
CmLinkedCalls = .context~package~loadPackage('CornermanLinkedNet.cls')~findClass('CmLinkedCalls')
net = CmLinkedCalls~new(cfg, settings)
real = net~authBase net~apiBase
port = fixture()
net~authBase = 'https://localhost:'port; net~apiBase = 'https://localhost:'port
lk = svc~claudebilling(settings, net)
pv = svc~broker~providers
realUrl = pv~provider('anthropic')~URL
pv~provider('anthropic')~URL = 'https://localhost:'port'/v1/messages'
li = .CmListener~new(cfg)
up = li~start(svc)
if \up | settings~problem \== '' | net~problem \== '' then say 'setup:' up li~problem settings~problem net~problem

pays = ''
do id over pv~order; pays = pays id':'pv~provider(id)~PAYS~changeStr(' ', '+'); end
r1 = svc~linkAccount('openai', '1', '10', sidTom); r2 = svc~linkAccount('nobody', '1', '10', sidTom)
bad = ''
do t over .array~of('0|10', '|10', '2|1', '1001|1001', 'x|10', '-1|10'); parse var t o '|' d; if svc~linkAccount('anthropic', o, d, sidTom)~code \== 'BAD_CAP' then bad = bad t; end
g = go(jt, 'GET', '/keys')
ok = pays~strip == 'xai:key openai:key anthropic:key+linked deepseek:key' & r1~code == 'NOT_LINKABLE' & r2~code == 'UNKNOWN_PROVIDER' & bad == '' & g~BODY~countStr('value="link"') = 1 & lk~kept = 0
call report 'LB03', ok, pays r1~code r2~code bad lk~kept

/* ---- LB05 ---- */
b = g~BODY
at = b~pos('<button type="submit">Link your Claude organization</button>')
ok = at > 0
do w over .array~of('Claude Platform credit, not your Claude subscription', 'Anthropic bills your organization directly', 'Admin or Billing role', "Cornerman's organization at Anthropic, with its data settings and not with yours")
  k = b~pos(w); if k = 0 | k > at then do; ok = .false; say '  not before the button:' w; end
end
call report 'LB05', ok

/* ---- LB04 ---- */
call wipe
s1 = begin(jt)
L = seen()
pb = .json~fromJSON(L[1][5]); pr = .json~fromJSON(L[2][5])
ref = pb['external_user_details']['reference_id']~string
ok = s1~STATUS = 303 & L~items = 2 & L[1][1] == 'profiles' & L[1][3] == OPKEY & L[1][2] == '-' & L[2][1] == 'par' & pb~items = 1 & pb['external_user_details']~items = 1 & ref~length = 32 & L[1][5]~pos('tom') = 0 & L[1][5]~pos(tom~TENANT) = 0
prof = pr['user_profile_id']~string
ok = ok & pr['scope']~string == 'billing:attribution offline_access' & pr['connection_type']~string == 'organization_shared' & pr['connection_auth_target']~string == 'platform' & pr['code_challenge_method']~string == 'S256' & pr['response_type']~string == 'code'
ok = ok & pr['client_id']~string == CLIENT & pr['client_secret']~string == SECRET & pr['redirect_uri']~string == site'/keys/claude/callback' & pr['state']~string~length = 43 & pr['code_challenge']~string~length = 43 & prof~left(6) == 'uprof_' & pr~items = 11
ok = ok & s1~LOC~left(43) == 'https://auth.claude.com/oauth/authorize?cli' & s1~LOC~pos('?client_id='CLIENT'&request_uri=urn%3Aietf%3Aparams%3Aoauth%3Arequest_uri%3AR') > 0 & s1~LOC~countStr('&') = 1 & s1~HEAD~lower~pos('referrer-policy: no-referrer') > 0
ok = ok & real == 'https://auth.claude.com https://api.anthropic.com' & realUrl == 'https://api.anthropic.com/v1/messages'
call wipe
s2 = begin(jt); L = seen()      /* a second try: the same profile, after a revoke */
if L~items = 2 then do
  pr2 = .json~fromJSON(L[2][5])
  ok = ok & L[1][1] == 'revoke' & .json~fromJSON(L[1][5])['user_profile_id']~string == prof & pr2['user_profile_id']~string == prof & pr2['state']~string \== pr['state']~string & pr2['code_challenge']~string \== pr['code_challenge']~string
end
else ok = .false
call report 'LB04', ok, s1~STATUS s1~LOC L~items prof

/* ---- LB06 ---- */
res = ''
call wipe
st = begin(jt)~STATE
res = res || no('unknown', jt, 'code=C&iss='enc(ISS)'&state='copies('x', 43))
res = res || no('none', jt, 'code=C&iss='enc(ISS))
res = res || no('another account', ja, 'code=C&iss='enc(ISS)'&state='st)
sid2 = signIn(svc, mailer, 'tom@example.test'); j2 = .directory~new; j2['cm_session'] = sid2
res = res || no('another browser', j2, 'code=C&iss='enc(ISS)'&state='st)
res = res || no('nobody', .directory~new, 'code=C&iss='enc(ISS)'&state='st, 401)
res = res || no('no iss', jt, 'code=C&state='st)
if lastLog('linked billing refused') \== 'ISSUER' then res = res '[iss word]'
res = res || no('used', jt, 'code=C&iss='enc(ISS)'&state='st)
st = begin(jt)~STATE; res = res || no('other iss', jt, 'error=access_denied&iss=https%3A%2F%2Fauth.claude.com&state='st)
if lastLog('linked billing refused') \== 'ISSUER' then res = res '[order]'
st = begin(jt)~STATE; res = res || no('error', jt, 'error=access_denied&code=C&iss='enc(ISS)'&state='st)
st = begin(jt)~STATE; res = res || no('no code', jt, 'iss='enc(ISS)'&state='st)
st = begin(jt)~STATE; r = go(jt, 'GET', '/keys/claude/callback?error=user_profile_already_linked&iss='enc(ISS)'&state='st)
if r~STATUS \= 400 | r~BODY~pos('is linked to Cornerman already') = 0 then res = res '[already]'
st = begin(jt)~STATE; clock~fixed = clock~fixed + .TimeSpan~fromSeconds(901)
res = res || no('old', jt, 'code=C&iss='enc(ISS)'&state='st)
call report 'LB06', res == '' & count('token') = 0, res count('token')

/* ---- LB08 ---- */
res = ''
do t over .array~of('400 0 E1', '500', '200 0 E2', '200 0 E3', '200 0 E4', '200 0 E5')
  call putText fd'/E1', '{"error":"invalid_grant","error_description":"SECRET-OTHER-TEXT"}'
  call putText fd'/E2', '{"access_token":"ACCESSTOKEN-x","connection_id":"ocon_1","expires_in":3600,"refresh_token_expires_in":9000}'
  call putText fd'/E3', 'not json'
  call putText fd'/E4', '{"access_token":"a b","refresh_token":"r","connection_id":"ocon_1","expires_in":3600,"refresh_token_expires_in":9}'
  call putText fd'/E5', '{"access_token":"a","refresh_token":"r","expires_in":3600,"refresh_token_expires_in":9}'
  st = begin(jt)~STATE; call mode 'token', t
  r = back(jt, st)
  if r~STATUS \= 400 | r~BODY~pos('Please try again') = 0 | r~BODY~pos('SECRET-OTHER') > 0 | svc~vault~linkRow(tom~TENANT, 'anthropic')~STATE \== 'NONE' then res = res '['t r~STATUS']'
  if svc~vault~linkSecrets(tom~TENANT, 'anthropic') \== .nil then res = res '['t 'kept something]'
end
call mode 'token', '200'
call mode 'revoke', '500'; call wipe; r = begin(jt)
if r~STATUS \= 503 | count('par') \= 0 then res = res '[revoke' r~STATUS']'
call mode 'revoke', '200'; call mode 'par', '400'; r = begin(jt); if r~STATUS \= 503 | r~LOC \== '' then res = res '[par' r~STATUS']'
call mode 'par', '200'
jz = .directory~new; jz['cm_session'] = signIn(svc, mailer, 'zed@example.test'); zed = svc~signin~resolve(jz['cm_session'])
call mode 'profiles', '401'; call wipe; r = begin(jz); if r~STATUS \= 503 | count('par') \= 0 | svc~vault~linkRow(zed~TENANT, 'anthropic') \== .nil then res = res '[profile' r~STATUS']'
call mode 'profiles', '200'
call report 'LB08', res == '', res

/* ---- LB07, LB09: the other side takes 3 seconds ---- */
call mode 'token', '200 3 '
call wipe
s = begin(jt); s9 = begin(ja)
w = goBg(jt, 'GET', '/keys/claude/callback?code=CODE-ONE&iss='enc(ISS)'&state='s~STATE)
do i = 1 to 100 until count('token') > 0; n = li~pump(.05); end
slow = 0
do i = 1 to 5
  x = time('R'); h = go(.directory~new, 'GET', '/health'); x = time('E')
  if h~STATUS \= 200 | x > 1 then slow = slow + 1
end
stillOut = \.File~new(w'.done')~exists
busy = go(ja, 'GET', '/keys/claude/callback?code=C&iss='enc(ISS)'&state='s9~STATE)
r = got(jt, w)
call mode 'token', '200'
later = back(ja, s9~STATE)      /* the attempt was not used up */
call report 'LB09', net~places = 1 & slow = 0 & stillOut & busy~STATUS = 503 & busy~HEAD~lower~pos('retry-after') > 0 & later~STATUS = 303, net~places slow stillOut busy~STATUS later~STATUS
L = named('token'); tb = .json~fromJSON(L[1][5])
par1 = .json~fromJSON(named('par')[1][5])
ok = r~STATUS = 303 & r~LOC == '/keys' & tb['grant_type']~string == 'authorization_code' & tb['code']~string == 'CODE-ONE' & tb['redirect_uri']~string == site'/keys/claude/callback' & tb['client_id']~string == CLIENT & tb['client_secret']~string == SECRET & tb~items = 6
ver = tb['code_verifier']~string
ok = ok & b64(x2c(.SHA256~new(ver)~digest)) == par1['code_challenge']~string
g = go(jt, 'GET', '/keys')
row = svc~vault~linkRow(tom~TENANT, 'anthropic'); sec = svc~vault~linkSecrets(tom~TENANT, 'anthropic')
ok = ok & g~BODY~pos('Your linked organization pays.') > 0 & g~BODY~pos('At most 1.00 USD for one call and 10.00 USD a day') > 0 & g~BODY~pos('TOKEN-') = 0 & row~STATE == 'LINKED' & sec~ACCESS~left(12) == 'ACCESSTOKEN-' & sec~REFRESH~left(11) == 'RENEWTOKEN-'
x = svc~vault~checkpoint
raw = fileBytes(cfg~ROOT'/vault.sqlite')
ok = ok & raw~pos('TOKEN-') = 0 & raw~pos(sec~ACCESS~c2x~lower) = 0 & raw~pos('ocon_TEST') > 0
call report 'LB07', ok, r~STATUS row~STATE tb~items raw~pos('TOKEN-')

/* ---- LB10 ---- */
call wipe
z1 = ask(sidTom); L = named('messages')
ok = z1['status'] == 'SENT' & L~items = 1 & L[1][2] == 'Bearer' sec~ACCESS & L[1][3] == '-' & z1['text']~pos('AGREE') = 1 & svc~broker~payer(tom~TENANT, 'anthropic') == 'LINKED'
x = svc~storeKey('anthropic', KEY, '0.50', '5', sidTom)      /* a key as well: not used, and its caps do not count */
z2 = ask(sidTom); L = named('messages')
ok = ok & L~items = 2 & L[2][2] == 'Bearer' sec~ACCESS & svc~vault~caps(tom~TENANT, 'anthropic')~PER_CALL_CAP == '1.00'
x = svc~vault~linkStore(tom~TENANT, 'anthropic', row~CONNECTION, sec~ACCESS, sec~REFRESH, row~ACCESS_UNTIL, row~REFRESH_UNTIL, '0.10', '10', row~MADE)
p3 = prep(sidTom); x = svc~vault~linkStore(tom~TENANT, 'anthropic', row~CONNECTION, sec~ACCESS, sec~REFRESH, row~ACCESS_UNTIL, row~REFRESH_UNTIL, '1.00', '0.33', row~MADE); p4 = prep(sidTom)
x = svc~vault~linkStore(tom~TENANT, 'anthropic', row~CONNECTION, sec~ACCESS, sec~REFRESH, row~ACCESS_UNTIL, row~REFRESH_UNTIL, '1.00', '100', row~MADE)
nd = go(jt, 'GET', '/keys')
ok = ok & p3~code == 'OVER_CAP' & p4~code == 'OVER_CAP' & nd~BODY~pos('anthropic: key stored') > 0
call report 'LB10', ok, z1['status'] z1['note'] L~items p3~code p4~code

/* ---- LB11 ---- */
call wipe
p = prep(sidTom); q = p~value['quoteId']; o = go(jt, 'GET', '/opinions'); x = svc~confirmOpinion(q, sidTom)
st1 = status(q, sidTom)
x = svc~vault~linkState(tom~TENANT, 'anthropic', 'NONE', ''); s1 = send(q, sidTom)
pk = prep(sidTom); qk = pk~value['quoteId']; ok2 = go(jt, 'GET', '/opinions'); x = svc~confirmOpinion(qk, sidTom)
x = svc~vault~linkState(tom~TENANT, 'anthropic', 'LINKED', ''); s2 = send(qk, sidTom)
ok = p~value['paidBy'] == 'linked account' & o~BODY~pos('billed to your linked Claude organization') > 0 & st1['paidBy'] == 'linked account' & s1~code == 'PAYER_CHANGED' & pk~value['paidBy'] == 'key' & ok2~BODY~pos('billed to your key') > 0 & s2~code == 'PAYER_CHANGED' & count('messages') = 0
s3 = send(q, sidTom)      /* the payer is again the one the person said yes to */
z = wait(q, sidTom)
ok = ok & s3~ok & z['status'] == 'SENT'
call report 'LB11', ok, p~value['paidBy'] st1['paidBy'] s1~code s2~code s3~code count('messages')

/* ---- LB12 ---- */
call wipe
PKEY = svc~makeProgramKey('p', 'judge', '9', sidTom)~value['key']
x = svc~setQuestionsCap('judge', '0.90', '5', sidTom)
r1 = door('{"prompt":"Is it safe?"}'); L = named('messages')
x = svc~setQuestionsCap('judge', '0.0001', '5', sidTom); r2 = door('{"prompt":"Is it safe now?"}')
x = svc~setQuestionsCap('judge', '0.90', '5', sidTom); n1 = count('messages')
x = svc~vault~linkState(tom~TENANT, 'anthropic', 'ENDED', ''); r3 = door('{"prompt":"And now?"}')
x = svc~vault~linkState(tom~TENANT, 'anthropic', 'LINKED', '')
call mode 'messages', '402 0 M1'; call putText fd'/M1', refusal('linked_organization_spend_limit_reached')
r4 = door('{"prompt":"With no credit?"}'); call mode 'messages', '200'
ok = r1~pos('AGREE') > 0 & r1~pos('anthropic claude-opus-5-6') > 0 & L~items = 1 & r2~pos('CAP') > 0 & n1 = 1 & r3~pos('NO_KEY') > 0 & r3~pos('has ended') > 0 & r4~pos('there is no credit left') > 0 & r4~pos('SECRET-OTHER') = 0
if L~items > 0 then ok = ok & L[1][2] == 'Bearer' sec~ACCESS
call report 'LB12', ok, r1~left(200) '|' r2~left(120) '|' r3~left(200) '|' r4~left(200)

/* ---- LB13 ---- */
call wipe
p = prep(sidTom); q = p~value['quoteId']; x = svc~confirmOpinion(q, sidTom)
x = svc~vault~linkState(tom~TENANT, 'anthropic', 'ENDED', 'X')
s1 = send(q, sidTom); p1 = prep(sidTom); g = go(jt, 'GET', '/keys')
x = svc~vault~linkState(tom~TENANT, 'anthropic', 'LINKED', '')
svc~broker~linked = .nil; s2 = send(q, sidTom); p2 = prep(sidTom); svc~broker~linked = lk
ok = s1~code == 'LINK_ENDED' & p1~code == 'LINK_ENDED' & s2~code == 'LINK_OFF' & p2~code == 'LINK_OFF' & count('messages') = 0 & g~BODY~pos('The link has ended') > 0 & g~BODY~pos('value="link"') > 0 & g~BODY~pos('value="unlink"') > 0
call report 'LB13', ok, s1~code p1~code s2~code p2~code count('messages')

/* ---- LB14, LB15 ---- */
call wipe
x = svc~vault~linkRenew(tom~TENANT, 'anthropic', 'x', 'y', '1', '1')      /* only a renewal under way takes new tokens */
keepA = svc~vault~linkSecrets(tom~TENANT, 'anthropic')
edge = left0(tom, 600); z = ask(sidTom); e1 = count('token')      /* ten minutes left: not renewed */
x = left0(tom, 599)
call mode 'token', '200 3 '
q1 = ready1(sidTom); q2 = ready1(sidTom); q3 = ready1(sidAnn)
x = send(q1, sidTom); x = send(q2, sidTom); x = send(q3, sidAnn)
do i = 1 to 60 until count('token') > 0; n = li~pump(.05); end
mid = diskState(tom~TENANT); shown = lk~stateOf(tom~TENANT, 'anthropic')      /* the token has just arrived there */
za = wait(q3, sidAnn); early = count('token') = 1 & status(q1, sidTom)['status'] == 'DISPATCHED'
b1 = svc~outsideBusy
z1 = wait(q1, sidTom); z2 = wait(q2, sidTom)
call mode 'token', '200'
nw = svc~vault~linkSecrets(tom~TENANT, 'anthropic'); L = named('token'); M = named('messages')
ok = L~items = 1
if ok then do
  tb = .json~fromJSON(L[1][5])
  ok = tb['grant_type']~string == 'refresh_token' & tb['refresh_token']~string == sec~REFRESH & \tb~hasIndex('scope') & tb['client_secret']~string == SECRET & tb~items = 4
end
auths = 0
if nw \== .nil then do
  do m1 over M; if m1[2] == 'Bearer' nw~ACCESS then auths = auths + 1; end
  ok = ok & nw~ACCESS \== sec~ACCESS
end
ok = ok & keepA~ACCESS == sec~ACCESS & e1 = 0 & za['status'] == 'SENT' & early & z1['status'] == 'SENT' & z2['status'] == 'SENT' & auths = 2 & shown == 'LINKED' & b1 >= 2
call report 'LB14', ok, e1 L~items za['status'] early z1['status'] z1['outcome'] z2['status'] auths shown b1
/* stored first: the wrapper uses what the vault holds, and the source says so in this order */
ls = fileBytes(here'CornermanLinked.cls')
parse var ls '::method token' body '::method renewed' . '::method collect' body2 '::requires'
ok = mid == 'RENEWING' & body~pos('"RENEWING", row~TROUBLE') > 0 & body~pos('"RENEWING", row~TROUBLE') < body~pos('out~KIND = "RENEW"') & body2~pos('accounts~renewed(r)') > 0 & body2~pos('accounts~renewed(r)') < body2~pos('ready~queue(t)')
rw = svc~vault~linkRow(tom~TENANT, 'anthropic')
ok = ok & rw~STATE == 'LINKED' & rw~ACCESS_UNTIL - lk~nowSeconds > 3500 & rw~CONNECTION == row~CONNECTION
call report 'LB15', ok, mid rw~STATE rw~ACCESS_UNTIL - lk~nowSeconds

/* ---- LB16 ---- */
res = ''
call putText fd'/R1', '{"type":"error","error":{"type":"overloaded_error"}}'
call putText fd'/R2', '{"error":"invalid_grant"}'
call putText fd'/R3', '{"error":"unauthorized_client"}'
/* what the token service does | renewals sent | the state after | the quote after */
do t over .array~of('429|1|LINKED|FAILED NOT_SENT LINK_RENEWAL', '503 0 R1|1|LINKED|FAILED NOT_SENT LINK_RENEWAL', '400 0 R3|1|LINKED|FAILED NOT_SENT LINK_RENEWAL', '400 0 R2|1|ENDED|FAILED NOT_SENT LINK_ENDED', -
    '500;200|2|LINKED|SENT', '500;500|2|ENDED|FAILED NOT_SENT LINK_ENDED', '500;429;200|2|ENDED|FAILED NOT_SENT LINK_ENDED', '500;400 0 R2|2|ENDED|FAILED NOT_SENT LINK_ENDED', '500 5 ;200|1|ENDED|FAILED NOT_SENT LINK_ENDED', '200 12 |1|ENDED|FAILED NOT_SENT LINK_ENDED', '200 0 E2|1|ENDED|FAILED NOT_SENT LINK_ENDED')
  parse var t how '|' times '|' after '|' quote
  call relink tom; x = left0(tom, 100); before = svc~vault~linkSecrets(tom~TENANT, 'anthropic')~REFRESH
  call wipe; call mode 'token', how
  q = ready1(sidTom); x = send(q, sidTom); z = wait(q, sidTom)
  st = svc~vault~linkRow(tom~TENANT, 'anthropic')~STATE
  same = .true
  do m1 over named('token'); if .json~fromJSON(m1[5])['refresh_token']~string \== before then same = .false; end
  if count('token') \= times | st \== after | (z['status'] z['outcome'])~strip \== quote | \same | (quote \== 'SENT' & count('messages') \= 0) then res = res '['how':' count('token') st z['status'] z['outcome'] same count('messages')']'
  if quote~pos('LINK_') > 0 then if z['note'] \== svc~broker~class~linkWords(quote~word(3)) then res = res '['how 'words]'
end
call mode 'token', '200'
net~authBase = 'https://localhost:1'; call relink tom; x = left0(tom, 100); q = ready1(sidTom); x = send(q, sidTom); z = wait(q, sidTom)
if svc~vault~linkRow(tom~TENANT, 'anthropic')~STATE \== 'LINKED' | z['outcome'] \== 'NOT_SENT LINK_RENEWAL' then res = res '[nobody there' z['outcome']']'
net~authBase = net~apiBase
q = ready1(sidTom); x = send(q, sidTom); z = wait(q, sidTom); if z['status'] \== 'SENT' then res = res '[not again' z['outcome']']'
call report 'LB16', res == '', res

/* ---- LB17: another process finds RENEWING ---- */
call relink tom; x = svc~vault~linkState(tom~TENANT, 'anthropic', 'RENEWING', '')
other = .CmLinkedAccounts~new(svc, settings, clock); other~net = net
call wipe
k1 = other~token(tom~TENANT, 'anthropic')~KIND; g = go(jt, 'GET', '/keys'); n = count('token')
call report 'LB17', k1 == 'ENDED' & svc~vault~linkRow(tom~TENANT, 'anthropic')~STATE == 'ENDED' & n = 0 & g~BODY~pos('The link has ended') > 0 & g~BODY~pos('value="link"') > 0, k1 n

/* ---- LB18 ---- */
res = ''
do t over .array~of('402 linked_organization_spend_limit_reached LINK_LIMIT LINKED', '402 linked_organization_billing_unavailable LINK_BILLING LINKED', '403 user_profile_not_billable LINK_BILLING LINKED', '403 user_profile_billing_not_authorized LINK_ENDED ENDED', '429 enforced_spend_limit_reached LINK_OURS LINKED', '401 - LINK_TOKEN LINKED', '403 user_profile_billing_not_authorized LINK_NEW LINKED new', '500 -  LINKED', '429 -  LINKED')
  parse var t num code word after age
  if word == 'LINKED' then do; word = ''; after = 'LINKED'; end
  call relink tom, age
  call putText fd'/M2', refusal(code); call mode 'messages', num '0 M2'; call wipe
  q = ready1(sidTom); x = send(q, sidTom); z = wait(q, sidTom)
  rw = svc~vault~linkRow(tom~TENANT, 'anthropic')
  want = ('PROVIDER_ERROR' num word)~strip
  if z['status'] \== 'FAILED' | z['outcome'] \== want | rw~STATE \== after | count('messages') \= 1 | z['note']~pos('SECRET-OTHER') > 0 then res = res '['t':' z['status'] z['outcome'] rw~STATE count('messages')']'
  if word \== '' then do
    if z['note'] \== svc~broker~class~linkWords(word) | z['note'] == '' then res = res '['word 'words]'
    if after == 'LINKED' then if go(jt, 'GET', '/keys')~BODY~pos(html(svc~broker~class~linkWords(word))) = 0 then res = res '['word 'not on the page]'
  end
  if word == 'LINK_TOKEN' then do
    call mode 'messages', '200'; z = ask(sidTom)
    if count('token') \= 1 | z['status'] \== 'SENT' then res = res '[401 did not renew]'
  end
end
call mode 'messages', '200'
/* a call that works clears the note on the page */
call relink tom; x = svc~vault~linkState(tom~TENANT, 'anthropic', 'LINKED', 'LINK_LIMIT'); z = ask(sidTom)
if z['status'] \== 'SENT' | svc~vault~linkRow(tom~TENANT, 'anthropic')~TROUBLE \== '' then res = res '[trouble stays]'
call report 'LB18', res == '', res

/* ---- LB19 ---- */
res = ''
call relink tom; call wipe
r = go(jt, 'POST', '/keys', 'action=unlink&provider=anthropic'); L = named('revoke'); rw = svc~vault~linkRow(tom~TENANT, 'anthropic')
if r~STATUS \= 303 | L~items \= 1 | rw~STATE \== 'NONE' | rw~PROFILE \== prof | svc~vault~linkSecrets(tom~TENANT, 'anthropic') \== .nil then res = res '[plain' r~STATUS L~items rw~STATE']'
if L~items = 1 then if .json~fromJSON(L[1][5])['user_profile_id']~string \== prof then res = res '[whose]'
if svc~broker~payer(tom~TENANT, 'anthropic') \== 'KEY' then res = res '[payer]'
call relink tom; call mode 'revoke', '500'
r = go(jt, 'POST', '/keys', 'action=unlink&provider=anthropic')
if r~STATUS \= 200 | r~BODY~pos('https://platform.claude.com/keys/linked-platforms') = 0 | r~BODY~pos('could not be told') = 0 | svc~vault~linkRow(tom~TENANT, 'anthropic')~STATE \== 'NONE' then res = res '[not told' r~STATUS']'
call mode 'revoke', '200'
/* a renewal that comes back afterwards, once with a new link in its place */
do again over .array~of(.false, .true)
  call relink tom; x = left0(tom, 100); call wipe; call mode 'token', '200 2 '
  q = ready1(sidTom); x = send(q, sidTom)
  do i = 1 to 60 until count('token') > 0; n = li~pump(.05); end
  r = go(jt, 'POST', '/keys', 'action=unlink&provider=anthropic')
  if again then x = svc~vault~linkStore(tom~TENANT, 'anthropic', 'ocon_NEXT', 'NEXT-A', 'NEXT-R', lk~nowSeconds + 3600, lk~nowSeconds + 99999, '1', '100', lk~nowSeconds)
  z = wait(q, sidTom); rw = svc~vault~linkRow(tom~TENANT, 'anthropic')
  if again then do; if rw~STATE \== 'LINKED' | svc~vault~linkSecrets(tom~TENANT, 'anthropic')~ACCESS \== 'NEXT-A' then res = res '[new link hurt' rw~STATE']'; end
  else if rw~STATE \== 'NONE' | z['outcome'] \== 'NOT_SENT LINK_ENDED' | count('messages') \= 0 then res = res '[late renewal' rw~STATE z['outcome'] count('messages')']'
  if lastLog('linked billing renewal') \== 'THROWN_AWAY' then res = res '[' || lastLog('linked billing renewal') || ']'
end
call mode 'token', '200'
call relink tom
call report 'LB19', res == '', res

/* ---- LB20 ---- */
address system 'mkdir -p "'cfg~SNAPSHOTS'"'
call relink ann; x = svc~vault~linkState(ann~TENANT, 'anthropic', 'LINKED', 'LINK_LIMIT'); secA = svc~vault~linkSecrets(ann~TENANT, 'anthropic')
v0 = svc~vault~verifyAll
s1 = svc~snapshot(cfg~SNAPSHOTS'/retained.zip')
e1 = svc~exportTenant(ann~TENANT, work'ann.zip')
x = svc~vault~linkState(ann~TENANT, 'anthropic', 'RENEWING', ''); e2 = svc~exportTenant(ann~TENANT, work'ann2.zip'); x = svc~vault~linkState(ann~TENANT, 'anthropic', 'LINKED', '')
svc2 = node2('n2'); i2 = svc2~importTenant(work'ann.zip'); m2 = svc2~vault~linkRow(ann~TENANT, 'anthropic'); sx = svc2~vault~linkSecrets(ann~TENANT, 'anthropic')
svc3 = node2('n3'); i3 = svc3~importTenant(work'ann2.zip'); m3 = svc3~vault~linkRow(ann~TENANT, 'anthropic')
ok = v0~BAD = 0 & s1 == 'OK' & e1 == 'OK' & e2 == 'OK' & i2 == 'OK' & i3 == 'OK' & m2 \== .nil & m3 \== .nil & sx \== .nil
if ok then ok = m2~STATE == 'LINKED' & m2~TROUBLE == 'LINK_LIMIT' & m2~PROFILE == svc~vault~linkRow(ann~TENANT, 'anthropic')~PROFILE & sx~ACCESS == secA~ACCESS & sx~REFRESH == secA~REFRESH & m3~STATE == 'ENDED'
/* a node without claudebilling says so, does not use the key, and lets the person remove the link */
if ok then do
  s3a = signIn(svc3, mailer, 'ann@example.test'); kp = svc3~keysPage(s3a)~value['providers']; st3 = ''
  do k over kp; if k['provider'] == 'anthropic' then st3 = k['link'] k['canLink']; end
  u3 = svc3~unlinkAccount('anthropic', s3a)
  ok = st3 == 'OFF no' & svc3~broker~payerProblem(ann~TENANT, 'anthropic') == .nil & u3~ok & svc3~vault~linkRow(ann~TENANT, 'anthropic')~STATE == 'NONE'
end
/* a changed row: verify and drill see it, and it does not pay */
s = .RexxSqlSqliteSession~open(work'n2/state/vault.sqlite'); x = s~execute("UPDATE vault_link SET connection = 'ocon_OTHER'"); s~close
v2 = svc2~vault~verifyAll; d2 = svc2~drillTenant(ann~TENANT); x2 = svc2~vault~linkSecrets(ann~TENANT, 'anthropic')
ok = ok & v2~BAD = 1 & d2~RESULT == 'FAIL' & x2 == .nil
pg = svc~purgeTenant(ann); gone = svc~vault~linkRow(ann~TENANT, 'anthropic')
x = svc~restore(cfg~SNAPSHOTS'/retained.zip', work'peek')
s = .RexxSqlSqliteSession~open(work'peek/vault.sqlite'); r = s~execute('SELECT tenant FROM vault_link'); s~close
left = ''; do rr over r~rows; left = left rr['TENANT']; end
ok = ok & pg & gone == .nil & wordpos(ann~TENANT, left) = 0 & wordpos(tom~TENANT, left) > 0
call report 'LB20', ok, v0~BAD s1 e1 e2 i2 i3 v2~BAD d2~RESULT pg left

/* ---- LB21 ---- */
x = li~stop
logs = ''
address system 'find "'cfg~LOGS'" -type f' with output using (files. )
do i = 1 to files.0; logs = logs || fileBytes(files.i); end
res = ''
do t over .array~of(SECRET, OPKEY, KEY, 'CODE-ONE', ver, 'TOKEN-', 'tom@example', 'ann@example', 'SECRET-OTHER', 'uprof_', 'ocon_', 'request_uri', '&state')
  if logs~pos(t) > 0 then res = res '['t~left(20)']'
end
do t over .array~of('linked billing refused STATE', 'linked billing refused NOT_COMPLETED', 'linked billing refused EXCHANGE_400 invalid_grant', 'linked billing linked anthropic', 'linked billing renewal DONE', 'linked billing ended', 'linked billing refusal LINK_LIMIT', '/keys/claude/callback')
  if logs~pos(t) = 0 then res = res '[missing' t']'
end
call report 'LB21', res == '', res

/* ---- LB02 ---- */
res = ''
if selfLines(cfg)~pos('selftest PASS claudebilling') = 0 then res = res '[sound]'
c = cfg~copy; x = c~remove('CLAUDEBILLING'); if selfLines(c)~pos('selftest NOTE claudebilling') = 0 then res = res '[off]'
do t over .array~of('CLAUDECLIENT', 'CLAUDECLIENT=a b', 'OUTSIDE', 'OUTSIDE=OFF', 'CLAUDEBILLING=MAYBE', 'claude-client.secret gone', 'claude-client.secret empty', 'claude-client.secret mode', 'claude-operator.key gone', 'claude-operator.key empty', 'claude-operator.key mode')
  c = cfg~copy; want = 'LINKED_CONFIG'; parse var t f what; sf = cfg~SECRETS'/'f
  if what \== '' & f~left(6) == 'claude' then do
    want = 'LINKED_SECRET'; address system 'cp -p "'sf'" "'work'kept"'
    select
      when what == 'gone' then call SysFileDelete sf
      when what == 'empty' then call putText sf, ' ' || '0a'x
      otherwise address system 'chmod 640 "'sf'"'
    end
  end
  else if t~pos('=') = 0 then x = c~remove(t)
  else do; parse var t k '=' v; c[k] = v; end
  if selfLines(c)~pos('selftest FAIL claudebilling' want) = 0 then res = res '[selftest' t']'
  a = command('listen', c)
  if a[1] \= 1 | a[2]~pos('listen REFUSED' want) = 0 then res = res '['t':' a[1] a[2]~right(120)']'
  if want == 'LINKED_SECRET' then address system 'cp -p "'work'kept" "'sf'"'
end
parse value fileBytes(here'CornermanSelfTest.cls') with '::method checkBilling' body3 '::method checkClaude'
if body3~pos('.Socket') > 0 | body3~pos('LinkedNet') > 0 | ls~pos('.Socket') > 0 | ls~pos('Https') > 0 then res = res '[it reaches the net]'
call report 'LB02', res == '', res

/* ---- LB22 ---- */
man = fileBytes(here'tools/mi/MANIFEST.txt')
ok = .true
do w over .array~of('config claudebilling=ON', 'secret claude-client.secret | 600', 'secret claude-operator.key | 600', 'outbound tcp 443 auth.claude.com', 'outbound tcp 443 api.anthropic.com', 'optional claudebilling claudebilling claudeclient')
  if man~pos(w) = 0 then do; ok = .false; say '  missing in the manifest:' w; end
end
call report 'LB22', ok

if pid \== '' then address system 'kill' pid '2>/dev/null'
say 'VERSIONS' .ShCornerman~module_version .CmLinkedAccounts~module_version CmLinkedCalls~module_version .CmHttpDoor~module_version .ShKeyVault~module_version .ShServiceBroker~module_version .CmAskDesk~module_version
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
  address system 'rexx "'here'tests/linked_fixture.rex" "'work'l.crt" "'work'l.key" "'ready'" "'fd'" "'httpsBridge'" > "'work'fix.log" 2>&1 & echo $! > "'work'fix.pid"'
  do i = 1 to 200 while \.File~new(ready)~exists; call SysSleep 0.1; end
  pid = linein(work'fix.pid')
  if \.File~new(ready)~exists then do; say 'the stand-in did not start:' fileBytes(work'fix.log'); return 0; end
  return linein(ready)

mode: procedure expose fd
  /* how one endpoint answers; several answers, one after the other, with ';' */
  use arg name, lines
  call putText fd'/mode.'name'.set', lines~changeStr(';', '0a'x) || '0a'x
  address system 'mv "'fd'/mode.'name'.set" "'fd'/mode.'name'"'
  return

secretFile: procedure expose cfg
  use arg name, text
  call putText cfg~SECRETS'/'name, text || '0a'x
  address system 'chmod 600 "'cfg~SECRETS'/'name'"'
  return

wipe: procedure expose fd
  call SysFileDelete fd'/log'
  return

seen: procedure expose fd
  /* every request since wipe: name, authorization, x-api-key, content type, body */
  out = .array~new
  do l over fileBytes(fd'/log')~makeArray; out~append(l~makeArray('09'x)); end
  return out

named: procedure expose fd
  use arg name
  out = .array~new
  do a over seen(); if a[1] == name then out~append(a); end
  return out

count: procedure expose fd
  use arg name
  return named(name)~items

begin: procedure expose work li site webN fd
  /* the button on /keys; the answer, with the STATE that went to Anthropic */
  use arg jar
  r = go(jar, 'POST', '/keys', 'action=link&provider=anthropic&percall=1.00&daily=10.00')
  p = named('par'); r~STATE = ''
  if p~items > 0 then r~STATE = .json~fromJSON(p[p~items][5])['state']~string
  return r

back: procedure expose work li site webN ISS
  use arg jar, state
  return go(jar, 'GET', '/keys/claude/callback?code=C&iss='enc(ISS)'&state='state)

no: procedure expose work li site webN fd svc tom
  /* a callback that must come to nothing */
  use arg label, jar, query, want = 400
  r = go(jar, 'GET', '/keys/claude/callback?'query)
  if r~STATUS = want & r~LOC == '' & svc~vault~linkRow(tom~TENANT, 'anthropic')~STATE == 'NONE' & count('token') = 0 then return ''
  return ' ['label':' r~STATUS count('token')']'

relink: procedure expose svc lk clock
  /* a fresh link of that person, an hour old, or a new one */
  use arg who, age = ''
  numeric digits 20
  now = lk~nowSeconds; made = now - 3600; if age == 'new' then made = now - 59
  n = .ShKeyVault~randomHex(4)
  x = svc~vault~linkStore(who~TENANT, 'anthropic', 'ocon_'n, 'ACCESSTOKEN-'n, 'RENEWTOKEN-'n, now + 3600, now + 999999, '1.00', '900', made)
  return

left0: procedure expose svc lk
  /* so many seconds are left on the access token */
  use arg who, seconds
  numeric digits 20
  r = svc~vault~linkRow(who~TENANT, 'anthropic'); s = svc~vault~linkSecrets(who~TENANT, 'anthropic')
  return svc~vault~linkStore(who~TENANT, 'anthropic', r~CONNECTION, s~ACCESS, s~REFRESH, lk~nowSeconds + seconds, r~REFRESH_UNTIL, r~PER_CALL_CAP, r~DAILY_CAP, r~MADE)

diskState: procedure expose cfg
  use arg tenant
  s = .RexxSqlSqliteSession~open(cfg~ROOT'/vault.sqlite')
  r = s~executeBound('SELECT state FROM vault_link WHERE tenant = ?', .array~of(.array~of('TEXT', tenant))); s~close
  return r~rows[1]['STATE']

prep: procedure expose svc
  use arg s
  return svc~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', 'Does S add anything beyond the verdict of A?', 'provider', 'anthropic'), s)
send: procedure expose svc
  use arg q, s
  return svc~dispatch('SLEEPERHOLD.OPINION.SEND', args('quoteId', q), s)
status: procedure expose svc
  use arg q, s
  return svc~dispatch('SLEEPERHOLD.OPINION.STATUS', args('quoteId', q), s)~value
ready1: procedure expose svc
  /* a quote that the person has confirmed */
  use arg s
  p = prep(s)
  if \p~ok then do; say '  no quote:' p~code p~detail; return 'NONE'; end
  x = svc~confirmOpinion(p~value['quoteId'], s)
  return p~value['quoteId']
wait: procedure expose svc li
  use arg q, s
  z = .nil
  do i = 1 to 700
    n = li~pump(.05)
    if i // 4 = 0 then do; z = status(q, s); if z == .nil then leave; if z['status'] \== 'DISPATCHED' then leave; end
  end
  if z == .nil then z = .directory~new
  if z['outcome'] == .nil then z['outcome'] = ''
  if z['note'] == .nil then z['note'] = ''
  return z
ask: procedure expose svc li
  use arg s
  q = ready1(s); r = send(q, s)
  if \r~ok then do; d = .directory~new; d['status'] = r~code; d['note'] = r~detail; d['outcome'] = ''; d['text'] = ''; return d; end
  return wait(q, s)

refusal: procedure
  use arg code
  if code == '-' then return '{"type":"error","error":{"type":"other_error","message":"SECRET-OTHER-TEXT"}}'
  return '{"type":"error","error":{"type":"billing_error","message":"SECRET-OTHER-TEXT","details":{"error_code":"'code'"}}}'

html: procedure
  use arg t
  return t~changeStr('&', '&amp;')~changeStr("'", '&#39;')

door: procedure expose work li webN PKEY
  use arg body
  webN = webN + 1; o = work'web'webN
  call putText o'.f', body
  w = run0(curl() '-o "'o'.b" -D "'o'.h" -X POST -H "Authorization: Bearer 'PKEY'" -H "Content-Type: application/json" --data-binary "@'o'.f" https://cornerman.rasenfalcon.com/api/judge/one', o)
  return fileBytes(o'.b')

node2: procedure expose work holdDir here bridge cfg mailer clock
  use arg name
  c = config(name)
  address system 'cp "'cfg~SECRETS'/transfer.key" "'c~SECRETS'/transfer.key"'
  return .ShCornerman~new(c, mailer, .ShRecordedTransport~new, clock)

b64: procedure
  use arg bytes
  return bytes~encodeBase64~changeStr('0d0a'x, '')~changeStr('0a'x, '')~translate('-_', '+/')~strip('T', '=')

enc: procedure
  use arg t
  return .AuthUriCodec~encodeComponent(t)

lastLog: procedure expose cfg
  /* what follows the given words in the last log line that has them */
  use arg words
  address system 'grep -rhF "'words'" "'cfg~LOGS'" | sort | tail -1' with output stem o.
  if o.0 = 0 then return ''
  t = o.1~substr(o.1~pos(words) + words~length)
  parse var t t '"'
  return t~strip

curl: procedure expose work li
  return 'curl --noproxy "*" -s -m 45 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port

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
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', .CmTestZones~placed('xai anthropic openai'))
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
::requires "CornermanLinked.cls"
::requires "CornermanSelfTest.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "json.cls"
