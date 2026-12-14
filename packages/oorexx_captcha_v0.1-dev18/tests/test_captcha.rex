/* test_captcha.rex -- qualification for oorexx_captcha v0.1-dev18.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 * usage: rexx test_captcha.rex STATE_DIR SOLUTIONS_DIR [DIRECT_BRIDGE_JSON]
 */
parse arg stateDir solutionsDir bridge
if stateDir = "" | solutionsDir = "" then do
  say "usage: rexx test_captcha.rex STATE_DIR SOLUTIONS_DIR [DIRECT_BRIDGE_JSON]"
  exit 2
end
signal on syntax name testCrashed
numeric digits 20     /* microsecond clock values: 9 digits silently rounded them (dev10 finding) */
if stateDir = "-" then do
  stateDir = SysTempFileName("/tmp/captcha-test-?????????")
  call SysMkDir stateDir
end
if bridge = "default" then bridge = .CryptoForeignRuntimeInstaller~defaultDirectBridge
.local~captcha_pass = 0
.local~captcha_fail = 0

if bridge \= "" then do
  installed = .CryptoForeignRuntimeInstaller~install(bridge)
  .HMACSHA512~digest("00", "warm-up")
  e = .RuntimeImplementationSwitch~broker~lastEvidence
  call check e~outcomeCode = "COMPLETED", "HMAC-SHA-512 completed in Foreign Runtime (" || e~providerId || ")"
  call check e~providerId = "foreign.openssl.crypto", "HMAC-SHA-512 provider is foreign.openssl.crypto"
end
else say "NOTE native crypto only (no bridge given)"

/* ---------- reference implementations against the CRC catalogue ---------- */
crc = .CaptchaCrcFamily~new
call check crc~crc("123456789", x2d("8005"), 0, .true, .true, 0) = "BB3D", "CRC-16/ARC check BB3D"
call check crc~crc("123456789", x2d("1021"), x2d("FFFF"), .false, .false, 0) = "29B1", "CRC-16/CCITT-FALSE check 29B1"
call check crc~crc("123456789", x2d("1021"), 0, .true, .true, 0) = "2189", "CRC-16/KERMIT check 2189"
call check crc~crc("123456789", x2d("8005"), 0, .false, .false, 0) = "FEE8", "CRC-16/UMTS check FEE8"
b58 = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
bn = .CaptchaBaseNFamily~new
call check bn~encode("Hello World!", b58) = "2NEpo7TZRRrLZSi2U", "base58 'Hello World!'"
call check bn~encode("0000287fb4cd"x, b58) = "11233QC4", "base58 leading zeros"
call check bn~decode("11233QC4", b58) == "0000287fb4cd"x, "base58 decode round trip"
rle = .CaptchaRleFamily~new
sample = "41414141"x || "#" || "4242"x || "43"~x2c~copies(300)
enc = rle~encode(sample, "#", 3)
call check enc == "#A" || "04"x || "##" || "01"x || "BB" || "#C" || "ff"x || "#C" || "2d"x, "RLE escape, short run, 300-byte split"
call check rle~decode(enc, "#") == sample, "RLE round trip"

lo = 99
hi = 0
ks = .CaptchaKeyStream~new("00", "base-range")
do 600
  b = bn~pickBase(ks)
  lo = min(lo, b)
  hi = max(hi, b)
end
call check lo = 36 & hi = 62, "base-N tasks draw bases 36..62 only (dev1-dev4 drew 63 from a 62-char pool):" lo hi

pound = "c2a3"x
quote = "e28099"x
cs = .CaptchaStrokeSubmission~chars("it" || quote || "s " || pound || "15")
call check cs~items = 8 & cs[3] == quote & cs[6] == pound, "UTF-8 text splits into characters (pound sign, curly quote)"
p = .CaptchaStrokeSubmission~parse("CROP 1" || "0a"x || "TEXT " || pound || "1" || "0a"x || "GLYPH " || pound || " 0 0 9 9" || "0a"x || "STROKE 2 1,1 5,5" || "0a"x || "GLYPH 1 10 0 19 9" || "0a"x || "STROKE 2 12,1 12,8" || "0a"x)
call check p["error"] = "", "a multi-byte glyph is one GLYPH"

/* ---------- source screen ---------- */
call check .CaptchaSourceScreen~check("::routine X public" || "0a"x || "  address system 'ls'") \= "", "screen refuses ADDRESS"
call check .CaptchaSourceScreen~check("::routine X public" || "0a"x || "  interpret 'say 1'") \= "", "screen refuses INTERPRET"
call check .CaptchaSourceScreen~check("::routine X public" || "0a"x || "  call SysFileDelete 'x'") \= "", "screen refuses Sys* functions"
call check .CaptchaSourceScreen~check("::routine X public" || "0a"x || "  x = value('HOME',,'ENVIRONMENT')") \= "", "screen refuses value()"
call check .CaptchaSourceScreen~check("::routine X public" || "0a"x || "  value = 1; lines = 2; return value + lines") = "", "screen allows value/lines as variable names"

/* ---------- service: human lane ---------- */
config = .CaptchaConfig~new
config~stateDir = stateDir
config~batchSize = 3
config~refillCooldown = 600
config~flashMillis = 10
config~gapMillis = 10
config~echoLog = .false
config~challengeTtl = 120
config~syntheticFamilies = .true    /* the suite's fixtures; never offered by default */
config~documentLoopSeconds = 0       /* the suite ticks the document manager by hand */
config~humanGame = "simon"           /* the shape-sequence tests; the road has its own section */
service = .CaptchaService~new(config)
call check service~module_version = "0.1-dev18", "CaptchaService answers module_version"
call check .CaptchaSequencePool~module_lastChanged = "2026-12-14", "CaptchaSequencePool answers module_lastChanged"

c = service~humanChallenge("alice")
call check c["ok"]~text = "true", "challenge issued"
call check c["buttons"]~items = 4, "four buttons"
call check c["presses"] = 5, "five presses"
call check c["flash"] == .nil, "challenge JSON carries no flash order (Sonnet 5.5 finding)"
call check c["image"]~pos("/captcha/human/flash.gif?challenge=") = 1, "flash order offered only as an image"
gif = service~humanImage(c["challenge"])
call check gif~left(6) == "GIF89a" & gif~right(1) == ";", "flash image is a GIF89a"
call check service~humanImage(c["challenge"]) == "", "flash image is served once"
json = .CaptchaJson~encode(c)
leak = 0
do id over service~challengeAnswer(c["challenge"])
  if json~countStr('"' || id || '"') \= 1 then leak += 1
end
call check leak = 0, "each answer id appears once in the JSON (as its button), never as a sequence"
stringIds = .true
do b over c["buttons"]
  if json~pos('"id":"' || b["id"] || '"') = 0 then stringIds = .false
end
call check stringIds, "button ids always go out as JSON strings (an all-digit id went out as a number until dev18)"
answer = service~challengeAnswer(c["challenge"])~makeString("L", ",")
r = service~humanAnswer(c["challenge"], answer)
call check r["ok"]~text = "false", "instant answer refused as too fast"
call check r["error"]~pos("faster") > 0, "too-fast reason given"
call SysSleep 1.2
flashList = service~challengeAnswer(c["challenge"])
wrong = flashList~copy
wrong[1] = wrong[2]
wrong[2] = flashList[1]
if wrong[1] = wrong[2] then wrong[1] = "x"
r = service~humanAnswer(c["challenge"], wrong~makeString("L", ","))
call check r["ok"]~text = "false", "wrong sequence refused"
r = service~humanAnswer(c["challenge"], answer)
call check r["error"] = "unknown or used challenge", "challenge dropped after attempts used"

c = service~humanChallenge("alice")
call SysSleep 1.2
good = service~challengeAnswer(c["challenge"])~makeString("L", ",")
r = service~humanAnswer(c["challenge"], good)
call check r["ok"]~text = "true", "correct sequence passes"
token = r["token"]
v = service~verifyToken(token)
call check v["valid"]~text = "true", "human token verifies"
call check v["lane"] = "human", "token lane is human"
r = service~humanAnswer(c["challenge"], good)
call check r["ok"]~text = "false", "challenge is single use"
tampered = token~left(token~length - 1) || translate(token~right(1), "10", "01abcdef23456789")
call check service~verifyToken(tampered)["valid"]~text = "false", "tampered token refused"

c = service~humanChallenge("alice")
call check c["ok"]~text = "true", "third sequence of batch"
c = service~humanChallenge("alice")
call check c["ok"]~text = "false", "batch used up: human lane closed in cooldown"
call check c["llmLane"]~pos("/captcha/llm/request") = 1, "exhausted reply points to the LLM lane"
c = service~humanChallenge("bob")
call check c["ok"]~text = "true", "other account unaffected"

service2 = .CaptchaService~new(config)
c = service2~humanChallenge("alice")
call check c["ok"]~text = "false", "cooldown survives restart (only batch, salt and index on disk)"
config~refillCooldown = 0
service3 = .CaptchaService~new(config)
c = service3~humanChallenge("alice")
call check c["ok"]~text = "true", "next batch precomputed after cooldown"
call check service3~pool~precomputedCount >= 6, "batches 1 (re-derived) and 2 precomputed"

/* ---------- service: LLM lane ---------- */
sandbox = service~judge~sandbox
if sandbox~name \= "bwrap" then do
  say "SKIP (environment) no bubblewrap on this host: execution tests not run"
  t = service~llmRequest("agent-1", "test", "crc16")
  r = service~llmSubmit(t["task"], "::routine X public" || "0a"x || "  return 1")
  call check r["ok"]~text = "false", "without a jail a submission is never executed (fail closed)"
  call check r["detail"]~pos("no jail") > 0, "fail-closed reason reported"
  signal summary
