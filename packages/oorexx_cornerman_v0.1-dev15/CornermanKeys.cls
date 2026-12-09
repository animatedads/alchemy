/* CornermanKeys.cls -- dev15: the key check. A read-only inventory of the
 * certificates and private keys already on a node (scan), and a check of
 * the mail kit Cornerman is configured with (check).
 *
 *  Architecture: Tom Dyer (9 Dec 2026 12:04: we need to get the ssl keys;
 *                they are on london1).
 *  Code:         Claude (Opus 5.5), 2026-12-09
 *  Expectations: tests/keys/expected.txt KY01-KY16 (REQ-00008899)
 *  Kit:          openssl(1) 3.x (x509, pkey, verify, dgst), find(1), stat(1),
 *                oorexx_logging_v0.7 through FactGuardProgressTarget.
 *
 *  rexx cornerman.rex keys scan [DIR...] [--name HOST]... [--config FILE]
 *  rexx cornerman.rex keys check [--config FILE]
 *  rexx tools/cornerman_keys_node.rex scan|check ...   (no cornerman.conf)
 *
 *  Rules:
 *   - keys and certificates are read, never copied, moved, made, printed,
 *     logged or written. Where a file fits a role the tool prints install
 *     commands for Tom; it runs none of them.
 *   - a private key is only ever given to openssl to derive its public key;
 *     an encrypted key is not given to openssl at all.
 *   - a TLS server certificate is never offered as mail.crt, and dkim.key is
 *     a key of its own, never chosen from the scan.
 *  Every line the tool prints is logged to <logs>/cornerman-keys.log.
 */

::requires "FactGuardLog.cls"
::requires "LoggingCore.cls"

::class CmKeyTool public
::constant module_version "0.1-dev15"
::constant module_lastChanged "2026-12-09"
::constant MAIL_ADDRESS "cornerman@rasenfalcon.com"
::attribute out get            /* the lines printed */
::attribute exitCode get

::method defaultDirs class
  return .array~of("/etc/letsencrypt/live", "/etc/ssl/private", "/etc/pki/tls/private", "/etc/pki/tls/certs", "/etc/cornerman", "/etc/nginx", "/etc/httpd", "/etc/postfix", "/root")

