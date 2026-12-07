/* unit_signin.rex -- e-mailed one-time-link sign-in, against the sealed
 * expectations S01-S14 in tests/signin/expected.txt (REQ-00008221).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-05.
 * Usage: rexx unit_signin.rex WORKDIR
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
numeric digits 20
db = work || 'accounts.sqlite'
call SysFileDelete db
logFile = work || 'signin.log'
call SysFileDelete logFile
service = .LogService~new('cornerman-test')
target = .FactGuardProgressTarget~new('file', logFile, .false)
service~addTarget(target)
service~addRule(.LogRule~new('t1', 'cornerman', 'SHSIGNIN', 'NOTE', .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of('file'), .nil))
mailer = .ShRecordedMailer~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 19, 30, 0)
si = .ShSignin~new(db, mailer, clock)
si~log = service~loggerFor(si, 'NOTE')
secrets = .array~new      /* every token and session id seen, for S14 */

/* S01, S02, S03 */
a1 = si~request('known@example.test')
t1 = tokenOf(mailer~sent[1]~TEXT)
c = si~confirm(t1)          /* known@ now has an account */
secrets~append(t1); secrets~append(c~SESSION)
ans1 = si~request('known@example.test')
ans2 = si~request('nobody-yet@example.test')
call report 'S01', ans1 == ans2 & ans1 == a1, 'answers differ'
t = tokenOf(mailer~sent[2]~TEXT)
secrets~append(t)
link = linkOf(mailer~sent[2]~TEXT)
ok = link == 'https://cornerman.rasenfalcon.com/signin/confirm?t=' || t & t~length = 43 & t~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_') = 0 & linkCount(mailer~sent[2]~TEXT) = 1
call report 'S02', ok, 'link:' link
hashes = si~storedHashes
ok = hashes~hasItem(.SHA256~new(t)~digest~lower)
s = .stream~new(db); s~open('read'); bytes = s~charIn(1, s~chars); s~close
call report 'S03', ok & bytes~pos(t) = 0, 'token hash missing or token in clear'

/* S04, S05 */
t3 = tokenOf(mailer~sent[3]~TEXT)        /* nobody-yet@ */
secrets~append(t3)
page = si~confirmPage(t3)
before = si~accountCount
call report 'S04', page~pos('method="post"') > 0 & page~pos(t3) > 0 & si~accountCount = before, 'GET signed something in'
c3 = si~confirm(t3)
ok = c3 \== .nil
if ok then ok = c3~NEW & si~accountCount = before + 1 & si~resolve(c3~SESSION) \== .nil
if c3 \== .nil then secrets~append(c3~SESSION)
call report 'S05', ok, si~lastCode

/* S06 */
r = si~confirm(t3)
call report 'S06', r == .nil & si~lastCode = 'USED', si~lastCode

/* S07 */
x = si~request('late@example.test')
tl = tokenOf(mailer~sent[mailer~sent~items]~TEXT)
secrets~append(tl)
clock~fixed = clock~fixed~addMinutes(16)
r = si~confirm(tl)
call report 'S07', r == .nil & si~lastCode = 'EXPIRED', si~lastCode

/* S08: five requests in the hour, the sixth refused and not mailed */
clock~fixed = .DateTime~new(2026, 12, 5, 21, 0, 0)
do 5
  x = si~request('busy@example.test')
end
n0 = mailer~sent~items
x = si~request('busy@example.test')
call report 'S08', si~lastCode = 'RATE_LIMITED' & mailer~sent~items = n0, si~lastCode
do i = n0 - 4 to n0
  secrets~append(tokenOf(mailer~sent[i]~TEXT))
end

/* S09 */
x = si~request('Mixed.Case@RasenFalcon.example')
tm = tokenOf(mailer~sent[mailer~sent~items]~TEXT)
secrets~append(tm)
cm = si~confirm(tm)
secrets~append(cm~SESSION)
x = si~request('mixed.case@rasenfalcon.example')
tm2 = tokenOf(mailer~sent[mailer~sent~items]~TEXT)
secrets~append(tm2)
cm2 = si~confirm(tm2)
secrets~append(cm2~SESSION)
call report 'S09', \cm2~NEW & cm2~ACCOUNT = cm~ACCOUNT & mailer~sent[mailer~sent~items - 1]~TO = 'mixed.case@rasenfalcon.example', 'two accounts for one address'

/* S10 */
n0 = mailer~sent~items
x = si~request('not an address')
code1 = si~lastCode
x = si~request('no-at-sign.example')
call report 'S10', code1 = 'INVALID_ADDRESS' & si~lastCode = 'INVALID_ADDRESS' & mailer~sent~items = n0, code1 si~lastCode

/* S11 */
ck = cm~COOKIE
ok = ck~pos('HttpOnly') > 0 & ck~pos('Secure') > 0 & ck~pos('SameSite=Lax') > 0
s = .stream~new(db); s~open('read'); bytes = s~charIn(1, s~chars); s~close
ok = ok & si~storedHashes~hasItem(.SHA256~new(cm~SESSION)~digest~lower) & bytes~pos(cm~SESSION) = 0
call report 'S11', ok, ck

/* S12 */
x = si~signOut(cm~SESSION)
call report 'S12', si~resolve(cm~SESSION) == .nil & si~resolve(cm2~SESSION) \== .nil, 'sign-out'

/* S13 */
clock~fixed = clock~fixed~addDays(15)
call report 'S13', si~resolve(cm2~SESSION) == .nil, 'a 15-day-old session still resolves'

/* S14 */
si~close
s = .stream~new(logFile); s~open('read'); logText = s~charIn(1, s~chars); s~close
leak = 0
do x over secrets
  if x == .nil then iterate
  if logText~pos(x) > 0 then leak = leak + 1
end
call report 'S14', leak = 0 & logText~length > 0, leak 'secret(s) in the log, log bytes' logText~length
exit 0

tokenOf: procedure
  use arg text
  parse var text . '?t=' tok '0a'x .
  return tok~strip

linkOf: procedure
  use arg text
  parse var text . 'https://' rest '0a'x .
  return 'https://' || rest~strip

linkCount: procedure
  use arg text
  return text~countStr('https://')

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "SleeperHoldOpinion.cls"
::requires "CornermanSignin.cls"
::requires "FactGuardLog.cls"