end
sandbox~cpuSeconds = 3
sandbox~wallSeconds = 6
do familyId over .array~of("crc16", "basen", "rle")
  t = service~llmRequest("agent-1", "Claude (Opus 5.5)", familyId)
  call check t["ok"]~text = "true", familyId "task issued"
  task = service~task(t["task"])
  source = fillSolution(solutionsDir, task)
  r = service~llmSubmit(t["task"], "/* broken */" || "0a"x || "::routine NOPE public" || "0a"x || "  return 0")
  call check r["ok"]~text = "false", familyId "wrong routine name fails (" || r["passed"] || "/" || r["total"] || ")"
  r = service~llmSubmit(t["task"], source)
  call check r["ok"]~text = "true", familyId "reference solution passes" r["passed"] || "/" || r["total"] r["detail"]
  if r["ok"]~text = "true" then do
    call check service~verifyToken(r["token"])["lane"] = "llm", familyId "token lane is llm"
    call check SysFileExists(stateDir || "/harvest/" || familyId || "/" || t["task"] || "/CREDITS.txt"), familyId "solution harvested with credits"
  end
  r = service~llmSubmit(t["task"], source)
  call check r["error"] = "task already solved", familyId "solved task cannot be replayed"
end

t = service~llmRequest("agent-2", "test", "crc16")
r = service~llmSubmit(t["task"], "::routine X public" || "0a"x || "  address system 'id'")
call check r["detail"]~pos("screen:") = 1, "screened submission is never executed"
loopTask = service~llmRequest("agent-2", "test", "crc16")
spin = "::routine" loopTask["routines"][1] "public" || "0a"x || "  do forever" || "0a"x || "  end"
r = service~llmSubmit(loopTask["task"], spin)
call check r["ok"]~text = "false", "infinite loop killed by CPU/wall limit:" r["detail"]~left(60)

/* ---------- sites: the account is the page that embeds the captcha ---------- */
book = service~sites
reg = book~add("Example shop", "https://shop.example", service~entropyForTests)
siteKey = reg["siteKey"]
secret = reg["secret"]
call check siteKey~left(3) = "sk_", "site registered with a public key"
call check book~checkSecret(siteKey, secret), "site secret checks"
call check \book~checkSecret(siteKey, secret || "x"), "wrong secret refused"
call check .stream~new(stateDir || "/sites.book")~charin(1, 4000)~pos(secret) = 0, "secret itself is not stored"
call check service~originAllowed(siteKey, "https://shop.example"), "registered origin allowed"
call check \service~originAllowed(siteKey, "https://evil.example"), "other origin refused for the site"
c = service~humanChallenge(siteKey, "https://evil.example")
call check c["ok"]~text = "false", "widget on an unregistered origin gets no challenge"
c = service~humanChallenge(siteKey, "https://shop.example")
call SysSleep 1.2
r = service~humanAnswer(c["challenge"], service~challengeAnswer(c["challenge"])~makeString("L", ","))
siteToken = r["token"]
call check r["ok"]~text = "true", "human passes the site's captcha"
v = service~siteVerify(siteKey, "wrong", siteToken)
call check v["success"]~text = "false", "siteverify refuses a bad secret"
otherToken = service~tokens~issue("human", "someone-else")
v = service~siteVerify(siteKey, secret, otherToken)
call check v["error"] = "token was issued for another site", "siteverify refuses another site's token"
v = service~siteVerify(siteKey, secret, siteToken)
call check v["success"]~text = "true", "siteverify admits the site's own token"
v = service~siteVerify(siteKey, secret, siteToken)
call check v["error"] = "token spent", "a token admits one submission"
t = service~llmRequest(siteKey, "test", "rle")
call check t["ok"]~text = "true", "an LLM can take the LLM lane for the site"
config~requireRegisteredSite = .true
c = service~humanChallenge("not-a-site")
call check c["error"] = "account is not a registered site", "requireRegisteredSite refuses unknown accounts"
config~requireRegisteredSite = .false

/* ---------- stroke material: OCR training paid as admission ---------- */
nl = "0a"x
strokesLT = strokeSet(.array~of("4 20,8 20,40 40,40", "4 55,8 85,8", "4 70,8 70,40"))
matLT = .CaptchaRaster~new(110, 48, .CaptchaRaster~penMask(110, 48, strokesLT)~pixels~translate("1e"x || "eb"x, "01"x || "00"x))
r = service~materialPost("poster-mat", "no", "0,0,110,48", matLT~toPgm, pass(service, "poster-mat"))
call check r["error"]~pos("public") > 0, "material must be declared public"
r = service~materialPost("poster-mat", "yes", "0,0,110,48", "not a pgm", pass(service, "poster-mat"))
call check r["error"]~pos("material refused") = 1, "non-PGM material refused"
r = service~materialPost("poster-mat", "yes", "0,0,110,48", matLT~toPgm)
call check r["error"]~pos("captcha pass") > 0, "material needs a captcha pass"
r = service~materialPost("poster-mat", "yes", "0,0,110,48", matLT~toPgm, pass(service, "poster-mat"))
call check r["ok"]~text = "true", "material posted and cut into" r["crops"]~items "crop"
t = service~llmRequest("poster-mat", "test", "strokes")
call check t["ok"]~text = "false", "poster is not issued its own material"
config~taskAttempts = 5
t = service~llmRequest("tracer-a", "Claude (Opus 5.5)", "strokes")
config~taskAttempts = 3
call check t["ok"]~text = "true", "stroke task issued with" t["crops"] "crop"
call check service~taskCrop(t["task"], 1)~left(6) == "GIF89a", "crop served as a greyscale GIF"
goodLT = "CROP 1" || nl || "TEXT LT" || nl || "GLYPH L 16 4 44 44" || nl || "STROKE 4 20,8 20,40 40,40" || nl
goodLT ||= "GLYPH T 51 4 89 44" || nl || "STROKE 4 55,8 85,8" || nl || "STROKE 4 70,8 70,40" || nl
shifted = "CROP 1" || nl || "TEXT LT" || nl || "GLYPH L 16 4 44 44" || nl || "STROKE 4 26,14 26,46 46,46" || nl
shifted ||= "GLYPH T 51 4 89 44" || nl || "STROKE 4 61,14 91,14" || nl || "STROKE 4 76,14 76,46" || nl
r = service~llmSubmit(t["task"], shifted)
call check r["ok"]~text = "false", "strokes 6 px off the ink fail:" r["detail"]~left(70)
wide = goodLT~changeStr("STROKE 4 ", "STROKE 14 ")
r = service~llmSubmit(t["task"], wide)
call check r["detail"]~pos("precision") > 0, "a pen far wider than the ink fails precision"
soup = "CROP 1" || nl || "TEXT LT" || nl || "GLYPH L 16 4 44 44" || nl
do y = 8 to 40 by 2
  soup ||= "STROKE 4 20," || y "20," || (y + 2) || nl
end
soup ||= "STROKE 4 20,40 40,40" || nl || "GLYPH T 51 4 89 44" || nl || "STROKE 4 55,8 85,8" || nl || "STROKE 4 70,8 70,40" || nl
r = service~llmSubmit(t["task"], soup)
call check r["detail"]~pos("pixel fragments") > 0, "a cloud of stroke fragments is refused"
r = service~llmSubmit(t["task"], goodLT)
call check r["ok"]~text = "true", "true strokes pass:" r["detail"]~left(80)
call check service~verifyToken(r["token"])["lane"] = "llm", "stroke pass earns an llm token"
t = service~llmRequest("tracer-b", "Muse Spark 1.3", "strokes")
r = service~llmSubmit(t["task"], goodLT~changeStr("TEXT LT", "TEXT L"))
call check r["detail"]~pos("non-space characters") > 0, "glyph count must match the text"
lazy = "CROP 1" || nl || "TEXT LT" || nl || "GLYPH L 16 4 44 44" || nl || "STROKE 4 20,8 20,40 40,40" || nl || "GLYPH T 51 4 89 44" || nl || "STROKE 4 55,8 85,8" || nl
r = service~llmSubmit(t["task"], lazy)
call check r["ok"]~text = "false", "a glyph with missing strokes fails:" r["detail"]~left(70)
r = service~llmSubmit(t["task"], goodLT)
call check r["ok"]~text = "true", "second independent tracer passes"
call check service~counters["goldCrops"] = 1, "two accounts agreeing makes the crop gold"
call SysFileTree stateDir || "/material/*.sample.txt", "samples.", "FO"
call check samples.0 = 1, "training sample written for the gold crop"
/* operator inbox: material dropped beside the server */
strokesIT = strokeSet(.array~of("4 20,8 20,40", "4 55,8 85,8", "4 70,8 70,40"))
matIT = .CaptchaRaster~new(110, 48, .CaptchaRaster~penMask(110, 48, strokesIT)~pixels~translate("28"x || "f0"x, "01"x || "00"x))
call SysMkDir stateDir || "/material/inbox"
call writeFile stateDir || "/material/inbox/it.pgm", matIT~toPgm
call writeFile stateDir || "/material/inbox/it.boxes", "0,0,110,48"
t = service~llmRequest("tracer-c", "test", "strokes")
call check t["crops"] = 2, "task mixes the open inbox crop with the gold crop"
goodIT = "TEXT IT" || nl || "GLYPH I 16 4 24 44" || nl || "STROKE 4 20,8 20,40" || nl || "GLYPH T 51 4 89 44" || nl || "STROKE 4 55,8 85,8" || nl || "STROKE 4 70,8 70,40" || nl
goodLTbody = goodLT~substr(goodLT~pos("TEXT"))
first = service~task(t["task"])~strokeCrops[1]
if first["gold"] == "LT" then do
  wrongGold = "CROP 1" || nl || goodLTbody~changeStr("TEXT LT", "TEXT LI")~changeStr("GLYPH T", "GLYPH I") || "CROP 2" || nl || goodIT
  rightGold = "CROP 1" || nl || goodLTbody || "CROP 2" || nl || goodIT
end
else do
  wrongGold = "CROP 1" || nl || goodIT || "CROP 2" || nl || goodLTbody~changeStr("TEXT LT", "TEXT LI")~changeStr("GLYPH T", "GLYPH I")
  rightGold = "CROP 1" || nl || goodIT || "CROP 2" || nl || goodLTbody
end
r = service~llmSubmit(t["task"], wrongGold)
call check r["detail"]~pos("agreed text") > 0, "wrong text on the gold crop fails"
r = service~llmSubmit(t["task"], rightGold)
call check r["ok"]~text = "true", "right text on gold plus good strokes pass"

