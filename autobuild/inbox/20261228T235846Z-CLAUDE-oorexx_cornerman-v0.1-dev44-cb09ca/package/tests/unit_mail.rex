/* unit_mail.rex -- dev14, sign-in mail through the SMTP Secure Stack in the
 * same process, against the sealed expectations ML01-ML10 in
 * tests/mail/expected.txt (REQ-00008883). ML11 is run_tests.sh's own.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-09.
 * Usage: rexx tests/with_crypto.rex tests/unit_mail.rex WORKDIR HOLDPKG BRIDGE
 * The estate pieces the MI will wire (LDAP principal, EMAIL_SEND authority,
 * egress policy, route attestation, MX DNS) are fixtures here, as in the
 * stack's own tests/test_secured_submission.rex. Every key, certificate and
 * CA is made in scratch by openssl for this run only.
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
keys = .array~new          /* (file, text, sha, mode) for ML03 */

/* ---- scratch CA, mail certificate, DKIM key, MX certificate ---- */
pki = work'pki'
address system 'mkdir -p "'pki'"'
call sh 'openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj "/CN=Cornerman Mail Test CA" -keyout "'pki'/ca.key" -out "'pki'/ca.pem"'
call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN=Cornerman/emailAddress=cornerman@rasenfalcon.com" -keyout "'pki'/mail.key" -out "'pki'/mail.csr"'
call lineout pki'/mail.ext', 'subjectAltName=email:cornerman@rasenfalcon.com'
call lineout pki'/mail.ext', 'extendedKeyUsage=emailProtection'
call lineout pki'/mail.ext'
call sh 'openssl x509 -req -in "'pki'/mail.csr" -CA "'pki'/ca.pem" -CAkey "'pki'/ca.key" -CAcreateserial -days 2 -extfile "'pki'/mail.ext" -out "'pki'/mail.crt"'
call sh 'openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "'pki'/dkim.key"'
call sh 'openssl req -newkey rsa:2048 -nodes -subj "/CN=mx.example.test" -keyout "'pki'/mx.key" -out "'pki'/mx.csr"'
call lineout pki'/mx.ext', 'subjectAltName=DNS:mx.example.test'
call lineout pki'/mx.ext', 'extendedKeyUsage=serverAuth'
call lineout pki'/mx.ext'
call sh 'openssl x509 -req -in "'pki'/mx.csr" -CA "'pki'/ca.pem" -CAkey "'pki'/ca.key" -CAcreateserial -days 2 -extfile "'pki'/mx.ext" -out "'pki'/mx.crt"'

/* ---- ML09 (first half): no MAIL=SMTP, the recorded mailer ---- */
c0 = config('m0', 'newyork1', 'US', .false)
s0 = .ShCornerman~new(c0, .ShRecordedMailer~new, .ShRecordedTransport~new)
x = s0~signin~request('someone@example.test')
recOk = s0~signin~lastCode = 'SENT' & s0~health~pos('mail=RECORDED') > 0

/* ---- ML03: a missing key or a readable one stops mail ---- */
res3 = ''
c3 = config('m3', 'newyork1', 'US', .true)
call SysFileDelete c3~SECRETS'/mail.key'
do i = keys~items to 1 by -1
  if keys[i][1] == c3~SECRETS'/mail.key' then keys~delete(i)
end
m3 = .CmMail~start(c3, estate(c3, 'US'))
s3 = .ShCornerman~new(c3, m3, .ShRecordedTransport~new)
x = s3~signin~request('someone@example.test')
if m3~mode \== 'UNAVAILABLE' | m3~problem~word(1) \== 'MAIL_KEY_MISSING' | s3~signin~lastCode \== 'MAIL_UNAVAILABLE' then res3 = res3 '[missing key:' m3~mode m3~problem s3~signin~lastCode']'
c3b = config('m3b', 'newyork1', 'US', .true)
call SysFileDelete c3b~SECRETS'/mail.crt'
m3b = .CmMail~start(c3b, estate(c3b, 'US'))
if m3b~problem~word(1) \== 'MAIL_CERT_MISSING' then res3 = res3 '[missing cert:' m3b~problem']'
do f over .array~of('mail.key', 'dkim.key')
  c3c = config('m3c' || f~left(4), 'newyork1', 'US', .true)
  address system 'chmod 640 "'c3c~SECRETS'/'f'"'
  do k over keys
    if k[1] == c3c~SECRETS'/'f then k[4] = '640'
  end
  m = .CmMail~start(c3c, estate(c3c, 'US'))
  if m~problem~word(1) \== 'MAIL_KEY_MODE' then res3 = res3 '['f 'mode:' m~problem']'
