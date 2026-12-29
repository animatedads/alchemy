/* unit_oauth.rex -- C8, OAuth for MCP clients, against the sealed
 * expectations O01-O21 in tests/oauth/expected.txt (REQ-00008283).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-06.
 * Usage: rexx unit_oauth.rex WORKDIR HOLDPKG [BRIDGE]
 * A US main (newyork1), its spare (london2) restored from main's snapshot,
 * and a UKEU node (london1) joined for the tenant move. Client metadata
 * documents come from a recorded fetcher. The OAuth and statement keys are
 * test keys made in scratch and deleted with it.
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
RURI = 'https://client.example.com/callback'
seen = ''    /* every answer and log text, for O20 */

keys = work || 'keys'
address system "mkdir -p '"keys"'"
oauthKey = .ShKeyVault~writeMasterFile(keys || sep || 'oauth.key')
stmtKey = .ShKeyVault~writeMasterFile(keys || sep || 'statement.key')
xferKey = .ShKeyVault~writeMasterFile(keys || sep || 'transfer.key')
pdir = work || 'policies'
address system "mkdir -p '"pdir"'"

mainCfg = config('main', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', 1)
spareCfg = config('spare', 'role=MAIN epoch=2 main=london2', 'london2', 'US', 1)
noKeyCfg = config('nokey', 'role=MAIN epoch=1 main=newyork2', 'newyork2', 'US', 0)
ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', 'UKEU', 1)
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 6, 17, 0, 0)
fetch = .RecordedFetcher~new
doc = '{"client_id":"' || CID || '","client_name":"Example MCP Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}'
fetch~put(CID, 200, doc)
main = .ShCornerman~new(mainCfg, mailer, transport, clock)
main~oauth~fetcher = fetch
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
main~peer = .ShLocalPeer~new(uk)
uk~peer = .ShLocalPeer~new(main)
sid = signIn(main, mailer, 'tom@example.test')
acc = main~signin~resolve(sid)

/* O01 */
p1 = main~oauth~protectedResourceMetadata('/.well-known/oauth-protected-resource')
p2 = main~oauth~protectedResourceMetadata('/.well-known/oauth-protected-resource/mcp')
ok = p1~STATUS = 200 & p2~STATUS = 200
if ok then do
  b = p1~BODY
  ok = b['resource'] = RES & b['authorization_servers']~items = 1 & b['authorization_servers'][1] = ISS & b['scopes_supported']~makeString('L', ' ') = 'cornerman' & b['bearer_methods_supported']~makeString('L', ' ') = 'header'
  ok = ok & p2~BODY['resource'] = RES
end
call report 'O01', ok, p1~STATUS p2~STATUS

/* O02 */
m = main~oauth~serverMetadata~BODY
ok = m['issuer'] = ISS & m['authorization_endpoint'] = ISS || '/authorize' & m['token_endpoint'] = ISS || '/token' & m['registration_endpoint'] = ISS || '/register'
ok = ok & m['response_types_supported']~makeString('L', ' ') = 'code' & m['grant_types_supported']~makeString('L', ' ') = 'authorization_code refresh_token'
ok = ok & m['code_challenge_methods_supported']~makeString('L', ' ') = 'S256' & m['token_endpoint_auth_methods_supported']~makeString('L', ' ') = 'none'
ok = ok & .JSON~toJSON(m)~pos('"client_id_metadata_document_supported":true') > 0 & .JSON~toJSON(m)~pos('"authorization_response_iss_parameter_supported":true') > 0
call report 'O02', ok, .JSON~toJSON(m)

/* O03 */
c1 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), .directory~new)
ok = c1~isA(.directory)
if ok then do
  h = c1~HEADERS['WWW-Authenticate']
  ok = c1~STATUS = 401 & h~pos('Bearer') = 1 & h~pos('resource_metadata="' || ISS || '/.well-known/oauth-protected-resource/mcp"') > 0 & h~pos('scope="cornerman"') > 0
end

/* O04 */
r4a = main~oauth~resolveClient(CID)
ok4 = r4a~isA(.directory)
if ok4 then ok4 = r4a~NAME = 'Example MCP Client' & r4a~REDIRECTS[1] = RURI
fetch~put('https://bad.example.com/a.json', 200, '{"client_id":"https://evil.example.com/a.json","client_name":"x","redirect_uris":["https://bad.example.com/cb"]}')
fetch~put('https://bad.example.com/b.json', 200, '{"client_id":"https://bad.example.com/b.json","redirect_uris":["https://bad.example.com/cb"]}')
fetch~put('https://bad.example.com/c.json', 200, 'not json')
ok4 = ok4 & main~oauth~resolveClient('https://bad.example.com/a.json') = 'invalid_client' & main~oauth~resolveClient('https://bad.example.com/b.json') = 'invalid_client' & main~oauth~resolveClient('https://bad.example.com/c.json') = 'invalid_client'
call report 'O04', ok4, r4a~string

