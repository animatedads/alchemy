/* unit_teach.rex -- Cornerman Teach server side, ooRexx unit battery.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026. Package oorexx_cornerman_teach v0.1-dev1.
 * Expectations SR01-SR08 and PR01-PR04 (posted before code, lane cornerman-teach, REQ-00013235) and the
 * sealed TT06, TT07, TT08, TT09, TT20, TT32, TT33, TT35 (REQ-00013113, addendum D). SR08's other half,
 * real approvals from the Java client, is tests/interop (InteropTest.java + teach_pipe.rex).
 * Usage: rexx tests/with_crypto.rex tests/unit_teach.rex WORKDIR                                       */
numeric digits 20
use arg work
work = work~strip
if work == "" then work = "/tmp/cmteach-unit"
.local~cmt.pass = 0
.local~cmt.fail = 0
call SysFileTree work, "x.", "DO"
if x.0 > 0 then ok = .CmFs~removeTree(work)
ok = .CmFs~makeDirs(work)

/* a company policy for abc.example forbidding CV and JOB_SEARCH (Cornerman's own test policy, dev8) */
pdir = work"/policies"
ok = .CmFs~makeDirs(pdir)
call lines pdir"/abc.policy", .array~of('ID=abc', 'COMPANY=ABC Holdings Ltd', 'VERSION=3', 'DOMAINS=abc.example', -
  'PAYER=ABC Holdings Ltd pays for Cornerman and the LLM accounts using it', 'FORBID=CV JOB_SEARCH', 'SUMMARIES=REQUIRED', -
  'ZONE.PERSONAL=UKEU', 'ZONE.CUSTOMER=UKEU', 'PROTECTION=UK GDPR, EU GDPR', 'CUSTOMER_PREFIX=ABC-', 'RECIPIENTS=GB')
book = .ShPolicyBook~new(pdir)
log = .CmTeachLog~new(work"/teach.log", .false)
st = .CmTeachStore~new(work"/store", book, log)
mcp = .CmTeachMcp~new(st)
http = .CmTeachHttp~new(st)

/* ---------------- canonical JSON ---------------- */
s = 'a"b\c' || "0a0d09017f"x || "C3A9"x || "F09F9880"x
call check "SR08a", .CmTeachJson~quote(s) == '"a\"b\\c\n\r\t\u0001\u007f\u00e9\ud83d\ude00"', "string escapes as the Java client writes them"
d = .CmTeachJson~parse('{"b":[1,2.0,true,null,"x"],"a":{"z":"","y":-0}}')
call check "SR08b", .CmTeachJson~canonical(d) == '{"a":{"y":0,"z":""},"b":[1,2,true,null,"x"]}', "keys sorted, whole numbers as longs, types kept"
call check "SR08c", .CmTeachJson~parse(.CmTeachJson~quote(s)) == s, "a string reads back to the same bytes"
call check "SR08d", st~digestOf(.CmTeachJson~parse('{"n":1.5}')) == "", "a fraction cannot be canonical (the client refuses it too)"

/* ---------------- pairing ---------------- */
r = st~issueCode("")
call check "PR01a", r["status"] == "REFUSED" & r["reason"] == "NOT_SIGNED_IN", "no code without a signed-in account"
r = st~issueCode("tom@personal.example")
code = r["code"]
call check "PR01b", code~length == 10 & \hasFileContaining(work"/store/codes", code), "a code is issued; only its hash is stored"
devA = newKey()
r = st~pair(code, devA~spki, "laptop")
call check "PR02", r["status"] == "PAIRED" & r["deviceId"] == .SHA256~new(devA~spki~decodeBase64)~digest~lower~left(16), "device id is the first 16 hex of SHA-256 of the encoded key"
devA~id = r["deviceId"]
devA~token = r["token"]
r = st~pair(code, newKey()~spki, "again")
call check "PR01c", r["status"] == "REFUSED" & r["reason"] == "CODE_UNKNOWN", "a code is single use"
code2 = st~issueCode("tom@personal.example")["code"]
st~clock~shift(601)
r = st~pair(code2, newKey()~spki, "late")
call check "PR01d", r["status"] == "REFUSED" & r["reason"] == "CODE_EXPIRED", "a code expires after 10 minutes"
st~clock~shift(-601)
call check "PR03a", devA~token~length == 64 & \hasFileContaining(work"/store/devices", devA~token), "token is 256 bits, stored only as its SHA-256"
r = st~pair(st~issueCode("tom@personal.example")["code"], "MCowBQYDK2VwAyEA", "short")
call check "PR02b", r["status"] == "REFUSED" & r["reason"] == "BAD_PUBLIC_KEY", "a key that is not an Ed25519 SPKI key is refused"

