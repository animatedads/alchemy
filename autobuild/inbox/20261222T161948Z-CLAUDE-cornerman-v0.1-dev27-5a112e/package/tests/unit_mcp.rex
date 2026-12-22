/* unit_mcp.rex -- dev24, the MCP protocol adapter, against the sealed expectations in
 * tests/mcp/expected.txt: PM05-PM07 of the v0.1 seal list and MA01-MA11 (REQ-00013727).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-21 (credit corrected in dev25).
 * Usage: rexx tests/with_crypto.rex tests/unit_mcp.rex WORKDIR HOLDPKG BRIDGE
 * One node (US, newyork1) with the test plugins echo and other (tests/plugins/fixtures) and
 * types (tests/mcp/fixtures); its plugins.book is signed in scratch with a scratch zone.key.
 * The adapter is called as the HTTP listener will call it: method, headers, body.
 * Prints one line per id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
fix = here || 'tests' || sep || 'plugins' || sep || 'fixtures' || sep
fix2 = here || 'tests' || sep || 'mcp' || sep || 'fixtures' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
CID2 = 'https://other.example.com/oauth/client.json'; RURI2 = 'https://other.example.com/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400
V26 = '2026-07-28'; V25B = '2025-11-25'; V25A = '2025-06-18'

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE')
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client', 'ENDPOINT RECIPIENT:CLIENT:other.example.com US' later 'test client')

inBook = .array~of('echo', 'other', 'types')
plCfg = config('pl', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(plCfg~SECRETS, 'newyork1', 'US', clients)
call copyFixtures plCfg~PLUGINS, .array~of('echo', 'other')
fix = fix2
call copyFixtures plCfg~PLUGINS, .array~of('types')
call book plCfg, inBook, zkey, ''

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 21, 21, 0, 0)
fetch = .RecordedFetcher~new
do c over .array~of(.array~of(CID, RURI), .array~of(CID2, RURI2))
  fetch~put(c[1], 200, '{"client_id":"' || c[1] || '","client_name":"Test Client","redirect_uris":["' || c[2] || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
end
pl = .ShCornerman~new(plCfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
reg = pl~plugins
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
tomAt2 = token(pl, tomSid, CID2, RURI2, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ad = .CmMcpAdapter~new(pl)
seen = .array~new            /* every answer, for MA07 (no session id) and MA11 (no token text) */
frames = .array~new          /* every stream frame, for MA10 and MA11 */
nextId = 100
ready = reg~stateOf('echo') == 'AVAILABLE' & reg~stateOf('other') == 'AVAILABLE' & reg~stateOf('types') == 'AVAILABLE'
if \ready then say 'SETUP FAIL' reg~stateOf('echo') reg~stateOf('other') reg~stateOf('types')

/* ---- PM05: server/discover answers; header and body mismatch -32020; unknown version -32022 ---- */
d = rpc(V26, 'server/discover', '', tomAt)
m1 = send('POST', mh(V26, 'tools/list', tomAt), mbody(V26, 'tools/call', '"name":"echo.say","arguments":{"text":"x"}', 1))
m2 = send('POST', mh(V26, 'tools/list', tomAt), mbody(V25B, 'tools/list', '', 2))
u = rpc('2027-01-01', 'tools/list', '', tomAt)
m3 = send('POST', mh(V26, 'server/discover', tomAt), mbody(V26, 'tools/list', '', 3))     /* the method alone differs */
ok = d~STATUS = 200 & res(d)['supportedVersions'][1] == V26 & d~HEADERS['Content-Type'] == 'application/json'
ok = ok & m1~STATUS = 400 & ecode(m1) = -32020 & m2~STATUS = 400 & ecode(m2) = -32020 & u~STATUS = 400 & ecode(u) = -32022
ok = ok & m3~STATUS = 400 & ecode(m3) = -32020
call report 'PM05', ok, m3~STATUS d~STATUS m1~STATUS ecode(m1) m2~STATUS ecode(m2) u~STATUS ecode(u)

