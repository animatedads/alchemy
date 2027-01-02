/* unit_api.rex -- TC01 to TC06: the plugin trade in a process of its own (OWN_MI), and the REAL Cornerman core, over TLS from its own listener, by MCP
 *  and by program. The set-up is that of tests/unit_api.rex of the effects plugin, which has it from Cornerman's own tests; the host is started as
 *  in tests/test_cornerman.rex of oorexx_cornerman_bench. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
 *  rexx tests/with_crypto.rex <trade>/tests/unit_api.rex WORKDIR HOLDPKG BRIDGE TRADEPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'TRADE.TEST.WORK')
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(rulesDir, 1) \= sep then rulesDir = rulesDir || sep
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
pdest = cfg~PLUGINS || sep || 'trade'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=trade version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=trade default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

/* the link between the core and the plugin's own process */
nl = '0a'x; port = 20000 + SysQueryProcess('PID') // 20000; hp = '127.0.0.1:'port; cp = '127.0.0.1:'port + 1; LKEY = copies('5a', 32); sha = .SHA256~new(mtext)~digest~lower
cfg~PLUGINLINKS = cfg~ROOT'.links'; call putText cfg~PLUGINLINKS, 'LINK id=trade to='hp 'listen='cp 'seconds=60'nl; call putText cfg~SECRETS'/link-trade.key', LKEY || nl
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2027, 1, 2, 9, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY 2000', 'RATE TRADE.ANSWERS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'trade')
if st[1] \== 'AVAILABLE' then do; say 'SC01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0; end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
site = 'https://cornerman.rasenfalcon.com'; webN = 0; li = .nil
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'SC01 FAIL listener:' li~problem; exit 0; end
MH = '-H "Accept: application/json, text/event-stream" -H "MCP-Protocol-Version: 2025-06-18"'
K1 = keyOf('cm_session='tomSid, 'shop'); KR = keyOf('cm_session='ritaSid, 'reader'); x = au~revokeUser(rita~ACCOUNT); x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
/* TC01: no host yet, then the host */
t0 = tool('trade.find', '{"goods":"honey"}'); inCore = 0; do p over allPackages(.context~package, .set~new); if p~pos('TariffBook.cls') > 0 | p~pos('CmTradeSurface.cls') > 0 then inCore = 1; end
hout = startHost('h1'); gr = fileBytes(work'h1/logs/host.log')
call report 'TC01', st[1] == 'AVAILABLE' & t0['code'] == 'PLUGIN_UNAVAILABLE' & inCore = 0 & hout~pos('host READY plugin trade') > 0 & reg~guardRefusals = 0, st[2] t0['raw']~left(200) inCore hout~left(400)
/* TC02 */
tl = call2('POST', '/mcp', annAt, '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}', MH)[2]; ok = 1; do n over .array~of('find', 'below', 'details', 'note', 'origin', 'words'); if tl~pos('"trade.'n'"') = 0 then ok = 0; end
call report 'TC02', ok & tl~countStr('"trade.') = 6, tl~left(300)
/* TC03: as an agent: words, down, details */
n0 = meters(); t1 = tool('trade.find', '{"goods":"knitted cotton t-shirts"}'); t2 = tool('trade.below', '{"code":"6109"}'); t3 = tool('trade.details', '{"code":"6109100010","way":"EXPORT","country":"Russia"}'); t4 = tool('trade.details', '{"code":"6109","way":"IMPORT","country":"BD"}'); t5 = tool('trade.note', '{"chapter":"61"}'); t6 = tool('trade.words', '{}'); t7 = tool('trade.details', '{"code":"6109100010","way":"IMPORT"}'); n1 = meters()
call report 'TC03', t1['candidates'][1]['code'] == '6109000000' & t2['below']~items = 2 & t3['status'] == 'FOUND' & t3['controls']~items = 1 & t3['controls'][1]['needs'][1]['otherwise'] == 'Export is not allowed' & t4['status'] == 'NOT_FINAL' & t5['notes'] \== .nil & t6['examples'] \== .nil & t7['code'] == 'INVALID_ARGUMENT', t1['raw']~left(300) t3['raw']~left(500) t7['raw']~left(200)
/* TC04: by program, as Tom */
r1 = call2('POST', '/api/trade/find', K1, '{"goods":"electric kettle","limit":3}'); r2 = call2('POST', '/api/trade/below', K1, '{"code":"8516"}'); r3 = call2('POST', '/api/trade/details', K1, '{"code":"8516797090","way":"IMPORT","country":"CN"}'); r4 = call2('GET', '/api/trade/words', K1, '')
bad = ''; do q over .array~of('POST|/api/trade/none|{}', 'GET|/api/trade/find|', 'POST|/api/trade/find|nonsense', 'POST|/api/trade/find?a=1|{}'); parse var q verb '|' path '|' text; x = call2(verb, path, K1, text); bad = bad x[1]; end; x = call2('POST', '/api/trade/find', '', '{"goods":"honey"}'); bad = bad x[1]; n2 = meters()
call report 'TC04', r1[1] = 200 & jt(r1[2])['candidates'][1]['code'] == '8516000000' & r2[1] = 200 & r3[1] = 200 & jt(r3[2])['normalDuty'] == '2%' & jt(r3[2])['day'] == .DateTime~new~toTimeZone(0)~isoDate~left(10) & r4[1] = 200 & bad == ' 404 405 400 400 401', r1[1] r1[2]~left(200) r2[1] r3[1] r3[2]~left(300) r4[1] bad
/* TC05: an account that may only read */
r5 = call2('POST', '/api/trade/find', KR, '{"goods":"honey"}'); r6 = call2('POST', '/api/trade/details', KR, '{"code":"0409000010","way":"IMPORT","country":"NZ"}'); n3 = meters()
call report 'TC05', r5[1] = 200 & r6[1] = 200, r5[1] r6[1] r6[2]~left(300)
/* TE02 in the core: the three lists over MCP and by program */
e1 = tool('trade.details', '{"place":"EU","code":"8516797090","way":"IMPORT","country":"CN"}'); e2 = tool('trade.details', '{"place":"US","code":"8516790000","way":"IMPORT","country":"CN"}'); e3 = jt(call2('POST', '/api/trade/find', K1, '{"place":"US","goods":"electric kettle"}')[2]); eo = tool('trade.origin', '{"country":"FR","code":"870380"}'); n4 = meters()
call report 'TE02', e1['normalDuty'] == '2.7%' & e1['place'] == 'EU' & e2['normalDuty'] == '2.7%' & e2['warning'] \== .nil & e3['place'] == 'US' & e3['candidates'][1]['code'] == '8516000000' & n4 - n3 = 2 & eo['schemes'][1]['rulesStatus'] == 'RULES', e1['raw']~left(200) e2['raw']~left(200) n3 n4
/* TC06: what counted, and what the logs have; how long a search took */
call time 'R'; do 5; x = tool('trade.find', '{"goods":"electric kettle"}'); end; say 'TIME five searches through the core' time('E')
gg = .array~new; address system 'grep -rlai -e "t-shirts" -e "kettle" -e "6109100010" -e "8516797090" "'work'tc" "'work'h1/logs" --include=*.log | wc -l' with output using (gg)
say 'PLUGIN GUARD refusals' reg~guardRefusals
call report 'TC06', n1 - n0 = 1 & n2 - n1 = 1 & n3 - n2 = (jt(r6[2])['status'] == 'FOUND') & gg[1]~strip = 0 & reg~guardRefusals = 0, n0 n1 n2 n3 gg[1] jt(r6[2])['status']
e = stopHost('h1'); say 'HOST' e~makeArray~lastItem; x = li~stop; exit 0
startHost: procedure expose work here LKEY sha hp cp nl bridge cfg
  use arg name
  address system 'mkdir -p "'work || name'/logs" "'work || name'/state"'; call putText work'link.key', LKEY || nl
  call putText work || name'.conf', 'id=trade'nl'manifest='sha || nl'plugins='cfg~PLUGINS || nl'dir=trade'nl'root='work || name'/state'nl'key='work'link.key'nl'zone=US'nl'listen='hp || nl'to='cp || nl'atonce=1'nl'logs='work || name'/logs'nl'cryptobridge='bridge || nl
  address system 'cd "'here'"; setsid rexx tools/cornerman_plugin_host.rex --config "'work || name'.conf" > "'work || name'.out" 2>&1 &'
  do 600 until fileBytes(work || name'.out')~pos('host R') > 0 | fileBytes(work || name'.out')~pos('Error') > 0; call SysSleep .05; end
  return fileBytes(work || name'.out')
