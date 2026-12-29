/* unit_faults.rex -- dev44: what the log says about an error, against the sealed expectations FL01-FL09 (tests/faults/expected.txt).
 * PV23 is run_tests.sh's own.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), Cornerman chat, 2026-12-28.
 * Usage: rexx tests/with_crypto.rex tests/unit_faults.rex WORKDIR HOLDPKG BRIDGE
 * Prints "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
.local~faultLog = .array~new; .local~faultWay = ''
signal on syntax name died
li = .nil; webN = 0
site = 'https://cornerman.rasenfalcon.com'
nl = '0a'x
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=cornerman.rasenfalcon.com -addext "subjectAltName=DNS:cornerman.rasenfalcon.com"'
address system 'chmod 600 "'work'tls.key"'
clock = .ShClock~new; clock~fixed = .DateTime~new(2026, 12, 23, 14, 0, 0)
mailer = .ShRecordedMailer~new
CARD = .array~of('CORNERMAN-WLU-BOOK 1', 'CARD test CARD-8', 'PLAN MONTHLY 1', 'RATE DESK.WORK 0.5', 'RATE PROV.LOOKUPS 0.1')
cfg = node('n1', .array~of('desk'), CARD); svc = .ShCornerman~enhanced(faulty(), cfg, mailer, .ShRecordedTransport~new, clock)
sid = signIn(svc, mailer, 'tom@example.test'); at = bearer(sid); none = .directory~new
lc = cfg~copy; lc~LISTENPORT = 0; lc~TLSCERT = work'tls.crt'; lc~TLSKEY = work'tls.key'; lc~LISTENWORKERS = 4; lc~LISTENHOSTS = 'cornerman.rasenfalcon.com'
li = .CmListener~new(lc); x = li~start(svc)
/* ---- FL01, FL02 ---- */
.local~faultWay = 'ADD'; w = web('GET', '/api/desk-review/x', ''); l = last(cfg, 'http handler failed')
call report 'FL01', w[1] = 500 & w[2]~pos('SECRET') = 0 & l~pos(' 41.1 ') > 0 & (logText(cfg) || .faultLog~toString)~pos('SECRET') = 0, w[1] l
call report 'FL02', l~pos(errortext(41)) > 0 & l~pos('at unit_faults.rex line' .AddLine~is) > 0 & l~pos('CornermanListener') = 0, l '| wanted line' .AddLine~is
/* ---- FL03 ---- */
.local~faultWay = 'RAISE'; w = web('GET', '/api/desk-review/x', ''); l = last(cfg, 'http handler failed')
call report 'FL03', w[1] = 500 & l~pos(' 88.900 ') > 0 & l~pos('at unit_faults.rex line') > 0 & (logText(cfg) || .faultLog~toString)~pos('SECRET') = 0, w[1] l
/* ---- FL08 ---- */
.local~faultWay = 'USER'; w = web('GET', '/api/desk-review/x', ''); f1 = .CmFault~of(thrown('USER'))~string; f2 = .CmFault~of(thrown('NOMETHOD'))~string; f3 = .CmFault~of(thrown('ODD'))~string
call report 'FL08', f1~pos('condition USER BROKEN at unit_faults.rex line') = 1 & f2~pos('condition NOMETHOD at unit_faults.rex line') = 1 & f3~pos('condition USER ABC1ODD2 at') = 1 & (f1 f2 f3)~pos('SECRET') = 0, f1 '|' f2 '|' f3
.local~faultWay = ''; x = li~stop
/* FL04 is asked where a plugin has a process of its own: tests/unit_ownmi.rex */
/* ---- FL05 ---- */
cfg5 = node('n5', .array~of('desk'), CARD); s5 = .ShCornerman~enhanced(faulty(), cfg5, mailer, .ShRecordedTransport~new, clock); x = s5~chargeBadly; l = last(cfg5, 'allowance not charged')
call report 'FL05', l~pos('tenant T1 request R1') > 0 & l~pos(' line ') > 0 & l~pos('.cls') > 0 & (logText(cfg5) || .faultLog~toString)~pos('SECRET') = 0, l
/* ---- FL06 ---- */
r = .BareBroker~new~dispatch('SLEEPERHOLD.OPINION.PREPARE', 'abc-SECRET', 'T1'); t = r~code r~detail
call report 'FL06', t~pos('INTERNAL') = 1 & t~pos(' line ') > 0 & t~pos('.cls') > 0 & t~pos('SECRET') = 0, t
/* ---- FL07 ---- */
sv = .FakeServer~new; bw = .BrokenWire~new; x = .CmConnection~new(sv, bw, bw, bw)~step
call report 'FL07', sv~said~pos('connection: 41.1') = 1 & sv~said~pos('at unit_faults.rex line') > 0 & sv~said~pos('SECRET') = 0, sv~said
/* ---- FL09 ---- */
ok = 1; bad = ''; allowed = .set~new; do a over .stream~new(here'tests/faults/allowed.txt')~arrayIn; if a~strip \== '' & a~left(1) \== '#' then allowed~put(a~word(1) a~word(2)); end
call SysFileTree here'*.cls', 'core.', 'FO'
do i = 1 to core.0
  file = filespec('name', core.i); n = 0
  do l over .stream~new(core.i)~arrayIn
    n += 1; if l~upper~pos('~MESSAGE') = 0 | l~upper~pos('R~MESSAGE') > 0 | file == 'CornermanFault.cls' then iterate
    y = 0; do a over allowed; if a~word(1) == file then if a~word(2) == '*' | l~pos(a~word(2)) > 0 then y = 1; end; if \y then do; ok = 0; bad = bad file':'n; end
  end
