/* unit_services.rex -- dev10, work routed to a competent service, in zone,
 * against the sealed expectations SV01-SV15 in tests/services/expected.txt
 * (REQ-00008685). SV16 is reported by run_tests.sh from the earlier
 * batteries.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-08.
 * Usage: rexx tests/with_crypto.rex tests/unit_services.rex WORKDIR HOLDPKG BRIDGE
 * Nodes: london1 (UKEU) with a service book listing three deployments (one
 * placed in GB, one in the US, one whose custody labels disagree with its
 * endpoints); london7 with no book; london8 with a book whose MAC fails.
 * The transport is recorded: nothing leaves the process. Every key and book
 * is made in scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
numeric digits 20
RESUK = 'https://cornerman-sovereign.rasenfalcon.com/mcp'
CGB = 'https://gb-client.example/oauth/client.json'; RGB = 'https://gb-client.example/callback'
CUS = 'https://us-client.example/oauth/client.json'; RUS = 'https://us-client.example/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400
KEY = 'sk-TESTKEY-NOT-REAL-7f3a9c'

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')

clients = .array~of('ENDPOINT RECIPIENT:CLIENT:gb-client.example GB' later 'test client, placed in GB', 'ENDPOINT RECIPIENT:CLIENT:us-client.example US' later 'test client, placed in the US')
eps = .array~new
do pair over .array~of(.array~of('eu', 'GB'), .array~of('us', 'US'))
  do e over .array~of('NODE:model-openai-', 'PROVIDER:openai-', 'WORKSPACE:openai-', 'ROUTE:https-openai-')
    eps~append('ENDPOINT' e || pair[1] pair[2] later 'test: placed in' pair[2])
  end
end
ukExtra = clients~section(1)
do l over eps
  ukExtra~append(l)
end

ukCfg = config('uk', 'london1', 'UKEU')
zoneKey = .CmTestZones~write(ukCfg~SECRETS, 'london1', 'UKEU', ukExtra)
custEU = 'EGRESS:UKEU,TRANSIT:UKEU,PROCESS:UKEU,RESULT:UKEU,STORAGE:NONE,LOG:UKEU,FALLBACK:NONE,SUBPROCESSOR:NONE,CONTROL:UKEU,BACKUP:NONE,SUPPORT:UKEU'
custUS = custEU~changeStr('UKEU', 'US')
book = .array~of('CORNERMAN-SERVICE-BOOK 1', -
  dep('openai-transcribe-eu', 'eu', 'https://eu.api.openai.example', custEU), -
  dep('openai-transcribe-us', 'us', 'https://api.openai.example', custUS), -
  dep('openai-transcribe-bad', 'us', 'https://bad.api.openai.example', custEU), -
  'EVIDENCE id=openai-transcribe-eu quality=950 samples=40 independent=1 evidence=wer-fixture-2026-12 expires=' || later, -
  'EVIDENCE id=openai-transcribe-us quality=950 samples=40 independent=1 evidence=wer-fixture-2026-12 expires=' || later, -
  'EVIDENCE id=openai-transcribe-bad quality=950 samples=40 independent=1 evidence=wer-fixture-2026-12 expires=' || later)
call writeBook ukCfg, book, zoneKey, ''

noCfg = config('nobook', 'london7', 'UKEU')
x = .CmTestZones~write(noCfg~SECRETS, 'london7', 'UKEU', clients)
badCfg = config('badmac', 'london8', 'UKEU')
k8 = .CmTestZones~write(badCfg~SECRETS, 'london8', 'UKEU', clients)
call writeBook badCfg, book, k8, 'BADMAC'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 8, 11, 40, 0)
fetch = .RecordedFetcher~new
do c over .array~of(.array~of(CGB, RGB), .array~of(CUS, RUS))
  fetch~put(c[1], 200, '{"client_id":"' || c[1] || '","client_name":"Test Client","redirect_uris":["' || c[2] || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
end

uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
uk~oauth~fetcher = fetch
au = uk~authority
annSid = member(uk, 'ann@zz.example'); ann = uk~signin~resolve(annSid)
calSid = member(uk, 'cal@zz.example'); cal = uk~signin~resolve(calSid)
danSid = member(uk, 'dan@zz.example'); dan = uk~signin~resolve(danSid)
eveSid = member(uk, 'eve@zz.example'); eve = uk~signin~resolve(eveSid)
fraSid = member(uk, 'fra@zz.example'); fra = uk~signin~resolve(fraSid)
soloSid = signIn(uk, mailer, 'solo@elsewhere.example'); solo = uk~signin~resolve(soloSid)
ritaSid = signIn(uk, mailer, 'rita@elsewhere.example'); rita = uk~signin~resolve(ritaSid)
x = uk~vault~store(ann~TENANT, 'openai', KEY, '1.00', '10.00')
x = uk~vault~store(dan~TENANT, 'openai', KEY, '1.00', '10.00')
x = uk~vault~store(solo~TENANT, 'openai', KEY, '1.00', '10.00')
x = uk~vault~store(eve~TENANT, 'openai', KEY, '0.001', '10.00')
x = uk~vault~store(fra~TENANT, 'openai', KEY, '1.00', '0.01')
annGB = token(uk, annSid, CGB, RGB)
annUS = token(uk, annSid, CUS, RUS)
calGB = token(uk, calSid, CGB, RGB)
danGB = token(uk, danSid, CGB, RGB)
eveGB = token(uk, eveSid, CGB, RGB)
fraGB = token(uk, fraSid, CGB, RGB)
soloGB = token(uk, soloSid, CGB, RGB)
ritaGB = token(uk, ritaSid, CGB, RGB)
wav = wavBytes(12.5)

/* ---- SV01: the book ---- */
no = .ShCornerman~new(noCfg, mailer, transport, clock)
no~oauth~fetcher = fetch
nSid = signIn(no, mailer, 'nat@elsewhere.example')
nTok = token(no, nSid, CGB, RGB)
n1 = no~mcpCall('SLEEPERHOLD.SERVICE.OPEN', args('operation', 'TRANSCRIBE', 'language', 'en-GB'), hdr(nTok))
n2 = no~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'x', 'name', 'x'), hdr(nTok))
bm = .ShCornerman~new(badCfg, mailer, transport, clock)
bm~oauth~fetcher = fetch
bSid = signIn(bm, mailer, 'bea@elsewhere.example')
bTok = token(bm, bSid, CGB, RGB)
b1 = bm~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', 'SVCX'), hdr(bTok))
ok = n1~code = 'SERVICE_BOOK_UNAVAILABLE' & n2~ok & b1~code = 'SERVICE_BOOK_UNAVAILABLE' & logHas(badCfg, 'MAC does not verify')
ok = ok & uk~desk~ready & uk~desk~book~deployment('openai-transcribe-bad') == .nil & logHas(ukCfg, 'deployment refused at load: openai-transcribe-bad CUSTODY_DISAGREES')
call report 'SV01', ok, n1~code n2~code b1~code uk~desk~ready logHas(ukCfg, 'deployment refused at load: openai-transcribe-bad CUSTODY_DISAGREES')