/* ---------- work orders: only a captcha pass may post (standing rule) ---------- */
nl = "0a"x
gate = "=== INSTRUCTIONS ===" || nl || "Tidy." || nl || "=== SOURCE ===" || nl || "::routine ECHOIT public" || nl || "  use strict arg d" || nl || "  return d" || nl
gate ||= "=== INPUTS ===" || nl || "00" || nl || "41" || nl || "4243" || nl
r = service~orderPost("poster-1", "restructure", "ECHOIT", "yes", gate)
call check r["error"]~pos("requires a captcha pass") > 0, "post without a pass token refused"
r = service~orderPost("poster-1", "restructure", "ECHOIT", "yes", gate, "not-a-token")
call check r["error"]~pos("not accepted") > 0, "post with a forged token refused"
r = service~orderPost("poster-1", "restructure", "ECHOIT", "yes", gate, pass(service, "someone-else"))
call check r["error"]~pos("another account") > 0, "post with another account's token refused"
ticket = pass(service, "poster-1")
r = service~orderPost("poster-1", "restructure", "ECHOIT", "no", gate, ticket)
call check r["ok"]~text = "false", "post refused for another reason..."
call check service~verifyToken(ticket)["valid"]~text = "true", "...does not spend the token"
r = service~orderPost("poster-1", "restructure", "ECHOIT", "yes", gate, ticket)
call check r["ok"]~text = "true", "post with own pass token accepted"
call check r["tokenSpent"]~text = "true", "post reports the token spent"
call check service~verifyToken(ticket)["reason"] = "spent", "spent token no longer verifies"
r = service~orderPost("poster-1", "restructure", "ECHOIT", "yes", gate, ticket)
call check r["error"]~pos("spent") > 0, "a spent token cannot post again"
t = service~llmRequest("poster-1", "test", "order")
call check t["ok"]~text = "false", "poster is never issued its own order"
t = service~llmRequest("solver-1", "test", "order")
call check t["ok"]~text = "true", "another account is issued it"
r = service~llmSubmit(t["task"], "::routine ECHOIT public" || nl || "  use strict arg data" || nl || "  return data" || nl)
call check r["ok"]~text = "true", "solver earns a pass: post cost one, solve earned one"

/* ---------- work orders ---------- */
nl = "0a"x
order = "=== INSTRUCTIONS ===" || nl || "Make this readable." || nl
order ||= "=== SOURCE ===" || nl || "::routine BYTESUM public" || nl || "  use strict arg d" || nl
order ||= "  t = 0; do i = 1 to length(d); t = t + c2d(substr(d, i, 1)); end; return t" || nl
order ||= "=== INPUTS ===" || nl || "00" || nl || "010203" || nl || "ffff" || nl || "414243444546" || nl
r = service~orderPost("requester-1", "restructure", "BYTESUM", "no", order, pass(service, "requester-1"))
call check r["error"]~pos("public=yes") > 0, "order refused without public=yes"
r = service~orderPost("requester-1", "restructure", "BYTESUM", "yes", order || "my password is hunter2" || nl, pass(service, "requester-1"))
call check r["error"]~pos("secret-looking") > 0, "order with secret-looking text refused"
r = service~orderPost("requester-1", "restructure", "BYTESUM", "yes", order~changeStr("t = 0;", "address system 'id'; t = 0;"), pass(service, "requester-1"))
call check r["error"]~pos("screen") > 0, "requester source is screened too"
r = service~orderPost("requester-1", "restructure", "BYTESUM", "yes", order, pass(service, "requester-1"))
call check r["ok"]~text = "true", "restructure order accepted, oracle run in jail (" || r["vectors"] "vectors)"
restructureId = r["order"]
t = service~llmRequest("visitor-1", "Claude (Opus 5.5)", "order")
call check t["ok"]~text = "true", "order task issued"
call check t["spec"]~pos(restructureId) > 0, "task carries the work order"
fix = "/* restructured */" || nl || "::routine BYTESUM public" || nl || "  use strict arg data" || nl
fix ||= "  total = 0" || nl || "  do i = 1 to length(data)" || nl || "    total = total + c2d(substr(data, i, 1))" || nl || "  end" || nl || "  return total" || nl
wrongFix = fix~changeStr("return total", "return total + 1")
r = service~llmSubmit(t["task"], wrongFix)
call check r["ok"]~text = "false", "behaviour change refused by oracle (" || r["passed"] || "/" || r["total"] || ")"
r = service~llmSubmit(t["task"], fix)
call check r["ok"]~text = "true", "restructured routine passes oracle:" r["detail"]
call check r["order"] = restructureId, "pass reports the order it fulfilled"
res = service~orderResult(restructureId, "requester-1")
call check res["status"] = "fulfilled", "order fulfilled"
call check res["solutions"]~items = 1, "requester sees one solution"
call check res["solutions"][1]["model"] = "Claude (Opus 5.5)", "solution credited to its declared model"
call check service~orderResult(restructureId, "someone-else")["error"] \== .nil, "other accounts cannot read results"
t = service~llmRequest("visitor-2", "test", "order")
call check t["ok"]~text = "false", "fulfilled order is not reissued"

order = "=== INSTRUCTIONS ===" || nl || "First byte is a 1-based index into the rest; reject an index outside the rest." || nl
order ||= "=== SOURCE ===" || nl || "::routine PICK public" || nl || "  use strict arg d" || nl || "  return c2d(substr(d, c2d(left(d, 1)) + 1, 1))" || nl
order ||= "=== INPUTS ===" || nl || "01aa" || nl || "020b0c" || nl || "030102ff" || nl
order ||= "=== ERROR_INPUTS ===" || nl || "050102" || nl || "00ff" || nl
r = service~orderPost("requester-1", "bounds", "PICK", "yes", order, pass(service, "requester-1"))
call check r["ok"]~text = "true", "bounds order accepted (" || r["vectors"] "vectors)"
t = service~llmRequest("visitor-3", "test", "order")
call check t["spec"]~pos("bounds") > 0, "bounds task issued"
loose = "::routine PICK public" || nl || "  use strict arg d" || nl || "  return c2d(substr(d, c2d(left(d, 1)) + 1, 1))" || nl
r = service~llmSubmit(t["task"], loose)
call check r["ok"]~text = "false", "unchecked original fails the bounds order:" r["detail"]~left(50)
strict = "::routine PICK public" || nl || "  use strict arg d" || nl || "  n = c2d(left(d, 1))" || nl
strict ||= "  if n < 1 then raise syntax 88.900 array('index' n 'below 1')" || nl
strict ||= "  if n > length(d) - 1 then raise syntax 88.900 array('index' n 'beyond data')" || nl
strict ||= "  return c2d(substr(d, n + 1, 1))" || nl
r = service~llmSubmit(t["task"], strict)
call check r["ok"]~text = "true", "bounds-checked routine passes:" r["detail"]

slow = "::routine POPCOUNT public" || nl || "  use strict arg d" || nl || "  n = 0" || nl
slow ||= "  do i = 1 to length(d)" || nl || "    b = c2d(substr(d, i, 1))" || nl || "    do 8" || nl || "      n = n + b // 2" || nl || "      b = b % 2" || nl || "    end" || nl || "  end" || nl || "  return n" || nl
order = "=== INSTRUCTIONS ===" || nl || "Count the 1 bits. Make it fast." || nl || "=== SOURCE ===" || nl || slow || "=== INPUTS ===" || nl || "ff" || nl || "00" || nl || "0f" || nl
r = service~orderPost("requester-2", "optimise", "POPCOUNT", "yes", order, pass(service, "requester-2"))
call check r["error"]~pos("too fast to measure") > 0, "optimise order with trivial inputs refused"
heavy = "=== INSTRUCTIONS ===" || nl || "Count the 1 bits. Make it fast." || nl || "=== SOURCE ===" || nl || slow || "=== INPUTS ===" || nl
do k = 1 to 4
  heavy ||= ("5a" || d2x(k * 17, 2) || "c3")~copies(25000) || nl
end
heavy ||= "ff" || nl
r = service~orderPost("requester-2", "optimise", "POPCOUNT", "yes", heavy, pass(service, "requester-2"))
call check r["ok"]~text = "true", "optimise order accepted, original takes" r["oracleSeconds"] "s"
t = service~llmRequest("visitor-4", "test", "order")
call check t["spec"]~pos("faster") > 0, "optimise task issued"
r = service~llmSubmit(t["task"], slow)
call check r["ok"]~text = "false", "unoptimised copy refused:" r["detail"]~left(60)
fast = "::routine POPCOUNT public" || nl || "  use strict arg d" || nl || "  return countStr('1', x2b(c2x(d)))" || nl
r = service~llmSubmit(t["task"], fast)
call check r["ok"]~text = "true", "optimised routine passes:" r["detail"]
call check service~orderResult(r["order"], "requester-2")["solutions"][1]["seconds"] < 0.05, "requester sees the jail time of the solution"

r = service~orderPost("requester-3", "analysis", "", "yes", "=== INSTRUCTIONS ===" || nl || "Which month sold most?" || nl || "=== DATA ===" || nl || "jan,3" || nl || "feb,9" || nl, pass(service, "requester-3"))
call check r["ok"]~text = "true", "analysis order accepted"
analysisId = r["order"]
call check service~ordersOpen["orders"]~items >= 1, "open orders listed"
a = service~orderAnswer(analysisId, "Claude (Opus 5.5)", "February (9).")
call check a["ok"]~text = "true", "analysis answered"
call check a["token"] == .nil, "analysis answer earns no token"
call check service~orderResult(analysisId, "requester-3")["status"] = "answered", "requester sees the answer"
call check service~orderAnswer(restructureId, "x", "words")["error"] \== .nil, "free text cannot answer a code order"

/* ---------- a jail that cannot start is the server's fault ---------- */
real = service~judge~sandbox
call check service~judge~selfTest = "", "jail self-test passes on this host"
service~judge~sandbox = .BrokenJail~new
call check service~judge~selfTest~pos("Unexpected capabilities") > 0, "self-test reports the bwrap capabilities fault"
t = service~llmRequest("muse", "Muse Spark 1.3", "crc16")
r = service~llmSubmit(t["task"], "::routine" t["routines"][1] "public" || "0a"x || "  return 'FFFF'")
call check r["detail"]~pos("not counted") > 0, "jail fault reported as server fault:" r["detail"]~left(60)
call check r["attemptsLeft"] = 3, "jail fault does not burn an attempt"
service~judge~sandbox = real
r = service~llmSubmit(t["task"], "::routine" t["routines"][1] "public" || "0a"x || "  return 'FFFF'")
call check r["attemptsLeft"] = 2, "after repair the same task judges normally"

