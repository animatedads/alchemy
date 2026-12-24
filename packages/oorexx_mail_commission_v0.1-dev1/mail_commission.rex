/* mail_commission.rex -- makes and checks the keys, certificates and lists of the Rasen Falcon mail server.
 *
 * FOR TOM TO RUN, on his own machine.  No agent runs it for a real folder.  It prints no key; it shows a new mailbox
 * password once.  The passphrase of the mail CA and of a person's certificate file are asked for by openssl itself.
 *
 *   mail_commission.sh init    FOLDER DOMAIN            the mail CA, the DKIM key, empty lists
 *   mail_commission.sh person  FOLDER ADDRESS NAME ...  a person: certificate file for the mail program, mailbox password, may send
 *   mail_commission.sh service FOLDER ADDRESS NAME ...  a program such as Cornerman: key and certificate as two files, may send
 *   mail_commission.sh dns     FOLDER                   the DNS records to enter
 *   mail_commission.sh check   FOLDER                   what is there, what is missing, what ends soon
 *
 * In FOLDER:  ca/       the mail CA.  It stays with Tom and never goes to a server.
 *             people/   what each person installs (NAME.p12), and what a program is given (NAME.key, NAME.crt)
 *             server/   the one folder that goes to the mail server, as /etc/mail/secrets
 *
 * openssl is run through ADDRESS PATH: no shell reads a word of it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 Dec 2026. */
parse arg command folder rest
if command=='' | folder=='' then call usage
if folder~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-/')<>0 then call fail 'the folder name may have letters, digits and . _ - / only'
folder=.File~new(folder)~absolutePath
select case command~lower
  when 'init' then call init rest
  when 'person' then call issue rest, .true
  when 'service' then call issue rest, .false
  when 'dns' then call dns
  when 'check' then call check
  otherwise call usage
end
exit 0

usage: say 'usage: mail_commission.sh init FOLDER DOMAIN | person FOLDER ADDRESS NAME | service FOLDER ADDRESS NAME | dns FOLDER | check FOLDER'; exit 64
fail: parse arg why; say 'STOP' why; exit 1

init: procedure expose folder
  parse arg domain .
  domain=domain~lower
  if domain~verify('abcdefghijklmnopqrstuvwxyz0123456789.-')<>0 | domain~pos('.')=0 then call fail 'init needs the domain of the mail addresses, such as rasenfalcon.com'
  if .File~new(folder)~exists then call fail folder 'is there already: nothing was changed.  A second CA would make every certificate of the first one worthless'
  do d over .array~of('', '/ca', '/people', '/server')
    if SysMkDir(folder||d)<>0 then call fail 'cannot make' folder||d
  end
  call put folder'/ca/domain', domain
  say 'The mail CA.  openssl asks for a new passphrase, twice.  Keep it: every new person needs it.'
  call ssl 'genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -aes-256-cbc' secret('MAIL_CA_PASS', '-pass') '-out' folder'/ca/ca.key'
  say 'The passphrase once more, to sign the CA''s own certificate (10 years).'
  call ssl 'req -x509 -new -key' folder'/ca/ca.key' secret('MAIL_CA_PASS', '-passin') '-days 3650 -subj "/O=Rasen Falcon/CN='domain 'mail CA" -addext basicConstraints=critical,CA:TRUE,pathlen:0 -addext keyUsage=critical,keyCertSign,cRLSign -out' folder'/ca/ca.pem'
  call copy folder'/ca/ca.pem', folder'/server/mail-ca.pem'
  call ssl 'genrsa -traditional -out' folder'/server/dkim.key 2048'
  say 'OK      ' folder 'has the mail CA and the DKIM key for' domain
  say 'NEXT     mail_commission.sh person' folder 'tom@'domain 'Tom Dyer'
  return

