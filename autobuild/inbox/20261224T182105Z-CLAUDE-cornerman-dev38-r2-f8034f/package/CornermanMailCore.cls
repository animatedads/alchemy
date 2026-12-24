/* CornermanMailCore.cls -- dev18: the part of Cornerman's mail that every mail mode needs, and nothing of
 * the SMTP stack.
 *
 *  Architecture: Tom Dyer (9 Dec 2026: everything runs on MIs; elements are wired through Queue Fabric; SMTP
 *                sits in its own MIs).
 *  Code:         Claude (Opus 5.5), 2026-12-09 (CmSmimeSigner, moved here unchanged from CornermanMail.cls);
 *                Claude (Fable 5.2), 2026-12-10 (CmMailKit; the move).
 *  Expectations: tests/submit/expected.txt RS01 (REQ-00009793).
 *
 *  CmSmimeSigner   S/MIME (CMS, detached) signing through Foreign Runtime and OpenSSL 3
 *                  (bridge/cornerman_smime_sign.bridge.json).  mail.key is read once into an OpenSSL key
 *                  handle and its text is not kept, printed, logged or written.
 *  CmMailKit       what CmMail (same-MI SMTP) and CmMailRemote (remote submission) share: the key-file
 *                  check, the RFC 5322 date, the MIME entity and header block of a sign-in mail, the mail log.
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

/* ---------------------------------------------------------------------- */
::class CmMailKit public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-10"
::constant SENDER "cornerman@rasenfalcon.com"

::method attachLog class
  /* the mailer's own oorexx_logging service: <logs>/cornerman-mail.log */
  use strict arg mailer, cfg
  sep = .File~separator
  logDir = cfg~LOGS
  if logDir == .nil then return
  fsOk = .CmFs~makeDirs(logDir)
  svc = .LogService~new("cornerman-mail")
  target = .FactGuardProgressTarget~new("file", logDir || sep || "cornerman-mail.log", .false)
  svc~addTarget(target)
  svc~addRule(.LogRule~new("cm-mail", "cornerman-mail", mailer~class~id~upper, "NOTE", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("file"), .nil))
  mailer~log = svc~loggerFor(mailer, "NOTE")
  return

::method rfcDate class
  d = .DateTime~new~toTimeZone(0)
  days = "Mon Tue Wed Thu Fri Sat Sun"
  months = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"
  return days~word(d~weekDay) || ", " || d~day~right(2, 0) || " " || months~word(d~month) || " " || d~year || " " || d~hours~right(2, 0) || ":" || d~minutes~right(2, 0) || ":" || d~seconds~right(2, 0)

::method keyMode class
  /* "" when the file may be used; else a reason (ML03) */
  use strict arg file, name
  if \.File~new(file)~exists then return "MAIL_KEY_MISSING no" name
  if .File~new(file)~length = 0 then return "MAIL_KEY_MISSING" name "is empty"
  m = .CmFs~modeOf(file)
  if m == "?" then return "MAIL_KEY_MODE the mode of" name "cannot be read"
  if m~right(2) \== "00" then return "MAIL_KEY_MODE" name "is readable by group or others; chmod 600 it"
  return ""

::method entityFor class
  /* the MIME entity of a plain-text mail, canonical CRLF, as CmSmtpMailer~send builds it */
  use strict arg text
  crlf = "0d0a"x
  body = text~changeStr(crlf, "0a"x)~changeStr("0a"x, crlf)
  if body~right(2) \== crlf then body = body || crlf
  return "Content-Type: text/plain; charset=utf-8" || crlf || "Content-Transfer-Encoding: 7bit" || crlf || crlf || body

::method headFor class
  /* the header block of a Cornerman mail, as CmSmtpMailer~send builds it */
  use strict arg to, subjectLine, id
  crlf = "0d0a"x
  return "From: " || self~SENDER || crlf || "To: " || to || crlf || "Subject: " || subjectLine || crlf || "Date: " || self~rfcDate || crlf || "Message-ID: <" || id || "@rasenfalcon.com>" || crlf

::requires "foreign.cls"
::requires "CornermanFs.cls"
::requires "LoggingCore.cls"
::requires "FactGuardLog.cls"
