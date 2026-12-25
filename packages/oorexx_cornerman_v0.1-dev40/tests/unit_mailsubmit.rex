/* unit_mailsubmit.rex -- dev28: sign-in mail by SMTP submission (mail=SUBMIT) and the test mailer
 * (mail=OUTBOX), against the sealed expectations SB01-SB14 (tests/mailsubmit/expected.txt) and OB01-OB04
 * (tests/mailsubmit/outbox.txt), REQ-00014047.  PV07 is run_tests.sh's own.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), Cornerman chat, 2026-12-22.
 * Usage: rexx tests/with_crypto.rex tests/unit_mailsubmit.rex WORKDIR HOLDPKG BRIDGE
 * The mail server is tests/mailsubmit_fixture.rex: the SMTP Secure Stack's own SmtpWireServer with its OpenSSL
 * server provider, on 127.0.0.1.  Every key and certificate is made in scratch by openssl for this run only.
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
stackBridge = value('RF_SMTP_BRIDGE_DIR', , 'ENVIRONMENT')
marker = 'LINKTEXT-2281'
who = 'someone@example.test'
subject = 'Your Cornerman sign-in link'
text = 'Open this link:' || '0a'x || 'https://cornerman.rasenfalcon.com/signin/confirm?t='marker || '0a'x
serverN = 0
serverPids = ''

/* ---- scratch keys: the mail signer, the mail server's CA and certificate, and another CA's server ---- */
pki = work'pki'
address system 'mkdir -p "'pki'"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=Cornerman Mail Test CA" -keyout "'pki'/ca.key" -out "'pki'/ca.pem"'
call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN=Cornerman/emailAddress=cornerman@rasenfalcon.com" -keyout "'pki'/mail.key" -out "'pki'/mail.csr"'
call putText pki'/mail.ext', 'subjectAltName=email:cornerman@rasenfalcon.com' || '0a'x || 'extendedKeyUsage=emailProtection' || '0a'x
call sh 'openssl x509 -req -in "'pki'/mail.csr" -CA "'pki'/ca.pem" -CAkey "'pki'/ca.key" -CAcreateserial -days 2 -extfile "'pki'/mail.ext" -out "'pki'/mail.crt"'
call putText pki'/srv.ext', 'subjectAltName=DNS:mail.example.test' || '0a'x
do ca over .array~of('sub', 'other')
  call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN='ca' Test CA" -keyout "'pki'/'ca'-ca.key" -out "'pki'/'ca'-ca.pem"'
  call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN=mail.example.test" -keyout "'pki'/'ca'-srv.key" -out "'pki'/'ca'-srv.csr"'
  call sh 'openssl x509 -req -in "'pki'/'ca'-srv.csr" -CA "'pki'/'ca'-ca.pem" -CAkey "'pki'/'ca'-ca.key" -CAcreateserial -days 2 -extfile "'pki'/srv.ext" -out "'pki'/'ca'-srv.crt"'
end
carrierClass = .CmSubmitCarrier

/* ---- SB01: start, and the status line ---- */
c1 = config('s1', 29001)
m1 = carrierClass~mailer(c1)
s1 = .ShCornerman~new(c1, m1, .ShRecordedTransport~new)
h1 = s1~health
ok = m1~mode == 'REMOTE' & m1~carrierName == 'SUBMIT' & h1~pos('carrier=SUBMIT') > 0 & h1~pos('REMOTE signer=cornerman@rasenfalcon.com') > 0
call report 'SB01', ok, m1~mode m1~problem '|' h1~left(300)

