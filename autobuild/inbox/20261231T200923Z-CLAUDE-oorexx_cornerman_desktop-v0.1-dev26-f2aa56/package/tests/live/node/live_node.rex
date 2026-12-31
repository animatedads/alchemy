/* live_node.rex -- a real Cornerman core (dev36, by the Cornerman chat) with the real rules
 * plugin (by the rules chat), over TLS on 127.0.0.1, for the tests of the bridge and the desktop.
 * It serves until the file WORK/stop is there. It writes WORK/ready, WORK/tls.crt and WORK/session
 * (the session cookie of the test person; this node and its people exist only for the test).
 * The helper routines are those of the rules plugin's tests/unit_doors.rex.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 December 2026.
 * rexx tests/with_crypto.rex live_node.rex WORK HOLD BRIDGE RULESPKG CORNERMANPKG PORT [NORULES] [PLAN n] */
parse arg work holdDir bridge rulesDir here port norules plan .
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'RULES.TEST.WORK')
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(rulesDir, 1) \= sep then rulesDir = rulesDir || sep
if right(here, 1) \= sep then here = here || sep
if plan == '' then plan = 2000
numeric digits 20
later = .DateTime~new~ticks + 30 * 86400
keys = work || 'keys'; call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth'); x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key'); end
pdir = work || 'policies'; call mkdir pdir
cfg = config('n', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
cfg~ISSUER = 'https://localhost:'port
/* a second opinion: the core's own loopback provider stands in for xai; its certificate and the key are made for this run */
pki = work'pki'; call mkdir pki
address system 'cd "'pki'" && openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=Test CA" -keyout ca.key -out ca.pem 2>/dev/null; echo subjectAltName=DNS:localhost > x.ext; openssl req -newkey rsa:2048 -nodes -subj /CN=localhost -keyout p.key -out p.csr 2>/dev/null; openssl x509 -req -in p.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 2 -extfile x.ext -out p.crt 2>/dev/null'
cfg~OUTSIDE = 'LIVE'; cfg~OUTSIDECA = pki'/ca.pem'; cfg~OUTSIDETIMEOUT = 20
call mkdir work'live'; call putText work'live/mode', 'OK 2' || '0a'x
hb = .File~new(filespec('location', .HttpsServer~package~name)'../bridge')~absolutePath
address system 'rexx "'here'tests/outside_fixture.rex" "'pki'/p.crt" "'pki'/p.key" "'work'provider" "'work'live" "'here'tests/opinion/fixtures/xai_responses.json" "'hb'" > "'work'provider.log" 2>&1 & echo $! > "'work'provider.pid"'
do 200 until .File~new(work'provider')~exists; call SysSleep .1; end
without = value('NODE_WITHOUT', , 'ENVIRONMENT')         /* KEY, PLACE or OUTSIDE: what a second opinion then lacks */
placed = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client')
if without \== 'PLACE' then do
  placed~append('MODEL xai NODE:model-xai PROVIDER:xai WORKSPACE:xai-api ROUTE:https-xai')
  do e over .array~of('NODE:model-xai', 'PROVIDER:xai', 'WORKSPACE:xai-api', 'ROUTE:https-xai'); placed~append('ENDPOINT' e 'US' later 'test provider terms'); end
end
zkey = .CmTestZones~write(cfg~SECRETS, 'newyork1', 'US', placed)
if norules \== 'NORULES' then do
  pdest = cfg~PLUGINS || sep || 'rules'; call mkdir pdest
  mtext = fileText(rulesDir || 'cornerman.plugin.json'); mj = .json~fromJson(mtext)
  call copyFile rulesDir || 'cornerman.plugin.json', pdest
  do f over mj['package']['files']; call copyFile rulesDir || f['path'], pdest; end
  lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=rules version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=rules default=ON')
  more = value('BRANCHESPKG', , 'ENVIRONMENT')                -- the thought branches plugin beside it (desktop dev15)
  if more \== '' then do
    if right(more, 1) \= sep then more = more || sep
    pdest = cfg~PLUGINS || sep || 'branches'; call mkdir pdest
    mtext = fileText(more || 'cornerman.plugin.json'); mj = .json~fromJson(mtext)
    call copyFile more || 'cornerman.plugin.json', pdest
    do f over mj['package']['files']; call copyFile more || f['path'], pdest; end
    lines~append('PLUGIN id=' || mj['id'] 'version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=branches default=ON')
  end
  jobs = value('TASKPKG', , 'ENVIRONMENT')                   -- the plugin task in the core, and the bench in a plugin host of its own (desktop dev17)
  if jobs \== '' then do
    bpkg = value('BENCHPKG', , 'ENVIRONMENT')
    do w over .array~of('task|' || jobs || '/plugin/task/', 'bench|' || bpkg || '/plugin/bench/')
      parse var w pid '|' from; pdest = cfg~PLUGINS || sep || pid; call mkdir pdest; mtext = fileText(from || 'cornerman.plugin.json'); mj = .json~fromJson(mtext); hash = .SHA256~new(mtext)~digest~lower
      call copyFile from || 'cornerman.plugin.json', pdest
      do f over mj['package']['files']; call copyFile from || f['path'], pdest; end
      lines~append('PLUGIN id=' || pid 'version=' || mj['version'] 'manifest=' || hash 'dir=' || pid 'default=ON')
    end
    lkey = .ShKeyVault~randomHex(32); cp = 11000 + SysQueryProcess('PID') // 9000; hp = cp + 9100
    call putText cfg~SECRETS'/link-bench.key', lkey || '0a'x; address system 'chmod 600 "'cfg~SECRETS'/link-bench.key"'
    cfg~PLUGINLINKS = work'plugin.links'; call putText cfg~PLUGINLINKS, fileText(cfg~PLUGINLINKS) || 'LINK id=bench to=127.0.0.1:'hp 'listen=127.0.0.1:'cp 'seconds=110' || '0a'x || 'LIMIT id=bench wait=60' || '0a'x
    bst = work'bhost'; call mkdir bst; call mkdir bst'/logs'; call mkdir bst'/state'; call putText work'blink.key', lkey || '0a'x; address system 'chmod 600 "'work'blink.key"'
    call putText bst'.conf', .array~of('id=bench', 'manifest=' || hash, 'plugins=' || cfg~PLUGINS, 'dir=bench', 'root=' || bst'/state', 'key=' || work'blink.key', 'zone=US', 'listen=127.0.0.1:' || hp, 'to=127.0.0.1:' || cp, 'logs=' || bst'/logs', 'cryptobridge=' || bridge, 'atonce=4', 'bench.places=BenchOwnPlaces.cls BenchOwnPlaces 2', 'bench.test=1')~makeString('L', '0a'x) || '0a'x
  end
  do from over value('MOREPKG', , 'ENVIRONMENT')~makeArray(' ')          -- any plugins in the core, such as effects and vat (desktop dev22)
    if from == '' then iterate
    mtext = fileText(from || '/cornerman.plugin.json'); mj = .json~fromJson(mtext); pid = mj['id']; pdest = cfg~PLUGINS || sep || pid; call mkdir pdest
    call copyFile from || '/cornerman.plugin.json', pdest
    do f over mj['package']['files']; call copyFile from || '/' || f['path'], pdest; end
    lines~append('PLUGIN id=' || pid 'version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=' || pid 'default=ON')
  end
  web = value('BROWSERPKG', , 'ENVIRONMENT')                  -- the browser, in Cornerman's plugin host, a process of its own (desktop dev16)
  if web \== '' then do
    if right(web, 1) \= sep then web = web || sep
    pdest = cfg~PLUGINS || sep || 'browser'; call mkdir pdest; mtext = fileText(web || 'cornerman.plugin.json'); mj = .json~fromJson(mtext); hash = .SHA256~new(mtext)~digest~lower
    call copyFile web || 'cornerman.plugin.json', pdest
    do f over mj['package']['files']; call copyFile web || f['path'], pdest; end
    lines~append('PLUGIN id=browser version=' || mj['version'] 'manifest=' || hash 'dir=browser default=ON')
    lkey = .ShKeyVault~randomHex(32); cp = 21000 + SysQueryProcess('PID') // 9000 * 4; hp = cp + 1
    call putText cfg~SECRETS'/link-browser.key', lkey || '0a'x; address system 'chmod 600 "'cfg~SECRETS'/link-browser.key"'
    cfg~PLUGINLINKS = work'plugin.links'; call putText cfg~PLUGINLINKS, fileText(cfg~PLUGINLINKS) || 'LINK id=browser to=127.0.0.1:'hp 'listen=127.0.0.1:'cp 'seconds=110' || '0a'x || 'LIMIT id=browser wait=60' || '0a'x
    hst = work'host'; call mkdir hst; call mkdir hst'/logs'; call putText work'link.key', lkey || '0a'x; address system 'chmod 600 "'work'link.key"'
    call putText hst'.conf', .array~of('id=browser', 'manifest=' || hash, 'plugins=' || cfg~PLUGINS, 'dir=browser', 'root=' || hst'/state', 'key=' || work'link.key', 'zone=US', 'listen=127.0.0.1:' || hp, 'to=127.0.0.1:' || cp, 'logs=' || hst'/logs', 'cryptobridge=' || bridge, 'atonce=3')~makeString('L', '0a'x) || '0a'x
  end
  hosted = value('HOSTPLUGINS', , 'ENVIRONMENT')           -- plugins with placement OWN_MI, such as cage and brand: their plugin folders. Each runs in a host of its own (desktop dev25)
  links = ''; hostings = .array~new; nl = '0a'x
  do dir over hosted~makeArray(' ')
    if dir == '' then iterate
    mtext = fileText(dir || '/cornerman.plugin.json'); mj = .json~fromJson(mtext); hid = mj['id']~string; hash = .SHA256~new(mtext)~digest~lower
    pdest = cfg~PLUGINS || sep || hid; call mkdir pdest; call copyFile dir || '/cornerman.plugin.json', pdest
    do f over mj['package']['files']; call copyFile dir || '/' || f['path'], pdest; end
    lines~append('PLUGIN id=' || hid 'version=' || mj['version'] 'manifest=' || hash 'dir=' || hid 'default=ON')
    lkey = .ShKeyVault~randomHex(32); cp = 21002 + SysQueryProcess('PID') // 9000 * 4 + hostings~items * 40; hp = cp + 1
    call putText cfg~SECRETS'/link-'hid'.key', lkey || nl; address system 'chmod 600 "'cfg~SECRETS'/link-'hid'.key"'
    links = links || 'LINK id=' || hid 'to=127.0.0.1:'hp 'listen=127.0.0.1:'cp 'seconds=60' || nl
    if hid == 'cage' then links = links || 'LIMIT id=cage running=2 designs=10' || nl
    hh = work || hid || 'host'; call mkdir hh; call mkdir hh'/logs'; call putText work || hid || 'link.key', lkey || nl; address system 'chmod 600 "'work || hid || 'link.key"'
    conf = .array~of('id=' || hid, 'manifest=' || hash, 'plugins=' || cfg~PLUGINS, 'dir=' || hid, 'root=' || hh'/state', 'key=' || work || hid || 'link.key', 'zone=US', 'listen=127.0.0.1:' || hp, 'to=127.0.0.1:' || cp, 'logs=' || hh'/logs', 'cryptobridge=' || bridge, 'atonce=4')
    if hid == 'cage' then conf~append('cage.run=' || value('CAGERUN', , 'ENVIRONMENT'))
    call putText hh'.conf', conf~makeString('L', nl) || nl; hostings~append(.array~of(hid, hh))
  end
  if links \== '' then do; cfg~PLUGINLINKS = work'plugin.links'; call putText cfg~PLUGINLINKS, fileText(cfg~PLUGINLINKS) || links; end
  call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
  call charout cfg~SECRETS || sep || 'plugins.book'
end
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TEST-1', 'PLAN MONTHLY' plan, 'RATE RULES.DECISIONS 1'), zkey)
if value('BROWSERPKG', , 'ENVIRONMENT') \== '' then do
  address system 'cd "'here'"; setsid rexx tools/cornerman_plugin_host.rex --config "'hst'.conf" > "'hst'.out" 2>&1 &'
  do 200 until fileText(hst'.out')~pos('host R') > 0; call SysSleep .1; end
end
if value('HOSTPLUGINS', , 'ENVIRONMENT') \== '' then do ht over hostings
  address system 'cd "'here'"; ' || ht[1]~upper || '_CONFIG="'ht[2]'.conf" setsid rexx tools/cornerman_plugin_host.rex --config "'ht[2]'.conf" > "'ht[2]'.out" 2>&1 & echo $! > "'ht[2]'.pid"'
  do 400 until fileText(ht[2]'.out')~pos('host R') > 0; call SysSleep .1; end
end
if value('TASKPKG', , 'ENVIRONMENT') \== '' then do
  address system 'cd "'here'"; BENCH_CONFIG="'bst'.conf" setsid rexx tools/cornerman_plugin_host.rex --config "'bst'.conf" > "'bst'.out" 2>&1 & echo $! > "'bst'.pid"'
  do 400 until fileText(bst'.out')~pos('host R') > 0; call SysSleep .1; end
end
mailer = .ShRecordedMailer~new
pl = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, .ShClock~new)
sid = signIn(pl, mailer, 'tom@example.test')
pl~broker~providers~provider('xai')~URL = 'https://localhost:'linein(work'provider')'/v1/responses'
if without == 'OUTSIDE' then pl~outside('OFF'); else pl~outside(.CmEgress~new(cfg))
if without \== 'KEY' then pl~vault~store(pl~signin~resolve(sid)~TENANT, 'xai', 'xai-DESKTOPTEST-NOT-REAL', '1.00', '10.00')
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=localhost -addext "subjectAltName=DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = port; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'localhost'
li = .CmListener~new(lc); if \li~start(pl) then do; say 'NODE FAIL listener:' li~problem; exit 1; end
call putText work'session', sid
call putText work'ready', li~port
say 'NODE READY' li~port
do until .File~new(work'stop')~exists
  n = li~pump(.05)
  if .File~new(work'mail')~exists then do   /* ask for the last mail: the sign-in link of the test person */
    call putText work'mail.txt', mailer~sent[mailer~sent~items]~TEXT; x = SysFileDelete(work'mail'); end
end
address system 'kill' linein(work'provider.pid')
if value('BROWSERPKG', , 'ENVIRONMENT') \== '' then call putText hst'/state/host.stop', 'x'
if value('TASKPKG', , 'ENVIRONMENT') \== '' then call putText bst'/state/host.stop', 'x'
x = li~stop; say 'NODE STOPPED'
exit 0

putText: procedure
  use arg file, text
  s = .stream~new(file); s~open('write replace'); s~charout(text); s~close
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
::constant module_lastChanged "2026-12-23"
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
/* the core's own METER lines: decisions, rules evaluated */
::routine metered
  call SysFileTree value_of_work() || '*_journal.log', 'jf.', 'FOS'; d = 0; v = 0
  do i = 1 to jf.0
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER rules rules.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'rules.decisions' then d = d + n; if id == 'rules.evaluated' then v = v + n; end; s~close
  end
  return d v
::routine value_of_work
  return .environment~at('RULES.TEST.WORK')
::requires "CornermanAllowance.cls"
::requires "CornermanEgress.cls"
::requires "https_server.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
