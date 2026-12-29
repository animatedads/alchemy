/* unit_admin.rex -- dev8, the company admin's console under zonal role
 * authorization, against the sealed expectations AD01-AD14 in
 * tests/admin/expected.txt (REQ-00008337) and ZN01-ZN09 in
 * tests/zones/expected.txt (REQ-00008427). AD15 and ZN10 are reported by
 * run_tests.sh from the earlier batteries.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-07.
 * Usage: rexx tests/with_crypto.rex tests/unit_admin.rex WORKDIR HOLDPKG BRIDGE
 * Nodes: london1 (UKEU, the zone file in order), newyork1 (US), london4
 * (UKEU, a US provider), and four nodes with a broken zone file. Every key
 * is a test key made in scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
numeric digits 20

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth', 'vault', 'zone')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
zoneKey = linein(keys || sep || 'zone.key')~strip
call stream keys || sep || 'zone.key', 'c', 'close'
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Surgery Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=REQUIRED', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')
call writeLines pdir || sep || 'yy.policy', .array~of('ID=yy', 'COMPANY=YY Ltd', 'VERSION=1', 'DOMAINS=yy.example', 'SUMMARIES=REQUIRED', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=US')
call writeLines pdir || sep || 'nn.policy', .array~of('ID=nn', 'COMPANY=NN Ltd', 'VERSION=1', 'DOMAINS=nn.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU')
later = .DateTime~new~ticks + 30 * 86400

ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', 'UKEU')
call zoneFile ukCfg, 'NODE:london1 PROVIDER:clouvider-lon WORKSPACE:london1-state ROUTE:https-london1 UKEU', 'GB', 'GB', later, ''
usCfg = config('us', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US')
call zoneFile usCfg, 'NODE:newyork1 PROVIDER:clouvider-nyc WORKSPACE:newyork1-state ROUTE:https-newyork1 US', 'US', 'US', later, ''
provCfg = config('prov', 'role=MAIN epoch=1 main=london4', 'london4', 'UKEU')
call zoneFile provCfg, 'NODE:london4 PROVIDER:cheap-us WORKSPACE:london4-state ROUTE:https-london4 UKEU', 'GB', 'US', later, ''

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 7, 20, 0, 0)
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
ad = uk~adminAuthority

adminSid = signIn(uk, mailer, 'boss@zz.example')
boss = uk~signin~resolve(adminSid)
u1Sid = signIn(uk, mailer, 'u1@zz.example'); u1 = uk~signin~resolve(u1Sid)
u2Sid = signIn(uk, mailer, 'u2@zz.example'); u2 = uk~signin~resolve(u2Sid)
yySid = signIn(uk, mailer, 'boss@yy.example'); yyBoss = uk~signin~resolve(yySid)
nnSid = signIn(uk, mailer, 'boss@nn.example'); nnBoss = uk~signin~resolve(nnSid)
soloSid = signIn(uk, mailer, 'solo@elsewhere.example'); solo = uk~signin~resolve(soloSid)

/* ---- ZN01: zonal ApplicationAuthorization, never legacy ---- */
src = fileText(here || 'CornermanAdmin.cls')
zn1 = uk~adminReady & src~pos('legacyUnzoned') = 0 & src~pos('AuthorizationConfiguration~new') > 0 & ad~zones~isA(.CmZoneAuthority)
call report 'ZN01', zn1, uk~adminReady

