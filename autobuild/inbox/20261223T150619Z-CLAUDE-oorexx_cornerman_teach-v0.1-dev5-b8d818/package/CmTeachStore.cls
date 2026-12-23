/* CmTeachStore.cls -- Cornerman Teach, the server side: pairing, receive and seal, erase, the journal.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026. Package oorexx_cornerman_teach v0.1-dev2.
 * Design: sphere cornerman-teach (ct.offline, ct.policy, ct.lessons); expectations SR01-SR08, PR01-PR04
 * (posted on lane cornerman-teach, REQ-00013235) and the sealed TT06-TT09, TT20, TT32, TT33, TT35.
 *
 * Layout under root (directories rwx------, files rw-------, made through CmFs, no shell):
 *   master.key                     256-bit master key, 64 hex digits (as ShKeyVault keeps its own)
 *   codes/SHA256(code)             a pairing code: account, profile, expiry; only the code's hash is kept
 *   devices/DEVICEID               a paired device: account, public key, SHA-256 of its token, revoked
 *   agents/SHA256(token)           an agent's scoped token: account, kinds, sites, hosts
 *   tenants/T/lessons/ID           one lesson, sealed box: its own key, digest salt, versions, state
 *   tenants/T/journal              append-only, hash-chained; digests salted per lesson, never content
 * T is the first 32 hex of SHA-256 of the account. A lesson's key and salt live in its own box, wrapped
 * by the master key; erasing the lesson deletes the box, so its content and the link from the journal's
 * salted digests to it go together (the Record rule, cpd.record).
 * Box: ChaCha20 (fresh 96-bit nonce) then HMAC-SHA-512 over label | nonce | ciphertext, with keys derived
 * from the master key by HMAC-SHA-512 under distinct labels; the label is the file's own path inside root,
 * so a box copied to another lesson or tenant fails its MAC.                                           */

::options digits 20

::class CmTeachStore public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-19"
::constant CODE_SECONDS 600
::constant SPKI_PREFIX "302a300506032b6570032100"

::attribute root get
::attribute clock
::attribute policyBook
::attribute log
::attribute space get      /* dev3: .nil in file mode; a CmTeachCtxSpace when run under the Cornerman core */

::method overSpace class
  /* dev3: a store for one call under the Cornerman core: one tenant's lessons and journal in the context's
     stores, no files, no master key (plugin design G1, G2: the index and sealing are the core's) */
  use strict arg space, policyBook = .nil
  return self~new("", policyBook, .nil, space)

::method init
  expose root master clock policyBook log space
  use strict arg root, policyBook = .nil, log = .nil, space = .nil
  clock = .CmTeachClock~new
  if space \== .nil then do
    master = ""
    return
  end
  self~ownerDir(root)
  do d over .array~of("codes", "devices", "agents", "tenants")
    self~ownerDir(root"/"d)
  end
  mf = root"/master.key"
  if \SysFileExists(mf) then self~writeFile(mf, self~randomHex(32))
  master = .stream~new(mf)~lineIn~strip
  if master~length <> 64 | master~verify("0123456789abcdef") > 0 then raise syntax 88.900 array("teach store: bad master key file" mf)

/* ======================= pairing (PR01-PR04) ======================= */

::method issueCode
  /* user channel: the signed-in account's web page asks for a one-time code. PR01 */
  use strict arg account, profile = "personal"
  if account~strip = "" then return self~answer("REFUSED", "reason", "NOT_SIGNED_IN")
  if profile \== "personal" & profile \== "work" then return self~answer("REFUSED", "reason", "BAD_PROFILE")
  code = self~humanCode
  rec = .Directory~new
  rec["account"] = account~strip~lower
  rec["profile"] = profile
  rec["expires"] = .CmTeachNum~new(self~clock~now + self~CODE_SECONDS)
  self~writeJson(self~root"/codes/"self~sha(code), rec)
  self~note("pairing code issued for" self~tenantOf(account) "profile" profile)
  r = self~answer("ISSUED")
  r["code"] = code
  r["expiresIn"] = .CmTeachNum~new(self~CODE_SECONDS)
  return r

