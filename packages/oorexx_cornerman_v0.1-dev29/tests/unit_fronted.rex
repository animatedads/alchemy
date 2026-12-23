/* unit_fronted.rex -- Sovereign Fronted, against the sealed expectations
 * F01-F21 in tests/fronted/expected.txt (REQ-00008243).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_fronted.rex WORKDIR HOLDPKG [BRIDGE]
 * A UKEU node (london1) and a US node (newyork1). The sheet is made up here:
 * 52 rows of invented patients, two of them repeated. The statement key is a
 * test key made in the scratch directory and deleted with it.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdPkg bridge
parse source . . me
sep = .File~separator
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdPkg, 1) \= sep then holdPkg = holdPkg || sep
numeric digits 20
BASE = 'https://cornerman-sovereign.rasenfalcon.com'
UKEP = BASE || '/mcp'
said = ''          /* every MCP answer, for F12 */

/* ---- keys (test only) and policies ---- */
keys = work || 'keys'
address system "mkdir -p '"keys"'"
seed = .ShKeyVault~writeMasterFile(keys || sep || 'statement.key')
pdir = work || 'policies'
address system "mkdir -p '"pdir"'"
call writeLines pdir || sep || 'abc.policy', .array~of('ID=abc', 'COMPANY=ABC Health Ltd', 'VERSION=1', 'DOMAINS=abc.example', 'SUMMARIES=NONE', 'FRONTED_RETAIN_MAX_DAYS=30')
call writeLines pdir || sep || 'xyz.policy', .array~of('ID=xyz', 'COMPANY=XYZ plc', 'VERSION=1', 'DOMAINS=xyz.example', 'SUMMARIES=NONE')

ukCfg = config('uk', 'role=MAIN epoch=1 main=london1', 'london1', 'UKEU')
usCfg = config('us', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US')
mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 21, 0, 0)
uk = .ShCornerman~new(ukCfg, mailer, transport, clock)
us = .ShCornerman~new(usCfg, mailer, transport, clock)
gpSid = signIn(uk, mailer, 'gp@clinic.example')
gp = uk~signin~resolve(gpSid)
malSid = signIn(uk, mailer, 'mallory@other.example')
drSid = signIn(uk, mailer, 'dr@abc.example')
dr = uk~signin~resolve(drSid)
x = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, drSid)~value['sha256'], drSid)
xySid = signIn(uk, mailer, 'xavier@xyz.example')
x = uk~acknowledgePolicy(uk~dispatch('SLEEPERHOLD.POLICY.STATEMENT', .directory~new, xySid)~value['sha256'], xySid)
usSid = signIn(us, mailer, 'gp@clinic.example')

