/* unit_keys.rex -- dev15, the key check (CornermanKeys.cls, keys scan and
 * keys check in cornerman.rex, tools/cornerman_keys_node.rex) against the
 * sealed expectations KY01-KY15 in tests/keys/expected.txt (REQ-00008899).
 * KY16's last clause is run_tests.sh's own.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-09.
 * Usage: rexx tests/with_crypto.rex tests/unit_keys.rex WORKDIR HOLDPKG BRIDGE
 * Every key and certificate is made here by openssl, in scratch, for this run
 * only. The tool runs as an operator runs it, as its own process.
 * Prints one line per expectation id: "<id> PASS" or "<id> FAIL <detail>". */
parse arg work holdDir bridge
parse source . . me
sep = '/'
here = filespec('location', me)'..' || sep
here = qualify(here)
if right(here, 1) \= sep then here = here || sep
if right(work, 1) \= sep then work = work || sep
numeric digits 20
repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
if repo = '' then repo = here'..'sep'..'
outs = .array~new               /* every run's output, for KY11 */
rexxBin = firstLine('command -v rexx')
addr = 'cornerman@rasenfalcon.com'

/* ---- scratch PKI ---- */
pki = work'pki'
call sh 'mkdir -p "'pki'"'
call sh 'cd "'pki'" && openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=Cornerman Keys Test CA" -keyout ca.key -out ca.pem'
call sh 'cd "'pki'" && openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=Another CA" -keyout ca2.key -out ca2.pem'
call putLines pki'/smime.ext', .array~of('basicConstraints=CA:FALSE', 'keyUsage=digitalSignature,nonRepudiation,keyEncipherment', 'extendedKeyUsage=emailProtection', 'subjectAltName=email:'addr)
call putLines pki'/other.ext', .array~of('basicConstraints=CA:FALSE', 'keyUsage=digitalSignature', 'extendedKeyUsage=emailProtection', 'subjectAltName=email:someone@example.test')
call putLines pki'/tls.ext', .array~of('basicConstraints=CA:FALSE', 'keyUsage=digitalSignature,keyEncipherment', 'extendedKeyUsage=serverAuth', 'subjectAltName=DNS:london1.rasenfalcon.com,DNS:cornerman-sovereign.rasenfalcon.com')
call putLines pki'/wild.ext', .array~of('basicConstraints=CA:FALSE', 'extendedKeyUsage=serverAuth', 'subjectAltName=DNS:*.example.test')
call issue 'mail', '/CN=Cornerman', 'smime.ext', 400
call sh 'cd "'pki'" && openssl x509 -req -in mail.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 10 -extfile smime.ext -out mail10.crt'
call issue 'other', '/CN=Someone', 'other.ext', 400
call issue 'tls', '/CN=london1.rasenfalcon.com', 'tls.ext', 90
call issue 'wild', '/CN=*.example.test', 'wild.ext', 90
/* an expired S/MIME certificate for the address (openssl ca takes dates) */
call sh 'cd "'pki'" && mkdir -p db && touch db/index.txt && echo 01 > db/serial'
call putLines pki'/ca.cnf', .array~of('[ca]', 'default_ca=x', '[x]', 'dir=.', 'database=db/index.txt', 'serial=db/serial', 'new_certs_dir=db', 'default_md=sha256', 'policy=p', 'copy_extensions=none', 'x509_extensions=e', '[p]', 'commonName=supplied', '[e]', 'basicConstraints=CA:FALSE', 'extendedKeyUsage=emailProtection', 'subjectAltName=email:'addr)
call sh 'cd "'pki'" && openssl req -newkey rsa:2048 -nodes -subj "/CN=Old" -keyout old.key -out old.csr'
call sh 'cd "'pki'" && openssl ca -batch -config ca.cnf -cert ca.pem -keyfile ca.key -in old.csr -out old.crt -startdate 20200101000000Z -enddate 20200102000000Z -notext'
call sh 'cd "'pki'" && openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out dkim.key'
call sh 'cd "'pki'" && openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:1024 -out weak.key'
call sh 'cd "'pki'" && openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out ec.key'
call sh 'cd "'pki'" && openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -aes256 -pass pass:scratch -out enc.key'
call sh 'cd "'pki'" && openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out loose.key'
call sh 'cd "'pki'" && cat tls.crt ca.pem > fullchain.pem'
call sh 'cd "'pki'" && for i in $(seq 1 21); do cat ca.pem; done > bundle.pem'
call sh 'chmod 600 "'pki'"/*.key'
call putLines pki'/notpem.txt', .array~of('not a certificate', 'nothing here')