::method pair
  /* the app: code + its Ed25519 public key (SPKI, base64) gives a device id and a token, shown once. PR01-PR03 */
  use strict arg code, publicKeyB64, name = ""
  f = self~root"/codes/"self~sha(code~strip~upper)
  if \SysFileExists(f) then return self~answer("REFUSED", "reason", "CODE_UNKNOWN")
  rec = self~readJson(f)
  call SysFileDelete f          /* single use, whatever happens next */
  if self~clock~now > rec["expires"]~text then return self~answer("REFUSED", "reason", "CODE_EXPIRED")
  der = self~fromB64(publicKeyB64)
  if der == .nil then return self~answer("REFUSED", "reason", "BAD_PUBLIC_KEY")
  if der~length <> 44 | der~left(12)~c2x~lower \== self~SPKI_PREFIX then return self~answer("REFUSED", "reason", "BAD_PUBLIC_KEY")
  deviceId = self~sha(der)~left(16)
  token = self~randomHex(32)
  dev = .Directory~new
  dev["deviceId"] = deviceId
  dev["account"] = rec["account"]
  dev["profile"] = rec["profile"]
  dev["publicKey"] = publicKeyB64
  dev["publicHex"] = der~right(32)~c2x~lower
  dev["tokenSha256"] = self~sha(token)
  dev["name"] = name~left(80)
  dev["pairedAt"] = self~clock~iso
  dev["revoked"] = .CmTeachJson~FALSE
  self~writeJson(self~root"/devices/"deviceId, dev)
  self~journal(rec["account"], "PAIRED", "", "", deviceId)
  self~note("device" deviceId "paired for" self~tenantOf(rec["account"]))
  r = self~answer("PAIRED")
  r["deviceId"] = deviceId
  r["token"] = token
  r["profile"] = rec["profile"]
  return r

::method revoke
  /* user channel. PR03 */
  use strict arg account, deviceId
  f = self~root"/devices/"self~safe(deviceId)
  if \SysFileExists(f) then return self~answer("REFUSED", "reason", "NO_SUCH_DEVICE")
  dev = self~readJson(f)
  if dev["account"] \== account~strip~lower then return self~answer("REFUSED", "reason", "NO_SUCH_DEVICE")
  dev["revoked"] = .CmTeachJson~TRUE
  self~writeJson(f, dev)
  self~journal(dev["account"], "REVOKED", "", "", deviceId)
  return self~answer("REVOKED")

::method deviceForToken
  /* the device a bearer token belongs to, or .nil: unknown, or revoked (PR03) */
  use strict arg token
  if token~length <> 64 then return .nil
  h = self~sha(token)
  call SysFileTree self~root"/devices/*", "f.", "FO"
  do i = 1 to f.0
    dev = self~readJson(f.i)
    if dev["tokenSha256"] == h then do
      if dev["revoked"]~value then return .nil
      return dev
    end
  end
  return .nil

/* ======================= agents (scoped tokens, ct.lessons) ======================= */

::method issueAgentToken
  /* user channel: kinds (BROWSER TERMINAL), sites (host names, "*" any), hosts (terminal host names or
     machine-id digests, "*" any) */
  use strict arg account, kinds = "BROWSER TERMINAL", sites = "*", hosts = "*", label = ""
  token = self~randomHex(32)
  a = .Directory~new
  a["account"] = account~strip~lower
  a["kinds"] = kinds~upper~space
  a["sites"] = sites~lower~space
  a["hosts"] = hosts~space
  a["label"] = label~left(80)
  a["issuedAt"] = self~clock~iso
  self~writeJson(self~root"/agents/"self~sha(token), a)
  self~journal(a["account"], "AGENT_TOKEN", "", "", "")
  return token