end

/* ---- the US node with mail started ---- */
c1 = config('m1', 'newyork1', 'US', .true)
e1 = estate(c1, 'US')
m1 = .CmMail~start(c1, e1)
s1 = .ShCornerman~new(c1, m1, .ShRecordedTransport~new)
x = s1~signin~request('someone@example.test')
id1 = m1~lastId
spool1 = m1~lastSpool
msg1 = m1~drafts~loadFor('CORNERMAN', id1, '1')~value
raw1 = msg1~content

/* ML01: the message */
hdr = raw1~left(raw1~pos(crlf || crlf))
ok = m1~mode = 'SMTP' & s1~signin~lastCode = 'SENT'
ok = ok & hdr~pos('From: cornerman@rasenfalcon.com' || crlf) = 1 & hdr~pos(crlf || 'To: someone@example.test' || crlf) > 0
ok = ok & hdr~pos(crlf || 'Subject: Your Cornerman sign-in link' || crlf) > 0 & hdr~pos(crlf || 'Date: ') > 0
ok = ok & hdr~pos(crlf || 'Message-ID: <' || id1 || '@rasenfalcon.com>' || crlf) > 0
ok = ok & msg1~envelope~mailFrom~pos('cornerman@rasenfalcon.com') > 0 & msg1~envelope~recipients~items = 1
ok = ok & raw1~pos('Content-Type: text/plain; charset=utf-8') > 0 & countOf(raw1, 'https://') = 1 & raw1~pos('https://cornerman.rasenfalcon.com/signin/confirm?t=') > 0
call report 'ML01', ok, m1~mode m1~problem s1~signin~lastCode hdr~left(300)

/* ML02: the signature */
verifier = .OpenSslSmimeMessageSignatureVerifier~new(c1~SECRETS'/mail-ca.pem', , , smtpBridge'/openssl_smime.bridge.json')
v = verifier~inspect(msg1, 'cornerman@rasenfalcon.com')~value
p = raw1~pos('signin/confirm?t=') + 17
swap = 'x'
if raw1~substr(p, 1) == 'x' then swap = 'y'
bad = raw1~left(p - 1) || swap || raw1~substr(p + 1)
vb = verifier~inspect(.SmtpMessage~new(msg1~envelope, bad), 'cornerman@rasenfalcon.com')~value
ok = v~verified & v~signerIdentity = 'cornerman@rasenfalcon.com' & raw1~pos('multipart/signed') > 0 & raw1~pos('application/pkcs7-signature') > 0 & \vb~verified
call report 'ML02', ok, v~verified v~signerIdentity vb~verified

/* ML04: the draft provider and its classification */
ref = m1~drafts~zoneReferenceFor('CORNERMAN', id1, '1')
pol = .nil
if ref \== .nil then pol = m1~drafts~zoneBook~policy(ref)
ok = ref \== .nil & m1~drafts~zoneReferenceFor('SOMEONE', id1, '1') == .nil & m1~drafts~zoneReferenceFor('CORNERMAN', id1, '2') == .nil
ok = ok & pol \== .nil
if pol \== .nil then ok = ok & pol~global
m1~drafts~replace(id1, .SmtpMessage~new(msg1~envelope, raw1 || 'tampered'))
sentAgain = m1~submit(id1)
ok = ok & \sentAgain & m1~lastCode = 'SMTP_ZONE_DIGEST_MISMATCH'
m1~drafts~replace(id1, msg1)
call report 'ML04', ok, (ref \== .nil) (pol \== .nil) sentAgain m1~lastCode

