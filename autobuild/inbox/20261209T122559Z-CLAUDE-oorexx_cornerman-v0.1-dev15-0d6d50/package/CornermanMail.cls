/* CornermanMail.cls -- dev14: sign-in mail through the estate SMTP Secure
 * Stack, in the same process (the same RexxOS MI) as Cornerman.
 *
 *  Architecture: Tom Dyer (8 Dec 2026 23:25: mail should work; it needs to be
 *                on a RexxOS MI. The SMTP stack runs in the same MI as
 *                Cornerman; the sender is cornerman@rasenfalcon.com; a sign-in
 *                mail is classified GLOBAL, link only).
 *  Code:         Claude (Opus 5.5), 2026-12-09.
 *  SMTP stack:   oorexx_smtp_secure_stack_v0.1-dev7.8, ChatGPT. Cornerman
 *                composes it as its own tests/test_secured_submission.rex does.
 *  Expectations: tests/mail/expected.txt ML01-ML11 (REQ-00008883).
 *
 *  CmSmimeSigner   S/MIME (CMS, detached) signing through Foreign Runtime and
 *                  OpenSSL 3 (bridge/cornerman_smime_sign.bridge.json). The
 *                  stack only verifies; nothing else in the estate signs.
 *                  mail.key is read once into an OpenSSL key handle and its
 *                  text is not kept, printed, logged or written.
 *  CmMailDrafts    the server-owned draft provider: one draft per mail, owned
 *                  by principal CORNERMAN, revision 1, classified GLOBAL in the
 *                  zone book the SMTP zone gate uses.
 *  CmSmtpMailer    the mailer ShSignin calls: build, sign, draft, classify,
 *                  submit through the stack's protected ingress (SEND), and
 *                  answer .true only once the stack has durably spooled it.
 *  CmMailRelay     the outbound composition of SmtpInternetRelay, part for
 *                  part, with the MX resolver passed in (SmtpInternetRelay
 *                  builds its DNS inside its constructor; production passes
 *                  the stack's SmtpMxDns, as SmtpInternetRelay does).
 */

::class CmSmimeSigner public
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"
::attribute subject get        /* the certificate's email, for health */
::attribute problem get

::method init
  expose library cert key subject problem
  use strict arg keyFile, certFile, bridgeFile, signerEmail
  library = .nil
  cert = .nil
  key = .nil
  subject = ""
  problem = ""
  signal on any name broken
  library = .foreign~load(bridgeFile)
  certText = self~readAll(certFile)
  cert = self~pemObject("pem_x509", certText)
  if cert == .nil then do
    problem = "MAIL_CERT_INVALID mail.crt is not a PEM certificate"
    return
  end
  keyText = self~readAll(keyFile)
  key = self~pemObject("pem_key", keyText)
  keyText = ""
  if key == .nil then do
    problem = "MAIL_KEY_INVALID mail.key is not a PEM private key"
    return
  end
  if library~check_key(cert, key) <> 1 then do
    problem = "MAIL_KEY_MISMATCH mail.key does not belong to mail.crt"
    return
  end
  subject = signerEmail
  return
broken:
  c = condition("O")
  problem = "MAIL_SIGNER_UNAVAILABLE" c~message
  return

::method ok
  expose problem
  return problem = ""

::method readAll
  use strict arg file
  s = .stream~new(file)
  s~open("read binary")
  text = s~charIn(1, s~chars)
  s~close
  return text

::method pemObject
  /* a PEM object (certificate or key) from text, through a memory BIO */
  expose library
  use strict arg fn, text
  method = library~bio_s_mem
  bio = library~bio_new(method)
  if bio == .nil then return .nil
  if library~bio_write(bio, text, text~length) <> text~length then do
    bio~close
    return .nil
  end
  obj = library~send(fn, bio, .nil, .nil, .nil)
  bio~close
  return obj

