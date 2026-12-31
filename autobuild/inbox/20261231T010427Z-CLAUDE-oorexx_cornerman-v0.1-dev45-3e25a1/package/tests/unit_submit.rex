/* unit_submit.rex -- dev18, sign-in mail by remote submission to the SMTP MI, against the sealed
 * expectations RS01-RS13 in tests/submit/expected.txt (REQ-00009793).  RS14 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), Cornerman chat, 2026-12-10.
 * Usage: rexx tests/with_crypto.rex tests/unit_submit.rex WORKDIR HOLDPKG BRIDGE
 * The SMTP MI is not here.  ContractPeer (below) answers as MI_PLACEMENT.md says the SMTP MI will: it reads the
 * draft by its reference, checks the digest, and binds request ID and digest to one spool ID.  It is a test
 * double written from the contract's sentences, not the SMTP stack.  The signature, though, is checked by the
 * stack's own verifier.  Every key and certificate is made in scratch by openssl for this run only.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
if right(work, 1) \= sep then work = work || sep
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
numeric digits 20
later = .DateTime~new~ticks + 30 * 86400
crlf = '0d0a'x
smtpBridge = value('RF_SMTP_BRIDGE_DIR', , 'ENVIRONMENT')
marker = 'LINKTEXT-7781'
who = 'someone@example.test'

/* ---- scratch CA and mail certificate; no DKIM key: that is the SMTP MI's ---- */
pki = work'pki'
address system 'mkdir -p "'pki'"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=Cornerman Mail Test CA" -keyout "'pki'/ca.key" -out "'pki'/ca.pem"'
call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN=Cornerman/emailAddress=cornerman@rasenfalcon.com" -keyout "'pki'/mail.key" -out "'pki'/mail.csr"'
call lineout pki'/mail.ext', 'subjectAltName=email:cornerman@rasenfalcon.com'
call lineout pki'/mail.ext', 'extendedKeyUsage=emailProtection'
call lineout pki'/mail.ext'
call sh 'openssl x509 -req -in "'pki'/mail.csr" -CA "'pki'/ca.pem" -CAkey "'pki'/ca.key" -CAcreateserial -days 2 -extfile "'pki'/mail.ext" -out "'pki'/mail.crt"'

/* ---- RS01: what the product files reach ---- */
reachS = reach(here, 'CornermanMailSubmit.cls')
reachC = reach(here, 'CornermanMailCore.cls')
bad = ''
do set over .array~of(reachS, reachC)
  do n over set~allIndexes
    if n~left(4) == 'Smtp' | n~left(12) == 'SecureSocket' | n == 'CornermanMail.cls' then bad = bad n
  end
end
mailSrc = fileBytes(here'CornermanMail.cls')
mainSrc = fileBytes(here'cornerman.rex')
ok = bad == '' & reachS~hasIndex('CornermanMailCore.cls') & mailSrc~pos('::class CmSmimeSigner') = 0 & mailSrc~pos('::requires "CornermanMailCore.cls"') > 0
ok = ok & fileBytes(here'CornermanMailCore.cls')~pos('::class CmSmimeSigner public') > 0 & .CmSmimeSigner~module_version = '0.1-dev14'
ok = ok & mainSrc~pos('::requires "CornermanMail.cls"') = 0 & mainSrc~pos('loadPackage("CornermanMail.cls")') > 0 & mainSrc~pos('::requires "CornermanMailSubmit.cls"') > 0
call report 'RS01', ok, 'reaches:' bad

/* ---- RS02: start ---- */
clk = .TestClock~new(1000)
c1 = config('r1', 'ed209m', 'US', 1)
c1~MAILWAIT = 0
car1 = .TestCarrier~new
m1 = .CmMailRemote~start(c1, car1)
m1~clock = clk
res = ''
if m1~mode \== 'REMOTE' | m1~subject \== 'cornerman@rasenfalcon.com' then res = res '[start:' m1~mode m1~problem']'
if .File~new(c1~SECRETS'/dkim.key')~exists then res = res '[a dkim.key is present]'
mU = .CmMailRemote~start(c1)
if mU~mode \== 'UNAVAILABLE' | mU~problem~word(1) \== 'MAIL_CARRIER_UNWIRED' then res = res '[no carrier:' mU~mode mU~problem']'
c2 = config('r2', 'ed209m', 'US', 1)
call SysFileDelete c2~SECRETS'/mail.key'
mK = .CmMailRemote~start(c2, .TestCarrier~new)
if mK~mode \== 'UNAVAILABLE' | mK~problem~word(1) \== 'MAIL_KEY_MISSING' then res = res '[missing key:' mK~mode mK~problem']'
c3 = config('r3', 'ed209m', 'US', 1)
address system 'chmod 644 "'c3~SECRETS'/mail.key"'
mM = .CmMailRemote~start(c3, .TestCarrier~new)
if mM~mode \== 'UNAVAILABLE' | mM~problem~word(1) \== 'MAIL_KEY_MODE' then res = res '[key mode:' mM~mode mM~problem']'
c4 = config('r4', 'ed209m', 'US', 1)
call SysFileDelete c4~SECRETS'/mail.crt'
mC = .CmMailRemote~start(c4, .TestCarrier~new)
if mC~mode \== 'UNAVAILABLE' | mC~problem~word(1) \== 'MAIL_CERT_MISSING' then res = res '[missing cert:' mC~mode mC~problem']'
call report 'RS02', res == '', res