::method agentForToken
  use strict arg token
  if token~length <> 64 then return .nil
  f = self~root"/agents/"self~sha(token)
  if \SysFileExists(f) then return .nil
  return self~readJson(f)

/* ======================= receive and seal (SR01-SR08, TT08, TT32, TT33) ======================= */

::method sync
  use strict arg dev, entry
  id = self~safe(.CmTeachJson~text(.CmTeachJson~get(entry, "lessonId")))
  if id == "" then return self~answer("REFUSED", "reason", "BAD_ENTRY")
  if .CmTeachJson~text(.CmTeachJson~get(entry, "type", "version")) \== "version" then return self~answer("REFUSED", "reason", "BAD_ENTRY")
  if .CmTeachJson~text(.CmTeachJson~get(entry, "deviceId")) \== dev["deviceId"] then return self~refuse(dev, id, "DEVICE_MISMATCH")
  body = .CmTeachJson~get(entry, "body", .nil)
  ver = .CmTeachJson~text(.CmTeachJson~get(entry, "version"))
  sha = .CmTeachJson~text(.CmTeachJson~get(entry, "sha256"))~lower
  prev = .CmTeachJson~text(.CmTeachJson~get(entry, "prev"))
  if body == .nil | \body~isA(.Directory) | \datatype(ver, "W") then return self~refuse(dev, id, "BAD_ENTRY")
  if ver < 1 then return self~refuse(dev, id, "BAD_ENTRY")
  if .CmTeachJson~text(.CmTeachJson~get(body, "schema")) \== "cornerman.teach.lesson-version/1" then return self~refuse(dev, id, "BAD_SCHEMA")
  if .CmTeachJson~text(.CmTeachJson~get(body, "lessonId")) \== id then return self~refuse(dev, id, "BODY_MISMATCH")
  if .CmTeachJson~text(.CmTeachJson~get(body, "version")) \== ver then return self~refuse(dev, id, "BODY_MISMATCH")
  if .CmTeachJson~text(.CmTeachJson~get(body, "prev")) \== prev then return self~refuse(dev, id, "BODY_MISMATCH")
  /* SR02: the stated digest is the body's digest, canonical JSON as the client writes it */
  digest = self~digestOf(body)
  if digest == "" then return self~refuse(dev, id, "BAD_BODY")
  if digest \== sha then return self~refuse(dev, id, "DIGEST_MISMATCH")
  /* SR01: the user's approval on the device, signed by the registered key */
  if \self~verifySig(dev, self~approvalText(id, ver, sha), .CmTeachJson~text(.CmTeachJson~get(entry, "signature"))) then
    return self~refuse(dev, id, "BAD_SIGNATURE")
  lesson = .CmTeachJson~get(body, "lesson", .nil)
  if lesson == .nil | \lesson~isA(.Directory) then return self~refuse(dev, id, "BAD_BODY")
  account = dev["account"]
  box = self~openBox(account, id)
  /* SR04 / TT32: the same version again is answered as it was the first time */
  if box \== .nil then do
    vs = box["versions"]
    if vs~hasIndex(ver) then do
      v = vs[ver]
      if v["sha256"] == sha then do
        self~note("lesson" id "version" ver "sent again; answered as before:" v["answer"]["status"])
        return v["answer"]
      end
    end
    /* SR05 / TT33: Cornerman holds a head for this lesson; an upload not built on it is a conflict */
    if prev \== box["head"] then do
      self~journal(account, "CONFLICT", id, self~salted(box, sha), dev["deviceId"])
      self~note("lesson" id "version" ver "CONFLICT (prev is not Cornerman's head)")
      r = self~answer("CONFLICT")
      r["head"] = box["head"]
      r["headVersion"] = .CmTeachNum~new(box["headVersion"])
      return r
    end
  end
  /* TT08: a work lesson on a purpose the company forbids is refused, quoting the policy line */
  profile = .CmTeachJson~text(.CmTeachJson~get(lesson, "profile", "personal"))
  if profile == "work" then do
    rule = self~forbiddenRule(account, lesson)
    if rule \== "" then do
      self~journal(account, "REFUSED PURPOSE_FORBIDDEN", id, "", dev["deviceId"])
      self~note("lesson" id "version" ver "REFUSED PURPOSE_FORBIDDEN")
      r = self~answer("REFUSED", "reason", "PURPOSE_FORBIDDEN")
      r["rule"] = rule
      return r
    end
  end
  if box == .nil then box = self~newBox(id)
  /* seal: journal first (its hash is the receipt), then the box */
  receipt = self~journal(account, "SEALED", id, self~salted(box, sha), dev["deviceId"], "v"ver "SCRUB=NOT_WIRED")
  answer = self~answer("SEALED")
  answer["receipt"] = receipt
  v = .Directory~new
  v["sha256"] = sha
  v["deviceId"] = dev["deviceId"]
  v["signature"] = .CmTeachJson~text(.CmTeachJson~get(entry, "signature"))
  v["body"] = body
  v["sealedAt"] = self~clock~iso
  v["receipt"] = receipt
  v["answer"] = answer
  box["versions"][ver] = v
  box["head"] = sha
  box["headVersion"] = ver
  box["state"] = "SEALED"
  box["profile"] = profile
  box["origin"] = "stated-by-user"
  self~saveBox(account, id, box)
  self~event("teach.sealed", id || "|" || ver || "|" || sha)
  self~note("lesson" id "version" ver "SEALED receipt" receipt~left(16))
  return answer