/* ---- AD02 / ZN04: the operator binds; only within a company with recipients ---- */
b1 = uk~bindAdmin('boss@zz.example', 'zz')
b2 = uk~bindAdmin(u1~ACCOUNT, 'yy')                /* u1 is not under yy's policy */
b3 = uk~bindAdmin('boss@nn.example', 'nn')         /* nn declares no recipients */
b4 = uk~bindAdmin('solo@elsewhere.example', 'zz')
b5 = uk~bindAdmin('boss@yy.example', 'yy')
cliConf = work || 'uk.conf'
call writeLines cliConf, confLines(ukCfg)
cliOut = work || 'cli.txt'
address system 'rexx "'here'cornerman.rex" bind "'u2~ACCOUNT'" CORNERMAN.COMPANY.ADMIN zz --config "'cliConf'" > "'cliOut'" 2>&1'
cliText = .stream~new(cliOut)~arrayIn~makeString('L', ' ')
cliBound = ad~isAdmin(u2)
x = uk~revokeAdmin(u2~ACCOUNT)
webBind = .true
do a over uk~authority~webFields~allIndexes
  if a~pos('BIND') > 0 | a~pos('ADMIN.ROLE') > 0 then webBind = .false
end
ok = b1 = 'BOUND' & b2 = 'NOT_IN_COMPANY' & b3 = 'NO_RECIPIENTS' & b4 = 'NOT_IN_COMPANY' & b5 = 'REFUSED' & cliText~pos('bind BOUND') > 0 & cliBound & \ad~isAdmin(u2) & webBind
call report 'AD02', ok, b1 b2 b3 b4 b5 cliText~left(60) cliBound webBind

/* ---- AD04: enrolment, the URI once, the seed sealed ---- */
e1 = uk~adminTotpBegin(adminSid)
uri = ''
if e1~ok then uri = e1~value['uri']
parse var uri . 'secret=' secret '&' .
e1b = uk~adminTotpBegin(u1Sid)                     /* not an admin */
cred = .TotpCredential~new('t', secret)
wrong = uk~adminTotpConfirm('000000', adminSid)
if wrong~code = 'TOTP_ENROLLED' then wrong = uk~adminTotpConfirm('111111', adminSid)
right = uk~adminTotpConfirm(codeAt(cred, clock), adminSid)
again = uk~adminTotpBegin(adminSid)
sealedOk = grepDir(ukCfg~ROOT, secret) = 0 & secret~length >= 32
ok = e1~code = 'TOTP_ENROLMENT' & uri~left(15) = 'otpauth://totp/' & e1b~code = 'NOT_ADMIN' & wrong~code = 'INVALID_CODE' & right~code = 'TOTP_ENROLLED' & again~code = 'ENROLLED' & sealedOk
call report 'AD04', ok, e1~code e1b~code wrong~code right~code again~code sealedOk

/* ---- AD06: without elevation nothing runs ---- */
console = uk~adminConsole(adminSid)
n0 = ad~auditEvents~items
s6 = uk~adminShowAccounts(console, adminSid)
d6 = uk~adminDispatch(console, adminSid, 'events', msg('kind', ''))
ok = s6~code = 'SECOND_FACTOR_REQUIRED' & d6~code = 'SECOND_FACTOR_REQUIRED' & console~rows~items = 0
call report 'AD06', ok, s6~code d6~code

/* ---- AD05: one code, once; 15 minutes; ends at sign-out ---- */
clock~fixed = clock~fixed + .TimeSpan~new(0, 0, 31)
code5 = codeAt(cred, clock)
el = uk~adminElevate(code5, adminSid)
replay = uk~adminElevate(code5, adminSid)
s5 = uk~adminShowAccounts(console, adminSid)
clock~fixed = clock~fixed + .TimeSpan~new(0, 16, 0)
s5b = uk~adminShowAccounts(console, adminSid)
clock~fixed = clock~fixed + .TimeSpan~new(0, 0, 31)
el2 = uk~adminElevate(codeAt(cred, clock), adminSid)
s5c = uk~adminShowAccounts(console, adminSid)
/* a second session of the same admin, signed out while elevated */
otherSid = signIn(uk, mailer, 'boss@zz.example')
clock~fixed = clock~fixed + .TimeSpan~new(0, 0, 31)
x = uk~adminElevate(codeAt(cred, clock), otherSid)
wasUp = ad~elevated(otherSid)
x = uk~signOut(otherSid)
ok = el~code = 'ELEVATED' & replay~code = 'REPLAY' & s5~ok & s5b~code = 'SECOND_FACTOR_REQUIRED' & el2~code = 'ELEVATED' & s5c~ok & wasUp & \ad~elevated(otherSid)
call report 'AD05', ok, el~code replay~code s5~code s5b~code el2~code s5c~code wasUp

