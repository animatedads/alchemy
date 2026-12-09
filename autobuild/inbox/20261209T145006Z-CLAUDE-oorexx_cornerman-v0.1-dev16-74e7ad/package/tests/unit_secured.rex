/* unit_secured.rex -- dev6, the front doors through roles and the Security
 * Manager, against the sealed expectations CS01-CS18 in
 * tests/secured/expected.txt (REQ-00008323). CS17 is reported by
 * run_tests.sh from the earlier batteries.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-07.
 * Usage: rexx tests/with_crypto.rex tests/unit_secured.rex WORKDIR HOLDPKG BRIDGE
 * A US main (newyork1), its spare (london2) restored from main's snapshot,
 * a UKEU node (london1) for the tenant move, and two nodes each missing one
 * door key. The OAuth, statement, transfer and door keys are test keys made
 * in scratch and deleted with it.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPath bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPath, 1) \= sep then holdPath = holdPath || sep
numeric digits 20
ISS = 'https://cornerman.rasenfalcon.com'
RES = ISS || '/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'
CID2 = 'https://other.example.com/oauth/client.json'
RURI = 'https://client.example.com/callback'
RURI2 = 'https://other.example.com/callback'

keys = work || 'keys'
address system "mkdir -p '"keys"'"
x = .ShKeyVault~writeMasterFile(keys || sep || 'oauth.key')
x = .ShKeyVault~writeMasterFile(keys || sep || 'statement.key')
x = .ShKeyVault~writeMasterFile(keys || sep || 'transfer.key')
pdir = work || 'policies'
address system "mkdir -p '"pdir"'"

mainCfg = config('main', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US')
spareCfg = config('spare', 'role=MAIN epoch=2 main=london2', 'london2', 'US')
ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', 'UKEU')
noAttrCfg = config('noattr', 'role=MAIN epoch=1 main=newyork2', 'newyork2', 'US')
noAccessCfg = config('noaccess', 'role=MAIN epoch=1 main=newyork3', 'newyork3', 'US')
call SysFileDelete noAttrCfg~SECRETS || sep || 'attribution.key'
call SysFileDelete noAccessCfg~SECRETS || sep || 'access.key'
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 7, 17, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Example MCP Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
fetch~put(CID2, 200, '{"client_id":"' || CID2 || '","client_name":"Other Client","redirect_uris":["' || RURI2 || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
verifier = 'v' || copies('A1b2C3d4', 6)

main = .ShCornerman~new(mainCfg, mailer, transport, clock)
main~oauth~fetcher = fetch
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
uk~oauth~fetcher = fetch
main~peer = .ShLocalPeer~new(uk)
uk~peer = .ShLocalPeer~new(main)
au = main~authority

/* accounts: tom (USER), rita (made read-only), eve (bound to tom's tenant) */
sid = signIn(main, mailer, 'tom@example.test')
acc = main~signin~resolve(sid)
at = token(main, sid, CID, RURI)
ritaSid = signIn(main, mailer, 'rita@example.test')
rita = main~signin~resolve(ritaSid)
ritaAt = token(main, ritaSid, CID, RURI)
eveSid = signIn(main, mailer, 'eve@example.test')
eve = main~signin~resolve(eveSid)
eveAt = token(main, eveSid, CID, RURI)

/* CS13 (first half): bound at creation, once, to its own tenant */
b13 = main~roleStore~bindingsOf(.CmAuthority~principalOf(acc~ACCOUNT))
ok13a = b13~items = 1
if ok13a then ok13a = b13[1]['ROLE'] = 'CORNERMAN.USER' & b13[1]['SCOPE'] = 'TENANT:' || acc~TENANT~upper & b13[1]['REVOKED_AT'] = ''