/* ---- the scan tree ---- */
scan = work'scan'
arch = work'archive'
call sh 'mkdir -p "'scan'/le/live/london1" "'arch'" "'scan'/mailkit" "'scan'/other" "'scan'/wild" "'scan'/old" "'scan'/misc" "'scan'/lone" "'scan'/co/packages/oorexx_cornerman_v0.1-dev99"'
call sh 'cp "'pki'/fullchain.pem" "'arch'/fullchain1.pem"; cp "'pki'/tls.key" "'arch'/privkey1.pem"; chmod 600 "'arch'/privkey1.pem"'
call sh 'ln -s "'arch'/fullchain1.pem" "'scan'/le/live/london1/fullchain.pem"; ln -s "'arch'/privkey1.pem" "'scan'/le/live/london1/privkey.pem"'
call sh 'cp "'pki'/mail.crt" "'pki'/mail.key" "'pki'/ca.pem" "'scan'/mailkit/"'
call sh 'cp "'pki'/other.crt" "'pki'/other.key" "'scan'/other/"'
call sh 'cp "'pki'/wild.crt" "'pki'/wild.key" "'scan'/wild/"'
call sh 'cp "'pki'/old.crt" "'pki'/old.key" "'scan'/old/"'
call sh 'cp "'pki'/mail.crt" "'scan'/lone/"'
call sh 'cp "'pki'/enc.key" "'pki'/loose.key" "'pki'/bundle.pem" "'pki'/notpem.txt" "'scan'/misc/"; chmod 644 "'scan'/misc/loose.key"'
call sh 'cp "'pki'/dkim.key" "'scan'/co/packages/oorexx_cornerman_v0.1-dev99/planted.key"'
before = snapshot(scan arch pki)

/* ---- config for cornerman.rex ---- */
logs = work'logs'
sec = work'secrets'
call sh 'mkdir -p "'logs'" "'sec'"; chmod 700 "'sec'"'
conf = work'cornerman.conf'
call putLines conf, .array~of('root='work'root', 'secrets='sec, 'logs='logs, 'node=london1')
cm = here'cornerman.rex'

/* scan A: TLS only */
dirsA = '"'scan'/le" "'scan'/wild" "'scan'/misc" "'work'missing"'
rA = run(cm, 'keys scan' dirsA '--name london1.rasenfalcon.com --name a.example.test --name x.b.example.test --name example.test --config "'conf'"')
/* scan B: everything */
rB = run(cm, 'keys scan "'scan'" --config "'conf'"')
rC1 = run(cm, 'keys scan "'scan'/other" --config "'conf'"')
rC2 = run(cm, 'keys scan "'scan'/old" --config "'conf'"')
rC3 = run(cm, 'keys scan "'scan'/lone" --config "'conf'"')

/* ---- KY01 ---- */
t = rA~text
ok = rA~rc = 0 & t~pos('cert' scan'/le/live/london1/fullchain.pem mode') > 0 & t~pos('chain 2') > 0
ok = ok & t~pos('key' scan'/le/live/london1/privkey.pem mode 600') > 0
ok = ok & t~pos('bundle' scan'/misc/bundle.pem mode') > 0 & t~pos('21 certificates') > 0
ok = ok & t~pos('notpem') = 0 & t~pos('dir' work'missing not present') > 0
ok = ok & rB~text~pos('planted.key') = 0 & rB~text~pos('oorexx_cornerman_v0.1-dev99') = 0
ok = ok & rB~text~pos('cert' scan'/mailkit/mail.crt mode') > 0
call report 'KY01', ok, rA~rc t~left(600)