/* ---------------- receive and seal ---------------- */
lesson = browserLesson("Track the price of a kettle", "https://shop.example/kettle")
e1 = entry(devA, "L1", 1, "", lesson)
r = http~handle("POST", "/teach/sync", "Bearer" devA~token, .CmTeachJson~write(e1))
a = .CmTeachJson~parse(r[2])
call check "SR06a", r[1] == 200 & a["status"] == "SEALED" & a["receipt"]~length == 64, "a verified approval is sealed with a receipt"
receipt1 = a["receipt"]
r = http~handle("POST", "/teach/sync", "Bearer" devA~token, .CmTeachJson~write(e1))
a = .CmTeachJson~parse(r[2])
call check "SR04", a["status"] == "SEALED" & a["receipt"] == receipt1 & st~box("tom@personal.example", "L1")["versions"]~items == 1, "the same version twice: one lesson, the same answer (TT32)"

bad = entry(devA, "L2", 1, "", lesson)
bad["signature"] = signB64(newKey(), st~approvalText("L2", 1, bad["sha256"]))
a = st~sync(st~deviceForToken(devA~token), bad)
call check "SR01", a["status"] == "REFUSED" & a["reason"] == "BAD_SIGNATURE" & st~box("tom@personal.example", "L2") == .nil, "a signature by another key is refused; nothing stored"

bad = entry(devA, "L3", 1, "", lesson)
bad["body"]["lesson"]["title"] = "changed after approval"
a = st~sync(st~deviceForToken(devA~token), bad)
call check "SR02", a["status"] == "REFUSED" & a["reason"] == "DIGEST_MISMATCH" & st~box("tom@personal.example", "L3") == .nil, "a body that does not hash to its digest is refused"

devB = pairNew(st, "tom@personal.example", "personal")
eB = entry(devA, "L4", 1, "", lesson)
a = st~sync(st~deviceForToken(devB~token), eB)
call check "SR03", a["status"] == "REFUSED" & a["reason"] == "DEVICE_MISMATCH", "a token syncs only its own device's entries"

/* SR05 / TT33: version 2 built on the head is sealed; a rival version 2 on the old head is a conflict */
head1 = e1["sha256"]
lesson2 = browserLesson("Track the price of a kettle, under 30", "https://shop.example/kettle")
e2 = entry(devA, "L1", 2, head1, lesson2)
a = st~sync(st~deviceForToken(devA~token), e2)
call check "SR05a", a["status"] == "SEALED" & st~box("tom@personal.example", "L1")["head"] == e2["sha256"], "a version on Cornerman's head is sealed"
rival = entry(devB, "L1", 2, head1, browserLesson("rival edit", "https://shop.example/kettle"))
a = st~sync(st~deviceForToken(devB~token), rival)
b = st~box("tom@personal.example", "L1")
call check "SR05b", a["status"] == "CONFLICT" & a["head"] == e2["sha256"] & b["head"] == e2["sha256"] & b["versions"]~items == 2, "a version on a stale head is CONFLICT with the head; nothing stored"

/* first upload of a lesson edited offline: prev names a local version Cornerman never had; no conflict */
e5 = entry(devA, "L5", 3, "aa"~copies(32), lesson)
a = st~sync(st~deviceForToken(devA~token), e5)
call check "SR05c", a["status"] == "SEALED", "the first upload of a lesson is not a conflict whatever its local history"

/* SR06: the journal */
jl = st~journalLines("tom@personal.example")
call check "SR06b", st~verifyJournal("tom@personal.example") == 1 & jl~items > 5, "the journal is hash-chained"
call check "SR06c", \joined(jl)~pos("Track the price") > 0 & \joined(jl)~pos(head1) > 0, "the journal holds no lesson text and no bare digest"
found = .false
do l over jl
  if l~right(64) == receipt1 then found = .true
end
call check "SR06d", found, "a receipt is the hash of its journal line"
call check "SR06e", \hasFileContaining(work"/store/tenants", "Track the price"), "lesson content is sealed at rest"