/* ML06: spooled before SENT; EMAIL_SEND and policy refusals */
okSpool = spool1 <> '' & m1~relay~dispatcher \== .nil
e1~permission~allowed = .false
x = s1~signin~request('someone@example.test')
c6a = s1~signin~lastCode
k6a = m1~lastCode
e1~permission~allowed = .true
e1~inspector~action = 'defer'
x = s1~signin~request('someone@example.test')
c6b = s1~signin~lastCode
k6b = m1~lastCode
e1~inspector~action = 'allow'
ok = okSpool & c6a = 'MAIL_NOT_SENT' & k6a = 'EMAIL_SEND_NOT_AUTHORIZED' & c6b = 'MAIL_NOT_SENT' & k6b = 'POLICY_NOT_APPROVED'
log1 = fileText(c1~LOGS'/cornerman-mail.log')
ok = ok & log1~pos('mail:' id1 'spooled' spool1) > 0 & log1~pos('refused EMAIL_SEND_NOT_AUTHORIZED') > 0 & log1~pos('refused POLICY_NOT_APPROVED') > 0
call report 'ML06', ok, spool1 c6a k6a c6b k6b

/* ML07: the owning worker's tick delivers to the pinned MX over STARTTLS */
/* dev19: ports below the kernel's ephemeral range (32768-60999 here), so an
   outbound connection or TIME_WAIT cannot hold the port; a failed bind is
   retried on a new port, and the fixture is always killed after ML07 so a
   session that never arrives cannot leave it listening. */
c7 = config('m7', 'newyork1', 'US', .true)
e7 = estate(c7, 'US')
ready = work'mx.ready'
capture = work'mx.capture'
mxPid = work'mx.pid'
do try = 1 to 3 until .File~new(ready)~exists
  port = random(20000, 29999)
  address system 'rexx "'here'tests/mail_mx_fixture.rex" "'ready'" "'pki'/mx.crt" "'pki'/mx.key" "'smtpBridge'" 'port '"'capture'" 1 > "'work'mx.log" 2>&1 & echo $! > "'mxPid'"'
  do i = 1 to 150 while \.File~new(ready)~exists
    call SysSleep 0.1
  end
end
e7~mxPort = port
m7 = .CmMail~start(c7, e7)
s7 = .ShCornerman~new(c7, m7, .ShRecordedTransport~new)
x = s7~signin~request('someone@example.test')
draft7 = m7~drafts~loadFor('CORNERMAN', m7~lastId, '1')~value~content
out7 = m7~tick
code7 = ''
do k over out7~allIndexes
  code7 = out7[k]
end
call SysSleep 0.5
got = fileText(capture)
dk = got~pos('DKIM-Signature:')
ok = .File~new(ready)~exists & code7 = 'DELIVERED' & e7~connector~calls = 1 & e7~connector~lastAddress = '127.0.0.1' & e7~connector~lastHost = 'mx.example.test'
ok = ok & dk = 1 & got~pos(draft7) > 0 & got~length - draft7~length < 2000
if got <> '' then ok = ok & verifier~inspect(.SmtpMessage~new(msg1~envelope, got), 'cornerman@rasenfalcon.com')~value~verified
/* the route revoked: HELD, nothing connects */
e7~routes~routeCurrent = .false
x = s7~signin~request('someone@example.test')
out7b = m7~tick
code7b = ''
do k over out7b~allIndexes
  code7b = out7b[k]
end
e7~routes~routeCurrent = .true
ok = ok & code7b = 'HELD' & e7~connector~calls = 1
address system 'kill $(cat "'mxPid'") 2>/dev/null'
call report 'ML07', ok, code7 e7~connector~calls e7~connector~lastAddress e7~connector~lastHost dk got~length draft7~length code7b m7~mode m7~problem fileText(work'mx.log')~left(300)

/* ML05: the MAIL_SEND binding revoked */
x = m1~stopSending
x = s1~signin~request('someone@example.test')
ok = m1~lastCode = 'METHOD_DENIED' & s1~signin~lastCode = 'MAIL_NOT_SENT'
call report 'ML05', ok, m1~lastCode s1~signin~lastCode

