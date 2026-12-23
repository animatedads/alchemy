/* unit_core.rex -- Teach as a plugin in the REAL Cornerman core (oorexx_cornerman v0.1-dev23, by the Cornerman
 * chat): Tom's signed plugins.book, the real manifest check, source rule, guard, OAuth, gateway and context.
 * Expectations TC01-TC09 (REQ-00013731). Prints "<id> PASS" or "<id> FAIL <detail>".
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026. Package oorexx_cornerman_teach v0.1-dev5.
 * dev4: MT01-MT05 (REQ-00014275); dev5: the core is v0.1-dev33, RT01-RT06 (REQ-00014299). Both by Claude (Opus 5.6), 23 Dec 2026.
 * The node set-up routines (config, signIn, token, book and the small helpers) follow Cornerman's own
 * tests/unit_plugins.rex, so this stands the service up the way its owner's battery does.
 * Run from the Cornerman package folder, under ITS tests/with_crypto.rex:
 *   rexx tests/with_crypto.rex <teach>/tests/unit_core.rex WORKDIR HOLDPKG BRIDGE TEACHPKG CORNERMANPKG      */
parse arg work holdDir bridge teachDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(teachDir, 1) \= sep then teachDir = teachDir || sep
if right(here, 1) \= sep then here = here || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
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
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client')

