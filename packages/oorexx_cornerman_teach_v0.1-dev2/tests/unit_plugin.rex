/* unit_plugin.rex -- Teach as a Cornerman plugin: TP01-TP11 (REQ-00013643, sha256 83062fd6...cdf52).
 * Contract: sphere cornerman-plugins, DESIGN.md v0.1 (sealed 39414ec1...ce67). The core is not built yet (dev23),
 * so the surface is called with CmPluginContextDouble, which holds only what contract 2.5 lists.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026. Package oorexx_cornerman_teach v0.1-dev2.
 * Usage: rexx tests/with_crypto.rex tests/unit_plugin.rex WORKDIR                                       */
numeric digits 20
use arg work
work = work~strip
if work == "" then work = "/tmp/cmteach-plugin"
.local~cmt.pass = 0
.local~cmt.fail = 0
.local~cmt.known = 0
call SysFileTree work, "x.", "DO"
if x.0 > 0 then ok = .CmFs~removeTree(work)
ok = .CmFs~makeDirs(work)
parse source . . me
pkg = filespec("location", me)
pkg = pkg~left(pkg~length - 1)
pkg = filespec("location", pkg)

/* ---------------- the manifest (TP01, TP03, TP04, TP11) ---------------- */
m = .CmTeachJson~parse(readAll(pkg"cornerman.plugin.json"))
need = "schema id version title summary credits package surface placement requires scopes tools actions doors data meters events inbound console settings seals sphere"
missing = ""
do w over need~makeArray(" ")
  if \m~hasIndex(w) then missing = missing w
end
call check "TP01a", missing == "" & m["schema"] == "cornerman.plugin/1" & m["id"] == "teach" & m["surface"] == "CmTeachSurface", "every contract 2.1 field is present; schema cornerman.plugin/1, id teach" missing
reserved = "cornerman hold slot opinion policy fronted service oauth admin account console plugin job"
bad = ""
do t over m["tools"]
  if t["name"]~left(6) \== "teach." then bad = bad t["name"]
  if t~hasIndex("ticket") then bad = bad t["name"]"(ticket)"
end
do a over m["actions"]
  if wordpos(a["name"]~left(a["name"]~pos(".") - 1), reserved) > 0 then bad = bad a["name"]
end
do d over m["doors"]
  if d["path"]~left(7) \== "/teach/" then bad = bad d["path"]
  if d["maxBytes"]~text > 16777216 then bad = bad d["path"]"(size)"
end
call check "TP01b", bad == "" & wordpos("teach", reserved) = 0, "tool names teach.<verb>, no ticket on a tool, doors under /teach/ within the core's ceilings" bad
hashesOk = .true
do f over m["package"]["files"]
  if .SHA256~new(readAll(pkg || f["path"]))~digest~lower \== f["sha256"] then hashesOk = .false
end
call check "TP01c", m["package"]["files"]~items == 4 & hashesOk, "the manifest's sha256 for every loaded file matches the file"
call check "TP01d", .SHA256~new(readAll(pkg"tests/TP_EXPECTATIONS.txt"))~digest~lower == m["seals"]["sha256"], "the seals entry pins the posted expectations by sha256"

schemaOk = .true
do t over m["tools"]
  do which over .array~of("inputSchema", "outputSchema")
    s = t[which]
    if s["$schema"] \== "https://json-schema.org/draft/2020-12/schema" | s["type"] \== "object" then schemaOk = .false
    if s["additionalProperties"]~value then schemaOk = .false
  end
end
call check "TP03a", schemaOk, "every tool has 2020-12 input and output schemas, objects, additionalProperties false"
ann = ""
do t over m["tools"]
  ann = ann t["name"]"="t["effect"]"/"t["idempotent"]~text
end
call check "TP04", ann == " teach.for=READ/true teach.lesson=READ/true teach.interests=READ/true teach.report=WRITE/false teach.propose=WRITE/false", "annotations: three READ idempotent, two WRITE not idempotent"

/* TP02: every method named in the manifest is PROTECTED on the surface */
names = .Array~new
do t over m["tools"]
  names~append(t["method"])
end
do a over m["actions"]
  names~append(a["method"])
end
do d over m["doors"]
  names~append(d["handler"])
end
names~append("export")
names~append("erase")
notProt = ""
do n over names
  st = protectedState(.CmTeachSurface, n)
  if st \== "PROTECTED" then notProt = notProt n"("st")"
end
call check "TP02", notProt == "", names~items "manifest methods all exist and are PROTECTED on CmTeachSurface" notProt

/* input schemas accept good calls and refuse bad ones (the core's job, PM03; checked here so the schemas mean it) */
tool. = .nil
do t over m["tools"]
  tool.[t["name"]] = t
