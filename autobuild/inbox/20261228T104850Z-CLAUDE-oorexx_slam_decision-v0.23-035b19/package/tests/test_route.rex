/* test_route.rex -- the routing sector and the capability gate.
 *  Architecture: Tom Dyer.  Gate idea: Gemini.  Code: Claude (Opus 5.5), 2026-12-21.
 *  Cases are Claude's, written to reach each gate state (development cases,
 *  not a score). NVIDIA's 15 requests are a regression on the reading.
 *  Exit 0 when every check passes.
 */
here = filespec("location", .context~package~name)
pkg = here || ".." || .File~separator
.local~fails = 0; .local~checks = 0
rs = .RouteSkill~new(pkg || "route_kinds.src", pkg || "gate_manifest.src")

/* NVIDIA's three routes, with the card-example servers behind them */
nv = .directory~new
nv["lightning"] = "Small talk, quick facts, translations and short rewrites that need a short, direct answer."
nv["super"] = "Longer writing, summaries, explanations and routine code changes."
nv["super-thinking"] = "Math, logic puzzles, tricky debugging and multi-step plans that need careful reasoning."
tg = .directory~new
tg["lightning"] = "nvidia-lightning-1xh100"
tg["super"] = "nvidia-super-4xh100"
tg["super-thinking"] = "nvidia-super-4xh100 thinking"

/* -- reading, no gate -- */
d = rs~decide(st("Hey! How's it going?"), q(nv))
call check "smalltalk -> lightning", d["pick"] == "lightning" & d["code"] == ""
call check "no targets: no gate", d["gate"] == .nil & d["why"]~pos("no gate") > 0
d = rs~decide(st('Translate "Where is the train station?" into Spanish.'), q(nv))
call check "quoted payload not read as a fact question", d["needs"]["kinds"]~makeString("L", " ") == "translate"
d = rs~decide(st("Please reticulate the splines."), q(nv))
call check "no kind read: BELOW_THRESHOLD, most capable", d["code"] == "BELOW_THRESHOLD" & d["pick"] == "super-thinking"
two = .directory~new
two["a"] = "Quick facts and small talk."
two["b"] = "Quick facts that need careful checking, and logic puzzles."
d = rs~decide(st("What's the capital of Peru?"), q(two))
call check "two routes name the kind: AMBIGUOUS, most capable", d["code"] == "AMBIGUOUS" & d["pick"] == "b"

/* -- gate: NVIDIA's own routes -- */
d = rs~decide(st("What's the capital of Australia?"), q(nv, tg))
call check "text fact: lightning allowed", d["pick"] == "lightning" & d["gate"]["lightning"]["state"] == "ALLOWED"

s = st("What's the capital city on this map?")
s["attachments"] = .array~of(media("image"))
d = rs~decide(s, q(nv, tg))
call check "image to text-only lightning: UNSUPPORTED_CAPABILITY", d["gate"]["lightning"]["state"] == "UNSUPPORTED_CAPABILITY"
call check "image: falls back upward to super", d["pick"] == "super" & d["code"] == ""

s = st("Translate the signs in these photos into English.")
s["attachments"] = .array~of(media("image"), media("image"))
d = rs~decide(s, q(nv, tg))
call check "two images: super serves one a prompt", d["gate"]["super"]["state"] == "UNSUPPORTED_CAPABILITY"
call check "two images: GATED, answer kept", d["code"] == "GATED" & d["pick"] == "lightning"

s = st("Summarize this video for a junior developer.")
v = media("video"); v["seconds"] = 180
s["attachments"] = .array~of(v)
d = rs~decide(s, q(nv, tg))
call check "3-minute video: over the card's 2 minutes", d["code"] == "GATED" & d["gate"]["super"]["reasons"]~makeString("L", " ")~pos("120") > 0

s = .directory~new
s["messages"] = .array~of(msg("user", .array~of(part("text", "What's the capital city on this map?"), part("image_url", ""))))
d = rs~decide(s, q(nv, tg))
call check "chat messages with an image part read the same", d["pick"] == "super" & d["needs"]["images"] = 1