/* CS01: an MCP tool call reaches one PROTECTED method of tom's tenant surface */
n0 = au~mcpDoor~auditEvents~items
s1 = main~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'basket', 'name', 'basketwidget'), hdr(at), , 'anthropic/us')
r1 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at), , 'anthropic/us')
ev = au~mcpDoor~auditEvents
e1 = ev[ev~items]
ok = s1~isA(.WireUIResult) & r1~isA(.WireUIResult) & ev~items = n0 + 2
if ok then ok = s1~ok & r1~ok & themes(mainCfg, acc~TENANT) = 1
if ok then ok = e1['CLASS'] = 'CMTENANTSURFACE' & e1['METHOD'] = 'SLOTSEARCH' & e1['DOMAIN'] = 'CORNERMAN.MCP' & e1['PRINCIPAL'] = .CmAuthority~principalOf(acc~ACCOUNT) & e1['ALLOWED'] = 1
call report 'CS01', ok, s1~string r1~string e1~string

/* CS02: the user channel, in the web scope, on tom's user-channel surface */
w0 = au~webDoor~auditEvents~items
u1 = main~acknowledgePolicy(copies('0', 64), sid)
u2 = main~overridePolicy('RNOSUCHREF', sid)
u3 = main~frontedUploadPage('JNOSUCHJOB', sid)
u4 = main~confirmOpinion('QNOSUCHQUOTE', sid)
u5 = main~revokeClient('https://nobody.example.com/c.json', sid)
wev = au~webDoor~auditEvents
methods = ''
ok = wev~items = w0 + 5
if ok then do i = w0 + 1 to wev~items
  e = wev[i]
  methods = methods e['METHOD']
  if e['CLASS'] <> 'CMUSERSURFACE' | e['DOMAIN'] <> 'CORNERMAN.WEB' | e['ALLOWED'] <> 1 | e['PRINCIPAL'] <> .CmAuthority~principalOf(acc~ACCOUNT) then ok = 0
end
ok = ok & methods~space = 'POLICYACKNOWLEDGE POLICYOVERRIDE FRONTEDUPLOADPAGE OPINIONCONFIRM OAUTHREVOKECLIENT'
ok = ok & u1~code = 'NO_POLICY' & u2~code = 'UNKNOWN_REFERENCE' & u3~code = 'REFER' & u5~code = 'REVOKED'
call report 'CS02', ok, u1~code u2~code u3~code u4~code u5~code methods

/* CS03: names outside the action map */
n0 = au~mcpDoor~auditEvents~items
c3a = au~gateway~mcp('SLEEPERHOLD.SLOT.DROP', args('text', 'x'), tokenOf(at))
/* dev9: through the doors' sealed ingresses (the dev6 dispatcher is gone) */
c3b = au~gateway~mcpSession(tokenOf(at))~invoke('SLOTSEARCH', args('text', 'x'))
c3c = au~gateway~webSession(sid)~invoke('POLICYACKNOWLEDGE', args('sha256', 'x'))
c3d = au~gateway~mcpSession(tokenOf(at))~invoke('POLICY.ACKNOWLEDGE', args('sha256', 'x'))
ok = c3a~code = 'UNKNOWN_ACTION' & c3b~code = 'UNKNOWN_ACTION' & c3c~code = 'UNKNOWN_ACTION' & c3d~code = 'UNKNOWN_ACTION' & au~mcpDoor~auditEvents~items = n0
call report 'CS03', ok, c3a~code c3b~code c3c~code c3d~code

/* CS04: the drop test: read-only rita cannot store, can search */
x = au~revokeUser(rita~ACCOUNT)
x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
t0 = themes(mainCfg, rita~TENANT)
d4 = main~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'drop', 'name', 'dropme'), hdr(ritaAt))
s4 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'dropme'), hdr(ritaAt))
ok = d4~code = 'METHOD_DENIED' & s4~ok & themes(mainCfg, rita~TENANT) = t0
call report 'CS04', ok, d4~code s4~code t0 themes(mainCfg, rita~TENANT)

/* CS05: eve's only binding names tom's tenant: nothing on her own surfaces */
x = au~revokeUser(eve~ACCOUNT)
x = au~bindUser(eve~ACCOUNT, acc~TENANT)
e5a = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(eveAt))
e5b = main~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'evil', 'name', 'evil'), hdr(eveAt))
e5c = main~acknowledgePolicy(copies('0', 64), eveSid)
e5d = main~frontedUploadPage('J1', eveSid)
ok = e5a~code = 'METHOD_DENIED' & e5b~code = 'METHOD_DENIED' & e5c~code = 'METHOD_DENIED' & e5d~code = 'METHOD_DENIED' & themes(mainCfg, acc~TENANT) = 1
call report 'CS05', ok, e5a~code e5b~code e5c~code e5d~code