stopHost: procedure expose work
  use arg name; call putText work || name'/state/host.stop', 'x'; do 200 until fileBytes(work || name'.out')~pos('host STOPPED') > 0; call SysSleep .05; end; return fileBytes(work || name'.out')
allPackages: procedure
  use arg p, seen; if seen~hasIndex(p~name) then return seen; seen~put(p~name); do q over p~importedPackages; x = allPackages(q, seen); end; return seen
/* one tool over MCP and TLS, as an agent's client calls it: the answer, or the error's body */
tool: procedure expose work li site webN annAt MH
  use arg name, text; r = call2('POST', '/mcp', annAt, '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"'name'","arguments":'text'}}', MH); d = jt(r[2])['result']; if d == .nil then d = .directory~new; if d['structuredContent'] \== .nil then d = d['structuredContent']; d['raw'] = r[1] r[2]; return d
keyOf: procedure expose work li site webN
  use arg cook, name; w = web('POST', '/programs', cook, 'action=make&name='name'&plugin=trade&days=7'); parse value w[2] with '<pre>' k '</pre>'; return k
jt: procedure
  use arg t; d = .json~new~fromJson(t); if d == .nil then return .directory~new; return d
run1: procedure expose li
  use arg cmd, o
  address system '(' || cmd '; echo done > "'o'.tmp"; mv "'o'.tmp" "'o'.done") >/dev/null 2>&1 &'
  do i = 1 to 500 until .File~new(o'.done')~exists; n = li~pump(.05); end
  h = fileBytes(o'.h')~changeStr('0d'x, '')
  parse var h . status .
  loc = ''; sc = ''
  do l over h~makeArray
    parse var l n ':' v
    if n~lower == 'location' then loc = v~strip
    if n~lower == 'set-cookie' & v~strip~left(11) == 'cm_session=' then parse value v~strip with sc ';'
  end
  return .array~of(status, fileBytes(o'.b'), loc, sc)


