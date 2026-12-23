/* CornermanMailSubmit.cls -- dev18: sign-in mail by remote submission to the SMTP MI.
 *
 *  Architecture: Tom Dyer (9 Dec 2026 14:06 and 14:10: everything runs on MIs; elements are wired through
 *                Queue Fabric; SMTP sits in its own MIs, not in Cornerman's).
 *  Contract:     oorexx_smtp_secure_stack_v0.1-dev7.9/MI_PLACEMENT.md, "Remote submission" (ChatGPT):
 *                Cornerman signs locally and keeps its private key.  The queue conveys an immutable draft
 *                reference and revision, a request ID and the exact digest.  Queue acceptance is not SMTP
 *                acceptance.  A durable admission receipt binds request ID and digest to one spool ID; a
 *                replay returns the original result; a conflict is denied.
 *  Code:         Claude (Fable 5.2), Cornerman chat, 2026-12-10.
 *  Expectations: tests/submit/expected.txt RS01-RS14 (REQ-00009793).
 *
 *  This file reaches no SMTP stack file (RS01): an MI that runs Cornerman with mail=REMOTE does not load the
 *  stack.  DKIM, MX routing, the spool and delivery belong to the SMTP MI.
 *
 *  CmMailRemote     start: check the kit (mail.key mode 600, mail.crt, a carrier), answer a CmRemoteMailer.
 *  CmRemoteMailer   the mailer ShSignin calls.  send: sign here, write one immutable draft file, put the
 *                   request in the durable outbox, hand it to the carrier, wait a short time for the receipt.
 *                   tick: read replies; send QUEUED requests again with the same request ID and digest.
 *  CmMailOutbox     one append-only record file per request; the last line is its state.
 *
 *  The carrier is any object with
 *      send(serviceName, request)   .true when the queue took the request (that is not SMTP acceptance)
 *      poll                         the next reply (a directory), or .nil
 *  The request:  type SMTP.SUBMIT, schema smtp.submit/1, requestId, draftId, revision, digest, label.
 *  A reply:      type SMTP.ACCEPTED | SMTP.DELIVERED | SMTP.REFUSED | SMTP.UNCERTAIN, requestId, and digest,
 *                spoolId and code where they apply.
 *  The draft file <drafts>/<draftId>.<revision>.draft, mode 600, written once:
 *      MAIL FROM:<sender> CRLF, RCPT TO:<recipient> CRLF, CRLF, then the signed RFC 5322 message.
 *  digest = SHA-256 of that file's bytes, lower-case hex.
 */

::class CmMailRemote public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"

::method start class
  use strict arg cfg, carrier = .nil
  sep = .File~separator
  secrets = cfg~SECRETS
  mailKey = secrets || sep || "mail.key"
  mailCrt = secrets || sep || "mail.crt"
  why = .CmMailKit~keyMode(mailKey, "mail.key")
  if why <> "" then return .CmRemoteMailer~unavailable(why, cfg)
  if \.File~new(mailCrt)~exists then return .CmRemoteMailer~unavailable("MAIL_CERT_MISSING no mail.crt", cfg)
  if carrier == .nil then return .CmRemoteMailer~unavailable("MAIL_CARRIER_UNWIRED no carrier to service SMTP.SUBMIT is wired in this MI", cfg)
  ownBridge = filespec("location", .context~package~name) || "bridge" || sep || "cornerman_smime_sign.bridge.json"
  signer = .CmSmimeSigner~new(mailKey, mailCrt, ownBridge, .CmMailKit~SENDER)
  if \signer~ok then do
    why = signer~problem
    signer~close
    return .CmRemoteMailer~unavailable(why, cfg)
  end
  root = cfg~ROOT || sep || "mail"
  draftDir = cfg~MAILDRAFTS
  if draftDir == .nil then draftDir = root || sep || "drafts"
  outboxDir = cfg~MAILOUTBOX
  if outboxDir == .nil then outboxDir = root || sep || "outbox"
  fsOk = .CmFs~makeDirs(draftDir)
  fsOk = .CmFs~makeDirs(outboxDir)
  waitSeconds = cfg~MAILWAIT
  if waitSeconds == .nil then waitSeconds = 3
  retrySeconds = cfg~MAILRETRY
  if retrySeconds == .nil then retrySeconds = 30
  if \datatype(waitSeconds, "N") | \datatype(retrySeconds, "N") then return .CmRemoteMailer~unavailable("MAIL_CONFIG mailwait and mailretry must be numbers of seconds", cfg)
  m = .CmRemoteMailer~new("REMOTE", "", signer, carrier, draftDir, outboxDir, waitSeconds, retrySeconds)
  .CmMailKit~attachLog(m, cfg)
  m~resume
  return m