end
good = .array~of(.array~of("teach.for", '{"url":"https://shop.example/kettle"}'), .array~of("teach.for", '{"host":"hostA","cwd":"/srv"}'), -
  .array~of("teach.lesson", '{"id":"L1"}'), .array~of("teach.interests", '{}'), .array~of("teach.report", '{"id":"L5","results":[{"step":2,"result":"NOT_FOUND"}]}'), -
  .array~of("teach.propose", '{"draft":{"kind":"BROWSER","title":"t","steps":[]}}'))
badIn = .array~of(.array~of("teach.for", '{}'), .array~of("teach.for", '{"url":"file:///etc/passwd"}'), .array~of("teach.lesson", '{"id":"../x"}'), -
  .array~of("teach.report", '{"id":"L5","results":[{"step":1,"result":"MAYBE"}]}'), .array~of("teach.report", '{"id":"L5","results":[]}'), -
  .array~of("teach.propose", '{"draft":{"kind":"SHELL","title":"t","steps":[]}}'), .array~of("teach.lesson", '{"id":"L1","extra":1}'))
ok = .true
do g over good
  e = .SchemaCheck~errors(.CmTeachJson~parse(g[2]), tool.[g[1]]["inputSchema"])
  if e~items > 0 then do
    ok = .false
    say "  good input refused:" g[1] g[2] e[1]
  end
end
do b over badIn
  if .SchemaCheck~errors(.CmTeachJson~parse(b[2]), tool.[b[1]]["inputSchema"])~items = 0 then do
    ok = .false
    say "  bad input accepted:" b[1] b[2]
  end
end
call check "TP03b", ok, good~items "good calls pass and" badIn~items "bad calls fail the input schemas"

/* ---------------- the surface with a context (TP05-TP07, TP10) ---------------- */
root = work"/store"
coreLog = .CmLoggerDouble~new("cornerman.teach")
book = .nil
sf = .CmTeachSurface~new(root, book, coreLog)
tom = .CmPluginContextDouble~new("tom@personal.example", "claude-desktop")
ann = .CmPluginContextDouble~new("ann@other.example", "anns-client")
door = .CmPluginContextDouble~new("", "DEVICE")

code = sf~actionIssueCode(tom, dir("profile", "personal"))["code"]
devA = .TestDevice~new
r = .CmTeachJson~parse(sf~doorPair(door, "", .CmTeachJson~write(dir("code", code, "publicKey", devA~spki, "name", "laptop")))[2])
devA~id = r["deviceId"]
devA~token = r["token"]
call check "TP07a", r["status"] == "PAIRED", "pairing through the surface's door"
lesson = browserLesson("Track the price of a kettle", "https://shop.example/kettle")
e1 = entry(devA, "L1", 1, "", lesson)
a = sf~doorSync(door, "Bearer" devA~token, .CmTeachJson~write(e1))
call check "TP07b", a[1] == 200 & .CmTeachJson~parse(a[2])["status"] == "SEALED", "sync through the surface's door seals (SR01-SR08 run unchanged in unit_teach)"
bad = entry(devA, "L2", 1, "", lesson)
bad["body"]["lesson"]["title"] = "changed"
call check "TP07c", .CmTeachJson~parse(sf~doorSync(door, "Bearer" devA~token, .CmTeachJson~write(bad))[2])["reason"] == "DIGEST_MISMATCH", "a refused sync through the surface answers as before"
call check "TP07d", sf~doorSync(door, "Bearer" "00"~copies(32), "{}")[1] == 401, "an unknown device token is 401 at the door (the entry stays queued on the device)"

tl = terminalLesson("hostA", "deploy checklist")
x = sf~doorSync(door, "Bearer" devA~token, .CmTeachJson~write(entry(devA, "T1", 1, "", tl)))
e5 = entry(devA, "L5", 1, "", browserLesson("Second kettle lesson", "https://shop.example/kettle"))
x = sf~doorSync(door, "Bearer" devA~token, .CmTeachJson~write(e5))

