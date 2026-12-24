/* try_signed.rex - the way an operator installs it, on a node made for the
 *  test: draft, sign and check plugins.book with Cornerman's own tool, start the
 *  service, and read real web sites. The zone.key is made here and thrown away;
 *  this never touches a real node or a real key. Architecture: Tom Dyer (24 Dec
 *  2026: "approve the signature addition for testing"). Code: Claude (Opus 5.6).
 *  Built on unit_core.rex - the browser plugin in the REAL Cornerman core
 *  (oorexx_cornerman v0.1-dev30, by the Cornerman chat), with a browser host
 *  beside it: BC01 to BC13. The node set-up and its small helpers are those of
 *  the rules plugin's and Teach's unit_core.rex, which follow Cornerman's own
 *  tests/unit_plugins.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026. */
parse arg work holdDir bridge plugDir here base logFile spool cbin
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
pdest = cfg~PLUGINS || sep || 'browser'
call mkdir pdest
mtext = fileText(plugDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile plugDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile plugDir || f['path'], pdest
end
key = cfg~SECRETS || sep || 'zone.key'
address system "chmod 600 '"key"'"
bookFile = cfg~SECRETS || sep || 'plugins.book'
/* draft and sign, as "cornerman.rex book draft|sign|check plugins" do */
drafter = .CmBookTool~new(cfg, .false); dcode = drafter~draft('plugins')
dtext = drafter~draftLines
draft = work || 'plugins.draft'
call writeLines draft, dtext
call report 'TS01', dcode = 0 & dtext~items = 2 & dtext~lastItem~pos('id=browser version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower) > 0, dtext~toString('L', '|')
signer = .CmBookTool~new(cfg, .false); scode = signer~sign('plugins', draft)
ccode = .CmBookTool~new(cfg, .false)~check('plugins')
call report 'TS02', scode = 0 & ccode = 0 & .CmPluginBook~new(bookFile, key)~ok, scode ccode signer~out~toString('L', '|')
/* what must not load: a changed book, another key, a changed plugin file */
text = fileText(bookFile)
bad = work || 'changed.book'
call charout bad, text~changeStr('default=ON', 'default=OFF'); call charout bad
other = work || 'other.key'
x = .ShKeyVault~writeMasterFile(other)
call report 'TS03', \.CmPluginBook~new(bad, key)~ok & \.CmPluginBook~new(bookFile, other)~ok, 'a changed book or another key was taken'
surface = pdest || sep || 'CmBrowserSurface.cls'
stext = fileText(surface)
call charout surface, '/* one line more */' || '0a'x; call charout surface
signer = .CmBookTool~new(cfg, .false); xcode = signer~sign('plugins', draft)
call report 'TS04', xcode \= 0 & signer~out~toString('L', '|')~pos('MANIFEST_REFUSED') > 0 & fileText(bookFile) == text, xcode signer~out~toString('L', '|')
call SysFileDelete surface
call charout surface, stext; call charout surface

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'browser')
if st[1] \== 'AVAILABLE' then do
  say 'BC01 FAIL the plugin did not load:' mf~problem st[1] st[2]; exit 0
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


call report 'TS05', st[1] == 'AVAILABLE', st[1]
/* real web sites, through the plugin, the host and its worker */
n = 5
do page over .array~of('https://www.gov.uk/|GOV.UK|passport', 'https://news-cy.com/|NEWS-CY|Cyprus', 'https://narkive.com/|arkive|')
  n = n + 1
  parse var page url '|' title '|' words
  call time 'R'
  if words == '' then a = jargs('url', url)
  else a = jargs('url', url, 'show', words)
  r = wait(body(pl~mcpToolCall('browser.fetch', a, hdr(tomAt)))['order'], tomAt)
  good = r~hasIndex('result')
  if good then good = r['result']['code'] == 'OK'
  if good then good = r['result']['page']['title']~pos(title) > 0
  call report 'TS0' || n, good, flat(r)~left(400)
  if good then say '   ' url time('E')~format(,1) 'seconds,' r['result']['page']['lines'] 'lines;' r['result']['notices']~toString('L', '; ')~left(150)
end
call report 'TS09', reg~guardRefusals = 0, reg~guardRefusals
exit 0

wait:
  use arg oid, at
  do 400
    answer = body(pl~mcpToolCall('browser.result', jargs('order', oid), hdr(at)))
    if answer~hasIndex('state') then if answer['state'] == 'DONE' then return answer
    call SysSleep 0.25
  end
  return answer
refOf: procedure
  use arg r, label
  do e over r['result']['elements']; if e['label'] == label then return e['ref']; end
  return 'p0e0'
posts: procedure expose logFile
  n = 0
  do l over .stream~new(logFile)~arrayIn; if l~word(1) == 'POST' then n = n + 1; end
  return n

names: procedure
  use arg l
  out = .array~new
  do t over l['tools']; if t['name']~left(8) == 'browser.' then out~append(t['name']); end
  s = ''; do n over out~sort; s = s n; end
  return s
body: procedure
  use arg r
  if \r~hasIndex('structuredContent') then return r
  return .json~new~fromJson(.CmJson~canon(r['structuredContent']))
flat: procedure
  use arg r
  return .CmJson~canon(r)~left(3000)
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
::constant module_version "0.1-dev4"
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
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "CornermanBooks.cls"
::requires "TestZones.cls"
::requires "json.cls"