/* ---- PM06: the earlier versions reach the same catalogue and give the same structured results ---- */
direct = pl~mcpTools(hdr(tomAt))
want = .CmJson~canon(direct['tools'])
ok = .true
detail = ''
said = .array~new; miss = .array~new
do v over .array~of(V26, V25B, V25A)
  if v \== V26 then do
    i = rpc(v, 'initialize', '"protocolVersion":"' || v || '","capabilities":{},"clientInfo":{"name":"t","version":"1"}', tomAt)
    if i~STATUS \= 200 then ok = .false
  end
  l = rpc(v, 'tools/list', '', tomAt)
  got = between(l~BODY, v == V26)
  if got \== want then do; ok = .false; detail = detail v 'list differs' got~length want~length; end
  c = rpc(v, 'tools/call', '"name":"echo.say","arguments":{"text":"same words"}', tomAt, 'echo.say')
  said~append(.CmJson~canon(res(c)['structuredContent']) res(c)['isError']~value)
  g = rpc(v, 'tools/call', '"name":"echo.get","arguments":{"key":"nothing-here"}', tomAt, 'echo.get')
  sc = res(g)['structuredContent']
  miss~append(sc['code'] sc['plugin'] sc['retryable']~value sc['detail'] res(g)['isError']~value)
end
ok = ok & said[1] == said[2] & said[2] == said[3] & said[1]~pos('same words') > 0 & miss[1] == miss[2] & miss[2] == miss[3] & miss[1]~word(1) == 'NOT_FOUND'
ok = ok & want~pos('"echo.say"') > 0 & want~pos('"slot.search"') > 0
call report 'PM06', ok, detail '|' said[1] '|' miss[1] '|' miss[3]

/* ---- PM07 and MA10: change notifications ---- */
sT = listen(tomAt, '"sub-tom"', '"toolsListChanged":true,"promptsListChanged":true,"resourceSubscriptions":["file:///x"]')
sT2 = listen(tomAt2, '7', '"toolsListChanged":true')
sA = listen(annAt, '"sub-ann"', '"toolsListChanged":true')
sQ = listen(annAt, '"sub-quiet"', '')
aT = sT~STREAM; aT2 = sT2~STREAM; aA = sA~STREAM; aQ = sQ~STREAM
ackT = take(aT); ack2 = take(aT2); ackA = take(aA); ackQ = take(aQ)
okAck = sT~STATUS = 200 & sT~HEADERS['Content-Type'] == 'text/event-stream' & sT~BODY == ''
okAck = okAck & ackT == 'event: message' || '0a'x || 'data: {"jsonrpc":"2.0","method":"notifications/subscriptions/acknowledged","params":{"_meta":{"io.modelcontextprotocol/subscriptionId":"sub-tom"},"notifications":{"toolsListChanged":true}}}' || '0a0a'x
okAck = okAck & ack2~pos('"io.modelcontextprotocol/subscriptionId":7}') > 0 & ackQ~pos('"notifications":{}') > 0
okAck = okAck & aT~pending = 0 & aA~pending = 0
/* a company switch: ann's company zz turns "other" off */
x = pl~companyPluginSet('zz', 'other', .false)
n1 = aT~pending aT2~pending aA~pending aQ~pending
fA = take(aA)
/* a client's tool profile: tom's first client sees echo only */
x = pl~setToolProfile(tom~ACCOUNT, CID, 'echo')
n2 = aT~pending aT2~pending aA~pending aQ~pending
fT = take(aT)
/* a switch that changes nobody's catalogue: the same profile again; a plugin the company already has on */
x = pl~setToolProfile(tom~ACCOUNT, CID, 'echo')
x = pl~companyPluginSet('zz', 'echo', .true)
n3 = aT~pending aT2~pending aA~pending aQ~pending
ok = n1 == '0 0 1 0' & n2 == '1 0 0 0' & n3 == '0 0 0 0'
ok = ok & fA == 'event: message' || '0a'x || 'data: {"jsonrpc":"2.0","method":"notifications/tools/list_changed","params":{"_meta":{"io.modelcontextprotocol/subscriptionId":"sub-ann"}}}' || '0a0a'x
ok = ok & fT~pos('notifications/tools/list_changed') > 0 & fT~pos('"sub-tom"') > 0
call report 'PM07', ok & okAck, n1 '|' n2 '|' n3 '|' fA~length okAck
/* the service closes the subscriptions */
nc = pl~mcpCloseSubscriptions
endT = take(aT); end2 = take(aT2)
x = pl~setToolProfile(tom~ACCOUNT, CID, 'echo other types')
okClose = nc = 4 & endT == 'event: message' || '0a'x || 'data: {"jsonrpc":"2.0","id":"sub-tom","result":{"_meta":{"io.modelcontextprotocol/subscriptionId":"sub-tom"},"resultType":"complete"}}' || '0a0a'x
okClose = okClose & end2~pos('"id":7,') > 0 & aT~closed & aT~pending = 0 & aA~pending = 1
okFrames = .true
do f over frames
  parse var f l1 '0a'x l2 '0a'x l3 '0a'x rest
  if l1 \== 'event: message' | l2~left(7) \== 'data: {' | l3 \== '' | rest \== '' | l2~pos('0d'x) > 0 then okFrames = .false
