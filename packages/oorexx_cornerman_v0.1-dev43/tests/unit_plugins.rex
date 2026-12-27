/* unit_plugins.rex -- dev23, channel products as plugins, against the sealed
 * expectations in tests/plugins/expected.txt: PL01-PL10, PL12-PL15, PM01-PM04,
 * PM08, PM09 of the v0.1 seal list (REQ-00013633; battery sealed REQ-00013667).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Usage: rexx tests/with_crypto.rex tests/unit_plugins.rex WORKDIR HOLDPKG BRIDGE
 * Nodes (US): pl (the main node), plb (the same book: PL07), plc (the book plus
 * "stray": PL07), pld (a book whose MAC fails: PL01). The test plugins are in
 * tests/plugins/fixtures; the books are signed in scratch with each node's
 * scratch zone.key. Prints one line per id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
fix = here || 'tests' || sep || 'plugins' || sep || 'fixtures' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
CID2 = 'https://other.example.com/oauth/client.json'; RURI2 = 'https://other.example.com/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE')
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client', 'ENDPOINT RECIPIENT:CLIENT:other.example.com US' later 'test client')

/* the main node: every fixture in its plugins folder, all but "stray" in its book */
inBook = .array~of('echo', 'other', 'loud', 'pro', 'unprot', 'ticket', 'needy', 'needy2', 'badid', 'shamis', 'own')
plCfg = config('pl', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(plCfg~SECRETS, 'newyork1', 'US', clients)
call copyFixtures plCfg~PLUGINS, inBook~section(1)~~append('stray')
call book plCfg, inBook, zkey, 'shamis'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 21, 16, 0, 0)
fetch = .RecordedFetcher~new
do c over .array~of(.array~of(CID, RURI), .array~of(CID2, RURI2))
  fetch~put(c[1], 200, '{"client_id":"' || c[1] || '","client_name":"Test Client","redirect_uris":["' || c[2] || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
end

/* PL03: whatever a plugin package would print on load goes to this file */
outFile = work || 'load_output.txt'
outStream = .stream~new(outFile)
outStream~open('write replace')
.output~destination(outStream)
pl = .ShCornerman~new(plCfg, mailer, transport, clock)
.output~destination
outStream~close
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
x = au~revokeUser(rita~ACCOUNT)
x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
tomAt = token(pl, tomSid, CID, RURI, RES)
tomAt2 = token(pl, tomSid, CID2, RURI2, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
errors = .array~new          /* every error body seen, for PM08 */

/* ---- PL01: not in a correctly signed book: not loaded, shown REFUSED with the reason ---- */
st = stateOf(pl, 'stray')
ok = st[1] == 'REFUSED' & st[2]~pos('not in plugins.book') > 0 & reg~toolByName('stray.say') == .nil
ok = ok & listNames(pl, tomAt)~pos('stray.') = 0
pldCfg = config('pld', 'role=MAIN epoch=1 main=newyork4', 'newyork4', 'US', pdir)
dkey = .CmTestZones~write(pldCfg~SECRETS, 'newyork4', 'US', clients)
call copyFixtures pldCfg~PLUGINS, .array~of('echo')
call book pldCfg, .array~of('echo'), dkey, ''
call tamper pldCfg~SECRETS || sep || 'plugins.book'
pld = .ShCornerman~new(pldCfg, mailer, transport, clock)
sd = stateOf(pld, 'echo')
ok = ok & sd[1] == 'REFUSED' & sd[2]~pos('MAC does not verify') > 0 & pld~plugins~available~items = 0 & pld~authority~ready
call report 'PL01', ok, st~makeString('L', ' ') '|' sd~makeString('L', ' ')

/* ---- PL02: a manifest whose sha256 differs from the book's is not loaded ---- */
s2 = stateOf(pl, 'shamis')
call report 'PL02', s2[1] == 'REFUSED' & s2[2]~pos('differs from plugins.book') > 0 & reg~toolByName('shamis.say') == .nil, s2~makeString('L', ' ')

/* ---- PL03: manifests checked before code; refused plugins print nothing ---- */
loadText = fileText(outFile)
sl = stateOf(pl, 'hold')            /* the loud fixture's manifest id */
sp = stateOf(pl, 'pro')
ok = sl[1] == 'REFUSED' & sp[1] == 'REFUSED' & sp[2]~pos('directives only') > 0
ok = ok & loadText~pos('LOUD PLUGIN LOADED') = 0 & loadText~pos('PRO PLUGIN LOADED') = 0 & \.File~new(here || 'loud_marker.txt')~exists
call report 'PL03', ok, sl~makeString('L', ' ') '|' sp~makeString('L', ' ') '| output' loadText~length 'bytes'

/* ---- PL04: reserved namespace, bad id ---- */
sb = stateOf(pl, 'badid')
call report 'PL04', sl[2]~pos('reserved core namespace') > 0 & sb[1] == 'REFUSED' & sb[2]~pos('id outside') > 0, sl[2] '|' sb[2]

/* ---- PL05: a tool method that is not PROTECTED ---- */
su = stateOf(pl, 'unprot')
call report 'PL05', su[1] == 'REFUSED' & su[2]~pos('is not PROTECTED') > 0, su~makeString('L', ' ')

/* ---- PL06: through gateway, dispatcher, sealed policy and Security Manager; a direct call refused ---- */
n0 = au~mcpDoor~auditEvents~items
r6 = pl~mcpToolCall('echo.say', jargs('text', 'hello'), hdr(tomAt))
ev = au~mcpDoor~auditEvents
e6 = ev[ev~items]
ok = \isError(r6) & r6['structuredContent']['text'] == 'hello' & ev~items = n0 + 1
if ok then ok = e6['CLASS'] = 'ECHOSURFACE' & e6['METHOD'] = 'SAY' & e6['DOMAIN'] = 'CORNERMAN.MCP' & e6['ALLOWED'] = 1 & e6['PRINCIPAL'] = .CmAuthority~principalOf(tom~ACCOUNT)
kit = au~kit
direct = .CmPluginProbe~new~call(reg~surfaceClass('echo')~new(kit~SEALER, kit~CAPABILITIES, .CmPluginBinding~new(reg, reg~available[1], tom)), 'SAY')
side = au~gateway~mcpSession(tomAt)~invoke('SAY', jargs('text', 'x'))
ok = ok & au~pluginLockVerified & direct == '98.948' & side~code = 'UNKNOWN_ACTION'
call report 'PL06', ok, e6~string direct side~code au~pluginLockVerified

/* ---- PL07: the policy's sha256 changes when, and only when, the plugin set changes ---- */
d1 = au~policyDigest
plbCfg = config('plb', 'role=MAIN epoch=1 main=newyork2', 'newyork2', 'US', pdir)
bkey = .CmTestZones~write(plbCfg~SECRETS, 'newyork2', 'US', clients)
call copyFixtures plbCfg~PLUGINS, inBook
call book plbCfg, inBook, bkey, 'shamis'
plb = .ShCornerman~new(plbCfg, mailer, transport, clock)
d2 = plb~authority~policyDigest
x = pl~companyPluginSet('zz', 'other', .false)        /* a company switch is not the plugin set */
x = pl~companyPluginSet('zz', 'other', .true)
plcCfg = config('plc', 'role=MAIN epoch=1 main=newyork3', 'newyork3', 'US', pdir)
ckey = .CmTestZones~write(plcCfg~SECRETS, 'newyork3', 'US', clients)
call copyFixtures plcCfg~PLUGINS, inBook~section(1)~~append('stray')
call book plcCfg, inBook~section(1)~~append('stray'), ckey, 'shamis'
plc = .ShCornerman~new(plcCfg, mailer, transport, clock)
d3 = plc~authority~policyDigest
ok = d1~length = 64 & d1 == d2 & d1 \== d3 & au~policyDigest == d1 & plc~plugins~stateOf('stray') == 'AVAILABLE'
call report 'PL07', ok, d1~left(16) d2~left(16) d3~left(16)

/* ---- PL08: another plugin's store, another tenant's store ---- */
p1 = pl~mcpToolCall('echo.put', jargs('key', 'k1', 'value', 'tom secret'), hdr(tomAt))
g1 = pl~mcpToolCall('echo.get', jargs('key', 'k1'), hdr(tomAt))
g2 = pl~mcpToolCall('other.get', jargs('key', 'k1'), hdr(tomAt))
g3 = pl~mcpToolCall('echo.get', jargs('key', 'k1'), hdr(annAt))
pk = pl~mcpToolCall('echo.peek', .directory~new, hdr(tomAt))
call note g2; call note g3
ok = \isError(p1) & \isError(g1) & g1['structuredContent']['value'] == 'tom secret'
ok = ok & isError(g2) & errCode(g2) == 'NOT_FOUND' & isError(g3) & errCode(g3) == 'NOT_FOUND'
ok = ok & \isError(pk) & pk['structuredContent']['undeclared'] = 1 & pk['structuredContent']['path'] = 1
call report 'PL08', ok, errCode(g2) errCode(g3) flatv(pk)

/* ---- PL09: a uses not exported (or at another major) refuses the user plugin ---- */
sn = stateOf(pl, 'needy')
sn2 = stateOf(pl, 'needy2')
ask = pl~mcpToolCall('other.ask', .directory~new, hdr(tomAt))
ok = sn[1] == 'REFUSED' & sn[2]~pos('does not export') > 0 & sn2[1] == 'REFUSED' & sn2[2]~pos('exports major 1') > 0
ok = ok & stateOf(pl, 'other')[1] == 'AVAILABLE' & \isError(ask) & ask['structuredContent']['answer'] == 'notes for' tom~TENANT
call report 'PL09', ok, sn~makeString('L', ' ') '|' sn2~makeString('L', ' ') '|' flatv(ask)

/* ---- PL10: a plugin's COMMAND is refused (CORE_MI here; OWN_MI in tests/unit_ownmi.rex) ---- */
marker = work || 'shell_marker.txt'
before = reg~guardRefusals
r10 = pl~mcpToolCall('echo.shell', jargs('marker', marker), hdr(tomAt))
call note r10
so = stateOf(pl, 'own')
ok = isError(r10) & \.File~new(marker)~exists & reg~guardRefusals = before + 1
/* since dev38 the core admits it; without a link it is not available, and it is shown so.  The command of a plugin in its
   own MI is refused by the same guard: tests/unit_ownmi.rex, OH01 */
ok = ok & so[1] == 'DEGRADED' & so[2]~pos('no link') > 0
call report 'PL10', ok, errCode(r10) reg~guardRefusals - before so~makeString('L', ' ') '(the OWN_MI half is in tests/unit_ownmi.rex)'

/* ---- PL12: a tool declared ticket: true refuses the manifest ---- */
stk = stateOf(pl, 'ticket')
call report 'PL12', stk[1] == 'REFUSED' & stk[2]~pos('ticket: true') > 0, stk~makeString('L', ' ')

/* ---- PL13: DEGRADED answers PLUGIN_UNAVAILABLE; the core's tools still answer ---- */
x = pl~pluginSetState('echo', 'DEGRADED', 'test: its MI is down')
r13 = pl~mcpToolCall('echo.say', jargs('text', 'x'), hdr(tomAt))
c13 = pl~mcpToolCall('slot.search', jargs('text', 'anything'), hdr(tomAt))
names13 = listNames(pl, tomAt)
call note r13
x = pl~pluginSetState('echo', 'AVAILABLE')
r13b = pl~mcpToolCall('echo.say', jargs('text', 'back'), hdr(tomAt))
ok = isError(r13) & errCode(r13) == 'PLUGIN_UNAVAILABLE' & \isError(c13) & names13~pos('echo.') = 0 & names13~pos('slot.search') > 0 & \isError(r13b)
call report 'PL13', ok, errCode(r13) flatv(c13)~left(60) names13~left(80)

/* ---- PL14: a company admin turns a plugin off; cannot turn on one the book does not load ---- */
off = pl~companyPluginSet('zz', 'echo', .false)
annNames = listNames(pl, annAt)
r14 = pl~mcpToolCall('echo.say', jargs('text', 'x'), hdr(annAt))
tomNames = listNames(pl, tomAt)
on1 = pl~companyPluginSet('zz', 'stray', .true)
on2 = pl~companyPluginSet('zz', 'hold', .true)
on3 = pl~companyPluginSet('zz', 'loud', .true)
back = pl~companyPluginSet('zz', 'echo', .true)
annNames2 = listNames(pl, annAt)
call note r14
ok = off & annNames~pos('echo.') = 0 & isError(r14) & errCode(r14) == 'NOT_ENABLED' & tomNames~pos('echo.say') > 0
ok = ok & \on1 & \on2 & \on3 & back & annNames2~pos('echo.say') > 0
call report 'PL14', ok, off errCode(r14) on1 on2 on3 back

/* ---- PL15: export is a ZIP of UTF-8 JSON with RFC 3339 UTC times; erase leaves no store ---- */
zip = work || 'tom_export.zip'
code = pl~pluginExport(tom~TENANT, zip)
ex = work || 'tom_export'
xc = .CmArchive~extract(zip, ex)
doc = .nil
notes = ex || sep || 'echo' || sep || 'notes.json'
if .File~new(notes)~exists then doc = .json~fromJson(fileText(notes))
ok = code == 'OK' & xc == 'OK' & doc \== .nil
if ok then do
  ok = .CmJson~utf8(fileText(notes)) & rfc3339(doc['exportedAt']) & doc['plugin'] == 'echo@0.1' & doc['entries']~items = 1
  if ok then ok = doc['entries'][1]['key'] == 'k1' & doc['entries'][1]['value'] == 'tom secret' & rfc3339(doc['entries'][1]['written'])
end
n15 = pl~pluginErase(tom~TENANT)
g15 = pl~mcpToolCall('echo.get', jargs('key', 'k1'), hdr(tomAt))
call note g15
ok = ok & n15 >= 1 & \.File~new(plCfg~ROOT || sep || 'plugins_data' || sep || tom~TENANT)~exists & errCode(g15) == 'NOT_FOUND'
call report 'PL15', ok, code xc n15 errCode(g15) ex

/* ---- PM01: tools/list = the catalogue filtered by entitlement, company, scopes, zone, profile; same bytes ---- */
l1 = pl~mcpTools(hdr(tomAt))
l2 = pl~mcpTools(hdr(tomAt))
names = namesOf(l1)
ok = l1['json'] == l2['json'] & names~pos('slot.search') > 0 & names~pos('echo.say') > 0 & names~pos('other.get') > 0
ok = ok & names~pos('stray.') = 0 & names~pos('needy') = 0 & names~pos('shamis') = 0
ok = ok & names~pos('echo.say') < names~pos('echo.wipe') & names~pos('echo.wipe') < names~pos('other.ask')
x = pl~pluginEntitle(tom~TENANT, 'other', .false)
nE = namesOf(pl~mcpTools(hdr(tomAt)))
x = pl~setToolProfile(tom~ACCOUNT, CID2, 'echo')
nP = namesOf(pl~mcpTools(hdr(tomAt2)))
nP1 = namesOf(pl~mcpTools(hdr(tomAt)))
nR = namesOf(pl~mcpTools(hdr(ritaAt)))
ok = ok & nE~pos('other.') = 0 & nE~pos('echo.say') > 0
ok = ok & nP~pos('echo.say') > 0 & nP~pos('other.') = 0 & nP1~pos('echo.say') > 0
ok = ok & nR~pos('echo.say') > 0 & nR~pos('echo.get') > 0 & nR~pos('echo.put') = 0 & nR~pos('echo.wipe') = 0 & nR~pos('slot.search') > 0 & nR~pos('slot.store') = 0
ok = ok & annNames~pos('echo.') = 0
call report 'PM01', ok, l1['json']~length 'bytes |' nE~left(60) '|' nP '|' nR

/* ---- PM02: not listed for a caller, refused when called by that caller ---- */
c0 = reg~surfaceClass('echo')~calls
a1 = pl~mcpToolCall('other.get', jargs('key', 'k1'), hdr(tomAt))          /* not entitled */
a2 = pl~mcpToolCall('echo.put', jargs('key', 'k', 'value', 'v'), hdr(ritaAt))   /* READONLY */
x = pl~setToolProfile(tom~ACCOUNT, CID2, 'other')
x = pl~pluginEntitle(tom~TENANT, 'other', .true)
a3 = pl~mcpToolCall('echo.say', jargs('text', 'x'), hdr(tomAt2))          /* not in the client's profile */
call note a1; call note a2; call note a3
ok = isError(a1) & errCode(a1) == 'NOT_ENTITLED' & isError(a2) & errCode(a2) == 'REFUSED_SCOPE' & isError(a3) & errCode(a3) == 'NOT_FOUND'
ok = ok & reg~surfaceClass('echo')~calls = c0
call report 'PM02', ok, errCode(a1) errCode(a2) errCode(a3) reg~surfaceClass('echo')~calls - c0

/* ---- PM03: invalid arguments never reach the plugin; a tool execution error, INVALID_ARGUMENT ---- */
c0 = reg~surfaceClass('echo')~calls
b1 = pl~mcpToolCall('echo.say', .directory~new, hdr(tomAt))
b2 = pl~mcpToolCall('echo.say', jargs('text', 'x', 'extra', 'y'), hdr(tomAt))
b3 = pl~mcpToolCall('echo.say', jargs('text', copies('x', 201)), hdr(tomAt))
b4 = pl~mcpToolCall('echo.say', jargs('text', .array~of('a')), hdr(tomAt))
call note b1; call note b2; call note b3; call note b4
ok = .true
do b over .array~of(b1, b2, b3, b4)
  if \isError(b) | errCode(b) \== 'INVALID_ARGUMENT' then ok = .false
end
ok = ok & reg~surfaceClass('echo')~calls = c0
call report 'PM03', ok, errCode(b1) errCode(b2) errCode(b3) errCode(b4) reg~surfaceClass('echo')~calls - c0

/* ---- PM04: annotations follow effect and idempotent for every tool ---- */
ok = .true
seen4 = 0
detail4 = ''
do t over l1['tools']
  tt = reg~toolByName(t['name'])
  if tt == .nil then iterate
  seen4 = seen4 + 1
  a = t['annotations']
  want = .array~of(tt[2]['effect'] == 'READ', tt[2]['effect'] == 'DESTRUCTIVE', tt[2]['idempotent'])
  got = .array~of(a['readOnlyHint']~value, a['destructiveHint']~value, a['idempotentHint']~value)
  do i = 1 to 3
    if (want[i] = 1) \= (got[i] = 1) then do
      ok = .false
      detail4 = detail4 t['name']
    end
  end
end
call report 'PM04', ok & seen4 = 9, seen4 'plugin tools' detail4

/* ---- PM08: every error body: code, plugin, retryable, detail, requestId; no code outside the list ---- */
w8 = pl~mcpToolCall('echo.weird', .directory~new, hdr(tomAt))
call note w8
ok = errCode(w8) == 'INTERNAL' & w8['structuredContent']['detail']~pos('WEIRD_CODE:') = 1 & w8['structuredContent']['plugin'] == 'echo@0.1'
ok = ok & w8['structuredContent']['retryable']~value = 0 & r13['structuredContent']['retryable']~value = 1
bad8 = ''
do e over errors
  b = e['structuredContent']
  keys8 = b~allIndexes~sort~makeString('L', ' ')
  if keys8 \== 'code detail plugin requestId retryable' then bad8 = bad8 'keys:' keys8
  if wordpos(b['code'], .CmPluginErrors~CODES) = 0 then bad8 = bad8 'code:' b['code']
  if b['requestId'] == '' then bad8 = bad8 'no requestId'
  if \(e['isError']~value) then bad8 = bad8 'not isError'
end
call report 'PM08', ok & bad8 == '' & errors~items >= 10, errors~items 'error bodies' bad8 flatv(w8)

/* ---- PM09: a ticketed action through MCP answers NEEDS_WEB with the Console link and does nothing ---- */
c0 = reg~surfaceClass('echo')~calls
t9 = pl~mcpToolCall('echo.confirm', .directory~new, hdr(tomAt))
k9 = pl~mcpToolCall('opinion.confirm', jargs('quoteId', 'Q1'), hdr(tomAt))
call note t9; call note k9
ok = errCode(t9) == 'NEEDS_WEB' & t9['structuredContent']['detail']~pos('https://cornerman.rasenfalcon.com/console/echo/echo.confirm') > 0
ok = ok & errCode(k9) == 'NEEDS_WEB' & reg~surfaceClass('echo')~calls = c0
call report 'PM09', ok, flatv(t9) errCode(k9)
exit 0

/* ------------------------------------------------------------------ */
copyFixtures:
  use arg dest, dirs
  call mkdir dest
  do d over dirs
    address system "cp -r '"fix || d"' '"dest"/'"
  end
  return

book:
  /* sign a plugins.book for the dirs; "wrong" gets a wrong manifest sha */
  use arg cfg, dirs, keyHex, wrong
  lines = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over dirs
    mf = cfg~PLUGINS || sep || d || sep || 'cornerman.plugin.json'
    h = .SHA256~new(fileText(mf))~digest~lower
    if d == wrong then h = copies('0', 64)
    m = .json~fromJson(fileText(mf))
    lines~append('PLUGIN id=' || bookId(d, m) 'version=' || m['version'] 'manifest=' || h 'dir=' || d 'default=ON')
  end
  call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, keyHex)
  call charout cfg~SECRETS || sep || 'plugins.book'
  return

bookId: procedure
  /* the book names a plugin by its manifest's id; a fixture with an id the
     book format cannot carry is listed by its folder                       */
  use arg d, m
  id = m['id']
  if .CmPluginManifest~goodId(id) | id == 'hold' then return id
  return d

tamper: procedure
  use arg f
  t = fileText(f)
  call SysFileDelete f
  call charout f, t~changeStr('default=ON', 'default=OFF')
  call charout f
  return

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

listNames: procedure
  use arg svc, at
  return namesOf(svc~mcpTools(hdr(at)))

namesOf: procedure
  use arg l
  if \l~isA(.directory) | \l~hasIndex('tools') then return ''
  out = ''
  do t over l['tools']
    out = out t['name']
  end
  return out' '

isError: procedure
  use arg r
  if \r~isA(.directory) then return .false
  if \r~hasIndex('isError') then return .false
  return r['isError']~value = 1

errCode: procedure
  use arg r
  if \isError(r) then return ''
  return r['structuredContent']['code']

note:
  /* keep every error body for PM08 */
  use arg r
  if isError(r) then errors~append(r)
  return

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

rfc3339: procedure
  use arg t
  t = t~string
  if t~length \= 20 then return .false
  return t~verify('0123456789', 'N') > 0 & t~substr(5, 1) == '-' & t~substr(11, 1) == 'T' & t~right(1) == 'Z' & datatype(t~left(4), 'W') & t~left(4) >= 2026

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    v = arg(i + 1)
    if v~isA(.String) & \datatype(v, 'N') then v = .JsonString~new(v)
    d[arg(i)] = v
  end
  return d

token: procedure expose verifier
  use arg svc, s, client, ruri, res
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', res, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', res))
  return t~BODY['access_token']

config:
  use arg name, roleLine, nodeName, zoneName, policyDir
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~PLUGINS = nodeDir || sep || 'plugins'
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

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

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

fileText: procedure
  use arg f
  s = .stream~new(f)
  s~open('read')
  t = s~charIn(1, s~chars)
  s~close
  return t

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
::requires "CornermanPluginProbe.cls"
::requires "json.cls"