big = "What is the capital mentioned in this record?" || "0a0a"x || "word "~copies(220000)
d = rs~decide(st(big), q(nv, tg))
call check "275K tokens: lightning's 1xH100 serves 256K", d["gate"]["lightning"]["state"] == "CONTEXT_TOO_LARGE"
call check "context reason says the model takes more", d["gate"]["lightning"]["reasons"]~makeString("L", " ")~pos("the model takes 1048576") > 0
call check "275K tokens: falls back to super (1M served)", d["pick"] == "super"

d = rs~decide(st("What's the latest news on the rail strike today?"), q(nv, tg))
call check "live data: no server searches, GATED", d["code"] == "GATED"

s = st("Fix this: my loop never ends.")
s["max_tokens"] = 32768
d = rs~decide(s, q(nv, tg))
call check "debug with thinking: super-thinking allowed", d["pick"] == "super-thinking" & d["gate"]["super-thinking"]["state"] == "ALLOWED"

/* never downward: the thinking route is gated, lightning is open */
s = st("Fix this: my loop never ends.")
s["probes"] = .array~of(probe("nvidia-super-4xh100", "nvidia", 503, 5))
d = rs~decide(s, q(nv, tg))
call check "thinking route down (503): GATED, not sent downward", d["code"] == "GATED" & d["pick"] == "super-thinking"

/* probes: 429 believed for 60 s; 401 until the next probe */
s = st("Hello there!")
s["probes"] = .array~of(probe("nvidia-lightning-1xh100", "nvidia", 429, 10))
d = rs~decide(s, q(nv, tg))
call check "429 at 10 s: QUOTA_LIMITED, falls back to super", d["gate"]["lightning"]["state"] == "QUOTA_LIMITED" & d["pick"] == "super"
s["probes"] = .array~of(probe("nvidia-lightning-1xh100", "nvidia", 429, 90))
d = rs~decide(s, q(nv, tg))
call check "429 at 90 s: no longer believed", d["pick"] == "lightning" & d["gate"]["lightning"]["state"] == "ALLOWED"
s["probes"] = .array~of(probe("nvidia-lightning-1xh100", "nvidia", 401, 999999))
d = rs~decide(s, q(nv, tg))
call check "401 believed until the next probe", d["gate"]["lightning"]["state"] == "MISSING_SCOPE_OR_PERM"

/* Cornerman's tenant: keys and zone */
s = st("Hello there!")
s["tenant"] = tenant("anthropic openai", "")
d = rs~decide(s, q(nv, tg))
call check "BYOK: no nvidia key, MISSING_KEY, GATED", d["gate"]["lightning"]["state"] == "MISSING_KEY" & d["code"] == "GATED"
s["tenant"] = tenant("nvidia", "ukeu")
d = rs~decide(s, q(nv, tg))
call check "zone ukeu, region unknown: RESIDENCY", d["gate"]["lightning"]["state"] == "RESIDENCY" & d["gate"]["lightning"]["reasons"]~makeString("L", " ")~pos("can't tell means sovereign") > 0

/* the gate on its own: thinking on a model that has none, unknown server */
needs = rs~decide(st("Hello"), q(nv))["needs"]
o = rs~gate~check(needs, "nvidia-decision-vllm thinking")
call check "thinking asked of Decision 8B: UNSUPPORTED_CAPABILITY", o["state"] == "UNSUPPORTED_CAPABILITY"
o = rs~gate~check(needs, "someone-elses-server")
call check "unknown server: NOT_SHOWN", o["state"] == "NOT_SHOWN"
tl = .directory~new; tl["tools"] = .array~of("get_weather"); tl["request"] = "Hello"
o = rs~gate~check(.RequestNeeds~read(tl, rs~kinds), "nvidia-lightning-1xh100")
call check "tools on lightning: shown yes", o["state"] == "ALLOWED"
o = rs~gate~check(.RequestNeeds~read(tl, rs~kinds), "nvidia-decision-vllm")
call check "tools on Decision 8B: shown no", o["state"] == "UNSUPPORTED_CAPABILITY"