/* box tamper */
lf = st~lessonFile("tom@personal.example", "L5")
other = st~lessonFile("tom@personal.example", "L6")
call SysFileCopy lf, other
ok = tryBox(st, "tom@personal.example", "L6")
call SysFileDelete other
call check "BX01", \ok, "a lesson box copied to another lesson fails its MAC"

/* TT08: work profile, company forbids CV */
devW = pairNew(st, "ann@abc.example", "work")
cv = browserLesson("Update my CV on the jobs board", "https://jobs.example/profile")
cv["profile"] = "work"
a = st~sync(st~deviceForToken(devW~token), entry(devW, "W1", 1, "", cv))
call check "TT08", a["status"] == "REFUSED" & a["reason"] == "PURPOSE_FORBIDDEN" & a["rule"]~pos("FORBID CV JOB_SEARCH") = 1 & st~box("ann@abc.example", "W1") == .nil, "PURPOSE_FORBIDDEN quoting the policy line"
cv["profile"] = "personal"
a = st~sync(st~deviceForToken(devW~token), entry(devW, "W2", 1, "", cv))
call check "TT08b", a["status"] == "SEALED", "a personal lesson is not under the company's policy"

/* ---------------- MCP ---------------- */
agent = st~issueAgentToken("tom@personal.example", "BROWSER TERMINAL", "*", "*", "test agent")
r = mcp~call(devA~token, "teach.for", dir("url", "https://shop.example/kettle"))
call check "TT09a", r["status"] == "ERROR" & r["error"] == "DEVICE_TOKEN_NOT_ALLOWED", "the app's token cannot use teach tools"
r = http~handle("POST", "/teach/lessons", "Bearer" devA~token, "{}")
call check "TT09b", r[1] == 404, "the app has no route that lists lessons"
call check "PR04", toolsListBulk(mcp) == 0, "no teach tool lists every lesson"

r = mcp~call(agent, "teach.for", dir("url", "https://SHOP.example:443/other?q=1"))
call check "FOR1", r["status"] == "OK" & r["lessons"]~items == 2 & r["lessons"][1]["approval"]["signature"] \== "", "teach.for by url returns the site's sealed lessons, signed"
r = mcp~call(agent, "teach.for", dir("url", "https://evil.example/kettle"))
call check "FOR2", r["lessons"]~items == 0, "another site gets nothing"

/* TT20: terminal lesson on host A */
devT = pairNew(st, "tom@personal.example", "personal")
tl = terminalLesson("hostA", "deploy checklist")
a = st~sync(st~deviceForToken(devT~token), entry(devT, "T1", 1, "", tl))
r = mcp~call(agent, "teach.for", dir("host", "hostA", "cwd", "/srv/app"))
r2 = mcp~call(agent, "teach.for", dir("host", "hostB"))
r3 = mcp~call(agent, "teach.for", dir("host", .SHA256~new("machine-hostA")~digest~lower))
call check "TT20", a["status"] == "SEALED" & r["lessons"]~items == 1 & r2["lessons"]~items == 0 & r3["lessons"]~items == 1, "a lesson taught on host A is not returned for host B"

/* scope */
narrow = st~issueAgentToken("tom@personal.example", "BROWSER", "other.example", "*", "narrow agent")
r = mcp~call(narrow, "teach.for", dir("url", "https://shop.example/kettle"))
r2 = mcp~call(narrow, "teach.for", dir("host", "hostA"))
r3 = mcp~call(narrow, "teach.lesson", dir("id", "L1"))
call check "SC01", r["lessons"]~items == 0 & r2["lessons"]~items == 0 & r3["error"] == "NOT_FOUND", "an agent sees only its kinds and sites"
other = st~issueAgentToken("ann@abc.example", "BROWSER TERMINAL", "*", "*", "ann's agent")
r = mcp~call(other, "teach.lesson", dir("id", "L1"))
call check "SC02", r["error"] == "NOT_FOUND", "another account's agent cannot read the lesson"

/* teach.interests */
r = mcp~call(agent, "teach.interests", dir("topic", "kettle"))
call check "INT1", r["status"] == "OK" & r["interests"]~items >= 1 & r["interests"][1]["source"] == "stated-by-user" & r["interests"][1]["url"] == "https://shop.example/kettle", "interests by topic, with source url and as-of"