end
call report 'FL09', ok, bad
say 'VERSIONS' .ShCornerman~module_version .CmFault~module_version .CmHttpDoor~module_version .CmConnection~module_version .ShServiceBroker~module_version .CmWire~module_version /* PV23 reads this (run_tests.sh) */
return 0

died:
  c = condition('O')
  say 'TEST DIED line' sigl c~code c~message
  if li \== .nil then x = li~stop(3)
  exit 1

/* ------------------------------------------------------------------ */
last: procedure
  use arg c, w
  r = ''; do l over logText(c)~makeArray~~appendAll(.faultLog); if l~pos(w) > 0 then r = l; end
  return r
thrown: procedure
  parse arg kind; v = 'abc-SECRET'      /* RAISE goes to the caller, so a method raises and this one catches */
  signal on any name caught
  if kind == 'USER' then x = .Thrower~broken
  if kind == 'NOMETHOD' then x = v~abcSECRET
  if kind == 'ODD' then x = .Thrower~odd
  return .nil
caught: return condition('O')
faulty: procedure
  d = .directory~new; d['HASDOORS'] = .Methods~method('HASDOORS'); d['CHARGEBADLY'] = .Methods~method('CHARGEBADLY'); d['LOGLINE'] = .Methods~method('LOGLINE'); return d
node: procedure expose work holdDir here bridge
  /* a node with test plugins; lines: .nil no wlu.book, 'bad' one that is not sound, or the lines to sign */
  use arg name, plugs, lines = .nil
  c = config(name, 0)
  c~PLUGINS = work || name'/plugins'
  address system 'mkdir -p "'c~PLUGINS'"; cp -r "'here'tests/programs/fixtures/." "'here'tests/exempt/fixtures/." "'here'tests/allowance/fixtures/prov" "'here'tests/listener/fixtures/typed" "'c~PLUGINS'/"'
  key = linein(c~SECRETS'/zone.key'); call lineout c~SECRETS'/zone.key'
  pb = .array~of('CORNERMAN-PLUGIN-BOOK 1')
  do d over plugs
    pb~append('PLUGIN id='d 'version=0.1 manifest='.SHA256~new(fileBytes(c~PLUGINS'/'d'/cornerman.plugin.json'))~digest~lower 'dir='d 'default=ON')
  end
  call putText c~SECRETS'/plugins.book', .CmPluginBook~signText(pb, key)
  if lines == 'bad' then call putText c~SECRETS'/wlu.book', 'CORNERMAN-WLU-BOOK 1'
  else if lines \== .nil then call putText c~SECRETS'/wlu.book', .CmWluBook~signText(lines, key)
  return c

bearerOf: procedure expose site
  use arg svc, s
  return bearer(s)

up: procedure expose mailer clock
  use arg c
  return .ShCornerman~new(c, mailer, .ShRecordedTransport~new, clock)

api: procedure
  /* the status of one call, asked of the service itself */
  use arg s, key, path
  return s~apiCall(key, 'GET', path, '', .directory~new, '')['STATUS']

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end
  return d

usage: procedure
  use arg s, sid
  return s~usagePage(sid)~value

hdr: procedure
  use arg tok
  d = .directory~new; d['Authorization'] = 'Bearer' tok; return d
