/* unit_doors.rex -- dev9, the MCP and web front doors on zonal
 * ApplicationAuthorization, against the sealed expectations DZ01-DZ15 in
 * tests/doors/expected.txt (REQ-00008609). DZ16 is reported by
 * run_tests.sh from the earlier batteries.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-07.
 * Usage: rexx tests/with_crypto.rex tests/unit_doors.rex WORKDIR HOLDPKG BRIDGE
 * Nodes: london1 (UKEU), newyork1 (US, for the referral), london5 (UKEU,
 * bindings made before dev9) and four nodes with a missing or broken zone
 * file. Three OAuth clients: one the zone file places in GB, one in the US,
 * one it does not name. Every key and zone file is made in scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
t2 = holdDir || 'tests' || sep || 'test2_haiku' || sep
numeric digits 20
RESUK = 'https://cornerman-sovereign.rasenfalcon.com/mcp'
RESUS = 'https://cornerman.rasenfalcon.com/mcp'
CGB = 'https://gb-client.example/oauth/client.json'; RGB = 'https://gb-client.example/callback'
CUS = 'https://us-client.example/oauth/client.json'; RUS = 'https://us-client.example/callback'
CNO = 'https://unnamed-client.example/oauth/client.json'; RNO = 'https://unnamed-client.example/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')
call writeLines pdir || sep || 'nr.policy', .array~of('ID=nr', 'COMPANY=NR Ltd', 'VERSION=1', 'DOMAINS=nr.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU')
call writeLines pdir || sep || 'ro.policy', .array~of('ID=ro', 'COMPANY=RO Ltd', 'VERSION=1', 'DOMAINS=ro.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=US')
usPdir = work || 'policies-us'
call mkdir usPdir

clients = .array~of('ENDPOINT RECIPIENT:CLIENT:gb-client.example GB' later 'test client, placed in GB', 'ENDPOINT RECIPIENT:CLIENT:us-client.example US' later 'test client, placed in the US')
models = .array~of('MODEL xai NODE:model-xai PROVIDER:xai WORKSPACE:xai-api ROUTE:https-xai', -
  'ENDPOINT NODE:model-xai GB' later 'test: xai placed in GB', 'ENDPOINT PROVIDER:xai GB' later 'test', 'ENDPOINT WORKSPACE:xai-api GB' later 'test', 'ENDPOINT ROUTE:https-xai GB' later 'test', -
  'MODEL openai NODE:model-openai PROVIDER:openai WORKSPACE:openai-api ROUTE:https-openai', -
  'ENDPOINT NODE:model-openai US' later 'test: openai placed in the US', 'ENDPOINT PROVIDER:openai US' later 'test', 'ENDPOINT WORKSPACE:openai-api US' later 'test', 'ENDPOINT ROUTE:https-openai US' later 'test')
ukExtra = clients~section(1)
do l over models
  ukExtra~append(l)
end

ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', 'UKEU', pdir)
x = .CmTestZones~write(ukCfg~SECRETS, 'london1', 'UKEU', ukExtra)
usCfg = config('us', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', usPdir)
x = .CmTestZones~write(usCfg~SECRETS, 'newyork1', 'US', clients)

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 7, 23, 50, 0)
fetch = .RecordedFetcher~new
do c over .array~of(.array~of(CGB, RGB), .array~of(CUS, RUS), .array~of(CNO, RNO))
  fetch~put(c[1], 200, '{"client_id":"' || c[1] || '","client_name":"Test Client","redirect_uris":["' || c[2] || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
end

uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
uk~oauth~fetcher = fetch
au = uk~authority
annSid = signIn(uk, mailer, 'ann@zz.example'); ann = uk~signin~resolve(annSid)
x = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, annSid)~value['sha256'], annSid)
soloSid = signIn(uk, mailer, 'solo@elsewhere.example'); solo = uk~signin~resolve(soloSid)
niaSid = signIn(uk, mailer, 'nia@nr.example'); nia = uk~signin~resolve(niaSid)
robSid = signIn(uk, mailer, 'rob@ro.example'); rob = uk~signin~resolve(robSid)
annGB = token(uk, annSid, CGB, RGB, RESUK)
annUS = token(uk, annSid, CUS, RUS, RESUK)
annNO = token(uk, annSid, CNO, RNO, RESUK)
soloNO = token(uk, soloSid, CNO, RNO, RESUK)

/* ---- DZ01: both doors zonal ApplicationAuthorization services ---- */
asrc = fileText(here || 'CornermanAuthority.cls')
gsrc = fileText(here || 'CornermanGateway.cls')
ok = uk~doorsReady & au~lockVerified & au~mcpDoor~isA(.ApplicationAuthorization) & au~webDoor~isA(.ApplicationAuthorization)
ok = ok & asrc~pos('SessionDispatcher') = 0 & asrc~pos('legacyUnzoned') = 0 & asrc~pos('AuthorizationConfiguration~new') > 0
ok = ok & gsrc~pos('~dispatch(') = 0 & gsrc~pos('ingress~invoke(') > 0 & gsrc~pos('ingress~toolsCall(') > 0
probe = .CmTenantSurface~new(au~kit~SEALER, au~kit~CAPABILITIES, .nil, .nil)
lock1 = lockCode(au~gateway, probe)
call report 'DZ01', ok & lock1 = '98.948', uk~doorsReady au~lockVerified lock1