/* TT06 */
r = mcp~call(agent, "teach.report", dir("id", "L5", "results", .array~of(dir("step", "1", "result", "PASS"), dir("step", "2", "result", "NOT_FOUND"))))
r2 = mcp~call(agent, "teach.lesson", dir("id", "L5"))
call check "TT06", r["lessonState"] == "NEEDS_RETEACH" & r2["lesson"]["state"] == "NEEDS_RETEACH" & r2["lesson"]["steps"]~items == 0, "a step not found marks NEEDS_RETEACH; steps are withheld, never guessed"
e6 = entry(devA, "L5", 4, e5["sha256"], lesson)
a = st~sync(st~deviceForToken(devA~token), e6)
r2 = mcp~call(agent, "teach.lesson", dir("id", "L5"))
call check "TT06b", a["status"] == "SEALED" & r2["lesson"]["state"] == "SEALED" & r2["lesson"]["steps"]~items > 0, "teaching it again clears NEEDS_RETEACH"

/* TT07 */
draft = browserLesson("model's idea: compare kettle prices", "https://shop.example/kettle")
r = mcp~call(agent, "teach.propose", dir("draft", draft))
pid = r["id"]
r2 = mcp~call(agent, "teach.for", dir("url", "https://shop.example/"))
r3 = mcp~call(agent, "teach.lesson", dir("id", pid))
call check "TT07a", r["state"] == "PROPOSED" & \hasId(r2["lessons"], pid) & r3["error"] == "NOT_FOUND", "a proposal is not served"
s = st~sealProposal("tom@personal.example", pid)
r2 = mcp~call(agent, "teach.for", dir("url", "https://shop.example/"))
call check "TT07b", s["status"] == "SEALED" & hasId(r2["lessons"], pid), "it is served once the user seals it"

/* SR07 / TT35 erase */
er = dir("type", "erase", "lessonId", "L1", "deviceId", devA~id, "signature", signB64(devB, "cornerman.teach.erase/1" || "0a"x || "L1" || "0a"x))
a = st~erase(st~deviceForToken(devA~token), er)
call check "SR07a", a["status"] == "REFUSED" & a["reason"] == "BAD_SIGNATURE" & st~box("tom@personal.example", "L1") \== .nil, "an erase signed by another key is refused"
er["signature"] = signB64(devA, "cornerman.teach.erase/1" || "0a"x || "L1" || "0a"x)
r = http~handle("POST", "/teach/erase", "Bearer" devA~token, .CmTeachJson~write(er))
a = .CmTeachJson~parse(r[2])
r2 = mcp~call(agent, "teach.lesson", dir("id", "L1"))
call check "SR07b", a["status"] == "ERASED" & st~box("tom@personal.example", "L1") == .nil & r2["error"] == "NOT_FOUND" & st~verifyJournal("tom@personal.example") == 1, "erase removes every version; the journal stays whole"
r = http~handle("POST", "/teach/erase", "Bearer" devA~token, .CmTeachJson~write(er))
call check "SR07c", .CmTeachJson~parse(r[2])["status"] == "ERASED", "an erase sent again is answered ERASED"

/* PR03 revoke */
r = st~revoke("tom@personal.example", devB~id)
r2 = http~handle("POST", "/teach/sync", "Bearer" devB~token, .CmTeachJson~write(entry(devB, "L9", 1, "", lesson)))
call check "PR03b", r["status"] == "REVOKED" & r2[1] == 401, "a revoked device's token is refused (401: the entry stays queued on the device)"
r = http~handle("POST", "/teach/sync", "", "{}")
call check "HT01", r[1] == 401, "no token, no sync"
r = http~handle("POST", "/teach/sync", "Bearer" devA~token, "{not json")
call check "HT02", r[1] == 400, "bad JSON is 400"

/* logging */
call check "LG01", log~target~lines > 10 & \hasFileContaining(work, devA~token, "teach.log"), "the run is logged through oorexx_logging; no token in the log"

say "unit_teach:" .cmt.pass "PASS," .cmt.fail "FAIL"
if .cmt.fail > 0 then exit 1
exit 0

/* ======================= helpers ======================= */
check: procedure
  use arg id, ok, what
  if ok == .true then do
    .local~cmt.pass = .cmt.pass + 1
    say "PASS" id what
  end
  else do
    .local~cmt.fail = .cmt.fail + 1
    say "FAIL" id what
  end
  return