/* O05 */
big = '{"client_id":"https://big.example.com/c.json","client_name":"' || copies('x', 5200) || '","redirect_uris":["https://big.example.com/cb"]}'
fetch~put('https://big.example.com/c.json', 200, big)
n0 = fetch~calls
refused = .array~of('http://client.example.com/c.json', 'https://client.example.com', 'https://client.example.com/', 'https://10.0.0.5/c.json', 'https://[::1]/c.json', 'https://localhost/c.json', 'https://metadata.internal/c.json')
ok5 = 1
do u over refused
  if main~oauth~resolveClient(u) <> 'invalid_client' then ok5 = 0
end
ok5 = ok5 & fetch~calls = n0
ok5 = ok5 & main~oauth~resolveClient('https://big.example.com/c.json') = 'invalid_client'
call report 'O05', ok5, n0 fetch~calls

/* O06 */
reg = main~oauth~register(jd('redirect_uris', .array~of('http://127.0.0.1:33418/callback'), 'client_name', 'Old Client', 'token_endpoint_auth_method', 'none'))
regBad1 = main~oauth~register(jd('redirect_uris', .array~of('https://x.example.com/cb'), 'token_endpoint_auth_method', 'client_secret_basic'))
regBad2 = main~oauth~register(jd('redirect_uris', .array~of('http://evil.example.com/cb')))
ok = reg~STATUS = 201 & regBad1~STATUS = 400 & regBad2~STATUS = 400
if ok then do
  dcrId = reg~BODY['client_id']
  ok = dcrId~left(4) = 'dcr-' & main~oauth~resolveClient(dcrId)~isA(.directory) & regBad2~BODY['error'] = 'invalid_redirect_uri'
end
call report 'O06', ok, reg~STATUS regBad1~STATUS regBad2~STATUS

/* O07 */
verifier = 'v' || copies('A1b2C3d4', 6)
chal = .Pkce~challenge(verifier)
base = jd('client_id', CID, 'redirect_uri', RURI, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', RES, 'scope', 'cornerman', 'state', 'st-1')
a7a = main~oauth~authorize(with(base, 'client_id', 'https://nobody.example.com/c.json'), sid)
a7b = main~oauth~authorize(with(base, 'redirect_uri', 'https://client.example.com/other'), sid)
call report 'O07', a7a~STATUS = 400 & a7a~LOCATION = '' & a7b~STATUS = 400 & a7b~LOCATION = '', a7a~STATUS a7b~STATUS a7b~LOCATION

/* O08 */
a8a = main~oauth~authorize(with(base, 'response_type', 'token'), sid)
a8b = main~oauth~authorize(with(base, 'code_challenge', ''), sid)
a8c = main~oauth~authorize(with(base, 'code_challenge_method', 'plain'), sid)
a8d = main~oauth~authorize(with(base, 'resource', 'https://cornerman-sovereign.rasenfalcon.com/mcp'), sid)
ok = a8a~STATUS = 302 & qp(a8a~LOCATION, 'error') = 'invalid_request' & qp(a8b~LOCATION, 'error') = 'invalid_request' & qp(a8c~LOCATION, 'error') = 'invalid_request' & qp(a8d~LOCATION, 'error') = 'invalid_target'
ok = ok & qp(a8a~LOCATION, 'state') = 'st-1' & a8a~LOCATION~left(RURI~length) = RURI
call report 'O08', ok, a8a~LOCATION a8d~LOCATION

/* O09 */
codesBefore = rowCount(mainCfg, 'code')
a9 = main~oauth~authorize(base, '')
call report 'O09', a9~KIND = 'SIGN_IN' & rowCount(mainCfg, 'code') = codesBefore & a9~LOCATION = '', a9~KIND

/* O10 */
a10 = main~oauth~authorize(base, sid)
tx = a10~HEADERS['X-Cornerman-Tx']
ok = a10~KIND = 'CONSENT' & a10~BODY~pos('Example MCP Client') > 0 & a10~BODY~pos('client.example.com') > 0 & rowCount(mainCfg, 'code') = codesBefore
d10 = main~oauth~approve(tx, sid, .false)
ok = ok & qp(d10~LOCATION, 'error') = 'access_denied' & rowCount(mainCfg, 'code') = codesBefore
call report 'O10', ok, a10~KIND d10~LOCATION

/* O11 */
a11 = main~oauth~authorize(base, sid)
ap = main~oauth~approve(a11~HEADERS['X-Cornerman-Tx'], sid, .true)
code = qp(ap~LOCATION, 'code')
ok = ap~STATUS = 302 & code <> '' & qp(ap~LOCATION, 'state') = 'st-1' & qp(ap~LOCATION, 'iss') = ISS
call report 'O11', ok, ap~LOCATION
seen = seen ap~LOCATION

/* O12 */
tk = main~oauth~token(jd('grant_type', 'authorization_code', 'code', code, 'client_id', CID, 'redirect_uri', RURI, 'code_verifier', verifier, 'resource', RES))
ok = tk~STATUS = 200
if ok then do
  at = tk~BODY['access_token']
  rt = tk~BODY['refresh_token']
  cl = claimsOf(at)
  ok = tk~BODY['token_type'] = 'Bearer' & rt <> '' & cl['iss'] = ISS & cl['aud'] = RES & cl['sub'] = acc~ACCOUNT & cl['client_id'] = CID & cl['scope'] = 'cornerman' & cl['exp'] - cl['iat'] = 3600 & cl~hasIndex('gid') & headerOf(at)['alg'] = 'HS256'
end
call report 'O12', ok, tk~STATUS
seen = seen answerText(tk)

/* O15 (good token first) */
g15 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basket'), hdr(at))
okGood = g15~isA(.WireUIResult)
if okGood then okGood = g15~ok

/* O03 continued: a token in the query string is refused even if valid */
c3q = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), .directory~new, jd('access_token', at))
ok3 = ok & c3q~isA(.directory)
if ok3 then ok3 = c3q~STATUS = 401
call report 'O03', ok3, c1~STATUS