/* ---- SV03: open ---- */
o3 = uk~mcpCall('SLEEPERHOLD.SERVICE.OPEN', args('operation', 'TRANSCRIBE', 'language', 'en-GB'), hdr(annGB))
job = ''
if o3~ok then job = o3~value['jobId']
o3b = uk~mcpCall('SLEEPERHOLD.SERVICE.OPEN', args('operation', 'TELEPATHY'), hdr(annGB))
ok = o3~code = 'AWAITING_INPUT' & job~left(3) = 'SVC' & said(o3)~pos('upload') > 0 & o3b~code = 'UNSUPPORTED_OPERATION' & said(o3b)~pos('TRANSCRIBE') > 0
call report 'SV03', ok, o3~code job o3b~code

/* ---- SV04: upload ---- */
u4 = upload(uk, job, annSid, wav)
s4 = uk~mcpCall('SLEEPERHOLD.SERVICE.STATUS', args('jobId', job), hdr(annGB))
secs = ''
if s4~ok then secs = s4~value['seconds']
o4 = uk~mcpCall('SLEEPERHOLD.SERVICE.OPEN', args('operation', 'TRANSCRIBE', 'language', 'en-GB'), hdr(annGB))
job4 = o4~value['jobId']
u4b = upload(uk, job4, annSid, 'ID3' || copies('x', 400))
sealedIn = fileText(uk~tenantDir(ann~TENANT) || 'services' || sep || job || '.input')
ok4 = u4~code = 'UPLOADED' & secs = 12.5 & u4b~code = 'UNSUPPORTED_FORMAT' & sealedIn~pos('RIFF') = 0 & sealedIn~length > wav~length