/* ---- RS03: sign here, one immutable draft ---- */
draftDir = c1~ROOT'/mail/drafts'
outboxDir = c1~ROOT'/mail/outbox'
car1~outboxDir = outboxDir
sent = m1~send(who, 'Your Cornerman sign-in link', 'Open this link:' || '0a'x || 'https://cornerman.rasenfalcon.com/signin/confirm?t='marker || '0a'x)
id1 = m1~lastId
rid1 = m1~lastRequest
file1 = draftDir'/'id1'.1.draft'
raw1 = fileBytes(file1)
parse var raw1 l1 (crlf) l2 (crlf) l3 (crlf) message1
ok = sent & l1 == 'MAIL FROM:<cornerman@rasenfalcon.com>' & l2 == 'RCPT TO:<'who'>' & l3 == '' & message1~pos('multipart/signed') > 0 & message1~pos(marker) > 0
ok = ok & .CmFs~modeOf(file1) == '600'
env = .SmtpEnvelope~new('<cornerman@rasenfalcon.com>')
env~addRecipient('<'who'>')
verifier = .OpenSslSmimeMessageSignatureVerifier~new(c1~SECRETS'/mail-ca.pem', , , smtpBridge'/openssl_smime.bridge.json')
v = verifier~inspect(.SmtpMessage~new(env, message1), 'cornerman@rasenfalcon.com')~value
p = message1~pos(marker)
tampered = message1~overlay('X', p)
vb = verifier~inspect(.SmtpMessage~new(env, tampered), 'cornerman@rasenfalcon.com')~value
ok = ok & v~verified & \vb~verified
call report 'RS03', ok, sent m1~lastCode l1 l2 v~verified vb~verified .CmFs~modeOf(file1)

/* ---- RS04: the request ---- */
first = car1~sent[1]
req1 = first[2]
want = .array~of('type', 'schema', 'requestId', 'draftId', 'revision', 'digest', 'label')~sort
got = req1~allIndexes~sort
sum1 = sha(raw1)
ok = first[1] == 'SMTP.SUBMIT' & got~makeString('L', ' ') == want~makeString('L', ' ')
ok = ok & req1['type'] == 'SMTP.SUBMIT' & req1['schema'] == 'smtp.submit/1' & req1['requestId'] == rid1 & req1['draftId'] == id1 & req1['revision'] == '1' & req1['digest'] == sum1 & req1['label'] == 'GLOBAL' & sum1~length = 64
all = ''
do k over req1~allIndexes; all = all req1[k]; end
ok = ok & all~pos('example.test') = 0 & all~pos(marker) = 0 & all~pos('BEGIN') = 0
call report 'RS04', ok, got~makeString('L', ' ') '|' all~left(200)

/* ---- RS06: the queue taking it is not SMTP acceptance; the receipt binds request and digest ---- */
peer = .ContractPeer~new(draftDir)
res = ''
if m1~statusOf(rid1) \== 'QUEUED' | m1~lastCode \== 'MAIL_QUEUED' then res = res '[after the queue took it:' m1~statusOf(rid1) m1~lastCode']'
wrong = .directory~new
wrong['type'] = 'SMTP.ACCEPTED'; wrong['requestId'] = rid1; wrong['digest'] = copies('0', 64); wrong['spoolId'] = 'SP-WRONG'; wrong['code'] = 'SMTP_ADMITTED'
car1~push(wrong)
x = m1~tick
if m1~statusOf(rid1) \== 'QUEUED' | m1~mismatches \= 1 then res = res '[wrong digest:' m1~statusOf(rid1) m1~mismatches']'
receipt1 = peer~admit(req1)
car1~push(receipt1)
x = m1~tick
recText = fileBytes(outboxDir'/'rid1'.rec')
if m1~statusOf(rid1) \== 'ACCEPTED' | recText~pos('ACCEPTED|') = 0 | recText~pos('|'receipt1['spoolId']) = 0 then res = res '[receipt:' m1~statusOf(rid1) receipt1['type'] receipt1['code']']'
call report 'RS06', res == '', res