/* ---- DZ04: in zone, from the GB client ---- */
s4 = uk~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'basket', 'name', 'basketwidget'), hdr(annGB))
s4b = uk~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'alias', 'themeId', 'basket', 'alias', 'basketwidget'), hdr(annGB))
s4c = uk~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'alias', 'themeId', 'basket', 'alias', 'wicker'), hdr(annGB))
r4 = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'the basketwidget in wicker'), hdr(annGB))
ev4 = au~mcpDoor~auditEvents
e4 = ev4[ev4~items]
call report 'DZ04', s4~ok & s4b~ok & s4c~ok & r4~ok & said(r4)~pos('themeId basket') > 0, s4~code s4b~code r4~code said(r4)

/* ---- DZ05: the US client ---- */
nEv = uk~events('SOVEREIGN_DATA')~items
n5 = au~mcpDoor~auditEvents~items
r5 = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annUS))
ev5 = au~mcpDoor~auditEvents
e5 = ev5[ev5~items]
ok = r5~code = 'ZONE_DENIED' & ev5~items = n5 + 1 & e5['STAGE'] = 'ZONE_ADMISSION' & e5['ALLOWED'] == .false & uk~events('SOVEREIGN_DATA')~items = nEv
call report 'DZ05', ok, r5~code e5['STAGE'] uk~events('SOVEREIGN_DATA')~items nEv

/* ---- DZ03: the audit and the log for both ---- */
ok = e4['ZONE_EVIDENCE'] \== .nil & e4['ALLOWED'] == .true & e5['ZONE_EVIDENCE'] == .nil & e5['POLICY'] == .nil
ok = ok & logHas(ukCfg, 'stage ZONE_ADMISSION') & logHas(ukCfg, ' zone ') & logHas(ukCfg, 'basketwidget') = 0
call report 'DZ03', ok, (e4['ZONE_EVIDENCE'] \== .nil) e5['STAGE'] logHas(ukCfg, 'stage ZONE_ADMISSION') logHas(ukCfg, 'basketwidget')

/* ---- DZ06: a client the zone file does not name ---- */
r6a = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annNO))
rcp6 = au~zones~recipient(annNO, .CmRoles~MCP, uk~policyFor(ann~EMAIL))
r6b = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'anything'), hdr(soloNO))
call report 'DZ06', r6a~code = 'ZONE_DENIED' & rcp6 = 'RECIPIENT:UNDECLARED' & r6b~ok, r6a~code rcp6 r6b~code

/* ---- DZ07: the caller string is not zone evidence ---- */
r7a = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annUS), , 'anthropic/eu')
r7b = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annGB), , 'anthropic/us')
call report 'DZ07', r7a~code = 'ZONE_DENIED' & r7b~ok, r7a~code r7b~code