cfg = config('tc', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(cfg~SECRETS, 'newyork1', 'US', clients)
/* the plugin folder: the manifest and the five files it pins, nothing else */
pdest = cfg~PLUGINS || sep || 'teach'
call mkdir pdest
mtext = fileText(teachDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile teachDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile teachDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=teach version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=teach default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 21, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

/* ---- TC01, TC02 ---- */
mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'teach')
call report 'TC01', mf~ok & st[1] == 'AVAILABLE' & reg~guardRefusals = 0 & mf~tools~items = 5, 'manifest:' mf~problem 'state:' st[1] st[2] 'refusals' reg~guardRefusals
bad2 = ''
do f over mf~files
  why = .CmPluginSource~problem(fileText(pdest || sep || f[1]), mf)
  if why \== '' then bad2 = bad2 f[1] || ':' why
end
call report 'TC02', bad2 == '' & mf~files~items = 5, bad2
if st[1] \== 'AVAILABLE' then do
  do id over .array~of('TC03', 'TC04', 'TC05', 'TC06', 'TC07', 'TC08', 'TC09')
    say id 'FAIL the plugin did not load:' st[2]
  end
  exit 0
end

tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
x = au~revokeUser(rita~ACCOUNT)
x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
errors = .array~new

/* ---- TC03 ---- */
lt = pl~mcpTools(hdr(tomAt))
lr = pl~mcpTools(hdr(ritaAt))
tn = teachNames(lt); rn = teachNames(lr)
ann3 = ''
do t over lt['tools']
  if t['name']~left(6) == 'teach.' then ann3 = ann3 t['name'] || '=' || t['annotations']['readOnlyHint']~value || t['annotations']['idempotentHint']~value
end
ok = tn == ' teach.for teach.interests teach.lesson teach.propose teach.report' & rn == ' teach.for teach.interests teach.lesson'
ok = ok & ann3 == ' teach.for=11 teach.interests=11 teach.lesson=11 teach.propose=00 teach.report=00'
call report 'TC03', ok, 'tom:' tn 'rita:' rn 'annotations:' ann3

/* ---- TC04: seal with a real tenant context (as the INDEXED door will), serve through the real MCP path ---- */
dev = .TestDevice~new('dev0000000000001', tom~ACCOUNT)
m = reg~toolByName('teach.for')[1]
ts = .CmTeachStore~overSpace(.CmTeachCtxSpace~new(reg~contextFor(m, tom, 'RSEAL1')))
e1 = entry(dev, 'L1', 1, '', browserLesson('Track the price of a kettle', 'https://shop.example/kettle'))
s1 = ts~sync(dev~record, e1)
tamper = entry(dev, 'L2', 1, '', browserLesson('x', 'https://shop.example/'))
tamper['body']['lesson']['title'] = 'changed after approval'
s2 = ts~sync(dev~record, tamper)
r4 = pl~mcpToolCall('teach.for', jargs('url', 'https://SHOP.example:443/other?q=1'), hdr(tomAt))
g4 = pl~mcpToolCall('teach.lesson', jargs('id', 'L1'), hdr(tomAt))
ok = s1['status'] == 'SEALED' & s2['reason'] == 'DIGEST_MISMATCH' & \isError(r4) & \isError(g4)
detail4 = s1['status'] s2['reason'] flatv(r4)~left(300)
if ok then do
  ls = .CmTeachJson~parse(flatv(r4))['lessons']
  one = .CmTeachJson~parse(flatv(g4))['lesson']
  ok = ls~items = 1 & one['title'] == 'Track the price of a kettle' & one['sha256'] == e1['sha256'] & one['steps']~items = 3
  if ok then ok = .Ed25519~verify(one['approval']['text'], one['approval']['signature']~decodeBase64~c2x~lower, dev~publicHex) == 1 & one['receipt'] == s1['receipt']
  if ok then ok = .SHA256~new(one['bodyJson'])~digest~lower == one['sha256'] & one['version'] == 1
end
call report 'TC04', ok, detail4

/* ---- TC05: TT20, TT06, TT07 through the real path ---- */
x = ts~sync(dev~record, entry(dev, 'T1', 1, '', terminalLesson('hostA', 'deploy checklist')))
x5 = ts~sync(dev~record, entry(dev, 'L5', 1, '', browserLesson('Second kettle lesson', 'https://shop.example/kettle')))
ha = lessonsOf(pl~mcpToolCall('teach.for', jargs('host', 'hostA', 'cwd', '/srv/app'), hdr(tomAt)))
hb = lessonsOf(pl~mcpToolCall('teach.for', jargs('host', 'hostB'), hdr(tomAt)))
rep = pl~mcpToolCall('teach.report', jargs('id', 'L5', 'results', '[{"step":1,"result":"PASS"},{"step":2,"result":"NOT_FOUND"}]'), hdr(tomAt))
l5 = pl~mcpToolCall('teach.lesson', jargs('id', 'L5'), hdr(tomAt))
pr = pl~mcpToolCall('teach.propose', jargs('draft', '{"kind":"BROWSER","title":"a model idea","whatThisDoes":"compares prices","steps":[{"kind":"NAVIGATE","url":"https://shop.example/kettle"}]}'), hdr(tomAt))
ok = ha~items = 1 & hb~items = 0 & \isError(rep) & \isError(l5) & \isError(pr)
detail5 = ha~items hb~items flatv(rep) flatv(pr)
if ok then do
  d5 = .CmTeachJson~parse(flatv(l5))['lesson']
  pid = .CmTeachJson~parse(flatv(pr))['id']
  after = lessonsOf(pl~mcpToolCall('teach.for', jargs('url', 'https://shop.example/'), hdr(tomAt)))
  gp = pl~mcpToolCall('teach.lesson', jargs('id', pid), hdr(tomAt))
  call note gp
  served = ''
  do l over after
    served = served l['id']
  end
  ok = .CmTeachJson~parse(flatv(rep))['lessonState'] == 'NEEDS_RETEACH' & d5['state'] == 'NEEDS_RETEACH' & d5['steps']~items = 0
  ok = ok & .CmTeachJson~parse(flatv(pr))['state'] == 'PROPOSED' & wordpos(pid, served) = 0 & errCode(gp) == 'NOT_FOUND'
  detail5 = detail5 'served:' served errCode(gp)
end
/* a list too large for one answer goes out as summaries (the dispatcher's 4096-value limit) */
big = browserLesson('A long lesson', 'https://big.example/')
do i = 1 to 120
  big['steps']~append(dir('kind', 'FIELD', 'locator', dir('label', 'Field' i, 'origin', 'PAGE-DERIVED'), 'value', 'v' || i, 'class', 'CONSTANT'))
end
do i = 1 to 4
  x = ts~sync(dev~record, entry(dev, 'B' || i, 1, '', big))
end
bg = pl~mcpToolCall('teach.for', jargs('url', 'https://big.example/'), hdr(tomAt))
bl = pl~mcpToolCall('teach.lesson', jargs('id', 'B1'), hdr(tomAt))
okb = \isError(bg) & \isError(bl)
if okb then do
  pb = .CmTeachJson~parse(flatv(bg))
  okb = pb['truncated'] == 'true' & pb['lessons']~items = 4 & \pb['lessons'][1]~hasIndex('steps') & .CmTeachJson~parse(flatv(bl))['lesson']['steps']~items = 123
end
call report 'TC05', ok & okb, detail5 'big:' okb flatv(bg)~left(120)

/* ---- TC06: another tenant ---- */
a6 = pl~mcpToolCall('teach.lesson', jargs('id', 'L1'), hdr(annAt))
f6 = lessonsOf(pl~mcpToolCall('teach.for', jargs('url', 'https://shop.example/kettle'), hdr(annAt)))
call note a6
call report 'TC06', errCode(a6) == 'NOT_FOUND' & f6~items = 0, errCode(a6) f6~items

/* ---- TC07: JSON text fields; bad JSON and bad shapes are INVALID_ARGUMENT ---- */
b1 = pl~mcpToolCall('teach.report', jargs('id', 'L1', 'results', '[{"step":1,'), hdr(tomAt))
b2 = pl~mcpToolCall('teach.report', jargs('id', 'L1', 'results', '{"step":1}'), hdr(tomAt))
b3 = pl~mcpToolCall('teach.report', jargs('id', 'L1', 'results', '[{"step":1,"result":"MAYBE"}]'), hdr(tomAt))
b4 = pl~mcpToolCall('teach.propose', jargs('draft', 'not json'), hdr(tomAt))
b5 = pl~mcpToolCall('teach.propose', jargs('draft', '{"kind":"SHELL","title":"t","steps":[]}'), hdr(tomAt))
b6 = pl~mcpToolCall('teach.for', .directory~new, hdr(tomAt))
b7 = pl~mcpToolCall('teach.for', jargs('url', 'file:///etc/passwd'), hdr(tomAt))
b8 = pl~mcpToolCall('teach.lesson', jargs('id', 'L1', 'extra', 'x'), hdr(tomAt))
codes7 = ''
do b over .array~of(b1, b2, b3, b4, b5, b6, b7, b8)
  call note b
  codes7 = codes7 errCode(b)
end
g7 = pl~mcpToolCall('teach.lesson', jargs('id', 'L1'), hdr(tomAt))
call report 'TC07', codes7 == ' INVALID_ARGUMENT'~copies(8) & .CmTeachJson~parse(flatv(g7))['lesson']['state'] == 'SEALED', codes7
/* a READONLY caller is refused the write tools by the core */
r7 = pl~mcpToolCall('teach.report', jargs('id', 'L1', 'results', '[{"step":1,"result":"PASS"}]'), hdr(ritaAt))
call note r7

/* ---- TC08: every error body is the core's ---- */
bad8 = ''
do e over errors
  b = e['structuredContent']
  keys8 = b~allIndexes~sort~makeString('L', ' ')
  if keys8 \== 'code detail plugin requestId retryable' then bad8 = bad8 'keys:' keys8
  if wordpos(b['code'], .CmPluginErrors~CODES) = 0 then bad8 = bad8 'code:' b['code']
  if b['plugin'] \== 'teach@0.1-dev5' then bad8 = bad8 'plugin:' b['plugin']
  if b['requestId'] == '' then bad8 = bad8 'no requestId'
end
call report 'TC08', bad8 == '' & errors~items >= 11 & errCode(r7) \== '', errors~items 'error bodies' bad8 errCode(r7)

/* ---- MT01-MT05 (dev4): metered, and no weight or price in the plugin ---- */
want = 'teach.lookups teach.proposals teach.reports teach.synced'
have = mf~meters~allItems~sort~makeString('L', ' ')
call report 'MT01', have == want & reg~guardRefusals = 0, have reg~guardRefusals
bad2 = ''
calls = .array~of( -
  .array~of('teach.lookups', 'teach.for', jargs('url', 'https://shop.example/kettle')), -
  .array~of('teach.lookups', 'teach.for', jargs('url', 'https://nothing-taught.example/')), -
  .array~of('teach.lookups', 'teach.lesson', jargs('id', 'L1')), -
  .array~of('teach.lookups', 'teach.interests', jargs('topic', 'kettle')), -
  .array~of('teach.reports', 'teach.report', jargs('id', 'L1', 'results', '[{"step":1,"result":"PASS"}]')), -
  .array~of('teach.proposals', 'teach.propose', jargs('draft', '{"kind":"BROWSER","title":"another idea","whatThisDoes":"x","steps":[{"kind":"NAVIGATE","url":"https://shop.example/"}]}')))
annBefore = metersOf(cfg, ann~TENANT)~items
do c over calls
  was = metersOf(cfg, tom~TENANT)~items
  r = pl~mcpToolCall(c[2], c[3], hdr(tomAt))
  now = metersOf(cfg, tom~TENANT)
  if isError(r) then bad2 = bad2 c[2] 'failed' errCode(r)
  else if now~items \= was + 1 then bad2 = bad2 c[2] 'wrote' (now~items - was)
  else if now[now~items]~word(1) \== c[1] | now[now~items]~word(2) \== '1' then bad2 = bad2 c[2] 'as' now[now~items]
end
call report 'MT02', bad2 == '', bad2
was = metersOf(cfg, tom~TENANT)~items
rwas = metersOf(cfg, rita~TENANT)~items
bad3 = .array~of( -
  pl~mcpToolCall('teach.for', .directory~new, hdr(tomAt)), -
  pl~mcpToolCall('teach.lesson', jargs('id', 'NOSUCH'), hdr(tomAt)), -
  pl~mcpToolCall('teach.report', jargs('id', 'L1', 'results', 'not json'), hdr(tomAt)), -
  pl~mcpToolCall('teach.report', jargs('id', 'L1', 'results', '[{"step":1,"result":"PASS"}]'), hdr(ritaAt)))
refused = 0
do b over bad3
  refused = refused + isError(b)
end
call report 'MT03', refused = 4 & metersOf(cfg, tom~TENANT)~items = was & metersOf(cfg, rita~TENANT)~items = rwas, refused metersOf(cfg, tom~TENANT)~items - was
all = metersOf(cfg, tom~TENANT)
bad4 = ''; ids = .set~new
do l over all
  if l~words \= 3 | \mf~meters~hasIndex(l~word(1)) then bad4 = bad4 'shape:' l
  ids~put(l~word(3))
end
if ids~items \= all~items then bad4 = bad4 'request ids' ids~items 'of' all~items
call report 'MT04', bad4 == '' & all~items > 6 & metersOf(cfg, ann~TENANT)~items = annBefore, bad4 all~items
bad5 = ''
do f over .File~new(pdest)~list
  t5 = fileText(pdest || sep || f)~upper
  do w over .array~of('WLU', 'RATECARD', 'RATE CARD', 'GBP', 'PRICEPER', 'UNITPRICE')
    if t5~pos(w) > 0 then bad5 = bad5 f || ':' || w
  end
end
call report 'MT05', bad5 == '' & .File~new(pdest)~list~items = 6, bad5

/* ---- RT01-RT06 (dev5): the real WLU rate card of core dev33. Every book here is signed with this test's own key ---- */
FOUR = .array~of('RATE TEACH.LOOKUPS 0', 'RATE TEACH.REPORTS 0', 'RATE TEACH.PROPOSALS 0', 'RATE TEACH.SYNCED 0')
HEAD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD teach-test T1', 'PLAN MONTHLY 1', 'RATE CALC.STEPS 1')
/* the same node with one more plugin, the core's own test plugin calc (with prov, which it uses): it spends the allowance */
pbLines = lines~section(1)
do d over .array~of('calc', 'prov')
  address system "cp -r '"here"tests/allowance/fixtures/"d"' '"cfg~PLUGINS"/'"
  pbLines~append('PLUGIN id=' || d 'version=0.1 manifest=' || .SHA256~new(fileText(cfg~PLUGINS || sep || d || sep || 'cornerman.plugin.json'))~digest~lower 'dir=' || d 'default=ON')
end
call putText cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(pbLines, zkey)
all5 = .array~of( -
  .array~of('teach.for', jargs('url', 'https://shop.example/kettle')), -
  .array~of('teach.lesson', jargs('id', 'L1')), -
  .array~of('teach.interests', jargs('topic', 'kettle')), -
  .array~of('teach.report', jargs('id', 'L1', 'results', '[{"step":1,"result":"PASS"}]')), -
  .array~of('teach.propose', jargs('draft', '{"kind":"BROWSER","title":"rate card idea","whatThisDoes":"x","steps":[{"kind":"NAVIGATE","url":"https://shop.example/"}]}')))

pA = node(HEAD~union(FOUR))
wb = .CmWluBook~new(cfg~SECRETS || sep || 'wlu.book', cfg~SECRETS || sep || 'zone.key')
rated = ''
do f over wb~rated
  if f~left(5) == 'TEACH' then rated = rated f
end
call report 'RT01', wb~ok & rated == '' & wb~rated~hasIndex('CALC.STEPS') & pA~pluginList~items = 3, wb~problem rated pA~pluginList~items

was = metersOf(cfg, tom~TENANT)~items; mark = logText(cfg)~length
bad = callAll(pA)
u = pA~usagePage(tomSid)~value
said = substr(logText(cfg), mark + 1)
call report 'RT02', bad == '' & metersOf(cfg, tom~TENANT)~items = was + 5 & u['usedWlu'] == '0' & u['charges']~items = 0 & said~pos('fact TEACH.') = 0, bad (metersOf(cfg, tom~TENANT)~items - was) u['usedWlu'] u['charges']~items said~pos('fact TEACH.')

pB = node(HEAD)
mark = logText(cfg)~length
bad = callAll(pB) || callAll(pB)
u = pB~usagePage(tomSid)~value
said = substr(logText(cfg), mark + 1)
n4 = ''
do f over .array~of('TEACH.LOOKUPS', 'TEACH.REPORTS', 'TEACH.PROPOSALS')
  n4 = n4 said~countStr('fact' f 'has no rate')
end
call report 'RT04a', bad == '' & u['usedWlu'] == '0' & u['charges']~items = 0, bad u['usedWlu']
/* RT04b, the log names a missing line: not so in core dev33. It collects a plugin's facts only when one of the plugin's
   meters has a rate above 0 (ShCornerman~countsPlugin), so a plugin with none is never priced and nothing is said.
   RT04c shows the cause: with one rated meter the same missing line is named. Reported to the core's owner. */
if n4 == ' 1 1 1' then say 'RT04b PASS'
else if n4 == ' 0 0 0' then say 'RT04b KNOWN core dev33 does not log the missing lines (counted' || n4 || ')'
else say 'RT04b FAIL' n4

pC = node(HEAD~union(.array~of('RATE TEACH.LOOKUPS 0.1')))
r = pC~mcpToolCall('teach.for', all5[1][2], hdr(tomAt))
u = pC~usagePage(tomSid)~value
ok = \isError(r) & u['usedWlu'] == '0.1' & u['charges']~items = 1
if ok then ok = u['charges'][1]['facts'] == 'TEACH.LOOKUPS=1'
call report 'RT06', ok, errCode(r) u['usedWlu'] u['charges']~items
mark = logText(cfg)~length
r = pC~mcpToolCall('teach.report', all5[4][2], hdr(tomAt)); r2 = pC~mcpToolCall('teach.report', all5[4][2], hdr(tomAt))
said = substr(logText(cfg), mark + 1)
call report 'RT04c', \isError(r) & \isError(r2) & said~countStr('fact TEACH.REPORTS has no rate') = 1, errCode(r) errCode(r2) said~countStr('has no rate')

pD = node(.nil)
bad = ''
do c over all5
  r = pD~mcpToolCall(c[1], c[2], hdr(tomAt))
  if errCode(r) \== 'ALLOWANCE_UNAVAILABLE' then bad = bad c[1] || ':' || errCode(r)
end
call report 'RT05', bad == '', bad

pE = node(HEAD~union(FOUR))
r1 = pE~mcpToolCall('calc.work', jargs('n', '2'), hdr(tomAt))
r2 = pE~mcpToolCall('calc.work', jargs('n', '1'), hdr(tomAt))
bad = callAll(pE)
u = pE~usagePage(tomSid)~value
call report 'RT03', \isError(r1) & errCode(r2) == 'ALLOWANCE_USED' & bad == '' & u['leftWlu'] == '0' & u['usedWlu'] == '2.1', errCode(r1) errCode(r2) bad u['leftWlu'] u['usedWlu']
call SysFileDelete cfg~SECRETS || sep || 'wlu.book'
call putText cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)