/* O13 */
tk2 = main~oauth~token(jd('grant_type', 'authorization_code', 'code', code, 'client_id', CID, 'redirect_uri', RURI, 'code_verifier', verifier, 'resource', RES))
after = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'basket'), hdr(at))
rAfter = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', rt, 'client_id', CID))
ok = tk2~STATUS = 400 & tk2~BODY['error'] = 'invalid_grant' & after~isA(.directory) & rAfter~STATUS = 400
if ok then ok = after~STATUS = 401
/* a code older than 120 seconds */
a13 = main~oauth~authorize(base, sid)
ap13 = main~oauth~approve(a13~HEADERS['X-Cornerman-Tx'], sid, .true)
clock~fixed = clock~fixed~addSeconds(121)
tk13 = main~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap13~LOCATION, 'code'), 'client_id', CID, 'redirect_uri', RURI, 'code_verifier', verifier, 'resource', RES))
ok = ok & tk13~STATUS = 400 & tk13~BODY['error'] = 'invalid_grant'
call report 'O13', ok, tk2~STATUS after~STATUS rAfter~STATUS tk13~STATUS

/* O14 */
ok14 = 1
do bad over .array~of('verifier', 'client', 'redirect', 'resource')
  a = main~oauth~authorize(base, sid)
  c = qp(main~oauth~approve(a~HEADERS['X-Cornerman-Tx'], sid, .true)~LOCATION, 'code')
  f = jd('grant_type', 'authorization_code', 'code', c, 'client_id', CID, 'redirect_uri', RURI, 'code_verifier', verifier, 'resource', RES)
  select
    when bad = 'verifier' then f['code_verifier'] = 'w' || copies('Z9y8X7w6', 6)
    when bad = 'client' then f['client_id'] = dcrId
    when bad = 'redirect' then f['redirect_uri'] = 'https://client.example.com/other'
    otherwise f['resource'] = 'https://cornerman-sovereign.rasenfalcon.com/mcp'
  end
  t = main~oauth~token(f)
  again = main~oauth~token(jd('grant_type', 'authorization_code', 'code', c, 'client_id', CID, 'redirect_uri', RURI, 'code_verifier', verifier, 'resource', RES))
  if t~STATUS <> 400 | again~STATUS <> 400 then ok14 = 0
  if bad = 'resource' then if t~BODY['error'] <> 'invalid_target' then ok14 = 0
end
call report 'O14', ok14

/* a fresh grant for the rest */
gr = grant()
at = gr~BODY['access_token']
rt = gr~BODY['refresh_token']
seen = seen answerText(gr)

