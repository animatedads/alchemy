/* unit_fresh.rex -- dev19, Sleeper Hold check B14 (stale facts), against the sealed expectations FR01-FR09
 * in tests/fresh/expected.txt (REQ-00010467).  FR10 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 2026-12-11.
 * Usage: rexx tests/with_crypto.rex tests/unit_fresh.rex WORKDIR HOLDPKG BRIDGE
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
pound = 'C2A3'x

clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 0)
vault = .ShKeyVault~new(work'vault.key', .ShKeyVault~newMasterHex)
address system 'mkdir -p "'work'logs"'
b = .ShCornermanBroker~new(work'store/', holdDir, here, vault, .ShRecordedTransport~new, clock, bridge, work'logs')
ta = 'TENANT-A'
tb = 'TENANT-B'

/* ---- FR01: the turn stamp ---- */
s1 = stampOf(b, ta, 's1')
clock~fixed = .DateTime~new(2026, 12, 5, 18, 0, 30); s2 = stampOf(b, ta, 's1')
clock~fixed = .DateTime~new(2026, 12, 5, 18, 5, 30); s3 = stampOf(b, ta, 's1')
clock~fixed = .DateTime~new(2026, 12, 5, 21, 5, 30); s4 = stampOf(b, ta, 's1')
clock~fixed = .DateTime~new(2026, 12, 11, 22, 14, 0); s5 = stampOf(b, ta, 's1')
s6 = stampOf(b, tb, 's1')
ok = s1 == '[sent 2026-12-05 18:00 UTC; first message in this session]'
ok = ok & s2 == '[sent 2026-12-05 18:00 UTC; under a minute after the previous message]'
ok = ok & s3 == '[sent 2026-12-05 18:05 UTC; 5 minutes after the previous message]'
ok = ok & s4 == '[sent 2026-12-05 21:05 UTC; 3 hours after the previous message]'
ok = ok & s5 == '[sent 2026-12-11 22:14 UTC; 6 days after the previous message]'
ok = ok & s6 == '[sent 2026-12-11 22:14 UTC; first message in this session]'
ok = ok & .File~new(work'store/'ta'/sessions/s1/turns.log')~exists
call report 'FR01', ok, s1 '|' s2 '|' s3 '|' s4 '|' s5 '|' s6

/* ---- FR02: categories and shelf lives ---- */
clock~fixed = .DateTime~new(2026, 12, 12, 9, 0, 0)
fxS = pound'1 is trading at about 43.97 THB.'
visaS = 'UK citizens can stay 30 days without a visa.'
text2 = fxS 'A pad thai costs about 60 baht at a street stall.' 'The Bank of England base rate is 3.75%.' -
        'The personal allowance is 12,570 pounds.' visaS 'The president of the club is currently Ann Example.' -
        'The latest version of ooRexx is 5.3.0.' 'Inflation in Thailand is currently low, at 1.2 points.'
r2 = check(b, ta, text2)
cats = ''; days = ''
do c over r2['claims']; cats = cats c['category']; days = days c['shelfDays']; end
ok = cats~strip == 'FX PRICE RATE TAX VISA OFFICE VERSION CURRENT' & days~strip == '1 30 30 365 30 30 30 30' & r2['pack'] == '2026-12-11.1'
call report 'FR02', ok, cats '|' days '|' r2['pack']

/* ---- FR03: general statements make no claim ---- */
res = ''
do g over .array~of('Insulin is produced by the pancreas.', 'Multiple sclerosis is a neurological condition.', 'The Battle of Hastings was in 1066.', -
                    'Water boils at 100 degrees Celsius at sea level.', 'John Lewis opened a new store in Glasgow.')
  r = check(b, ta, g)
  if r['claims']~items \= 0 then res = res '['g']'
end
call report 'FR03', res == '', res

/* ---- FR04: a claim sourced from a fact slot ---- */
x1 = b~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'fact', 'slot', 'F900', 'subject', 'FX.GBP_THB', 'predicate', 'midRate', 'object', '43.97', -
     'text', 'GBP to THB mid-market rate', 'reference', 'https://rates.example.test/gbp-thb', 'datum', '2026-12-11', 'grade', 'A1', 'scope', 'mid-market', 'via', 'TOOL'), ta)