/* ---- TC09: only the context's stores; the core's export and erase ---- */
jl = ts~journalLines('x')
chain = ts~verifyJournal('x')
dataDir = cfg~ROOT || sep || 'plugins_data' || sep || tom~TENANT || sep || 'teach'
zip = work || 'tom_export.zip'
code = pl~pluginExport(tom~TENANT, zip)
ex = work || 'tom_export'
xc = .CmArchive~extract(zip, ex)
lj = ex || sep || 'teach' || sep || 'lessons.json'
ok = code == 'OK' & xc == 'OK' & .File~new(lj)~exists & .File~new(dataDir || sep || 'lessons')~exists & .File~new(dataDir || sep || 'journal')~exists
found9 = 0
if ok then do
  doc = .json~fromJson(fileText(lj))
  do e over doc['entries']
    if e['key'] == 'L1' then do
      inner = .CmTeachJson~parse(e['value'])
      if inner['versions']['1']['body']['lesson']['title'] == 'Track the price of a kettle' then found9 = 1
    end
  end
end
joined = jl~makeString('L', '0a'x)
ok = ok & found9 = 1 & chain = 1 & jl~items >= 6 & joined~pos('Track the price') = 0 & joined~pos('SCRUB=NOT_WIRED') > 0
n9 = pl~pluginErase(tom~TENANT)
g9 = pl~mcpToolCall('teach.lesson', jargs('id', 'L1'), hdr(tomAt))
ok = ok & n9 >= 1 & \.File~new(cfg~ROOT || sep || 'plugins_data' || sep || tom~TENANT)~exists & errCode(g9) == 'NOT_FOUND'
call report 'TC09', ok, code xc 'found' found9 'chain' chain 'journal' jl~items 'erased' n9 errCode(g9)
say 'PLUGIN GUARD refusals' reg~guardRefusals
exit 0

