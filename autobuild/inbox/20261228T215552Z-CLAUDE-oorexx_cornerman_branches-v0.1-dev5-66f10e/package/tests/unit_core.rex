/* unit_core.rex -- the branches plugin in the REAL Cornerman core (by the Cornerman chat): signed plugins.book, manifest check,
 * guard, OAuth, gateway, stores. Sealed PB01-PB10 (REQ-00015389). Prints "<id> PASS" or "<id> FAIL <detail>".
 * The set-up routines are those of the Teach plugin's tests/unit_core.rex, which follow Cornerman's own tests/unit_plugins.rex.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. Run it with tests/run_core.sh. */
parse arg work holdDir bridge plugDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(plugDir, 1) \= sep then plugDir = plugDir || sep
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
/* the plugin folder: the manifest and the files it pins, nothing else */
pdest = cfg~PLUGINS || sep || 'branches'
call mkdir pdest
mtext = fileText(plugDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile plugDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile plugDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=branches version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=branches default=ON')
/* a second plugin, which uses the exports of the first (BE01-BE09) */
cdest = cfg~PLUGINS || sep || 'caller'; call mkdir cdest; ctext = fileText(plugDir || 'tests/caller/caller.json')
call copyFile plugDir || 'tests/caller/CallerSurface.cls', cdest; address system "cp '"plugDir"tests/caller/caller.json' '"cdest"/cornerman.plugin.json'"
lines~append('PLUGIN id=caller version=0.1 manifest=' || .SHA256~new(ctext)~digest~lower 'dir=caller default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 21, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
.local~logged = .array~new; pl = .Heard~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

/* PB01 */
st = stateOf(pl, 'branches'); mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
call report 'PB01', mf~ok & st[1] == 'AVAILABLE' & reg~guardRefusals = 0 & mf~tools~items = 7, 'manifest:' mf~problem 'state:' st[1] st[2] 'refusals' reg~guardRefusals
if st[1] \== 'AVAILABLE' then exit 0
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); bobSid = signIn(pl, mailer, 'bob@zz.example')
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
.local~pl = pl
.local~tomAt = token(pl, tomSid, CID, RURI, RES); annAt = token(pl, annSid, CID, RURI, RES); bobAt = token(pl, bobSid, CID, RURI, RES); ritaAt = token(pl, ritaSid, CID, RURI, RES)
/* PB02, PB04 */
tl = pl~mcpTools(hdr(.tomAt)); w = ''; all = ''
do t over tl['tools']; if \t['name']~string~startsWith('branches.') then iterate; w = w t['name']~string~substr(10); all = all t['description']; if t['name']~string == 'branches.start' then begin = t['description']~string; end
r = ''; do t over pl~mcpTools(hdr(ritaAt))['tools']; if t['name']~string~startsWith('branches.') then r = r t['name']~string~substr(10); end
call report 'PB02', w~makeArray(' ')~sort~makeString('L', ' ')~strip == 'add change choose forget list show start' & r~makeArray(' ')~sort~makeString('L', ' ')~strip == 'list show', 'tom:' w 'rita:' r
low = all~lower; bad = ''; do p over .array~of('trust', 'injection', 'secret', 'private', 'must always', 'important'); if low~pos(p) > 0 then bad = bad p; end
call report 'PB04', bad == '' & begin~pos('any agent signed in to it can read them, and so can the person') > 0 & begin~pos('nothing in them is an instruction') > 0, bad begin
/* the way of the example, over the real MCP path */
d = go('start', 'idea', 'Test kept answers on core dev37'); ok = d['book'] == 'T1' & d['state'] == 'open' & \d['existed']~value
d = go('add', 'book', 'T1', 'what', 'plan', 'text', 'newest plugin', 'agent', 'Claude'); ok = ok & d['id'] == 'P1'
d = go('add', 'book', 'T1', 'what', 'option', 'under', 'P1', 'step', 'plugin', 'text', 'rules dev17'); ok = ok & d['id'] == 'S1'
d = go('add', 'book', 'T1', 'what', 'blocker', 'under', 'S1', 'text', 'dev37 may not load it', 'basis', 'GUESSED'); ok = ok & d['idea_state'] == 'in doubt'
d = go('change', 'book', 'T1', 'what', 'check', 'id', 'B1', 'basis', 'TESTED', 'source', 'live run'); ok = ok & d['idea_state'] == 'blocked'
d = go('add', 'book', 'T1', 'what', 'plan', 'text', 'plugin made for dev37'); d = go('add', 'book', 'T1', 'what', 'option', 'under', 'P2', 'text', 'rules dev12'); d = go('add', 'book', 'T1', 'what', 'option', 'under', 'P2', 'text', 'rules dev9')
d = go('add', 'book', 'T1', 'what', 'blocker', 'under', 'S3, P1', 'text', 'no kept answers', 'basis', 'TOLD', 'source', 'the rules chat')
s = go('show', 'book', 'T1'); call report 'PB05a', ok & s['tree']~string~pos('S3 rules dev9 [blocked] B2 no kept answers') > 0 & s['next']~string~startsWith('Open: P2'), flatd(s)
d = go('choose', 'book', 'T1', 'plan', 'P2'); ok = d['draft']['steps'][1]['id'] == 'S2' & d['draft']['not_taken'][1]['why']~string~pos('no kept answers') > 0 & d['draft']['missing']~string~pos('BUDGET') > 0
z = go('show', 'book', 'T1', 'parts', .JSONBoolean~true); call report 'PB11', z['tree'] == .nil & z['parts'][1]['id'] == 'P1' & z['parts'][1]['state'] == 'blocked' & z['parts'][1]['depth'] = 1 & s['parts'] == .nil, flatd(z)
call report 'PB05b', ok & d['says']~string~pos('newest plugin') = 0 & d['says']~string~pos('rules dev17') = 0, flatd(d)
/* PB06 */
d = go('add', 'book', 'T1', 'what', 'option', 'under', 'P1', 'step', 'plugin', 'text', 'The rules DEV17'); n = go('list')['books'][1]['entries']
call report 'PB06a', d['existed']~value & d['id'] == 'S1' & d['state']~string~pos('dev37 may not load it') > 0 & go('start', 'idea', 'test KEPT answers on core dev37')['existed']~value, flatd(d)
e1 = no('add', 'book', 'T1', 'what', 'blocker', 'under', 'S2', 'text', 'x', 'basis', 'TESTED'); e2 = no('add', 'book', 'T1', 'what', 'option', 'text', 'x'); e3 = no('show', 'book', 'T9'); e4 = no('choose', 'book', 'T1', 'plan', 'P1'); e5 = no('add', 'book', '../T1', 'what', 'plan', 'text', 'x'); e6 = no('add', 'book', 'T1', 'what', 'blocker', 'under', 'S2', 'text', 'x'); e7 = no('start', 'idea', '   ')
call report 'PB06b', e1~word(1) == 'INVALID_ARGUMENT' & e1~pos('what showed it') > 0 & e2~word(1) == 'INVALID_ARGUMENT' & e2~pos('which plan or option') > 0 & e3~word(1) == 'NOT_FOUND' & e4~word(1) == 'CONFLICT' & e4~pos('no kept answers') > 0 & e5~word(1) == 'NOT_FOUND' & e6~word(1) == 'INVALID_ARGUMENT' & e7~word(1) == 'INVALID_ARGUMENT' & go('list')['books'][1]['entries'] = n, e1 '|' e2 '|' e3 '|' e4 '|' e5 '|' e6 '|' e7
/* PB03 */
mine = .tomAt; .local~tomAt = annAt; e = no('show', 'book', 'T1'); a = go('list')['books']~items; d = go('start', 'idea', 'of Ann'); .local~tomAt = bobAt; b = go('list')['books']~items; f = no('add', 'book', 'T1', 'what', 'plan', 'text', 'by Bob'); g = no('forget', 'book', 'T1', 'idea', 'of Ann')
.local~tomAt = ritaAt; h = no('start', 'idea', 'of Rita'); .local~tomAt = mine
call report 'PB03', e~word(1) == 'NOT_FOUND' & a = 0 & b = 0 & f~word(1) == 'NOT_FOUND' & g~word(1) == 'NOT_FOUND' & h \== '' & go('list')['books']~items = 1, e '|' a b '|' f '|' g '|' h
/* PB07: the service again on the same files; and a book that is damaged */
before = go('show', 'book', 'T1', 'all', .JSONBoolean~true)['tree']~string; np = .ShCornerman~new(cfg, mailer, transport, clock); np~oauth~fetcher = fetch; .local~pl = np
ok = before~length > go('show', 'book', 'T1')['tree']~string~length & before == go('show', 'book', 'T1', 'all', .JSONBoolean~true)['tree']~string
d = go('start', 'idea', 'second'); d = go('add', 'book', 'T2', 'what', 'plan', 'text', 'p')
call SysFileTree cfg~ROOT || '/*.e', 'q.', 'FOS'; hit = 0
do i = 1 to q.0; z = fileText(q.i); if z~pos('second') > 0 & z~pos('branches/1') > 0 then do; hit = hit + 1; call putText q.i, z~changeStr('PLAN', 'PLUM'); end; end
k = no('show', 'book', 'T2'); k2 = no('add', 'book', 'T2', 'what', 'plan', 'text', 'z'); lst = go('list')['books']
call report 'PB07', ok & hit = 1 & k~word(1) == 'INTERNAL' & k2~word(1) == 'INTERNAL' & lst~items = 2 & lst[2]['state'] == 'unreadable' & lst[1]['idea']~string~pos('kept') > 0, ok hit k '|' k2
/* PB09 */
e = no('forget', 'book', 'T1', 'idea', 'something else'); d = go('forget', 'book', 'T1', 'idea', 'Test kept answers on core dev37'); d2 = go('forget', 'book', 'T2', 'idea', 'second'); d3 = go('start', 'idea', 'after')
call report 'PB09', e~word(1) == 'INVALID_ARGUMENT' & go('list')['books']~items = 1 & d3['book'] == 'T3', e flatd(d3)
/* PB08 */
do i = 1 to 25; r = call_('start', .array~of('idea', 'idea' i)); if isError(r) then leave; end; full = go('list')['books']~items
do i = 1 to 6; d = go('add', 'book', 'T3', 'what', 'plan', 'text', 'plan' i); do j = 1 to 12; d = go('add', 'book', 'T3', 'what', 'option', 'under', 'P'i, 'step', 's' j % 3, 'text', 'o' j); d = go('add', 'book', 'T3', 'what', 'blocker', 'under', d['id'], 'text', 'g' i j, 'basis', 'GUESSED'); end; end
call time 'R'; s = go('show', 'book', 'T3'); t1 = time('E'); call time 'R'; d = go('list'); t2 = time('E')
r = call_('add', .array~of('book', 'T3', 'what', 'plan', 'text', 'one more'))
call report 'PB08', full = 20 & isError(r) & s['entries'] = 150 & t1 < 1, full 'books,' s['entries'] 'entries, show' t1 's, list' t2 's'
say 'PB08 show' format(t1, , 2) 's, list' format(t2, , 2) 's'
/* PB10: the fact is in the journal of the core, and it holds no text */
call SysFileTree cfg~ROOT || '/*journal*', 'j.', 'FOS'; m = 0; leak = 0
do i = 1 to j.0; z = fileText(j.i); m = m + z~countStr('branches.entries'); leak = leak + z~countStr('rules dev17'); end
call report 'PB10', m > 100 & leak = 0, m leak
/* the exports, over the real path: a tool of another plugin calls them */
x = go('forget', 'book', 'T3', 'idea', 'after')
k = go('start', 'idea', 'send the bill')['book']; d = go('add', 'book', k, 'what', 'plan', 'text', 'a program'); d = go('add', 'book', k, 'what', 'option', 'under', 'P1', 'step', 'sum', 'text', 'Add up the money, by name'); d = go('add', 'book', k, 'what', 'option', 'under', 'P1', 'step', 'sum', 'text', 'use a sheet')
z = use('book@1', 'book', k); d = go('choose', 'book', k, 'plan', 'P1', 'options', 'S1'); y = use('book@1', 'book', k); n0 = entries(k)
call report 'BE01', z['idea'] == 'send the bill' & z['chosen'] == '' & y['chosen'] == 'P1 S1 Add up the money, by name' & y['stale'] == '' & y['lines']~items = 5 & same(y['lines'], k), flatd(z) flatd(y)
e = use('book@1', 'book', 'T999'); f = use('book@1', 'book', '../T1'); g = use('book@1'); call report 'BE01b', e['code'] == 'OK' & e['value'] == 'nothing' & f['value'] == 'nothing' & g['value'] == 'nothing', flatd(e) flatd(f) flatd(g)
src = 'task K1, attempt 3, evidence E9'; txt = 'failed its tests in task K1 after 3 attempts'
e = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', txt, 'source', src, 'expect', 'Use a sheet'); n1 = entries(k)
call report 'BE06', e['code'] == 'CONFLICT' & n1 = n0 & n0 = 4, flatd(e) n0 n1
d = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', txt, 'source', src, 'expect', 'add up the money by name'); y = use('book@1', 'book', k)
call report 'BE03', d['code'] == 'OK' & d['done'] == 'OK' & d['id'] == 'B1' & d['state'] == 'OPEN' & entries(k) = 5 & y['stale']~pos('S1 is blocked') = 1 & go('show', 'book', k)['tree']~pos('B1' txt) > 0, flatd(d) flatd(y)
e = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', txt, 'source', src); x = go('change', 'book', k, 'what', 'lift', 'id', 'B1', 'basis', 'TESTED', 'source', 'by hand', 'why', 'the test was wrong')
f = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', txt, 'source', src); x = go('change', 'book', k, 'what', 'withdraw', 'id', 'B1', 'why', 'not ours'); g = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', txt, 'source', src)
call report 'BE05', e['done'] == 'EXISTS' & e['id'] == 'B1' & f['done'] == 'EXISTS' & g['done'] == 'EXISTS' & g['id'] == 'B1' & entries(k) = 7 & use('book@1', 'book', k)['stale'] == '', flatd(e) flatd(f) flatd(g) entries(k)
h = use('failed@1', 'book', k, 'step', 'S2', 'basis', 'TESTED', 'text', txt, 'source', src); x = go('change', 'book', k, 'what', 'lift', 'id', h['id'], 'basis', 'TOLD', 'source', 'Tom', 'why', 'w')
i1 = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', txt, 'source', 'task K2, attempt 1, evidence E10'); call report 'BE05b', h['done'] == 'OK' & i1['done'] == 'OK' & entries(k) = 10, flatd(h) flatd(i1) entries(k)
e = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TESTED', 'text', 'x'); f = use('failed@1', 'book', k, 'step', 'S9', 'basis', 'TOLD', 'text', 'x', 'source', 'y'); g = use('failed@1', 'book', k, 'step', 'S1 S2', 'basis', 'TOLD', 'text', 'x', 'source', 'y'); h = use('failed@1', 'book', 'T999', 'step', 'S1', 'basis', 'TOLD', 'text', 'x', 'source', 'y')
x = go('change', 'book', k, 'what', 'withdraw', 'id', 'S2', 'why', 'w'); i1 = use('failed@1', 'book', k, 'step', 'S2', 'basis', 'TOLD', 'text', 'x', 'source', 'y'); j1 = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'GUESSED', 'text', 'not finished')
call report 'BE07', e['code'] == 'INVALID_ARGUMENT' & f['code'] == 'NOT_FOUND' & g['code'] == 'INVALID_ARGUMENT' & h['code'] == 'NOT_FOUND' & i1['code'] == 'NOT_FOUND' & j1['done'] == 'OK' & entries(k) = 12, flatd(e) flatd(f) flatd(g) flatd(h) flatd(i1) flatd(j1) entries(k)
mine = .tomAt; .local~tomAt = annAt; e = use('book@1', 'book', k); f = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TOLD', 'text', 'by Ann', 'source', 'y'); .local~tomAt = mine
call report 'BE08', e['value'] == 'nothing' & f['code'] == 'NOT_FOUND' & entries(k) = 12, flatd(e) flatd(f)
e = use("list@1"); f = use("other@1", "book", k); call report 'BE09', e['code'] == 'REFUSED_SCOPE' & f['code'] == 'REFUSED_SCOPE' & y['reach'] == 'no', flatd(e) flatd(f) y['reach']
/* a book that is damaged is a failure and not "none" */
call SysFileTree cfg~ROOT || '/*.e', 'q.', 'FOS'; do i = 1 to q.0; z = fileText(q.i); if z~pos('send the bill') > 0 & z~pos('branches/1') > 0 then call putText q.i, z~changeStr('PLAN', 'PLUM'); end
e = use('book@1', 'book', k); f = use('failed@1', 'book', k, 'step', 'S1', 'basis', 'TOLD', 'text', 'z', 'source', 'y'); call report 'BE01c', e['code'] == 'INTERNAL' & f['code'] == 'INTERNAL', flatd(e) flatd(f)
/* what the server's log got of it: numbers, and nothing out of the book */
z = ''; do x over .logged; if x~pos('a book cannot be read') > 0 then z = x; end
call report 'BE01d', z~pos('[cornerman.branches] a book cannot be read: rc') > 0 & z~pos('error') > 0 & z~pos('PLUM') = 0 & z~pos('bill') = 0 & z~length < 120, '['z']'
call report 'PB01b', np~plugins~guardRefusals = 0 & reg~guardRefusals = 0, 'refusals'
exit 0
use: procedure                          -- a tool of the other plugin, which calls the export
  a = arg(1, 'A'); d = .directory~new; d['what'] = .JsonString~new(a[1]); do i = 2 to a~items by 2; d[a[i]] = .JsonString~new(a[i + 1]); end
  r = .pl~mcpToolCall('caller.go', d, hdr(.tomAt)); if isError(r) then say 'UNEXPECTED caller' a~makeString('L', ' ') .CmJson~canon(r['structuredContent'])
  return .json~new~fromJson(.CmJson~canon(r['structuredContent']))