/* O15 */
bad15 = .array~new
ukTok = forge(at, 'aud', 'https://cornerman-sovereign.rasenfalcon.com/mcp')
bad15~append(ukTok)
bad15~append(at~left(at~length - 2) || 'AA')
bad15~append(algNone(at))
expTok = forge(at, 'exp', 1000)
bad15~append(expTok)
ok15 = okGood
do t over bad15
  r = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(t))
  if \r~isA(.directory) then ok15 = 0
  else if r~STATUS <> 401 | r~HEADERS['WWW-Authenticate']~pos('invalid_token') = 0 then ok15 = 0
end
/* a revoked grant and an account no longer here are tested in O18 and O21 */
call report 'O15', ok15, okGood

/* O16 */
r16 = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', rt, 'client_id', CID, 'resource', RES))
ok = r16~STATUS = 200
if ok then do
  at2 = r16~BODY['access_token']
  rt2 = r16~BODY['refresh_token']
  seen = seen answerText(r16)
  okNew = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(at2))~isA(.WireUIResult)
  reuse = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', rt, 'client_id', CID))
  newDead = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', rt2, 'client_id', CID))
  atDead = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(at2))
  ok = rt2 \== rt & okNew & reuse~STATUS = 400 & newDead~STATUS = 400 & atDead~isA(.directory)
  ok = ok & grepDir(mainCfg~ROOT, rt) = 0 & grepDir(mainCfg~ROOT, rt2) = 0 & sqlCount(mainCfg, "SELECT count(*) AS n FROM refresh WHERE hash = '" || .SHA256~new(rt)~digest~lower || "'") = 1
  /* lapse after 30 days */
  g = grant()
  clock~fixed = clock~fixed~addDays(31)
  sid = signIn(main, mailer, 'tom@example.test')
  late = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', g~BODY['refresh_token'], 'client_id', CID))
  ok = ok & late~STATUS = 400
end
call report 'O16', ok, r16~STATUS

/* O17: failover */
gr = grant()
at = gr~BODY['access_token']
rt = gr~BODY['refresh_token']
snap = work || 'main-snap.zip'
s17 = main~snapshot(snap)
spare = .ShCornerman~new(spareCfg, mailer, transport, clock)
rs = spare~restore(snap)
c17a = spare~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(at))
r17 = spare~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', rt, 'client_id', CID))
ok = s17 = 'OK' & rs = 'OK' & c17a~isA(.WireUIResult) & r17~STATUS = 200
if ok then do
  cl = claimsOf(r17~BODY['access_token'])
  txt = .JSON~toJSON(cl)
  ok = txt~pos('newyork1') = 0 & txt~pos('london2') = 0 & cl['iss'] = ISS & spare~oauth~issuer = main~oauth~issuer
end
call report 'O17', ok, s17 rs c17a~class r17~STATUS
seen = seen answerText(r17)

/* O18 */
gr = grant()
at = gr~BODY['access_token']
rt = gr~BODY['refresh_token']
rv = main~revokeClient(CID, sid)
r18a = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(at))
r18b = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', rt, 'client_id', CID))
ok = rv~code = 'REVOKED' & r18a~isA(.directory) & r18b~STATUS = 400
if ok then ok = r18a~STATUS = 401
call report 'O18', ok, rv~code r18b~STATUS

/* O19 */
nk = .ShCornerman~new(noKeyCfg, mailer, transport, clock)
nk~oauth~fetcher = fetch
nkSid = signIn(nk, mailer, 'nk@example.test')
a19 = nk~oauth~authorize(base, nkSid)
t19 = nk~oauth~token(jd('grant_type', 'authorization_code', 'code', 'x', 'client_id', CID))
c19 = nk~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(at))
ok = a19~STATUS = 503 & a19~BODY~pos('temporarily_unavailable') > 0 & t19~STATUS = 503 & t19~BODY['error'] = 'temporarily_unavailable' & c19~isA(.directory) & \nk~oauth~ready
if ok then ok = c19~STATUS = 401
call report 'O19', ok, a19~STATUS t19~STATUS