/* ---- the sheet: 52 rows, invented ---- */
firsts = 'Ann Bruce Carol Duncan Elspeth Fraser Gillian Hamish Isla Jamie Kirsty Lachlan Morag'~makeArray(' ')
lasts = 'Ferguson Macleod Robertson Stewart'~makeArray(' ')
blob = copies('QUJDREVGR0hJSktMTU5PUFFSU1RVVldYWVo', 2)
cols = .array~of('Patient Name', 'NHS Number', 'Date of Birth', 'Postcode', 'Town', 'Last Procedure', 'Notes', 'Internal Ref')
rows = .array~new
names = .array~new
nhs = .array~new
do i = 1 to 50
  nm = firsts[(i - 1) // 13 + 1] lasts[(i - 1) // 4 + 1]
  names~append(nm)
  nn = '943476' || right(i, 4, '0')
  nhs~append(nn)
  dob = 1940 + i || '-04-12'
  if i = 2 then dob = '05/12/1990'
  if i = 7 then dob = 'unknown'
  pc = 'EH' || (i % 10 + 1) '3DU'
  if i = 1 then pc = 'PA1 2BE'
  if i = 2 then pc = 'G128QQ'
  note = 'routine follow-up'
  if i = 3 then note = 'letter copied to jo.bloggs@example.com'
  if i = 4 then note = 'call back on 07700 900123'
  if i = 5 then note = 'daughter of' names[1] 'rang the surgery'
  if i = 6 then note = 'scan attached' blob
  proc = 'none'
  if i // 3 = 0 then proc = 'colonoscopy' 2014 + i // 10
  rows~append(.array~of(nm, nn, dob, pc, 'Paisley', proc, note, 'REF-' || right(i, 4, '0')))
end
rows~append(rows[1]~copy)
rows~append(rows[2]~copy)
sheetCsv = work || 'patients.csv'
.ShSheet~write(sheetCsv, cols, rows)
myRoles = .array~of('IDENTIFIER', 'IDENTIFIER', 'QUASI', 'QUASI', 'QUASI', 'KEEP', 'KEEP', 'DROP')

/* F01 */
o1 = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', .directory~new, gpSid)
said = said answer(o1)
job1 = o1~value['jobId']
noFileArg = 1
do t over .ShCornermanBroker~tools
  if t[1]~left(8) <> 'fronted.' then iterate
  do a over t[5]
    if wordpos(a~lower, 'file sheet content upload path data') > 0 then noFileArg = 0
  end
end
ok = o1~code = 'OPEN' & o1~value['uploadUrl'] = BASE || '/fronted/upload?j=' || job1 & noFileArg & o1~value['retainProposed'] = 'JOB'
call report 'F01', ok, o1~code o1~value['uploadUrl'] noFileArg o1~value['retainProposed']

/* F02 */
o2 = us~dispatch('SLEEPERHOLD.FRONTED.OPEN', .directory~new, usSid)
ok = o2~code = 'REFER'
if ok then ok = o2~value['endpoint'] = UKEP
call report 'F02', ok, o2~code

/* F03 */
o3a = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 31, 'reason', 'quarterly recall list'), drSid)
o3b = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 20, 'reason', 'monthly recall lists reuse the same patients'), drSid)
o3c = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 1, 'reason', 'one more day'), xySid)
ok = o3a~code = 'RETENTION_OVER_POLICY' & o3b~code = 'OPEN' & o3c~code = 'RETENTION_OVER_POLICY'
if ok then ok = o3a~value['ceilingDays'] = 30 & o3a~detail~pos('30') > 0 & o3c~value['ceilingDays'] = 0 & o3b~value['retainProposed'] = 20
call report 'F03', ok, o3a~code o3b~code o3c~code
jobA = o3b~value['jobId']

/* F04 */
pg = uk~frontedUploadPage(jobA, drSid)
p4 = upload(uk, jobA, drSid, sheetCsv)
c4a = uk~frontedConfirm(jobA, drSid, myRoles, 31)
c4b = uk~frontedConfirm(jobA, drSid, myRoles, 25)
c4c = uk~frontedConfirm(jobA, drSid, myRoles, 15)
recA = uk~fronted~record(dr, jobA)
ok = pg~ok & pg~value['page']~pos('20 days') > 0 & pg~value['page']~pos('monthly recall lists reuse the same patients') > 0
ok = ok & c4a~code = 'RETENTION_LONGER_THAN_PROPOSED' & c4b~code = 'RETENTION_LONGER_THAN_PROPOSED' & c4c~code = 'READY' & recA~RETAIN_AGREED = 15 & recA~RETAIN_PROPOSED = 20
call report 'F04', ok, pg~code c4a~code c4b~code c4c~code recA~RETAIN_AGREED

/* F05 */
/* dev7: a legacy workbook is known by its bytes (FS05): the OLE header */
call writeBytes work || 'legacy.xls', 'D0CF11E0A1B11AE1'x || copies('00'x, 504)
p5a = upload(uk, job1, gpSid, work || 'legacy.xls')
xlsxFile = work || 'patients.xlsx'
odsFile = work || 'patients.ods'
.ShSheet~write(xlsxFile, cols, rows)
.ShSheet~write(odsFile, cols, rows)
ox = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', .directory~new, gpSid)
jobX = ox~value['jobId']
px = upload(uk, jobX, gpSid, xlsxFile)
cx = uk~frontedConfirm(jobX, gpSid, myRoles, 'JOB')
oo = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', .directory~new, gpSid)
jobO = oo~value['jobId']
po = upload(uk, jobO, gpSid, odsFile)
co = uk~frontedConfirm(jobO, gpSid, myRoles, 'JOB')
ok = p5a~code = 'UNSUPPORTED_FORMAT' & p5a~detail~pos('.xlsx') > 0 & px~ok & cx~code = 'READY' & po~ok & co~code = 'READY'
if ok then ok = px~value['rows'] = 52 & po~value['rows'] = 52 & cx~value['rows'] = 52
call report 'F05', ok, p5a~code px~code cx~code po~code co~code

