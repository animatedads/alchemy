/* test_workspec.rex -- SLAM's reading as Cornerman's work specification,
 * then ChatGPT's CmProviderRouter (oorexx_cornerman_provider_gateway
 * v0.1-dev3), unchanged, deciding on it.
 *  Architecture: Tom Dyer.  Router: ChatGPT.  Code: Claude (Opus 5.5), 2026-12-21.
 *  The router half runs on the gateway named by CORNERMAN_GATEWAY, or on
 *  packages/oorexx_cornerman_provider_gateway_v0.1-dev3 under
 *  ALCHEMY_REPO_ROOT; with neither it says SKIP and only SLAM's half runs. Exit 0 when every check runs and passes.
 */
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
.local~fails = 0; .local~checks = 0
kinds = .RouteKinds~new(pkg || "route_kinds.src")

/* SLAM's half */
w = spec(st("Find all real x such that sqrt(x + 3) + sqrt(x - 2) = 5."), kinds)
call check "maths: REASON with THINKING", w["OPERATION"] == "REASON" & w["FEATURES"] == "THINKING" & w["HANG_ON"] == ""
call check "text size known", w["SIZE"] == "KNOWN" & w["INPUT_BYTES"] = 56
w = spec(st('Translate "Where is the train station?" into Spanish.'), kinds)
call check "translate: TRANSLATE", w["OPERATION"] == "TRANSLATE"
w = spec(st("Add type hints and a docstring to this function:" || "0a0a"x || "def f(a): return a"), kinds)
call check "code change: CODE", w["OPERATION"] == "CODE"
w = spec(st("Write a 300-word product announcement for a headset."), kinds)
call check "writing: TEXT, no features", w["OPERATION"] == "TEXT" & w["FEATURES"] == ""
s = st("Transcribe this call please."); s["attachments"] = .array~of(media("audio", 48000))
w = spec(s, kinds)
call check "audio + transcribe: TRANSCRIBE, size text + audio", w["OPERATION"] == "TRANSCRIBE" & w["INPUT_BYTES"] = 48000 + 28
s = st("What is the mood of the speaker?"); s["attachments"] = .array~of(media("audio", 1000))
call check "audio, no transcribe word: AUDIO_UNDERSTAND", spec(s, kinds)["OPERATION"] == "AUDIO_UNDERSTAND"
s = st("What's the capital city on this map?"); s["attachments"] = .array~of(media("image", 2000))
w = spec(s, kinds)
call check "image question: VISION, one step", w["OPERATION"] == "VISION" & w["OPERATIONS"] == "VISION" & w["HANG_ON"] == ""
s = st("Translate the sign in this photo into English."); s["attachments"] = .array~of(media("image", 2000))
w = spec(s, kinds)
call check "image + translate: OCR then TRANSLATE, AMBIGUOUS", w["OPERATIONS"] == "OCR TRANSLATE" & w["OPERATION"] == "OCR" & w["HANG_ON"] == "AMBIGUOUS"
s = st("Describe these."); s["attachments"] = .array~of(media("image", 10), media("video", 10))
call check "image and video: AMBIGUOUS", spec(s, kinds)["HANG_ON"] == "AMBIGUOUS"
s = st("What's in this picture?"); s["attachments"] = .array~of(media("image", .nil))
w = spec(s, kinds)
call check "media without a size: INPUT_BYTES left to the server", w["SIZE"] == "SERVER" & \w~hasIndex("INPUT_BYTES")
s = st("What's the latest news on the rail strike today?"); s["tools"] = .array~of("x")
call check "live + tools: features", spec(s, kinds)["FEATURES"] == "TOOLS SEARCH"
call check "no kind: BELOW_THRESHOLD, TEXT", spec(st("Please reticulate the splines."), kinds)["HANG_ON"] == "BELOW_THRESHOLD"
call check "SLAM never sets server fields", \spec(st("Hi"), kinds)~hasIndex("ZONE") & \spec(st("Hi"), kinds)~hasIndex("TENANT")

/* ChatGPT's router deciding on SLAM's specification */
/* the gateway: CORNERMAN_GATEWAY, or the named version in the estate checkout */
gw = value("CORNERMAN_GATEWAY", , "ENVIRONMENT")
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
if gw == "" & root \== "" then do
  cand = root || "/packages/oorexx_cornerman_provider_gateway_v0.1-dev3"
  if SysFileExists(cand || "/CornermanProviderRouting.cls") then gw = cand