/* ---- SV05: route, in zone ---- */
r5 = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', job), hdr(annGB))
v5 = r5~value
qid = ''
if r5~ok then qid = v5['quoteId']
ok = r5~code = 'PROPOSED' & v5['deployment'] = 'openai-transcribe-eu' & v5['band'] = 'A' & v5['costMicroUsd'] = 6000 & v5['zone'] = 'UKEU' & v5['expiresInSeconds'] = 900 & v5['authorization'] = 'USER_CONFIRMATION_REQUIRED' & v5['latencyMs'] = 60000
ok = ok & v5['reasons']['openai-transcribe-us']~left(5) = 'ZONE:' & v5['reasons']['openai-transcribe-bad'] == .nil & said(r5)~pos('openai-transcribe-bad') = 0
call report 'SV05', ok, r5~code v5['deployment'] v5['band'] v5['costMicroUsd'] v5['zone'] v5['reasons']['openai-transcribe-us']

/* SV04's last clause: no new audio after quoting */
t4c = uk~serviceUploadTicket(job, annSid, 'again.wav')
call report 'SV04', ok4 & t4c~code = 'WRONG_STATE', u4~code secs u4b~code t4c~code (sealedIn~pos('RIFF') = 0)

/* ---- SV06: no key, and the remedy ---- */
jc = openUploaded(uk, calGB, calSid)
r6 = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jc), hdr(calGB))
rs6 = ''
if r6~value~isA(.MapCollection) then do k over r6~value['reasons']~allIndexes
  rs6 = rs6 r6~value['reasons'][k]
end
ok = r6~code = 'NO_ELIGIBLE_ROUTE' & rs6~words = 2 & rs6~space = 'CREDENTIAL CREDENTIAL' & said(r6)~pos('register a key for openai on the Cornerman site') > 0 & r6~detail~left(21) = 'Cornerman can do this' & said(r6)~pos(ann~TENANT) = 0 & said(r6)~pos('cannot') = 0
call report 'SV06', ok, r6~code rs6 r6~detail~left(40)

/* ---- SV07: a company admin narrows Tom's list ---- */
bossSid = member(uk, 'boss@zz.example')
b7 = uk~bindAdmin('boss@zz.example', 'zz')
cred = enrol(uk, bossSid)
x = uk~adminElevate(codeAt(cred, clock), bossSid)
l7 = uk~adminServices(bossSid)
off7 = uk~adminServiceSet(bossSid, 'openai-transcribe-eu', 'OFF')
jd7 = openUploaded(uk, danGB, danSid)
r7a = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jd7), hdr(danGB))
js7 = openUploaded(uk, soloGB, soloSid)
r7s = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', js7), hdr(soloGB))
on7 = uk~adminServiceSet(bossSid, 'openai-transcribe-eu', 'ON')
r7b = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jd7), hdr(danGB))
nib = uk~adminServiceSet(bossSid, 'made-up-deployment', 'OFF')
na7 = uk~adminServices(annSid)
reason7 = ''
if r7a~value~isA(.MapCollection) then reason7 = r7a~value['reasons']['openai-transcribe-eu']
ok = b7 = 'BOUND' & l7~ok & l7~value~items = 2 & off7~ok & r7a~code = 'NO_ELIGIBLE_ROUTE' & reason7 = 'COMPANY_OFF' & r7s~code = 'PROPOSED' & on7~ok & r7b~code = 'PROPOSED' & nib~code = 'NOT_IN_BOOK' & \na7~ok
call report 'SV07', ok, b7 l7~code off7~code r7a~code reason7 r7s~code on7~code r7b~code nib~code na7~code