/* ---- DZ08: Sovereign Fronted from the US client ---- */
cols = .array~of('Patient Name', 'NHS Number', 'Postcode', 'Town', 'Last Procedure')
rows = .array~new
names = .array~new
firsts = 'Ann Bruce Carol Duncan Elspeth Fraser Gillian Hamish Isla Jamie'~makeArray(' ')
do i = 1 to 12
  nm = firsts[(i - 1) // 10 + 1] 'Macleod'
  if i > 10 then nm = firsts[i - 10] 'Robertson'
  names~append(nm)
  rows~append(.array~of(nm, '943476' || right(i, 4, '0'), 'PA' || (i // 3 + 1) '2BE', 'Paisley', 'colonoscopy' 2014 + i // 10))
end
sheetCsv = work || 'patients.csv'
.ShSheet~write(sheetCsv, cols, rows)
myRoles = .array~of('IDENTIFIER', 'IDENTIFIER', 'QUASI', 'KEEP', 'KEEP')
o8 = uk~mcpCall('SLEEPERHOLD.FRONTED.OPEN', .directory~new, hdr(annUS))
job = ''
if o8~ok then job = o8~value['jobId']
p8 = upload(uk, job, annSid, sheetCsv)
c8 = uk~frontedConfirm(job, annSid, myRoles, 'JOB')
f8 = uk~mcpCall('SLEEPERHOLD.FRONTED.FETCH', args('jobId', job), hdr(annUS))
principal = .CmAuthority~principalOf(ann~ACCOUNT)
target = au~forPrincipal(principal, .CmRoles~MCP)~resolve('TENANT', 'FRONTEDFETCH')
fields = au~doorFields(.CmRoles~MCP, 'SLEEPERHOLD.FRONTED.FETCH')
argv = .array~new
do f over fields
  if f == 'jobId' then argv~append(job)
  else argv~append('')
end
ctx = au~zones~contextFor(annUS, principal, .CmRoles~MCP, 'mcp', 'SLEEPERHOLD.FRONTED.FETCH', target, 'FRONTEDFETCH', argv)
refs = ''
if ctx \== .nil then do d over ctx['DATA']
  refs = refs d['REF']~objectId
end
hs = .array~new
if f8~ok then do r over .ShSheet~parseCsvText(f8~value['csv'])~ROWS
  hs~append(r[1])
end
ret = .array~of('handle,action,reason')
if hs~items >= 2 then do
  ret~append(hs[1] || ',colonoscopy due,over 5 years')
  ret~append(hs[2] || ',tell' names[1] 'about the change,leak test')
end
r8 = uk~mcpCall('SLEEPERHOLD.FRONTED.RETURN', args('jobId', job, 'rows', ret~makeString('L', '0a'x)), hdr(annUS), , 'anthropic/us')
q8 = uk~mcpCall('SLEEPERHOLD.FRONTED.RETAIN', args('jobId', job, 'days', 5, 'reason', 'audit'), hdr(annUS))
t8 = uk~mcpCall('SLEEPERHOLD.FRONTED.STATUS', args('jobId', job), hdr(annUS))
leaks = ''
if r8~ok then leaks = r8~value['leaks']
ok = o8~ok & p8~ok & c8~code = 'READY' & f8~ok & refs~strip = 'CORNERMAN:FRONTED:' || job~upper & r8~code = 'RETURNED' & leaks = 1
ok = ok & wordpos(q8~code, 'ZONE_DENIED METHOD_DENIED ACCESS_DENIED AUTHORITY_ERROR') = 0 & t8~ok
call report 'DZ08', ok, o8~code p8~code c8~code f8~code refs r8~code leaks q8~code t8~code

/* ---- DZ09: second opinions, in zone ---- */
q = .stream~new(t2 || 'question.txt')~arrayIn~makeString('L', ' ')
cpt = .stream~new(t2 || 'concepts.src')~arrayIn~makeString('L', '0a'x)
x = uk~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'question', q, 'concepts', cpt, 'reply', reply(0)), annSid)
do n = 1 to 3
  x = uk~dispatch('SLEEPERHOLD.HOLD.CHECK', args('sessionId', 's3', 'reply', reply(n)), annSid)
end
ask = 'Does S add anything beyond A''s verdict, and which reading of the 90% accuracy should the answer use?'
do pr over .array~of('xai', 'openai', 'deepseek')
  x = uk~vault~store(ann~TENANT, pr, pr || '-TESTKEY-NOT-REAL-0123456789', '1.00', '10.00')
end
qid = .table~new
/* since dev38 (SO03) the broker refuses to quote for a provider that is not placed; here the quotes are older than the
   zone book, so that the door's own refusal is still seen */
keepPlace = uk~broker~placement; uk~broker~placement = .nil
do pr over .array~of('xai', 'openai', 'deepseek')
  p = uk~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', pr), annSid)
  qid[pr] = ''
  if p~ok then qid[pr] = p~value['quoteId']
  cf = uk~confirmOpinion(qid[pr], annSid)
end
uk~broker~placement = keepPlace
sendUS = uk~mcpCall('SLEEPERHOLD.OPINION.SEND', args('quoteId', qid['openai']), hdr(annGB))
lastUS = transport~last
sendNO = uk~mcpCall('SLEEPERHOLD.OPINION.SEND', args('quoteId', qid['deepseek']), hdr(annGB))
lastNO = transport~last
transport~queue('{"output":[{"type":"message","content":[{"type":"output_text","text":"AGREE: the premise holds."}]}],"usage":{"input_tokens":120,"output_tokens":12}}')
sendGB = uk~mcpCall('SLEEPERHOLD.OPINION.SEND', args('quoteId', qid['xai']), hdr(annGB))
lastGB = transport~last
urlGB = ''
if lastGB \== .nil then urlGB = lastGB~URL
ok = qid['xai'] <> '' & qid['openai'] <> '' & qid['deepseek'] <> '' & sendUS~code = 'ZONE_DENIED' & lastUS == .nil & sendNO~code = 'ZONE_DENIED' & lastNO == .nil & sendGB~ok & urlGB~pos('api.x.ai') > 0
call report 'DZ09', ok, qid['xai'] qid['openai'] qid['deepseek'] sendUS~code sendNO~code sendGB~code urlGB

/* ---- DZ10: the web door ---- */
pZZ = uk~policyFor(ann~EMAIL)
rcp10 = au~zones~recipient(annSid, .CmRoles~WEB, pZZ)
a10n = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, niaSid)~value['sha256'], niaSid)
a10r = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, robSid)~value['sha256'], robSid)
w10a = uk~revokeClient('https://none.example/oauth/client.json', annSid)
w10n = uk~revokeClient('https://none.example/oauth/client.json', niaSid)
w10r = uk~revokeClient('https://none.example/oauth/client.json', robSid)
ok = rcp10 = 'RECIPIENT:COMPANY:ZZ' & a10n~ok & a10r~ok & w10a~code = 'REVOKED' & w10n~code = 'ZONE_DENIED' & w10r~code = 'ZONE_DENIED'
call report 'DZ10', ok, rcp10 a10n~code a10r~code w10a~code w10n~code w10r~code