/* ---- KY02 ---- */
tlsPub = pubHash('openssl x509 -in "'pki'/tls.crt" -noout -pubkey')
ok = t~pos('subject CN=london1.rasenfalcon.com') > 0 & t~pos('issuer CN=Cornerman Keys Test CA') > 0
ok = ok & t~pos('names DNS:london1.rasenfalcon.com DNS:cornerman-sovereign.rasenfalcon.com') > 0
ok = ok & t~pos('purposes serverAuth') > 0
ok = ok & t~pos('key RSA 2048 pub' tlsPub) > 0 & tlsPub~length = 16
tB = rB~text
ok = ok & tB~pos('purposes any CA') > 0 & tB~pos('names email:'addr) > 0 & tB~pos('purposes emailProtection') > 0
oldLine = lineAfter(rC2~text, 'cert' scan'/old/old.crt', 'not after')
ok = ok & oldLine~pos('2020-01-02 EXPIRED') > 0
tlsLine = lineAfter(t, 'cert' scan'/le/live/london1/fullchain.pem', 'not after')
parse var tlsLine . '(' d ' days)' .
ok = ok & datatype(d, 'W') & d >= 89 & d <= 90
call report 'KY02', ok, tlsPub '/' oldLine '/' tlsLine

/* ---- KY03 ---- */
ok = t~pos('key' scan'/le/live/london1/privkey.pem mode 600 RSA 2048 pub' tlsPub) > 0
ok = ok & lineAfter(t, 'key' scan'/le/live/london1/privkey.pem', 'pairs with') = '  pairs with' scan'/le/live/london1/fullchain.pem'
ok = ok & t~pos('key' scan'/misc/enc.key mode 600 ENCRYPTED') > 0
ok = ok & lineAfter(t, 'key' scan'/misc/loose.key', 'pairs with') = '  pairs with no certificate found'
ok = ok & hasLine(t, 'chmod 600' scan'/misc/loose.key') & t~pos('MODE readable by group or others') > 0
ok = ok & \hasLine(t, 'chmod 600' scan'/misc/enc.key')
call report 'KY03', ok, t~left(900)

/* ---- KY04 ---- */
ok = lineAfter(t, 'cert' scan'/le/live/london1/fullchain.pem', 'fits') = '  fits TLS server'
ok = ok & lineAfter(tB, 'cert' scan'/mailkit/mail.crt', 'fits') = '  fits S/MIME' addr
ok = ok & lineAfter(tB, 'cert' scan'/mailkit/ca.pem', 'fits') = '  fits CA'
ok = ok & lineAfter(rC2~text, 'cert' scan'/old/old.crt', 'fits') = '  fits nothing'
ok = ok & lineAfter(t, 'cert' scan'/le/live/london1/fullchain.pem', 'fits')~pos('S/MIME') = 0
call report 'KY04', ok, tB~left(900)

/* ---- KY05 ---- */
ok = hasLine(t, 'ROLE mail.crt NONE only TLS server certificates found: an S/MIME certificate for' addr 'comes from the estate mail CA')
ok = ok & hasLine(t, 'ROLE mail CA NONE mail.crt not found')
ok = ok & hasLine(t, 'ROLE dkim.key a key of its own, never chosen from the scan; keys check checks it')
ok = ok & hasLine(t, 'ROLE https london1.rasenfalcon.com FOUND' scan'/le/live/london1/fullchain.pem key' scan'/le/live/london1/privkey.pem')
ok = ok & hasLine(t, 'ROLE https a.example.test FOUND' scan'/wild/wild.crt key' scan'/wild/wild.key')
ok = ok & t~pos('ROLE https x.b.example.test NONE') > 0 & t~pos('ROLE https example.test NONE') > 0
ok = ok & hasLine(tB, 'ROLE mail.crt FOUND' scan'/mailkit/mail.crt key' scan'/mailkit/mail.key')
ok = ok & hasLine(tB, 'ROLE mail CA FOUND' scan'/mailkit/ca.pem')
ok = ok & rC1~text~pos('ROLE mail.crt NONE the S/MIME certificates found are for someone@example.test, not' addr) > 0
ok = ok & rC2~text~pos('ROLE mail.crt NONE the S/MIME certificate for' addr '(' || scan'/old/old.crt) has EXPIRED') > 0
ok = ok & rC3~text~pos('ROLE mail.crt NONE an S/MIME certificate for' addr 'was found (' || scan'/lone/mail.crt) but no unencrypted key pairs with it') > 0
call report 'KY05', ok, t~right(700) '/' rC1~text~right(300) '/' rC2~text~right(300)