::method sign
  /* the MIME entity (headers, blank line, body; CRLF) signed as a detached
     multipart/signed message; .nil when OpenSSL refuses */
  expose library cert key
  use strict arg entity
  /* CMS_STREAM 0x1000 | CMS_BINARY 0x80 | CMS_DETACHED 0x40 = 4288 (the
     entity is already canonical CRLF); writing adds CMS_CRLFEOL 0x800. With
     CMS_STREAM, CMS_sign only prepares and SMIME_write_CMS signs while it
     writes from the data BIO (OpenSSL's documented streaming form). Measured
     8 Dec 2026: every non-streaming form crashed inside SMIME_write_CMS. */
  signal on any name failed
  res = .array~new
  library~clear_error
  data = self~memBio(entity, res)
  cms = library~cms_sign(cert, key, .nil, data, 4288)
  if cms == .nil then signal failed
  res~append(cms)
  data2 = self~memBio(entity, res)
  out = library~bio_new(library~bio_s_mem)
  res~append(out)
  if library~smime_write(out, cms, data2, 4288 + 2048) <> 1 then signal failed
  n = library~bio_ctrl(out, 10, 0, .nil)
  buf = .foreign~buffer(n)
  res~append(buf)
  got = library~bio_read(out, buf, n)
  if got <> n then signal failed
  signed = buf~getBytes(0, n)
  self~closeAll(res)
  /* OpenSSL leaves some bare LF line ends (measured 9 Dec 2026) and DKIM on
     the relay requires CRLF throughout. The signed entity is already CRLF,
     so only bare LFs change and the signature still verifies (ML02). */
  return signed~changeStr("0d0a"x, "0a"x)~changeStr("0a"x, "0d0a"x)
failed:
  self~closeAll(res)
  return .nil

::method memBio
  expose library
  use strict arg text, res
  b = library~bio_new(library~bio_s_mem)
  res~append(b)
  if library~bio_write(b, text, text~length) <> text~length then raise syntax 88.900 array("BIO write")
  return b

::method closeAll
  use strict arg res
  do i = res~items to 1 by -1
    self~safeClose(res[i])
  end
  return

::method safeClose
  use strict arg item
  signal on any name done
  item~close
done:
  return

::method close
  expose library cert key
  signal on any name done
  if key \== .nil then key~close
  if cert \== .nil then cert~close
  if library \== .nil then library~close
done:
  key = .nil
  cert = .nil
  library = .nil
  return

::requires "foreign.cls"

/* ---------------------------------------------------------------------- */
::class CmMailDrafts public
/* The server-owned draft provider the stack's protected SUBMITDRAFT reads
   (ML04): one draft per mail, owner CORNERMAN, revision 1, classified GLOBAL
   (Tom Dyer, 8 Dec 2026: a sign-in mail is GLOBAL, link only). */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"
::constant OWNER "CORNERMAN"
::constant REVISION "1"
::attribute zoneBook get

::method init
  expose zoneBook drafts refs
  use strict arg zoneBook
  drafts = .table~new
  refs = .table~new

::method put
  expose zoneBook drafts refs
  use strict arg id, message
  ref = .SmtpZoneDraftRef~new("DRAFT:" || self~OWNER || ":" || id || ":" || self~REVISION, .SmtpZoneDraftIdentity~digest(message))
  drafts[id] = message
  refs[id] = ref
  zoneBook~putPolicy(.StorageZonePolicy~new(ref~objectId, ref~digest, "GLOBAL", "Cornerman sign-in mail, link only (Tom Dyer, 8 Dec 2026)"))
  return ref

::method zoneReferenceFor
  expose refs
  use strict arg principal, draftId, revision
  if principal \== self~OWNER | revision \== self~REVISION then return .nil
  if \refs~hasIndex(draftId) then return .nil
  return refs[draftId]

::method loadFor
  expose drafts
  use strict arg principal, draftId, revision
  if self~zoneReferenceFor(principal, draftId, revision) == .nil then return .SmtpResult~failure("DRAFT_NOT_AVAILABLE")
  return .SmtpResult~success(drafts[draftId])

::method replace
  /* test seam for ML04: the bytes change after classification */
  expose drafts
  use strict arg id, message
  drafts[id] = message
  return

/* ---------------------------------------------------------------------- */
::class CmMailIdentity public
/* Principal CORNERMAN is cornerman@rasenfalcon.com and may send only as that
   address, From and envelope alike (Tom Dyer, 8 Dec 2026). */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"