/* ---- DZ11: the US node, an account whose company puts personal data in UKEU ---- */
us = .ShCornerman~new(usCfg, mailer, transport, clock)
us~oauth~fetcher = fetch
us~peer = .ShLocalPeer~new(uk)
uk~peer = .ShLocalPeer~new(us)
beaSid = signIn(us, mailer, 'bea@zz.example'); bea = us~signin~resolve(beaSid)
calSid = signIn(us, mailer, 'cal@zz.example'); cal = us~signin~resolve(calSid)
beaGB = token(us, beaSid, CGB, RGB, RESUS)
calGB = token(us, calSid, CGB, RGB, RESUS)
x = us~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'basket', 'name', 'beabasket'), hdr(beaGB))
address system "cp '"pdir"/zz.policy' '"usPdir"/zz.policy'"
x = us~reloadPolicies
x = us~suspendAccount(cal~ACCOUNT)
r11c = us~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(calGB))
calHere = .File~new(usCfg~ROOT || sep || 'tenants' || sep || cal~TENANT)~exists | us~signin~accountById(cal~ACCOUNT) \== .nil
r11 = us~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'beabasket'), hdr(beaGB))
evU = us~authority~mcpDoor~auditEvents
moved = ''
endpoint = ''
if r11~value~isA(.Directory) then do
  moved = r11~value['moved']
  endpoint = r11~value['endpoint']