isErr: procedure
  use arg r
  if \r~hasIndex('isError') then return .true
  return r['isError']~value = 1
errCode: procedure
  use arg r
  if \isErr(r) then return ''
  return r['structuredContent']['code']~string
flatOf: procedure
  use arg r
  return .CmJson~canon(r['structuredContent'])
logText: procedure
  use arg c
  t = ''
  address system 'find "'c~LOGS'" -type f' with output using (files. )
  do i = 1 to files.0; t = t || fileBytes(files.i); end
  return t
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

bearer: procedure expose svc site
  /* a client that registers itself, as a real one does, and Tom's consent; answers the access token */
  use arg s
  back = 'https://client.example.com/cb'
  verifier = copies('v3rif1er', 8)
  cl = svc~oauth~register(args('redirect_uris', .array~of(back), 'client_name', 'A real client', 'token_endpoint_auth_method', 'none'))~BODY['client_id']
  a = svc~oauth~authorize(args('client_id', cl, 'redirect_uri', back, 'response_type', 'code', 'code_challenge', .Pkce~challenge(verifier), 'code_challenge_method', 'S256', 'resource', site'/mcp', 'scope', 'cornerman', 'state', 'st'), s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  parse value ap~LOCATION with 'code=' code '&'
  return svc~oauth~token(args('grant_type', 'authorization_code', 'code', code, 'client_id', cl, 'redirect_uri', back, 'code_verifier', verifier, 'resource', site'/mcp'))~BODY['access_token']

signIn: procedure
  use arg s, mbox, who
  x = s~signin~request(who)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  return s~signin~confirm(tok~strip)~SESSION

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2; d[arg(i)] = arg(i + 1); end
  return d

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

config: procedure expose work holdDir here bridge
  use arg name, port
  d = work || name
  c = .directory~new
  c~ROOT = d'/state'
  c~SECRETS = d'/secrets'
  c~LOGS = d'/logs'
  c~ROLEFILE = d'/role'
  c~SNAPSHOTS = d'/snapshots'
  c~POLICIES = d'/policies'
  c~NODE = 'newyork1'
  c~ZONE = 'US'
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  c~CRYPTOBRIDGE = bridge
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main=newyork1' || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  /* the provider is placed, as facts/newyork1.facts does with a model= line (DZ09): without it opinion.send is refused */
  till = .DateTime~new~ticks + 30 * 86400
  placed = .array~of('MODEL xai NODE:model-xai PROVIDER:xai WORKSPACE:xai-api ROUTE:https-xai')
  do e over .array~of('NODE:model-xai', 'PROVIDER:xai', 'WORKSPACE:xai-api', 'ROUTE:https-xai')
    placed~append('ENDPOINT' e 'US' till 'test provider terms')
  end
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', placed)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  return c


sh: procedure
  use arg cmd
  address system cmd '>/dev/null 2>&1'
  return rc

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return



::requires "CornermanAllowance.cls"

::requires "CornermanService.cls"
::requires "CornermanSelfTest.cls"
::requires "CornermanEgress.cls"
::requires "CornermanListener.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
::requires "https_server.cls"
::requires "CornermanPluginProbe.cls"

::requires "CornermanServer.cls"
::requires "CornermanFault.cls"
::class AddLine
::method is class; return 279      /* the line of the sum below */
::class Methods                           /* put into one ShCornerman by enhanced: a subclass would have a logger of its own name */
::method hasDoors unguarded
  if .faultWay == 'ADD' then return .Summer~adds('abc-SECRET')
  if .faultWay == 'RAISE' then raise syntax 88.900 array('SECRET of somebody')
  if .faultWay == 'USER' then raise user broken description('SECRET')
  return .false
::method logLine unguarded; use arg t; .faultLog~append(t)      /* the logger goes by the name of the class, and an enhanced object has none that is known */
::method chargeBadly; self~chargePlugin('T1', 'R1', 'abc-SECRET', 'abc-SECRET'); return 1
::class Summer
::method adds class; use arg v
  return v + 1
::class BareBroker subclass ShServiceBroker
::method init
::class FakeServer
::attribute said
::method logError; use arg t; self~said = t
::method unknown; return .nil
::class BrokenWire
::method ioctl; v = 'abc-SECRET'; return v + 1
::method unknown; return .nil
::class Thrower
::method broken class; raise user broken description('SECRET')
::method odd class; raise user abc1odd2 description('SECRET')