/* CS06: the user-channel surface mapped into the MCP scope */
/* dev9: the same configuration with one user-channel action mapped into
   the MCP scope (CmAuthority~mcpProbe) */
d6 = au~mcpProbe('ack', 'POLICYACKNOWLEDGE')~session(tokenOf(at), 'mcp')
c6a = d6~invoke('ack', .directory~new)
f6 = au~doorFields(.CmRoles~MCP, 'SLEEPERHOLD.SLOT.SEARCH')
d6s = .directory~new
do f over f6
  d6s[f] = ''
end
d6s['text'] = 'basketwidget'
c6b = d6~invoke('SLEEPERHOLD.SLOT.SEARCH', d6s)
ok = c6a~code = 'METHOD_DENIED' & c6b~code = 'SECURED_ACTION_HANDLED'
call report 'CS06', ok, c6a~code c6b~code

/* CS07: revoke, then bind again */
x = au~revokeUser(acc~ACCOUNT)
t0 = themes(mainCfg, acc~TENANT)
r7a = main~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'late', 'name', 'latecomer'), hdr(at))
r7b = main~acknowledgePolicy(copies('0', 64), sid)
t1 = themes(mainCfg, acc~TENANT)
x = au~bindUser(acc~ACCOUNT, acc~TENANT)
r7c = main~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'late', 'name', 'latecomer'), hdr(at))
ok = r7a~code = 'METHOD_DENIED' & r7b~code = 'METHOD_DENIED' & t1 = t0 & r7c~ok & themes(mainCfg, acc~TENANT) = t0 + 1
call report 'CS07', ok, r7a~code r7b~code t0 t1 r7c~code

/* CS08: suspended on both doors, resumed */
x = main~suspendAccount(acc~ACCOUNT)
r8a = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at))
r8b = main~acknowledgePolicy(copies('0', 64), sid)
x = main~resumeAccount(acc~ACCOUNT)
r8c = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at))
r8d = main~acknowledgePolicy(copies('0', 64), sid)
ok = r8a~code = 'ACCESS_DENIED' & r8b~code = 'ACCESS_DENIED' & r8c~ok & r8d~code = 'NO_POLICY'
call report 'CS08', ok, r8a~code r8b~code r8c~code r8d~code

/* CS09: one-use tickets for the four sensitive methods */
at2 = token(main, sid, CID2, RURI2)          /* a second client to revoke */
gw = au~gateway
detail = .directory~new
detail['OPINION.CONFIRM'] = args('quoteId', 'QNOSUCHQUOTE')
detail['POLICY.OVERRIDE'] = args('callRef', 'RNOSUCHREF')
detail['FRONTED.DOWNLOADTICKET'] = args('jobId', 'JNOSUCHJOB')
detail['OAUTH.REVOKECLIENT'] = args('clientId', CID2)
ok = 1
info = ''
do a over .array~of('OPINION.CONFIRM', 'POLICY.OVERRIDE', 'FRONTED.DOWNLOADTICKET', 'OAUTH.REVOKECLIENT')
  w0 = au~webDoor~auditEvents~items
  none = gw~web(a, detail[a], sid)
  forged = gw~web(a, detail[a], sid, copies('A', 64))
  eveTicket = au~mintTicket(eveSid, a)
  theirs = gw~web(a, detail[a], sid, eveTicket)
  other = au~mintTicket(sid, 'POLICY.OVERRIDE')
  wrongMethod = .true
  if a <> 'POLICY.OVERRIDE' then wrongMethod = gw~web(a, detail[a], sid, other)~code = 'CAPABILITY_REQUIRED'
  t = au~mintTicket(sid, a)
  once = gw~web(a, detail[a], sid, t)
  again = gw~web(a, detail[a], sid, t)
  ran = au~webDoor~auditEvents~items - w0
  info = info a~left(8) none~code once~code again~code ran
  if none~code <> 'CAPABILITY_REQUIRED' | forged~code <> 'CAPABILITY_REQUIRED' | theirs~code <> 'CAPABILITY_REQUIRED' | \wrongMethod then ok = 0
  if once~code = 'CAPABILITY_REQUIRED' | again~code <> 'CAPABILITY_REQUIRED' | ran <> 1 then ok = 0
  if a = 'OAUTH.REVOKECLIENT' then if once~code <> 'REVOKED' | once~value['grantsRevoked'] <> 1 then ok = 0