::method erase
  /* SR07 / TT35: signed by the device; every version, its key and its salt go; the journal keeps no content */
  use strict arg dev, entry
  id = self~safe(.CmTeachJson~text(.CmTeachJson~get(entry, "lessonId")))
  if id == "" then return self~answer("REFUSED", "reason", "BAD_ENTRY")
  if .CmTeachJson~text(.CmTeachJson~get(entry, "deviceId")) \== dev["deviceId"] then return self~refuse(dev, id, "DEVICE_MISMATCH")
  if \self~verifySig(dev, "cornerman.teach.erase/1" || "0a"x || id || "0a"x, .CmTeachJson~text(.CmTeachJson~get(entry, "signature"))) then
    return self~refuse(dev, id, "BAD_SIGNATURE")
  if self~space \== .nil then had = self~space~remove(id)
  else do
    f = self~lessonFile(dev["account"], id)
    had = SysFileExists(f)
    if had then call SysFileDelete f
    if SysFileExists(f) then return self~answer("REFUSED", "reason", "ERASE_FAILED")
  end
  self~event("teach.erased", id)
  self~journal(dev["account"], "ERASED", id, "", dev["deviceId"], "had=" || had)
  self~note("lesson" id "ERASED (held:" had || ")")
  return self~answer("ERASED")

/* ======================= serving (used by CmTeachMcp) ======================= */

::method lessons
  /* every box of the account, opened; for the MCP layer only, never answered as a list to a device */
  use strict arg account
  out = .Array~new
  if self~space \== .nil then do
    do id over self~space~ids
      box = self~openBox(account, id)
      if box \== .nil then out~append(box)
    end
    return out
  end
  call SysFileTree self~tenantDir(account)"/lessons/*", "f.", "FO"
  do i = 1 to f.0
    id = filespec("name", f.i)
    box = self~openBox(account, id)
    if box \== .nil then out~append(box)
  end
  return out

::method box
  use strict arg account, id
  return self~openBox(account, self~safe(id))

::method saveLesson
  use strict arg account, id, box
  self~saveBox(account, self~safe(id), box)

::method newProposal
  /* TT07: a model's draft, kept for review, never served until the user seals it */
  use strict arg account, draft, agentLabel
  id = "p" || self~randomHex(8)
  box = self~newBox(id)
  box["state"] = "PROPOSED"
  box["origin"] = "suggested-by-model"
  box["proposedBy"] = agentLabel
  box["draft"] = draft
  box["proposedAt"] = self~clock~iso
  self~saveBox(account, id, box)
  self~journal(account, "PROPOSED", id, self~salted(box, self~digestOf(draft)), "")
  return id