/* ML08: a UKEU node and a US node */
c8 = config('m8', 'london1', 'UKEU', .true)
m8 = .CmMail~start(c8, estate(c8, 'UKEU'))
s8 = .ShCornerman~new(c8, m8, .ShRecordedTransport~new)
x = s8~signin~request('someone@example.test')
raw8 = ''
if m8~lastId <> '' then raw8 = m8~drafts~loadFor('CORNERMAN', m8~lastId, '1')~value~content
ok = s8~signin~lastCode = 'SENT' & raw8~pos('From: cornerman@rasenfalcon.com') = 1 & raw8~pos('https://cornerman-sovereign.rasenfalcon.com/signin/confirm?t=') > 0
ok = ok & raw1~pos('https://cornerman.rasenfalcon.com/signin/confirm?t=') > 0
call report 'ML08', ok, m8~mode m8~problem s8~signin~lastCode

/* ML09: health */
h1 = s1~health
ok = recOk & h1~pos('mail=SMTP signer=cornerman@rasenfalcon.com') > 0 & s3~health~pos('mail=UNAVAILABLE') > 0
call report 'ML09', ok, recOk h1~right(80)

/* ML10: the log */
log1 = fileText(c1~LOGS'/cornerman-mail.log')
need = .array~of('mail: started SMTP sender cornerman@rasenfalcon.com zone US', 'mail:' id1 'submitted', 'mail:' id1 'spooled', 'refused EMAIL_SEND_NOT_AUTHORIZED', 'refused METHOD_DENIED')
missing = ''
do w over need
  if log1~pos(w) = 0 then missing = missing '['w']'
end
log7 = fileText(c7~LOGS'/cornerman-mail.log')
if log7~pos('dispatched DELIVERED') = 0 then missing = missing '[dispatched DELIVERED]'
log3 = fileText(c3~LOGS'/cornerman-mail.log')
if log3~pos('mail: not started: MAIL_KEY_MISSING') = 0 then missing = missing '[not started]'
leaks = ''
do w over .array~of('someone@example.test', 'signin/confirm', '?t=')
  if log1~pos(w) > 0 | log7~pos(w) > 0 then leaks = leaks '['w']'
end
call report 'ML10', missing = '' & leaks = '', 'missing' missing 'leaks' leaks

/* ML03 (rest): no key text anywhere Cornerman wrote; key files unchanged */
leak3 = ''
call SysFileTree work'*', 'a.', 'FOS'
do i = 1 to a.0
  n = filespec('name', a.i)
  if wordpos(n, 'mail.key dkim.key ca.key mx.key') > 0 then iterate
  if a.i~pos(pki) = 1 then iterate
  b = fileText(a.i)
  do k over keys
    if b~pos(k[2]) > 0 then leak3 = leak3 '['a.i']'
  end
end
changed = ''
do k over keys
  if fileSha(k[1]) \== k[3] | modeOf(k[1]) \== k[4] then changed = changed '['k[1]']'
end
call report 'ML03', res3 = '' & leak3 = '' & changed = '', res3 'leaks' leak3 'changed' changed

exit 0

/* ---- helpers ---- */
config: procedure expose work holdDir here bridge pki keys later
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
  c~MAILPUBLICCA = pki'/ca.pem'
  address system "mkdir -p '"c~POLICIES"' '"c~LOGS"'"
  call putText c~ROLEFILE, 'role=MAIN epoch=1 main='nodeName || '0a'x
  .ShCornerman~provisionSecrets(c~SECRETS)
  do k over .array~of('statement', 'transfer', 'oauth')
    x = .ShKeyVault~writeMasterFile(c~SECRETS'/'k'.key')
  end
  ctry = 'US'
  if zoneName = 'UKEU' then ctry = 'GB'
  extra = .array~of('ENDPOINT DNS:resolver-'nodeName ctry later 'scratch resolver', 'ENDPOINT RECIPIENT:mx-example ANY' later 'scratch MX')
  x = .CmTestZones~write(c~SECRETS, nodeName, zoneName, extra)
  address system 'chmod 600 "'c~SECRETS'/zone.key"'
  if withMail then do
    do f over .array~of('mail.key', 'mail.crt', 'dkim.key')
      address system 'cp "'pki'/'f'" "'c~SECRETS'/'f'"'
    end
    address system 'cp "'pki'/ca.pem" "'c~SECRETS'/mail-ca.pem"'
    address system 'chmod 600 "'c~SECRETS'/mail.key" "'c~SECRETS'/dkim.key"'
    do f over .array~of('mail.key', 'dkim.key')
      keys~append(.array~of(c~SECRETS'/'f, fileText(c~SECRETS'/'f)~strip, fileSha(c~SECRETS'/'f), '600'))
    end
  end
  return c