/* ---- SB02: config that cannot work ---- */
res = ''
c = config('s2a', 29001); x = c~remove('SUBMITHOST')
res = res || want(carrierClass~mailer(c), 'MAIL_SUBMIT_CONFIG', 'no host')
c = config('s2b', 29001); x = c~remove('SUBMITCA')
res = res || want(carrierClass~mailer(c), 'MAIL_SUBMIT_CONFIG', 'no ca')
c = config('s2c', 0)
res = res || want(carrierClass~mailer(c), 'MAIL_SUBMIT_CONFIG', 'port 0')
c = config('s2d', 70000)
res = res || want(carrierClass~mailer(c), 'MAIL_SUBMIT_CONFIG', 'port 70000')
c = config('s2e', 'smtp')
res = res || want(carrierClass~mailer(c), 'MAIL_SUBMIT_CONFIG', 'port word')
c = config('s2f', 29001); c~SUBMITCA = pki'/nothing.pem'
mF = carrierClass~mailer(c)
res = res || want(mF, 'MAIL_SUBMIT_CA_MISSING', 'ca file')
sF = .ShCornerman~new(c, mF, .ShRecordedTransport~new)
x = sF~signin~request(who)
if sF~health~pos('writable=yes') = 0 then res = res '[the service did not start writable]'
if mF~lastCode \== 'MAIL_UNAVAILABLE' then res = res '[sign-in mail:' mF~lastCode']'
call report 'SB02', res == '', res

/* ---- SB03: one mail, through the stack's client to the stack's server ---- */
port3 = server('OK', 1, 'sub')
c3 = config('s3', port3)
m3 = carrierClass~mailer(c3)
sent3 = m3~send(who, subject, text)
rid3 = m3~lastRequest
draft3 = fileBytes(c3~ROOT'/mail/drafts/'m3~lastId'.1.draft')
parse var draft3 . (crlf) . (crlf) (crlf) message3
call waitFile capture
got3 = fileBytes(capture)
env3 = fileBytes(capture'.env')
src = fileBytes(here'CornermanMailSmtp.cls')
ok = sent3 & m3~statusOf(rid3) == 'ACCEPTED' & m3~lastCode == '250' & got3 == message3 & message3~pos('multipart/signed') > 0 & message3~pos(marker) > 0
ok = ok & env3~pos('FROM <cornerman@rasenfalcon.com>') = 1 & env3~pos('RCPT <'who'>') > 0 & env3~countStr('RCPT') = 1
ok = ok & src~pos('.RxSockStartTlsSmtpRelayTransport~new(') > 0 & src~caselessPos('MAIL FROM:"') = 0
call report 'SB03', ok, sent3 m3~statusOf(rid3) m3~lastCode got3~length message3~length env3~changeStr('0a'x, ' ')

/* ---- SB04: a certificate from another CA ---- */
port4 = server('OK', 1, 'other')
c4 = config('s4', port4)
m4 = carrierClass~mailer(c4)
sent4 = m4~send(who, subject, text)
rid4 = m4~lastRequest
call SysSleep 0.3
log4 = fileBytes(c4~LOGS'/cornerman-mail.log')
ok = m4~statusOf(rid4) == 'QUEUED' & \.File~new(capture)~exists & log4~pos('NEXT_HOP_TLS_FAILED') > 0
/* the same server and CA, another name */
port4b = server('OK', 1, 'sub')
c4b = config('s4b', port4b); c4b~SUBMITHOST = 'other.example.test'
m4b = carrierClass~mailer(c4b)
x = m4b~send(who, subject, text)
call SysSleep 0.3
ok = ok & m4b~statusOf(m4b~lastRequest) == 'QUEUED' & \.File~new(capture)~exists
call report 'SB04', ok, m4~statusOf(rid4) .File~new(capture)~exists m4b~statusOf(m4b~lastRequest) log4~right(200)

/* ---- SB05: no STARTTLS, no mail ---- */
port5 = server('NOTLS', 1, 'sub')
c5 = config('s5', port5)
m5 = carrierClass~mailer(c5)
x = m5~send(who, subject, text)
call SysSleep 0.3
log5 = fileBytes(c5~LOGS'/cornerman-mail.log')
ok = m5~statusOf(m5~lastRequest) == 'QUEUED' & \.File~new(capture)~exists & log5~pos('NEXT_HOP_STARTTLS_REQUIRED') > 0
call report 'SB05', ok, m5~statusOf(m5~lastRequest) log5~right(200)

