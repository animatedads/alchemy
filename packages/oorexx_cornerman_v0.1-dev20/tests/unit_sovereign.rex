/* unit_sovereign.rex -- dev13, the sovereign node's public name end to end,
 * against the sealed expectations SN01-SN04 in tests/sovereign/expected.txt
 * (REQ-00008769). SN05 is run_tests.sh's own.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-08.
 * Usage: rexx tests/with_crypto.rex tests/unit_sovereign.rex WORKDIR HOLDPKG BRIDGE
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
SOV = 'https://cornerman-sovereign.rasenfalcon.com'
USH = 'https://cornerman.rasenfalcon.com'
b64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_'
later = .DateTime~new~ticks + 30 * 86400

/* ---- SN01 and SN03: a UKEU node and a US node ---- */
ukMail = .ShRecordedMailer~new
uk = service('uk', 'london1', 'UKEU', ukMail, .nil)
usMail = .ShRecordedMailer~new
us = service('us', 'newyork1', 'US', usMail, .nil)
x = uk~signin~request('someone@example.test')
ukLink = linkOf(ukMail~sent[ukMail~sent~items]~TEXT)
ukTok = ukLink~substr(ukLink~pos('?t=') + 3)
ukSession = uk~signin~confirm(ukTok)
x = us~signin~request('someone@example.test')
usLink = linkOf(usMail~sent[usMail~sent~items]~TEXT)
usTok = usLink~substr(usLink~pos('?t=') + 3)
ok = ukLink == SOV'/signin/confirm?t='ukTok & ukTok~length = 43 & ukTok~verify(b64) = 0 & ukSession \== .nil
ok = ok & usLink == USH'/signin/confirm?t='usTok & usTok~length = 43
ok = ok & links(ukMail~sent[ukMail~sent~items]~TEXT) = 1
call report 'SN01', ok, ukLink '/' usLink '/' (ukSession \== .nil)

ukUp = fronted(uk)
usUp = fronted(us)
ok = uk~signin~baseUrl == SOV & uk~oauth~issuer == SOV & uk~endpoints['UKEU'] == SOV'/mcp' & ukUp~left(length(SOV'/fronted/upload?j=')) == SOV'/fronted/upload?j='
ok = ok & us~signin~baseUrl == USH & us~oauth~issuer == USH & us~endpoints['US'] == USH'/mcp' & usUp~left(length(SOV'/fronted/upload?j=')) == SOV'/fronted/upload?j='
call report 'SN03', ok, uk~signin~baseUrl uk~oauth~issuer ukUp '/' us~signin~baseUrl us~oauth~issuer usUp

/* ---- SN02: ISSUER set in the configuration ---- */
res = ''
do z over .array~of(.array~of('isuk', 'london1', 'UKEU'), .array~of('isus', 'newyork1', 'US'))
  m = .ShRecordedMailer~new
  s = service(z[1], z[2], z[3], m, 'https://cm-test.example.test')
  x = s~signin~request('another@example.test')
  l = linkOf(m~sent[m~sent~items]~TEXT)
  if l~left(length('https://cm-test.example.test/signin/confirm?t=')) \== 'https://cm-test.example.test/signin/confirm?t=' | s~oauth~issuer \== 'https://cm-test.example.test' then res = res '['z[3] l s~oauth~issuer']'
end
call report 'SN02', res = '', res

/* ---- SN04: facts/london1.facts as shipped ---- */
co = work'checkout'
pkgName = 'oorexx_cornerman_v0.1-dev20'   /* the script knows a package by this name */
repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
if repo = '' then repo = here'..'sep'..'
address system 'mkdir -p "'co'/packages"'
address system 'cp -R "'here'." "'co'/packages/'pkgName'"'
do line over .stream~new(here'integration.json')~arrayIn
  line = line~strip
  if line~pos('"${REPO_ROOT}/packages/') = 1 then do
    parse var line '"${REPO_ROOT}/packages/' name '/' .
    parse var name name '"' .
    if name <> pkgName then if \.File~new(co'/packages/'name)~exists then address system 'ln -s "'repo'/packages/'name'" "'co'/packages/'name'"'
  end
end
c = config('sn04', 'london1', 'UKEU', .nil)
facts = .stream~new(here'facts/london1.facts')~arrayIn
facts~append('secrets='c~SECRETS)
facts~append('logs='c~LOGS)
call putLines work'sn04.facts', facts
out = .array~new
address system 'rexx "'co'/packages/'pkgName'/tools/cornerman_books_node.rex" "'work'sn04.facts" --yes' with input using (.array~new) output using (out) error using (out)
text = out~makeString('L', '0a'x)
signed = rc = 0 & text~pos('DONE london1') > 0 & text~pos('earliest expiry 2027-12-08') > 0
s4 = .ShCornerman~new(c, .ShRecordedMailer~new, .ShRecordedTransport~new)
z4 = .CmZoneFile~new(c~SECRETS'/zone.book', c~SECRETS'/zone.key')
ok = signed & z4~ok & s4~doorsReady & z4~this~ZONE = 'UKEU' & z4~this~NODE = 'NODE:london1'
call report 'SN04', ok, rc signed z4~ok s4~doorsReady text~right(300)

exit 0

/* ---- helpers ---- */
service: procedure expose work holdDir here bridge later
  use arg name, nodeName, zoneName, mailer, issuer
  c = config(name, nodeName, zoneName, issuer)
  x = .CmTestZones~write(c~SECRETS, nodeName, zoneName)
  return .ShCornerman~new(c, mailer, .ShRecordedTransport~new)

config: procedure expose work holdDir here bridge
  use arg name, nodeName, zoneName, issuer
  d = work || name
  c = .directory~new
  c~ROOT = d'/state'
  c~SECRETS = d'/secrets'
  c~LOGS = d'/logs'
  c~ROLEFILE = d'/role'
  c~SNAPSHOTS = d'/snapshots'
  c~POLICIES = d'/policies'
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  if issuer \== .nil then c~ISSUER = issuer
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putLines c~ROLEFILE, .array~of('role=MAIN epoch=1 main='nodeName)
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth', 'zone')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  return c

fronted: procedure
  /* the upload page a fronted job names, straight from the node's ShFronted */
  use arg svc
  acc = .directory~new
  acc~ACCOUNT = 'A-sn03'
  acc~TENANT = 'T-sn03'
  r = svc~fronted~openJob(acc, .directory~new, .directory~new)
  if r~ok then return r~value['uploadUrl']
  return 'refused' r~code

linkOf: procedure
  use arg text
  do l over text~makeArray('0a'x)
    if l~left(8) = 'https://' then return l~strip
  end
  return ''

links: procedure
  use arg text
  n = 0
  do l over text~makeArray('0a'x)
    if l~pos('https://') > 0 then n = n + 1
  end
  return n

putLines: procedure
  use arg f, lines
  call SysFileDelete f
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

::requires "CornermanService.cls"
::requires "TestZones.cls"