/* ---- SV08: caps ---- */
je = openUploaded(uk, eveGB, eveSid)
r8a = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', je), hdr(eveGB))
jf1 = openUploaded(uk, fraGB, fraSid)
rf1 = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jf1), hdr(fraGB))
cf1 = uk~confirmService(jf1, rf1~value['quoteId'], fraSid)
transport~queue('{"text":"First."}')
xf1 = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', jf1), hdr(fraGB))
jf2 = openUploaded(uk, fraGB, fraSid)
rf2 = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jf2), hdr(fraGB))
why8a = ''; why8b = ''
if r8a~value~isA(.MapCollection) then why8a = r8a~value['reasons']['openai-transcribe-eu']
if rf2~value~isA(.MapCollection) then why8b = rf2~value['reasons']['openai-transcribe-eu']
ok = r8a~code = 'NO_ELIGIBLE_ROUTE' & why8a = 'COST' & said(r8a)~pos('raise the per-call or daily cap for openai') > 0 & rf1~code = 'PROPOSED' & xf1~code = 'VERIFIED' & rf2~code = 'NO_ELIGIBLE_ROUTE' & why8b = 'COST'
call report 'SV08', ok, r8a~code why8a rf1~code xf1~code rf2~code why8b

/* ---- SV09: confirm ---- */
c9a = uk~confirmService(job, 'QWRONG', annSid)
x9 = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', job), hdr(annGB))
c9 = uk~confirmService(job, qid, annSid)
jx = openUploaded(uk, annGB, annSid)
rx = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jx), hdr(annGB))
call expireQuote uk, ann, jx
c9x = uk~confirmService(jx, rx~value['quoteId'], annSid)
jy = openUploaded(uk, annGB, annSid)
ry = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', jy), hdr(annGB))
c9y = uk~confirmService(jy, ry~value['quoteId'], annSid)
call expireQuote uk, ann, jy
x9y = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', jy), hdr(annGB))
ok = c9a~code = 'QUOTE_MISMATCH' & x9~code = 'NOT_CONFIRMED' & c9~code = 'CONFIRMED' & c9x~code = 'QUOTE_EXPIRED' & c9y~code = 'CONFIRMED' & x9y~code = 'QUOTE_EXPIRED'
call report 'SV09', ok, c9a~code x9~code c9~code c9x~code c9y~code x9y~code

/* ---- SV10: run ---- */
transport~queue('{"text":"Hello from the meeting in Paisley."}')
x10 = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', job), hdr(annGB))
last10 = transport~last
x10b = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', job), hdr(annGB))
s10 = uk~mcpCall('SLEEPERHOLD.SERVICE.STATUS', args('jobId', job), hdr(annGB))
body = ''
url = ''
auth = ''
if last10 \== .nil then do
  body = last10~BODY
  url = last10~URL
  auth = last10~HEADERS['Authorization']
end
langPart = body~pos('name="language"' || '0d0a0d0a'x || 'en' || '0d0a'x) > 0
modelPart = body~pos('name="model"' || '0d0a0d0a'x || 'gpt-4o-transcribe' || '0d0a'x) > 0
sealedOut = fileText(uk~tenantDir(ann~TENANT) || 'services' || sep || job || '.result')
ok = x10~code = 'VERIFIED' & said(x10)~pos('Hello from the meeting in Paisley.') > 0 & url = 'https://eu.api.openai.example/v1/audio/transcriptions' & auth = 'Bearer' KEY
ok = ok & langPart & modelPart & body~pos(wav) > 0 & logHas(ukCfg, KEY) = 0 & said(x10)~pos(KEY) = 0 & said(s10)~pos(KEY) = 0
ok = ok & sealedOut~length > 0 & sealedOut~pos('Paisley') = 0 & s10~code = 'VERIFIED' & x10b~code = 'ALREADY_RUN' & transport~last == last10
call report 'SV10', ok, x10~code url langPart modelPart logHas(ukCfg, KEY) x10b~code (transport~last == last10)

