/* unit_core.rex - the browser plugin in the REAL Cornerman core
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
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=browser version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=browser default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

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


/* the tools each caller is shown */
tn = names(pl~mcpTools(hdr(tomAt))); rn = names(pl~mcpTools(hdr(ritaAt)))
call report 'BC01', tn == ' browser.back browser.choose browser.click browser.close browser.fetch browser.read browser.result browser.searches browser.show browser.submit browser.type' & rn == '', tn '/' rn
/* open: an order at once, the page from the host */
call time 'R'
o = body(pl~mcpToolCall('browser.fetch', jargs('url', base'/form'), hdr(tomAt)))
took = time('E')
call report 'BC02', o['state'] == 'WORKING' & took < 1, flat(o) took
early = body(pl~mcpToolCall('browser.result', jargs('order', o['order']), hdr(tomAt)))
call report 'BC03', early['state'] == 'WORKING', flat(early)
r = wait(o['order'], tomAt)
call report 'BC04', r['state'] == 'DONE' & r['result']['page']['title'] == 'Form' & r['result']['untrusted'], flat(r)
/* another customer has the order's number */
x = pl~mcpToolCall('browser.result', jargs('order', o['order']), hdr(annAt))
y = body(x)
theirs = isError(x)
if \theirs then theirs = y['state'] == 'WORKING' & \y~hasIndex('result')
call report 'BC05', theirs, flatv(x)
/* a form that sends: nothing goes out */
ref = refOf(r, 'Name'); send = refOf(r, 'Send it')
r = wait(body(pl~mcpToolCall('browser.type', jargs('ref', ref, 'text', "Zo" || 'c3ab'x "& Co"), hdr(tomAt)))['order'], tomAt)
call report 'BC06', r['result']['code'] == 'OK' & flat(r)~pos('Zo' || 'c3ab'x) > 0, flat(r)
r = wait(body(pl~mcpToolCall('browser.click', jargs('ref', send), hdr(tomAt)))['order'], tomAt)
call report 'BC07', r['result']['code'] == 'NEEDS_APPROVAL' & posts() = 0 & .CmJson~canon(r)~pos('prefilled') = 0, flat(r)
/* there is no tool to approve with */
x = pl~mcpToolCall('browser.approve', jargs('id', r['result']['approval']['id']), hdr(tomAt))
call report 'BC08', isError(x) & posts() = 0, flatv(x)
/* what the core refuses before the plugin sees it */
codes = errCode(pl~mcpToolCall('browser.fetch', jargs(), hdr(tomAt))) errCode(pl~mcpToolCall('browser.fetch', jargs('url', base, 'x', '1'), hdr(tomAt))) errCode(pl~mcpToolCall('browser.result', jargs('order', '../../../etc/passwd..zz'), hdr(tomAt)))
call report 'BC09', codes == 'INVALID_ARGUMENT INVALID_ARGUMENT INVALID_ARGUMENT', codes
x = pl~mcpToolCall('browser.fetch', jargs('url', base), hdr(ritaAt))
call report 'BC10', isError(x), flatv(x)
/* a site that the rules do not name */
r = wait(body(pl~mcpToolCall('browser.fetch', jargs('url', 'https://example.com/'), hdr(tomAt)))['order'], tomAt)
call report 'BC11', r['result']['code'] == 'REFUSED', flat(r)
/* the person says yes, with the command */
r = wait(body(pl~mcpToolCall('browser.fetch', jargs('url', base'/form'), hdr(tomAt)))['order'], tomAt)
r = wait(body(pl~mcpToolCall('browser.click', jargs('ref', refOf(r, 'Send it')), hdr(tomAt)))['order'], tomAt)
address system "rexx '"cbin"/approve.rex' '"spool"' yes" r['result']['approval']['id'] "> /dev/null"
do 40 while posts() = 0; call SysSleep 0.25; end
r = wait(body(pl~mcpToolCall('browser.read', jargs(), hdr(tomAt)))['order'], tomAt)
call report 'BC12', posts() = 1 & flat(r)~pos('was sent') > 0, posts() flat(r)
call report 'BC13', reg~guardRefusals = 0, reg~guardRefusals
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
::requires "TestZones.cls"
::requires "json.cls"