::constant ADDRESS "cornerman@rasenfalcon.com"
::method certificateIdentityFor
  use strict arg principal
  if principal = "CORNERMAN" then return self~ADDRESS
  return .nil
::method allowsSender
  use strict arg principal, headerFrom, reversePath
  return principal = "CORNERMAN" & headerFrom~caselessEquals(self~ADDRESS) & reversePath~caselessEquals(self~ADDRESS)

/* ---------------------------------------------------------------------- */
::class CmMailZoneAuthority public
/* The zone authority the stack's ApplicationAuthorization and public zone
   gate share: Cornerman's zone book, this node's footprint, and the
   deployment's route attestation for DNS and MX (injected; none means the
   gate fails closed). */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"

::method init
  expose zoneFile routes
  use strict arg zoneFile, routes

::method zoneBook
  expose zoneFile
  return zoneFile~book

::method footprint
  expose zoneFile
  t = zoneFile~this
  return .array~of(t~NODE, t~PROVIDER, t~WORKSPACE)

::method contextFor
  expose zoneFile drafts
  use strict arg credential, principal, domain, door, action, target, methodName, args
  t = zoneFile~this
  node = t~NODE
  e = .directory~new
  now = .DateTime~new
  e["VERIFIED"] = .true
  e["FROM"] = now - .TimeSpan~new(0, 0, 0, 5)
  e["UNTIL"] = now + .TimeSpan~new(0, 0, 0, 5)
  e["PRINCIPAL"] = principal
  e["DOMAIN"] = domain
  e["FRONT_DOOR"] = door
  e["ACTION"] = action
  e["OBJECT_ID"] = target~alchemyObjectId
  e["METHOD"] = methodName
  e["REVISION"] = "1"
  e["WORKGROUP"] = "WORKGROUP:MAIL"
  e["PROFILE"] = "PROFILE:MAIL"
  /* Cornerman calls the SMTP surface in the same process: ingress and
     execution are this node */
  e["INGRESS_ENDPOINT"] = node
  e["EXECUTION_ENDPOINT"] = node
  e["INGRESS_FOOTPRINT"] = self~footprint
  e["EXECUTION_FOOTPRINT"] = self~footprint
  e["FORWARD_ROUTE"] = .array~of(node, t~ROUTE, node)
  e["REVERSE_ROUTE"] = .array~of(node, t~ROUTE, node)
  e["DATA"] = .array~new
  if var("drafts") then if drafts \== .nil then if args~items >= 2 then do
    ref = drafts~zoneReferenceFor(principal, args[1], args[2])
    if ref \== .nil then do
      r = .directory~new
      r["REF"] = ref
      r["SOURCE_ENDPOINT"] = node
      r["SOURCE_FOOTPRINT"] = self~footprint
      r["FORWARD_ROUTE"] = .array~of(node, t~ROUTE, node)
      r["REVERSE_ROUTE"] = .array~of(node, t~ROUTE, node)
      e["DATA"]~append(r)
    end
  end
  return e

::method "DRAFTS="
  expose drafts
  use strict arg drafts

::method publicDnsEvidence
  expose routes
  use strict arg ref, recipient
  if routes == .nil then return .nil
  return routes~dnsEvidence(ref, recipient)

::method publicMxEvidence
  expose routes
  use strict arg ref, host, port, recipients
  if routes == .nil then return .nil
  return routes~mxEvidence(ref, host, port, recipients)

::method publicEvidenceCurrent
  expose routes
  use strict arg evidence
  if routes == .nil then return .false
  return routes~current(evidence)

/* ---------------------------------------------------------------------- */
::class CmMailRelay public
/* SmtpInternetRelay's composition, part for part and in the same order, with
   the MX DNS and port passed in: SmtpInternetRelay builds SmtpMxDns inside its
   constructor, which leaves no way to dispatch to a pinned test MX. Production
   passes .nil for dns (SmtpMxDns, as SmtpInternetRelay) and port 25. */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"
::attribute dispatcher get
::attribute store get