estate: procedure expose work
  /* the MI's estate pieces, as fixtures (the stack's own test does the same) */
  use arg c, zoneName
  e = .directory~new
  directory = .IdentityDirectory~new('SMTP')
  x = directory~createPrincipal('CORNERMAN', 'uid=CORNERMAN,dc=test', 'SERVICE')
  x = directory~createCredential('CORNERMAN:bind', 'cn=bind,uid=CORNERMAN,dc=test', 'CORNERMAN', 'LDAP_SIMPLE_BIND_SECRET', 'secret://CORNERMAN', .nil, .nil, 'ACTIVE')
  x = directory~createGroup('senders', 'cn=senders,dc=test')
  x = directory~addGroupMember('senders', 'CORNERMAN')
  provider = .TestSecretProvider~new
  provider~put('secret://CORNERMAN', 'fixture-cornerman')
  broker = .SecretBroker~new(provider)
  bindVerifier = .SecretBrokerSimpleBindAuthenticator~new(directory, broker)
  e~roleSource = .RFDirectoryRoles~new(directory, 'SMTP:MAIL')~bindRole('MAIL_SEND', 'senders')
  e~auth = .RFAuthentication~new(bindVerifier, e~roleSource, 'SMTP:MAIL')
  e~credential = e~auth~login('uid=CORNERMAN,dc=test', 'fixture-cornerman')
  e~ring = .CryptoMacKeyRing~new
  e~ring~addKey('attribution', .ShKeyVault~randomHex(16))
  proofRing = .CryptoMacKeyRing~new
  proofRing~addKey('access', .ShKeyVault~randomHex(16))
  e~accessAuthority = .AccessControlAuthority~new(.AccessPermissionsSigner~new(proofRing, 'access'), .AuthenticationVerifier~new(e~ring))
  e['PERMISSIONAUTHORITY'] = .PermissionAuthority~new
  e~sealer = .AlchemyMacSealer~new(e~ring)
  e~capAuthority = .AlchemyCapabilityAuthority~new(e~ring)
  e~resolverFactory = .MlResolverFactory~new
  e~permission = .MlEmailSend~new
  e~inspector = .MlPolicy~new
  e~routes = .MlRoutes~new(c~NODE, zoneName)
  e~dns = .MlDns~new
  e~connector = .MlConnector~new
  e~mxPort = 25
  return e

sh: procedure
  use arg cmd
  address system cmd '>/dev/null 2>&1'
  return rc

countOf: procedure
  use arg text, needle
  n = 0
  p = text~pos(needle)
  do while p > 0
    n = n + 1
    p = text~pos(needle, p + 1)
  end
  return n

fileText: procedure
  use arg f
  if \.File~new(f)~exists then return ''
  if .File~new(f)~length = 0 then return ''
  s = .stream~new(f)
  s~open('read binary')
  b = s~charIn(1, s~chars)
  s~close
  if b == .nil then return ''
  return b

putText: procedure
  use arg f, text
  call SysFileDelete f
  s = .stream~new(f)
  s~open('write replace')
  s~charOut(text)
  s~close
  return

fileSha: procedure
  use arg f
  return .SHA256~new(fileText(f))~digest~lower

modeOf: procedure
  use arg f
  out = .array~new
  address system 'stat -c %a "'f'"' with output using (out) error using (.array~new)
  if out~items = 0 then return ''
  return out[1]~strip

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

/* ---- fixtures for the estate pieces ---- */
::class MlEmailSend subclass SmtpAccessAuthority
::attribute allowed
::method init
  expose allowed
  allowed = .true