issue: procedure expose folder
  parse arg address name, isPerson
  domain=domainOf()
  if domain=='' then call fail folder 'has no mail CA: run init first'
  address=address~lower; name=name~strip
  parse var address box '@' at
  if at\==domain | box=='' | box~verify('abcdefghijklmnopqrstuvwxyz0123456789._+-')<>0 | '.-+_'~pos(box~left(1))>0 then call fail 'the address must be NAME@'domain
  if name=='' | name~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .-')<>0 then call fail 'the name may have letters, digits, blanks and . - only'
  base=folder'/people/'box; crt=base'.crt'; key=base'.key'; p12=base'.p12'
  if .File~new(crt)~exists then call fail address 'has a certificate already ('crt').  To make a new one, move' base'.* away first'
  ext=folder'/ca/ext'; csr=folder'/ca/csr'
  call ssl 'req -new -newkey rsa:2048 -nodes -subj "/O=Rasen Falcon/CN='name'" -keyout' key '-out' csr
  /* The gateway takes a mail as signed only when the certificate names the From address and is for mail; it takes a login by
     certificate only when it is for a TLS client too. */
  call put ext, 'subjectAltName=email:'address, 'basicConstraints=critical,CA:FALSE', 'keyUsage=critical,digitalSignature,keyEncipherment', 'extendedKeyUsage=emailProtection,clientAuth', 'authorityKeyIdentifier=keyid'
  say 'The passphrase of the mail CA, to sign the certificate of' address '(2 years).'
  ok=ssl('x509 -req -in' csr '-CA' folder'/ca/ca.pem -CAkey' folder'/ca/ca.key' secret('MAIL_CA_PASS', '-passin') '-CAserial' folder'/ca/serial -CAcreateserial -days 730 -extfile' ext '-out' crt, .true)
  call SysFileDelete csr; call SysFileDelete ext
  if \ok then do; call SysFileDelete key; call SysFileDelete crt; call fail 'the certificate was not signed: wrong passphrase?  Nothing was kept'; end
  if isPerson then do
    say 'A password for the file that' name 'installs in the mail program: openssl asks for a new one, twice.'
    ok=ssl('pkcs12 -export -in' crt '-inkey' key '-certfile' folder'/ca/ca.pem -name "'address'"' secret('MAIL_P12_PASS', '-passout') '-out' p12, .true)
    call SysFileDelete key                    /* the .p12 is the one copy of a person's key */
    if \ok then do; call SysFileDelete crt; call SysFileDelete p12; call fail 'the certificate file was not made.  Nothing was kept'; end
  end
  say 'A mailbox password for' address'.'
  if hasLine(folder'/server/users', address) then say 'NOTE    ' address 'has a mailbox password already: it stays'
  else do
    access='ro'; if isPerson then access=''
    address path 'rexx "'value('MAIL_IMAP_USER',,'ENVIRONMENT')'"' address access folder'/server/users'
    if rc<>0 then call fail 'no mailbox password was made ('rc'): remove' base'.* and try again'
  end
  if \hasLine(folder'/server/senders', address) then call add folder'/server/senders', address 'GLOBAL'
  if isPerson then say 'OK      ' address': give' name p12 'and its password by two different ways'
  else say 'OK      ' address': the program gets' key 'and' crt'; then delete the key here'
  say 'NEXT     mail_commission.sh check' folder
  return

dns: procedure expose folder
  domain=domainOf()
  if domain=='' then call fail folder 'has no mail CA: run init first'
  call ssl 'rsa -in' folder'/server/dkim.key -pubout -out' folder'/ca/dkim.pub'
  key=''; do l over .stream~new(folder'/ca/dkim.pub')~makeArray; if l~left(5)\=='-----' then key=key||l~strip; end
  call SysFileDelete folder'/ca/dkim.pub'
  host='gateway.'domain
  say 'Records for' domain '(a TXT value longer than 255 characters goes in as two quoted parts, as shown)'
  say
  say 'NAME ' host; say 'TYPE   A'; say 'VALUE  the IPv4 address of the mail server'; say
  say 'NAME ' domain; say 'TYPE   MX, priority 10'; say 'VALUE ' host; say
  say 'NAME ' domain; say 'TYPE   TXT'; say 'VALUE  "v=spf1 a:'host '-all"'; say
  v='v=DKIM1; k=rsa; p='key
  say 'NAME   rf1._domainkey.'domain; say 'TYPE   TXT'; say 'VALUE  "'v~left(250)'" "'v~substr(251)'"'; say
  say 'NAME   _dmarc.'domain; say 'TYPE   TXT'; say 'VALUE  "v=DMARC1; p=quarantine; rua=mailto:postmaster@'domain'"'; say
  say 'At the provider of the server (Clouvider), the reverse name (PTR) of its IPv4 address:' host
  say 'SPF with -all says: no other server sends mail for' domain'.  If another one does today, tell the grid chat first.'
  return