/* F06 */
h6 = handleRows(gp~TENANT)
p6 = upload(uk, job1, gpSid, sheetCsv)
f6 = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', job1), gpSid)
said = said answer(f6) answer(p6)
proposed = p6~value['roles']~makeString('L', ' ')
ok = p6~code = 'ROLES_PROPOSED' & proposed = 'IDENTIFIER IDENTIFIER QUASI QUASI KEEP KEEP KEEP KEEP' & f6~code = 'NOT_READY'
ok = ok & handleRows(gp~TENANT) = h6 & mappingOf(gp~TENANT, job1) = ''
call report 'F06', ok, p6~code proposed f6~code

c1 = uk~frontedConfirm(job1, gpSid, myRoles, 'JOB')
f1 = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', job1), gpSid)
said = said answer(c1) answer(f1)
model = .ShSheet~parseCsvText(f1~value['csv'])
mc = model~COLUMNS
hs = .array~new
do r over model~ROWS
  hs~append(r[1])
end

/* F07 */
okShape = 1
do h over hs
  if h~length <> 10 | h~left(4) <> 'CUS-' | \datatype(h~substr(5), 'U') then okShape = 0
end
distinct = .set~new
do h over hs
  distinct~put(h)
end
ok = c1~code = 'READY' & hs~items = 52 & okShape & distinct~items = 50 & hs[51] = hs[1] & hs[52] = hs[2] & hs[1] <> hs[2]
call report 'F07', ok, c1~code hs~items distinct~items

/* F08 */
sorted = hs~copy~sort
inOrder = sorted~makeString('L', ',') = hs~makeString('L', ',')
hasRow = 0
do i = 1 to hs~items
  if hs[i]~pos(i) > 0 then hasRow = 1
end
call report 'F08', \inOrder & \hasRow & hs~items > 50, inOrder hasRow

/* F09 */
ci = colIndex(mc)
ok = mc~makeString('L', '|') = 'handle|Date of Birth|Postcode|Last Procedure|Notes'
if ok then ok = model~ROWS[1][ci['Date of Birth']] = '80-89' & model~ROWS[2][ci['Date of Birth']] = '30-39' & model~ROWS[1][ci['Postcode']] = 'PA1' & model~ROWS[2][ci['Postcode']] = 'G12' & model~ROWS[10][ci['Postcode']] = 'EH2'
call report 'F09', ok, mc~makeString('L', '|') model~ROWS[1]~makeString('L', '|') model~ROWS[2]~makeString('L', '|')

/* F10 */
rec1 = uk~fronted~record(gp, job1)
w = 0
do r over model~ROWS
  do v over r
    if v = '[WITHHELD]' then w = w + 1
  end
end
nc = ci['Notes']
ok = rec1~WITHHELD = 5 & w = 5 & model~ROWS[3][nc] = '[WITHHELD]' & model~ROWS[4][nc] = '[WITHHELD]' & model~ROWS[5][nc] = '[WITHHELD]' & model~ROWS[6][nc] = '[WITHHELD]' & model~ROWS[7][ci['Date of Birth']] = '[WITHHELD]' & model~ROWS[8][nc] = 'routine follow-up'
call report 'F10', ok, rec1~WITHHELD w

/* F11 */
csvText = f1~value['csv']
leaksOut = ''
do i = 1 to 50
  do v over .array~of(names[i], nhs[i], 'REF-' || right(i, 4, '0'), rows[i][3], rows[i][4])
    if v = 'unknown' then iterate
    if csvText~pos(v) > 0 then leaksOut = leaksOut '[' || v || ']'
  end