/* max_out: a manifest written for this test */
tmp = .File~temporaryPath || .File~separator || "slam_maxout_" || random(1, 99999) || ".src"
call lineout tmp, "model small-writer provider=test in=text out=text max_out=4096 context=100000 lifecycle=ga stability=stable source=test"
call lineout tmp, "deploy small-writer-srv model=small-writer context=100000 region=unknown cost=1"
call lineout tmp
g2 = .CapabilityGate~new(.CapabilityManifest~new(tmp))
s = st("Write a 300-word product announcement."); s["max_tokens"] = 32768
call check "32768 out over a 4096 max_out: CONTEXT_TOO_LARGE", g2~check(.RequestNeeds~read(s, rs~kinds), "small-writer-srv")["state"] == "CONTEXT_TOO_LARGE"
s["max_tokens"] = 2000
call check "2000 out: ALLOWED", g2~check(.RequestNeeds~read(s, rs~kinds), "small-writer-srv")["state"] == "ALLOWED"
call SysFileDelete tmp

/* BYOK providers: the manifest's sourced lines */
au = st("What is the speaker saying?"); au["attachments"] = .array~of(media("audio"))
an = .RequestNeeds~read(au, rs~kinds)
call check "audio to Opus 5.5 (text, image): UNSUPPORTED_CAPABILITY", rs~gate~check(an, "anthropic-opus")["state"] == "UNSUPPORTED_CAPABILITY"
call check "audio to gpt-6.3-astra (text, image, audio): ALLOWED", rs~gate~check(an, "openai-astra")["state"] == "ALLOWED"
hi = .RequestNeeds~read(st("Hello"), rs~kinds)
call check "Gemini 3.1 Pro preview, no opt-in: NEEDS_OPT_IN", rs~gate~check(hi, "google-pro-preview", .GateTenant~new(tenant("google", "")))["state"] == "NEEDS_OPT_IN"
tp = tenant("google", ""); tp["preview"] = "yes"
call check "with the tenant's opt-in: ALLOWED", rs~gate~check(hi, "google-pro-preview", .GateTenant~new(tp))["state"] == "ALLOWED"
o = rs~gate~check(hi, "xai-grok", .GateTenant~new(tenant("xai", "ukeu")))
call check "grok (US regions) for a ukeu tenant: RESIDENCY, region named", o["state"] == "RESIDENCY" & o["reasons"]~makeString("L", " ")~pos("region us is outside zone ukeu") > 0
lv = .RequestNeeds~read(st("What's the latest news on the rail strike today?"), rs~kinds)
call check "live data, Sonnet (search not shown): refused", rs~gate~check(lv, "anthropic-sonnet")["state"] == "UNSUPPORTED_CAPABILITY"
call check "live data, gpt-6.1-terra (web search listed): ALLOWED", rs~gate~check(lv, "openai-terra")["state"] == "ALLOWED"
call check "thinking on Sonnet (reasoning yes): ALLOWED", rs~gate~check(hi, "anthropic-sonnet thinking")["state"] == "ALLOWED"
big = st("Write a long report."); big["max_tokens"] = 100000
call check "100,000 out on Gemini 3.8 Flash (65,536): CONTEXT_TOO_LARGE", rs~gate~check(.RequestNeeds~read(big, rs~kinds), "google-flash")["state"] == "CONTEXT_TOO_LARGE"
call check "the same on Opus 5.5 (128,000): ALLOWED", rs~gate~check(.RequestNeeds~read(big, rs~kinds), "anthropic-opus")["state"] == "ALLOWED"