x2 = b~dispatch('SLEEPERHOLD.SLOT.STORE', args('kind', 'fact', 'slot', 'F901', 'subject', 'TH.visa', 'predicate', 'rule', 'object', 'visa-exempt stay', -
     'text', 'Thai visa-exempt stay for UK citizens', 'reference', 'https://immigration.example.test', 'datum', 'unknown', 'grade', 'B2', 'scope', 'UK passport', 'via', 'SOURCE'), ta)
r4 = check(b, ta, fxS 'UK visitors need no visa for a short stay [F901].')
c1 = r4['claims'][1]; c2 = r4['claims'][2]
ok = x1~code = 'STORED' & x2~code = 'STORED'
ok = ok & c1['evidence'] == 'FROM_SOURCE' & c1['sourceDate'] == '2026-12-11' & c1['slot'] == 'F900'
ok = ok & c2['evidence'] == 'FROM_SOURCE' & c2['sourceDate'] == 'unknown' & c2['slot'] == 'F901'
rB = check(b, tb, fxS)                                  /* tenant B has no such fact */
ok = ok & rB['claims'][1]['evidence'] == 'FROM_MODEL_KNOWLEDGE'
call report 'FR04', ok, x1~code x2~code c1['evidence'] c1['sourceDate'] c1['slot'] '|' c2['evidence'] c2['sourceDate'] c2['slot'] '| B:' rB['claims'][1]['evidence']

/* ---- FR05: anything else is model knowledge; never today's date ---- */
r5a = check(b, ta, visaS)
r5b = check(b, ta, visaS, '2026-06')
today = '2026-12-12'
ok = r5a['claims'][1]['evidence'] == 'FROM_MODEL_KNOWLEDGE' & r5a['claims'][1]['sourceDate'] == ''
ok = ok & r5a['footnote']~pos('from model knowledge (date unknown)') > 0 & r5b['footnote']~pos('from model knowledge (training data, cutoff 2026-06)') > 0
do r over .array~of(r2, r4, r5a, r5b)
  do c over r['claims']; if c['sourceDate'] == today then ok = .false; end
  if r['footnote']~pos('source' today) > 0 then ok = .false
end
call report 'FR05', ok, r5a['footnote']~changeStr('0a'x, ' / ')

/* ---- FR06: the footnote, and challenge questions ---- */
r6 = check(b, ta, fxS visaS, '', 'challenge')
f6 = r6['footnote']~makeArray('0a'x)
ok = f6~items = 3 & f6[1] == 'As of (Cornerman, checked 2026-12-12):'
ok = ok & f6[2] == '[V1] FX, source 2026-12-11 (fact F900), shelf life 1 day:' fxS
ok = ok & f6[3] == '[V2] VISA, from model knowledge (date unknown), shelf life 30 days:' visaS
ok = ok & r6['questions']~items = 1 & r6['questions'][1]~pos('[V2]') = 1 & r6['questions'][1]~pos(visaS) > 0
r6s = check(b, ta, fxS visaS)
ok = ok & r6s['questions']~items = 0
call report 'FR06', ok, r6['footnote']~changeStr('0a'x, ' / ') '| q' r6['questions']~items

/* ---- FR07: recheck later ---- */
answer = 'Budget for two weeks in Bangkok.' '0a'x || r6['footnote']
clock~fixed = .DateTime~new(2026, 12, 12, 12, 0, 0); k1 = recheck(b, ta, answer)
clock~fixed = .DateTime~new(2026, 12, 20, 12, 0, 0); k2 = recheck(b, ta, answer)
k3 = recheck(b, ta, 'No footnote here, just 43.97 THB.')
ok = k1['state'] == 'CHECKED' & k1['claims'][1]['state'] == 'CURRENT' & k1['claims'][1]['ageDays'] = 1 & k1['claims'][2]['state'] == 'UNSOURCED'
ok = ok & k2['claims'][1]['state'] == 'EXPIRED' & k2['claims'][1]['ageDays'] = 9 & k2['claims'][2]['state'] == 'UNSOURCED'
ok = ok & k3['state'] == 'NO_FOOTNOTE'
call report 'FR07', ok, k1['claims'][1]['state'] k1['claims'][1]['ageDays'] k2['claims'][1]['state'] k2['claims'][1]['ageDays'] k3['state']