::method init
  expose dispatcher tls store dkimCrypto dns fence
  use strict arg service, store, heloName, publicCaBundle, dkimDomain, dkimSel, dkimKeyFile, bridgeDirectory, dnsArg = .nil, socketConnector = .nil, port = 25
  if service == .nil | store == .nil then raise syntax 88.900 array("SMTP durable service required")
  if publicCaBundle = "" | dkimKeyFile = "" | bridgeDirectory = "" then raise syntax 88.900 array("Explicit outbound CA and DKIM secret required")
  if \.File~new(publicCaBundle)~exists | \.File~new(dkimKeyFile)~exists then raise syntax 88.900 array("Outbound TLS/DKIM file absent")
  zoneGate = store~publicZoneGate
  if zoneGate == .nil then raise syntax 88.900 array("Public SMTP requires shared zonal store admission")
  config = .SecureSocketClientConfig~new
  config~caFile = publicCaBundle
  config~bridgeDirectory = bridgeDirectory
  config~verifyPeer = .true
  config~readTimeout = 300
  config~writeTimeout = 300
  tls = .OpenSslSecureSocketClientProvider~new(config)
  if \tls~available then raise syntax 88.900 array("Outbound TLS provider unavailable")
  if socketConnector == .nil then socketConnector = .SmtpNativeTcpConnector~new
  plain = .RxSockStartTlsSmtpRelayTransport~new(tls, socketConnector)
  .SmtpCryptoProfile~requireAcceleration
  dkimCrypto = .SmtpCryptoDkimProvider~new(bridgeDirectory || "/openssl_dkim.bridge.json")
  signer = .SmtpDkimSigner~new(dkimDomain, dkimSel, dkimKeyFile, dkimCrypto)
  signedHop = .SmtpDkimRelayTransport~new(signer, plain)
  transport = .MxFailoverSmtpRelayTransport~new(.SmtpZonedHopTransport~new(zoneGate, signedHop))
  dns = dnsArg
  if dns == .nil then dns = .SmtpMxDns~new(bridgeDirectory)
  resolver = .DnsSmtpNextHopResolver~new(heloName, dns, port)
  fence = .SmtpLocalSpoolFence~new(store~dispatchFenceRoot, bridgeDirectory)
  dispatcher = .SmtpOutboundDispatcher~new(service, store, resolver, transport, .nil, fence, zoneGate)

::method tick
  /* single owning worker; as SmtpInternetRelay~tick */
  expose dispatcher store
  use strict arg limit = 100, now = (.DateTime~new)
  results = .directory~new
  do id over store~spoolIds
    if results~items >= limit then leave
    r = store~loadSpool(id)
    if \r~ok then iterate
    if wordpos(r~value~state, "PENDING DEFERRED DISPATCHING UNCERTAIN") = 0 then iterate
    outcome = dispatcher~dispatch(id, .true, now)
    if outcome~code = "NOT_DUE" then iterate
    if outcome~code = "UNCERTAIN" & r~value~state = "UNCERTAIN" then iterate
    results[id] = outcome~code
  end
  return results

::method close
  expose tls dkimCrypto dns fence
  if fence \== .nil then fence~close
  if tls \== .nil then tls~close
  if dkimCrypto \== .nil then dkimCrypto~close
  fence = .nil
  tls = .nil
  dkimCrypto = .nil
  return

/* ---------------------------------------------------------------------- */
::class CmSmtpMailer public
/* The mailer ShSignin calls: send(to, subject, text) answers .true only when
   the stack has durably spooled the mail (ML06). */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"
::constant SENDER "cornerman@rasenfalcon.com"
::attribute mode get              /* SMTP or UNAVAILABLE */
::attribute problem get
::attribute lastCode get
::attribute lastSpool get
::attribute subject get           /* the signer's certificate email */
::attribute relay get             /* the owning worker's relay, for ticks */
::attribute drafts get
::attribute lastId get
::attribute log                   /* an oorexx_logging logger (CmMail~attachLog) */

::method init
  expose mode problem lastCode lastSpool lastId subject log signer drafts ingress relay authConfig
  use strict arg mode, problem = "", signer = .nil, drafts = .nil, ingress = .nil, relay = .nil, authConfig = .nil
  log = .nil
  lastCode = ""
  lastSpool = ""
  lastId = ""
  subject = ""
  if signer \== .nil then subject = signer~subject

::method unavailable class
  use strict arg problem, cfg = .nil
  m = self~new("UNAVAILABLE", problem)
  if cfg \== .nil then .CmMail~attachLog(m, cfg)
  m~note("mail: not started:" problem)
  return m