/* ---- KY06 ---- */
i1 = 'install -m 600 -o root -g root' scan'/mailkit/mail.key' sec'/mail.key'
i2 = 'install -m 644 -o root -g root' scan'/mailkit/mail.crt' sec'/mail.crt'
i3 = 'install -m 644 -o root -g root' scan'/mailkit/ca.pem' sec'/mail-ca.pem'
ok = hasLine(tB, i1) & hasLine(tB, i2) & hasLine(tB, i3)
ok = ok & t~pos('install -m') = 0 & rC1~text~pos('install -m') = 0
call report 'KY06', ok, tB~right(500)

/* ---- KY07 ---- */
after = snapshot(scan arch pki)
ok = before == after & dirEmpty(sec)
ok = ok & rC1~rc = 0 & rC2~rc = 0 & rC3~rc = 0 & rB~rc = 0
call report 'KY07', ok, (before == after) dirEmpty(sec)

/* ---- keys check ---- */
codes = .table~new
c = kit('good', 'mail.key', 'mail.crt', 'dkim.key', 'ca.pem')
rGood = run(cm, 'keys check --config "'c'"')
c = kit('nokey', '', 'mail.crt', 'dkim.key', 'ca.pem');           codes['MAIL_KEY_MISSING'] = run(cm, 'keys check --config "'c'"')
c = kit('mode', 'mail.key', 'mail.crt', 'dkim.key', 'ca.pem')
call sh 'chmod 640 "'work'kc/mode/mail.key"';                       codes['MAIL_KEY_MODE'] = run(cm, 'keys check --config "'c'"')
c = kit('nocert', 'mail.key', '', 'dkim.key', 'ca.pem');           codes['MAIL_CERT_MISSING'] = run(cm, 'keys check --config "'c'"')
c = kit('badcert', 'mail.key', 'notpem.txt', 'dkim.key', 'ca.pem'); codes['MAIL_CERT_INVALID'] = run(cm, 'keys check --config "'c'"')
c = kit('mismatch', 'other.key', 'mail.crt', 'dkim.key', 'ca.pem'); codes['MAIL_KEY_MISMATCH'] = run(cm, 'keys check --config "'c'"')
c = kit('noca', 'mail.key', 'mail.crt', 'dkim.key', '');           codes['MAIL_CA_MISSING'] = run(cm, 'keys check --config "'c'"')
c = kit('enc', 'enc.key', 'mail.crt', 'dkim.key', 'ca.pem');       codes['KEY_ENCRYPTED'] = run(cm, 'keys check --config "'c'"')
c = kit('encdkim', 'mail.key', 'mail.crt', 'enc.key', 'ca.pem');   rEncDkim = run(cm, 'keys check --config "'c'"')
c = kit('purpose', 'tls.key', 'tls.crt', 'dkim.key', 'ca.pem');    codes['MAIL_CERT_PURPOSE'] = run(cm, 'keys check --config "'c'"')
c = kit('address', 'other.key', 'other.crt', 'dkim.key', 'ca.pem'); codes['MAIL_CERT_ADDRESS'] = run(cm, 'keys check --config "'c'"')
c = kit('chain', 'mail.key', 'mail.crt', 'dkim.key', 'ca2.pem');   codes['MAIL_CERT_CHAIN'] = run(cm, 'keys check --config "'c'"')
c = kit('expired', 'old.key', 'old.crt', 'dkim.key', 'ca.pem');    codes['MAIL_CERT_EXPIRED'] = run(cm, 'keys check --config "'c'"')
c = kit('weak', 'mail.key', 'mail.crt', 'weak.key', 'ca.pem');     codes['DKIM_KEY_WEAK'] = run(cm, 'keys check --config "'c'"')
c = kit('ec', 'mail.key', 'mail.crt', 'ec.key', 'ca.pem');         rEc = run(cm, 'keys check --config "'c'"')
c = kit('reused', 'mail.key', 'mail.crt', 'mail.key', 'ca.pem');   codes['DKIM_KEY_REUSED'] = run(cm, 'keys check --config "'c'"')

/* ---- KY08 ---- */
ok = .true
bad = ''
do code over codes~allIndexes
  r = codes[code]
  if r~rc <> 1 | r~text~pos('keys check REFUSED' code) = 0 then do
    ok = .false
    bad = bad code r~rc r~text~right(200)
  end
end
ok = ok & codes~items = 13
ok = ok & hasLine(codes['MAIL_KEY_MODE']~text, 'chmod 600' work'kc/mode/mail.key')
ok = ok & rEncDkim~rc = 1 & rEncDkim~text~pos('keys check REFUSED KEY_ENCRYPTED dkim.key') > 0
ok = ok & rEc~rc = 1 & rEc~text~pos('keys check REFUSED DKIM_KEY_WEAK') > 0
call report 'KY08', ok, bad