/* ---- SB06: a final 5xx ---- */
port6 = server('REFUSE', 1, 'sub')
c6 = config('s6', port6)
m6 = carrierClass~mailer(c6)
clk6 = .TestClock~new(5000)
m6~clock = clk6
sent6 = m6~send(who, subject, text)
rid6 = m6~lastRequest
clk6~now = 5000 + 3600
again6 = m6~tick
ok = \sent6 & m6~statusOf(rid6) == 'REFUSED' & m6~lastCode == '550' & again6~items = 0
call report 'SB06', ok, sent6 m6~statusOf(rid6) m6~lastCode again6~items

/* ---- SB07: a 4xx, or no listener, then a tick ---- */
port7 = server('DEFER', 1, 'sub')
c7 = config('s7', port7)
m7 = carrierClass~mailer(c7)
clk7 = .TestClock~new(9000)
m7~clock = clk7
sent7 = m7~send(who, subject, text)
rid7 = m7~lastRequest
res = ''
if m7~statusOf(rid7) \== 'QUEUED' then res = res '[after 451:' m7~statusOf(rid7)']'
clk7~now = 9010
if m7~tick~items \= 0 then res = res '[sent again before mailretry]'
clk7~now = 9031
t1 = m7~tick                                  /* nothing listens now */
if t1[rid7] \== 'RESENT' | m7~statusOf(rid7) \== 'QUEUED' then res = res '[no listener:' m7~statusOf(rid7)']'
port7b = server('OK', 1, 'sub', port7)
clk7~now = 9062
t2 = m7~tick
t3 = m7~tick                                  /* reads the carrier's answer; sends nothing */
call waitFile capture
draft7 = fileBytes(c7~ROOT'/mail/drafts/'m7~lastId'.1.draft')
parse var draft7 . (crlf) . (crlf) (crlf) message7
rec7 = fileBytes(c7~ROOT'/mail/outbox/'rid7'.rec')
if t2[rid7] \== 'RESENT' | t3~items \= 0 | m7~statusOf(rid7) \== 'ACCEPTED' then res = res '[after the server came:' m7~statusOf(rid7)']'
if fileBytes(capture) \== message7 then res = res '[other bytes arrived]'
if rec7~countStr('|MAIL_QUEUED|') \= 4 | rec7~countStr(sha(draft7)) \= 5 then res = res '[record:' rec7~countStr('|MAIL_QUEUED|') rec7~countStr(sha(draft7))']'
call report 'SB07', res == '' & port7b = port7, res port7 port7b

/* ---- SB11: what the carrier logs, for a mail that went and for mails that did not ---- */
log3 = fileBytes(c3~LOGS'/cornerman-mail.log')
ok = log3~pos(rid3) > 0 & log3~pos(m3~lastId) > 0 & log3~pos('submission ACCEPTED 250') > 0
all11 = log3
do cL over .array~of(c4, c4b, c5, c6, c7)
  all11 = all11 || fileBytes(cL~LOGS'/cornerman-mail.log')
end
ok = ok & all11~pos('submission not done:') > 0 & all11~pos('submission REFUSED 550') > 0
ok = ok & all11~pos(who) = 0 & all11~pos('example.test') = 0 & all11~pos(marker) = 0 & all11~pos('sign-in link') = 0
call report 'SB11', ok, all11~right(400)