::method init
  expose secrets logDir out exitCode log checkouts lastRc
  use strict arg secretsDir, logsDir
  checkouts = .table~new
  lastRc = 0
  secrets = secretsDir
  logDir = logsDir
  if logDir == .nil | logDir = "" then logDir = secrets
  out = .array~new
  exitCode = 0
  address system "mkdir -p '"logDir"'"
  keys = .LogService~new("cornerman-keys")
  /* the log file through oorexx_logging; the screen gets the same lines
     plain (say), so a command line can be copied as it stands */
  target = .FactGuardProgressTarget~new("file", logDir || .File~separator || "cornerman-keys.log", .false)
  keys~addTarget(target)
  keys~addRule(.LogRule~new("cm-keys", "cornerman-keys", self~class~id~upper, "LOGLINE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  log = keys~loggerFor(self, "LOGLINE")

::method logLine
  expose log
  use strict arg text
  log~log(.Log~INFO, text)

::method say
  expose out
  use strict arg text
  out~append(text)
  say text
  self~logLine(text)

::method stop
  expose exitCode
  use strict arg text
  self~say("STOP" text)
  exitCode = 1
  return exitCode

/* ------------------------------------------------------------------ */
/* helpers                                                              */

::method sh
  /* stdout lines of a command; its rc in lastRc; stderr dropped */
  expose lastRc
  use strict arg cmd
  lines = .array~new
  errs = .array~new
  address system cmd with output using (lines) error using (errs)
  lastRc = rc
  return lines

::method lastRc
  expose lastRc
  return lastRc

::method q
  /* a path quoted for the shell */
  use strict arg text
  return "'" || text~changeStr("'", "'\''") || "'"

::method opensslReady
  x = self~sh("command -v openssl")
  return x~items > 0

::method modeOf
  use strict arg file
  x = self~sh("stat -L -c %a" self~q(file))
  if x~items = 0 then return "?"
  return x[1]~strip

::method openToOthers
  /* group or others may read */
  use strict arg mode
  if mode = "?" then return .false
  return mode~right(2) \== "00"

::method pemLabels
  /* the BEGIN labels of a PEM file, in order; .nil when not PEM. The text
     is dropped before returning. */
  use strict arg file
  f = .stream~new(file)
  size = f~query("size")
  if \datatype(size, "W") then return .nil
  if size = 0 | size > 1048576 then return .nil
  text = f~charin(1, size)
  f~close
  if text~pos("-----BEGIN ") = 0 then do
    text = ""
    return .nil
  end
  labels = .array~new
  p = text~pos("-----BEGIN ")
  do while p > 0
    e = text~pos("-----", p + 11)
    if e = 0 then leave
    labels~append(text~substr(p + 11, e - p - 11))
    p = text~pos("-----BEGIN ", e + 5)
  end
  if text~pos("Proc-Type: 4,ENCRYPTED") > 0 then labels~append("PROC-TYPE ENCRYPTED")
  text = ""
  return labels

::method isKeyLabel
  use strict arg label
  return label~right(11) == "PRIVATE KEY"

::method encryptedLabels
  use strict arg labels
  do l over labels
    if l == "ENCRYPTED PRIVATE KEY" | l == "PROC-TYPE ENCRYPTED" then return .true
  end
  return .false

::method hashOf
  /* first 16 hex of the SHA-256 of a DER public key, from a pipeline */
  use strict arg pipeline
  x = self~sh(pipeline "| openssl pkey -pubin -outform DER 2>/dev/null | openssl dgst -sha256 -r")
  if x~items = 0 then return ""
  h = x[1]~word(1)
  if h~length <> 64 then return ""
  /* the SHA-256 of nothing: openssl read no key */
  if h == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855" then return ""
  return h~left(16)

::method publicShape
  /* algorithm and size of a public key, from a PEM public key pipeline */
  use strict arg pipeline
  x = self~sh(pipeline "| openssl pkey -pubin -noout -text_pub 2>/dev/null")
  alg = "?"
  bits = 0
  do l over x
    l = l~strip
    if l~pos("Public-Key: (") > 0 then parse var l . "(" bits " bit" .
    if l~left(8) == "Modulus:" then alg = "RSA"
    if l~left(9) == "ASN1 OID:" then alg = "EC" || l~substr(10)~strip
    if l~left(19) == "ED25519 Public-Key:" then alg = "ED25519"
    if l~left(17) == "ED448 Public-Key:" then alg = "ED448"
  end
  if alg = "?" & bits > 0 then alg = "EC"
  if \datatype(bits, "W") then bits = 0
  return .array~of(alg, bits)

::method keyInfo
  /* a private key: never printed; only its public half is derived */
  use strict arg file, labels
  info = .directory~new
  info~PATH = file
  info~MODE = self~modeOf(file)
  info~ENCRYPTED = self~encryptedLabels(labels)
  info~PUB = ""
  info~ALG = "?"
  info~BITS = 0
  if info~ENCRYPTED then return info
  pubPipe = "openssl pkey -in" self~q(file) "-passin pass: -pubout 2>/dev/null"
  info~PUB = self~hashOf(pubPipe)
  shape = self~publicShape(pubPipe)
  info~ALG = shape[1]
  info~BITS = shape[2]
  return info

::method certInfo
  use strict arg file, nCerts
  info = .directory~new
  info~PATH = file
  info~MODE = self~modeOf(file)
  info~CHAIN = nCerts
  info~OK = .false
  x = self~sh("openssl x509 -in" self~q(file) "-noout -subject -issuer -enddate -dateopt iso_8601 -nameopt RFC2253 -ext subjectAltName,extendedKeyUsage,basicConstraints 2>/dev/null")
  if self~lastRc <> 0 | x~items = 0 then return info
  info~OK = .true
  info~SUBJECT = ""
  info~ISSUER = ""
  info~NOTAFTER = ""
  info~DNS = .array~new
  info~EMAILS = .array~new
  info~PURPOSES = .array~new
  info~CA = .false
  section = ""
  do l over x
    s = l~strip
    select
      when l~left(8) == "subject=" then info~SUBJECT = l~substr(9)
      when l~left(7) == "issuer=" then info~ISSUER = l~substr(8)
      when l~left(9) == "notAfter=" then info~NOTAFTER = l~substr(10)
      when s~pos("Subject Alternative Name") > 0 then section = "SAN"
      when s~pos("Extended Key Usage") > 0 then section = "EKU"
      when s~pos("Basic Constraints") > 0 then section = "BC"
      when l~left(1) \== " " then section = ""
      when section = "SAN" then do item over s~makeArray(",")
        item = item~strip
        if item~left(4) == "DNS:" then info~DNS~append(item~substr(5)~lower)
        if item~left(6) == "email:" then info~EMAILS~append(item~substr(7)~lower)
      end
      when section = "EKU" then do item over s~makeArray(",")
        info~PURPOSES~append(self~purposeName(item~strip))
      end
      when section = "BC" then if s~pos("CA:TRUE") > 0 then info~CA = .true
      otherwise nop
    end
  end
  /* an emailAddress in the subject is a name too */
  p = info~SUBJECT~pos("emailAddress=")
  if p > 0 then do
    parse value info~SUBJECT~substr(p + 13) with addr "," .
    if info~EMAILS~index(addr~lower) == .nil then info~EMAILS~append(addr~lower)
  end
  x = self~sh("openssl x509 -in" self~q(file) "-noout -checkend 0 >/dev/null 2>&1")
  info~EXPIRED = self~lastRc <> 0
  info~DAYS = self~daysTo(info~NOTAFTER)
  pubPipe = "openssl x509 -in" self~q(file) "-noout -pubkey 2>/dev/null"
  info~PUB = self~hashOf(pubPipe)
  shape = self~publicShape(pubPipe)
  info~ALG = shape[1]
  info~BITS = shape[2]
  return info

::method purposeName
  use strict arg item
  select
    when item = "TLS Web Server Authentication" then return "serverAuth"
    when item = "TLS Web Client Authentication" then return "clientAuth"
    when item = "E-mail Protection" then return "emailProtection"
    when item = "Code Signing" then return "codeSigning"
    when item = "Time Stamping" then return "timeStamping"
    when item = "OCSP Signing" then return "OCSPSigning"
    when item = "Any Extended Key Usage" then return "anyExtendedKeyUsage"
    otherwise return item~changeStr(" ", "_")
  end

::method daysTo
  /* whole days from today (UTC) to an ISO date; 0 when unreadable */
  use strict arg iso
  d = iso~left(10)~changeStr("-", "")
  if \datatype(d, "W") | d~length <> 8 then return 0
  today = .DateTime~new~utcIsoDate~left(10)~changeStr("-", "")
  return date("B", d, "S") - date("B", today, "S")

::method notAfterText
  use strict arg info
  if info~EXPIRED then return info~NOTAFTER~left(10) "EXPIRED"
  return info~NOTAFTER~left(10) "(" || info~DAYS "days)"

::method fits
  use strict arg info
  f = .array~new
  if \info~OK then return f
  if info~CA then f~append("CA")
  if \info~EXPIRED then do
    if \info~CA then if info~PURPOSES~items = 0 | info~PURPOSES~index("serverAuth") \== .nil then f~append("TLS server")
    if info~PURPOSES~index("emailProtection") \== .nil then do a over info~EMAILS
      f~append("S/MIME" a)
    end
  end
  return f

::method fitsSmime
  use strict arg info, address
  if \info~OK then return .false
  if info~EXPIRED then return .false
  if info~PURPOSES~index("emailProtection") == .nil then return .false
  return info~EMAILS~index(address~lower) \== .nil

::method coversHost
  /* DNS names cover a host exactly, or by a wildcard one label deep */
  use strict arg info, host
  host = host~lower
  do n over info~DNS
    if n == host then return .true
    if n~left(2) == "*." then do
      parse var host . "." rest
      if rest \== "" & rest == n~substr(3) then return .true
    end
  end
  return .false

::method inCheckout
  /* inside a directory that holds packages/oorexx_cornerman_v0.1-dev* */
  expose checkouts
  use strict arg path
  p = path~pos("/packages/")
  do while p > 0
    prefix = path~left(p - 1)
    if \checkouts~hasIndex(prefix) then do
      call SysFileTree prefix || "/packages/oorexx_cornerman_v0.1-dev*", "d.", "DO"
      checkouts[prefix] = d.0 > 0
    end
    if checkouts[prefix] then return .true
    p = path~pos("/packages/", p + 1)
  end
  return .false

::method filesUnder
  use strict arg dir
  depth = 6
  if dir~strip("T", "/") == "/root" then depth = 2
  cmd = "find -L" self~q(dir) "-maxdepth" depth "\( -path /etc/ssl/certs -o -path /etc/pki/ca-trust -o -name .git \) -prune -o -type f -size -1025k -print 2>/dev/null | LC_ALL=C sort"
  found = self~sh(cmd)
  files = .array~new
  do f over found
    if \self~inCheckout(f) then files~append(f)
  end
  return files

/* ------------------------------------------------------------------ */
/* keys scan                                                            */

::method scan
  expose secrets exitCode
  use strict arg dirs = (self~class~defaultDirs), names = (.array~new)
  self~say("keys scan" dirs~makeString("L", " "))
  if \self~opensslReady then return self~stop("OPENSSL_MISSING openssl is not on PATH")
  certs = .array~new
  keys = .array~new
  bundles = 0
  do dir over dirs
    if \.File~new(dir)~isDirectory then do
      self~say("dir" dir "not present")
      iterate
    end
    self~say("dir" dir)
    do f over self~filesUnder(dir)
      labels = self~pemLabels(f)
      if labels == .nil then iterate
      nCerts = 0
      hasKey = .false
      do l over labels
        if l == "CERTIFICATE" | l == "TRUSTED CERTIFICATE" then nCerts = nCerts + 1
        if self~isKeyLabel(l) then hasKey = .true
      end
      if nCerts > 20 then do
        self~say("bundle" f "mode" self~modeOf(f) nCerts "certificates")
        bundles = bundles + 1
      end
      else if nCerts > 0 then certs~append(self~certInfo(f, nCerts))
      if hasKey then keys~append(self~keyInfo(f, labels))
    end
  end
  /* pairs by public key */
  byPub = .table~new
  do c over certs
    if c~OK then if c~PUB \== "" then do
      if \byPub~hasIndex(c~PUB) then byPub[c~PUB] = .array~new
      byPub[c~PUB]~append(c)
    end
  end
  do c over certs
    self~reportCert(c)
  end
  pairs = 0
  do k over keys
    pairs = pairs + self~reportKey(k, byPub)
  end
  self~say("counts certificates" certs~items "keys" keys~items "pairs" pairs "bundles" bundles)
  self~roles(certs, keys, names)
  return exitCode

::method reportCert
  use strict arg c
  head = "cert" c~PATH "mode" c~MODE
  if c~CHAIN > 1 then head = head "chain" c~CHAIN
  if \c~OK then do
    self~say(head "unreadable by openssl")
    return
  end
  self~say(head)
  self~say("  subject" c~SUBJECT)
  self~say("  issuer" c~ISSUER)
  nameList = .array~new
  do n over c~DNS
    nameList~append("DNS:" || n)
  end
  do n over c~EMAILS
    nameList~append("email:" || n)
  end
  if nameList~items = 0 then self~say("  names none")
  else self~say("  names" nameList~makeString("L", " "))
  purposes = "any"
  if c~PURPOSES~items > 0 then purposes = c~PURPOSES~makeString("L", " ")
  if c~CA then purposes = purposes "CA"
  self~say("  purposes" purposes)
  self~say("  not after" self~notAfterText(c) "key" c~ALG c~BITS "pub" c~PUB)
  f = self~fits(c)
  if f~items = 0 then self~say("  fits nothing")
  else self~say("  fits" f~makeString("L", "; "))

::method reportKey
  use strict arg k, byPub
  head = "key" k~PATH "mode" k~MODE
  if k~ENCRYPTED then do
    self~say(head "ENCRYPTED")
    self~flagMode(k)
    return 0
  end
  if k~PUB == "" then do
    self~say(head "unreadable by openssl")
    self~flagMode(k)
    return 0
  end
  self~say(head k~ALG k~BITS "pub" k~PUB)
  n = 0
  if byPub~hasIndex(k~PUB) then do c over byPub[k~PUB]
    self~say("  pairs with" c~PATH)
    n = n + 1
  end
  if n = 0 then self~say("  pairs with no certificate found")
  self~flagMode(k)
  return n

::method flagMode
  use strict arg k
  if \self~openToOthers(k~MODE) then return
  self~say("  MODE readable by group or others; chmod it:")
  self~say("chmod 600" k~PATH)

::method pairedKey
  /* an unencrypted key with this certificate's public key, or .nil */
  use strict arg cert, keys
  do k over keys
    if \k~ENCRYPTED then if k~PUB \== "" then if k~PUB == cert~PUB then return k
  end
  return .nil

::method latest
  /* of candidate [cert, key] pairs, the one with the latest not-after; on a
     tie (the same certificate in two places) the one beside its key, then
     the first path in sorted order, so the answer does not depend on the
     order the file system lists files in */
  use strict arg cands
  best = .nil
  do c over cands
    if best == .nil then best = c
    else if c[1]~NOTAFTER > best[1]~NOTAFTER then best = c
    else if c[1]~NOTAFTER == best[1]~NOTAFTER then do
      cBeside = filespec("location", c[1]~PATH) == filespec("location", c[2]~PATH)
      bBeside = filespec("location", best[1]~PATH) == filespec("location", best[2]~PATH)
      if cBeside & \bBeside then best = c
      else if cBeside == bBeside then if c[1]~PATH << best[1]~PATH then best = c
    end
  end
  return best

::method roles
  expose secrets
  use strict arg certs, keys, names
  sep = .File~separator
  addr = self~class~MAIL_ADDRESS
  /* mail.crt */
  cands = .array~new
  why = ""
  smimeOther = .array~new
  do c over certs
    if \c~OK then iterate
    if self~fitsSmime(c, addr) then do
      k = self~pairedKey(c, keys)
      if k \== .nil then cands~append(.array~of(c, k))
      else why = "an S/MIME certificate for" addr "was found (" || c~PATH || ") but no unencrypted key pairs with it"
    end
    else if c~EMAILS~index(addr) \== .nil & c~PURPOSES~index("emailProtection") \== .nil & c~EXPIRED then why = "the S/MIME certificate for" addr "(" || c~PATH || ") has EXPIRED"
    else if c~PURPOSES~index("emailProtection") \== .nil & \c~EXPIRED then do a over c~EMAILS
      smimeOther~append(a)
    end
  end
  mail = self~latest(cands)
  if mail \== .nil then self~say("ROLE mail.crt FOUND" mail[1]~PATH "key" mail[2]~PATH)
  else do
    if why = "" then do
      select
        when certs~items = 0 then why = "no certificates found"
        when smimeOther~items > 0 then why = "the S/MIME certificates found are for" smimeOther~makeString("L", " ") || ", not" addr
        otherwise why = "only TLS server certificates found: an S/MIME certificate for" addr "comes from the estate mail CA"
      end
    end
    self~say("ROLE mail.crt NONE" why)
  end
  /* the mail CA */
  ca = .nil
  if mail \== .nil then do c over certs
    if ca \== .nil then leave
    if \c~OK | \c~CA then iterate
    x = self~sh("openssl verify -CAfile" self~q(c~PATH) "-purpose smimesign" self~q(mail[1]~PATH) "2>/dev/null")
    if self~lastRc = 0 then ca = c
  end
  if ca \== .nil then self~say("ROLE mail CA FOUND" ca~PATH)
  else if mail == .nil then self~say("ROLE mail CA NONE mail.crt not found")
  else self~say("ROLE mail CA NONE no CA certificate found verifies" mail[1]~PATH "for S/MIME signing")
  self~say("ROLE dkim.key a key of its own, never chosen from the scan; keys check checks it")
  /* https, per name */
  do host over names
    cands = .array~new
    do c over certs
      if \c~OK then iterate
      if self~fits(c)~index("TLS server") == .nil then iterate
      if \self~coversHost(c, host) then iterate
      k = self~pairedKey(c, keys)
      if k \== .nil then cands~append(.array~of(c, k))
    end
    best = self~latest(cands)
    if best \== .nil then self~say("ROLE https" host "FOUND" best[1]~PATH "key" best[2]~PATH)
    else self~say("ROLE https" host "NONE no unexpired TLS server certificate for" host "with its key")
  end
  if mail == .nil then return
  self~say("install, as root, if these are the ones to use:")
  self~say("install -m 600 -o root -g root" mail[2]~PATH secrets || sep || "mail.key")
  self~say("install -m 644 -o root -g root" mail[1]~PATH secrets || sep || "mail.crt")
  if ca \== .nil then self~say("install -m 644 -o root -g root" ca~PATH secrets || sep || "mail-ca.pem")

/* ------------------------------------------------------------------ */
/* keys check: the configured mail kit                                  */

::method refuse
  expose exitCode
  use strict arg code, text = ""
  self~say(("keys check REFUSED" code text)~strip)
  exitCode = 1
  return exitCode

::method keyFileProblem
  /* MAIL_KEY_MISSING / MAIL_KEY_MODE, as CmMail~start, or "" */
  use strict arg file, name
  if \.File~new(file)~exists then return "MAIL_KEY_MISSING no" name
  if .File~new(file)~length = 0 then return "MAIL_KEY_MISSING" name "is empty"
  if self~openToOthers(self~modeOf(file)) then return "MAIL_KEY_MODE" name "is readable by group or others"
  return ""

::method check
  expose secrets exitCode
  use strict arg mailCa = "", selector = ""
  sep = .File~separator
  if mailCa == "" then mailCa = secrets || sep || "mail-ca.pem"
  if selector == "" then selector = "cornerman"
  addr = self~class~MAIL_ADDRESS
  mailKey = secrets || sep || "mail.key"
  mailCrt = secrets || sep || "mail.crt"
  dkimKey = secrets || sep || "dkim.key"
  self~say("keys check" secrets "ca" mailCa "selector" selector)
  if \self~opensslReady then return self~stop("OPENSSL_MISSING openssl is not on PATH")
  do pair over .array~of(.array~of(mailKey, "mail.key"), .array~of(dkimKey, "dkim.key"))
    why = self~keyFileProblem(pair[1], pair[2])
    if why <> "" then do
      x = self~refuse(why)
      if why~word(1) == "MAIL_KEY_MODE" then self~say("chmod 600" pair[1])
      return exitCode
    end
  end
  if \.File~new(mailCrt)~exists then return self~refuse("MAIL_CERT_MISSING no mail.crt")
  if \.File~new(mailCa)~exists then return self~refuse("MAIL_CA_MISSING no" mailCa)
  do pair over .array~of(.array~of(mailKey, "mail.key"), .array~of(dkimKey, "dkim.key"))
    labels = self~pemLabels(pair[1])
    if labels \== .nil then if self~encryptedLabels(labels) then return self~refuse("KEY_ENCRYPTED" pair[2] "is encrypted; Cornerman reads it without a passphrase")
  end
  labels = self~pemLabels(mailCrt)
  cert = .nil
  if labels \== .nil then if labels~index("CERTIFICATE") \== .nil then cert = self~certInfo(mailCrt, 1)
  if cert == .nil then return self~refuse("MAIL_CERT_INVALID mail.crt is not a PEM certificate")
  if \cert~OK then return self~refuse("MAIL_CERT_INVALID mail.crt is not a PEM certificate")
  mk = self~keyInfo(mailKey, .array~new)
  if mk~PUB == "" then return self~refuse("MAIL_KEY_INVALID mail.key is not a PEM private key")
  if mk~PUB \== cert~PUB then return self~refuse("MAIL_KEY_MISMATCH mail.key does not belong to mail.crt")
  if cert~PURPOSES~index("emailProtection") == .nil then return self~refuse("MAIL_CERT_PURPOSE mail.crt is not for e-mail protection (purposes" (cert~PURPOSES~makeString("L", " ") "any")~word(1) || ")")
  if cert~EMAILS~index(addr) == .nil then return self~refuse("MAIL_CERT_ADDRESS mail.crt is not for" addr)
  if cert~EXPIRED then return self~refuse("MAIL_CERT_EXPIRED mail.crt expired" cert~NOTAFTER~left(10))
  x = self~sh("openssl verify -CAfile" self~q(mailCa) "-purpose smimesign" self~q(mailCrt) "2>/dev/null")
  if self~lastRc <> 0 then return self~refuse("MAIL_CERT_CHAIN mail.crt does not verify against" mailCa "for S/MIME signing")
  dk = self~keyInfo(dkimKey, .array~new)
  if dk~PUB == "" then return self~refuse("DKIM_KEY_WEAK dkim.key is not a PEM private key")
  if dk~PUB == mk~PUB then return self~refuse("DKIM_KEY_REUSED dkim.key is mail.key's key; DKIM needs a key of its own")
  if dk~ALG \== "RSA" | dk~BITS < 2048 then return self~refuse("DKIM_KEY_WEAK dkim.key is" dk~ALG dk~BITS || "; DKIM needs RSA of 2048 bits or more")
  self~say("keys check OK")
  self~say("mail.crt" addr "not after" self~notAfterText(cert))
  if cert~DAYS < 30 then self~say("WARN EXPIRES_SOON" cert~DAYS)
  pem = self~sh("openssl pkey -in" self~q(dkimKey) "-passin pass: -pubout 2>/dev/null")
  b64 = ""
  do l over pem
    if l~left(5) \== "-----" then b64 = b64 || l~strip
  end
  domain = addr~substr(addr~pos("@") + 1)
  self~say("publish this DNS record:")
  self~say(selector || "._domainkey." || domain "TXT")
  self~say('"v=DKIM1; k=rsa; p=' || b64 || '"')
  return exitCode