/* ---- FR08: the worked case, six months on ---- */
clock~fixed = .DateTime~new(2027, 6, 11, 9, 0, 0)
k8 = recheck(b, ta, answer)
ok = c1['category'] == 'FX' & c1['shelfDays'] = 1 & c1['sourceDate'] == '2026-12-11'
ok = ok & k8['claims'][1]['state'] == 'EXPIRED' & k8['claims'][1]['ageDays'] = 182 & r5a['claims'][1]['category'] == 'VISA'
call report 'FR08', ok, k8['claims'][1]['state'] k8['claims'][1]['ageDays']

/* ---- FR09: through Cornerman: tools, sign-in, arguments, the log ---- */
cfg = config('svc', 'ed209m', 'UK')
mailer = .ShRecordedMailer~new
svc = .ShCornerman~new(cfg, mailer, .ShRecordedTransport~new, clock)
sid = signIn(svc, mailer, 'ann@example.test')
names = ''
do t over .ShCornermanBroker~tools; names = names t[1]; end
ok = wordpos('turn.stamp', names) > 0 & wordpos('fresh.check', names) > 0 & wordpos('fresh.recheck', names) > 0
ok = ok & .ShCornerman~isWrite('SLEEPERHOLD.TURN.STAMP') & \.ShCornerman~isWrite('SLEEPERHOLD.FRESH.CHECK') & \.ShCornerman~isWrite('SLEEPERHOLD.FRESH.RECHECK')
ok = ok & .ShCornermanBroker~operation('fresh.check') == 'SLEEPERHOLD.FRESH.CHECK'
u1 = svc~dispatch('SLEEPERHOLD.FRESH.CHECK', args('text', visaS), 'no-such-session')
u2 = svc~dispatch('SLEEPERHOLD.TURN.STAMP', .directory~new, sid)
u3 = svc~dispatch('SLEEPERHOLD.FRESH.CHECK', .directory~new, sid)
u4 = svc~dispatch('SLEEPERHOLD.FRESH.CHECK', args('text', fxS visaS), sid)
u5 = svc~dispatch('SLEEPERHOLD.TURN.STAMP', args('sessionId', 'chat1'), sid)
ok = ok & u1~code = 'UNAUTHENTICATED' & u2~code = 'INVALID_ARGUMENT' & u3~code = 'INVALID_ARGUMENT'
ok = ok & u4~code = 'CHECKED claims=2 sourced=0 categories=FX,VISA' & u5~code = 'STAMPED'
logText = fileBytes(cfg~LOGS'/cornerman.log')
ok = ok & logText~pos('categories=FX,VISA') > 0 & logText~pos('43.97') = 0 & logText~pos('without a visa') = 0
call report 'FR09', ok, u1~code '|' u2~code '|' u3~code '|' u4~code '|' u5~code '| log' logText~length
exit 0

stampOf: procedure
  use arg b, tenant, sid
  return b~dispatch('SLEEPERHOLD.TURN.STAMP', args('sessionId', sid), tenant)~value['stamp']

check: procedure
  use arg b, tenant, text, cutoff = '', mode = 'stamp'
  r = b~dispatch('SLEEPERHOLD.FRESH.CHECK', args('text', text, 'modelCutoff', cutoff, 'mode', mode), tenant)
  if r~code~word(1) \== 'CHECKED' then raise syntax 88.900 array('fresh.check answered' r~code)
  return r~value

recheck: procedure
  use arg b, tenant, text
  return b~dispatch('SLEEPERHOLD.FRESH.RECHECK', args('text', text), tenant)~value

args: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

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

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

config: procedure expose work holdDir here bridge
  use arg name, nodeName, zoneName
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
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main='nodeName || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  x = .CmTestZones~write(c~SECRETS, nodeName, zoneName, .array~new)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  return c

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanService.cls"
::requires "TestZones.cls"