/* ---------------------------------------------------------------------- */
::class CmRemoteMailer public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"
::constant SERVICE "SMTP.SUBMIT"
::constant SCHEMA "smtp.submit/1"
::constant REVISION "1"
::constant LABEL "GLOBAL"            /* Tom Dyer, 8 Dec 2026: a sign-in mail is GLOBAL, link only */
::attribute mode get                 /* REMOTE or UNAVAILABLE */
::attribute problem get
::attribute lastCode get
::attribute lastSpool get
::attribute lastId get               /* the draft id of the last send */
::attribute lastRequest get          /* its request id */
::attribute lastDigestProvider get   /* which crypto provider answered the last digest */
::attribute mismatches get           /* receipts refused as MAIL_RECEIPT_MISMATCH */
::attribute subject get              /* the signer's certificate email */
::attribute log                      /* an oorexx_logging logger (CmMailKit~attachLog) */
::attribute clock                    /* tests: an object answering now (seconds); .nil = the real clock */

::method init
  expose mode problem lastCode lastSpool lastId lastRequest lastDigestProvider mismatches subject log clock signer carrier draftDir outbox waitSeconds retrySeconds
  use strict arg mode, problem = "", signer = .nil, carrier = .nil, draftDir = "", outboxDir = "", waitSeconds = 3, retrySeconds = 30
  log = .nil
  clock = .nil
  lastCode = ""
  lastSpool = ""
  lastId = ""
  lastRequest = ""
  lastDigestProvider = ""
  mismatches = 0
  subject = ""
  outbox = .nil
  if signer \== .nil then subject = signer~subject
  if outboxDir \== "" then outbox = .CmMailOutbox~new(outboxDir)

::method unavailable class
  use strict arg problem, cfg = .nil
  m = self~new("UNAVAILABLE", problem)
  if cfg \== .nil then .CmMailKit~attachLog(m, cfg)
  m~note("mail: remote submission not started:" problem)
  return m

::method note
  expose log
  use strict arg text
  if log \== .nil then log~log(.Log~INFO, text)
  return

::method now private
  expose clock
  numeric digits 20
  if clock \== .nil then return clock~now
  return time("T")

::method resume
  /* after a restart: read the outbox back (RS08) */
  expose outbox
  if outbox == .nil then return 0
  n = outbox~load
  self~note("mail: outbox resumed" n "request(s):" outbox~countsLine)
  return n