/* ---- KY09 ---- */
pem = .array~new
address system 'openssl pkey -in "'pki'/dkim.key" -pubout' with output using (pem) error using (.array~new)
p = ''
do l over pem
  if l~left(5) \== '-----' then p = p || l~strip
end
g = rGood~text
ok = rGood~rc = 0 & hasLine(g, 'keys check OK') & g~pos('mail.crt' addr 'not after') > 0
ok = ok & hasLine(g, 'cornerman._domainkey.rasenfalcon.com TXT') & hasLine(g, '"v=DKIM1; k=rsa; p=' || p || '"') & p~length > 300
ok = ok & g~pos('EXPIRES_SOON') = 0
c = kit('soon', 'mail.key', 'mail10.crt', 'dkim.key', 'ca.pem', .array~of('dkimselector=sel2'))
rSoon = run(cm, 'keys check --config "'c'"')
s = rSoon~text
ok = ok & rSoon~rc = 0 & s~pos('WARN EXPIRES_SOON') > 0 & hasLine(s, 'sel2._domainkey.rasenfalcon.com TXT')
call report 'KY09', ok, g~right(400) '/' s~right(300)

/* ---- KY10: the signer agrees ---- */
ownBridge = here'bridge/cornerman_smime_sign.bridge.json'
sGood = .CmSmimeSigner~new(work'kc/good/mail.key', work'kc/good/mail.crt', ownBridge, addr)
sMis = .CmSmimeSigner~new(work'kc/mismatch/mail.key', work'kc/mismatch/mail.crt', ownBridge, addr)
sBad = .CmSmimeSigner~new(work'kc/badcert/mail.key', work'kc/badcert/mail.crt', ownBridge, addr)
ok = sGood~ok & \sMis~ok & sMis~problem~word(1) == 'MAIL_KEY_MISMATCH' & \sBad~ok & sBad~problem~word(1) == 'MAIL_CERT_INVALID'
call report 'KY10', ok, sGood~problem '/' sMis~problem '/' sBad~problem

/* ---- KY13: the node script ---- */
co = work'co'
call sh 'mkdir -p "'co'/packages"'
call sh 'cp -R "'here'." "'co'/packages/oorexx_cornerman_v0.1-dev15"'
call sh 'ln -s "'repo'/packages/oorexx_logging_v0.7" "'co'/packages/oorexx_logging_v0.7"'
call sh 'ln -s "'repo'/packages/oorexx_slam_sleeperhold_v0.3" "'co'/packages/oorexx_slam_sleeperhold_v0.3"'
ns = co'/packages/oorexx_cornerman_v0.1-dev15/tools/cornerman_keys_node.rex'
nlogs = work'nlogs'
saved = value('REXX_PATH', , 'ENVIRONMENT')
call value 'REXX_PATH', '', 'ENVIRONMENT'
n1 = run(ns, 'scan "'scan'/mailkit" --name london1.rasenfalcon.com --secrets "'sec'" --logs "'nlogs'"')
n2 = run(ns, 'check --secrets "'work'kc/good" --logs "'nlogs'"')
n3 = run(ns, 'check --logs "'nlogs'"')
n4 = run(ns, 'bogus')
n5 = run(ns, 'scan --name')
loose = work'loose'
call sh 'mkdir -p "'loose'"; cp "'ns'" "'loose'/"'
n6 = run(loose'/cornerman_keys_node.rex', 'scan --logs "'nlogs'"')
rexxDir = filespec('location', rexxBin)~strip('T', '/')
n7 = run(ns, 'scan "'scan'/mailkit" --secrets "'sec'" --logs "'nlogs'"', 'env PATH=/usr/bin:/bin' rexxBin)
call value 'REXX_PATH', saved, 'ENVIRONMENT'
kitLine = 'PASS kit ' co'/packages/oorexx_cornerman_v0.1-dev15' co'/packages/oorexx_logging_v0.7/src' co'/packages/oorexx_slam_sleeperhold_v0.3'
ok = n1~rc = 0 & hasLine(n1~text, kitLine) & n1~text~pos('ROLE mail.crt FOUND') > 0
ok = ok & n2~rc = 0 & hasLine(n2~text, kitLine) & hasLine(n2~text, 'keys check OK')
ok = ok & n3~text~pos('keys check /etc/cornerman/secrets') > 0
src = .stream~new(here'tools/cornerman_keys_node.rex')~arrayIn~makeString('L', '0a'x)
ok = ok & src~pos('secrets = "/etc/cornerman/secrets"') > 0 & src~pos('logs = "/var/log/cornerman"') > 0
ok = ok & n4~rc = 2 & n4~text~pos('usage:') > 0 & n5~rc = 2 & n5~text~pos('usage:') > 0
ok = ok & n6~rc = 1 & n6~text~pos('STOP run it from the tools/ directory') > 0
ok = ok & n7~rc = 0 & n7~text~pos('PASS rexx' rexxBin) > 0
call report 'KY13', ok, n1~rc n2~rc n3~rc n4~rc n5~rc n6~rc n7~rc n1~text~left(300) '/' n7~text~left(300)