/* ---- SV11: the run's zone, at the door and in the method ---- */
principal = .CmAuthority~principalOf(ann~ACCOUNT)
target = au~forPrincipal(principal, .CmRoles~MCP)~resolve('TENANT', 'SERVICERUN')
fields = au~doorFields(.CmRoles~MCP, 'SLEEPERHOLD.SERVICE.RUN')
argv = .array~new
do f over fields
  if f == 'jobId' then argv~append(job)
  else argv~append('')
end
ctx = au~zones~contextFor(annGB, principal, .CmRoles~MCP, 'mcp', 'SLEEPERHOLD.SERVICE.RUN', target, 'SERVICERUN', argv)
legs = ''
if ctx \== .nil then do d over ctx['DATA']
  legs = legs d['SOURCE_ENDPOINT']
end
jz = confirmedJob(uk, annGB, annSid)
zb = au~zones~zoneFile~book
old = zb~endpoint('PROVIDER:openai-eu')
x = zb~putEndpoint(.StorageZoneEndpoint~new('PROVIDER:openai-eu', old~countries, old~evidenceRef, .DateTime~new~ticks - 10))
before = transport~last
x11 = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', jz), hdr(annGB))
x = zb~putEndpoint(old)
zc = ''
if x10~ok then zc = x10~value['zoneCheck']
ok = legs~space = 'NODE:london1 NODE:model-openai-eu' & x11~code = 'ZONE_DENIED' & transport~last == before & zc = 'OK'
call report 'SV11', ok, legs~space x11~code (transport~last == before) zc

/* ---- SV12: no answer: UNKNOWN_BILLING, never sent again ---- */
ju = confirmedJob(uk, annGB, annSid)
x12 = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', ju), hdr(annGB))
sent12 = transport~last
s12 = uk~mcpCall('SLEEPERHOLD.SERVICE.STATUS', args('jobId', ju), hdr(annGB))
x12b = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', ju), hdr(annGB))
ok = x12~code = 'UNKNOWN_BILLING' & sent12 \== before & s12~code = 'UNKNOWN_BILLING' & x12b~code = 'UNKNOWN_BILLING' & transport~last == sent12
call report 'SV12', ok, x12~code s12~code x12b~code (transport~last == sent12)

/* ---- SV14: an out-of-zone client ---- */
jw = confirmedJob(uk, annGB, annSid)
before = transport~last
x14 = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', jw), hdr(annUS))
call report 'SV14', x14~code = 'ZONE_DENIED' & transport~last == before, x14~code

/* ---- SV02: only through the zonal doors; read-only reaches status ---- */
x = au~revokeUser(rita~ACCOUNT)
x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
r2s = uk~mcpCall('SLEEPERHOLD.SERVICE.STATUS', args('jobId', 'SVCNONE'), hdr(ritaGB))
r2o = uk~mcpCall('SLEEPERHOLD.SERVICE.OPEN', args('operation', 'TRANSCRIBE', 'language', 'en-GB'), hdr(ritaGB))
r2r = uk~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', 'SVCNONE'), hdr(ritaGB))
r2x = uk~mcpCall('SLEEPERHOLD.SERVICE.RUN', args('jobId', 'SVCNONE'), hdr(ritaGB))
mc = au~gateway~mcpSession(annGB)~invoke('SERVICE.CONFIRM', args('jobId', job, 'quoteId', qid))
wr = au~gateway~webSession(annSid)~invoke('SLEEPERHOLD.SERVICE.RUN', args('jobId', job))
ok = r2s~code = 'UNKNOWN_JOB' & r2o~code = 'METHOD_DENIED' & r2r~code = 'METHOD_DENIED' & r2x~code = 'METHOD_DENIED' & mc~code = 'UNKNOWN_ACTION' & wr~code = 'UNKNOWN_ACTION'
call report 'SV02', ok, r2s~code r2o~code r2r~code r2x~code mc~code wr~code