::method authorize
  expose allowed
  use strict arg session, action, resource, message = .nil
  if allowed & action = 'EMAIL_SEND' & session~principalId = 'CORNERMAN' then return .SmtpResult~success
  return .SmtpResult~failure('DENIED')

::class MlPolicy subclass SmtpPolicyInspector
::attribute action
::method init
  expose action
  action = 'allow'
::method inspect
  expose action
  use strict arg direction, session, message, context = .nil
  return .SmtpInspection~new(direction, action)

::class MlRoutes
/* the deployment's route attestation: resolver and MX paths through this
   node's registered footprint and route */
::attribute routeCurrent
::method init
  expose node routeCurrent dnsId
  use strict arg nodeName, zoneName
  node = nodeName
  dnsId = 'DNS:resolver-'nodeName
  routeCurrent = .true
::method path
  expose node
  use strict arg destination
  fwd = .array~of('NODE:'node, 'PROVIDER:'node'-host', 'WORKSPACE:'node'-state', 'ROUTE:https-'node, destination)
  rev = .array~new
  do i = fwd~items to 1 by -1
    rev~append(fwd[i])
  end
  return .array~of(fwd, rev)
::method base
  use strict arg ref, destination
  e = .directory~new
  e['VERIFIED'] = .true
  e['OBJECT_ID'] = ref~objectId
  e['DIGEST'] = ref~digest
  e['REVISION'] = '1'
  p = self~path(destination)
  e['FORWARD'] = p[1]
  e['REVERSE'] = p[2]
  return e
::method dnsEvidence
  expose dnsId
  use strict arg ref, recipient
  e = self~base(ref, dnsId)
  e['RECIPIENT'] = recipient
  return e
::method mxEvidence
  use strict arg ref, host, port, recipients
  e = self~base(ref, 'RECIPIENT:mx-example')
  e['HOST'] = host
  e['PORT'] = port
  e['RECIPIENTS'] = recipients
  e['ADDRESS'] = '127.0.0.1'
  return e
::method current
  expose routeCurrent
  use strict arg evidence
  return routeCurrent

::class MlDns
::method lookup
  use strict arg domain
  return .SmtpResult~success(.array~of(.MlMx~new('mx.example.test', 10)))
::method close
  return

::class MlMx
::attribute host get
::attribute preference get
::method init
  expose host preference
  use strict arg host, preference

::class MlConnector subclass SmtpSocketConnector
/* records each connection, then dials it with the stack's RxSock connector */
::attribute calls get
::attribute lastAddress get
::attribute lastHost get
::method init
  expose calls lastAddress lastHost inner
  calls = 0
  lastAddress = ''
  lastHost = ''
  inner = .SmtpRxSockConnector~new
::method connect
  expose calls lastAddress lastHost inner
  use strict arg hop
  calls = calls + 1
  lastAddress = hop~connectAddress
  lastHost = hop~host
  return inner~connect(hop)

::class MlResolverFactory
::method forPrincipal
  use strict arg p, d
  now = .DateTime~new
  snapshot = .SecuritySnapshot~new('SNAP', p, now)~seal
  framework = .SecurityPolicyFramework~new('SECURITY', '1', now - .TimeSpan~new(0, 0, 0, 0, 2), .nil, 'SERVICE', 'SERVICE')~seal
  return .MlResolver~new(p, snapshot, framework)

::class MlResolver
::method init
  expose p snapshot framework
  use strict arg p, snapshot, framework
::method assessmentFor
  expose p snapshot framework
  use strict arg principal, obj, methodName, args, info
  if p <> principal then return .SecurityResult~failure('SUBJECT_MISMATCH')
  action = .SecurityActionSurface~new('INVOKE', p, 'METHOD_INVOCATION', .DateTime~new, 'NORMAL', methodName)
  action~putAttribute('OBJECT_ID', obj~alchemyObjectId)
  action~putAttribute('METHOD', methodName)
  return .SecurityEffectEngine~new~evaluate(action~seal, snapshot, framework)

::requires "CornermanService.cls"
::requires "CornermanMail.cls"
::requires "TestZones.cls"
::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "LdapSecretBrokerAdapter.cls"