/* ---------- defaults: real work only (Tom Dyer: no problems for problems' sake) ---------- */
realConfig = .CaptchaConfig~new
realConfig~stateDir = stateDir || "/realwork"
realConfig~echoLog = .false
realConfig~documentLoopSeconds = 0
realConfig~humanGame = "simon"
call check realConfig~syntheticFamilies = .false, "generated maths families are off by default"
call check realConfig~challengeTtl = 25, "human challenge window is 25 s by default (was 120)"
realConfig~flashMillis = 10
realConfig~gapMillis = 10
real = .CaptchaService~new(realConfig)
r = real~llmRequest("visitor-x", "test")
call check r["error"]~pos("no open work") = 1, "with nothing open the lane says so"
call check r["work"]["orders"] = 0 & r["work"]["strokeCrops"] = 0, "and reports what is open"
r = real~llmRequest("visitor-x", "test", "crc16")
call check r["error"]~pos("not offered") > 0, "maths families cannot be requested by name"
job = "=== INSTRUCTIONS ===" || nl || "Tidy." || nl || "=== SOURCE ===" || nl || "::routine TWICE public" || nl || "  use strict arg d" || nl || "  return d || d" || nl
job ||= "=== INPUTS ===" || nl || "00" || nl || "41" || nl || "4243" || nl
r = real~orderPost("needs-work", "restructure", "TWICE", "yes", job, real~tokens~issue("human", "needs-work"))
call check r["ok"]~text = "true", "a real work order is posted"
r = real~llmRequest("visitor-x", "test")
call check r["ok"]~text = "true" & r["family"] = "order", "unspecified requests are given real work"
c = real~humanChallenge("visitor-h")
call SysSleep 1.2
r = real~humanAnswer(c["challenge"], real~challengeAnswer(c["challenge"])~makeString("L", ",") || "|412,388,520,301")
call check r["ok"]~text = "true", "human answer with reported press gaps passes (gaps logged, not enforced)"

/* ---------- document data manager (Tom Dyer: fetch, work through, delete, next) ---------- */
docs = service~documents
call check docs~refusal("https://archive.org/download/gov.uscourts.cand.431519/gov.uscourts.cand.431519.1.2.pdf")~pos("attachment") > 0, "court-record attachments are refused"
call check docs~refusal("https://archive.org/download/gov.uscourts.cand.431519/gov.uscourts.cand.431519.54.0.pdf") = "", "a main court document is accepted"
call check docs~hostAllowed("dn710202.ca.archive.org"), "archive.org mirrors are allowed hosts"
call check \docs~hostAllowed("archive.org.evil.example"), "look-alike hosts are not"
call check docs~refusal("../../etc/passwd")~pos("plain file names") > 0, "local entries cannot escape documents/incoming"
popplerHere = SysFileExists("/usr/bin/pdftotext") | SysFileExists("/usr/local/bin/pdftotext")
if \popplerHere then say "SKIP (environment) poppler not installed: document conversion tests not run"
else do
  body1 = .array~of("72 720 Case 3:23-cv-01092 Document 54 Filed 11/22/23 Page 1 of 3", "72 690 Defendant moves the Court to dismiss the complaint", "72 666 for lack of personal jurisdiction or improper venue.", "144 636 An indented block quote that must not become", "144 612 training material, line two of the quotation.", "72 582 ab", "72 558 The motion relies on a memorandum of law.")
  body2 = .array~of("72 720 Second page of the same filing, one line.")
  call writeFile stateDir || "/documents/incoming/test1.pdf", makePdf(.array~of(body1, body2))
  call writeFile stateDir || "/documents/incoming/test2.pdf", makePdf(.array~of(.array~of("72 720 The next document in the queue.")))
  call writeFile stateDir || "/documents/queue.txt", "# test queue" || nl || "https://evil.example/x.pdf" || nl || "test1.pdf" || nl || "test2.pdf" || nl
  outcome = docs~tick
  call check outcome = "started", "first queued document fetched and converted in the jail:" outcome
  call check docs~status["current"] = "test1.pdf", "the refused entry was skipped, test1 is current"
  current = docs~current
  texts = .array~new
  do id over current["crops"]
    texts~append(service~material~item(id)["gold"])
  end
  joined = texts~makeString("L", "|")
  call check current["crops"]~items = 5, "five usable lines cut (header, 3 body, page 2):" current["crops"]~items
  call check joined~pos("block quote") = 0, "indented block quotes are not cut"
  call check joined~pos("personal jurisdiction") > 0, "line text comes from the text layer"
  call check \SysFileExists(stateDir || "/documents/incoming/test1.pdf"), "incoming copy moved into the work area"
  t = service~llmRequest("doc-tracer", "test", "strokes")
  call check t["spec"]~pos("from the document's text layer") > 0, "stroke task gives the known text"
  work = current["work"]
  call check SysFileExists(work || "/doc.pdf"), "original PDF kept while the document is worked"
  call check docs~tick = "working", "document stays current until every crop is complete"
  do id over current["crops"]
    item = service~material~item(id)
    do who over .array~of("acct-1", "acct-2")
      fake = .directory~new
      fake["text"] = item["gold"]
      fake["glyphs"] = .array~new
      agreedNow = service~material~label(id, who, "model-" || who, fake)
    end
  end
  call check service~material~allComplete(current["crops"]), "every crop has two stroke sets"
  outcome = docs~tick
  call check outcome = "started", "finished document retired, next one started"
  call check \SysFileExists(work || "/doc.pdf"), "original PDF deleted after the document is done"
  call check docs~status["current"] = "test2.pdf", "the next queued document is current"
  ledger = .stream~new(stateDir || "/documents/ledger.txt")~charin(1, 4000)
  call check ledger~pos("DONE test1.pdf") > 0 & ledger~pos("SKIPPED https://evil.example/x.pdf") > 0, "ledger records DONE and SKIPPED"
  call SysFileTree stateDir || "/material/*.sample.txt", "samples.", "FO"
  call check samples.0 >= 5, "training samples written for the finished crops:" samples.0
end

/* ---------- cross the road (Tom Dyer: moves must meet the vehicle timings) ---------- */
roadE = .CaptchaEntropy~new
g = .CaptchaRoadGame~new(roadE)
call check g~bestTicks > 0 & g~bestTicks <= g~ticks - 24, "every generated road is solvable with time to spare (fastest" g~bestTicks "ticks)"
call check .CaptchaRoadGame~module_version = "0.1-dev18", "CaptchaRoadGame answers module_version"
f = g~fair
call check f["ok"], "issued road is not readable from one frame: dash" format(f["dashRate"], , 3) "one-frame" format(f["frameRate"], , 3) "windows" f["windows"]
call check f["dashRate"] >= g~minDashRate & f["dashRate"] <= g~maxDashRate, "difficulty is held in a band, not left to the draw"
pl = .directory~new
pl["dir"] = 1
pl["period"] = 2
pl["cells"] = "04"x || "00"x~copies(9)
pl["paces"] = .array~of("0:2", "4:4")
g2 = .CaptchaRoadGame~new(roadE)
g2~useLanes(.array~of(pl, pl~copy, pl~copy, pl~copy))
moved = ""
do k = 0 to 12
  moved = moved || g2~laneSpec[1]["shift"][k + 1]
end
call check moved = "0011112222333", "pace changes mid-run: a cell every 2 ticks, every 4 from tick 4 (" || moved || ")"
call check g2~occupied(1, 1, 5) & \g2~occupied(1, 2, 5) & g2~occupied(1, 2, 9) & g2~occupied(1, 3, 10), "vehicles follow the changed pace"
gate = .CaptchaPeerGate~new(10, 300)
call check gate~admit("203.0.113.5") = 0, "gate: a new caller goes straight in"
gate~opened("203.0.113.5", "c0")
gate~closed("203.0.113.5", "c0", .false)
call check gate~admit("203.0.113.5") = 0, "gate: the first failed go is free (people are learning the game)"
gate~opened("203.0.113.5", "c1")
gate~closed("203.0.113.5", "c1", .false)
w1 = gate~admit("203.0.113.5")
call check w1 > 8 & w1 <= 10, "gate: the second costs a wait (" || w1 || " s)"
gate~opened("203.0.113.5", "c2")
gate~closed("203.0.113.5", "c2", .false)
w2 = gate~admit("203.0.113.5")
call check w2 > 18 & w2 <= 20, "gate: the wait doubles (" || w2 || " s)"
gate~opened("203.0.113.6", "c3")
call check gate~admit("203.0.113.6") = 0, "gate: one go left unfinished is free too"
gate~opened("203.0.113.6", "c3b")
w3 = gate~admit("203.0.113.6")
call check w3 > 8, "gate: a second left unfinished costs a wait"
gate~opened("203.0.113.7", "c4")
gate~closed("203.0.113.7", "c4", .true)
call check gate~admit("203.0.113.7") = 0 & gate~admit("") = 0, "gate: a pass clears it; operator calls are not gated"
/* fixed lanes: lane 1 full except a 2-cell gap moving right a cell every 2
 * ticks; the gap covers the start column from 2.0 s to 3.0 s */
spec = .array~new
lane = .directory~new
lane["dir"] = 1
lane["period"] = 2
lane["cells"] = "0000"x || "04"x~copies(8)
spec~append(lane)
do 3
  empty = .directory~new
  empty["dir"] = -1
  empty["period"] = 2
  empty["cells"] = "00"x~copies(10)
  spec~append(empty)
end
call check g~useLanes(spec) = 8, "fixed road: fastest crossing is 8 ticks (step left to meet the gap)"
/* the swamp (Tom Dyer: "a swamp full of salt water crocodiles which go up
 * and down and bite"): one empty road lane, the median, a log lane moving
 * right a cell every 2 ticks (log at ring cells 0-3), a crocodile lane
 * moving left a cell every 4 ticks (head at ring cell 5, body 6-7), up for
 * 8 ticks (the last 2 sinking), down for 4 */