/* ---- SB08, SB09: the carrier's own checks, with no server ---- */
c8 = config('s8', 29002)
address system 'mkdir -p "'c8~ROOT'/mail/drafts"'
draft8 = 'MAIL FROM:<cornerman@rasenfalcon.com>'crlf'RCPT TO:<'who'>'crlf || crlf'Subject: x'crlf || crlf'body'crlf
call putText c8~ROOT'/mail/drafts/M8.1.draft', draft8
car8 = carrierClass~new(.CmSubmitSettings~new(c8), c8~ROOT'/mail/drafts')
req8 = .directory~new
req8['requestId'] = 'R8'; req8['draftId'] = 'M8'; req8['revision'] = '1'; req8['digest'] = copies('0', 64)
took8 = car8~send('SMTP.SUBMIT', req8)
r8 = car8~poll
if r8 == .nil then r8 = .directory~new~~put('none', 'type')~~put('none', 'code')
ok = took8 & r8['type'] == 'SMTP.REFUSED' & r8['code'] == 'MAIL_DRAFT_MISMATCH' & car8~poll == .nil
call report 'SB08', ok, took8 r8['type'] r8['code']
req9 = req8~copy
req9['requestId'] = 'R9'; req9['digest'] = sha(draft8)
car8~clock = .TestClock~new(.DateTime~new~ticks + 899)
fresh9 = car8~send('SMTP.SUBMIT', req9)             /* in time: it is tried, nothing listens, so not taken */
car8~clock = .TestClock~new(.DateTime~new~ticks + 902)
took9 = car8~send('SMTP.SUBMIT', req9)
r9 = car8~poll
if r9 == .nil then r9 = .directory~new~~put('none', 'type')~~put('none', 'code')
ok = \fresh9 & car8~lastDetail == '' & took9 & r9['type'] == 'SMTP.REFUSED' & r9['code'] == 'MAIL_STALE'
call report 'SB09', ok, fresh9 took9 r9['type'] r9['code']

/* ---- SB10: a listening node ticks its mailer ---- */
c10 = config('s10', 29003)
c10~MAILRETRY = 1
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -keyout "'work'tls.key" -out "'work'tls.crt" -days 2 -subj /CN=localhost'
address system 'chmod 600 "'work'tls.key"'
c10~LISTENPORT = 0; c10~TLSCERT = work'tls.crt'; c10~TLSKEY = work'tls.key'; c10~LISTENWORKERS = 2; c10~LISTENHOLD = 2
m10 = carrierClass~mailer(c10)
s10 = .ShCornerman~new(c10, m10, .ShRecordedTransport~new)
x = s10~signin~request(who)
rid10 = m10~lastRequest
before10 = m10~statusOf(rid10)
li = .CmListener~new(c10)
started = li~start(s10)
port10 = server('OK', 1, 'sub', 29003)
do i = 1 to 200 while m10~statusOf(rid10) == 'QUEUED'
  n = li~pump(.05)
end
x = li~stop
call waitFile capture
ok = started & before10 == 'QUEUED' & m10~statusOf(rid10) == 'ACCEPTED' & fileBytes(capture)~pos('signin/confirm?t=') > 0
call report 'SB10', ok, started li~problem before10 m10~statusOf(rid10) port10

/* ---- SB12, OB04: selftest ---- */
res = ''
c12 = config('s12', 29004)
c12~LISTENPORT = 0; c12~TLSCERT = work'tls.crt'; c12~TLSKEY = work'tls.key'
out = selfLines(c12)
if out~pos('selftest PASS mail') = 0 then res = res '[all there:' out~right(160)']'
do miss over .array~of('SUBMITHOST', 'SUBMITCA')
  cM = c12~copy; x = cM~remove(miss)
  if selfLines(cM)~pos('selftest FAIL mail') = 0 then res = res '[no' miss']'
end
cM = c12~copy; cM~SUBMITCA = pki'/nothing.pem'
if selfLines(cM)~pos('selftest FAIL mail') = 0 then res = res '[no ca file]'
do miss over .array~of('mail.key', 'mail.crt')
  cM = config('s12'miss, 29004)
  call SysFileDelete cM~SECRETS'/'miss
  if selfLines(cM)~pos('selftest FAIL mail') = 0 then res = res '[no' miss']'