/* ------------------------------------------------------------------ */
node:
  /* the node started again with this wlu.book; .nil: a book whose MAC fails */
  use arg bookLines
  if bookLines == .nil then bt = .CmWluBook~signText(HEAD, zkey)~changeStr('MONTHLY 1', 'MONTHLY 9')
  else bt = .CmWluBook~signText(bookLines, zkey)
  call putText cfg~SECRETS || sep || 'wlu.book', bt
  np = .ShCornerman~new(cfg, mailer, transport, clock)
  np~oauth~fetcher = fetch
  return np

callAll:
  /* each of the five tools once; answers the names and codes of those that failed */
  use arg svc5
  out5 = ''
  do c5 over all5
    r5 = svc5~mcpToolCall(c5[1], c5[2], hdr(tomAt))
    if isError(r5) then out5 = out5 c5[1] || ':' || errCode(r5)
  end
  return out5

logText: procedure
  use arg c
  t = ''
  call SysFileTree c~LOGS || '/*', 'lf.', 'FSO'
  do i = 1 to lf.0
    t = t || fileText(lf.i)
  end
  return t

putText: procedure
  use arg file, text
  s = .stream~new(file)
  s~open('write replace')
  s~charout(text)
  s~close
  return

metersOf: procedure
  /* the METER lines of this plugin in one tenant's journal, as "meter quantity requestId" */
  use arg c, tenant
  out = .array~new
  f = c~ROOT || '/plugins_data/' || tenant || '/_journal.log'
  if \.File~new(f)~exists then return out
  do l over fileText(f)~makeArray
    parse var l . ' METER teach ' rest
    if l~pos(' METER teach ') > 0 then out~append(rest~strip)
  end
  return out