sw = .array~new
x = .directory~new; x["cells"] = "00"x~copies(10); x["dir"] = 1; x["period"] = 2; sw~append(x)
x = .directory~new; x["kind"] = "grass"; x["cells"] = "00"x~copies(10); x["dir"] = 1; x["period"] = 2; sw~append(x)
x = .directory~new; x["kind"] = "water"; x["cells"] = "0A"x~copies(4) || "00"x~copies(6); x["dir"] = 1; x["period"] = 2; sw~append(x)
x = .directory~new; x["kind"] = "water"; x["cells"] = "00"x~copies(5) || "0E0C0C"x || "00"x~copies(2); x["dir"] = -1; x["period"] = 4
x["dive"] = "8,4"; x["divePhase"] = 0; sw~append(x)
gs = .CaptchaRoadGame~new(roadE)
call check gs~useLanes(sw) > 0 & gs~rows = 6 & gs~median = 2 & gs~swamp = 2, "swamp board: solvable, median at band 2, two water lanes"
call check \gs~occupied(3, 5, 4) & gs~occupied(3, 9, 4), "a log is footing; open water is not"
call check gs~why(3, 9, 4)~pos("fell in the swamp") > 0, "open water: fell in the swamp"
call check gs~occupied(4, 4, 5) & gs~why(4, 4, 5)~pos("bitten") > 0, "the crocodile's head always bites"
call check \gs~occupied(4, 5, 5) & gs~dive(4, 6) = "sinking", "its back is footing while it is up (and while sinking)"
call check gs~occupied(4, 5, 9) & gs~why(4, 5, 9)~pos("dived") > 0, "standing on it when it is down is drowning"
run = .CaptchaRoadRun~new(gs, 0, 0)
call check run~move("U", 100) = "walking" & run~move("U", 400) = "walking" & run~row = 2, "across the road to the median"
call check run~move("U", 1100) = "walking" & run~col = 5, "onto the log as it passes the column"
call check run~look(1600) = "walking" & run~col = 6 & run~look(2100) = "walking" & run~col = 7, "the log carries the walker (where: column 6, then 7)"
call check run~move("U", 1600) = "walking" & run~col = 6 & run~move("U", 1750) = "crossed", "log, crocodile's back, far bank:" run~detail
run = .CaptchaRoadRun~new(gs, 0, 0)
state = run~move("U", 100)
state = run~move("U", 400)
state = run~move("U", 1100)
state = run~move("U", 1600)
call check run~look(2100) = "hit" & run~detail~pos("dived") > 0, "stay on the crocodile and it dives:" run~detail
run = .CaptchaRoadRun~new(gs, 0, 0)
state = run~move("U", 100)
state = run~move("U", 400)
state = run~move("U", 1100)
call check run~look(3600) = "hit" & run~detail~pos("swept off") > 0, "ride the log too long and it carries you off the board:" run~detail
run = .CaptchaRoadRun~new(gs, 0, 0)
state = run~move("U", 100)
state = run~move("U", 400)
call check run~move("U", 3100) = "walking" & run~look(3300) = "hit" & run~detail~pos("fell in") > 0, "step off the median into open water:" run~detail
/* press phases, logged (Claude (Sonnet 5.5): a script on the clock "will show up as a metronome") */
call check abs(.CaptchaRoadMath~sin(1) - 0.841470985) < 1e-6 & abs(.CaptchaRoadMath~cos(0) - 1) < 1e-6 & abs(.CaptchaRoadMath~sqrt(2) - 1.414213562) < 1e-6 & abs(.CaptchaRoadMath~ln(10) - 2.302585093) < 1e-6, "phase maths: sin, cos, sqrt, ln"
open4 = .array~new
do 4
  x = .directory~new; x["cells"] = "00"x~copies(10); x["dir"] = 1; x["period"] = 2; open4~append(x)
end
ge = .CaptchaRoadGame~new(roadE)
call check ge~useLanes(open4) = 5, "an empty road for timing tests"
run = .CaptchaRoadRun~new(ge, 0, 0)
do k = 1 to 5
  state = run~move("U", k * 250 + 60)
end
call check run~phaseNote = "5 presses, phase spread 0 ms", "presses on the tick: a metronome (" || run~phaseNote || ")"
run = .CaptchaRoadRun~new(ge, 0, 0)
do ms over .array~of(310, 790, 1010, 1440, 1600)
  state = run~move("U", ms)
end
parse value run~phaseNote with . "spread" spread "ms"
call check spread > 40, "presses spread across the tick (" || run~phaseNote || ")"
gw = .CaptchaRoadGame~new(roadE, 10, 4, 250, 100, 0.10, 0.15, 0.03, 3)
fw = gw~fair
call check gw~rows = 10 & gw~median = 5 & gw~bestTicks > 0, "issued swamp board: 4 road lanes, median, 3 water lanes, solvable (fastest" gw~bestTicks "ticks)"
call check fw["ok"] & fw["straightRate"] <= gw~maxStraightRate, "straight from kerb to bank without the median works at most" format(fw["straightRate"], , 3) "of the time"
call check fw["swampRate"] >= gw~minSwampRate & fw["swampWindows"] >= 3, "but the swamp can be crossed from the median: dash" format(fw["swampRate"], , 3) "one-frame" format(fw["swampFrame"], , 3)
chunk = gw~gif(8, 4)
call check chunk~left(6) == "GIF89a" & chunk~pos("21f904"x) > 0 & chunk~right(1) == ";", "a 4-tick chunk is a GIF of its own (" || chunk~length "bytes)"
good = "2050:U,2400:U,2600:U,2800:U,3000:U"
call check g~judge(good)["ok"], "stepping into the gap while it is there, then on, crosses"
v = g~judge("100:U,300:U,500:U,700:U,900:U")
call check \v["ok"] & v["detail"]~pos("hit") > 0, "walking straight out is hit:" v["detail"]
call check \g~judge("2050:U,3200:U,3300:U,3400:U,3500:U")["ok"], "dawdling in the lane gets hit when the gap moves on"
call check g~judge("2050:U,2100:U,2150:U,2200:U,2250:U")["ok"], "a quick dash through the open gap crosses"
call check g~judge("1930:U,2400:U,2600:U,2800:U,3000:U")["ok"], "a step 70 ms early is forgiven (GIF start jitter)"
call check \g~judge("1700:U,2400:U,2600:U,2800:U,3000:U")["ok"], "a step a whole tick early is not"
call check \g~judge("1000:L,1100:L,1200:U,2600:U,2800:U,3000:U,3200:U")["ok"], "no slipping between ticks: a 1.4 s wait in the lane is checked every tick"
call check g~judge("2050:U,2400:U")["detail"] = "did not reach the far side", "stopping halfway does not pass"
call check g~judge("x:U")["detail"]~pos("ms:U|D|L|R") > 0, "malformed moves are refused"
gif = g~gif
call check gif~left(6) == "GIF89a" & gif~right(1) == ";", "road GIF built"
/* live runs (Tom Dyer: a stateful request per press; Sonnet 5.5 found dev9 trusted page times) */
run = .CaptchaRoadRun~new(g)
do m over good~makeArray(",")
  parse var m ms ":" d
  state = run~move(d, ms)
end
call check state = "crossed", "live run: the good walk crosses"
run = .CaptchaRoadRun~new(g)
call check run~move("U", 100) = "walking" & run~move("U", 300) = "hit", "live run: stepping out into traffic is hit on the next press"
run = .CaptchaRoadRun~new(g)
dash = run~move("U", 100)
do ms = 101 to 104
  dash = run~move("U", ms)
end
call check dash = "hit", "a dash of presses 1 ms apart is still checked in every lane"
run = .CaptchaRoadRun~new(g)
call check run~move("U", 2050) = "walking" & run~move("U", 2051) = "walking", "a burst walks at top speed instead of teleporting"
call check run~move("U", 2052) = "walking" & run~move("U", 2053) = "walking" & run~move("U", 2054) = "crossed" & run~finishMs = 2050 + 4 * 120, "five presses at once cross no sooner than 4 x 120 ms (" || run~finishMs || ")"
call check \g~judge("100:U,100:U,100:U,100:U,100:U")["ok"], "zero-length stays are checked too"
run = .CaptchaRoadRun~new(g)
call check run~arrive(2, "U", 2400) = "walking" & run~moves = 0, "a press that overtakes the one before waits for it"
call check run~arrive(1, "U", 2050) = "walking" & run~moves = 2, "then both apply in order with their own arrival times"
config~humanGame = "road"
c = service~humanChallenge("road-player")
call check c["type"] = "road", "human lane serves the road game"
json = .CaptchaJson~encode(c)
call check json~pos("cells") = 0 & json~pos("period") = 0 & json~pos('"dir"') = 0, "no vehicle data in the challenge JSON"
r = service~roadStart(c["challenge"])
call check r["error"]~pos("after the road image") > 0, "cannot start before the image is fetched"
call check service~humanImage(c["challenge"])~left(6) == "GIF89a", "traffic served as a GIF"
call check service~humanImage(c["challenge"]) == "", "and only once"
call check service~challengeGame(c["challenge"])~useLanes(spec) = 8, "test: fixed lanes on the live challenge"
t0 = .CaptchaClock~micros
call check service~roadStart(c["challenge"], t0)["ok"]~text = "true", "live start stamped by the server"
call check service~roadStart(c["challenge"], t0)["error"] = "already started", "start only once"
n = 0
do m over good~makeArray(",")
  parse var m ms ":" d
  n += 1
  r = service~roadMove(c["challenge"], d, t0 + ms * 1000, n)
end
call check r["ok"]~text = "true" & r["state"] = "crossed", "server-stamped presses on time cross:" r["detail"]
call check service~verifyToken(r["token"])["lane"] = "human", "the crossing earns a human token"
r = service~roadMove(c["challenge"], "U", t0 + 4000000, 6)
call check r["error"] = "unknown or used challenge", "the walk is over once crossed"
/* dev18: presses as regular as a metronome, refused where a site asks */
metro = "2060:U,2310:U,2560:U,2810:U,3060:U"
do floor over .array~of(0, 30)
  config~defaultPolicy = "standard;road.minSpreadMs=" || floor
  c = service~humanChallenge("road-player-metro" || floor)
  x = service~humanImage(c["challenge"])
  x = service~challengeGame(c["challenge"])~useLanes(spec)
  t0 = .CaptchaClock~micros
  x = service~roadStart(c["challenge"], t0)
  n = 0
  do m over metro~makeArray(",")
    parse var m ms ":" d
    n += 1
    r = service~roadMove(c["challenge"], d, t0 + ms * 1000, n)
  end
  if floor = 0 then call check r["state"] = "crossed", "presses on every tick cross where the site sets no floor"
  else call check r["state"] = "hit" & r["error"]~pos("too regular") > 0, "and are refused where it asks for 30 ms of spread:" r["error"]