/* ---- AD01: Wire console, ingress, dispatcher, one protected method ---- */
ev = ad~auditEvents
e = ev[ev~items]
ok = console~isA(.WireUISecuredApplication) & e['CLASS'] = 'CMCOMPANYSURFACE' & e['METHOD'] = 'ACCOUNTS' & e['DOMAIN'] = 'CORNERMAN.ADMIN' & e['ALLOWED'] = 1
probe = .CmCompanySurface~new(.AlchemyMacSealer~new(ring()), .AlchemyCapabilityAuthority~new(ring()), uk, 'zz', boss)
code1 = ''
signal on syntax name direct1
x = console~lockProbe(probe)
code1 = 'REACHED'
signal after1
direct1:
code1 = condition('O')['CODE']
after1:
signal off syntax
ok = ok & code1 = '98.948'
call report 'AD01', ok, e['CLASS'] e['METHOD'] e['DOMAIN'] e['ALLOWED'] code1

/* ---- AD07: the company's accounts only ---- */
refs = ''
addrs = ''
do r over console~rows
  addrs = addrs r['address']
  refs = refs r['ref']
end
q = console~workspaceQuery('ACCOUNTS')
sel = console~workspaceSelection('ACCOUNTS')
f7 = uk~adminShowAccounts(console, adminSid, 'SUSPENDED')
none = console~rows~items
x = uk~adminShowAccounts(console, adminSid, 'ACTIVE')
ok = sortWords(addrs) = 'boss@zz.example u1@zz.example u2@zz.example' & q~isA(.WireUIWorkspaceQueryState) & sel~isA(.WireUIWorkspaceSelection) & f7~ok & none = 0 & console~rows~items = 3
do r over console~rows
  if r~allIndexes~sort~makeString('L', ' ') \== 'address created ref roles state' then ok = 0
  if r['ref']~left(1) \== 'A' | r['ref']~pos(boss~ACCOUNT) > 0 then ok = 0
end
call report 'AD07', ok, addrs~space none

/* ---- AD11: bulk actions carry the current workspace context ---- */
refU1 = refOf(console, 'u1@zz.example')
refU2 = refOf(console, 'u2@zz.example')
x = console~select(.array~of(refU1, refU2))
ctx = console~workspaceContext('ACCOUNTS')
x = uk~adminShowAccounts(console, adminSid, 'SUSPENDED')          /* the scope moves on */
stale = uk~adminDispatch(console, adminSid, 'suspend', msg('workspaceContext', ctx))
stillActive = uk~signin~accountState(u1~ACCOUNT) = 'ACTIVE'
x = uk~adminShowAccounts(console, adminSid, 'ACTIVE')
x = console~select(.array~of(refU1, refU2))
ctx = console~workspaceContext('ACCOUNTS')
forged = msg('workspaceContext', ctx)
forged['refs'] = .CmZoneAuthority~companyObject('yy')                /* client refs are ignored */
done = uk~adminDispatch(console, adminSid, 'suspend', forged)
nowSusp = uk~signin~accountState(u1~ACCOUNT) = 'SUSPENDED' & uk~signin~accountState(u2~ACCOUNT) = 'SUSPENDED' & uk~signin~accountState(yyBoss~ACCOUNT) = 'ACTIVE'
reuse = uk~adminDispatch(console, adminSid, 'resume', msg('workspaceContext', ctx))   /* result not republished: still current */
x = uk~adminShowAccounts(console, adminSid, 'ACTIVE')                                 /* republished: the old context is stale */
stale2 = uk~adminDispatch(console, adminSid, 'suspend', msg('workspaceContext', ctx))
ok = stale~code = 'WORKSPACE_CONTEXT_STALE' & stillActive & done~ok & nowSusp & reuse~ok & stale2~code = 'WORKSPACE_CONTEXT_STALE' & uk~signin~accountState(u1~ACCOUNT) = 'ACTIVE'
call report 'AD11', ok, stale~code stillActive done~code nowSusp reuse~code stale2~code