end
ok = r11~code = 'REFER' & endpoint = RESUK & moved = 'MOVED' & logHas(usCfg, 'door ZONE_DENIED outside the zone UKEU') & uk~signin~accountById(bea~ACCOUNT) \== .nil
ok = ok & r11c~code = 'ZONE_DENIED' & calHere & uk~signin~accountById(cal~ACCOUNT) == .nil
call report 'DZ11', ok, r11~code endpoint moved r11c~code calHere

/* ---- DZ13: bindings made before dev9 ---- */
oldCfg = config('old', 'role=MAIN epoch=1 main=london5', 'london5', 'UKEU', pdir)
oldBody = .CmTestZones~lines('london5', 'UKEU', later)
do i = 1 to oldBody~items
  if oldBody[i] = 'ROLE CORNERMAN.USER GLOBAL' then oldBody[i] = 'ROLE CORNERMAN.USER EUUK'
end
do l over clients
  oldBody~append(l)
end
call signedBook oldCfg, oldBody
o1 = .ShCornerman~new(oldCfg, mailer, transport, clock)
o1~oauth~fetcher = fetch
olgaSid = signIn(o1, mailer, 'olga@elsewhere.example'); olga = o1~signin~resolve(olgaSid)
olgaGB = token(o1, olgaSid, CGB, RGB, RESUK)
pO = .CmAuthority~principalOf(olga~ACCOUNT)
zone0 = o1~roleStore~bindingsOf(pO)[1]['ZONE']
/* as dev8 left it: no countries on the binding */
db = .RexxSqlSqliteSession~open(oldCfg~ROOT || sep || 'roles.sqlite')
x = db~execute("UPDATE role_binding SET zone = ''")
db~close
o1 = .nil
o2 = .ShCornerman~new(oldCfg, mailer, transport, clock)
o2~oauth~fetcher = fetch
rows13 = o2~roleStore~bindingsOf(pO)
live = ''; dead = ''
do row over rows13
  if row['REVOKED_AT'] = '' then live = live row['ZONE']~words
  else dead = dead row['ZONE']
end
r13a = o2~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(olgaGB))
x = o2~authority~revokeUser(olga~ACCOUNT)
r13b = o2~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(olgaGB))
x = o2~authority~bindUser(olga~ACCOUNT, olga~TENANT)
r13c = o2~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(olgaGB))
o2 = .nil
o3 = .ShCornerman~new(oldCfg, mailer, transport, clock)
rebinds = logCount(oldCfg, 'roles: rebound')
euukWords = .StorageZoneCountries~euUk~words
ok = zone0~words = euukWords & rows13~items = 2 & live~strip = euukWords & dead~strip = '' & r13a~ok & r13b~code = 'METHOD_DENIED' & r13c~ok & rebinds = 1
call report 'DZ13', ok, zone0~words rows13~items live dead r13a~code r13b~code r13c~code rebinds

/* ---- DZ14: the gateway sends no dispatch; the console is dev8's ----
   As superseded by NB16 (dev12, REQ-00008757): dev8's file apart from the
   two module_* lines after its ::class line, the super calls now at 106/108. */
csrc = .stream~new(here || 'CornermanConsole.cls')~arrayIn
ok = gsrc~pos('~dispatch') = 0 & gsrc~pos('SessionDispatcher') = 0 & gsrc~pos('Dispatcher') = 0
ok = ok & csrc[106]~pos('dispatchSemanticAction:super') > 0 & csrc[108]~pos('dispatchSemanticAction:super') > 0
repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
if repo = '' then repo = here || '..' || sep || '..'
dev8Console = repo || sep || 'packages' || sep || 'oorexx_cornerman_v0.1-dev8' || sep || 'CornermanConsole.cls'
same = 0
if .File~new(dev8Console)~exists then do
  stripped = .array~new
  do l over csrc
    if l~strip~left(18) \== '::constant module_' then stripped~append(l)
  end
  same = .SHA256~new(stripped~makeString('L', '0a'x) || '0a'x)~digest = .SHA256~new(fileText(dev8Console))~digest