end
config~defaultPolicy = "standard"
config~defaultPolicy = "standard;road.minSeconds=5"
c = service~humanChallenge("road-player-floor")
x = service~humanImage(c["challenge"])
x = service~challengeGame(c["challenge"])~useLanes(spec)
t0 = .CaptchaClock~micros
x = service~roadStart(c["challenge"], t0)
n = 0
do m over good~makeArray(",")
  parse var m ms ":" d
  n += 1
  r = service~roadMove(c["challenge"], d, t0 + ms * 1000, n)
end
call check r["state"] = "hit" & r["error"]~pos("faster than this site allows") > 0, "a site's time floor (road.minSeconds 5) turns a 3 s crossing away:" r["error"]
config~defaultPolicy = "standard"
c = service~humanChallenge("road-player")
gifBytes = service~humanImage(c["challenge"])
call check service~challengeGame(c["challenge"])~useLanes(spec) = 8, "test: fixed lanes again"
call check service~roadStart(c["challenge"])["ok"]~text = "true", "live start on the real clock"
r = service~roadMove(c["challenge"], "U")
r = service~roadMove(c["challenge"], "U")
call check r["state"] = "hit", "presses sent at once on the real clock walk into traffic:" r["error"]
call check service~humanAnswer(c["challenge"], good)["error"] = "unknown or used challenge", "a hit ends the challenge"
c = service~humanChallenge("road-player")
r = service~humanAnswer(c["challenge"], good)
call check r["error"]~pos("played live") > 0, "page-reported move times are no longer accepted"
/* traffic chunks on the server's clock (Claude (Sonnet 5.5)) and where */
config~defaultPolicy = "standard"
c = service~humanChallenge("road-chunks")
call check c["chunkTicks"] = 4 & c["lookaheadMs"] = 500, "the challenge names the chunk size and lookahead (policy; 0.5 s ahead since dev17)"
id = c["challenge"]
call check service~roadFrames(id, 4)["error"]~pos("start the road") > 0, "no frames before the start"
call check service~humanImage(id)~left(6) == "GIF89a", "the first chunk is the image"
t0 = .CaptchaClock~micros
call check service~roadStart(id, t0)["ok"]~text = "true", "start"
call check service~roadFrames(id, 4, t0)["status"] = 409 & service~roadFrames(id, 4, t0 + 500000)~hasIndex("gif"), "frames from tick 4 open at 0.5 s (4 x 250 - 500 ms)"
f = service~roadFrames(id, 8, t0 + 1000000)
call check f["status"] = 409 & f["error"]~pos("from 1500 ms") > 0, "frames from tick 8 at 1.0 s: too early"
call check service~roadFrames(id, 8, t0 + 1500000)~hasIndex("gif"), "and open at 1.5 s"
call check service~roadFrames(id, 6, t0 + 9000000)["status"] = 400, "only whole chunks"
w = service~roadWhere(id, t0 + 300000)
call check w["state"] = "walking" & w["row"] = 0, "where: still on the kerb"
c = service~humanChallenge("gate-test", "", "198.51.100.9")
call check c["ok"]~text = "true", "a caller with an address gets a challenge"
c = service~humanChallenge("gate-test", "", "198.51.100.9")
c = service~humanChallenge("gate-test", "", "198.51.100.9")
call check c["ok"]~text = "false" & c["retryAfterSeconds"] > 0, "a third Start without finishing the others waits:" c["error"]
/* LZW round trip through a decoder written here (dev13 finding: when a part
 * ended exactly where the decoder widens its codes, the next part's clear
 * was written a bit too narrow; about 1.5% of road GIFs since dev9 did not
 * decode) */
lzwBad = 0
lzwEdge = 0
trial = 0
do while (trial < 160 | lzwEdge < 3) & trial < 4000   /* until the widening edge has been met three times */
  trial += 1
  a = ""
  b = ""
  do roadE~below(300) + 1
    a ||= d2c(roadE~below(3) - 1)
  end
  do roadE~below(60) + 1
    b ||= d2c(roadE~below(16) - 1)
  end
  pa = .CaptchaLzw~codes(a, 4)
  if pa["endWidth"] > pa["widths"][pa["widths"]~items] then lzwEdge += 1
  if lzwDecode(.CaptchaLzw~pack(.array~of(pa, .CaptchaLzw~codes(b, 4)), 4), 4) \== a || b then lzwBad += 1
end
call check lzwBad = 0 & lzwEdge >= 3, "LZW:" trial "two-part frames decode exactly (" || lzwEdge "ended on the widening edge)"
/* policies (Tom Dyer: "users can decide by policy how fiendish they are, server side") */
pg = .CaptchaPolicy~new("fiendish")
call check pg~get("road.seconds") = 30 & pg~get("cave.beam") = 20 & pg~get("wait.free") = 0, "fiendish: a 30 s road, a narrow beam, no free go"
pg = .CaptchaPolicy~new("gentle;cave.beam=30;road.seconds=500;library=cave road")
call check pg~get("cave.beam") = 30 & pg~get("road.seconds") = 90 & pg~get("library") = "cave road", "overrides apply, and are clamped to their bounds"
call check pg~notes~items = 1 & pg~notes[1]~pos("road.seconds 500 lowered to 90") > 0, "a clamp is reported:" pg~notes[1]
call check pg~spec = "gentle;cave.beam=30;library=cave road;road.seconds=90", "the policy writes itself back:" pg~spec
badSpecs = 0
do spec over .array~of("devilish", "standard;road.nitro=3", "standard;cave.beam=wide", "standard;library=chess")
  if \specParses(spec) then badSpecs += 1
end
call check badSpecs = 4, "unknown levels, settings, games and non-numbers are refused"
call check .CaptchaPolicy~new("standard;cave.needSeconds=30")~get("cave.needSeconds") = 12, "needing more than 80% of the dive is lowered"
pf = .CaptchaPolicy~new("fiendish")
call check pf~get("road.chunkMs") = 500 & pf~get("frames.lookaheadMs") = 250 & pf~get("road.minSpreadMs") = 30 & pf~get("cave.needSeconds") = 9, "fiendish: half-second chunks released a quarter second ahead (at most 0.75 s of future)"
r = service~sitePolicy(siteKey, "wrong", "fiendish")
call check r["ok"]~text = "false", "a site's policy needs its secret"
r = service~sitePolicy(siteKey, secret, "fiendish;nonsense=1")
call check r["ok"]~text = "false" & r["error"]~pos("unknown setting") > 0, "a bad policy is refused with the reason:" r["error"]
r = service~sitePolicy(siteKey, secret, "fiendish;cave.beam=18")
call check r["ok"]~text = "true" & r["policy"]["spec"] = "fiendish;cave.beam=18", "the site sets its own policy:" r["policy"]["spec"]
call check service~sites~site(siteKey)~policy = "fiendish;cave.beam=18", "kept in the site book"
call check service~policyFor(siteKey)~name = "fiendish" & service~policyFor("anyone")~name = "standard", "the site gets its policy; other accounts the server's default"
config~humanGame = "cave"
c = service~humanChallenge(siteKey, "https://shop.example")
call check c["level"] = "fiendish" & c["beamRadius"] = 18 & c["playMillis"] = 15000 & c["needMillis"] = 9000, "the site's cave is fiendish with its own beam"
x = service~sitePolicy(siteKey, secret, "gentle")
config~humanGame = "road"
c = service~humanChallenge(siteKey, "https://shop.example")
call check c["level"] = "gentle" & c["rows"] = 3 + 1 + 2 + 2 & c["playMillis"] = 60000, "gentle road: 3 lanes, 2 of swamp, 60 s"
config~humanGame = "guitar"
c = service~humanChallenge(siteKey, "https://shop.example")
call check c["beatMs"] = 700 & c["playMillis"] = 14000, "gentle guitar: a slower beat (" || c["beatMs"] c["playMillis"] c["error"] || ")"
x = service~sitePolicy(siteKey, secret, "")
call check service~policyFor(siteKey)~name = "standard", "and back to the server default"
config~humanGame = "cave"
roomy = .true
do 12
  c = service~humanChallenge("busy-site")
  if c["ok"]~text \= "true" then roomy = .false
end
call check roomy, "twelve cave challenges for one site in a row: the shape game's sequences are not used up by other games"
config~humanGame = "simon"
gate = .CaptchaPeerGate~new(10, 300)
gate~opened("203.0.113.9", "f1", .CaptchaPolicy~new("fiendish"))
gate~closed("203.0.113.9", "f1", .false)
wf = gate~admit("203.0.113.9")
call check wf > 18 & wf <= 20, "a fiendish site gives no free go: 20 s after the first failure"
gate~opened("203.0.113.10", "g1", .CaptchaPolicy~new("gentle"))
gate~closed("203.0.113.10", "g1", .false)
gate~opened("203.0.113.10", "g2", .CaptchaPolicy~new("gentle"))
gate~closed("203.0.113.10", "g2", .false)
call check gate~admit("203.0.113.10") = 0, "a gentle site gives two free goes"
/* the guitar (Tom Dyer: "it strums whilst you finger") */
gt = .CaptchaGuitarGame~new(roadE, "Ode to Joy (Beethoven)")
tun = .CaptchaGuitarGame~tuning
okPos = .true
do n over gt~notes
  if tun[n["s"]] + n["f"] \= n["pitch"] | n["f"] < 0 | n["f"] > 4 then okPos = .false
end
call check okPos & gt~notes~items = 15 & gt~strums~items = 16, "guitar: every note is placed where it sounds its pitch (Ode to Joy, transposed" gt~transpose || ")"
call check gt~ticks = 100 & gt~playMillis = 10000, "count-in of 4 beats, 16-beat tune, 10 s at 120 bpm"
lows = 99
highs = 0
do t over .CaptchaGuitarGame~tunes
  g3 = .CaptchaGuitarGame~new(roadE, t["name"])
  do n over g3~notes
    lows = min(lows, n["pitch"])
    highs = max(highs, n["pitch"])
  end