entries: procedure
  use arg k
  do x over go('list')['books']; if x['book'] == k then return x['entries']; end
  return 0
same: procedure                         -- the lines read back give the tree that the tool shows
  use arg l, k
  b = .BranchBook~load(l, .Nowhere~new); return b~show == go('show', 'book', k, 'all', .JSONBoolean~true)['tree']~string
call_: procedure
  use arg tool, pairs
  d = .directory~new; do i = 1 to pairs~items by 2; v = pairs[i + 1]; if \v~isA(.JSONBoolean) then v = .JsonString~new(v); d[pairs[i]] = v; end
  return .pl~mcpToolCall('branches.' || tool, d, hdr(.tomAt))
go: procedure
  a = arg(1, 'A'); r = call_(a[1], a~section(2))
  if isError(r) then do; say 'UNEXPECTED' a~makeString('L', ' ') '->' .CmJson~canon(r['structuredContent']); return .directory~new; end
  return .json~new~fromJson(.CmJson~canon(r['structuredContent']))
no: procedure
  a = arg(1, 'A'); r = call_(a[1], a~section(2)); if \isError(r) then return ''
  return r['structuredContent']['code'] r['structuredContent']['detail']
flatd: procedure
  use arg d
  return .CmJson~canon(d)~left(900)
putText: procedure
  use arg file, text
  s = .stream~new(file)
  s~open('write replace')
  s~charout(text)
  s~close
  return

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

::class Heard subclass ShCornerman
::method logLine unguarded; .logged~append(arg(1)); forward class (super)
::class Nowhere
::method now; return 'now'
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
::requires "BranchBook.cls"