::method note
  expose log
  use strict arg text
  if log \== .nil then log~log(.Log~INFO, text)
  return

::method send
  expose mode problem lastCode lastSpool lastId signer drafts ingress
  use strict arg to, subjectLine, text
  lastSpool = ""
  if mode \== "SMTP" then do
    lastCode = "MAIL_UNAVAILABLE"
    self~note("mail: refused MAIL_UNAVAILABLE" problem~word(1))
    return .false
  end
  id = "M" || .CmMail~randomHex(16)
  lastId = id
  crlf = "0d0a"x
  body = text~changeStr(crlf, "0a"x)~changeStr("0a"x, crlf)
  if body~right(2) \== crlf then body = body || crlf
  entity = "Content-Type: text/plain; charset=utf-8" || crlf || "Content-Transfer-Encoding: 7bit" || crlf || crlf || body
  signed = signer~sign(entity)
  if signed == .nil then do
    lastCode = "MAIL_SIGN_FAILED"
    self~note("mail:" id "refused MAIL_SIGN_FAILED")
    return .false
  end
  head = "From: " || self~SENDER || crlf || "To: " || to || crlf || "Subject: " || subjectLine || crlf || "Date: " || .CmMail~rfcDate || crlf || "Message-ID: <" || id || "@rasenfalcon.com>" || crlf
  env = .SmtpEnvelope~new("<" || self~SENDER || ">")
  env~addRecipient("<" || to || ">")
  message = .SmtpMessage~new(env, head || signed)
  x = drafts~put(id, message)
  self~note("mail:" id "submitted")
  return self~submit(id)

::method submit
  /* through the stack's protected ingress only (ML05) */
  expose lastCode lastSpool ingress
  use strict arg id
  detail = .table~new
  detail["draftId"] = id
  detail["revision"] = .CmMailDrafts~REVISION
  r = ingress[1]~send(ingress[2], detail)
  if \r~ok then do
    lastCode = r~code
    self~note("mail:" id "refused" r~code)
    return .false
  end
  if r~value["ok"] \== .true then do
    lastCode = r~value["code"]
    self~note("mail:" id "refused" lastCode)
    return .false
  end
  lastCode = r~value["code"]
  lastSpool = r~value["spoolId"]
  self~note("mail:" id "spooled" lastSpool lastCode)
  return .true

::method tick
  /* the owning worker's turn: dispatch due spool entries (ML07, ML10) */
  expose relay
  if relay == .nil then return .directory~new
  out = relay~tick
  do id over out~allIndexes
    self~note("mail: spool" id "dispatched" out[id])
  end
  return out

::method stopSending
  /* operator off switch: revoke Cornerman's MAIL_SEND method binding */
  expose authConfig
  use strict arg who = "OPERATOR"
  if authConfig == .nil then return .false
  r = authConfig~revokeRole("CORNERMAN-MAIL", .DateTime~new, "SERVICE")
  self~note("mail: MAIL_SEND binding revoked by" who)
  return r

::method close
  expose relay signer
  if relay \== .nil then relay~close
  if signer \== .nil then signer~close
  return

/* ---------------------------------------------------------------------- */
::class CmMail public
/* Start: check the kit, then compose the stack as its own
   tests/test_secured_submission.rex does. Answers a CmSmtpMailer (SMTP, or
   UNAVAILABLE with the reason). */
::constant module_version "0.1-dev14"
::constant module_lastChanged "2026-12-09"