/* ---- KY14 ---- */
ok = rA~rc = 0 & rGood~rc = 0 & \.File~new(logs'/cornerman.log')~exists
ok = ok & codes['MAIL_CA_MISSING']~text~pos('ca' work'kc/noca/mail-ca.pem') > 0
c = kit('caconf', 'mail.key', 'mail.crt', 'dkim.key', '', .array~of('mailca='pki'/ca.pem'))
rCa = run(cm, 'keys check --config "'c'"')
ok = ok & rCa~rc = 0
rU = run(cm, 'keys --config "'conf'"')
ok = ok & rU~rc = 2 & rU~text~pos('usage:') > 0
call report 'KY14', ok, rCa~text~right(300)

/* ---- KY15 ---- */
nobin = work'nobin'
call sh 'mkdir -p "'nobin'"'
/* json.cls ships beside the interpreter, which ooRexx finds on PATH: with
   PATH emptied the interpreter's directory goes on REXX_PATH instead */
noOpenssl = 'env PATH="'nobin'" REXX_PATH="'value('REXX_PATH', , 'ENVIRONMENT')':'rexxDir'"' rexxBin
o1 = run(cm, 'keys scan "'scan'" --config "'conf'"', noOpenssl)
o2 = run(cm, 'keys check --config "'work'kc/good.conf"', noOpenssl)
ok = o1~rc = 1 & o1~text~pos('STOP OPENSSL_MISSING') > 0 & o2~rc = 1 & o2~text~pos('STOP OPENSSL_MISSING') > 0
call report 'KY15', ok, o1~rc o1~text~left(200) '/' o2~rc o2~text~left(200)

/* ---- KY11: keys stay put ---- */
written = ''
call SysFileTree work'*', 'w.', 'FSO'
do i = 1 to w.0
  f = w.i
  if f~pos(pki) = 1 | f~pos(scan) = 1 | f~pos(arch) = 1 | f~pos(work'kc/') = 1 | f~pos(co) = 1 | f~pos(loose) = 1 then iterate
  written = written || fileText(f)
end
all = outs~makeString('L', '0a'x) || written
leak = ''
call SysFileTree pki'/*.key', 'k.', 'FO'
do i = 1 to k.0
  do l over .stream~new(k.i)~arrayIn
    if l~left(5) == '-----' | l~length < 20 then iterate
    if l~left(10) = 'Proc-Type:' | l~left(9) = 'DEK-Info:' then iterate
    if all~pos(l) > 0 then leak = leak k.i
  end
end
final = snapshot(scan arch pki)
ok = leak = '' & final == before & k.0 >= 10
call report 'KY11', ok, leak (final == before)

/* ---- KY12 ---- */
lf = logs'/cornerman-keys.log'
logText = fileText(lf)
ok = logText~pos('keys scan') > 0 & logText~pos('dir' work'missing not present') > 0 & logText~pos('counts certificates') > 0
ok = ok & logText~pos('ROLE mail.crt FOUND') > 0 & logText~pos('ROLE mail.crt NONE') > 0 & logText~pos('ROLE https') > 0
do code over codes~allIndexes
  if logText~pos('keys check REFUSED' code) = 0 then ok = .false
end
ok = ok & logText~pos('-----BEGIN') = 0 & logText~pos('CMKEYTOOL~LOGLINE') > 0
call report 'KY12', ok, logText~left(300)