outs = .Array~new
r = sf~toolFor(tom, dir("url", "https://shop.example/x"))
outs~append(.array~of("teach.for", r))
r2 = sf~toolFor(tom, dir("host", "hostB"))
r3 = sf~toolFor(tom, dir("host", "hostA"))
outs~append(.array~of("teach.for", r3))
call check "TP05a", r["lessons"]~items == 2 & r2["lessons"]~items == 0 & r3["lessons"]~items == 1, "teach.for through the surface: by site, and terminal lessons only for their own host (TT20)"
r = sf~toolLesson(ann, dir("id", "L1"))
call check "TP05b", r~hasIndex("error") & r["error"]["code"] == "NOT_FOUND", "another tenant's caller gets NOT_FOUND"
tom~settingsBook["scope"] = dir("kinds", "BROWSER", "sites", "other.example")
r = sf~toolFor(tom, dir("url", "https://shop.example/x"))
r2 = sf~toolFor(tom, dir("host", "hostA"))
tom~settingsBook~remove("scope")
call check "TP05c", r["lessons"]~items == 0 & r2["lessons"]~items == 0, "the client's scope (kinds and sites, G4 interim via context settings) narrows what it sees"
r = sf~toolReport(tom, dir("id", "L5", "results", .array~of(dir("step", "2", "result", "NOT_FOUND"))))
outs~append(.array~of("teach.report", r))
r2 = sf~toolLesson(tom, dir("id", "L5"))
outs~append(.array~of("teach.lesson", r2))
call check "TP05d", r["lessonState"] == "NEEDS_RETEACH" & r2["lesson"]["steps"]~items == 0, "NEEDS_RETEACH withholds the steps (TT06)"
r = sf~toolPropose(tom, dir("draft", browserLesson("model's idea", "https://shop.example/kettle")))
outs~append(.array~of("teach.propose", r))
pid = r["id"]
r2 = sf~toolLesson(tom, dir("id", pid))
call check "TP05e", r["state"] == "PROPOSED" & r2["error"]["code"] == "NOT_FOUND", "a proposal is not served (TT07)"
v = sf~viewProposals(tom, .Directory~new)
call check "TP05f", v["proposals"]~items == 1 & v["proposals"][1]["id"] == pid, "the proposals panel lists it for the user"
s = sf~actionSealProposal(tom, dir("id", pid))
s2 = sf~actionSealProposal(tom, dir("id", pid))
call check "TP05g", s["status"] == "SEALED" & s2["error"]["code"] == "CONFLICT", "the user's seal (ticketed action) serves it; sealing twice is CONFLICT"
r = sf~toolInterests(tom, dir("topic", "kettle"))
outs~append(.array~of("teach.interests", r))
r3 = sf~toolLesson(tom, dir("id", "L1"))
outs~append(.array~of("teach.lesson", r3))

/* TP03c: every answer above matches its output schema, after a JSON round trip */
ok = .true
do o over outs
  e = .SchemaCheck~errors(.CmTeachJson~parse(.CmTeachJson~write(o[2])), tool.[o[1]]["outputSchema"])
  if e~items > 0 then do
    ok = .false
    say "  output off schema:" o[1] e~makeString("L", "; ")
  end
end
call check "TP03c", ok & outs~items == 7, outs~items "answers match their tools' output schemas"

/* TP06: errors carry only the core's codes and the contract's shape */
errs = .array~of(sf~toolLesson(ann, dir("id", "L1")), sf~toolReport(tom, dir("id", "L1", "results", .array~of(dir("step", 1, "result", "MAYBE")))), -
  sf~toolPropose(tom, dir("draft", dir("kind", "SHELL"))), sf~actionRevokeDevice(tom, dir("deviceId", "nope")), sf~actionSealProposal(tom, dir("id", "L1")))
shapeOk = .true
codes = ""
do e over errs
  if \e~hasIndex("error") then shapeOk = .false
  else do
    b = e["error"]
    codes = codes b["code"]
    do k over .array~of("code", "plugin", "retryable", "detail", "requestId")
      if \b~hasIndex(k) then shapeOk = .false
    end
    if wordpos(b["code"], .CmTeachSurface~CODES) = 0 | b["plugin"] \== "teach@0.1" then shapeOk = .false
  end
end
call check "TP06", shapeOk, "errors use only the core's codes, with code, plugin, retryable, detail, requestId:" codes

/* TP10: the core's logger has the lines; no token or code in any of them */
joined = coreLog~lines~makeString("L", "0a"x) || "0a"x || tom~log~lines~makeString("L", "0a"x)
call check "TP10", coreLog~lines~items > 5 & tom~log~lines~items > 3 & joined~pos(devA~token) = 0 & joined~pos(code) = 0, "the store and the surface log through the context's logger cornerman.teach; no token or code in it"

/* TP11: interim forms marked and real */
jl = sf~store~journalLines("tom@personal.example")
call check "TP11", m["inbound"]["mode"] == "INSPECT_AFTER_VERIFY" & m["inbound"]["note"]~pos("INTERIM (G3)") > 0 & m["data"][3]["note"]~pos("INTERIM (G1, G2)") > 0 -
  & jl~makeString("L", " ")~pos("SCRUB=NOT_WIRED") > 0 & SysFileExists(root"/master.key"), "G1-G3 interim forms are declared in the manifest and are what the code does"