lines: procedure
  use arg f, a
  s = .stream~new(f)
  s~open("write replace")
  do l over a
    s~lineOut(l)
  end
  s~close
  return

dir: procedure
  d = .Directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

newKey: procedure
  return .TestDevice~new

pairNew: procedure
  use arg st, account, profile
  k = .TestDevice~new
  r = st~pair(st~issueCode(account, profile)["code"], k~spki, "test")
  k~id = r["deviceId"]
  k~token = r["token"]
  return k

signB64: procedure
  use arg k, text
  return .Ed25519~sign(text, k~seed)~x2c~encodeBase64

browserLesson: procedure
  use arg title, url
  l = .Directory~new
  l["title"] = title
  l["whatThisDoes"] = "Checks the price and tells me if it is under the limit."
  l["profile"] = "personal"
  l["kind"] = "BROWSER"
  steps = .Array~new
  steps~append(dir("kind", "NAVIGATE", "url", url))
  steps~append(dir("kind", "INTEREST", "locator", dir("label", "Kettle price", "origin", "PAGE-DERIVED"), "pageText", "Kettle 1.7 litre"))
  steps~append(dir("kind", "CHECK", "locator", dir("label", "Price", "origin", "PAGE-DERIVED"), "userNote", "under 30 pounds"))
  l["steps"] = steps
  l["captureSha256"] = "00"~copies(32)
  return l

terminalLesson: procedure
  use arg host, title
  l = .Directory~new
  l["title"] = title
  l["whatThisDoes"] = "Where the app lives and how it is restarted."
  l["profile"] = "personal"
  l["kind"] = "TERMINAL"
  l["host"] = dir("name", host, "os", "Linux amd64", "machineIdSha256", .SHA256~new("machine-" || host)~digest~lower)
  steps = .Array~new
  steps~append(dir("kind", "LOCATION", "path", "/srv/app"))
  steps~append(dir("kind", "COMMAND", "cwd", "/srv/app", "argv", .array~of("systemctl", "restart", "app"), "class", "CONFIRM"))
  l["steps"] = steps
  return l

entry: procedure
  use arg k, id, ver, prev, lesson
  body = .Directory~new
  body["schema"] = "cornerman.teach.lesson-version/1"
  body["lessonId"] = id
  body["version"] = .CmTeachNum~new(ver)
  body["prev"] = prev
  body["createdAt"] = "2026-12-19T23:00:00Z"
  body["lesson"] = .CmTeachJson~parse(.CmTeachJson~write(lesson))
  sha = .CmTeachJson~sha256(body)
  e = .Directory~new
  e["type"] = "version"
  e["lessonId"] = id
  e["version"] = .CmTeachNum~new(ver)
  e["sha256"] = sha
  e["prev"] = prev
  e["deviceId"] = k~id
  nl = "0a"x
  e["signature"] = signB64(k, "cornerman.teach.approval/1" || nl || id || nl || ver || nl || sha || nl || "APPROVED_ON_DEVICE" || nl)
  e["body"] = body
  return e

hasFileContaining: procedure
  /* does any file under d (or named name) hold text */
  use arg d, text, name = "*"
  call SysFileTree d"/"name, "f.", "FOS"
  do i = 1 to f.0
    s = .stream~new(f.i)
    s~open("read")
    c = s~charIn(1, s~chars)
    s~close
    if c~pos(text) > 0 then return .true
  end
  return .false

joined: procedure
  use arg a
  return a~makeString("L", "0a"x)

tryBox: procedure
  use arg st, account, id
  signal on syntax name failed
  b = st~box(account, id)
  return .true
failed:
  return .false

hasId: procedure
  use arg lessons, id
  do l over lessons
    if l["id"] == id then return .true
  end
  return .false

toolsListBulk: procedure
  use arg mcp
  n = 0
  do t over mcp~tools
    if t[4] == "" & t[1] \== "teach.interests" then n = n + 1
  end
  return n

::class TestDevice
::attribute seed
::attribute spki
::attribute id
::attribute token
::method init
  expose seed spki
  s = .stream~new("/dev/urandom")
  s~open("read")
  seed = s~charIn(, 32)~c2x~lower
  s~close
  pub = .Ed25519~keypair(seed)["public"]
  spki = ("302a300506032b6570032100" || pub)~x2c~encodeBase64

::requires "CmTeachMcp.cls"
::requires "CmTeachLog.cls"