teachNames: procedure
  use arg l
  out = .array~new
  do t over l['tools']
    if t['name']~left(6) == 'teach.' then out~append(t['name'])
  end
  s = ''
  do n over out~sort
    s = s n
  end
  return s

lessonsOf: procedure
  use arg r
  if isError(r) then return .array~new
  return .CmTeachJson~parse(flatv(r))['lessons']

copyFile: procedure
  use arg f, destDir
  address system "cp '"f"' '"destDir"/'"
  return

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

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
  use arg r
  if isError(r) then errors~append(r)
  return

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = .JsonString~new(arg(i + 1))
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

dir: procedure
  d = .Directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

browserLesson: procedure
  use arg title, url
  l = .Directory~new
  l["title"] = title
  l["whatThisDoes"] = "Checks the price and tells me if it is under the limit."
  l["profile"] = "personal"
  l["kind"] = "BROWSER"
  steps = .Array~new
  steps~append(dir("kind", "NAVIGATE", "url", url))
  steps~append(dir("kind", "INTEREST", "locator", dir("label", "Kettle price", "origin", "PAGE-DERIVED"), "pageText", "Kettle 1.7 litre"))
  steps~append(dir("kind", "CHECK", "locator", dir("label", "Price", "origin", "PAGE-DERIVED"), "userNote", "under 30 pounds"))
  l["steps"] = steps
  return l