/* ---------------- export and erase (TP08, TP09) ---------------- */
annCode = sf~actionIssueCode(ann, dir("profile", "personal"))["code"]
devB = .TestDevice~new
r = .CmTeachJson~parse(sf~doorPair(door, "", .CmTeachJson~write(dir("code", annCode, "publicKey", devB~spki, "name", "ann's laptop")))[2])
devB~id = r["deviceId"]
devB~token = r["token"]
x = sf~doorSync(door, "Bearer" devB~token, .CmTeachJson~write(entry(devB, "A1", 1, "", browserLesson("Ann's lesson", "https://ann.example/"))))
zip = sf~export(tom)
za = .Archive~parseZip(zip)
names = za~names
want = "export.json devices.json journal.json lessons/L1.json lessons/T1.json lessons/L5.json lessons/" || pid || ".json"
have = names~makeString("L", " ")
allThere = .true
do w over want~makeArray(" ")
  if wordpos(w, have) = 0 then allThere = .false
end
texts = ""
jsonOk = .true
do n over names
  t = za~extractBytes(n)
  texts = texts || t
  if \parses(t) then jsonOk = .false
end
masterKey = readAll(root"/master.key")~strip
secretsOut = texts~pos(devA~token) = 0 & texts~pos(masterKey) = 0 & texts~pos(.SHA256~new(devA~token)~digest~lower) = 0 & texts~pos('"key"') = 0 & texts~pos('"salt"') = 0 & texts~pos("tokenSha256") = 0
ex = .CmTeachJson~parse(za~extractBytes("export.json"))
rfc = rfc3339(ex["exportedAt"]) & rfc3339(.CmTeachJson~parse(za~extractBytes("devices.json"))[1]["pairedAt"])
call check "TP08a", allThere & jsonOk & texts~pos("Ann's lesson") = 0, "export is a ZIP of UTF-8 JSON with every lesson, devices and journal, and nothing of another tenant"
call check "TP08b", secretsOut, "the export holds no token, token hash, lesson key, salt or master key"
call check "TP08c", rfc, "times in the export are RFC 3339 UTC"
call known "TP08d", zipDates(zip), "ZIP entry dates: oorexx_archive's ZipWriter writes 1980-01-01 00:00 for every entry; contract 5.4 asks for no 1980 zero dates; asked of the archive's owner"

n = sf~erase(tom)
call SysFileTree root"/*", "f.", "FOS"
left = 0
do i = 1 to f.0
  if f.i~right(10) == "master.key" then iterate
  if readAll(f.i)~pos("tom@personal.example") > 0 then left = left + 1
end
gone = \SysIsFileDirectory(root"/tenants/"sf~store~tenantOf("tom@personal.example"))
annStill = sf~toolLesson(.CmPluginContextDouble~new("ann@other.example"), dir("id", "A1"))
devGone = sf~doorSync(door, "Bearer" devA~token, .CmTeachJson~write(e1))[1] == 401
call check "TP09", n > 0 & left = 0 & gone & devGone & annStill["status"] == "OK", "erase leaves nothing of the tenant (lessons, journal, devices, codes, agent tokens); the other tenant is untouched"

say "unit_plugin:" .cmt.pass "PASS," .cmt.fail "FAIL," .cmt.known "KNOWN (not a pass)"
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

known: procedure
  use arg id, ok, what
  if ok then do
    .local~cmt.pass = .cmt.pass + 1
    say "PASS" id "ZIP entry dates are real dates"
  end
  else do
    .local~cmt.known = .cmt.known + 1
    say "KNOWN" id what
  end
  return

zipDates: procedure
  /* every central directory entry's DOS date is later than 1980-01-01 */
  use arg z
  p = 1
  do forever
    p = z~pos("504B0102"x, p)
    if p = 0 then leave
    date = z~substr(p + 14, 2)~reverse~c2d
    if date <= 33 then return .false
    p = p + 4
  end
  return .true

protectedState: procedure
  use arg cls, n
  signal on syntax name gone
  if cls~method(n~upper)~isProtected then return "PROTECTED"
  return "public"
gone:
  return "missing"

parses: procedure
  use arg t
  signal on syntax name bad
  x = .CmTeachJson~parse(t)
  return .true
bad:
  return .false

rfc3339: procedure
  use arg t
  if t~length < 20 then return .false
  return t~substr(5, 1) == "-" & t~substr(8, 1) == "-" & t~substr(11, 1) == "T" & t~substr(14, 1) == ":" & t~right(1) == "Z"

readAll: procedure
  use arg f
  s = .stream~new(f)
  s~open("read")
  t = s~charIn(1, s~chars)
  s~close
  return t

dir: procedure
  d = .Directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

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
  body["createdAt"] = "2026-12-21T15:00:00Z"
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

::requires "CmTeachSurface.cls"
::requires "CmPluginContextDouble.cls"
::requires "SchemaCheck.cls"