check: procedure expose folder
  bad=0; s=folder'/server'; ca=folder'/ca/ca.pem'
  domain=domainOf()
  if domain=='' then call fail folder 'has no mail CA: run init first'
  host='gateway.'domain
  if text(s'/mail-ca.pem')\=='' & text(s'/mail-ca.pem')==text(ca) then say 'PASS     mail-ca.pem is the mail CA'; else do; bad+=1; say 'FAIL     server/mail-ca.pem is not the mail CA'; end
  call ends ca, 'the mail CA', 365
  if ssl('rsa -in' s'/dkim.key -check -noout', .true) then say 'PASS     dkim.key'; else do; bad+=1; say 'FAIL     dkim.key'; end
  senders=lines(s'/senders'); users=lines(s'/users')
  if senders~items=0 then do; bad+=1; say 'FAIL     senders: nobody may send (run person)'; end
  do l over senders
    a=l~word(1); f=folder'/people/'a~left(a~pos('@')-1)'.crt'
    if l~word(2)\=='GLOBAL' | l~words<>2 | a~substr(a~pos('@')+1)\==domain then do; bad+=1; say 'FAIL     senders:' l; iterate; end
    if \.File~new(f)~exists then do; bad+=1; say 'FAIL    ' a 'has no certificate in people/'; iterate; end
    if ssl('verify -CAfile' ca '-purpose smimesign' f, .true) & ssl('verify -CAfile' ca '-purpose sslclient' f, .true) & ssl('x509 -in' f '-noout -checkemail' a, .true, 'does match certificate') then say 'PASS    ' a': certificate for signing and for login'
    else do; bad+=1; say 'FAIL    ' a': its certificate'; end
    call ends f, a, 60
    if \hasLine(s'/users', a) then do; bad+=1; say 'FAIL    ' a 'has no mailbox password'; end
  end
  do l over users
    if l~word(3)~left(14)\=='pbkdf2-sha512$' | wordpos(l~word(2), 'rw ro')=0 then do; bad+=1; say 'FAIL     users: the line of' l~word(1); end
  end
  say 'PASS     users:' users~items 'mailbox passwords (kept as salted hashes)'
  if .File~new(s'/tls.crt')~exists & .File~new(s'/tls.key')~exists then do
    if ssl('x509 -in' s'/tls.crt -noout -checkhost' host, .true, 'does match certificate') then say 'PASS     tls.crt is for' host; else do; bad+=1; say 'FAIL     tls.crt is not for' host; end
    a=out('x509 -in' s'/tls.crt -noout -pubkey'); b=out('pkey -in' s'/tls.key -pubout')
    if a\=='' & a==b then say 'PASS     tls.key belongs to tls.crt'; else do; bad+=1; say 'FAIL     tls.key does not belong to tls.crt'; end
    call ends s'/tls.crt', 'tls.crt', 20
  end
  else do; bad+=1; say 'MISSING  tls.crt and tls.key: the public certificate for' host; end
  do d over .array~of('ca', 'people', 'server')
    call SysFileTree folder'/'d'/*', 'f.', 'FL'
    do i=1 to f.0
      parse var f.i . . . mode path
      if mode~substr(5)\=='------' then do; bad+=1; say 'FAIL     others can read' path~strip; end
    end
  end
  if .File~new(s'/ca.key')~exists then do; bad+=1; say 'FAIL     the key of the mail CA is in server/: take it out'; end
  if bad=0 then do; say 'RESULT   ready: copy' s 'to the mail server as /etc/mail/secrets'; return; end
  say 'RESULT   not ready:' bad 'point(s) above'
  exit 1

/* ---- small parts ---- */
domainOf: procedure expose folder
  a=lines(folder'/ca/domain')
  if a~items=0 then return ''
  return a[1]
ends: procedure expose bad
  parse arg file, what, days
  if ssl('x509 -in' file '-noout -checkend' days*86400, .true) then return
  bad+=1; say 'FAIL    ' what 'ends within' days 'days'
  return
secret: procedure                             /* for the tests only: a passphrase from the environment.  Otherwise openssl asks. */
  parse arg name, option
  if value(name,,'ENVIRONMENT')=='' then return ''
  return option 'env:'name
ssl: procedure
  parse arg words, quiet, must
  if quiet\==.true then do
    address path 'openssl' words with error stem e.
    if rc<>0 then do; do i=1 to e.0; say '  openssl:' e.i; end; call fail 'openssl' words~word(1) 'ended with' rc; end
    return .true
  end
  address path 'openssl' words with output stem o. error stem e.
  if rc<>0 then return .false
  if must=='' | arg(3,'o') then return .true
  t=''; do i=1 to o.0; t=t o.i; end; do i=1 to e.0; t=t e.i; end
  return t~pos(must)>0
out: procedure
  parse arg words
  address path 'openssl' words with output stem o. error stem e.
  if rc<>0 then return ''
  t=''; do i=1 to o.0; t=t||o.i; end
  return t
lines: procedure
  parse arg file
  a=.array~new
  if .File~new(file)~exists then do l over .stream~new(file)~~open('read shared')~makeArray; if l~strip\=='' & l~left(1)\=='#' then a~append(l~strip); end
  return a
hasLine: procedure
  parse arg file, address
  do l over lines(file); if l~word(1)~lower==address then return .true; end
  return .false
text: procedure
  parse arg file
  if \.File~new(file)~exists then return ''
  s=.stream~new(file); s~open('read shared'); t=s~charIn(1, s~chars); s~close
  return t
put: procedure
  use arg file, ...
  s=.stream~new(file)
  if s~open('write replace')\=='READY:' then call fail 'cannot write' file
  do i=2 to arg(); s~lineout(arg(i)); end
  s~close
  return
add: procedure
  parse arg file, line
  s=.stream~new(file)
  if s~open('write append')\=='READY:' then call fail 'cannot write' file
  s~lineout(line); s~close
  return
copy: procedure
  parse arg from, to
  t=text(from); s=.stream~new(to)
  if t=='' | s~open('write replace')\=='READY:' then call fail 'cannot copy' from
  s~charout(t); s~close
  return
