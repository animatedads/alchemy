/* unit_files.rex -- dev7, files and storage behind the front doors, against
 * the sealed expectations FS01-FS16 in tests/files/expected.txt
 * (REQ-00008337). FS16 is reported by run_tests.sh from the earlier
 * batteries.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-07.
 * Usage: rexx tests/with_crypto.rex tests/unit_files.rex WORKDIR HOLDPKG BRIDGE
 * A UKEU node (london1, the defaults), a second UKEU node (london3) that
 * shares its vault and transfer keys for the move, and a UKEU node with
 * small limits (london4). Keys are test keys made in scratch.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
numeric digits 20

keys = work || 'keys'
call mkdir keys
x = .ShKeyVault~writeMasterFile(keys || sep || 'statement.key')
x = .ShKeyVault~writeMasterFile(keys || sep || 'transfer.key')
x = .ShKeyVault~writeMasterFile(keys || sep || 'oauth.key')
x = .ShKeyVault~writeMasterFile(keys || sep || 'vault.key')
pdir = work || 'policies'
call mkdir pdir

ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', '')
uk2Cfg = config('uk2', 'role=MAIN epoch=1 main=london3', 'london3', '')
smallCfg = config('small', 'role=MAIN epoch=1 main=london4', 'london4', 'UPLOAD_MAX_BYTES=4096 TENANT_FILES_MAX_BYTES=9000 TRANSFER_SECONDS=120')
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 7, 18, 0, 0)
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
small = .ShCornerman~new(smallCfg, mailer, transport, clock)
gpSid = signIn(uk, mailer, 'gp@surgery.example')
gp = uk~signin~resolve(gpSid)
malSid = signIn(uk, mailer, 'mal@elsewhere.example')
tickets = .array~new
labels = .array~new
marker = '/tmp/cm_pwned_' || random(100000, 999999)

/* a sheet of patients: names, NHS numbers, a KEEP column with a phrase */
names = .array~new
cols = .array~of('Patient Name', 'NHS Number', 'Last colonoscopy', 'Clinic note')
rows = .array~new
do i = 1 to 40
  nm = 'Zelda Quorn' || d2c(64 + (i // 26) + 1) || 'xby' i
  names~append(nm)
  rows~append(.array~of(nm, 900000000 + i, '2019-0' || (i // 9 + 1) || '-15', 'tealmarker' i))
end
csvBytes = csvOf(cols, rows)
xlsxFile = work || 'p.xlsx'; .ShSheet~write(xlsxFile, cols, rows)
odsFile = work || 'p.ods'; .ShSheet~write(odsFile, cols, rows)
roles = .array~of('IDENTIFIER', 'IDENTIFIER', 'KEEP', 'KEEP')

/* ---- FS01: no path from the caller ---- */
fieldsOk = 1
wf = uk~authority~webFields
do a over wf~allIndexes
  do f over wf[a]
    if wordpos(f~lower, 'path file filename url location dir directory') > 0 then fieldsOk = 0
  end
end
fieldsOk = fieldsOk & wf['FRONTED.PREPARE']~makeString('L', ',') = 'jobId'
hostile = .array~of("x'; touch" marker "; echo '", '../../../etc/passwd', '$(touch' marker ')', '`touch' marker '`', 'J1|touch' marker)
codes = ''
do h over hostile
  codes = codes uk~frontedPrepare(h, gpSid)~code uk~frontedUploadTicket(h, gpSid, h)~code uk~frontedUploadPage(h, gpSid)~code -
    uk~frontedConfirm(h, gpSid, .nil, 'JOB')~code uk~frontedDownloadTicket(h, gpSid)~code uk~frontedConfirmRetain(h, gpSid)~code
end
extra = uk~authority~gateway~web('FRONTED.PREPARE', args('jobId', 'J0', 'path', '/etc/passwd'), gpSid)
hostileOk = .File~new(marker)~exists = 0 & codes~space~changeStr('UNKNOWN_JOB', '')~space = '' & extra~code = 'UNKNOWN_JOB'
call report 'FS01', fieldsOk & hostileOk, fieldsOk codes~space~left(60) extra~code

/* ---- FS02: no shell built from a caller's value ---- */
shellLines = 0
do f over .array~of('CornermanFronted.cls', 'CornermanFiles.cls', 'CornermanRoutes.cls', 'CornermanSurfaces.cls', 'CornermanGateway.cls')
  do line over .stream~new(here || f)~arrayIn
    if line~strip~left(14)~lower = 'address system' then shellLines = shellLines + 1
  end
end
call report 'FS02', shellLines = 0 & .File~new(marker)~exists = 0, shellLines

/* ---- FS03: upload ticket ---- */
job1 = openJob(uk, gpSid, '')
t3 = uk~frontedUploadTicket(job1, gpSid, 'patients.csv')
ok = t3~code = 'UPLOAD_TICKET'
if ok then do
  tk = t3~value['ticket']
  tickets~append(tk)
  ok = tk~length = 64 & tk~verify('0123456789abcdef') = 0 & t3~value['url'] = '/fronted/upload/' || tk & t3~value['maxBytes'] = 16777216 & t3~value['seconds'] = 600
end
r3a = post(uk, t3~value['url'], gpSid, csvBytes)
r3b = post(uk, t3~value['url'], gpSid, csvBytes)
m3 = uk~frontedUploadTicket(job1, malSid, 'x.csv')
lim = uk~transferLimits
ok = ok & r3a~status = 201 & r3b~status = 404 & m3~code = 'UNKNOWN_JOB' & lim~UPLOAD = 16777216 & lim~TENANT = 268435456 & lim~SECONDS = 600
call report 'FS03', ok, t3~code r3a~status r3b~status m3~code

/* ---- FS04: the server names the file; the client's name is a label ---- */
rude = '../../evil' || '0d0a'x || "'quote" || '09'x || copies('n', 300) || '.csv'
labels~append(rude)
job4 = openJob(uk, gpSid, '')
t4 = uk~frontedUploadTicket(job4, gpSid, rude)
tickets~append(t4~value['ticket'])
r4 = post(uk, t4~value['url'], gpSid, csvBytes)
p4 = uk~frontedPrepare(job4, gpSid)
lab = p4~value['label']
fdir = ukCfg~ROOT || sep || 'tenants' || sep || gp~TENANT || sep || 'fronted'
odd = 0
call SysFileTree fdir || sep || '*', 'f.', 'FO'
do i = 1 to f.0
  n = filespec('name', f.i)
  if n <> 'fronted.sqlite' & n~left(1) <> 'J' then odd = odd + 1
  if n~pos('evil') > 0 | n~pos('quote') > 0 then odd = odd + 1
end
call SysFileTree ukCfg~ROOT || sep || '*evil*', 'e.', 'FOS'
ok = r4~status = 201 & p4~code = 'ROLES_PROPOSED' & lab~length <= 120 & lab~verify(xrange('00'x, '1F'x), 'M') = 0 & odd = 0 & e.0 = 0 & .File~new(fdir || sep || job4 || '.upload')~exists
call report 'FS04', ok, r4~status p4~code lab~length odd e.0

/* ---- FS05: format from the bytes ---- */
jx = openJob(uk, gpSid, ''); rx = upload(uk, jx, gpSid, fileBytes(xlsxFile), 'looks-like.csv')
jo = openJob(uk, gpSid, ''); ro = upload(uk, jo, gpSid, fileBytes(odsFile), 'sheet.xlsx')
jc = openJob(uk, gpSid, ''); rc = upload(uk, jc, gpSid, csvBytes, 'sheet.ods')
jl = openJob(uk, gpSid, ''); rl = upload(uk, jl, gpSid, 'D0CF11E0A1B11AE1'x || copies('00'x, 504), 'old.xls')
jz = openJob(uk, gpSid, ''); rz = upload(uk, jz, gpSid, '504B0304'x || copies('Q', 200), 'odd.zip')
jn = openJob(uk, gpSid, ''); rn = upload(uk, jn, gpSid, 'a,b' || '0a'x || '1,' || '00'x || '2', 'nul.csv')
jb = openJob(uk, gpSid, ''); rb = upload(uk, jb, gpSid, 'name' || '0a'x || 'caf' || 'E9'x, 'latin1.csv')
kept = .File~new(fdir || sep || jl || '.upload')~exists + .File~new(fdir || sep || jz || '.upload')~exists + .File~new(fdir || sep || jn || '.upload')~exists + .File~new(fdir || sep || jb || '.upload')~exists
fmt = jobRow(ukCfg, gp~TENANT, jx)['FORMAT'] jobRow(ukCfg, gp~TENANT, jo)['FORMAT'] jobRow(ukCfg, gp~TENANT, jc)['FORMAT']
ok = rx~status = 201 & ro~status = 201 & rc~status = 201 & fmt = 'xlsx ods csv'
ok = ok & rl~status = 415 & rl~body~pos('UNSUPPORTED_FORMAT') > 0 & rl~body~pos('.xlsx') > 0 & rz~status = 415 & rn~status = 415 & rb~status = 415 & kept = 0
call report 'FS05', ok, rx~status ro~status rc~status fmt rl~status rz~status rn~status rb~status kept

/* ---- FS06: limits ---- */
sSid = signIn(small, mailer, 'tiny@surgery.example')
sAcc = small~signin~resolve(sSid)
big = csvOf(cols, rows) || copies('x,y,z,w' || '0a'x, 600)
s1 = openJob(small, sSid, ''); r6a = upload(small, s1, sSid, big, 'big.csv')
held = small~fronted~bytesOf(sAcc~TENANT)~BYTES
part = 'name,v' || '0a'x || copies('ab,cd' || '0a'x, 600)
s2 = openJob(small, sSid, ''); r6b = upload(small, s2, sSid, part, 'a.csv')
s3 = openJob(small, sSid, ''); r6c = upload(small, s3, sSid, part, 'b.csv')
s4 = openJob(small, sSid, ''); r6d = upload(small, s4, sSid, part, 'c.csv')
heldAfter = small~fronted~bytesOf(sAcc~TENANT)
ok = r6a~status = 413 & r6a~body~pos('TOO_LARGE') > 0 & held = 0 & r6b~status = 201 & r6c~status = 201 & r6d~status = 507 & r6d~body~pos('QUOTA') > 0 & heldAfter~FILES = 2 & heldAfter~BYTES <= 9000
ok = ok & small~transferLimits~SECONDS = 120
call report 'FS06', ok, r6a~status held r6b~status r6c~status r6d~status heldAfter~FILES heldAfter~BYTES

/* ---- FS07: download ticket; a delivery over 1 MiB served whole ---- */
x = upload(uk, job1, gpSid, csvBytes, 'patients.csv')     /* job1's first upload stood: ticket spent above */
p7 = uk~frontedPrepare(job1, gpSid)
c7 = uk~frontedConfirm(job1, gpSid, roles, 'JOB')
f7 = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', job1), gpSid)
m7 = .ShSheet~parseCsvText(f7~value['csv'])
retText = 'handle,plan' || '0a'x
pad = copies('lorem ', 5000)
do r over m7~ROWS
  retText = retText || r[1] || ',' || pad || '0a'x
end
ret7 = uk~dispatch('SLEEPERHOLD.FRONTED.RETURN', args('jobId', job1, 'rows', retText), gpSid, 'anthropic/us')
d7 = uk~frontedDownloadTicket(job1, gpSid)
keysOk = 0
if d7~ok then do
  keysOk = d7~value~allIndexes~sort~makeString('L', ' ') = 'bytes name seconds ticket url' & d7~value['url'] = '/fronted/download/' || d7~value['ticket']
  tickets~append(d7~value['ticket'])
end
g7 = get(uk, d7~value['url'], gpSid)
ok = p7~ok & c7~code = 'READY' & ret7~ok & d7~code = 'DOWNLOAD_TICKET' & keysOk & g7~status = 200 & g7~body~length > 1048576 & g7~body~length = d7~value['bytes']
if ok then ok = g7~headers['Content-Disposition']~pos('cornerman-' || job1 || '.csv') > 0 & g7~headers['Cache-Control'] = 'no-store' & g7~body~pos(names[1]) > 0
call report 'FS07', ok, p7~code c7~code ret7~code d7~code g7~status g7~body~length

/* ---- FS08: refused tickets all look alike ---- */
j8 = openJob(uk, gpSid, '')
a8 = uk~frontedUploadTicket(j8, gpSid, 'a.csv'); tickets~append(a8~value['ticket'])
r8a = post(uk, a8~value['url'], malSid, csvBytes)                 /* another account's session */
b8 = uk~frontedUploadTicket(j8, gpSid, 'a.csv'); tickets~append(b8~value['ticket'])
r8b = get(uk, '/fronted/download/' || b8~value['ticket'], gpSid)   /* the other direction */
c8 = uk~frontedUploadTicket(j8, gpSid, 'a.csv'); tickets~append(c8~value['ticket'])
clock~fixed = clock~fixed + .TimeSpan~new(0, 10, 1)
r8c = post(uk, c8~value['url'], gpSid, csvBytes)                  /* expired */
clock~fixed = clock~fixed - .TimeSpan~new(0, 10, 1)
r8d = get(uk, d7~value['url'], gpSid)                             /* used once already */
r8e = post(uk, '/fronted/upload/zz', gpSid, csvBytes)              /* malformed */
r8f = post(uk, b8~value['url'], '', csvBytes)                      /* no session */
bodies = .set~new
do r over .array~of(r8a, r8b, r8c, r8d, r8e)
  bodies~put(r~body)
end
ok = r8a~status = 404 & r8b~status = 404 & r8c~status = 404 & r8d~status = 404 & r8e~status = 404 & r8f~status = 404 & bodies~items = 1
call report 'FS08', ok, r8a~status r8b~status r8c~status r8d~status r8e~status r8f~status bodies~items

/* ---- FS09: sealed at rest ---- */
j9 = openJob(uk, gpSid, '7')
x = upload(uk, j9, gpSid, csvBytes, 'n.csv')
clear1 = grepDir(ukCfg~ROOT, names[2]) + grepDir(ukCfg~ROOT, 'tealmarker 7')
x = uk~frontedPrepare(j9, gpSid)
x = uk~frontedConfirm(j9, gpSid, roles, 7)
f9 = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', j9), gpSid)
m9 = .ShSheet~parseCsvText(f9~value['csv'])
leak9 = 'handle,plan' || '0a'x || m9~ROWS[1][1] || ',ring' names[3] || '0a'x
x = uk~dispatch('SLEEPERHOLD.FRONTED.RETURN', args('jobId', j9, 'rows', leak9), gpSid, 'anthropic/us')
d9 = uk~frontedDownloadTicket(j9, gpSid)
clear2 = grepDir(ukCfg~ROOT, names[2]) + grepDir(ukCfg~ROOT, names[3]) + grepDir(ukCfg~ROOT, 'tealmarker 7') + grepDir(ukCfg~ROOT, 'ring Zelda')
/* a sealed file moved to another job's name does not open there */
j9b = openJob(uk, gpSid, '')
x = upload(uk, j9b, gpSid, csvBytes, 'b.csv')
call copyFile fdir || sep || j9 || '.delivery', fdir || sep || j9b || '.upload'
moved9 = uk~frontedPrepare(j9b, gpSid)
ok = clear1 = 0 & clear2 = 0 & d9~ok & moved9~code = 'UNREADABLE' & grepDir(work || 'uk' || sep || 'state' || sep || '.work', 'Zelda') = 0
call report 'FS09', ok, clear1 clear2 d9~code moved9~code

/* ---- FS10: files go with the mapping ---- */
after7 = jobFiles(fdir, job1)                                     /* JOB, delivered in FS07 */
g9 = get(uk, d9~value['url'], gpSid)                              /* N days: the delivery served */
after9a = jobFiles(fdir, j9)
clock~fixed = clock~fixed + .TimeSpan~new(8, 0, 0, 0)
x = uk~frontedSweep(gp~TENANT)
after9b = jobFiles(fdir, j9)
after4 = jobFiles(fdir, job4)                                     /* JOB, uploaded, never completed */
clock~fixed = clock~fixed - .TimeSpan~new(8, 0, 0, 0)
ok = after7 = '' & g9~status = 200 & after9a = 'model result' & after9b = '' & after4 = '' & mappingRows(ukCfg, gp~TENANT, j9) = 0
call report 'FS10', ok, '['after7']' g9~status '['after9a']' '['after9b']' '['after4']'

/* ---- FS11: in the state root, snapshotted, moved, purged with the tenant ---- */
j11 = openJob(uk, gpSid, '')
x = upload(uk, j11, gpSid, csvBytes, 'n.csv')
snap = work || 'snap11.tar.gz'
s11 = uk~snapshot(snap)
peek = work || 'peek11'
r11 = uk~restore(snap, peek)
inSnap = .File~new(peek || sep || 'tenants' || sep || gp~TENANT || sep || 'fronted' || sep || j11 || '.upload')~exists
exp11 = work || 'gp.tar.gz'
e11 = uk~exportTenant(gp~TENANT, exp11)
uk2 = .ShCornerman~new(uk2Cfg, mailer, transport, clock)
i11 = uk2~importTenant(exp11)
p11 = uk2~fronted~prepare(gp, j11)
retained = ukCfg~SNAPSHOTS || sep || 'retained.tar.gz'
call mkdir ukCfg~SNAPSHOTS
x = uk~snapshot(retained)
pg = uk~purgeTenant(gp)
x = uk~restore(retained, work || 'peek11b')
gone = \.File~new(work || 'peek11b' || sep || 'tenants' || sep || gp~TENANT)~exists & \.File~new(ukCfg~ROOT || sep || 'tenants' || sep || gp~TENANT)~exists
fabric = 0
do f over .array~of('CornermanService.cls', 'CornermanFronted.cls', 'CornermanFiles.cls', 'CornermanRoutes.cls')
  do line over .stream~new(here || f)~arrayIn
    if line~strip~left(9)~lower = '::requires' & line~pos('Storage') > 0 then fabric = fabric + 1
  end
end
ok = s11 = 'OK' & r11 = 'OK' & inSnap & e11 = 'OK' & i11 = 'OK' & p11~code = 'ROLES_PROPOSED' & pg & gone & fabric = 0
call report 'FS11', ok, s11 r11 inSnap e11 i11 p11~code pg gone fabric

/* ---- FS12: a tenant id in an imported manifest must be safe ---- */
eveSid = signIn(uk2, mailer, 'eve@surgery.example')
eve = uk2~signin~resolve(eveSid)
exp12 = work || 'eve.tar.gz'
e12 = uk2~exportTenant(eve~TENANT, exp12)
bad = work || 'bad12'
call mkdir bad
address system 'tar -xzf "'exp12'" -C "'bad'"'
lines = .stream~new(bad || sep || 'MANIFEST')~arrayIn
do i = 1 to lines~items
  if lines[i]~word(1) = 'tenant' then lines[i] = 'tenant ../../escape'
end
call writeLines bad || sep || 'MANIFEST', lines
evil = work || 'evil.tar.gz'
address system 'tar -czf "'evil'" -C "'bad'" .'
i12 = uk~importTenant(evil)
esc = .File~new(ukCfg~ROOT || sep || 'tenants' || sep || '..' || sep || '..' || sep || 'escape')~exists | .File~new(work || 'uk' || sep || 'escape')~exists
call report 'FS12', e12 = 'OK' & i12 = 'BAD_MANIFEST' & \esc, e12 i12 esc

/* ---- FS13: counts on the health line and in the doors report ---- */
h13 = uk2~health
rep13 = uk2~filesReport
ok = h13~pos('frontedFiles=') > 0 & h13~pos('frontedBytes=') > 0 & rep13~items >= 1
if ok then ok = rep13[1][1] = gp~TENANT & rep13[1][2] >= 1 & rep13[1][3] > 0 & h13~pos('n.csv') = 0
cli = work || 'cli13.txt'
conf = work || 'uk2.conf'
call writeLines conf, confLines(uk2Cfg)
address system 'rexx "'here'cornerman.rex" doors --config "'conf'" > "'cli'" 2>&1'
cliText = .stream~new(cli)~arrayIn~makeString('L', ' ')
ok = ok & cliText~pos('files tenant' gp~TENANT 'count') > 0 & cliText~pos('.csv') = 0
call report 'FS13', ok, h13~subword(9) cliText~left(160)

/* ---- FS14: one log line per transfer event, never a ticket, name or value ---- */
logText = ''
do line over .stream~new(ukCfg~LOGS || sep || 'cornerman.log')~arrayIn
  logText = logText line
end
ok = logText~pos('transfer IN mint') > 0 & logText~pos('transfer IN redeem') > 0 & logText~pos('transfer IN refuse') > 0 & logText~pos('transfer OUT mint') > 0 & logText~pos('transfer OUT redeem') > 0 & logText~pos('transfer OUT refuse') > 0
leak = ''
do t over tickets
  if logText~pos(t) > 0 then leak = leak 'ticket'
end
do t over .array~of('patients.csv', 'evil', 'looks-like', names[1], names[2], 'tealmarker')
  if logText~pos(t) > 0 then leak = leak t
end
call report 'FS14', ok & leak = '', leak

/* ---- FS15: request-to-response objects, in process ---- */
routes = .CmTransferRoutes~new(uk)
h = .directory~new
other = routes~beforeRequest(.HttpRequest~new('GET', '/index.html', '/index.html', '', 'HTTP/1.1', h, '', .true))
wrongUp = routes~beforeRequest(.HttpRequest~new('GET', '/fronted/upload/x', '/fronted/upload/x', '', 'HTTP/1.1', h, '', .true))
wrongDown = routes~beforeRequest(.HttpRequest~new('POST', '/fronted/download/x', '/fronted/download/x', '', 'HTTP/1.1', h, 'x', .true))
same = routes~afterResponse(.nil, wrongUp)
ok = other == .nil & wrongUp~isA(.HttpResponse) & wrongUp~status = 405 & wrongDown~status = 405 & same == wrongUp
call report 'FS15', ok, (other == .nil) wrongUp~status wrongDown~status

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
config:
  use arg name, roleLine, nodeName, extra
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~POLICIES = pdir
  c~NODE = nodeName
  c~ZONE = 'UKEU'
  c~HOLDPKG = holdPkg
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  do kv over extra~makeArray(' ')
    parse var kv k '=' v
    if k <> '' then c[k] = v
  end
  call mkdir nodeDir
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  /* dev9: the zone file this node's operator would sign (tests/TestZones.cls) */
  zk = .CmTestZones~write(c~SECRETS, c~NODE, c~ZONE)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"keys"/oauth.key' '"keys"/vault.key' '"c~SECRETS"/'"
  return c

confLines: procedure
  use arg c
  out = .array~new
  do k over .array~of('ROOT', 'SECRETS', 'LOGS', 'ROLEFILE', 'SNAPSHOTS', 'POLICIES', 'NODE', 'ZONE', 'HOLDPKG', 'SERVICEPKG', 'BRIDGE')
    out~append(k~lower || '=' || c[k])
  end
  return out

openJob: procedure
  use arg svc, sid, retain
  a = .directory~new
  if retain <> '' then do
    a['retain'] = retain
    a['reason'] = 'monthly follow-up'
  end
  return svc~dispatch('SLEEPERHOLD.FRONTED.OPEN', a, sid)~value['jobId']

upload: procedure expose tickets
  use arg svc, job, sid, bytes, label
  t = svc~frontedUploadTicket(job, sid, label)
  if \t~ok then return .HttpResponse~json('{"code":"' || t~code || '"}', 400)
  tickets~append(t~value['ticket'])
  return post(svc, t~value['url'], sid, bytes)

post: procedure
  use arg svc, url, sid, bytes
  h = .directory~new
  if sid <> '' then h['cookie'] = 'theme=dark; cm_session=' || sid
  return .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('POST', url, url, '', 'HTTP/1.1', h, bytes, .true))

get: procedure
  use arg svc, url, sid
  h = .directory~new
  if sid <> '' then h['cookie'] = 'cm_session=' || sid
  return .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('GET', url, url, '', 'HTTP/1.1', h, '', .true))

csvOf: procedure
  use arg cols, rows
  nl = '0a'x
  t = cols~makeString('L', ',') || nl
  do r over rows
    t = t || r~makeString('L', ',') || nl
  end
  return t

fileBytes: procedure
  use arg f
  s = .stream~new(f)
  s~open('read')
  b = s~charIn(1, s~chars)
  s~close
  return b

copyFile: procedure
  use arg a, b
  call SysFileDelete b
  s = .stream~new(b)
  s~open('write replace')
  s~charOut(fileBytes(a))
  s~close
  return

jobFiles: procedure expose sep
  /* the kinds of sealed file a job still has, in a fixed order */
  use arg dir, job
  out = ''
  do k over .array~of('upload', 'model', 'result', 'delivery')
    if .File~new(dir || sep || job || '.' || k)~exists then out = out k
  end
  return out~strip

jobRow: procedure expose sep
  use arg c, tenant, job
  s = .RexxSqlSqliteSession~open(c~ROOT || sep || 'tenants' || sep || tenant || sep || 'fronted' || sep || 'fronted.sqlite')
  r = s~executeBound('SELECT * FROM job WHERE id = ?', .array~of(.array~of('TEXT', job)))
  s~close
  return r~rows[1]

mappingRows: procedure expose sep
  use arg c, tenant, job
  s = .RexxSqlSqliteSession~open(c~ROOT || sep || 'tenants' || sep || tenant || sep || 'fronted' || sep || 'fronted.sqlite')
  r = s~executeBound('SELECT count(*) AS n FROM handle WHERE mapping = (SELECT mapping FROM job WHERE id = ?)', .array~of(.array~of('TEXT', job)))
  s~close
  return r~rows[1]['N']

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

mkdir: procedure
  use arg d
  address system "mkdir -p '"d"'"
  return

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

::requires "CornermanService.cls"
::requires "TestZones.cls"
::requires "CornermanRoutes.cls"