::method attachLog class
  /* the mailer's own oorexx_logging service: <logs>/cornerman-mail.log */
  use strict arg mailer, cfg
  sep = .File~separator
  logDir = cfg~LOGS
  if logDir == .nil then return
  address system "mkdir -p '"logDir"'"
  svc = .LogService~new("cornerman-mail")
  target = .FactGuardProgressTarget~new("file", logDir || sep || "cornerman-mail.log", .false)
  svc~addTarget(target)
  svc~addRule(.LogRule~new("cm-mail", "cornerman-mail", mailer~class~id~upper, "NOTE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  mailer~log = svc~loggerFor(mailer, "NOTE")
  return

::method randomHex class
  use strict arg n
  return .ShKeyVault~newMasterHex~left(n)

::method rfcDate class
  d = .DateTime~new~toTimeZone(0)
  days = "Mon Tue Wed Thu Fri Sat Sun"
  months = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"
  return days~word(d~weekDay) || ", " || d~day~right(2, 0) || " " || months~word(d~month) || " " || d~year || " " || d~hours~right(2, 0) || ":" || d~minutes~right(2, 0) || ":" || d~seconds~right(2, 0) || " +0000"

::method keyMode class
  /* "" when the file may be used; else a reason (ML03) */
  use strict arg file, name
  if \.File~new(file)~exists then return "MAIL_KEY_MISSING no" name
  if .File~new(file)~length = 0 then return "MAIL_KEY_MISSING" name "is empty"
  out = .array~new
  address system 'stat -c %a "'file'"' with output using (out) error using (.array~new)
  if out~items = 0 then return "MAIL_KEY_MODE the mode of" name "cannot be read"
  if out[1]~strip~right(2) \== "00" then return "MAIL_KEY_MODE" name "is readable by group or others; chmod 600 it"
  return ""

::method start class
  use strict arg cfg, estate = .nil
  sep = .File~separator
  secrets = cfg~SECRETS
  mailKey = secrets || sep || "mail.key"
  mailCrt = secrets || sep || "mail.crt"
  dkimKey = secrets || sep || "dkim.key"
  do pair over .array~of(.array~of(mailKey, "mail.key"), .array~of(dkimKey, "dkim.key"))
    why = self~keyMode(pair[1], pair[2])
    if why <> "" then return .CmSmtpMailer~unavailable(why, cfg)
  end
  if \.File~new(mailCrt)~exists then return .CmSmtpMailer~unavailable("MAIL_CERT_MISSING no mail.crt", cfg)
  smimeCaFile = cfg~MAILCA
  if smimeCaFile == .nil then smimeCaFile = secrets || sep || "mail-ca.pem"
  if \.File~new(smimeCaFile)~exists then return .CmSmtpMailer~unavailable("MAIL_CA_MISSING no estate S/MIME CA file", cfg)
  zoneFile = .CmZoneFile~new(secrets || sep || "zone.book", secrets || sep || "zone.key")
  if \zoneFile~ok then return .CmSmtpMailer~unavailable("MAIL_ZONE_UNAVAILABLE" zoneFile~problem, cfg)
  if estate == .nil then return .CmSmtpMailer~unavailable("MAIL_ESTATE_UNWIRED the MI's LDAP principal, EMAIL_SEND authority, egress policy and route attestation are not wired", cfg)
  smtpBridge = cfg~MAILBRIDGE
  if smtpBridge == .nil then smtpBridge = value("RF_SMTP_BRIDGE_DIR", , "ENVIRONMENT")
  publicCa = cfg~MAILPUBLICCA
  if publicCa == .nil then publicCa = "/etc/ssl/certs/ca-certificates.crt"
  helo = cfg~MAILEHLO
  if helo == .nil then helo = cfg~NODE || ".rasenfalcon.com"
  selector = cfg~DKIMSELECTOR
  if selector == .nil then selector = "cornerman"
  root = cfg~ROOT || sep || "mail"
  ownBridge = filespec("location", .context~package~name) || "bridge" || sep || "cornerman_smime_sign.bridge.json"
  signal on any name broken
  signer = .CmSmimeSigner~new(mailKey, mailCrt, ownBridge, .CmMailIdentity~ADDRESS)
  if \signer~ok then return .CmSmtpMailer~unavailable(signer~problem, cfg)
  countries = "GLOBAL"
  if zoneFile~this~ZONE = "UKEU" then countries = .StorageZoneCountries~euUk
  zoneAuth = .CmMailZoneAuthority~new(zoneFile, estate~routes)
  drafts = .CmMailDrafts~new(zoneFile~book)
  zoneAuth~drafts = drafts
  zoneGate = .SmtpPublicZoneGate~new(zoneAuth, zoneAuth~footprint)
  address system "mkdir -p '"root"'"
  store = .StorageFabricSmtpStore~new(root, .StorageCatalogue~new, "cornerman-mail", "smtp-mail", root || sep || "catalogue.tsv", zoneGate)
  delivery = .StorageFabricSmtpDeliveryProvider~new(store, .array~new)
  verifier = .OpenSslSmimeMessageSignatureVerifier~new(smimeCaFile, , , smtpBridge || "/openssl_smime.bridge.json")
  svc = .SmtpSecuredServiceFactory~create(estate~roleSource, estate~permission, .CmMailIdentity~new, verifier, delivery, estate~inspector)
  earlier = .DateTime~new - .TimeSpan~new(0, 0, 0, 0, 2)
  authCfg = .AuthorizationConfiguration~new("MAIL", "1", "SERVICE", "SERVICE", earlier, .nil, .nil, zoneAuth)
  authCfg~defineDomain("SMTP:MAIL", countries)
  authCfg~allowSurface("SMTP:MAIL", "SMTPSECUREDMAILSURFACE", "SUBMITDRAFT")
  authCfg~defineRole("MAIL_SEND", "1", "Cornerman submits its own signed sign-in mail", countries)
  authCfg~grant("MAIL_SEND", "SEND", 100, "ALLOW", "SMTPSECUREDMAILSURFACE", "SUBMITDRAFT", "SMTP:MAIL")
  authCfg~entryRule("SMTP:MAIL", "MAIL:ACTIVE", 100, "ALLOW")
  authCfg~action("SMTP:MAIL", "wire", "SEND", "MAIL", "SUBMITDRAFT", .array~of("draftId", "revision"))
  authCfg~seal
  if \authCfg~bindRole("CORNERMAN-MAIL", "CORNERMAN", "MAIL_SEND", "SMTP:MAIL", earlier, .nil, "SERVICE", countries) then return .CmSmtpMailer~unavailable("MAIL_ROLE_UNBOUND", cfg)
  /* the gateway is a package of its own that holds only the ingress: the
     stack locks every gateway package under a DENY Security Manager, so it
     must not be Cornerman's own code */
  gatewayPkg = .Package~new("CornermanMailGateway", .array~of("::class CmMailGateway public", "::method send", "  use strict arg ingress, detail", "  return ingress~invoke('SEND', detail)"))
  dispatch = .SmtpApplicationAuthorization~start(authCfg, estate~auth, svc, drafts, estate~sealer, estate~capAuthority, estate~resolverFactory, estate~ring, estate~accessAuthority, estate~permissionAuthority, .array~of(gatewayPkg), zoneGate)
  ingress = dispatch~session(estate~credential, "wire")
  if ingress == .nil then return .CmSmtpMailer~unavailable("MAIL_SESSION_REFUSED", cfg)
  gateway = gatewayPkg~findClass("CmMailGateway")~new
  port = estate~mxPort
  if port == .nil then port = 25
  relay = .CmMailRelay~new(svc, store, helo, publicCa, "rasenfalcon.com", selector, dkimKey, smtpBridge, estate~dns, estate~connector, port)
  m = .CmSmtpMailer~new("SMTP", "", signer, drafts, .array~of(gateway, ingress), relay, authCfg)
  self~attachLog(m, cfg)
  m~note("mail: started SMTP sender" .CmMailIdentity~ADDRESS "zone" zoneFile~this~ZONE "ehlo" helo)
  return m
broken:
  c = condition("O")
  return .CmSmtpMailer~unavailable("MAIL_START_FAILED" c~message, cfg)

::requires "SmtpApplicationAuthorization.cls"
::requires "SmtpOutboundDispatcher.cls"
::requires "SmtpOpenSslSmimeVerifier.cls"
::requires "SmtpPublicZoneGate.cls"
::requires "SmtpMxRouting.cls"
::requires "SmtpDkimSigning.cls"
::requires "SmtpCryptoDkimProvider.cls"
::requires "SmtpCryptoProfile.cls"
::requires "SecureSocketOpenSslClient.cls"
::requires "SmtpLocalSpoolFence.cls"
::requires "SmtpSecuredSubmission.cls"
::requires "SmtpDurableDelivery.cls"
::requires "SleeperHoldVault.cls"
::requires "LoggingCore.cls"
::requires "FactGuardLog.cls"
::requires "CornermanZones.cls"