/* ---- RS05: durable before the carrier; a refusing carrier leaves it QUEUED ---- */
car1~take = .false
before = car1~sent~items
sent5 = m1~send(who, 'Your Cornerman sign-in link', 'second' marker)
rid5 = m1~lastRequest
ok = sent5 & m1~lastCode == 'MAIL_QUEUED' & m1~statusOf(rid5) == 'QUEUED' & car1~sent~items = before + 1 & car1~sawRecord == .true
call report 'RS05', ok, sent5 m1~lastCode m1~statusOf(rid5) car1~sawRecord

/* ---- RS07: tick sends a QUEUED request again, the same; the peer's replay answers the original spool ---- */
car1~take = .true
n0 = car1~sent~items
clk~now = 1010
x = m1~tick
early = car1~sent~items - n0
clk~now = 1031
out7 = m1~tick
n1 = car1~sent~items
again = car1~sent[n1][2]
orig = car1~sent[before + 1][2]
same = again['requestId'] == rid5 & orig['requestId'] == rid5 & again['draftId'] == orig['draftId'] & again['revision'] == orig['revision'] & again['digest'] == orig['digest']
ra = peer~admit(orig)
rb = peer~admit(again)
car1~push(ra); car1~push(rb)
x = m1~tick
ok = early = 0 & n1 = n0 + 1 & out7[rid5] == 'RESENT' & same & ra['type'] == 'SMTP.ACCEPTED' & rb['spoolId'] == ra['spoolId'] & m1~statusOf(rid5) == 'ACCEPTED' & m1~mismatches = 1
conflict = orig~copy
conflict['digest'] = sum1
rc7 = peer~admit(conflict)
ok = ok & rc7['type'] == 'SMTP.REFUSED'
call report 'RS07', ok, early n1 - n0 same ra['type'] rb['spoolId'] m1~statusOf(rid5) rc7['type'] rc7['code']

/* ---- RS09: DELIVERED, REFUSED and UNCERTAIN are final ---- */
car1~push(reply('SMTP.DELIVERED', rid1, 'DELIVERED_250'))
x = m1~send(who, 's', 'third' marker); ridR = m1~lastRequest
car1~push(reply('SMTP.REFUSED', ridR, 'SENDER_POLICY'))
x = m1~send(who, 's', 'fourth' marker); ridU = m1~lastRequest
car1~push(reply('SMTP.UNCERTAIN', ridU, 'DATA_AMBIGUOUS'))
x = m1~send(who, 's', 'fifth' marker); ridQ = m1~lastRequest       /* stays QUEUED, for RS08 */
x = m1~tick
n2 = car1~sent~items
clk~now = 5000
out9 = m1~tick
resent = ''
do i = n2 + 1 to car1~sent~items; resent = resent car1~sent[i][2]['requestId']; end
ok = m1~statusOf(rid1) == 'DELIVERED' & m1~statusOf(ridR) == 'REFUSED' & m1~statusOf(ridU) == 'UNCERTAIN' & m1~statusOf(ridQ) == 'QUEUED'
ok = ok & resent~strip == ridQ & fileBytes(outboxDir'/'ridR'.rec')~pos('REFUSED|') > 0 & fileBytes(outboxDir'/'ridR'.rec')~pos('SENDER_POLICY') > 0
car1~push(reply('SMTP.DELIVERED', ridR, 'LATE'))
x = m1~tick
ok = ok & m1~statusOf(ridR) == 'REFUSED'
call report 'RS09', ok, m1~statusOf(rid1) m1~statusOf(ridR) m1~statusOf(ridU) m1~statusOf(ridQ) 'resent:' resent