end
z9 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(at2))
ok = ok & z9~isA(.directory)
call report 'CS09', ok, info

/* CS10: the gateway package is locked; the service checked at start */
probe = .CmTenantSurface~new(.AlchemyMacSealer~new(ring()), .AlchemyCapabilityAuthority~new(ring()), main, acc)
t0 = themes(mainCfg, acc~TENANT)
code10 = ''
signal on syntax name locked10
x = gw~lockProbe(probe)
code10 = 'REACHED'
signal after10
locked10:
code10 = condition('O')['CODE']
after10:
signal off syntax
ok = code10 = '98.948' & au~lockVerified & logHas(mainCfg, 'gateway lock verified') & themes(mainCfg, acc~TENANT) = t0
call report 'CS10', ok, code10 au~lockVerified

/* CS11: SECURE_READY surfaces; a public business method refused */
sealer = .AlchemyMacSealer~new(ring())
capa = .AlchemyCapabilityAuthority~new(ring())
okT = .AlchemyAdoptionVerifier~verify(.CmTenantSurface~new(sealer, capa, main, acc), 'SECURE_READY')~ok
okU = .AlchemyAdoptionVerifier~verify(.CmUserSurface~new(sealer, capa, main, acc), 'SECURE_READY')~ok
bad = ''
signal on syntax name refused11
x = .SecuredSurfaceRegistry~new~admit('BAD', .LeakySurface~new(sealer, capa, main, acc), 'TENANT:X', .array~of('SLOTSEARCH'))
bad = 'ADMITTED'
signal after11
refused11:
bad = condition('O')['CODE']
after11:
signal off syntax
call report 'CS11', okT & okU & bad = '98.948', okT okU bad

/* CS12: source admission */
gwHits = .SourceAdmission~inspectSource(fileText(here || 'CornermanGateway.cls'), 'GATEWAY', .array~of('CMTENANTSURFACE', 'CMUSERSURFACE'))
sfHits = .SourceAdmission~inspectSource(fileText(here || 'CornermanSurfaces.cls'), 'SURFACE')
canary = .SourceAdmission~inspectSource('x = .CmTenantSurface~new; return x~sendWith(m, a)', 'GATEWAY', .array~of('CMTENANTSURFACE'))
call report 'CS12', gwHits~items = 0 & sfHits~items = 0 & canary~items = 2, gwHits~makeString('L', ',') sfHits~makeString('L', ',') canary~items

/* CS13 (second half): a restart, and the snapshot restored on the spare */
main = .ShCornerman~new(mainCfg, mailer, transport, clock)
main~oauth~fetcher = fetch
main~peer = .ShLocalPeer~new(uk)
uk~peer = .ShLocalPeer~new(main)
au = main~authority
p13 = .CmAuthority~principalOf(acc~ACCOUNT)
live13 = 0
do row over main~roleStore~bindingsOf(p13)
  if row['REVOKED_AT'] = '' then live13 = live13 + 1
end
r13a = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at))
snap = work || 'snap13.cmar'
x = main~snapshot(snap)
spare = .ShCornerman~new(spareCfg, mailer, transport, clock)
x13 = spare~restore(snap)
live13s = 0
do row over spare~roleStore~bindingsOf(p13)
  if row['REVOKED_AT'] = '' then live13s = live13s + 1
end
r13b = spare~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at))
ok = ok13a & live13 = 1 & r13a~ok & x13 = 'OK' & live13s = 1 & r13b~isA(.WireUIResult)
if ok then ok = r13b~ok & spare~authority~mcpDoor~auditEvents~items = 1
call report 'CS13', ok, ok13a live13 r13a~code x13 live13s r13b~string