::method sealProposal
  /* user channel only (the web UI): the user's seal makes a proposal a lesson */
  use strict arg account, id
  box = self~openBox(account, self~safe(id))
  if box == .nil then return self~answer("REFUSED", "reason", "NO_SUCH_LESSON")
  if box["state"] \== "PROPOSED" then return self~answer("REFUSED", "reason", "NOT_PROPOSED")
  body = .Directory~new
  body["schema"] = "cornerman.teach.lesson-version/1"
  body["lessonId"] = id
  body["version"] = .CmTeachNum~new(1)
  body["prev"] = ""
  body["createdAt"] = box["proposedAt"]
  body["lesson"] = box["draft"]
  sha = self~digestOf(body)
  receipt = self~journal(account, "SEALED", id, self~salted(box, sha), "", "v1 by-user-channel suggested-by-model")
  v = .Directory~new
  v["sha256"] = sha
  v["body"] = body
  v["sealedAt"] = self~clock~iso
  v["receipt"] = receipt
  v["sealedOn"] = "USER_CHANNEL"
  box["versions"]["1"] = v
  box["head"] = sha
  box["headVersion"] = 1
  box["state"] = "SEALED"
  box~remove("draft")
  self~saveBox(account, id, box)
  r = self~answer("SEALED")
  r["receipt"] = receipt
  return r

::method journal
  /* SR06: one line per event, chained by hash; the receipt is the new line's hash */
  use strict arg account, event, lessonId, saltedDigest, deviceId, note = ""
  if self~space \== .nil then do
    lines = self~space~journalLines
    prev = "0"~copies(64)
    seq = 0
    if lines~items > 0 then do
      parse value lines[lines~items] with seq "|" . "|" . "|" . "|" . "|" . "|" . "|" . "|" prev
      prev = prev~strip
    end
    seq = seq + 1
    body = seq || "|" || self~clock~iso || "|" || event || "|" || lessonId || "|" || saltedDigest || "|" || deviceId || "|" || note~changeStr("|", "/") || "|" || prev
    h = self~sha(body)
    self~space~journalAppend(seq, body || "|" || h)
    return h
  end
  dir = self~tenantDir(account)
  f = dir"/journal"
  prev = "0"~copies(64)
  seq = 0
  if SysFileExists(f) then do
    s = .stream~new(f)
    lines = s~arrayIn
    s~close
    if lines~items > 0 then do
      parse value lines[lines~items] with seq "|" . "|" . "|" . "|" . "|" . "|" . "|" . "|" prev
      prev = prev~strip
    end
  end
  seq = seq + 1
  body = seq || "|" || self~clock~iso || "|" || event || "|" || lessonId || "|" || saltedDigest || "|" || deviceId || "|" || note~changeStr("|", "/") || "|" || prev
  h = self~sha(body)
  line = body || "|" || h
  if \SysFileExists(f) then self~writeFile(f, "")
  s = .stream~new(f)
  s~open("write append")
  s~lineOut(line)
  s~close
  return h

::method journalLines
  use strict arg account
  if self~space \== .nil then return self~space~journalLines
  f = self~tenantDir(account)"/journal"
  if \SysFileExists(f) then return .Array~new
  s = .stream~new(f)
  a = s~arrayIn
  s~close
  return a

::method verifyJournal
  /* every line's hash matches its text and the next line names it: 1, or the first bad line number */
  use strict arg account
  prev = "0"~copies(64)
  n = 0
  do line over self~journalLines(account)
    n = n + 1
    h = line~substr(line~lastPos("|") + 1)
    body = line~left(line~lastPos("|") - 1)
    p = body~substr(body~lastPos("|") + 1)
    if p \== prev then return n
    if self~sha(body) \== h then return n
    prev = h
  end
  return 1

/* ======================= tenant erase, file mode (under the core, export and erase are the core's) ======================= */