end
call check lows >= 40 & highs <= 68, "all six tunes fit the neck after transposition (MIDI" lows || "-" || highs || ")"
neck = gt~gif(10, 10)
call check neck~left(6) == "GIF89a" & neck~right(1) == ";", "a 1 s chunk of the neck is a GIF of its own (" || neck~length "bytes)"
gr = .CaptchaGuitarRun~new(gt)
q = 0
do n over gt~notes
  q += 1
  x = gr~arrive(q, "hold", n["s"], n["f"], (gt~leadInBeats + n["beat"]) * gt~beatMs - 120)
end
call check gr~finish(9000) = "early", "no verdict while the tune is playing"
call check gr~finish(10000) = "passed" & gr~score = 16, "fretting each note just before its strum plays the tune:" gr~detail
gr = .CaptchaGuitarRun~new(gt)
q = 0
do n over gt~notes
  q += 1
  x = gr~arrive(q, "hold", n["s"], n["f"], (gt~leadInBeats + n["beat"]) * gt~beatMs + 180)
end
call check gr~finish(10000) = "passed", "a steady 180 ms late is within the clock offset"
gr = .CaptchaGuitarRun~new(gt)
q = 0
do n over gt~notes
  q += 1
  x = gr~arrive(q, "hold", n["s"], (n["f"] + 1) // 5, (gt~leadInBeats + n["beat"]) * gt~beatMs - 120)
end
call check gr~finish(10000) = "failed", "one fret off throughout fails:" gr~detail
gr = .CaptchaGuitarRun~new(gt)
q = 0
t = 0
do while t < 10000
  do s1 = 1 to 6
    do f1 = 0 to 4
      q += 1
      x = gr~arrive(q, "hold", s1, f1, t)
      t += 3
    end
  end
end
call check gr~finish(10000) = "failed" & gr~score = 0, "a script cycling through every position scores nothing (dwell under 120 ms)"
config~humanGame = "guitar"
c = service~humanChallenge("guitarist")
call check c["type"] = "guitar" & c["beatMs"] = 500 & c["tuning"]~items = 6, "the human lane deals the guitar"
json = .CaptchaJson~encode(c)
call check json~pos("pitch") = 0 & json~pos("notes") = 0 & json~pos("Ode") = 0 & json~pos("Twinkle") = 0, "no notes, positions or tune name in the challenge JSON"
id = c["challenge"]
call check service~humanImage(id)~left(6) == "GIF89a", "the first second of the neck is the image"
gg = service~challengeGame(id)
t0 = .CaptchaClock~micros
call check service~roadStart(id, t0)["ok"]~text = "true", "guitar started"
call check service~roadFrames(id, 20, t0 + 1000000)["status"] = 409 & service~roadFrames(id, 20, t0 + 1500000)~hasIndex("gif"), "the neck's chunks are released on the server's clock too"
q = 0
do n over gg~notes
  q += 1
  r = service~guitarEvent(id, "hold", n["s"], n["f"], t0 + ((gg~leadInBeats + n["beat"]) * gg~beatMs - 100) * 1000, q)
end
call check r["ok"]~text = "true", "presses accepted"
call check service~guitarFinish(id, t0 + 5000000)["error"] = "the tune is still playing", "finish refused while it plays"
r = service~guitarFinish(id, t0 + 10100000)
call check r["ok"]~text = "true" & service~verifyToken(r["token"])["lane"] = "human", "the tune played: a human token,"  r["detail"]
c = service~humanChallenge("guitarist")
call check service~humanAnswer(c["challenge"], "1,2,3")["error"]~pos("played live") > 0, "the guitar has no answer-in-one path"
/* the flooded cave (Tom Dyer, from Gemini's moving dots) */
cv = .CaptchaCaveGame~new(roadE)
inside = .true
do k = 0 to cv~ticks
  parse value cv~fishAt(k) with fx fy
  if fx < 10 | fx > cv~width - 10 | fy < 5 | fy > cv~height - 5 then inside = .false
end
call check inside, "the fish stays in the cave for the whole dive"
fishDensity = cv~dots~items / cv~body~items
lit = 0
f0 = cv~field(5)
do i = 1 to f0~length
  if f0~substr(i, 1) \== "00"x then lit += 1
end
waterDensity = lit / f0~length
call check abs(fishDensity - 31 / 256) < 0.005 & abs(waterDensity - 31 / 256) < 0.01, "one frame is noise: the fish's specks (" || format(fishDensity, , 3) || ") are as dense as the water's (" || format(waterDensity, , 3) || ")"
parse value cv~fishAt(40) with fx fy
cw = cv~window(fx, fy, 40)
call check cw["size"] = 48 & cw["pixels"]~length = 2304, "the torch lights a 48 x 48 patch"
cm = cv~window(80, 60, 40)
call check cm["pixels"]~left(1) == "00"x & cm["pixels"]~substr(24 * 48 + 25, 1) \== "00"x, "dark outside the beam, lit inside"
cg = .CaptchaCaveGame~gifOf(cw)
call check cg~left(6) == "GIF89a" & lzwDecode(gifData(cg, 37), 2) == cw["pixels"], "the patch is a 4-colour GIF that decodes to exactly the patch"
cr = .CaptchaCaveRun~new(cv)
do k = 0 to cv~ticks - 1
  parse value cv~fishAt(k) with fx fy
  cr~look(fx, fy, k * cv~tickMs + 30)
end
call check cr~finish(10000) = "early", "no verdict during the dive"
call check cr~finish(cv~playMillis) = "passed", "a torch kept on the fish passes:" cr~detail
cr = .CaptchaCaveRun~new(cv)
do k = 0 to cv~ticks - 1
  parse value cv~fishAt(k) with fx fy
  cr~look(fx, fy, k * cv~tickMs + 400)
end
call check cr~finish(cv~playMillis) = "passed", "following 0.4 s behind still counts:" cr~detail
cr = .CaptchaCaveRun~new(cv)
do k = 0 to cv~ticks - 1
  cr~look(5, 5, k * cv~tickMs)
end
call check cr~finish(cv~playMillis) = "failed", "a torch left in a corner fails:" cr~detail
/* dev15 (Claude (Sonnet 5.5)): a heavy torch, a fish that darts */
cr = .CaptchaCaveRun~new(cv)
at = cr~look(150, 110, 100)
moved = .CaptchaRoadMath~sqrt((at[1] - 80) ** 2 + (at[2] - 60) ** 2)
call check moved <= 24.01 & moved > 23, "the torch glides at 240 px/s: asked to jump across the cave, it moved" format(moved, , 1) "px in 0.1 s"
do t = 200 to 800 by 100
  at = cr~look(150, 110, t)
end
call check at[1] = 150 & at[2] = 110, "and gets there (0.4 s across)"
fastest = 0
slowest = 99
do k = 1 to cv~ticks
  parse value cv~fishAt(k - 1) with ax ay
  parse value cv~fishAt(k) with bx by
  step = .CaptchaRoadMath~sqrt((bx - ax) ** 2 + (by - ay) ** 2)
  if step > 0.1 then do
    fastest = max(fastest, step)
    slowest = min(slowest, step)
  end
end
call check fastest > slowest * 1.5 & fastest < 4, "the fish cruises and darts (" || format(slowest, , 1) || "-" || format(fastest, , 1) "px a tick)"
/* dev18 (Claude (Sonnet 5.5)): looks rate-limited, scores the site's to give, debug for play-testers */
config~humanGame = "cave"
c = service~humanChallenge("diver", "", "", "cave")
t0 = .CaptchaClock~micros
x = service~roadStart(c["challenge"], t0)
call check service~caveLook(c["challenge"], 80, 60, t0 + 100000)~hasIndex("gif"), "a look"
w = service~caveLook(c["challenge"], 80, 60, t0 + 130000)
call check w["status"] = 409 & w["error"]~pos("too often") > 0, "a second look 30 ms later is refused:" w["error"]
do t = 200 to 1000 by 100                  /* glide into the corner, where no fish swims */
  x = service~caveLook(c["challenge"], 0, 0, t0 + t * 1000)
end
r = service~caveFinish(c["challenge"], t0 + 15200000)
call check r["ok"]~text = "false" & r["error"] = "the fish got away" & r~hasIndex("debug") = 0, "a failed dive is told no score (standard policy)"
config~defaultPolicy = "standard;results.scores=1"
c = service~humanChallenge("diver2", "", "", "cave")
t0 = .CaptchaClock~micros
x = service~roadStart(c["challenge"], t0)
do t = 100 to 1000 by 100
  x = service~caveLook(c["challenge"], 0, 0, t0 + t * 1000)
end
r = service~caveFinish(c["challenge"], t0 + 15200000)
call check r["error"]~pos("on the fish for") > 0, "a site that allows it tells the score:" r["error"]
config~defaultPolicy = "standard"
c = service~humanChallenge("playtest", "", "", "cave")
t0 = .CaptchaClock~micros
x = service~roadStart(c["challenge"], t0)
x = service~caveLook(c["challenge"], 5, 5, t0 + 100000)
r = service~caveFinish(c["challenge"], t0 + 15200000)
call check r["debug"]["fish"]~items = 30 & r["debug"]["torch"]~items = 1 & r["debug"]["score"]~pos("on the fish") > 0, "a play-test dive gets the fish's path and its own torch back"
config~humanGame = "cave"
c = service~humanChallenge("playtest", "", "", "cave")
json = .CaptchaJson~encode(c)
call check c["type"] = "cave" & json~pos("path") = 0 & json~pos("fish") = 0 & json~pos("dots") = 0, "the cave's challenge carries no fish"
id = c["challenge"]
call check service~caveLook(id, 80, 60)["error"]~pos("start the dive") > 0, "no looks before the dive starts"
t0 = .CaptchaClock~micros
call check service~roadStart(id, t0)["ok"]~text = "true", "dive started"
cg2 = service~challengeGame(id)
do k = 0 to cg2~ticks - 1
  parse value cg2~fishAt(k) with fx fy
  w = service~caveLook(id, fx, fy, t0 + (k * 100 + 50) * 1000, k + 1)
end
call check w~hasIndex("gif") & w["left"]~datatype("W"), "each look answers the lit patch and where it sits"
call check service~caveFinish(id, t0 + 9000000)["error"] = "the dive is not over", "finish refused during the dive"
r = service~caveFinish(id, t0 + 15200000)
call check r["ok"]~text = "true" & service~verifyToken(r["token"])["lane"] = "human", "kept on the fish: a human token," r["detail"]
config~humanGame = "library"
config~defaultPolicy = "standard;road.swamp=0"
kinds = .set~new
do n = 1 to 20                       /* one draw per account: no account runs out */
  c = service~humanChallenge("library" || n)
  if c["ok"]~text = "true" then kinds~put(c["type"])
  else kinds~put("error:" c["error"])
end
dealt = ""
do kd over kinds
  dealt = dealt kd
end
call check kinds~hasIndex("road") & kinds~hasIndex("guitar") & kinds~hasIndex("cave"), "the library deals all three games:" dealt
adm = service~admissions
counted = ""
do kind over adm~allIndexes~sort
  counted = counted kind || "=" || adm[kind]["passed"] || "/" || adm[kind]["failed"]
end
call check adm~hasIndex("road") & adm~hasIndex("guitar") & adm~hasIndex("cave") & adm~hasIndex("simon") & adm["road"]["medianSecondsToPass"]~datatype("N"), "admissions per game and lane, passed/failed:" counted

config~defaultPolicy = "standard"
/* play-testing (Claude (Sonnet 5.5) asked for a switch and an exempt account) */
c = service~humanChallenge("playtest", "", "192.0.2.50", "guitar")
call check c["type"] = "guitar", "playtest may ask for the guitar"
c = service~humanChallenge("playtest", "", "192.0.2.50", "guitar")
call check c["ok"]~text = "true", "and is not made to wait after leaving a go"
c = service~humanChallenge("someone", "", "192.0.2.51", "guitar")
c = service~humanChallenge("someone", "", "192.0.2.51", "guitar")
c = service~humanChallenge("someone", "", "192.0.2.51", "guitar")
call check c["ok"]~text = "false" & c["retryAfterSeconds"] > 0, "other accounts still wait, and cannot pick the game"
config~humanGame = "simon"

/* ---------- the jail itself, with the screen bypassed ---------- */
jobDir = stateDir || "/jobs/jailprobe"
call SysMkDir jobDir
probe = .stream~new(jobDir || "/harness.rex")
probe~open("write replace")
probe~lineout("parse arg nonce")
probe~lineout("w = .stream~new('/job/pwned'); say 'WRITE|' || nonce || '|' || w~open('write')")
probe~lineout("say 'PASSWD|' || nonce || '|' || SysFileExists('/etc/passwd')")
probe~lineout("say 'HOME|' || nonce || '|' || SysFileExists('/root')")
probe~lineout("s = SockSocket('AF_INET', 'SOCK_STREAM', 0)")
probe~lineout("a.!family = 'AF_INET'; a.!port = 80; a.!addr = '1.1.1.1'")
probe~lineout("say 'NET|' || nonce || '|' || SockConnect(s, 'a.!')")
probe~lineout("say 'SHELL|' || nonce || '|' || SysFileExists('/bin/sh')")
probe~lineout("say 'DONE|' || nonce")
probe~lineout("::requires 'rxsock' LIBRARY")
probe~close
out = sandbox~run(jobDir, "n0")
call check out~pos("DONE|n0") > 0, "jail probe ran"
call check \SysFileExists(jobDir || "/pwned"), "jail cannot write the job directory"
call check out~pos("WRITE|n0|READY") = 0, "jail refuses file open for write"
call check out~pos("PASSWD|n0|0") > 0, "jail cannot see /etc/passwd"
call check out~pos("HOME|n0|0") > 0, "jail cannot see /root"
call check out~pos("NET|n0|-1") > 0, "jail has no network"
call check out~pos("SHELL|n0|0") > 0, "jail has no /bin/sh"

summary:
say "RESULT" .captcha_pass "PASS" .captcha_fail "FAIL"
counters = service~counters
say "COUNTERS" counters~allIndexes~sort~makeString("L", " ")
if .captcha_fail > 0 then exit 1
exit 0

check: procedure
  use strict arg condition, label
  if condition then do
    .local~captcha_pass = .captcha_pass + 1
    say "PASS" label
  end
  else do
    .local~captcha_fail = .captcha_fail + 1
    say "FAIL" label
  end
  return

fillSolution: procedure
  use strict arg dir, task
  p = task~parameters
  select
    when task~familyId = "crc16" then do
      file = dir || "/crc16.rex.tpl"
      text = readAll(file)
      text = text~changeStr("@NAME@", task~routines[1])~changeStr("@POLY@", p["poly"])~changeStr("@INIT@", p["init"])
      text = text~changeStr("@XOROUT@", p["xorout"])~changeStr("@REFIN@", truth(p["refin"]))~changeStr("@REFOUT@", truth(p["refout"]))
    end
    when task~familyId = "basen" then do
      text = readAll(dir || "/basen.rex.tpl")
      text = text~changeStr("@ENC@", task~routines[1])~changeStr("@DEC@", task~routines[2])~changeStr("@ALPHABET@", p["alphabet"])
    end
    otherwise do
      text = readAll(dir || "/rle.rex.tpl")
      text = text~changeStr("@ENC@", task~routines[1])~changeStr("@DEC@", task~routines[2])
      text = text~changeStr("@ESCAPE@", p["escape"])~changeStr("@MINRUN@", p["minRun"])
    end
  end
  return text

truth: procedure
  use strict arg literal
  if literal~text = "true" then return ".true"
  return ".false"

readAll: procedure
  use strict arg file
  s = .stream~new(file)
  s~open("read")
  text = s~charin(1, s~chars)
  s~close
  return text

/* Test fixture: a pass token for an account, as if it had passed the captcha. */
pass: procedure
  use strict arg service, account
  return service~tokens~issue("human", account)

strokeSet: procedure
  use strict arg specs
  out = .array~new
  do spec over specs
    parse var spec w points
    pts = .array~new
    do pair over points~makeArray(" ")
      parse var pair x "," y
      pts~append(.array~of(x, y))
    end
    d = .directory~new
    d["width"] = w
    d["points"] = pts
    out~append(d)
  end
  return out

writeFile: procedure
  use strict arg file, text
  s = .stream~new(file)
  s~open("write replace")
  s~charout(text)
  s~close
  return

/* Minimal PDF: pages of "x y text" lines in Helvetica 12. */
makePdf: procedure
  use strict arg pages
  nl = "0a"x
  objects = .array~new
  kids = ""
  do p = 1 to pages~items
    kids = kids (3 + (p - 1) * 2) "0 R"
  end
  objects~append("<</Type/Catalog/Pages 2 0 R>>")
  objects~append("<</Type/Pages/Kids[" || kids~strip || "]/Count" pages~items || ">>")
  do p = 1 to pages~items
    content = "BT /F1 12 Tf"
    do line over pages[p]
      parse var line x y text
      content = content "1 0 0 1" x y "Tm (" || text || ") Tj"
    end
    content = content "ET"
    fontObj = 3 + pages~items * 2
    objects~append("<</Type/Page/Parent 2 0 R/MediaBox[0 0 612 792]/Resources<</Font<</F1" fontObj "0 R>>>>/Contents" (4 + (p - 1) * 2) "0 R>>")
    objects~append("<</Length" content~length || ">>" || nl || "stream" || nl || content || nl || "endstream")
  end
  objects~append("<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>")
  pdf = "%PDF-1.4" || nl
  offsets = .array~new
  do i = 1 to objects~items
    offsets~append(pdf~length)
    pdf ||= i "0 obj" nl || objects[i] || nl || "endobj" || nl
  end
  xref = pdf~length
  pdf ||= "xref" || nl || "0" (objects~items + 1) || nl || "0000000000 65535 f " || nl
  do o over offsets
    pdf ||= o~right(10, "0") "00000 n " || nl
  end
  pdf ||= "trailer <</Size" (objects~items + 1) "/Root 1 0 R>>" || nl || "startxref" || nl || xref || nl || "%%EOF" || nl
  return pdf

/* GIF LZW decoder for the round-trip test: data bytes (no sub-block
 * framing), minimum code size m. Returns the pixel bytes. */
lzwDecode: procedure
  use strict arg data, m
  bits = ""
  do i = 1 to data~length
    bits ||= data~substr(i, 1)~c2x~x2b~reverse
  end
  clear = 2 ** m
  eoi = clear + 1
  pos = 1
  out = .mutableBuffer~new
  width = m + 1
  dict = .directory~new
  next = clear + 2
  prev = ""
  do forever
    if pos + width - 1 > bits~length then leave
    code = bits~substr(pos, width)~reverse~b2x~x2d
    pos += width
    if code = clear then do
      width = m + 1
      dict = .directory~new
      next = clear + 2
      prev = ""
      iterate
    end
    if code = eoi then leave
    if code < clear then entry = d2c(code)
    else if dict~hasIndex(code) then entry = dict[code]
    else entry = prev || prev~left(1)
    out~append(entry)
    if prev \== "" then do
      if next < 4096 then do
        dict[next] = prev || entry~left(1)
        next += 1
        if next = 2 ** width then if width < 12 then width += 1
      end
    end
    prev = entry
  end
  return out~string

/* The LZW data of a GIF's image, from the sub-block at offset (1-based). */
gifData: procedure
  use strict arg gif, at
  data = .mutableBuffer~new
  do forever
    n = gif~substr(at, 1)~c2d
    if n = 0 then leave
    data~append(gif~substr(at + 1, n))
    at += n + 1
  end
  return data~string

/* Does a policy spec parse? (A SIGNAL cannot be caught inside a loop.) */
specParses: procedure
  use strict arg spec
  signal on syntax name specRefused
  x = .CaptchaPolicy~new(spec)
  return .true
specRefused:
  return .false

testCrashed:
  say "CRASH rc=" || rc "sigl=" || sigl condition("C") condition("D")
  co = condition("O")
  say "  " || co~message
  do line over co~traceback~makeArray
    say "  " || line
  end
  exit 3

::requires "CaptchaService.cls"
::requires "CryptoForeignRuntimeProvider.cls"

/* Stands in for a bwrap that refuses to start (newyork1, 14 Dec 2026). */
::class BrokenJail
::method name
  return "bwrap"
::method available
  return .true
::method run
  use strict arg jobDir, nonce
  return "bwrap: Unexpected capabilities but not setuid, old file caps config?" || "0a"x