end
do v over .array~of('jo.bloggs@example.com', '07700 900123', blob, 'Paisley')
  if csvText~pos(v) > 0 then leaksOut = leaksOut '[' || v || ']'
end
call report 'F11', leaksOut = '', leaksOut

/* F12: identifiers only at the zone node, encrypted at rest */
tdir = ukCfg~ROOT || sep || 'tenants' || sep || gp~TENANT
found = ''
do v over .array~of(names[1], names[25], nhs[1], nhs[40])
  if grepDir(tdir, v) > 0 then found = found '[store' v || ']'
  if grepDir(ukCfg~LOGS, v) > 0 then found = found '[log' v || ']'
  if said~pos(v) > 0 then found = found '[mcp' v || ']'
  if recText(rec1)~pos(v) > 0 then found = found '[record' v || ']'
end
ok = found = '' & handleRows(gp~TENANT) >= 50
call report 'F12', ok, found

/* F13, F14, F15: the model returns its work */
unknownHandle = 'CUS-ZZZZZZ'
if distinct~hasIndex(unknownHandle) then unknownHandle = 'CUS-YYYYYY'
ret = .array~of('handle,action,rule')
ret~append(hs[1] || ',colonoscopy due,last colonoscopy over 5 years ago')
ret~append(hs[3] || ',move appointment,clinic closed on the booked date')
ret~append(unknownHandle || ',colonoscopy due,last colonoscopy over 5 years ago')
ret~append(hs[4] || ',"=HYPERLINK(""http://x"")",formula test')
ret~append(hs[5] || ',+1+1,formula test')
ret~append(hs[6] || ',@SUM(1),formula test')
ret~append(hs[8] || ',-cmd,formula test')
ret~append(hs[9] || ',-5,number test')
ret~append(hs[10] || ',tell' names[11] 'about the change,leak test')
nEv = uk~events('SOVEREIGN_DATA')~items
r13 = uk~dispatch('SLEEPERHOLD.FRONTED.RETURN', args('jobId', job1, 'rows', ret~makeString('L', '0a'x)), gpSid, 'anthropic/us')
said13 = answer(r13)
v13 = r13~value
ok = r13~code = 'RETURNED' & v13['status'] = 'TESTIMONY' & v13['rows'] = 9 & said13~pos(names[1]) = 0 & said13~pos(names[11]) = 0 & said13~pos('colonoscopy') = 0
call report 'F13', ok, r13~code said13
rec1 = uk~fronted~record(gp, job1)
call report 'F14', v13['unknownHandles'] = 1 & rec1~UNKNOWN_HANDLES = 1, v13['unknownHandles'] rec1~UNKNOWN_HANDLES
ev = uk~events('SOVEREIGN_DATA')
ok = v13['leaks'] = 1 & rec1~LEAKS = 1 & ev~items = nEv + 1
if ok then ok = ev[ev~items]['DETAIL']~pos('basis=LEAK') > 0 & ev[ev~items]['DETAIL']~pos('hops=CALLER anthropic/us') > 0 & ev[ev~items]['DETAIL']~pos(names[11]) = 0
call report 'F15', ok, v13['leaks'] rec1~LEAKS ev~items

/* F16, F17: the delivery */
d16m = download(uk, job1, malSid)
noDownloadTool = 1
do t over .ShCornermanBroker~tools
  if t[1]~pos('download') > 0 | t[1]~pos('deliver') > 0 then noDownloadTool = 0
end
d16 = download(uk, job1, gpSid)
delFile = work || 'delivery.csv'
call writeBytes delFile, d16~value['content']
del = .ShSheet~read(delFile)
dc = colIndex(del~COLUMNS)
ok = d16~code = 'DELIVERED' & d16m~code = 'UNKNOWN_JOB' & noDownloadTool & del~COLUMNS~makeString('L', '|') = 'Patient Name|NHS Number|action|rule|review'
if ok then do
  r1 = del~ROWS[1]
  ok = r1[1] = names[1] & r1[2] = nhs[1] & r1[3] = 'colonoscopy due' & r1[4] = 'last colonoscopy over 5 years ago' & r1[5]~pos('model-proposed, for review') > 0
  ok = ok & del~ROWS[2][1] = names[3] & del~ROWS[3][1] = unknownHandle & del~ROWS[3][2] = '' & del~ROWS[3][5]~pos('UNKNOWN_HANDLE') > 0
  do r over del~ROWS
    if r[5]~pos('model-proposed, for review') = 0 then ok = .false
  end