::method eraseTenant
  /* everything of the account: its lessons and journal (the tenant folder), its devices, open codes and
     agent tokens. Answers the number of files removed. Other accounts are untouched. */
  use strict arg account
  account = account~strip~lower
  n = 0
  do d over .array~of("devices", "codes", "agents")
    call SysFileTree self~root"/"d"/*", "f.", "FO"
    do i = 1 to f.0
      if f.i~right(4) == ".tmp" then iterate
      rec = self~readJson(f.i)
      if .CmTeachJson~text(.CmTeachJson~get(rec, "account")) == account then do
        call SysFileDelete f.i
        n = n + 1
      end
    end
  end
  t = self~root"/tenants/"self~tenantOf(account)
  if SysIsFileDirectory(t) then do
    call SysFileTree t"/*", "f.", "FOS"
    n = n + f.0
    if \.CmFs~removeTree(t) then raise syntax 88.900 array("teach store: cannot erase tenant folder:" .CmFs~lastProblem)
  end
  self~note("tenant erased:" self~tenantOf(account) "(" || n "files)")
  return n

::method devicesOf
  use strict arg account
  out = .Array~new
  call SysFileTree self~root"/devices/*", "f.", "FO"
  do i = 1 to f.0
    if f.i~right(4) == ".tmp" then iterate
    dev = self~readJson(f.i)
    if dev["account"] == account~strip~lower then out~append(dev)
  end
  return out

::method proposals
  /* the account's proposals awaiting review, for the user channel's panel: id, kind, title, by, at */
  use strict arg account
  out = .Array~new
  do box over self~lessons(account)
    if box["state"] \== "PROPOSED" then iterate
    o = .Directory~new
    o["id"] = box["lessonId"]
    o["kind"] = .CmTeachJson~text(.CmTeachJson~get(box["draft"], "kind"))
    o["title"] = .CmTeachJson~text(.CmTeachJson~get(box["draft"], "title"))
    o["proposedBy"] = .CmTeachJson~text(.CmTeachJson~get(box, "proposedBy"))
    o["proposedAt"] = .CmTeachJson~text(.CmTeachJson~get(box, "proposedAt"))
    out~append(o)
  end
  return out

/* ======================= helpers ======================= */

::method approvalText
  use strict arg id, ver, sha
  nl = "0a"x
  return "cornerman.teach.approval/1" || nl || id || nl || ver || nl || sha || nl || "APPROVED_ON_DEVICE" || nl

::method verifySig
  use strict arg dev, text, sigB64
  sig = self~fromB64(sigB64)
  if sig == .nil then return .false
  if sig~length <> 64 then return .false
  signal on syntax name bad
  ok = .Ed25519~verify(text, sig~c2x~lower, dev["publicHex"])
  return ok == 1
bad:
  return .false

::method digestOf
  /* "" when the body cannot be written canonically (a fraction, say) */
  use strict arg body
  signal on syntax name bad
  return .CmTeachJson~sha256(body)
bad:
  return ""

::method forbiddenRule
  use strict arg account, lesson
  if self~policyBook == .nil then return ""
  p = self~policyBook~forEmail(account)
  if p == .nil then return ""
  purpose = .ShPurpose~detect(self~words(lesson))
  if purpose == "" then return ""
  if \p~forbids(purpose) then return ""
  return p~ruleLine(purpose)

::method words
  /* every string in the lesson, for the purpose detector */
  use strict arg v
  if v == .nil then return ""
  if v~isA(.Directory) then do
    out = ""
    do k over v~allIndexes~sort
      out = out self~words(v[k])
    end
    return out
  end
  if v~isA(.Array) then do
    out = ""
    do e over v
      out = out self~words(e)
    end
    return out
  end
  if v~isA(.CmTeachNum) | v~isA(.CmTeachBool) then return ""
  return v~string