/* ---- SV15: the result's zone, and the purge ---- */
inRef = .CmProviderDataRef~new('CORNERMAN:SVCIN:' || job~upper, 'sha256:' || .SHA256~new(wav)~digest~lower)
outRef = .CmProviderDataRef~new('CORNERMAN:SVCOUT:' || job~upper, 'sha256:' || .SHA256~new('Hello from the meeting in Paisley.')~digest~lower)
pin = zb~policy(inRef)
pout = zb~policy(outRef)
route15 = .array~of('NODE:london1', 'ROUTE:https-openai-eu', 'NODE:model-openai-eu', 'PROVIDER:openai-eu', 'WORKSPACE:openai-eu')
gate = .CmProviderZoneGate~new(.CmServiceAuthority~new(zb, job))
cr = gate~checkResult(.array~of(inRef), outRef, route15, route15)
tdir = uk~tenantDir(ann~TENANT)
hadFiles = .File~new(tdir || 'services' || sep || job || '.result')~exists
x = uk~purgeTenant(ann)
ok = pin \== .nil & pout \== .nil & cr = 'OK' & hadFiles & \.File~new(tdir)~exists
if ok then ok = pout~countries = pin~countries & pin~countries = .StorageZoneCountries~euUk
call report 'SV15', ok, (pin \== .nil) (pout \== .nil) cr hadFiles .File~new(tdir)~exists

/* ---- SV13: a job left SUBMITTING at a restart ---- */
jr = confirmedJob(uk, fraGB, fraSid)
db = .RexxSqlSqliteSession~open(uk~tenantDir(fra~TENANT) || 'services.sqlite')
x = db~executeBound("UPDATE service_job SET state = 'SUBMITTING' WHERE id = ?", .array~of(.array~of('TEXT', jr)))
db~close
uk = .nil
uk2 = .ShCornerman~new(ukCfg, mailer, transport, clock)
uk2~oauth~fetcher = fetch
s13 = uk2~mcpCall('SLEEPERHOLD.SERVICE.STATUS', args('jobId', jr), hdr(fraGB))
call report 'SV13', s13~code = 'UNKNOWN_BILLING' & logHas(ukCfg, 'services: recovered 1 jobs found SUBMITTING'), s13~code logHas(ukCfg, 'services: recovered 1 jobs found SUBMITTING')

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
dep: procedure expose later
  use arg id, where, base, custody
  return 'DEPLOYMENT id=' || id 'adapter=openai-transcribe service=openai-audio provider=openai model=gpt-4o-transcribe family=openai revision=1 base=' || base -
    'node=NODE:model-openai-' || where 'endpoint=PROVIDER:openai-' || where 'workspace=WORKSPACE:openai-' || where 'route=ROUTE:https-openai-' || where -
    'tariff=6000/MINUTE maxBytes=26214400 latency=60000 languages=en-GB:en,fr-FR:fr custody=' || custody

writeBook: procedure expose sep
  use arg c, body, keyHex, variant
  mac = .CmZoneFile~sign(keyHex, body)
  if variant = 'BADMAC' then mac = 'MAC' copies('0', 128)
  all = body~section(1)
  all~append(mac)
  call writeLines c~SECRETS || sep || 'services.book', all
  return

wavBytes: procedure
  /* 16 kHz mono 16-bit PCM: 32000 bytes a second */
  use arg seconds
  n = format(seconds * 32000, , 0)
  hdr = 'RIFF' || le(36 + n, 4) || 'WAVE' || 'fmt ' || le(16, 4) || le(1, 2) || le(1, 2) || le(16000, 4) || le(32000, 4) || le(2, 2) || le(16, 2) || 'data' || le(n, 4)
  return hdr || copies('00'x, n)

le: procedure
  use arg v, n
  return v~d2c(n)~reverse

member: procedure expose mailer
  /* a zz member, the policy acknowledged */
  use arg svc, address
  s = signIn(svc, mailer, address)
  x = svc~acknowledgePolicy(svc~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, s)~value['sha256'], s)
  return s

openUploaded: procedure expose wav
  use arg svc, tok, sid
  o = svc~mcpCall('SLEEPERHOLD.SERVICE.OPEN', args('operation', 'TRANSCRIBE', 'language', 'en-GB'), hdr(tok))
  if \o~ok then return ''
  j = o~value['jobId']
  x = upload(svc, j, sid, wav)
  return j

confirmedJob: procedure expose wav
  use arg svc, tok, sid
  j = openUploaded(svc, tok, sid)
  r = svc~mcpCall('SLEEPERHOLD.SERVICE.ROUTE', args('jobId', j), hdr(tok))
  if r~ok then x = svc~confirmService(j, r~value['quoteId'], sid)
  return j