end
x = pl~companyPluginSet('zz', 'other', .true)
call report 'MA10', okAck & okClose & okFrames & n3 == '0 0 0 0', okAck okClose okFrames nc '|' ackT~length '|' endT

/* ---- MA01: no usable bearer: 401 and the challenge, every method, every version; nothing dispatched ---- */
c0 = reg~surfaceClass('echo')~calls
ok = .true
detail = ''
do v over .array~of(V26, V25B, V25A)
  do mth over .array~of('server/discover', 'initialize', 'ping', 'tools/list', 'tools/call', 'subscriptions/listen')
    if v == V26 & (mth == 'initialize' | mth == 'ping') then iterate      /* MA07: 404 there */
    if v \== V26 & (mth == 'server/discover' | mth == 'subscriptions/listen') then iterate   /* MA08 */
    do tok over .array~of('', 'not.a.token')
      extra = ''
      nm = ''
      if mth == 'tools/call' then do; extra = '"name":"echo.say","arguments":{"text":"x"}'; nm = 'echo.say'; end
      a = rpc(v, mth, extra, tok, nm)
      if a~STATUS \= 401 | a~HEADERS['WWW-Authenticate']~left(7) \== 'Bearer ' | a~BODY \== '' | a~STREAM \== .nil then do; ok = .false; detail = detail v mth a~STATUS; end
    end
  end
end
ok = ok & reg~surfaceClass('echo')~calls = c0
call report 'MA01', ok, detail reg~surfaceClass('echo')~calls - c0

/* ---- MA02: GET and DELETE 405; not JSON -32700; an array -32600; a notification 202 ---- */
g = send('GET', mh(V26, 'tools/list', tomAt), '')
dl = send('DELETE', mh(V25B, '', tomAt), '')
nj = send('POST', mh(V26, 'tools/list', tomAt), 'this is not json')
ar = send('POST', mh(V26, 'tools/list', tomAt), '[' || mbody(V26, 'tools/list', '', 5) || ']')
nt = send('POST', mh(V25B, '', tomAt), '{"jsonrpc":"2.0","method":"notifications/initialized"}')
ok = g~STATUS = 405 & g~HEADERS['Allow'] == 'POST' & dl~STATUS = 405 & dl~HEADERS['Allow'] == 'POST'
ok = ok & nj~STATUS = 400 & ecode(nj) = -32700 & nj~BODY~pos('"id":null') > 0 & ar~STATUS = 400 & ecode(ar) = -32600
ok = ok & nt~STATUS = 202 & nt~BODY == ''
call report 'MA02', ok, g~STATUS dl~STATUS nj~STATUS ecode(nj) ar~STATUS ecode(ar) nt~STATUS