/* ---- RS08: a new mailer on the same directories resumes ---- */
line1 = m1~outboxLine
m1~close
car8 = .TestCarrier~new
m8 = .CmMailRemote~start(c1, car8)
clk8 = .TestClock~new(9000)
m8~clock = clk8
x = m8~tick
ids = ''
do e over car8~sent; ids = ids e[2]['requestId']; end
ok = m8~mode == 'REMOTE' & m8~outboxLine == line1 & ids~strip == ridQ & car8~sent[1][2]['digest'] == sha(fileBytes(draftDir'/'car8~sent[1][2]['draftId']'.1.draft'))
ok = ok & m8~statusOf(rid1) == 'DELIVERED' & m8~statusOf(rid5) == 'ACCEPTED' & m8~statusOf(ridU) == 'UNCERTAIN'
call report 'RS08', ok, line1 '|' m8~outboxLine '| resent:' ids

/* ---- RS10: send waits a short time for the receipt ---- */
c1~MAILWAIT = 2
carA = .TestCarrier~new
carA~peer = peer
mA = .CmMailRemote~start(c1, carA)
clkA = .TestClock~new(20000)
mA~clock = clkA
sA = mA~send(who, 's', 'sixth' marker)
resA = sA mA~lastCode mA~lastSpool mA~statusOf(mA~lastRequest)
ok = sA & mA~lastCode == 'SMTP_ADMITTED' & mA~lastSpool~left(2) == 'SP' & mA~statusOf(mA~lastRequest) == 'ACCEPTED'
peer~denyNext = 'SENDER_POLICY'
sB = mA~send(who, 's', 'seventh' marker)
ok = ok & \sB & mA~lastCode == 'SENDER_POLICY' & mA~statusOf(mA~lastRequest) == 'REFUSED'
carA~peer = .nil
clkA~stepSize = 1
sC = mA~send(who, 's', 'eighth' marker)
ok = ok & sC & mA~lastCode == 'MAIL_QUEUED' & mA~statusOf(mA~lastRequest) == 'QUEUED'
call report 'RS10', ok, resA '|' sB mA~lastCode '|' sC

/* ---- RS11: health and sign-in, wired and unwired ---- */
clkA~stepSize = 0
carA~peer = peer
s1 = .ShCornerman~new(c1, mA, .ShRecordedTransport~new)
x = s1~signin~request(who)
h1 = s1~health
ok = s1~signin~lastCode = 'SENT' & h1~pos('mail=REMOTE signer=cornerman@rasenfalcon.com outbox=queued=') > 0 & h1~pos('accepted=') > 0
c5 = config('r5', 'ed209m', 'US', 1)
m5 = .CmMailRemote~start(c5)
s5 = .ShCornerman~new(c5, m5, .ShRecordedTransport~new)
x = s5~signin~request(who)
h5 = s5~health
ok = ok & s5~signin~lastCode = 'MAIL_UNAVAILABLE' & h5~pos('mail=UNAVAILABLE reason=MAIL_CARRIER_UNWIRED') > 0
p1 = h1~pos('mail=')
call report 'RS11', ok, s1~signin~lastCode h1~substr(max(p1, 1), 110) '|' s5~signin~lastCode

/* ---- RS12: foreign crypto; no shell ---- */
src = fileBytes(here'CornermanMailSubmit.cls') || fileBytes(here'CornermanMailCore.cls')
shellUse = 0
do line over src~makeArray('0a'x)
  w = line~strip~word(1)~lower
  if w == 'address' then shellUse += 1
end
ok = mA~lastDigestProvider == 'foreign.openssl.crypto' & shellUse = 0
call report 'RS12', ok, 'provider' mA~lastDigestProvider 'address statements' shellUse

/* ---- RS13: what the log and the outbox hold ---- */
logText = fileBytes(c1~LOGS'/cornerman-mail.log')
boxText = ''
call SysFileTree outboxDir'/*.rec', 'f.', 'FO'
do i = 1 to f.0; boxText = boxText || fileBytes(f.i); end
both = logText || boxText
ok = both~pos('example.test') = 0 & both~pos(marker) = 0 & both~pos('BEGIN') = 0 & both~pos('someone') = 0
ok = ok & logText~pos('MAIL_RECEIPT_MISMATCH') > 0 & logText~pos(rid1) > 0 & logText~pos('ACCEPTED spool') > 0 & boxText~pos(sum1) > 0 & f.0 >= 8
call report 'RS13', ok, 'log' logText~length 'outbox files' f.0
exit 0

reply: procedure
  use arg kind, rid, code
  r = .directory~new
  r['type'] = kind; r['requestId'] = rid; r['code'] = code
  return r

sha: procedure
  use arg bytes
  s = .SHA256~new
  s~update(bytes)
  d = s~digest
  if d~length = 32 then d = d~c2x
  return d~lower