::method send
  expose mode problem lastCode lastSpool lastId lastRequest lastDigestProvider signer draftDir outbox waitSeconds
  use strict arg to, subjectLine, text
  numeric digits 20
  lastSpool = ""
  lastRequest = ""
  if mode \== "REMOTE" then do
    lastCode = "MAIL_UNAVAILABLE"
    self~note("mail: refused MAIL_UNAVAILABLE" problem~word(1))
    return .false
  end
  crlf = "0d0a"x
  id = "M" || .ShKeyVault~randomHex(8)
  lastId = id
  signed = signer~sign(.CmMailKit~entityFor(text))
  if signed == .nil then do
    lastCode = "MAIL_SIGN_FAILED"
    self~note("mail:" id "refused MAIL_SIGN_FAILED")
    return .false
  end
  draft = "MAIL FROM:<" || .CmMailKit~SENDER || ">" || crlf || "RCPT TO:<" || to || ">" || crlf || crlf || .CmMailKit~headFor(to, subjectLine, id) || signed
  file = draftDir || .File~separator || id || "." || self~REVISION || ".draft"
  if \self~writeOnce(file, draft) then do
    lastCode = "MAIL_DRAFT_WRITE"
    self~note("mail:" id "refused MAIL_DRAFT_WRITE")
    return .false
  end
  hasher = .SHA256~new
  hasher~update(draft)
  sum = hasher~digest
  if sum~length = 32 then sum = sum~c2x
  sum = sum~lower
  lastDigestProvider = self~providerOfLastCrypto
  rid = "R" || .ShKeyVault~randomHex(12)
  lastRequest = rid
  /* durable before the carrier is called (RS05) */
  if \outbox~open(rid, id, self~REVISION, sum, self~now) then do
    lastCode = "MAIL_OUTBOX_WRITE"
    self~note("mail:" id "refused MAIL_OUTBOX_WRITE")
    return .false
  end
  self~transmit(rid)
  lastCode = "MAIL_QUEUED"
  deadline = self~now + waitSeconds
  do forever
    self~pump
    if outbox~stateOf(rid) \== "QUEUED" then leave
    if self~now >= deadline then leave
    call SysSleep 0.05
  end
  rec = outbox~record(rid)
  select
    when rec["state"] == "QUEUED" then return .true            /* in the outbox; tick carries on (RS10) */
    when rec["state"] == "ACCEPTED" | rec["state"] == "DELIVERED" then do
      lastCode = rec["code"]
      lastSpool = rec["spool"]
      return .true
    end
    otherwise do                                               /* REFUSED or UNCERTAIN */
      lastCode = rec["code"]
      return .false
    end
  end

::method providerOfLastCrypto private
  /* the provider that answered the last crypto call, from the broker's evidence; "" when there is none */
  signal on any name none
  ev = .RuntimeImplementationSwitch~broker~lastEvidence
  if ev == .nil then return ""
  return ev~providerId
none:
  return ""

::method writeOnce private
  /* an immutable draft: refused when the file already exists; mode 600 */
  use strict arg file, bytes
  if .File~new(file)~exists then return .false
  s = .stream~new(file)
  if s~open("write replace") \== "READY:" then return .false
  s~charout(bytes)
  s~close
  fsOk = .CmFs~setMode(file, "600")
  return .File~new(file)~length = bytes~length

::method transmit private
  /* hand one request to the carrier.  The carrier taking it is not SMTP acceptance (RS06). */
  expose carrier outbox
  use strict arg rid
  rec = outbox~record(rid)
  req = .directory~new
  req["type"] = self~SERVICE
  req["schema"] = self~SCHEMA
  req["requestId"] = rid
  req["draftId"] = rec["draftId"]
  req["revision"] = rec["revision"]
  req["digest"] = rec["digest"]
  req["label"] = self~LABEL
  n = outbox~attempt(rid, self~now)
  signal on any name carrierBroke
  taken = carrier~send(self~SERVICE, req)
  signal off any
  if taken == .true then self~note("mail:" rec["draftId"] "request" rid "attempt" n "taken by the queue")
  else self~note("mail:" rec["draftId"] "request" rid "attempt" n "not taken by the queue; it stays QUEUED")
  return
carrierBroke:
  self~note("mail:" rec["draftId"] "request" rid "attempt" n "MAIL_CARRIER_ERROR; it stays QUEUED")
  return

::method pump
  /* read every waiting reply */
  expose carrier
  n = 0
  signal on any name carrierBroke
  do forever
    m = carrier~poll
    if m == .nil then leave
    n += 1
    self~handle(m)
  end
  return n