end
ok = ok & same = 1
call report 'DZ14', ok, same csrc[106]~strip csrc[108]~strip

/* ---- DZ15: the time of an MCP call through the zonal door ---- */
n = 20
t0 = .DateTime~new~fullDate
do i = 1 to n
  r = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annGB))
end
gwMs = (.DateTime~new~fullDate - t0) / 1000 / n
t0 = .DateTime~new~fullDate
do i = 1 to n
  r2 = uk~serveTenant('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), ann)
end
bizMs = (.DateTime~new~fullDate - t0) / 1000 / n
call report 'DZ15', r~ok & r2~ok, ''
say 'DZ15 timing:' n 'MCP calls' format(gwMs, , 2) 'ms/call through the zonal door;' format(bizMs, , 2) 'ms/call business method alone; provider' providerName()

/* ---- DZ12: expiry, suspension, quarantine (the live book, last) ---- */
book = au~zones~zoneFile~book
codes = ''
codes = codes expire(book, 'RECIPIENT:CLIENT:gb-client.example', 'SLEEPERHOLD.SLOT.SEARCH')
codes = codes expire(book, 'NODE:london1', 'SLEEPERHOLD.POLICY.STATEMENT')
pr4 = uk~dispatch('SLEEPERHOLD.OPINION.PREPARE', args('sessionId', 's3', 'ask', ask, 'provider', 'xai'), annSid)
q4 = ''
if pr4~ok then q4 = pr4~value['quoteId']
cf = uk~confirmOpinion(q4, annSid)
before = transport~last
old = book~endpoint('NODE:model-xai')
x = book~putEndpoint(.StorageZoneEndpoint~new('NODE:model-xai', old~countries, old~evidenceRef, .DateTime~new~ticks - 10))
s12 = uk~mcpCall('SLEEPERHOLD.OPINION.SEND', args('quoteId', q4), hdr(annGB))
x = book~putEndpoint(old)
codes = codes s12~code (transport~last == before)
book~suspend
d12a = uk~mcpCall('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, hdr(annGB))
d12b = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annGB))
book~resume
d12c = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annGB))
book~quarantine
d12d = uk~mcpCall('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, hdr(annGB))
d12e = uk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(annGB))
codes = codes d12a~code d12b~code okWord(d12c) d12d~code d12e~code
call report 'DZ12', codes~space = 'ZONE_DENIED OK ZONE_DENIED OK ZONE_DENIED 1 ZONE_DENIED ZONE_DENIED OK ZONE_DENIED ZONE_DENIED', codes~space

/* ---- DZ02: no zone file, a bad one, one without the doors' lines ---- */
codes = ''
do v over .array~of('NOBOOK', 'BADMAC', 'NODOMAIN', 'NOROLE')
  bc = config('broken' || v~lower, 'role=MAIN epoch=1 main=london9', 'london9', 'UKEU', pdir)
  body = .CmTestZones~lines('london9', 'UKEU', later)
  if v = 'NODOMAIN' then body = without(body, 'DOMAIN CORNERMAN.WEB')
  if v = 'NOROLE' then body = without(body, 'ROLE CORNERMAN.USER GLOBAL')
  call signedBook bc, body, v
  b = .ShCornerman~new(bc, mailer, transport, clock)
  b~oauth~fetcher = fetch
  bSid = signIn(b, mailer, 'bo@elsewhere.example')
  bTok = token(b, bSid, CGB, RGB, RESUK)
  m = b~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'x', 'name', 'x'), hdr(bTok))
  w = b~acknowledgePolicy(copies('0', 64), bSid)
  bo = b~signin~resolve(bSid)
  ok1 = \b~doorsReady & m~code = 'AUTHORITY_UNAVAILABLE' & w~code = 'AUTHORITY_UNAVAILABLE' & themes(bc, bo~TENANT) = 0 & logHas(bc, 'front doors AUTHORITY_UNAVAILABLE: zone authority unavailable')
  codes = codes v || '=' || ok1