/* ---- KY16 (the module clause; the 283 are run_tests.sh's) ---- */
ok = .CmKeyTool~new(sec, logs)~module_version == '0.1-dev15' & .CmKeyTool~new(sec, logs)~module_lastChanged == '2026-12-09'
gate = .array~new
address system rexxBin '"'here'tests/module_versions.rex" "'here'"' with output using (gate) error using (gate)
ok = ok & gate~makeString('L', ' ')~pos('MV PASS') > 0 & gate~makeString('L', ' ')~pos('classes, 0 held') > 0
call report 'KY16', ok, gate~makeString('L', ' ')~left(300)
exit 0

/* ------------------------------------------------------------------ */
issue: procedure expose pki
  use arg name, subj, ext, days
  call sh 'cd "'pki'" && openssl req -newkey rsa:2048 -nodes -subj "'subj'" -keyout 'name'.key -out 'name'.csr'
  call sh 'cd "'pki'" && openssl x509 -req -in 'name'.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 'days' -extfile 'ext' -out 'name'.crt'
  return

kit: procedure expose work pki logs
  /* a secrets directory with the named files from the PKI; '' leaves one out */
  use arg name, key, crt, dkim, ca, extra = (.array~new)
  d = work'kc/'name
  call sh 'mkdir -p "'d'"; chmod 700 "'d'"'
  if key <> '' then call sh 'cp "'pki'/'key'" "'d'/mail.key"; chmod 600 "'d'/mail.key"'
  if crt <> '' then call sh 'cp "'pki'/'crt'" "'d'/mail.crt"'
  if dkim <> '' then call sh 'cp "'pki'/'dkim'" "'d'/dkim.key"; chmod 600 "'d'/dkim.key"'
  if ca <> '' then call sh 'cp "'pki'/'ca'" "'d'/mail-ca.pem"'
  lines = .array~of('root='work'root', 'secrets='d, 'logs='logs, 'node=london1')
  do e over extra
    lines~append(e)
  end
  call putLines work'kc/'name'.conf', lines
  return work'kc/'name'.conf'

run: procedure expose outs rexxBin
  use arg scriptFile, args, launcher = (rexxBin)
  out = .array~new
  address system launcher '"'scriptFile'"' args with output using (out) error using (out)
  r = .directory~new
  r~rc = rc
  r~text = out~makeString('L', '0a'x)
  outs~append(r~text)
  return r

sh: procedure
  use arg cmd
  address system cmd with output using (.array~new) error using (.array~new)
  return

pubHash: procedure
  use arg pipeline
  out = .array~new
  address system pipeline '| openssl pkey -pubin -outform DER | openssl dgst -sha256 -r' with output using (out) error using (.array~new)
  if out~items = 0 then return ''
  return out[1]~word(1)~left(16)

snapshot: procedure
  /* sha256 and mode of every file under the directories */
  use arg dirs
  out = .array~new
  address system 'for d in' dirs'; do find "$d" -type f -exec sha256sum {} \; -exec stat -c "%a %n" {} \; ; done | sort' with output using (out) error using (.array~new)
  return out~makeString('L', '0a'x)

dirEmpty: procedure
  use arg d
  call SysFileTree d'/*', 'e.', 'BO'
  return e.0 = 0

lineAfter: procedure
  /* the first line starting with "  "want after the line starting with head */
  use arg text, head, want
  lines = text~makeArray('0a'x)
  found = .false
  do l over lines
    if \found then do
      if l~pos(head) = 1 then found = .true
      iterate
    end
    if l~strip~pos(want) = 1 then return l
    if l~left(2) \== '  ' then return ''
  end
  return ''

hasLine: procedure
  use arg text, line
  do l over text~makeArray('0a'x)
    if l == line then return .true
  end
  return .false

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

fileText: procedure
  use arg f
  if \.File~new(f)~exists then return ''
  s = .stream~new(f)
  n = s~query('size')
  if \datatype(n, 'W') | n = 0 then return ''
  t = s~charin(1, n)
  s~close
  return t

firstLine: procedure
  use arg cmd
  out = .array~new
  address system cmd with output using (out) error using (.array~new)
  if out~items = 0 then return 'rexx'
  return out[1]~strip

report: procedure
  use arg id, ok, detail = ''
  if ok == .true | ok == 1 then say id 'PASS'
  else say id 'FAIL' detail
  return

::requires "CornermanKeys.cls"
::requires "CornermanMail.cls"