end
srcT = fileBytes(here'CornermanSelfTest.cls')
if srcT~pos('CornermanMailSmtp') > 0 | srcT~caselessPos('socket') > 0 & srcT~pos('.Socket') > 0 then res = res '[the selftest reaches the SMTP client]'
call report 'SB12', res == '', res
cO = config('s12o', 29004); cO~MAIL = 'OUTBOX'
outO = selfLines(cO)
call report 'OB04', outO~pos('selftest NOTE mail OUTBOX test mailer: mail is not sent') > 0, outO~right(200)

/* ---- SB13: the mailcheck command, as a process ---- */
port13 = server('OK', 1, 'sub')
c13 = config('s13', port13)
call writeConf work'c13.conf', c13
a = command(work'c13.conf')
cW = c13~copy; cW~SUBMITCA = pki'/other-ca.pem'
port13b = server('OK', 1, 'sub')
cW~SUBMITPORT = port13b
call writeConf work'c13w.conf', cW
b = command(work'c13w.conf')
cN = c13~copy; cN~SUBMITPORT = 29005
call writeConf work'c13n.conf', cN
n = command(work'c13n.conf')
ok = a[1] = 0 & a[2]~pos('mailcheck PASS TLSv1.') > 0 & b[1] = 1 & b[2]~pos('mailcheck FAIL NEXT_HOP_TLS_FAILED') > 0 & n[1] = 1 & n[2]~pos('mailcheck FAIL NEXT_HOP_CONNECT_FAILED') > 0
parse var src '::class CmMailCheck' checkSrc '::requires' .
ok = ok & \.File~new(capture)~exists & checkSrc~pos('::method run class') > 0 & checkSrc~pos('"DATA') = 0 & checkSrc~pos('RCPT TO') = 0 & checkSrc~pos('MAIL FROM') = 0
call report 'SB13', ok, a[1] a[2] '|' b[1] b[2] '|' n[1] n[2]

/* ---- SB14: the manifest ---- */
man = fileBytes(here'tools/mi/MANIFEST.txt')
ok = .true
do w over .array~of('config mail=SUBMIT', 'config submithost=', 'config submitport=587', 'config submitca=', 'config smtpbridge=', 'outbound tcp 587', 'secret mail-ca.pem')
  if man~pos(w) = 0 then do; ok = .false; say '  missing in the manifest:' w; end
end
call report 'SB14', ok & man~pos('outbound mail: not in this version') = 0

/* ---- OB01-OB03: the test mailer ---- */
cB = config('ob', 29006); cB~MAIL = 'OUTBOX'
mB = .CmTestMailer~start(cB)
sentB = mB~send(who, subject, text)
fB = mB~lastFile
gotB = fileBytes(fB)
dirB = cB~ROOT'/testmail'
ok = sentB & fB~pos(dirB'/') = 1 & fB~right(4) == '.txt' & .CmFs~modeOf(fB) == '600' & .CmFs~modeOf(dirB) == '700'
ok = ok & gotB == 'To: 'who || '0a'x || 'Subject: 'subject || '0a'x || '0a'x || text || '0a'x
ok = ok & fileBytes(here'CornermanMailSubmit.cls')~pos('Socket') = 0
call report 'OB01', ok, sentB fB .CmFs~modeOf(fB) .CmFs~modeOf(dirB)
sB = .ShCornerman~new(cB, mB, .ShRecordedTransport~new)
logB = fileBytes(cB~LOGS'/cornerman-mail.log')
ok = logB~pos('WARNING OUTBOX test mailer: mail is written to files under testmail and is not sent') > 0 & sB~health~pos('mail=OUTBOX') > 0 & logB~pos(marker) = 0 & logB~pos(who) = 0
call report 'OB02', ok, logB~right(200) '|' sB~health~right(120)
first = filespec('name', fB)
do i = 1 to 24
  x = mB~send(who, subject, 'n' i)
end
names = .File~new(dirB)~list
lastB = fileBytes(mB~lastFile)
ok = names~items = 20 & \.File~new(fB)~exists & lastB~pos('n 24') > 0
call report 'OB03', ok, names~items .File~new(fB)~exists