/* ---- AD12: USER and READONLY for the company's own accounts ---- */
x = uk~adminShowAccounts(console, adminSid, 'ACTIVE')
r12a = uk~adminDispatch(console, adminSid, 'bind', msg2('ref', refU1, 'role', 'READONLY'))
roles1 = uk~authority~rolesOf(u1~ACCOUNT)
r12b = uk~adminDispatch(console, adminSid, 'bind', msg2('ref', .ShCornerman~accountRef(yyBoss~ACCOUNT), 'role', 'USER'))
r12c = uk~adminDispatch(console, adminSid, 'bind', msg2('ref', refU2, 'role', 'CORNERMAN.COMPANY.ADMIN'))
r12d = uk~adminDispatch(console, adminSid, 'revoke', msg2('ref', refU1, 'role', 'READONLY'))
r12e = uk~adminDispatch(console, adminSid, 'bind', msg2('ref', refU1, 'role', 'USER'))
ok = r12a~code = 'BOUND' & roles1 = 'CORNERMAN.USER.READONLY' & r12b~code = 'UNKNOWN_ACCOUNT' & r12c~code = 'ROLE_REFUSED' & \ad~isAdmin(u2) & r12d~code = 'REVOKED' & r12e~code = 'BOUND' & uk~authority~rolesOf(u1~ACCOUNT) = 'CORNERMAN.USER'
call report 'AD12', ok, r12a~code roles1 r12b~code r12c~code r12d~code r12e~code

/* ---- AD08: the timeline: facts, never matched text ---- */
ps = uk~policyStoreForTests
x = ps~addEvent('SOVEREIGN_DATA', 'zz', u1~ACCOUNT, 'sleeperhold.slot.store', 'basis=DETECTED categories=PERSONAL counts=2 hops=US text=Zelda', '2026-12-07T20:00:00Z')
x = ps~addEvent('POLICY_OVERRIDE', 'zz', u1~ACCOUNT, 'sleeperhold.hold.check', 'rule=FORBID CV basis=USER ref=R1', '2026-12-07T20:01:00Z')
x = ps~addEvent('FRONTED_JOB', 'zz', u1~ACCOUNT, 'fronted', 'counts=40 basis=CONFIRMED', '2026-12-07T20:02:00Z')
x = ps~addEvent('SOVEREIGN_DATA', 'yy', yyBoss~ACCOUNT, 'sleeperhold.slot.store', 'basis=DETECTED', '2026-12-07T20:03:00Z')
t8 = uk~adminShowEvents(console, adminSid)
kinds = ''
leak8 = 0
do en over console~timeline
  if \en~isA(.WireUIEvidenceEntry) then leak8 = leak8 + 1
  kinds = kinds en~eventType
end
ok = t8~ok & wordpos('SOVEREIGN_DATA', kinds) > 0 & wordpos('POLICY_OVERRIDE', kinds) > 0 & wordpos('FRONTED_JOB', kinds) > 0 & wordpos('ADMIN_ACTION', kinds) > 0 & leak8 = 0
sov = 0
do en over console~timeline
  if en~eventType = 'SOVEREIGN_DATA' then sov = sov + 1
  text = wireText(en~asWire)
  if text~pos('Zelda') > 0 | text~pos(u1~ACCOUNT) > 0 | text~pos(yyBoss~ACCOUNT) > 0 then leak8 = leak8 + 1
end
ok = ok & sov = 1 & leak8 = 0
call report 'AD08', ok, t8~code kinds~space~left(80) sov leak8