/* O21: move a tenant into its zone; its OAuth state goes with nothing left behind */
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE', 'ZONE.PERSONAL=UKEU')
zSid = signIn(main, mailer, 'zed@zz.example')
zAcc = main~signin~resolve(zSid)
zg = grantFor(zSid)
zat = zg~BODY['access_token']
zrt = zg~BODY['refresh_token']
main~reloadPolicies
uk~reloadPolicies
z1 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(zat))
z2 = main~mcpCall('SLEEPERHOLD.SLOT.SEARCH', args('text', 'x'), hdr(zat))
z3 = main~oauth~token(jd('grant_type', 'refresh_token', 'refresh_token', zrt, 'client_id', CID))
ok = z1~isA(.WireUIResult)
if ok then ok = z1~code = 'REFER' & z1~value['moved'] = 'MOVED'
ok = ok & z2~isA(.directory) & z3~STATUS = 400
if ok then ok = z2~STATUS = 401
ok = ok & sqlCount(mainCfg, "SELECT count(*) AS n FROM oauth_grant WHERE account = '" || zAcc~ACCOUNT || "'") = 0 & grepDir(mainCfg~ROOT, zAcc~ACCOUNT) = 0
call report 'O21', ok, z1~code z2~STATUS z3~STATUS

/* O20: no token, refresh token, code or verifier in logs, records or error answers */
leaks = ''
secrets = .array~of(verifier, code, at, rt, zat, zrt)
do s over secrets
  if s = '' then iterate
  do d over .array~of(mainCfg~LOGS, spareCfg~LOGS, ukCfg~LOGS, noKeyCfg~LOGS)
    if grepDir(d, s) > 0 then leaks = leaks '[log' s~left(12) || ']'
  end
  if grepDir(mainCfg~ROOT, s) > 0 then leaks = leaks '[store' s~left(12) || ']'
  do e over .array~of(tk2, rAfter, tk13, reuse, newDead, r18b, t19, a7a, a7b, a19)
    if answerText(e)~pos(s) > 0 then leaks = leaks '[answer' s~left(12) || ']'
  end
end
call report 'O20', leaks = '', leaks

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
grant:
  return grantFor(sid)

grantFor:
  use arg gsid
  a = main~oauth~authorize(base, gsid)
  ap = main~oauth~approve(a~HEADERS['X-Cornerman-Tx'], gsid, .true)
  return main~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', CID, 'redirect_uri', RURI, 'code_verifier', verifier, 'resource', RES))

config:
  use arg name, roleLine, nodeName, zoneName, withKey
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
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"c~SECRETS"/'"
  if withKey then address system "cp '"keys"/oauth.key' '"c~SECRETS"/'"
  /* main and spare of one zone share every secret (C2) */
  if name = 'spare' then address system "cp '"work"main/secrets/vault.key' '"c~SECRETS"/vault.key'"
  return c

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

with: procedure
  use arg d, k, v
  n = d~copy
  n[k] = v
  return n

hdr: procedure
  use arg tok
  d = .directory~new
  d['Authorization'] = 'Bearer' tok
  return d

qp: procedure
  /* a query parameter of a redirect Location */
  use arg loc, name
  parse var loc . '?' q
  do p over q~makeArray('&')
    parse var p k '=' v
    if k = name then return .AuthUriCodec~decodeComponent(v)
  end
  return ''

claimsOf: procedure
  use arg tok
  parse var tok . '.' p '.' .
  return .JSON~fromJSON(.AuthBase64Url~decode(p))

headerOf: procedure
  use arg tok
  parse var tok h '.' .
  return .JSON~fromJSON(.AuthBase64Url~decode(h))

forge: procedure
  /* the token with one claim changed and the signature kept */
  use arg tok, k, v
  parse var tok h '.' p '.' s
  c = .JSON~fromJSON(.AuthBase64Url~decode(p))
  c[k] = v
  return h || '.' || .AuthBase64Url~encode(.JSON~toJSON(c)) || '.' || s

algNone: procedure
  use arg tok
  parse var tok h '.' p '.' s
  hh = .directory~new
  hh['alg'] = 'none'
  hh['typ'] = 'JWT'
  return .AuthBase64Url~encode(.JSON~toJSON(hh)) || '.' || p || '.'

answerText: procedure
  use arg a
  if a == .nil then return ''
  if a~isA(.WireUIResult) then return a~code a~detail
  b = a~BODY
  t = a~LOCATION
  if b~isA(.string) then return t b
  return t .JSON~toJSON(b)

rowCount: procedure expose sep
  use arg c, table
  s = .RexxSqlSqliteSession~open(c~ROOT || sep || 'oauth.sqlite')
  r = s~execute('SELECT count(*) AS n FROM' table)
  s~close
  return r~rows[1]['N']

sqlCount: procedure expose sep
  use arg c, sql
  s = .RexxSqlSqliteSession~open(c~ROOT || sep || 'oauth.sqlite')
  r = s~execute(sql)
  s~close
  return r~rows[1]['N']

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

::class RecordedFetcher
/* stands in for the live HTTPS fetch of client metadata documents */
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