::method refuse
  use strict arg dev, id, reason
  self~journal(dev["account"], "REFUSED" reason, id, "", dev["deviceId"])
  self~note("lesson" id "REFUSED" reason)
  return self~answer("REFUSED", "reason", reason)

::method answer
  use strict arg status, k = "", v = ""
  d = .Directory~new
  d["status"] = status
  if k \== "" then d[k] = v
  return d

::method note
  use strict arg text
  if self~space \== .nil then x = self~space~log(text)
  else if self~log \== .nil then self~log~info(self, "teach", text)

::method event
  /* dev3: a Record event under the core (digest only); nothing in file mode, where the journal is the record */
  use strict arg type, text
  if self~space \== .nil then x = self~space~event(type, text)

::method salted
  /* the journal's digest: HMAC-SHA-512 under the lesson's salt, cut to 64 hex; unlinkable once erased */
  use strict arg box, sha
  return .HMACSHA512~digest(box["salt"], sha)~left(64)

::method newBox
  use strict arg id
  b = .Directory~new
  b["lessonId"] = id
  b["key"] = self~randomHex(32)
  b["salt"] = self~randomHex(32)
  b["versions"] = .Directory~new
  b["head"] = ""
  b["headVersion"] = 0
  b["state"] = "NEW"
  return b

::method tenantOf
  use strict arg account
  return self~sha(account~strip~lower)~left(32)

::method tenantDir
  use strict arg account
  d = self~root"/tenants/"self~tenantOf(account)
  if \SysIsFileDirectory(d) then do
    self~ownerDir(d)
    self~ownerDir(d"/lessons")
  end
  return d

::method lessonFile
  use strict arg account, id
  return self~tenantDir(account)"/lessons/"id

::method openBox
  use strict arg account, id
  if self~space \== .nil then do
    doc = self~space~get(id)
    if doc == .nil then return .nil
    b = .CmTeachJson~parse(doc)
    b["headVersion"] = .CmTeachJson~text(b["headVersion"])
    return b
  end
  f = self~lessonFile(account, id)
  if \SysFileExists(f) then return .nil
  label = "lesson|" || self~tenantOf(account) || "|" || id
  plain = self~unseal(label, self~readFile(f))
  if plain == .nil then raise syntax 88.900 array("teach store: lesson box failed its MAC:" id)
  /* the box holds its own key and salt inside the master-sealed envelope; content is sealed again under
     the lesson key so that a future per-lesson key escrow can release one lesson without the master */
  parse var plain key "|" salt "|" inner
  doc = self~unsealWith(key, label, inner)
  if doc == .nil then raise syntax 88.900 array("teach store: lesson content failed its MAC:" id)
  b = .CmTeachJson~parse(doc)
  b["key"] = key
  b["salt"] = salt
  b["headVersion"] = .CmTeachJson~text(b["headVersion"])
  return b

::method saveBox
  use strict arg account, id, box
  if self~space \== .nil then do
    copy = .Directory~new
    do k over box~allIndexes
      if k == "key" then iterate
      copy[k] = box[k]
    end
    copy["headVersion"] = .CmTeachNum~new(box["headVersion"])
    self~space~put(id, .CmTeachJson~write(copy))
    return
  end
  label = "lesson|" || self~tenantOf(account) || "|" || id
  key = box["key"]
  salt = box["salt"]
  copy = .Directory~new
  do k over box~allIndexes
    if k == "key" | k == "salt" then iterate
    copy[k] = box[k]
  end
  copy["headVersion"] = .CmTeachNum~new(box["headVersion"])
  inner = self~sealWith(key, label, .CmTeachJson~write(copy))
  self~writeFile(self~lessonFile(account, id), self~seal(label, key || "|" || salt || "|" || inner))

::method seal
  expose master
  use strict arg label, plain
  return self~sealWith(master, label, plain)

::method unseal
  expose master
  use strict arg label, text
  return self~unsealWith(master, label, text)