/* ---- AD09: summaries export through a one-use ticket ---- */
x = ps~addSummary('zz', u1~ACCOUNT, 'c1', 'anthropic', 'claude', 'zz summary one', '2026-12-07T20:00:00Z')
x = ps~addSummary('yy', yyBoss~ACCOUNT, 'c2', 'openai', 'gpt', 'yy private summary', '2026-12-07T20:00:00Z')
t9 = uk~adminDispatch(console, adminSid, 'summaries', msg0())
g9 = .nil; g9b = .nil
if t9~ok then do
  g9 = get(uk, t9~value['url'], adminSid)
  g9b = get(uk, t9~value['url'], adminSid)
end
ok = t9~code = 'DOWNLOAD_TICKET'
if ok then ok = g9~status = 200 & g9~body~pos('TESTIMONY') > 0 & g9~body~pos('zz summary one') > 0 & g9~body~pos('yy private') = 0 & g9b~status = 404
call report 'AD09', ok, t9~code

/* ---- AD10: the company surface reads no tenant content ---- */
surfaceText = src~substr(src~pos('::class CmCompanySurface'))
hits = .SourceAdmission~inspectSource(surfaceText, 'SURFACE')
reach = 0
do w over .array~of('fronted', 'slot', 'vault', 'oauth', 'hold', 'mapping', 'token')
  if surfaceText~lower~pos(w) > 0 then reach = reach + 1
end
calls = 0
do line over surfaceText~makeArray('0a'x)
  if line~pos('service~') > 0 then if line~pos('service~admin') = 0 then calls = calls + 1
end
call report 'AD10', hits~items = 0 & reach = 0 & calls = 0, hits~makeString('L', ',') reach calls

/* ---- AD13: an ADMIN_ACTION event with digests, and the kit's record ---- */
evs = ps~events('ADMIN_ACTION')
okEv = evs~items >= 4
idsInDetail = 0
do r over evs
  if r['DETAIL']~pos('admin=A') = 0 then okEv = 0
  do a over .array~of(boss, u1, u2)
    if r['DETAIL']~pos(a~ACCOUNT) > 0 then idsInDetail = idsInDetail + 1
  end
end
last = ad~auditEvents
call report 'AD13', okEv & idsInDetail = 0 & last[last~items]['CLASS'] = 'CMCOMPANYSURFACE', evs~items idsInDetail