end
call report 'F16', ok, d16~code d16m~code del~COLUMNS~makeString('L', '|')
csvOk = del~ROWS[4][3] = "'=HYPERLINK(""http://x"")" & del~ROWS[5][3] = "'+1+1" & del~ROWS[6][3] = "'@SUM(1)" & del~ROWS[7][3] = "'-cmd" & del~ROWS[8][3] = '-5'
/* the same formulas through an .xlsx delivery */
fx = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', jobX), gpSid)
mx = .ShSheet~parseCsvText(fx~value['csv'])
retX = 'handle,action' || '0a'x || mx~ROWS[1][1] || ',"=HYPERLINK(""http://x"")"' || '0a'x || mx~ROWS[2][1] || ',@SUM(1)'
rx = uk~dispatch('SLEEPERHOLD.FRONTED.RETURN', args('jobId', jobX, 'rows', retX), gpSid, 'anthropic/us')
dx = download(uk, jobX, gpSid)
xf = work || 'delivery.xlsx'
call writeBytes xf, dx~value['content']
wb = .SpreadsheetReader~open(xf)
sh = wb~sheets[1]
xlsxOk = dx~code = 'DELIVERED'
seen = 0
do r = 2 to sh~maxRow
  do c = 1 to sh~maxColumn
    cell = sh~cellAt(r, c)
    if cell == .nil then iterate
    v = cell~semanticValue~string
    if v~left(1) = '=' | v~left(1) = '@' then do
      seen = seen + 1
      if cell~hasFormula then xlsxOk = .false
    end
  end
end
call report 'F17', csvOk & xlsxOk & seen = 2, csvOk xlsxOk seen

/* F18 (delivered): a JOB mapping is gone once the user has downloaded */
d18 = download(uk, job1, gpSid)
mapping1 = mappingOf(gp~TENANT, job1)
f18a = d18~code = 'MAPPING_EXPIRED' & handleCount(gp~TENANT, mapping1) = 0 & grepDir(tdir || sep || 'fronted' || sep || 'fronted.sqlite', names[2]) = 0

/* F19, F20 on dr's jobs */
fA = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', jobA), drSid)
hA = .ShSheet~parseCsvText(fA~value['csv'])~ROWS
oB = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 15, 'reason', 'same recall list next month', 'reuseJob', jobA), drSid)
jobB = oB~value['jobId']
pB = upload(uk, jobB, drSid, sheetCsv)
cB = uk~frontedConfirm(jobB, drSid, myRoles, 15)
fB = uk~dispatch('SLEEPERHOLD.FRONTED.FETCH', args('jobId', jobB), drSid)
hB = .ShSheet~parseCsvText(fB~value['csv'])~ROWS
same = hA[1][1] = hB[1][1] & hA[30][1] = hB[30][1] & mappingOf(dr~TENANT, jobA) = mappingOf(dr~TENANT, jobB)

oR = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 10, 'reason', 'two-week audit window'), drSid)
jobR = oR~value['jobId']
pR = upload(uk, jobR, drSid, sheetCsv)
cR = uk~frontedConfirm(jobR, drSid, myRoles, 10)
q20 = uk~dispatch('SLEEPERHOLD.FRONTED.RETAIN', args('jobId', jobR, 'days', 25, 'reason', 'audit extended by the practice'), drSid)
recR1 = uk~fronted~record(dr, jobR)
q20b = uk~dispatch('SLEEPERHOLD.FRONTED.RETAIN', args('jobId', jobR, 'days', 31, 'reason', 'too long'), drSid)
noConfirmTool = 1
do t over .ShCornermanBroker~tools
  if t[1]~pos('confirm') > 0 then noConfirmTool = 0