end
if gw == "" then say "SKIP router half: CORNERMAN_GATEWAY not set"
else do
  gp = .context~package~loadPackage(gw || "/CornermanProviderRouting.cls")
  router = gp~findClass("CMPROVIDERROUTER")
  if router == .nil then call check "CmProviderRouter in the gateway package", .false
  else do
    cat = gp~findClass("CMPROVIDERCATALOGUE")~new(gw || "/providers.psv")
    r = router~new(cat)
    w = spec(st("Find all real x such that sqrt(x + 3) + sqrt(x - 2) = 5."), kinds)
    a = profile("a", "anthropic", "REASON", "THINKING")
    t = profile("t", "azure-translator", "TRANSLATE", "")
    p = r~plan(server(w), .array~of(t, a))
    call check "router: maths goes to the REASON profile", p~CODE == "PROPOSED" & p~ROUTE == "a"
    call check "router: the TRANSLATE profile is refused on OPERATION", p~REJECTED["t"] == "OPERATION"
    a~FEATURES = ""
    p = r~plan(server(w), .array~of(a))
    call check "router: no THINKING on the profile, FEATURE", p~REJECTED["a"] == "FEATURE"
    w = spec(st('Translate "Where is the train station?" into Spanish.'), kinds)
    p = r~plan(server(w), .array~of(profile("a", "anthropic", "REASON", "THINKING"), t))
    call check "router: translation goes to the translator", p~ROUTE == "t"
    s = st("Transcribe this call please."); s["attachments"] = .array~of(media("audio", 48000))
    w = spec(s, kinds)
    sp = profile("s", "azure-speech", "TRANSCRIBE", "")
    p = r~plan(server(w), .array~of(sp))
    call check "router: 48 KB audio over a 100-byte bound, INPUT_BOUND", p~REJECTED["s"] == "INPUT_BOUND"
    sp~MAX_INPUT_BYTES = 100000000
    p = r~plan(server(w), .array~of(sp))
    call check "router: within bound, PROPOSED with confirmation", p~CODE == "PROPOSED" & p~AUTHORIZATION == "USER_CONFIRMATION_REQUIRED"
    s = st("What's in this picture?"); s["attachments"] = .array~of(media("image", .nil))
    p = r~plan(server(spec(s, kinds)), .array~of(profile("v", "azure-vision", "VISION", "")))
    call check "router: size left to the server and not added, INVALID_REQUEST (fails closed)", p~CODE == "INVALID_REQUEST"
  end
end

say "test_workspec:" .checks - .fails "of" .checks "checks pass"
exit (.fails > 0)

check: procedure
  use arg name, ok
  .local~checks = .checks + 1
  if ok then return
  .local~fails = .fails + 1
  say "FAIL:" name
  return

spec: procedure
  use arg state, kinds
  return .RouteWorkSpec~from(.RequestNeeds~read(state, kinds), kinds)

st: procedure
  use arg text
  d = .directory~new; d["request"] = text
  return d

media: procedure
  use arg type, bytes
  d = .directory~new; d["type"] = type
  if bytes \== .nil then d["bytes"] = bytes
  return d

/* what Cornerman's server adds: never SLAM's to set */
server: procedure
  use arg w
  q = .directory~new
  do k over w~allIndexes
    q[k] = w[k]
  end
  q~TENANT = "tenant"; q~POLICY_ALLOWED = 1; q~ZONE = "UKEU"; q~NODE_ZONE = "UKEU"
  q~CALLER_FAMILY = "anthropic"; q~HOLD_VERDICT = "CONTINUE"
  q~MAX_COST = 100; q~MAX_LATENCY = 100; q~MIN_GRADE = 700; q~PREFERRED_SERVICE = ""
  q~ALLOWED_SERVICES = "anthropic azure-translator azure-speech azure-vision"
  return q

/* a profile as the router's own test builds one (route.rex), with UKEU custody */
profile: procedure
  use arg id, service, op, features
  p = .directory~new
  p~ID = id; p~SERVICE = service; p~OPERATION = op; p~FAMILY = service
  p~TENANT = "tenant"; p~ACTIVE = 1; p~CREDENTIAL_VERIFIED = 1
  p~ADAPTER_QUALIFIED = 1; p~DEPLOYMENT_VERIFIED = 1; p~EVIDENCE_CURRENT = 1
  p~EGRESS_ZONE = "UKEU"; p~PROCESS_ZONE = "UKEU"; p~RESULT_ZONE = "UKEU"
  p~TRANSIT_ZONE = "UKEU"; p~CONTROL_ZONE = "NONE"; p~BACKUP_ZONE = "NONE"; p~SUPPORT_ZONE = "NONE"
  p~STORAGE_ZONE = "UKEU"; p~LOG_ZONE = "NONE"; p~FALLBACK_ZONE = "NONE"; p~SUBPROCESSOR_ZONE = "NONE"
  p~MAX_INPUT_BYTES = 100; p~COST = 20; p~PER_CALL_CAP = 100; p~REMAINING_DAILY_CAP = 100
  p~LATENCY = 20; p~QUALITY = 900; p~SAMPLES = 40; p~INDEPENDENT = 1; p~EVIDENCE = "fixture evidence"
  p~FEATURES = features
  return p

::requires "RouteWorkSpec.cls"
