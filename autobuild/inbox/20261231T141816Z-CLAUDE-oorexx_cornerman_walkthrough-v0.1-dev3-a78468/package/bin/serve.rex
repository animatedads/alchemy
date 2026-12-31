/* serve.rex -- the real Cornerman core with the plugins rules, effects and cases, on this computer only, for the story. Started by bin/walk.sh.
 *  All keys, books and accounts are made here for this one run; nothing of a real node is read. The set-up is that of bin/try.rex of the rules plugin.
 *  The clock is set by the file clock in the work folder. The file count asks for the book: how much each plugin has reported.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6); dev3: Claude (Sonnet 5.6), 2026-12-29.
 *  rexx tests/with_crypto.rex <this>/bin/serve.rex WORKDIR HOLDPKG BRIDGE CORNERMANPKG RULESPKG EFFECTSPKG CASESPKG */
parse arg work holdDir bridge here rulesDir effectsDir casesDir sheetDir groundsDir
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'WALK.WORK')
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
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
/* the plugin folders: the manifest and the files it pins, nothing else */
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1'); ids = 'rules effects cases sheet grounds'
do i = 1 to 5
  id = ids~word(i); from = arg(1)~word(i + 4); if right(from, 1) \= sep then from = from || sep; pdest = cfg~PLUGINS || sep || id; call mkdir pdest; mtext = fileText(from || 'cornerman.plugin.json'); mj = .json~fromJson(mtext)
  call copyFile from || 'cornerman.plugin.json', pdest; do f over mj['package']['files']; call copyFile from || f['path'], pdest; end
  lines~append('PLUGIN id='id 'version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir='id 'default=ON')
end
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new; transport = .ShRecordedTransport~new; clock = .ShClock~new; call setClock clock; fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Walk","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
call putText cfg~SECRETS'/wlu.book', .CmWluBook~signText(.array~of('CORNERMAN-WLU-BOOK 1', 'CARD cornerman-usage TRY-1', 'PLAN MONTHLY 1000000', 'RATE RULES.DECISIONS 1', 'RATE EFFECTS.ANSWERS 1', 'RATE CASES.DECISIONS 1', 'RATE SHEET.ANSWERS 1', 'RATE GROUNDS.ANSWERS 1'), zkey)
pl = .ShCornerman~new(cfg, mailer, transport, clock); pl~oauth~fetcher = fetch
do id over ids~makeArray(' ')
  st = stateOf(pl, id); if st[1] \== 'AVAILABLE' then do; call putText work'failed', 'the plugin' id 'did not load:' st[1] st[2]; exit 1; end
end
sid = signIn(pl, mailer, 'tom@example.test'); at = token(pl, sid, CID, RURI, RES)
address system 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=localhost -addext "subjectAltName=DNS:cornerman.rasenfalcon.com,DNS:localhost" >/dev/null 2>&1; chmod 600 "'work'tls.key"'
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com localhost'
site = 'https://cornerman.rasenfalcon.com'; webN = 0
li = .CmListener~new(lc); if \li~start(pl) then do; call putText work'failed', 'the listener did not start:' li~problem; exit 1; end
do id over ids~makeArray(' ')
  w = web('POST', '/programs', 'cm_session='sid, 'action=make&name=walk'id'&plugin='id'&days=30'); parse value w[2] with '<pre>' key '</pre>'; if key == '' then do; call putText work'failed', 'no key for' id':' w[1]; exit 1; end; call putText work'key.'id, key
end
call putText work'port', li~port; call putText work'token.new', at; address system 'mv "'work'token.new" "'work'token"'
/* serve until the story ends. A new day: the clock is set, and a new sign-in and token are made, as the old ones may have run out */
now = fileBytes(work'clock')
do until .File~new(work'stop')~exists
  n = li~pump(.05); if fileBytes(work'clock') == now then do; if .File~new(work'count')~exists then do; call SysFileDelete work'count'; call putText work'counted.new', booked(cfg~ROOT); address system 'mv "'work'counted.new" "'work'counted"'; end; iterate; end
  now = fileBytes(work'clock'); call setClock clock; sid = signIn(pl, mailer, 'tom@example.test'); at = token(pl, sid, CID, RURI, RES); call putText work'token.new', at; address system 'mv "'work'token.new" "'work'token"'; call putText work'set.new', now; address system 'mv "'work'set.new" "'work'set"'
end
x = li~stop
exit 0

setClock: procedure expose work
  use arg clock; t = fileBytes(work'clock')~strip('B', '0a'x); clock~fixed = .DateTime~new(t~left(4), t~substr(6, 2), t~substr(9, 2), t~substr(12, 2), t~substr(15, 2), t~substr(18, 2)); return
/* the lines METER of the core's own book, added up for each plugin */
booked: procedure expose work
  use arg root; sum = .directory~new; call SysFileTree work || '*_journal.log', 'jf.', 'FOS'
  do i = 1 to jf.0
    s = .stream~new(jf.i); if s~open('read shared') \== 'READY:' then iterate; t = s~charIn(1, s~chars); s~close
    do line over t~makeArray; p = line~pos('METER '); if p = 0 then iterate; parse value line~substr(p) with . id name n .; if name~pos(id'.') \= 1 | \n~datatype('N') then iterate; if \sum~hasIndex(name) then sum[name] = 0; sum[name] = sum[name] + n; end
  end
  t = ''; do k over sum~allIndexes~sort; t = t || k sum[k] || '0a'x; end; return t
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


token: procedure expose verifier
  use arg svc, s, client, ruri, res
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', res, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', res))
  return t~BODY['access_token']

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

copyFile: procedure
  use arg f, destDir
  address system "cp '"f"' '"destDir"/'"
  return

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = .JsonString~new(arg(i + 1))
  end
  return d

isError: procedure
  use arg r
  if \r~isA(.directory) then return .false
  if \r~hasIndex('isError') then return .false
  return r['isError']~value = 1

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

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


::class RecordedFetcher
::constant module_version "0.1-dev3"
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
::requires "CornermanAllowance.cls"
::requires "CornermanListener.cls"
::requires "CornermanService.cls"
::requires "CornermanEgress.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