end
k20 = uk~frontedConfirmRetain(jobR, drSid)
recR2 = uk~fronted~record(dr, jobR)
f20a = q20~code = 'AWAITING_USER' & recR1~RETAIN_AGREED = 10 & q20b~code = 'RETENTION_OVER_POLICY' & noConfirmTool & k20~code = 'CONFIRMED' & recR2~RETAIN_AGREED = 25

/* F18 (abandoned): a JOB job never completed goes after 7 days */
oG = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', .directory~new, gpSid)
jobG = oG~value['jobId']
x = upload(uk, jobG, gpSid, sheetCsv)
x = uk~frontedConfirm(jobG, gpSid, myRoles, 'JOB')
mapG = mappingOf(gp~TENANT, jobG)
beforeG = handleCount(gp~TENANT, mapG)
clock~fixed = clock~fixed~addDays(8)
x = uk~frontedSweep(gp~TENANT)
x = uk~frontedSweep(dr~TENANT)
recG = uk~fronted~record(gp, jobG)
f18b = beforeG >= 50 & handleCount(gp~TENANT, mapG) = 0 & recG~STATUS = 'EXPIRED'
call report 'F18', f18a & f18b, d18~code beforeG handleCount(gp~TENANT, mapG) recG~STATUS

/* F19: after its 15 days, jobA's mapping is deleted */
mid = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 5, 'reason', 'still in window', 'reuseJob', jobA), drSid)
clock~fixed = clock~fixed~addDays(8)
x = uk~frontedSweep(dr~TENANT)
/* day 16: web sessions last 14 days, so both users sign in again */
drSid = signIn(uk, mailer, 'dr@abc.example')
gpSid = signIn(uk, mailer, 'gp@clinic.example')
late = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 5, 'reason', 'after the window', 'reuseJob', jobA), drSid)
ok = same & oB~code = 'OPEN' & cB~code = 'READY' & mid~code = 'OPEN' & late~code = 'MAPPING_EXPIRED' & handleCount(dr~TENANT, mappingOf(dr~TENANT, jobA)) = 0
call report 'F19', ok, same oB~code cB~code mid~code late~code

/* F20: the user's extension is in force: jobR (10 days, extended to 25) is alive at day 16 */
lateR = uk~dispatch('SLEEPERHOLD.FRONTED.OPEN', args('retain', 5, 'reason', 'audit follow-up', 'reuseJob', jobR), drSid)
call report 'F20', f20a & lateR~code = 'OPEN', q20~code recR1~RETAIN_AGREED q20b~code k20~code recR2~RETAIN_AGREED lateR~code

/* F21 */
rec1 = uk~fronted~record(gp, job1)
rt = recText(rec1)
ok = rec1~KIND = 'FRONTED_JOB' & rec1~ROWS = 52 & rec1~COLUMNS_BY_ROLE = 'IDENTIFIER=2 QUASI=3 KEEP=2 DROP=1' & rec1~WITHHELD = 5 & rec1~HANDLES = 50 & rec1~UNKNOWN_HANDLES = 1 & rec1~LEAKS = 1
ok = ok & rec1~RETAIN_PROPOSED = 'JOB' & rec1~RETAIN_AGREED = 'JOB' & rec1~CONFIRMED_BY = gp~ACCOUNT & rec1~CONFIRMED <> '' & rec1~RETURNED <> '' & rec1~DELIVERED <> ''
do i = 1 to 50
  if rt~pos(names[i]) > 0 | rt~pos(nhs[i]) > 0 then ok = .false
end
st = uk~dispatch('SLEEPERHOLD.FRONTED.STATUS', args('jobId', job1), gpSid)
ok = ok & st~ok & st~value~KIND = 'FRONTED_JOB'
call report 'F21', ok, rt

address system 'rm -rf "'keys'"'
exit 0

/* ---- helpers ---- */
config:
  use arg name, roleLine, nodeName, zoneName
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
  c~HOLDPKG = holdPkg
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  address system "mkdir -p '"nodeDir"'"
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  /* dev9: the zone file this node's operator would sign (tests/TestZones.cls) */
  zk = .CmTestZones~write(c~SECRETS, c~NODE, c~ZONE)
  address system "cp '"keys"/statement.key' '"c~SECRETS"/'"
  return c