/* ---- MA03: Origin ---- */
hE = mh(V26, 'tools/list', tomAt); hE['Origin'] = 'https://evil.example'
hO = mh(V26, 'tools/list', tomAt); hO['origin'] = 'https://cornerman.rasenfalcon.com'
hI = mh(V26, 'tools/list', tomAt); hI['Origin'] = 'https://inspector.example'
e1 = send('POST', hE, mbody(V26, 'tools/list', '', 6))
e2 = send('GET', hE, '')
o1 = send('POST', hO, mbody(V26, 'tools/list', '', 7))
i1 = send('POST', hI, mbody(V26, 'tools/list', '', 8))
ad2 = .CmMcpAdapter~new(pl, .array~of('https://inspector.example'))
i2 = ad2~handle('POST', hI, mbody(V26, 'tools/list', '', 9)); seen~append(i2)
ok = e1~STATUS = 403 & e2~STATUS = 403 & o1~STATUS = 200 & i1~STATUS = 403 & i2~STATUS = 200
call report 'MA03', ok, e1~STATUS e2~STATUS o1~STATUS i1~STATUS i2~STATUS

/* ---- MA04: 2026-07-28 header rules ---- */
h1 = mh(V26, 'tools/list', tomAt); x = h1~remove('MCP-Protocol-Version')
h2 = mh(V26, 'tools/list', tomAt); x = h2~remove('Mcp-Method')
h3 = mh(V26, 'tools/call', tomAt)
h4 = mh(V26, 'tools/call', tomAt); h4['Mcp-Name'] = '=?base64?' || 'echo.say'~encodeBase64 || '?='
h5 = mh(V26, 'tools/call', tomAt); h5['Mcp-Name'] = '=?base64?' || 'echo.put'~encodeBase64 || '?='
h6 = mh(V26, 'tools/call', tomAt); h6['Mcp-Name'] = 'echo.put'
callBody = mbody(V26, 'tools/call', '"name":"echo.say","arguments":{"text":"named"}', 11)
r1 = send('POST', h1, mbody(V26, 'tools/list', '', 10))
r2 = send('POST', h2, mbody(V26, 'tools/list', '', 10))
r3 = send('POST', h3, callBody)
c0 = reg~surfaceClass('echo')~calls
r5 = send('POST', h5, callBody)
r6 = send('POST', h6, callBody)
c1 = reg~surfaceClass('echo')~calls
r4 = send('POST', h4, callBody)
noCaps = '{"jsonrpc":"2.0","id":12,"method":"tools/list","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"' || V26 || '"}}}'
r7 = send('POST', mh(V26, 'tools/list', tomAt), noCaps)
ok = r1~STATUS = 400 & ecode(r1) = -32020 & r2~STATUS = 400 & ecode(r2) = -32020 & r3~STATUS = 400 & ecode(r3) = -32020
ok = ok & r5~STATUS = 400 & ecode(r5) = -32020 & r6~STATUS = 400 & ecode(r6) = -32020 & c1 = c0
ok = ok & r4~STATUS = 200 & res(r4)['structuredContent']['text'] == 'named' & r7~STATUS = 400 & ecode(r7) = -32602
call report 'MA04', ok, r1~STATUS ecode(r1) ecode(r2) ecode(r3) ecode(r5) ecode(r6) c1 - c0 r4~STATUS r7~STATUS ecode(r7)