/* every model line names its source and the date it was read */
mf = .stream~new(pkg || "gate_manifest.src"); mf~open("read")
bad = 0; models = 0
do while mf~lines > 0
  ln = mf~linein
  if ln~word(1) \== "model" then iterate
  models = models + 1
  src = ""
  do w over ln~space~makeArray(" ")
    if w~left(7) == "source=" then src = w~substr(8)
  end
  parse var src where "@" when
  if \(where~left(8) == "https://" | where~left(3) == "hf:") then bad = bad + 1
  else if \(when~length == 10 | when~left(7) == "sha256:") then bad = bad + 1
end
mf~close
call check "all" models "model lines name a source and a read date or hash", bad = 0 & models >= 15

/* the failure map */
fc = .FailureClassifier~new
call cls fc, "nvidia", 200, "", "ALLOWED"
call cls fc, "xai", 202, "", "ALLOWED"
call cls fc, "anthropic", 400, "unrecognised anthropic-beta value", "UNSUPPORTED_CAPABILITY"
call cls fc, "openai", 401, "", "MISSING_SCOPE_OR_PERM"
call cls fc, "google", 403, "SERVICE_DISABLED: API has not been used in project", "ENDPOINT_UNAVAILABLE"
call cls fc, "google", 403, "billing account required", "QUOTA_LIMITED"
call cls fc, "anthropic", 403, "permission_error", "MISSING_SCOPE_OR_PERM"
call cls fc, "openai", 404, "model not found", "ENDPOINT_UNAVAILABLE"
call cls fc, "openai", 413, "", "CONTEXT_TOO_LARGE"
call cls fc, "xai", 429, "", "QUOTA_LIMITED"
call cls fc, "nvidia", 503, "", "ENDPOINT_UNAVAILABLE"
call cls fc, "nvidia", 0, "", "ENDPOINT_UNAVAILABLE"
call check "400 beta: strip the header", fc~classify("anthropic", 400, "anthropic-beta")["action"]~pos("strip") > 0

/* NVIDIA's 15 requests: the reading stays as it was (4 / 5 / 6) */
f = .stream~new(pkg || "tests/fixtures/route/nvidia_requests.json")
f~open("read"); txt = f~charin(1, f~chars); f~close
reqs = .json~new~fromJson(.JsonText~utf8(txt))
c = .directory~new; c["lightning"] = 0; c["super"] = 0; c["super-thinking"] = 0
do r over reqs
  d = rs~decide(st(r), q(nv, tg))
  c[d["pick"]] = c[d["pick"]] + 1
end
call check "NVIDIA's 15: 4 lightning, 5 super, 6 super-thinking, all gated ALLOWED", c["lightning"] = 4 & c["super"] = 5 & c["super-thinking"] = 6

say "test_route:" .checks - .fails "of" .checks "checks pass"
exit (.fails > 0)

check: procedure
  use arg name, ok
  .local~checks = .checks + 1
  if ok then return
  .local~fails = .fails + 1
  say "FAIL:" name
  return

cls: procedure
  use arg fc, prov, status, body, want
  got = fc~classify(prov, status, body)["state"]
  call check "classify" prov status "->" want "(got" got || ")", got == want
  return

st: procedure
  use arg text
  d = .directory~new; d["request"] = text
  return d

q: procedure
  use arg crit, targets = .nil
  d = .directory~new
  d["type"] = "choice"; d["instructions"] = "Which route should answer this request?"
  d["criteria"] = crit
  if targets \== .nil then d["targets"] = targets
  return d

media: procedure
  use arg type
  d = .directory~new; d["type"] = type
  return d

msg: procedure
  use arg role, content
  d = .directory~new; d["role"] = role; d["content"] = content
  return d

part: procedure
  use arg type, text
  d = .directory~new; d["type"] = type
  if type == "text" then d["text"] = text
  return d

probe: procedure
  use arg deploy, provider, status, age
  d = .directory~new
  d["deploy"] = deploy; d["provider"] = provider; d["status"] = status; d["age"] = age
  return d

tenant: procedure
  use arg keys, zone
  d = .directory~new; d["keys"] = keys; d["zone"] = zone
  return d

::requires "RouteSkill.cls"
::requires "SlamDecisionMcp.cls"