reach: procedure
  /* every file name a Cornerman file reaches through ::requires, following files in this package */
  use arg dir, name
  seen = .directory~new
  todo = .queue~new
  todo~queue(name)
  do while todo~items > 0
    f = todo~pull
    if \.File~new(dir || f)~exists then iterate
    do line over fileBytes(dir || f)~makeArray('0a'x)
      if line~strip~left(10)~lower \== '::requires' then iterate
      parse var line . '"' r '"' .
      if r == '' | seen~hasIndex(r) then iterate
      seen[r] = .true
      todo~queue(r)
    end
  end
  return seen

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

config: procedure expose work holdDir here bridge pki later
  use arg name, nodeName, zoneName, withMail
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
  if withMail then do
    do f over .array~of('mail.key', 'mail.crt')
      address system 'cp "'pki'/'f'" "'c~SECRETS'/'f'"'
    end
    address system 'cp "'pki'/ca.pem" "'c~SECRETS'/mail-ca.pem"'
    address system 'chmod 600 "'c~SECRETS'/mail.key"'
  end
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

/* ---- the carrier, as a test object ---- */
::class TestCarrier
::attribute sent          /* .array of (service, a copy of the request) */
::attribute take          /* .false: the queue does not take requests */
::attribute peer          /* a ContractPeer that answers at once, or .nil */
::attribute outboxDir     /* set: note whether the outbox record is on disk when send is called (RS05) */
::attribute sawRecord
::method init
  expose sent take peer outboxDir sawRecord replies
  sent = .array~new
  take = .true
  peer = .nil
  outboxDir = ''
  sawRecord = ''
  replies = .queue~new
::method send
  expose sent take peer outboxDir sawRecord replies
  use strict arg service, req
  if outboxDir \== '' then sawRecord = .File~new(outboxDir'/'req['requestId']'.rec')~exists
  sent~append(.array~of(service, req~copy))
  if \take then return .false
  if peer \== .nil then replies~queue(peer~admit(req))
  return .true
::method poll
  expose replies
  if replies~items = 0 then return .nil
  return replies~pull
::method push
  expose replies
  use strict arg m
  replies~queue(m)

/* ---- MI_PLACEMENT.md, "Remote submission", as a test double: dereference the draft, check the digest, bind
        request ID and digest to one spool ID; a replay returns the original result; a conflict is denied ---- */
::class ContractPeer
::attribute denyNext
::method init
  expose draftDir known n denyNext
  use strict arg draftDir
  known = .directory~new
  n = 0
  denyNext = ''
::method admit
  expose draftDir known n denyNext
  use strict arg req
  r = .directory~new
  r['requestId'] = req['requestId']
  if denyNext \== '' then do
    r['type'] = 'SMTP.REFUSED'; r['code'] = denyNext
    denyNext = ''
    return r
  end
  s = .stream~new(draftDir'/'req['draftId']'.'req['revision']'.draft')
  bytes = ''
  if s~open('read') == 'READY:' then do; bytes = s~charin(1, s~chars); s~close; end
  h = .SHA256~new
  h~update(bytes)
  sum = h~digest
  if sum~length = 32 then sum = sum~c2x
  sum = sum~lower
  rid = req['requestId']
  if known~hasIndex(rid) then do
    if known[rid][1] \== req['digest'] then do
      r['type'] = 'SMTP.REFUSED'; r['code'] = 'SUBMIT_CONFLICT'
      return r
    end
    r['type'] = 'SMTP.ACCEPTED'; r['digest'] = known[rid][1]; r['spoolId'] = known[rid][2]; r['code'] = 'SMTP_ADMITTED'
    return r
  end
  if bytes == '' | sum \== req['digest'] then do
    r['type'] = 'SMTP.REFUSED'; r['code'] = 'DIGEST_MISMATCH'
    return r
  end
  n += 1
  known[rid] = .array~of(sum, 'SP'n)
  r['type'] = 'SMTP.ACCEPTED'; r['digest'] = sum; r['spoolId'] = 'SP'n; r['code'] = 'SMTP_ADMITTED'
  return r

::class TestClock
::attribute now set
::attribute stepSize
::method init
  expose now stepSize
  use strict arg now
  stepSize = 0
::method "now"
  expose now stepSize
  t = now
  now = now + stepSize
  return t

::requires "CornermanService.cls"
::requires "CornermanMail.cls"
::requires "CornermanMailSubmit.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