/* ---- MA05: -32022's data ---- */
ud = .json~fromJson(u~BODY)['error']['data']
ul = rpcH('2024-11-05', 'tools/list', tomAt)
ok = u~STATUS = 400 & ud['requested'] == '2027-01-01' & ud['supported']~items = 3 & ud['supported'][1] == V26 & ud['supported'][2] == V25B & ud['supported'][3] == V25A
ok = ok & ul~STATUS = 400 & ecode(ul) = -32022 & .json~fromJson(ul~BODY)['error']['data']['requested'] == '2024-11-05'
call report 'MA05', ok, u~BODY '|' ul~BODY

/* ---- MA06: result fields by revision ---- */
l26 = rpc(V26, 'tools/list', '', tomAt)
c26 = rpc(V26, 'tools/call', '"name":"echo.say","arguments":{"text":"x"}', tomAt, 'echo.say')
ok = .true
do a over .array~of(d, l26, c26)
  r = res(a)
  si = r['_meta']['io.modelcontextprotocol/serverInfo']
  if r['resultType'] \== 'complete' | si['name'] \== 'cornerman' | si['version'] \== .ShCornerman~VERSION then ok = .false
end
rd = res(d); rl = res(l26)
ok = ok & rl['ttlMs'] = 60000 & rl['cacheScope'] == 'private' & rd['cacheScope'] == 'public' & datatype(rd['ttlMs'], 'W') & rd['ttlMs'] > 0
ok = ok & rd['supportedVersions']~items = 3 & rd['supportedVersions'][2] == V25B & rd['supportedVersions'][3] == V25A & rd['capabilities']['tools']['listChanged']~value = 1
ok = ok & \res(c26)~hasIndex('ttlMs')
do v over .array~of(V25B, V25A)
  do a over .array~of(rpc(v, 'tools/list', '', tomAt), rpc(v, 'tools/call', '"name":"echo.say","arguments":{"text":"x"}', tomAt), rpc(v, 'ping', '', tomAt))
    r = res(a)
    if r~hasIndex('resultType') | r~hasIndex('ttlMs') | r~hasIndex('cacheScope') then ok = .false
  end
end
call report 'MA06', ok, d~BODY~left(300)

/* ---- MA07: the earlier handshake; no session id; ping; neither in 2026-07-28 ---- */
iA = rpc(V25A, 'initialize', '"protocolVersion":"' || V25A || '","capabilities":{},"clientInfo":{"name":"t","version":"1"}', tomAt)
iB = rpc(V25B, 'initialize', '"protocolVersion":"' || V25B || '","capabilities":{},"clientInfo":{"name":"t","version":"1"}', tomAt)
iC = rpc('', 'initialize', '"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"t","version":"1"}', tomAt)
iD = rpc('', 'initialize', '"protocolVersion":"2026-07-28","capabilities":{},"clientInfo":{"name":"t","version":"1"}', tomAt)
hS = .directory~new; hS['MCP-Protocol-Version'] = V25B; hS['Mcp-Session-Id'] = 'abc123'
sS = send('POST', hS, '{"jsonrpc":"2.0","id":20,"method":"tools/list"}')
pg = rpc(V25B, 'ping', '', tomAt)
mi = rpc(V26, 'initialize', '', tomAt)
mp = rpc(V26, 'ping', '', tomAt)
ok = res(iA)['protocolVersion'] == V25A & res(iB)['protocolVersion'] == V25B & res(iC)['protocolVersion'] == V25B & res(iD)['protocolVersion'] == V25B
ok = ok & res(iB)['serverInfo']['name'] == 'cornerman' & sS~STATUS = 401 & pg~STATUS = 200 & pg~BODY~pos('"result":{}') > 0
ok = ok & mi~STATUS = 404 & ecode(mi) = -32601 & mp~STATUS = 404 & ecode(mp) = -32601
call report 'MA07', ok, res(iA)['protocolVersion'] res(iC)['protocolVersion'] sS~STATUS pg~BODY mi~STATUS mp~STATUS