/* stop the fixture servers this test started and that still wait for a session */
do p over serverPids~makeArray(' ')
  if datatype(p, 'W') then address system 'kill' p '2>/dev/null'
end
say 'VERSIONS' .ShCornerman~module_version .CmSubmitCarrier~module_version .CmSubmitCarrier~module_lastChanged .CmMailCheck~module_version .CmMailCheck~module_lastChanged .CmTestMailer~module_version .CmTestMailer~module_lastChanged .CmMailRemote~module_version .CmSelfTest~module_version .CmListener~module_version      /* PV07 reads this (run_tests.sh) */
return 0

/* ------------------------------------------------------------------ */
want: procedure
  use arg m, code, label
  if m~mode == 'UNAVAILABLE' & m~problem~word(1) == code then return ''
  return ' ['label':' m~mode m~problem']'

server: procedure expose work here pki stackBridge capture serverN serverPids
  /* starts the fixture; answers its port.  capture names the file a received mail goes to. */
  use arg mode, sessions, ca, fixedPort = 0
  do try = 1 to 4
    serverN = serverN + 1
    ready = work'srv'serverN'.ready'
    capture = work'srv'serverN'.capture'
    port = fixedPort
    if port = 0 then port = random(20000, 28999)
    address system 'rexx "'here'tests/mailsubmit_fixture.rex" "'ready'" "'pki'/'ca'-srv.crt" "'pki'/'ca'-srv.key" "'stackBridge'" 'port '"'capture'"' sessions mode '> "'work'srv'serverN'.log" 2>&1 & echo $! > "'work'srv'serverN'.pid"'
    do i = 1 to 150 while \.File~new(ready)~exists
      call SysSleep 0.1
    end
    serverPids = serverPids linein(work'srv'serverN'.pid')
    if .File~new(ready)~exists then return port
  end
  return 0

waitFile: procedure
  use arg file
  do i = 1 to 50 while \.File~new(file)~exists
    call SysSleep 0.1
  end
  call SysSleep 0.1
  return

selfLines: procedure
  use arg c
  t = .CmSelfTest~new(c, .ShCornerman~VERSION, .false)
  x = t~run
  return t~out~makeString('L', '0a'x)

command:
  /* mailcheck as a process of its own: (exit code, output) */
  use arg cf
  co = .array~new
  address system 'rexx' here || 'cornerman.rex mailcheck --config' cf with output using (co) error using (co)
  crc = rc
  return .array~of(crc, co~makeString('L', ' '))

writeConf: procedure
  use arg file, c
  call SysFileDelete file
  do k over c~allIndexes~sort
    call lineout file, k~lower || '=' || c[k]
  end
  call lineout file
  return

sha: procedure
  use arg bytes
  h = .SHA256~new
  h~update(bytes)
  sum = h~digest
  if sum~length = 32 then sum = sum~c2x
  return sum~lower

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

config: procedure expose work holdDir here bridge pki stackBridge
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
  c~MAIL = 'SUBMIT'
  c~SUBMITHOST = 'mail.example.test'
  c~SUBMITADDRESS = '127.0.0.1'
  c~SUBMITPORT = port
  c~SUBMITCA = pki'/sub-ca.pem'
  c~SUBMITTIMEOUT = 5
  c~SMTPBRIDGE = stackBridge
  c~MAILWAIT = 0
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main=newyork1' || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  x = .CmTestZones~write(c~SECRETS, 'newyork1', 'US', .array~new)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  do f over .array~of('mail.key', 'mail.crt')
    address system 'cp "'pki'/'f'" "'c~SECRETS'/'f'"'
  end
  address system 'chmod 600 "'c~SECRETS'/mail.key"'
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

::class TestClock
::attribute now
::method init
  expose now
  use strict arg now

::requires "CornermanService.cls"
::requires "CornermanMailSubmit.cls"
::requires "CornermanMailSmtp.cls"
::requires "CornermanListener.cls"
::requires "CornermanSelfTest.cls"
::requires "TestZones.cls"
::requires "crypto.cls"