/* ---- ZN03: domain, role and binding countries ---- */
roleRows = sqlRows(ukCfg~ROOT || sep || 'admin_roles.sqlite', 'SELECT zone FROM role_binding WHERE revoked_at = ''''')
zones3 = ''
do r over roleRows
  zones3 = zones3 r['ZONE']
end
wide = ad~config~bindRole('DWIDE', .CmAuthority~principalOf(u2~ACCOUNT), .CmAdminAuthority~ROLE, 'COMPANY:ZZ', .DateTime~new, .nil, 'TEST', 'GLOBAL')
ok = ad~zones~zoneFile~nodeZoneCountries = .StorageZoneCountries~euUk & ad~zones~zoneFile~roles['CORNERMAN.COMPANY.ADMIN'] = .StorageZoneCountries~euUk & wordpos('GB', zones3) > 0 & wordpos('US', zones3) = 0 & \wide
call report 'ZN03', ok, zones3 wide

/* ---- ZN04: the client is the company's RECIPIENT ---- */
rec = ad~zones~zoneBook~endpoint('RECIPIENT:COMPANY:ZZ')
ok = rec \== .nil & b3 = 'NO_RECIPIENTS' & ad~zones~zoneBook~endpoint('RECIPIENT:COMPANY:NN') == .nil
if ok then ok = rec~countries = 'GB'
call report 'ZN04', ok, b3

/* ---- ZN05: the company record is digest-bound to its policy file ---- */
pol = uk~policyFor('boss@zz.example')
p5 = ad~zones~zoneBook~policy(.CmZoneRef~new(.CmZoneAuthority~companyObject('zz'), pol~digest))
ing = ad~session(adminSid)
q5 = ing~query('accounts', msg0f('filter', ''))
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Surgery Ltd', 'VERSION=2', 'DOMAINS=zz.example', 'SUMMARIES=REQUIRED', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=US')
x = uk~reloadPolicies
i5 = ing~invoke('accounts', msg0f('filter', ''))
old5 = ad~zones~zoneBook~policy(.CmZoneRef~new(.CmZoneAuthority~companyObject('zz'), pol~digest))
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Surgery Ltd', 'VERSION=3', 'DOMAINS=zz.example', 'SUMMARIES=REQUIRED', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')
x = uk~reloadPolicies
i5b = ing~invoke('accounts', msg0f('filter', ''))
ok = p5 \== .nil & q5~ok & i5~code = 'ZONE_DENIED' & old5 == .nil & i5b~ok
call report 'ZN05', ok, (p5 \== .nil) q5~code i5~code (old5 == .nil) i5b~code

/* ---- ZN06: a provider outside the data's countries ---- */
prov = .ShCornerman~new(provCfg, mailer, transport, clock)
pSid = signIn(prov, mailer, 'boss@zz.example')
r6 = zonalTry(prov, pSid, 'boss@zz.example')
call report 'ZN06', r6 = 'ZONE_DENIED', r6

/* ---- ZN07: empty intersections ---- */
us = .ShCornerman~new(usCfg, mailer, transport, clock)
usSid = signIn(us, mailer, 'boss@zz.example')
r7a = zonalTry(us, usSid, 'boss@zz.example')                  /* GB binding, UKEU data, US node */
yyCred = enrol(uk, yySid)
x = uk~adminElevate(codeAt(yyCred, clock), yySid)
yyConsole = uk~adminConsole(yySid)
r7b = uk~adminShowAccounts(yyConsole, yySid)~code                /* yy's client is US, its data UKEU */
ok = r7a = 'ZONE_DENIED' & r7b = 'ZONE_DENIED'
call report 'ZN07', ok, r7a r7b

/* ---- ZN08: expiry, suspension, quarantine ---- */
book = ad~zones~zoneBook
book~suspend
r8a = uk~adminShowAccounts(console, adminSid)~code
book~resume
r8bR = uk~adminShowAccounts(console, adminSid)
r8b = r8bR~code
book~putEndpoint(.StorageZoneEndpoint~new('NODE:london1', 'GB', 'expired evidence', .DateTime~new~ticks - 1))
r8c = uk~adminShowAccounts(console, adminSid)~code
book~quarantine
r8d = uk~adminShowAccounts(console, adminSid)~code
ok = r8a = 'ZONE_DENIED' & r8bR~ok & r8c = 'ZONE_DENIED' & r8d = 'ZONE_DENIED'
call report 'ZN08', ok, r8a r8b r8c r8d

/* ---- ZN09: audited by the kit, logged by the service, no secrets ---- */
last = ad~auditEvents
stage = last[last~items]['STAGE']
logText = .stream~new(ukCfg~LOGS || sep || 'cornerman.log')~arrayIn~makeString('L', ' ')
secretsInLog = logText~pos(adminSid) + logText~pos(code5) + logText~pos(secret)
call report 'ZN09', stage = 'ZONE_ADMISSION' & logText~pos('admin accounts code ZONE_DENIED') > 0 & secretsInLog = 0, stage secretsInLog

/* restart with a sound book for the last expectations */
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
ad = uk~adminAuthority
console = uk~adminConsole(adminSid)
/* elevation lives in the process: a restart asks for a code again */
clock~fixed = clock~fixed + .TimeSpan~new(0, 0, 31)
x = uk~adminElevate(codeAt(cred, clock), adminSid)

/* ---- AD03: an elevated session whose admin role is gone ---- */
x = uk~revokeAdmin(boss~ACCOUNT)
codes3 = ''
do a over .array~of('accounts', 'events', 'summaries', 'suspend', 'resume', 'bind', 'revoke')
  m = msg2('ref', refU1, 'role', 'USER'); m['detail']['filter'] = ''; m['detail']['kind'] = ''
  codes3 = codes3 ad~session(adminSid)~invoke(a, detailFor(a))~code
end
/* dev9: the doors' configuration with the company surface mapped into the
   web scope (CmAuthority~probe; the dev6 dispatcher is gone) */
d3 = uk~authority~probe(.CmRoles~WEB, 'wire', 'x', 'COMPANY', 'ACCOUNTS')~session(adminSid, 'wire')~invoke('x', .directory~new)
ok = codes3~space = 'METHOD_DENIED METHOD_DENIED METHOD_DENIED METHOD_DENIED METHOD_DENIED METHOD_DENIED METHOD_DENIED' & d3~code \== 'SECURED_ACTION_HANDLED'
call report 'AD03', ok, codes3~space d3~code

/* ---- AD14: suspended, revoked, or out of the company ---- */
x = uk~bindAdmin('boss@zz.example', 'zz')
c14aR = uk~adminShowAccounts(console, adminSid)
c14a = c14aR~code
x = uk~suspendAccount(boss~ACCOUNT)
c14b = uk~adminShowAccounts(console, adminSid)~code
x = uk~resumeAccount(boss~ACCOUNT)
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Surgery Ltd', 'VERSION=4', 'DOMAINS=zz-new.example', 'SUMMARIES=REQUIRED', 'ZONE.PERSONAL=UKEU', 'RECIPIENTS=GB')
x = uk~reloadPolicies
c14c = uk~adminShowAccounts(console, adminSid)~code
ok = c14aR~ok & c14b \== 'ACCOUNTS' & c14c \== 'ACCOUNTS'
call report 'AD14', ok, c14a c14b c14c

/* ---- ZN02: no sound zone file, no admin scope ---- */
info = ''
ok2 = 1
do variant over .array~of('NOKEY', 'BADMAC', 'COUNTRY', 'UNDATED')
  c = config('z' || variant~lower, 'role=MAIN epoch=1 main=london9', 'london9', 'UKEU')
  call zoneFile c, 'NODE:london9 PROVIDER:p9 WORKSPACE:w9 ROUTE:r9 UKEU', 'GB', 'GB', later, variant
  n = .ShCornerman~new(c, mailer, transport, clock)
  nSid = signIn(n, mailer, 'boss@zz-new.example')
  r = n~adminShowAccounts(n~adminConsole(nSid), nSid)~code
  info = info variant || '=' || r
  if n~adminReady | r \== 'AUTHORITY_UNAVAILABLE' then ok2 = 0
end
call report 'ZN02', ok2, info

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
zonalTry: procedure expose mailer clock
  /* bind an admin on a node, enrol, elevate, try the accounts list */
  use arg svc, sid, address
  b = svc~bindAdmin(address, 'zz')
  if b \== 'BOUND' then return 'BIND_' || b
  cred = enrol(svc, sid)
  x = svc~adminElevate(codeAt(cred, clock), sid)
  c = svc~adminConsole(sid)
  return svc~adminShowAccounts(c, sid)~code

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

config:
  use arg name, roleLine, nodeName, zoneName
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
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"keys"/oauth.key' '"keys"/vault.key' '"keys"/zone.key' '"c~SECRETS"/'"
  return c

zoneFile:
  /* the zone file a node's operator would sign */
  use arg c, thisLine, nodeCountries, providerCountries, expiry, variant
  parse var thisLine node provider workspace route .
  body = .array~of('CORNERMAN-ZONE-BOOK 1', 'ZONE UKEU EUUK', 'ZONE US GLOBAL', 'ROLE CORNERMAN.COMPANY.ADMIN EUUK', 'THIS' thisLine)
  /* dev9: the doors' lines (tests/doors readings) */
  do l over .array~of('ROLE CORNERMAN.USER GLOBAL', 'ROLE CORNERMAN.USER.READONLY GLOBAL', 'DOMAIN CORNERMAN.MCP GLOBAL', 'DOMAIN CORNERMAN.WEB GLOBAL')
    body~append(l)
  end
  nodeExp = expiry
  if variant = 'UNDATED' then nodeExp = 0
  body~append('ENDPOINT' node nodeCountries nodeExp 'hosting contract')
  body~append('ENDPOINT' provider providerCountries expiry 'provider contract')
  body~append('ENDPOINT' workspace nodeCountries expiry 'volume on the node')
  ctry = nodeCountries
  if variant = 'COUNTRY' then ctry = 'XQ'
  body~append('ENDPOINT' route ctry expiry 'TLS to the node')
  body~append('ENDPOINT RECIPIENT:UNDECLARED ANY' expiry 'no attested location')
  body~append('ENDPOINT RECIPIENT:CLIENT:client.example.com GB' expiry 'test OAuth client')
  mac = .CmZoneFile~sign(zoneKey, body)
  if variant = 'BADMAC' then mac = 'MAC' copies('0', 128)
  body~append(mac)
  call writeLines c~SECRETS || sep || 'zone.book', body
  if variant = 'NOKEY' then call SysFileDelete c~SECRETS || sep || 'zone.key'
  return

confLines: procedure
  use arg c
  out = .array~new
  do k over .array~of('ROOT', 'SECRETS', 'LOGS', 'ROLEFILE', 'SNAPSHOTS', 'POLICIES', 'NODE', 'ZONE', 'HOLDPKG', 'SERVICEPKG', 'BRIDGE')
    out~append(k~lower || '=' || c[k])
  end
  return out

refOf: procedure
  use arg console, address
  do r over console~rows
    if r['address'] = address then return r['ref']
  end
  return ''

msg: procedure
  use arg k, v
  d = .directory~new
  d[k] = v
  m = .directory~new
  m['detail'] = d
  return m

msg2: procedure
  use arg k1, v1, k2, v2
  d = .directory~new
  d[k1] = v1
  d[k2] = v2
  m = .directory~new
  m['detail'] = d
  return m

msg0: procedure
  m = .directory~new
  m['detail'] = .directory~new
  return m

msg0f: procedure
  use arg k, v
  d = .directory~new
  d[k] = v
  return d

detailFor: procedure expose refU1
  use arg a
  d = .directory~new
  select
    when a = 'accounts' then d['filter'] = ''
    when a = 'events' then d['kind'] = ''
    when a = 'suspend' | a = 'resume' then d['refs'] = refU1
    when a = 'bind' | a = 'revoke' then do
      d['ref'] = refU1
      d['role'] = 'USER'
    end
    otherwise nop
  end
  return d

sortWords: procedure
  use arg t
  a = t~space~makeArray(' ')
  a~sort
  return a~makeString('L', ' ')

wireText: procedure
  use arg t
  out = ''
  do k over t~allIndexes
    v = t[k]
    if v~isA(.Collection) then out = out k wireText(v)
    else out = out k v~string
  end
  return out

get: procedure
  use arg svc, url, sid
  h = .directory~new
  h['cookie'] = 'cm_session=' || sid
  return .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('GET', url, url, '', 'HTTP/1.1', h, '', .true))

ring: procedure
  r = .CryptoMacKeyRing~new
  r~addKey('probe', '0f1e2d3c4b5a69788796a5b4c3d2e1f0')
  return r

sqlRows: procedure
  use arg f, sql
  s = .RexxSqlSqliteSession~open(f)
  r = s~execute(sql)
  s~close
  return r~rows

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

mkdir: procedure
  use arg d
  address system "mkdir -p '"d"'"
  return

grepDir: procedure
  use arg dir, needle
  if \.File~new(dir)~exists then return 0
  tmp = SysTempFileName('/tmp/cm_needle_????????')
  call writeLines tmp, .array~of(needle)
  address system 'grep -r -l -a -F -f "'tmp'" "'dir'" > "'tmp'.out" 2>/dev/null'
  n = .stream~new(tmp || '.out')~arrayIn~items
  call SysFileDelete tmp
  call SysFileDelete tmp || '.out'
  return n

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

::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "SourceAdmission.cls"
::requires "TotpAuthenticator.cls"