expireQuote: procedure
  use arg svc, acc, jobId
  db = .RexxSqlSqliteSession~open(svc~tenantDir(acc~TENANT) || 'services.sqlite')
  x = db~executeBound('UPDATE service_job SET quote_expires = ? WHERE id = ?', .array~of(.array~of('TEXT', .DateTime~new~ticks - 10), .array~of('TEXT', jobId)))
  db~close
  return

upload: procedure
  use arg svc, job, sid, bytes
  t = svc~serviceUploadTicket(job, sid, 'audio.wav')
  if \t~ok then return t
  h = .directory~new
  h['cookie'] = 'cm_session=' || sid
  u = t~value['url']
  resp = .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('POST', u, u, '', 'HTTP/1.1', h, bytes, .true))
  parse value resp~body with '"code":"' code '"' .
  if resp~status <> 201 then return .WireUIResult~failure(code, '')
  return .WireUIResult~success(.nil, code)

enrol: procedure expose clock
  use arg svc, sid
  e = svc~adminTotpBegin(sid)
  if \e~ok then return .nil
  parse value e~value['uri'] with . 'secret=' secret '&' .
  cred = .TotpCredential~new('t', secret)
  clock~fixed = clock~fixed + .TimeSpan~new(0, 0, 31)
  x = svc~adminTotpConfirm(codeAt(cred, clock), sid)
  clock~fixed = clock~fixed + .TimeSpan~new(0, 0, 31)
  return cred

codeAt: procedure
  use arg cred, clock
  if cred == .nil then return '000000'
  return .TotpGenerator~code(cred, clock~now~ticks)~value

token: procedure expose verifier RESUK
  use arg svc, s, client, ruri
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', RESUK, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', RESUK))
  return t~BODY['access_token']

config:
  use arg name, nodeName, zoneName
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~POLICIES = pdir
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdPkg
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  call mkdir nodeDir
  call writeLines c~ROLEFILE, .array~of('role=MAIN epoch=1 main=' || nodeName)
  .ShCornerman~provisionSecrets(c~SECRETS)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"keys"/oauth.key' '"c~SECRETS"/'"
  return c

said: procedure
  use arg r
  return flat(r~value) r~code r~detail

flat: procedure
  use arg v
  if v == .nil then return ''
  if v~isA(.Collection) then do
    out = ''
    do k over v~allIndexes
      out = out k flat(v[k])
    end
    return out
  end
  return v~string

logHas: procedure expose sep
  use arg c, text
  f = c~LOGS || sep || 'cornerman.log'
  if \.File~new(f)~exists then return 0
  do line over .stream~new(f)~arrayIn
    if line~pos(text) > 0 then return 1
  end
  return 0

fileText: procedure
  use arg f
  if \.File~new(f)~exists then return ''
  s = .stream~new(f)
  t = s~charIn(1, s~chars)
  s~close
  return t

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

hdr: procedure
  use arg tok
  d = .directory~new
  d['Authorization'] = 'Bearer' tok
  return d

qp: procedure
  use arg loc, name
  parse var loc . '?' q
  do p over q~makeArray('&')
    parse var p k '=' v
    if k = name then return .AuthUriCodec~decodeComponent(v)
  end
  return ''

mkdir: procedure
  use arg d
  address system "mkdir -p '"d"'"
  return

writeLines: procedure
  use arg f, lines
  s = .stream~new(f)
  s~open('write replace')
  do l over lines
    s~lineOut(l)
  end
  s~close
  return

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::class RecordedFetcher
::attribute calls
::method init
  expose docs
  docs = .directory~new
  self~calls = 0
::method put
  expose docs
  use strict arg url, status, body
  d = .directory~new
  d~STATUS = status
  d~BODY = body
  d~MAXAGE = 3600
  docs[url] = d
::method get
  expose docs
  use strict arg url
  self~calls = self~calls + 1
  if docs~hasIndex(url) then return docs[url]
  d = .directory~new
  d~STATUS = 404
  d~BODY = ''
  return d

::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