end
call report 'DZ02', codes~space = 'NOBOOK=1 BADMAC=1 NODOMAIN=1 NOROLE=1', codes~space

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
expire: procedure expose uk annGB
  /* one endpoint expired: the call refused; restored: it runs */
  use arg book, id, op
  old = book~endpoint(id)
  x = book~putEndpoint(.StorageZoneEndpoint~new(id, old~countries, old~evidenceRef, .DateTime~new~ticks - 10))
  a = uk~mcpCall(op, args('text', 'basketwidget'), hdr(annGB))
  x = book~putEndpoint(old)
  b = uk~mcpCall(op, args('text', 'basketwidget'), hdr(annGB))
  code = 'NOT_OK'
  if b~ok then code = 'OK'
  return a~code code

okWord: procedure
  use arg r
  if r~ok then return 'OK'
  return r~code

lockCode: procedure
  use arg host, probe
  signal on syntax name refused
  x = host~lockProbe(probe)
  return 'not refused'
refused:
  return condition('O')['CODE']

without: procedure
  use arg body, prefix
  out = .array~new
  do l over body
    if l~left(prefix~length) \== prefix then out~append(l)
  end
  return out

signedBook: procedure expose sep
  use arg c, body, variant = ''
  keyFile = c~SECRETS || sep || 'zone.key'
  x = .ShKeyVault~writeMasterFile(keyFile)
  k = linein(keyFile)~strip
  call stream keyFile, 'c', 'close'
  mac = .CmZoneFile~sign(k, body)
  if variant = 'BADMAC' then mac = 'MAC' copies('0', 128)
  all = body~section(1)
  all~append(mac)
  call writeLines c~SECRETS || sep || 'zone.book', all
  if variant = 'NOBOOK' then call SysFileDelete c~SECRETS || sep || 'zone.book'
  return

token: procedure expose verifier
  use arg svc, s, client, ruri, res
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', res, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', res))
  return t~BODY['access_token']

upload: procedure
  use arg svc, job, sid, path
  t = svc~frontedUploadTicket(job, sid, filespec('name', path))
  if \t~ok then return t
  s = .stream~new(path)
  s~open('read')
  bytes = s~charIn(1, s~chars)
  s~close
  h = .directory~new
  h['cookie'] = 'cm_session=' || sid
  u = t~value['url']
  resp = .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('POST', u, u, '', 'HTTP/1.1', h, bytes, .true))
  parse value resp~body with '"code":"' code '"' . '"detail":"' detail '"'
  if resp~status <> 201 then return .WireUIResult~failure(code, detail)
  return svc~frontedPrepare(job, sid)

reply:
  use arg rn
  return .stream~new(t2 || 'reply_' || rn || '.txt')~arrayIn~makeString('L', '0a'x)

providerName: procedure
  signal on syntax name none
  if .RuntimeImplementationSwitch~broker \== .nil then return 'foreign.openssl.crypto'
none:
  return 'native ooRexx'

config:
  use arg name, roleLine, nodeName, zoneName, policyDir
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~POLICIES = policyDir
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  call mkdir nodeDir
  call writeLines c~ROLEFILE, .array~of(roleLine)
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

themes: procedure expose sep
  use arg c, tenant
  f = c~ROOT || sep || 'tenants' || sep || tenant || sep || 'slots.sqlite'
  if \.File~new(f)~exists then return 0
  s = .RexxSqlSqliteSession~open(f)
  r = s~execute('SELECT count(*) AS n FROM theme')
  s~close
  if r~status = 'ERROR' then return 0
  return r~rows[1]['N']

logHas: procedure expose sep
  use arg c, text
  return logCount(c, text) > 0

logCount: procedure expose sep
  use arg c, text
  f = c~LOGS || sep || 'cornerman.log'
  if \.File~new(f)~exists then return 0
  n = 0
  do line over .stream~new(f)~arrayIn
    if line~pos(text) > 0 then n = n + 1
  end
  return n

fileText: procedure
  use arg f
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