/* ---- MA08: unknown methods ---- */
x1 = rpc(V26, 'resources/list', '', tomAt)
x2 = rpc(V25B, 'resources/list', '', tomAt)
x3 = rpc(V25A, 'subscriptions/listen', '"notifications":{"toolsListChanged":true}', tomAt)
x4 = rpc(V25B, 'server/discover', '', tomAt)
ok = x1~STATUS = 404 & ecode(x1) = -32601 & x2~STATUS = 200 & ecode(x2) = -32601 & x3~STATUS = 200 & ecode(x3) = -32601 & x3~STREAM == .nil & x4~STATUS = 200 & ecode(x4) = -32601
ok = ok & res(iA)['capabilities']['tools']['listChanged']~value = 0 & res(iB)['capabilities']['tools']['listChanged']~value = 0
call report 'MA08', ok, x1~STATUS x2~STATUS ecode(x2) x3~STATUS ecode(x3) x4~STATUS

/* ---- MA09: argument types ---- */
t0 = reg~surfaceClass('types')~calls
ok = .true
detail = ''
do v over .array~of(V26, V25B, V25A)
  a = rpc(v, 'tools/call', '"name":"types.show","arguments":{"text":"a b","count":7,"ratio":2.5,"flag":true}', tomAt, 'types.show')
  b = rpc(v, 'tools/call', '"name":"types.show","arguments":{"flag":false,"text":null}', tomAt, 'types.show')
  sa = res(a)['structuredContent']; sb = res(b)['structuredContent']
  one = res(a)['isError']~value = 0 & sa['text'] == 'a b' & sa['count'] == '7' & sa['ratio'] == '2.5' & sa['flag'] == 'true' & sb['flag'] == 'false' & \sb~hasIndex('text')
  if \one then do; ok = .false; detail = detail v a~BODY~left(400); end
end
t1 = reg~surfaceClass('types')~calls
b1 = rpc(V26, 'tools/call', '"name":"types.show","arguments":{"text":["a"]}', tomAt, 'types.show')
b2 = rpc(V25B, 'tools/call', '"name":"types.show","arguments":{"text":{"a":1}}', tomAt)
b3 = rpc(V26, 'tools/call', '"name":"slot.search","arguments":{"query":["a"]}', tomAt, 'slot.search')
n1 = rpc(V26, 'tools/call', '"name":"types.show"', tomAt, 'types.show')
t2 = reg~surfaceClass('types')~calls
ok = ok & t1 = t0 + 6 & t2 = t1 + 1
do b over .array~of(b1, b2, b3)
  if b~STATUS \= 200 then ok = .false
  else if res(b)['isError']~value \= 1 | res(b)['structuredContent']['code'] \== 'INVALID_ARGUMENT' then ok = .false
end
ok = ok & n1~STATUS = 200 & res(n1)['isError']~value = 0
call report 'MA09', ok, detail t1 - t0 t2 - t1 b1~BODY~left(200) n1~BODY~left(200)

/* ---- MA11: no token text anywhere ---- */
ok = .true
where = ''
toks = .array~of(tomAt, tomAt2, annAt)
do a over seen
  text = a~BODY
  do k over a~HEADERS~allIndexes
    text = text || '0a'x || k || ':' a~HEADERS[k]
    if k~upper == 'MCP-SESSION-ID' then do; ok = .false; where = where 'session-id'; end
  end
  do t over toks
    if text~pos(t) > 0 | text~pos(t~substr(t~length % 2, 40)) > 0 then do; ok = .false; where = where 'answer'; end
  end
end
do f over frames
  do t over toks
    if f~pos(t) > 0 then do; ok = .false; where = where 'frame'; end
  end