web: procedure expose work li site webN
  /* one request with curl while this activity serves; answers (status, body, Location, session cookie) */
  use arg verb, path, cook, form = '', origin = ''
  webN = webN + 1
  o = work'web'webN
  if origin == '' then origin = site
  cmd = 'curl --noproxy "*" -s -m 20 --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b" -X' verb
  if cook \== '' then cmd = cmd '-H "Cookie: 'cook'"'
  if verb == 'POST' then do
    call putText o'.f', form
    cmd = cmd '--data-binary "@'o'.f" -H "Content-Type: application/x-www-form-urlencoded"'
    if origin \== 'none' then cmd = cmd '-H "Origin: 'origin'"'
  end
  return run1(cmd site || path, o)


call2: procedure expose work li site webN
  /* one call of a program with curl; answers (status, body, header text) */
  use arg verb, path, key, body = '', more = '', how = '', type = 'application/json'
  webN = webN + 1
  o = work'web'webN
  cmd = 'curl --noproxy "*" -s -m 20 --path-as-is --cacert "'work'tls.crt" --connect-to cornerman.rasenfalcon.com:443:127.0.0.1:'li~port '-D "'o'.h" -o "'o'.b"' more
  if verb == 'HEAD' then cmd = cmd '-I'
  else cmd = cmd '-X' verb
  if key \== '' then cmd = cmd '-H "Authorization: Bearer 'key'"'
  if body \== '' then do; call putText o'.f', body; cmd = cmd '--data-binary "@'o'.f" -H "Content-Type: 'type'"'; end
  r = run1(cmd "'"site || path"'", o)
  b = r[2]; if verb == 'HEAD' then b = ''
  return .array~of(r[1], b, fileBytes(o'.h')~changeStr('0d'x, ''))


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


usage: procedure
  use arg s, sid
  return s~usagePage(sid)~value


body: procedure
  use arg r
  if \r~hasIndex('structuredContent') then return r
  return .json~new~fromJson(.CmJson~canon(r['structuredContent']))
flat: procedure
  use arg r
  return .CmJson~canon(r)~left(500)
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
  if ok then say id 'PASS'; else say id 'FAIL' detail
  return
::class RecordedFetcher
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-29"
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
/* the core's own METER lines */
::routine meters
  /* of the core only: the plugin's own process keeps a journal too, with the same ids */
  call SysFileTree value_of_work() || 'tc/*_journal.log', 'jf.', 'FOS'; d = 0
  do i = 1 to jf.0
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER trade trade.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'trade.answers' then d = d + n; end; s~close
  end
  return d
::routine value_of_work
  return .environment~at('TRADE.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
::requires "CornermanHost.cls"