carrierBroke:
  self~note("mail: MAIL_CARRIER_ERROR while reading replies")
  return n

::method handle private
  expose outbox mismatches
  use strict arg m
  rid = m["requestId"]
  kind = m["type"]
  if rid == .nil | kind == .nil then return
  rec = outbox~record(rid)
  if rec == .nil then do
    self~note("mail: MAIL_REPLY_UNKNOWN a reply for a request this outbox does not hold")
    return
  end
  was = rec["state"]
  if wordpos(was, "DELIVERED REFUSED UNCERTAIN") > 0 then return         /* final (RS09) */
  code = m["code"]
  if code == .nil then code = kind
  if m["digest"] \== .nil then if m["digest"] \== rec["digest"] then do   /* the receipt binds the digest (RS06) */
    mismatches += 1
    self~note("mail:" rec["draftId"] "request" rid "MAIL_RECEIPT_MISMATCH a reply names another digest; ignored")
    return
  end
  select
    when kind == "SMTP.ACCEPTED" then do
      spool = m["spoolId"]
      if m["digest"] == .nil | spool == .nil then do
        mismatches += 1
        self~note("mail:" rec["draftId"] "request" rid "MAIL_RECEIPT_MISMATCH a receipt without digest or spool id; ignored")
        return
      end
      if was == "ACCEPTED" then do
        if rec["spool"] \== spool then do
          mismatches += 1
          self~note("mail:" rec["draftId"] "request" rid "MAIL_RECEIPT_MISMATCH a second receipt names another spool id; ignored")
        end
        return
      end
      ok = outbox~move(rid, "ACCEPTED", code, spool, self~now)
      self~note("mail:" rec["draftId"] "request" rid "ACCEPTED spool" spool code)
    end
    when kind == "SMTP.DELIVERED" then do
      ok = outbox~move(rid, "DELIVERED", code, rec["spool"], self~now)
      self~note("mail:" rec["draftId"] "request" rid "DELIVERED" code)
    end
    when kind == "SMTP.REFUSED" then do
      ok = outbox~move(rid, "REFUSED", code, rec["spool"], self~now)
      self~note("mail:" rec["draftId"] "request" rid "REFUSED" code)
    end
    when kind == "SMTP.UNCERTAIN" then do
      ok = outbox~move(rid, "UNCERTAIN", code, rec["spool"], self~now)
      self~note("mail:" rec["draftId"] "request" rid "UNCERTAIN" code "- not sent again; the operator decides")
    end
    otherwise nop
  end
  return

::method tick
  /* the owning worker's turn: read replies, then send each QUEUED request that has waited the retry time
     again, with the same request ID and digest (RS07).  Answers a directory: request ID -> "RESENT". */
  expose mode outbox retrySeconds
  numeric digits 20
  out = .directory~new
  if mode \== "REMOTE" then return out
  self~pump
  t = self~now
  do rid over outbox~queued
    rec = outbox~record(rid)
    if rec["lastAttempt"] + retrySeconds <= t then do
      self~transmit(rid)
      out[rid] = "RESENT"
    end
  end
  return out

::method carrierName
  /* dev28 (SB01): the carrier's name for the status line; "" when it has none */
  expose carrier
  if carrier == .nil then return ""
  if \carrier~hasMethod("NAME") then return ""
  return carrier~name

::method statusOf
  expose outbox
  use strict arg rid
  if outbox == .nil then return ""
  return outbox~stateOf(rid)

::method outboxLine
  /* for health: counts only */
  expose outbox
  if outbox == .nil then return "none"
  return outbox~countsLine

::method stopSending
  /* operator off switch: this MI stops submitting; what the SMTP MI holds is its own to stop */
  expose mode problem
  use strict arg who = "OPERATOR"
  if mode \== "REMOTE" then return .false
  mode = "UNAVAILABLE"
  problem = "MAIL_STOPPED by" who
  self~note("mail: remote submission stopped by" who)
  return .true