terminalLesson: procedure
  use arg host, title
  l = .Directory~new
  l["title"] = title
  l["whatThisDoes"] = "Where the app lives and how it is restarted."
  l["profile"] = "personal"
  l["kind"] = "TERMINAL"
  l["host"] = dir("name", host, "os", "Linux amd64", "machineIdSha256", .SHA256~new("machine-" || host)~digest~lower)
  steps = .Array~new
  steps~append(dir("kind", "LOCATION", "path", "/srv/app"))
  steps~append(dir("kind", "COMMAND", "cwd", "/srv/app", "argv", .array~of("systemctl", "restart", "app"), "class", "CONFIRM"))
  l["steps"] = steps
  return l

entry: procedure
  use arg k, id, ver, prev, lesson
  body = .Directory~new
  body["schema"] = "cornerman.teach.lesson-version/1"
  body["lessonId"] = id
  body["version"] = .CmTeachNum~new(ver)
  body["prev"] = prev
  body["createdAt"] = "2026-12-21T21:00:00Z"
  body["lesson"] = .CmTeachJson~parse(.CmTeachJson~write(lesson))
  sha = .CmTeachJson~sha256(body)
  e = .Directory~new
  e["type"] = "version"
  e["lessonId"] = id
  e["version"] = .CmTeachNum~new(ver)
  e["sha256"] = sha
  e["prev"] = prev
  e["deviceId"] = k~id
  nl = "0a"x
  e["signature"] = .Ed25519~sign("cornerman.teach.approval/1" || nl || id || nl || ver || nl || sha || nl || "APPROVED_ON_DEVICE" || nl, k~seed)~x2c~encodeBase64
  e["body"] = body
  return e

::class TestDevice
::attribute seed
::attribute publicHex
::attribute id
::attribute account
::method init
  expose seed publicHex id account
  use strict arg id, account
  s = .stream~new("/dev/urandom")
  s~open("read")
  seed = s~charIn(, 32)~c2x~lower
  s~close
  publicHex = .Ed25519~keypair(seed)["public"]
::method record
  /* the device entry the INDEXED door will give Teach: id, account, registered key */
  expose publicHex id account
  d = .Directory~new
  d["deviceId"] = id
  d["account"] = account
  d["publicHex"] = publicHex
  return d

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
::requires "json.cls"
::requires "CmTeachMcp.cls"