/* CS14: a tenant moved into its zone: no binding left behind, one at the zone node */
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU')
zSid = signIn(main, mailer, 'zed@zz.example')
zAcc = main~signin~resolve(zSid)
zat = token(main, zSid, CID, RURI)
zp = .CmAuthority~principalOf(zAcc~ACCOUNT)
before14 = main~roleStore~bindingsOf(zp)~items
retained = mainCfg~SNAPSHOTS || sep || 'retained.cmar'
address system "mkdir -p '"mainCfg~SNAPSHOTS"'"
x = main~snapshot(retained)
inSnapBefore = snapRoleRows(retained, zp)
x = main~reloadPolicies
x = uk~reloadPolicies
z1 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(zat))
moved = ''
if z1~isA(.WireUIResult) then if z1~value \== .nil then moved = z1~value['moved']
after14 = main~roleStore~bindingsOf(zp)~items
inSnapAfter = snapRoleRows(retained, zp)
ukRows = uk~roleStore~bindingsOf(zp)
ok = before14 = 1 & inSnapBefore = 1 & moved = 'MOVED' & after14 = 0 & inSnapAfter = 0 & ukRows~items = 1 & grepDir(mainCfg~ROOT, zp) = 0
if ok then ok = ukRows[1]['ROLE'] = 'CORNERMAN.USER' & ukRows[1]['SCOPE'] = 'TENANT:' || zAcc~TENANT~upper
call report 'CS14', ok, before14 inSnapBefore moved after14 inSnapAfter ukRows~items

/* CS15: a node without one of the door keys */
okNodes = 1
info = ''
do c over .array~of(noAttrCfg, noAccessCfg)
  nk = .ShCornerman~new(c, mailer, transport, clock)
  nk~oauth~fetcher = fetch
  nkSid = signIn(nk, mailer, 'nk@example.test')
  nkAt = token(nk, nkSid, CID, RURI)
  nkAcc = nk~signin~resolve(nkSid)
  m15 = nk~mcpCall('SLEEPERHOLD.SLOT.STORE', args('kind', 'theme', 'themeId', 'nk', 'name', 'nokey'), hdr(nkAt))
  w15 = nk~acknowledgePolicy(copies('0', 64), nkSid)
  info = info m15~string w15~code
  if \m15~isA(.WireUIResult) then okNodes = 0
  else if m15~code <> 'AUTHORITY_UNAVAILABLE' | w15~code <> 'AUTHORITY_UNAVAILABLE' then okNodes = 0
  if nk~doorsReady | nk~health~pos('role=MAIN') = 0 | themes(c, nkAcc~TENANT) > 0 then okNodes = 0
  if \logHas(c, 'front doors AUTHORITY_UNAVAILABLE') then okNodes = 0
end
call report 'CS15', okNodes, info

/* CS16: one audit record per call, no argument values; the service log carries it */
n0 = au~mcpDoor~auditEvents~items
needle = 'zebracrossing' || random(100000, 999999)
r16 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', needle), hdr(at))
ev = au~mcpDoor~auditEvents
ok = ev~items = n0 + 1 & r16~ok
if ok then do
  e = ev[ev~items]
  do k over .array~of('PRINCIPAL', 'DOMAIN', 'CLASS', 'METHOD', 'OBJECT', 'ALLOWED', 'POLICY', 'CATALOGUE', 'EPOCH')
    if \e~hasIndex(k) then ok = 0
  end
  if e~hasIndex('ARGUMENTS') then ok = 0
  if ok then ok = e['POLICY']~length = 64 & e['CATALOGUE']~length = 64
  do k over e~allIndexes
    if e[k]~string~pos(needle) > 0 then ok = 0
  end
end
ok = ok & logHas(mainCfg, 'door mcp sleeperhold.slot.search code ' || r16~code || ' audit principal') & logHas(mainCfg, 'class CMTENANTSURFACE method SLOTSEARCH') & grepDir(mainCfg~LOGS, needle) = 0
call report 'CS16', ok, ev~items - n0 r16~code

/* CS18: timing through the gateway, the Crypto provider installed */
n = 20
r = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at))
t0 = .DateTime~new~fullDate
do i = 1 to n
  r = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), hdr(at))
  if \r~ok then leave
end
gwMs = (.DateTime~new~fullDate - t0) / 1000 / n
t0 = .DateTime~new~fullDate
do i = 1 to n
  r2 = main~serveTenant('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basketwidget'), acc)
