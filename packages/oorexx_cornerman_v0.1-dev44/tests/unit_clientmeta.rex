/* unit_clientmeta.rex -- dev29: honest client metadata support, and the manifest's optional line, against the
 * sealed expectations CM01-CM03 and MF01 (tests/clientmeta/expected.txt, REQ-00014111).  PV08 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), Cornerman chat, 2026-12-23.
 * Usage: rexx tests/with_crypto.rex tests/unit_clientmeta.rex WORKDIR HOLDPKG BRIDGE
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
CID = 'https://client.example.com/oauth/cornerman-client.json'
RURI = 'https://client.example.com/callback'
key = '"client_id_metadata_document_supported":'

/* ---- CM01: no fetcher ---- */
c1 = config('n1', 0)
s1 = .ShCornerman~new(c1, .ShRecordedMailer~new, .ShRecordedTransport~new)
m1 = s1~oauth~serverMetadata~BODY
j1 = .JSON~toJSON(m1)
ok = s1~oauth~fetcher == .nil & j1~pos(key'false') > 0 & j1~pos(key'true') = 0
ok = ok & m1['registration_endpoint']~right(9) == '/register' & m1['code_challenge_methods_supported']~makeString('L', ' ') == 'S256' & j1~pos('"authorization_response_iss_parameter_supported":true') > 0
call report 'CM01', ok, j1

/* ---- CM03: with no fetcher a URL client is refused with a page, and registration works ---- */
p = .directory~new
p['client_id'] = CID; p['redirect_uri'] = RURI; p['response_type'] = 'code'; p['code_challenge'] = copies('a', 43); p['code_challenge_method'] = 'S256'; p['state'] = 'st1'
a = s1~oauth~authorize(p, '')
loc = ''
if a~HEADERS \== .nil then if a~HEADERS~hasIndex('Location') then loc = a~HEADERS['Location']
reg = .directory~new
reg['redirect_uris'] = .array~of('https://claude.ai/api/mcp/auth_callback'); reg['client_name'] = 'A registered client'; reg['token_endpoint_auth_method'] = 'none'
r = s1~oauth~register(reg)
ok = a~STATUS = 400 & a~BODY~string~pos('invalid_client') > 0 & loc == '' & s1~oauth~resolveClient(CID) == 'invalid_client'
ok = ok & r~STATUS = 201 & r~BODY['client_id']~left(4) == 'dcr-'
call report 'CM03', ok, a~STATUS loc r~STATUS

/* ---- CM02: with a fetcher ---- */
f = .OneFetcher~new(CID, '{"client_id":"' || CID || '","client_name":"Example MCP Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
s1~oauth~fetcher = f
j2 = .JSON~toJSON(s1~oauth~serverMetadata~BODY)
client = s1~oauth~resolveClient(CID)
ok = j2~pos(key'true') > 0 & j2~pos(key'false') = 0 & client~isA(.directory)
if ok then ok = client~REDIRECTS~index(RURI) \== .nil
call report 'CM02', ok, j2~right(200) client

/* ---- MF01: the manifest's optional line ---- */
man = fileBytes(here'tools/mi/MANIFEST.txt')
keys = ''; optional = ''; lines = 0; mailKeys = ''; inMail = 0
do line over man~makeArray
  parse var line kind rest
  if kind == 'optional' & rest~word(1) == 'mail' then do; optional = rest~space; lines = lines + 1; end
  if kind == 'config' then do
    parse var rest k '=' .
    keys = keys k
    if k == 'mail' then inMail = 1
    if inMail then mailKeys = mailKeys k
  end
end
ok = lines = 1 & optional == 'mail submithost submitaddress submitport submitca smtpbridge'
do w over optional~makeArray(' ')
  if keys~wordPos(w) = 0 then ok = .false
end
do w over mailKeys~space~makeArray(' ')
  if optional~wordPos(w) = 0 then ok = .false
end
call report 'MF01', ok & mailKeys~words = 6, lines '[' || optional || '] [' || mailKeys~space || ']'

say 'VERSIONS' .ShCornerman~module_version .ShOAuth~module_version .ShOAuth~module_lastChanged      /* PV08 reads this (run_tests.sh) */
return 0

fileBytes: procedure
  use arg file
  s = .stream~new(file)
  if s~open('read') \== 'READY:' then return ''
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
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', .array~new)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  return c

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::class OneFetcher
/* stands in for the live HTTPS fetch of one client metadata document */
::method init
  expose url body
  use strict arg url, body
::method get
  expose url body
  use strict arg asked
  d = .directory~new
  d~STATUS = 404
  d~BODY = ''
  d~MAXAGE = 3600
  if asked == url then do
    d~STATUS = 200
    d~BODY = body
  end
  return d

::requires "CornermanService.cls"
::requires "CornermanFs.cls"
::requires "TestZones.cls"
::requires "json.cls"