::method close
  expose signer
  if signer \== .nil then signer~close
  return

/* ---------------------------------------------------------------------- */
::class CmMailOutbox public
/* One append-only record file per request, <dir>/<requestId>.rec, mode 600.  Each line:
       STATE|seconds|draftId|revision|digest|code|spoolId
   The first line opens the request as QUEUED; each attempt adds a QUEUED line; the last line is the state.
   Lines are only ever added, so a crash leaves a shorter file, never a rewritten one. */
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-10"

::method init
  expose dir recs
  use strict arg dir
  recs = .directory~new

::method fileOf private
  expose dir
  use strict arg rid
  return dir || .File~separator || rid || ".rec"

::method add private
  /* append one line; .true when it is on disk */
  use strict arg rid, line
  file = self~fileOf(rid)
  isNew = \.File~new(file)~exists
  s = .stream~new(file)
  if s~open("write append") \== "READY:" then return .false
  wrote = s~lineout(line)
  s~close
  if isNew then fsOk = .CmFs~setMode(file, "600")
  return wrote = 0

::method lineFor private
  use strict arg rec, at
  return rec["state"] || "|" || at || "|" || rec["draftId"] || "|" || rec["revision"] || "|" || rec["digest"] || "|" || rec["code"] || "|" || rec["spool"]

::method open
  expose recs
  use strict arg rid, draftId, revision, sum, at
  if recs~hasIndex(rid) then return .false
  rec = .directory~new
  rec["state"] = "QUEUED"; rec["draftId"] = draftId; rec["revision"] = revision; rec["digest"] = sum
  rec["code"] = "MAIL_QUEUED"; rec["spool"] = ""; rec["attempts"] = 0; rec["lastAttempt"] = at
  if \self~add(rid, self~lineFor(rec, at)) then return .false
  recs[rid] = rec
  return .true

::method attempt
  /* one more hand-over to the carrier: a QUEUED line; answers the attempt number */
  expose recs
  use strict arg rid, at
  rec = recs[rid]
  rec["attempts"] = rec["attempts"] + 1
  rec["lastAttempt"] = at
  ok = self~add(rid, self~lineFor(rec, at))
  return rec["attempts"]

::method move
  expose recs
  use strict arg rid, newState, code, spool, at
  rec = recs[rid]
  if spool == .nil then spool = ""
  rec["state"] = newState; rec["code"] = code; rec["spool"] = spool
  return self~add(rid, self~lineFor(rec, at))

::method record
  expose recs
  use strict arg rid
  if \recs~hasIndex(rid) then return .nil
  return recs[rid]

::method stateOf
  expose recs
  use strict arg rid
  if \recs~hasIndex(rid) then return ""
  return recs[rid]["state"]

::method queued
  /* request IDs still QUEUED, oldest attempt first */
  expose recs
  numeric digits 20
  list = .array~new
  do rid over recs~allIndexes~sort
    if recs[rid]["state"] == "QUEUED" then list~append(rid)
  end
  return list

::method countsLine
  expose recs
  n. = 0
  do rid over recs~allIndexes
    st = recs[rid]["state"]
    n.st += 1
  end
  return "queued=" || n.QUEUED "accepted=" || n.ACCEPTED "delivered=" || n.DELIVERED "refused=" || n.REFUSED "uncertain=" || n.UNCERTAIN