end
bizMs = (.DateTime~new~fullDate - t0) / 1000 / n
provider = providerName()
call report 'CS18', r~ok & r2~ok, ''
say 'CS18 timing:' n 'MCP calls' format(gwMs, , 2) 'ms/call through the gateway;' format(bizMs, , 2) 'ms/call business method alone; provider' provider

if value('CM_PROFILE', , 'ENVIRONMENT') = '1' then do
  tk = tokenOf(at)
  t0 = .DateTime~new~fullDate
  do i = 1 to n; x = main~oauth~bearer(hdr(at)); end
  say 'PROFILE bearer' format((.DateTime~new~fullDate - t0) / 1000 / n, , 2) 'ms'
  t0 = .DateTime~new~fullDate
  do i = 1 to n; x = au~gateway~mcpSession(tk)~invoke('SLEEPERHOLD.SLOT.SEARCH', d6s); end
  say 'PROFILE door dispatch' format((.DateTime~new~fullDate - t0) / 1000 / n, , 2) 'ms' x~code
  t0 = .DateTime~new~fullDate
  do i = 1 to n; x = au~mcpDoor~auditEvents; end
  say 'PROFILE auditEvents copy' format((.DateTime~new~fullDate - t0) / 1000 / n, , 2) 'ms items' x~items
  t0 = .DateTime~new~fullDate
  do i = 1 to n; x = au~forPrincipal(.CmAuthority~principalOf(acc~ACCOUNT), .CmRoles~MCP); end
  say 'PROFILE registry' format((.DateTime~new~fullDate - t0) / 1000 / n, , 2) 'ms'
end
address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
token: procedure expose verifier RES
  use arg svc, s, client, ruri
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', RES, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', RES))
  return t~BODY['access_token']

providerName: procedure
  /* which Crypto implementation answers: the launcher installs the provider */
  signal on syntax name none
  if .RuntimeImplementationSwitch~broker \== .nil then return 'foreign.openssl.crypto'
none:
  return 'native ooRexx'

tokenOf: procedure
  use arg tok
  return tok

ring: procedure
  r = .CryptoMacKeyRing~new
  r~addKey('probe', '0f1e2d3c4b5a69788796a5b4c3d2e1f0')
  return r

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
  c~HOLDPKG = holdPath
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  address system "mkdir -p '"nodeDir"'"
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  /* dev9: the zone file this node's operator would sign (tests/TestZones.cls) */
  zk = .CmTestZones~write(c~SECRETS, c~NODE, c~ZONE)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"keys"/oauth.key' '"c~SECRETS"/'"
  if name = 'spare' then address system "cp '"work"main/secrets/vault.key' '"c~SECRETS"/vault.key'"
  return c

themes: procedure expose sep
  /* theme rows in a tenant's slot store */
  use arg c, tenant
  f = c~ROOT || sep || 'tenants' || sep || tenant || sep || 'slots.sqlite'
  if \.File~new(f)~exists then return 0
  s = .RexxSqlSqliteSession~open(f)
  r = s~execute('SELECT count(*) AS n FROM theme')
  s~close
  if r~status = 'ERROR' then return 0
  return r~rows[1]['N']

snapRoleRows: procedure expose sep
  /* binding rows of a principal inside a retained snapshot */
  use arg snap, principal
  dir = snap || '.peek'
  x = .CmFs~removeTree(dir)
  x = .CmArchive~extract(snap, dir)
  n = 0
  f = dir || sep || 'roles.sqlite'
  if .File~new(f)~exists then do
    s = .RexxSqlSqliteSession~open(f)
    r = s~executeBound('SELECT count(*) AS n FROM role_binding WHERE principal = ?', .array~of(.array~of('TEXT', principal)))
    s~close
    n = r~rows[1]['N']
  end
  address system 'rm -rf "'dir'"'
  return n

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

::class LeakySurface subclass CmTenantSurface
/* a surface with one public business method: admission must refuse it */
::method dump
  return 'everything'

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
::requires "CornermanFs.cls"
::requires "TestZones.cls"
::requires "SourceAdmission.cls"
::requires "SecuredDispatch.cls"
::requires "AlchemyAdoption.cls"