handleRows:
  use arg tenant
  f = ukCfg~ROOT || sep || 'tenants' || sep || tenant || sep || 'fronted' || sep || 'fronted.sqlite'
  if \.File~new(f)~exists then return 0
  s = .RexxSqlSqliteSession~open(f)
  r = s~execute('SELECT count(*) AS n FROM handle')
  s~close
  return r~rows[1]['N']

handleCount:
  use arg tenant, mapping
  f = ukCfg~ROOT || sep || 'tenants' || sep || tenant || sep || 'fronted' || sep || 'fronted.sqlite'
  s = .RexxSqlSqliteSession~open(f)
  r = s~executeBound('SELECT count(*) AS n FROM handle WHERE mapping = ?', .array~of(.array~of('TEXT', mapping)))
  s~close
  return r~rows[1]['N']

mappingOf:
  use arg tenant, jobId
  f = ukCfg~ROOT || sep || 'tenants' || sep || tenant || sep || 'fronted' || sep || 'fronted.sqlite'
  s = .RexxSqlSqliteSession~open(f)
  r = s~executeBound('SELECT mapping FROM job WHERE id = ?', .array~of(.array~of('TEXT', jobId)))
  s~close
  if r~rowCount = 0 then return ''
  return r~rows[1]['MAPPING']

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

colIndex: procedure
  use arg cols
  t = .directory~new
  do i = 1 to cols~items
    t[cols[i]] = i
  end
  return t

answer: procedure
  /* an MCP answer as text: code, detail and every value */
  use arg r
  return r~code r~detail asText(r~value)

recText: procedure
  use arg rec
  return asText(rec)

asText: procedure
  use arg v
  if v == .nil then return ''
  if v~isA(.string) then return v
  t = ''
  if v~isA(.collection) then do i over v~allIndexes
    t = t asText(v[i])
  end
  return t

grepDir: procedure
  use arg dir, needle
  if \.File~new(dir)~exists then return 0
  tmp = work_tmp()
  call writeLines tmp, .array~of(needle)
  address system 'grep -r -l -a -F -f "'tmp'" "'dir'" > "'tmp'.out" 2>/dev/null'
  n = .stream~new(tmp || '.out')~arrayIn~items
  call SysFileDelete tmp
  call SysFileDelete tmp || '.out'
  return n

work_tmp: procedure
  return SysTempFileName('/tmp/cm_needle_????????')

writeBytes: procedure
  use arg f, bytes
  s = .stream~new(f)
  s~open('write replace')
  s~charOut(bytes)
  s~close
  return

/* dev7: the sheet arrives through an upload ticket and the transfer route;
   the delivery leaves through a download ticket (FS03-FS08)             */
upload: procedure
  use arg svc, job, sid, path
  t = svc~frontedUploadTicket(job, sid, filespec('name', path))
  if \t~ok then return t
  s = .stream~new(path)
  s~open('read')
  bytes = s~charIn(1, s~chars)
  s~close
  h = .directory~new
  h['cookie'] = 'cm_session=' || sid
  u = t~value['url']
  resp = .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('POST', u, u, '', 'HTTP/1.1', h, bytes, .true))
  parse value resp~body with '"code":"' code '"' . '"detail":"' detail '"'
  if resp~status <> 201 then return .WireUIResult~failure(code, detail)
  return svc~frontedPrepare(job, sid)

download: procedure
  use arg svc, job, sid
  t = svc~frontedDownloadTicket(job, sid)
  if \t~ok then return t
  h = .directory~new
  h['cookie'] = 'cm_session=' || sid
  u = t~value['url']
  resp = .CmTransferRoutes~new(svc)~beforeRequest(.HttpRequest~new('GET', u, u, '', 'HTTP/1.1', h, '', .true))
  if resp~status <> 200 then do
    parse value resp~body with '"code":"' code '"'
    return .WireUIResult~failure(code, 'download refused' resp~status)
  end
  v = .directory~new
  v['content'] = resp~body
  return .WireUIResult~success(v, 'DELIVERED')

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