end
logBytes = 0
call SysFileTree plCfg~LOGS || sep || '*', 'lf.', 'FSO'
do i = 1 to lf.0
  text = fileText(lf.i)
  logBytes = logBytes + text~length
  do t over toks
    if text~pos(t) > 0 | text~pos(t~substr(t~length % 2, 40)) > 0 then do; ok = .false; where = where lf.i; end
  end
  if text~pos('not.a.token') > 0 then do; ok = .false; where = where 'bad token logged'; end
end
ok = ok & seen~items > 60 & logBytes > 0 & fileTextAll(plCfg~LOGS)~pos('mcp request 2026-07-28 tools/call 200') > 0
call report 'MA11', ok, where seen~items logBytes
exit 0

/* ---- the adapter, called as the listener will call it ---- */
send:
  use arg zzm, zzh, zzb
  zza = ad~handle(zzm, zzh, zzb)
  seen~append(zza)
  return zza

mh: procedure
  /* headers for one request */
  use arg ver, method, tok, name = ''
  h = .directory~new
  if tok \== '' then h['Authorization'] = 'Bearer' tok
  if ver \== '' then h['MCP-Protocol-Version'] = ver
  h['Accept'] = 'application/json, text/event-stream'
  h['Content-Type'] = 'application/json'
  if ver~left(4) >= 2026 & ver \== '' then do
    if method \== '' then h['Mcp-Method'] = method
    if name \== '' then h['Mcp-Name'] = name
  end
  return h

mbody: procedure
  use arg ver, method, extra, id
  b = '{"jsonrpc":"2.0","id":' || id || ',"method":"' || method || '"'
  p = extra
  if ver~left(4) >= 2026 & ver \== '' then do
    if p \== '' then p = p || ','
    p = p || '"_meta":{"io.modelcontextprotocol/protocolVersion":"' || ver || '","io.modelcontextprotocol/clientInfo":{"name":"TestClient","version":"1.0"},"io.modelcontextprotocol/clientCapabilities":{}}'
  end
  if p \== '' then b = b || ',"params":{' || p || '}'
  return b || '}'

rpc:
  /* one well-formed request in the named revision */
  use arg rv, rm, rx, rt, rn = ''
  nextId = nextId + 1
  return send('POST', mh(rv, rm, rt, rn), mbody(rv, rm, rx, nextId))

rpcH:
  /* an earlier-style request: the version in the header only */
  use arg rv, rm, rt
  nextId = nextId + 1
  hh = .directory~new
  hh['Authorization'] = 'Bearer' rt
  hh['MCP-Protocol-Version'] = rv
  return send('POST', hh, '{"jsonrpc":"2.0","id":' || nextId || ',"method":"' || rm || '"}')

listen:
  use arg lt, lid, lf
  return send('POST', mh(V26, 'subscriptions/listen', lt), mbody(V26, 'subscriptions/listen', '"notifications":{' || lf || '}', lid))

take:
  use arg tq
  tf = tq~next
  if tf \== '' then frames~append(tf)
  return tf

res: procedure
  use arg a
  if a~BODY == '' then return .directory~new
  j = .json~fromJson(a~BODY)
  if j['result'] == .nil then return .directory~new
  return j['result']

ecode: procedure
  use arg a
  if a~BODY == '' then return 0
  j = .json~fromJson(a~BODY)
  if j['error'] == .nil then return 0
  return j['error']['code']

between: procedure
  /* the canonical "tools" array out of a tools/list body: it is the result's last key before
     ttlMs in 2026-07-28 and the result's only key before that */
  use arg body, modern
  p = body~pos('"tools":')
  if p = 0 then return ''
  t = body~substr(p + 8)
  if modern then q = t~lastPos(',"ttlMs":')
  else q = t~lastPos('}}')
  if q = 0 then return ''
  return t~left(q - 1)

fileTextAll: procedure
  use arg dir
  out = ''
  call SysFileTree dir || .File~separator || '*', 'f.', 'FSO'
  do i = 1 to f.0
    out = out || fileText(f.i)
  end
  return out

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
::requires "json.cls"