::method sealWith
  use strict arg keyHex, label, plain
  enc = .HMACSHA512~digest(keyHex, "cornerman.teach.enc")~left(64)
  mac = .HMACSHA512~digest(keyHex, "cornerman.teach.mac")
  nonce = self~randomHex(12)
  c = .ChaCha20~crypt(plain, enc, nonce)~c2x~lower
  tag = .HMACSHA512~digest(mac, label || "|" || nonce || "|" || c)
  return "CMTB1|" || nonce || "|" || c || "|" || tag

::method unsealWith
  use strict arg keyHex, label, text
  parse var text magic "|" nonce "|" c "|" tag
  if magic \== "CMTB1" then return .nil
  enc = .HMACSHA512~digest(keyHex, "cornerman.teach.enc")~left(64)
  mac = .HMACSHA512~digest(keyHex, "cornerman.teach.mac")
  if .HMACSHA512~digest(mac, label || "|" || nonce || "|" || c) \== tag then return .nil
  return .ChaCha20~crypt(c~x2c, enc, nonce)

::method sha
  use strict arg text
  return .SHA256~new(text)~digest~lower

::method randomHex
  use strict arg bytes
  s = .stream~new("/dev/urandom")
  s~open("read")
  b = s~charIn(, bytes)
  s~close
  if b~length <> bytes then raise syntax 98.948 array("CSPRNG_UNAVAILABLE could not read" bytes "bytes from /dev/urandom")
  return b~c2x~lower

::method humanCode
  /* 10 characters from an alphabet without look-alikes, about 50 bits; only its hash is kept */
  alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
  raw = self~randomHex(10)~x2c
  out = ""
  do i = 1 to 10
    out = out || alphabet~subchar(raw~subchar(i)~c2d // 32 + 1)
  end
  return out

::method fromB64
  use strict arg text
  text = text~string~strip
  if text == "" then return .nil
  if text~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=") > 0 then return .nil
  signal on syntax name bad
  return text~decodeBase64
bad:
  return .nil

::method safe
  /* ids are the client's: letters, digits, - and _ only, so an id is always one file name */
  use strict arg id
  id = id~string
  if id == "" | id~length > 80 then return ""
  if id~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_") > 0 then return ""
  return id

::method ownerDir
  use strict arg d
  if \SysIsFileDirectory(d) then do
    if \.CmFs~makeDirs(d) then raise syntax 88.900 array("teach store: cannot make" d .CmFs~lastProblem)
  end
  ok = .CmFs~setMode(d, "700")

::method writeFile
  /* owner-only, replaced whole: written beside, then moved over the old one */
  use strict arg f, text
  tmp = f || ".tmp"
  call SysFileDelete tmp
  s = .stream~new(tmp)
  s~open("write replace")
  ok = .CmFs~setMode(tmp, "600")
  s~charOut(text)
  s~close
  if SysFileMove(tmp, f) <> 0 then do
    call SysFileDelete f
    if SysFileMove(tmp, f) <> 0 then raise syntax 88.900 array("teach store: cannot write" f)
  end

::method readFile
  use strict arg f
  s = .stream~new(f)
  s~open("read")
  t = s~charIn(1, s~chars)
  s~close
  return t

::method writeJson
  use strict arg f, d
  self~writeFile(f, .CmTeachJson~write(d))

::method readJson
  use strict arg f
  return .CmTeachJson~parse(self~readFile(f))

/* ------------------------------------------------------------------ */
::class CmTeachClock public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-19"
::attribute offset

::method init
  expose offset
  offset = 0

::method now
  /* seconds since 1970, plus a test offset */
  expose offset
  numeric digits 20
  return (.DateTime~new~toTimeZone(0)~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000 + offset

::method iso
  return .DateTime~new~utcIsoDate~left(19) || "Z"

::method shift
  /* tests: move the clock forward */
  expose offset
  use strict arg seconds
  offset = offset + seconds

::requires "CmTeachJson.cls"
::requires "CmTeachSpace.cls"
::requires "CornermanFs.cls"
::requires "CornermanPolicy.cls"