::method load
  /* read every record file back; answers how many requests it holds */
  expose dir recs
  numeric digits 20
  recs = .directory~new
  call SysFileTree dir || .File~separator || "*.rec", "found.", "FO"
  do i = 1 to found.0
    rid = filespec("name", found.i)
    rid = rid~left(rid~length - 4)
    s = .stream~new(found.i)
    if s~open("read") \== "READY:" then iterate
    rec = .nil
    opened = 0
    do while s~lines > 0
      parse value s~linein with st "|" at "|" draftId "|" revision "|" sum "|" code "|" spool
      if wordpos(st, "QUEUED ACCEPTED DELIVERED REFUSED UNCERTAIN") = 0 | \datatype(at, "N") | sum == "" then iterate   /* a torn last line */
      if rec == .nil then do
        rec = .directory~new
        rec["attempts"] = 0
        rec["lastAttempt"] = at
      end
      if st == "QUEUED" then do
        opened += 1
        if opened > 1 then rec["attempts"] = opened - 1
        rec["lastAttempt"] = at
      end
      rec["state"] = st; rec["draftId"] = draftId; rec["revision"] = revision; rec["digest"] = sum
      rec["code"] = code; rec["spool"] = spool
    end
    s~close
    if rec \== .nil then recs[rid] = rec
  end
  return recs~items

/* ---------------------------------------------------------------------- */
::class CmTestMailer public
/* dev28 (OB01-OB04), proposed by Claude, for testing a node that has no mail server yet (mail=OUTBOX).
   Each mail is one file <root>/testmail/NAME.txt, mode 600.  Nothing is sent to any network.
   Whoever can read the state root can read the sign-in link, so this is not for real users. */
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-22"
::constant KEEP 20
::attribute mode get              /* OUTBOX or UNAVAILABLE */
::attribute problem get
::attribute lastFile get
::attribute log

::method start class
  use strict arg cfg
  m = self~new(cfg~ROOT || .File~separator || "testmail")
  .CmMailKit~attachLog(m, cfg)
  if m~mode == "OUTBOX" then m~warn("mail: WARNING OUTBOX test mailer: mail is written to files under testmail and is not sent")
  else m~warn("mail: WARNING OUTBOX test mailer not started:" m~problem)
  return m

::method init
  expose dir mode problem lastFile log count
  use strict arg dir
  log = .nil
  lastFile = ""
  problem = ""
  count = 0
  mode = "OUTBOX"
  made = .CmFs~makeDirs(dir)
  if \.File~new(dir)~isDirectory then do
    mode = "UNAVAILABLE"
    problem = "MAIL_OUTBOX_DIR the testmail folder cannot be made"
    return
  end
  fsOk = .CmFs~setMode(dir, "700")

::method warn
  expose log
  use strict arg text
  if log \== .nil then log~log(.Log~WARN, text)
  return

::method send
  expose dir mode lastFile count
  use strict arg to, subjectLine, text
  if mode \== "OUTBOX" then return .false
  sep = .File~separator
  count = count + 1
  stamp = .DateTime~new~toTimeZone(0)
  name = stamp~year || stamp~month~right(2, 0) || stamp~day~right(2, 0) || "T" || stamp~hours~right(2, 0) || stamp~minutes~right(2, 0) || stamp~seconds~right(2, 0) || "-" || count~right(4, 0) || "-" || .ShKeyVault~randomHex(4) || ".txt"
  file = dir || sep || name
  s = .stream~new(file)
  if s~open("write replace") \== "READY:" then return .false
  body = "To: " || to || "0a"x || "Subject: " || subjectLine || "0a"x || "0a"x || text || "0a"x
  s~charout(body)
  s~close
  fsOk = .CmFs~setMode(file, "600")
  if .File~new(file)~length \= body~length then return .false
  lastFile = file
  self~prune
  self~warn("mail: OUTBOX wrote one mail to a file; it is not sent")
  return .true

::method prune private
  /* OB03: keep the newest KEEP files; names sort by time */
  expose dir
  names = .array~new
  do f over .File~new(dir)~list
    if f~right(4) == ".txt" then names~append(f)
  end
  names = names~sort
  do i = 1 to names~items - self~KEEP
    x = .File~new(dir || .File~separator || names[i])~delete
  end
  return

::requires "CornermanMailCore.cls"
::requires "SleeperHoldVault.cls"
::requires "CornermanCrypto.cls"   /* the broker's evidence: which provider answered the digest (RS12) */
::requires "crypto.cls"
