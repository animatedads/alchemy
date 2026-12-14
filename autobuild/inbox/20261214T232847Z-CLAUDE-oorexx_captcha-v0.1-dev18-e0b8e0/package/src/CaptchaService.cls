/* CaptchaService.cls -- the two admission lanes behind one facade.
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 * Methods that touch shared state run under the object guard. The LLM
 * judge runs the jail with the guard released, so one slow submission does
 * not stall other HTTP workers.
 */

/* Clock values are 11-17 digits; default NUMERIC DIGITS 9 would round them. */
::options digits 20
::requires "CaptchaCore.cls"
::requires "CaptchaLlmLane.cls"
::requires "CaptchaWorkOrders.cls"
::requires "CaptchaSites.cls"
::requires "CaptchaGif.cls"
::requires "CaptchaStrokes.cls"
::requires "CaptchaDocuments.cls"
::requires "CaptchaRoad.cls"
::requires "CaptchaGuitar.cls"
::requires "CaptchaCave.cls"
::requires "CaptchaPolicy.cls"
::requires "rxunixsys" LIBRARY

::class CaptchaConfig public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute stateDir
::attribute rexxPrefix
::attribute bwrap
::attribute buttonCount
::attribute sequenceLength
::attribute batchSize
::attribute refillCooldown
::attribute challengeTtl
::attribute challengeAttempts
::attribute flashMillis
::attribute gapMillis
::attribute tokenTtl
::attribute taskTtl
::attribute taskAttempts
::attribute echoLog
::attribute orderPostSpendsToken
::attribute requireRegisteredSite
::attribute syntheticFamilies
::attribute strokeSetsNeeded
::attribute fetchHosts
::attribute documentLoopSeconds
::attribute humanGame
::attribute roadClientTimes
::attribute peerCooldownSeconds
::attribute defaultPolicy
::attribute testAccounts
::attribute peerCooldownMaxSeconds

::method init
  expose stateDir rexxPrefix bwrap buttonCount sequenceLength batchSize refillCooldown challengeTtl challengeAttempts flashMillis gapMillis tokenTtl taskTtl taskAttempts echoLog orderPostSpendsToken requireRegisteredSite syntheticFamilies strokeSetsNeeded fetchHosts documentLoopSeconds humanGame roadClientTimes peerCooldownSeconds peerCooldownMaxSeconds defaultPolicy testAccounts
  stateDir = "./captcha-state"
  rexxPrefix = self~findRexxPrefix
  bwrap = "/usr/bin/bwrap"
  buttonCount = 4
  sequenceLength = 5
  batchSize = 10
  refillCooldown = 600
  /* Claude (Sonnet 5.5): 120 s let a tool-driven agent screenshot, decode
   * and click at leisure; a person needs about 10 s after the image ends. */
  challengeTtl = 25
  challengeAttempts = 2
  flashMillis = 450
  gapMillis = 200
  tokenTtl = 1800
  taskTtl = 1800
  taskAttempts = 3
  echoLog = .true
  orderPostSpendsToken = .true
  requireRegisteredSite = .false
  syntheticFamilies = .false
  strokeSetsNeeded = 2
  fetchHosts = "archive.org"
  documentLoopSeconds = 20      /* 0: no background loop (tests tick by hand) */
  humanGame = "library"         /* library (dev13), road, guitar, simon, or either (road/simon) */
  /* the games the library deals from are the policy's "library" (dev16) */
  /* play-test accounts (Claude (Sonnet 5.5) asked for one): they may pick
   * the game with game=, and the one-go wait does not apply. Safe because a
   * token is only good for the account it was earned for: no site accepts a
   * playtest token. Empty: none. */
  testAccounts = "playtest"
  roadClientTimes = .false      /* dev9 path that trusted the page's move times; off */
  /* a failed or abandoned human go costs this caller a wait, doubling up to
   * the maximum; 0 turns it off. One go means one go (Claude (Sonnet 5.5)). */
  peerCooldownSeconds = 10
  peerCooldownMaxSeconds = 300
  /* how fiendish the games are, for accounts without a site policy
   * (dev16, Tom Dyer: "users can decide by policy how fiendish they are,
   * server side"). A CaptchaPolicy spec: gentle, standard or fiendish, then
   * ;key=value overrides. The road and swamp sizes and times that were
   * settings here until dev15 are in the policy now. */
  defaultPolicy = "standard"
  /* the chunk size and how early chunks are released are policy since dev17
   * (road.chunkMs, frames.lookaheadMs) */


/* Prefix of the interpreter the jail runs: CAPTCHA_REXX_PREFIX, else the
 * first rexx on PATH (prefix = parent of its bin directory). */
::method findRexxPrefix
  prefix = value("CAPTCHA_REXX_PREFIX", , "ENVIRONMENT")
  if prefix \= "" then return prefix
  path = value("PATH", , "ENVIRONMENT")
  do dir over path~makeArray(":")
    if dir = "" then iterate
    if SysFileExists(dir || "/rexx") then do
      real = dir
      if real~right(4) = "/bin" then return real~left(real~length - 4)
    end
  end
  return "/usr/local"


::class CaptchaService public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute log get
::attribute pool get
::attribute tokens get
::attribute judge get
::attribute families get
::attribute config get

::method init
  expose config log entropy pool tokens judge harvest families challenges tasks counters desk orderFamily siteBook siteBookStamp material strokeFamily strokeJudge ingested documents gate tallies
  use strict arg config
  call SysMkDir config~stateDir
  if config~buttonCount < 2 | config~buttonCount > 5 then raise syntax 88.900 array("buttonCount must be 2 to 5 (five glyph colours in the flash palette)")
  log = .CaptchaLog~new(config~stateDir || "/captcha.log", config~echoLog)
  log~watch("CAPTCHASERVICE", .array~of("init", "humanChallenge", "humanAnswer", "llmRequest", "llmSubmit"))
  log~watch("CAPTCHASEQUENCEPOOL", .array~of("next"))
  log~watch("CAPTCHAWORKORDERDESK", .array~of("post", "fulfil", "answer"))
  log~watch("CAPTCHASERVICE", .array~of("siteVerify"))
  siteBook = .CaptchaSiteBook~new(config~stateDir || "/sites.book")
  siteBookStamp = self~bookStamp
  entropy = .CaptchaEntropy~new
  masterKey = self~loadMasterKey(config~stateDir || "/master.key", entropy)
  pool = .CaptchaSequencePool~new(config~stateDir, masterKey, entropy, log, config~buttonCount, config~sequenceLength, config~batchSize, config~refillCooldown)
  tokens = .CaptchaTokenAuthority~new(entropy, config~tokenTtl)
  sandbox = .CaptchaBwrapSandbox~new(config~rexxPrefix, config~bwrap)
  if \sandbox~available then sandbox = .CaptchaRefusingSandbox~new("bwrap or interpreter not found")
  judge = .CaptchaSubmissionJudge~new(config~stateDir || "/jobs", sandbox, entropy)
  jailProblem = judge~selfTest
  if jailProblem \= "" then if sandbox~name \= "refusing" then do
    log~warn(self, "init", "JAIL SELF-TEST FAILED:" jailProblem "-- LLM lane will refuse to execute until fixed")
    judge~sandbox = .CaptchaRefusingSandbox~new(jailProblem)
    sandbox = judge~sandbox
  end
  harvest = .CaptchaHarvest~new(config~stateDir || "/harvest")
  families = .array~of(.CaptchaCrcFamily~new, .CaptchaBaseNFamily~new, .CaptchaRleFamily~new)
  desk = .CaptchaWorkOrderDesk~new(config~stateDir || "/orders", judge, entropy, log)
  orderFamily = .CaptchaWorkOrderFamily~new(desk)
  log~watch("CAPTCHAMATERIALDESK", .array~of("post", "label"))
  log~watch("CAPTCHASERVICE", .array~of("ingestInbox"))
  material = .CaptchaMaterialDesk~new(config~stateDir || "/material", entropy, log, config~strokeSetsNeeded)
  strokeFamily = .CaptchaStrokeFamily~new(material)
  strokeJudge = .CaptchaStrokeJudge~new
  ingested = .set~new
  challenges = .directory~new
  tallies = .directory~new
  gate = .CaptchaPeerGate~new(config~peerCooldownSeconds, config~peerCooldownMaxSeconds)
  tasks = .directory~new
  counters = .directory~new
  do key over .array~of("humanIssued", "humanPassed", "humanFailed", "humanExhausted", "humanCoolingDown", "llmIssued", "llmPassed", "llmFailed", "harvested", "ordersPosted", "ordersFulfilled", "siteVerified", "siteRefused", "strokesPassed", "strokesFailed", "goldCrops")
    counters[key] = 0
  end
  provider = "native ooRexx"
  if .CryptoLibraryBuild~referenceSwitch \== .nil then provider = "Foreign Runtime switch installed"
  selfTestText = "pass"
  if jailProblem \= "" then selfTestText = "FAIL"
  self~ingestInbox
  log~watch("CAPTCHADOCUMENTMANAGER", .array~of("tick"))
  documents = .CaptchaDocumentManager~new(config~stateDir || "/documents", material, judge~sandbox, entropy, log, config~fetchHosts)
  if config~documentLoopSeconds > 0 then self~start("documentLoop")
  log~info(self, "init", "sites registered:" siteBook~sites~items "requireRegisteredSite:" config~requireRegisteredSite)
  log~info(self, "init", "state" config~stateDir "crypto:" provider "jail:" sandbox~name "self-test:" selfTestText "families:" families~items)

::method loadMasterKey
  use strict arg file, entropy
  if SysFileExists(file) then do
    key = linein(file)
    call lineout file
    if key~length = 128 then if key~datatype("X") then return key~lower
  end
  key = entropy~hex(64)
  call SysFileDelete file
  call charout file, ""
  call charout file
  /* owner-only before the secret is written */
  if SysChmod(file, "rw-------") \= 0 then raise syntax 88.900 array("cannot restrict permissions on " || file)
  s = .stream~new(file)
  s~open("write replace")
  s~lineout(key)
  s~close
  return key

::method counters
  expose counters
  copy = .directory~new
  do key over counters~allIndexes
    copy[key] = counters[key]
  end
  return copy

::method bump
  expose counters
  use strict arg key
  counters[key] = counters[key] + 1
  return counters[key]

/* The cost comparison (Tom Dyer: "cost of making something to break captcha
 * + running it vs doing some requested authorised llm coding task"): passes,
 * failures and seconds from challenge (or task) to pass, per game and per
 * LLM task kind. */
::method tally
  expose tallies
  use strict arg kind, passed, startMicros
  t = tallies[kind]
  if t == .nil then do
    t = .directory~new
    t["passed"] = 0
    t["failed"] = 0
    t["seconds"] = .array~new
    tallies[kind] = t
  end
  if \passed then do
    t["failed"] += 1
    return
  end
  t["passed"] += 1
  t["seconds"]~append((.CaptchaClock~micros - startMicros) / 1000000)
  if t["seconds"]~items > 500 then t["seconds"]~delete(1)

::method admissions
  expose tallies
  out = .directory~new
  do kind over tallies~allIndexes
    t = tallies[kind]
    d = .directory~new
    d["passed"] = t["passed"]
    d["failed"] = t["failed"]
    secs = t["seconds"]~copy~sort
    if secs~items > 0 then d["medianSecondsToPass"] = format(secs[(secs~items + 1) % 2], , 1)
    out[kind] = d
  end
  return out

::method cleanAccount
  use strict arg account
  account = account~strip
  if account = "" then return ""
  if account~length > 64 then return ""
  if account~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.@-") > 0 then return ""
  return account

/* -------------------------------- sites --------------------------------- */

::method bookStamp
  expose config
  f = .File~new(config~stateDir || "/sites.book")
  if \f~exists then return "none"
  return f~lastModified~string f~length

/* The operator tool edits sites.book while the server runs: reload on change. */
::method sites
  expose siteBook siteBookStamp
  stamp = self~bookStamp
  if stamp \== siteBookStamp then do
    siteBook~load
    siteBookStamp = stamp
  end
  return siteBook

/* "" when the account may be used from this page origin, else the reason. */
/* The policy for an account: its site's, else the server's default. A
 * policy that no longer parses falls back to standard, with a warning. */
::method policyFor
  expose config log
  use strict arg account
  spec = config~defaultPolicy
  site = self~sites~site(account)
  if site \== .nil then if site~policy \= "" then spec = site~policy
  signal on syntax name badPolicy
  return .CaptchaPolicy~new(spec)
badPolicy:
  log~warn(self, "policyFor", "account" account "policy" spec "refused; standard used")
  return .CaptchaPolicy~new("standard")

/* A site's own policy, set with the site's secret (users decide by policy,
 * server side). Returns a Directory: ok, policy (describe) or error. */
::method sitePolicy
  expose log
  use strict arg siteKey, secret, spec
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  if \self~sites~checkSecret(siteKey, secret) then do
    out["error"] = "unknown site or wrong secret"
    return out
  end
  signal on syntax name badSpec
  pol = self~sites~setPolicy(siteKey, spec)
  signal off syntax
  out["ok"] = .CaptchaJson~flag(.true)
  if pol == .nil then pol = self~policyFor(siteKey)
  out["policy"] = pol~describe
  log~info(self, "sitePolicy", "site" siteKey "policy" pol~spec)
  return out
badSpec:
  out["error"] = condition("O")["ADDITIONAL"][1]
  return out

::method accountProblem
  expose config
  use strict arg account, origin = ""
  site = self~sites~site(account)
  if site == .nil then do
    if config~requireRegisteredSite then return "account is not a registered site"
    return ""
  end
  if \site~allowsOrigin(origin) then return "this page origin is not registered for site" account
  return ""

::method originAllowed
  use strict arg account, origin
  return self~accountProblem(account, origin) = ""

::method challengeAccount
  expose challenges
  use strict arg challengeId
  c = challenges[challengeId]
  if c == .nil then return ""
  return c~account

/* The site's backend calls this with its secret and the visitor's token.
 * The token must have been issued for this site; it is spent here, so one
 * pass admits one submission. */
::method siteVerify
  expose log tokens
  use strict arg siteKey, secret, token
  out = .directory~new
  out["success"] = .CaptchaJson~flag(.false)
  book = self~sites
  if book~site(siteKey) == .nil then do
    out["error"] = "unknown site"
    self~bump("siteRefused")
    return out
  end
  if \book~checkSecret(siteKey, secret) then do
    out["error"] = "bad site secret"
    self~bump("siteRefused")
    log~warn(self, "siteVerify", "site" siteKey "bad secret")
    return out
  end
  check = tokens~check(token)
  if \check["valid"] then do
    out["error"] = "token " || check["reason"]
    self~bump("siteRefused")
    return out
  end
  if check["account"] \== siteKey then do
    out["error"] = "token was issued for another site"
    self~bump("siteRefused")
    return out
  end
  spent = tokens~spend(token)
  if \spent["valid"] then do
    out["error"] = "token " || spent["reason"]
    self~bump("siteRefused")
    return out
  end
  self~bump("siteVerified")
  log~info(self, "siteVerify", "site" siteKey "admitted" check["lane"] "pass")
  out["success"] = .CaptchaJson~flag(.true)
  out["lane"] = check["lane"]
  out["site"] = siteKey
  return out

/* ------------------------------ human lane ------------------------------ */

/* Unguarded: building a road takes up to a couple of seconds and must not
 * hold the service; the challenge is registered under the guard. */
::method humanChallenge unguarded
  expose config log entropy pool gate
  use strict arg account, origin = "", peer = "", wantGame = ""
  out = .directory~new
  account = self~cleanAccount(account)
  if account = "" then do
    out["ok"] = .CaptchaJson~flag(.false)
    out["error"] = "account must be 1-64 chars of A-Z a-z 0-9 _ . @ -"
    return out
  end
  problem = self~accountProblem(account, origin)
  if problem \= "" then do
    out["ok"] = .CaptchaJson~flag(.false)
    out["error"] = problem
    return out
  end
  pol = self~policyFor(account)
  out["level"] = pol~name
  playtest = config~testAccounts~wordpos(account) > 0
  if playtest then peer = ""                       /* no one-go wait for play-testers */
  wait = gate~admit(peer)
  if wait > 0 then do
    self~bump("humanCoolingDown")
    log~info(self, "humanChallenge", "account" account "peer" peer "cooling down" wait "s after a failed or abandoned go")
    out["ok"] = .CaptchaJson~flag(.false)
    out["error"] = "one go at a time: the last one failed or was left; wait" wait "s"
    out["retryAfterSeconds"] = wait
    out["llmLane"] = "/captcha/llm/request?account=" || account
    return out
  end
  game = config~humanGame
  if game = "either" then do
    if entropy~below(2) = 1 then game = "road"
    else game = "simon"
  end
  /* the library (Tom Dyer: "a lovely library of fun games"): one game dealt
   * at random per challenge, so a scripted attack needs one bot per game */
  if game = "library" then do
    shelf = pol~get("library")~space~makeArray(" ")
    game = shelf[entropy~below(shelf~items)]
  end
  if playtest & "road guitar cave simon"~wordpos(wantGame) > 0 then game = wantGame
  if game = "road" then return self~roadChallenge(account, out, peer, pol)
  if game = "guitar" then return self~guitarChallenge(account, out, peer, pol)
  if game = "cave" then return self~caveChallenge(account, out, peer, pol)
  /* only the shape game uses the account's precomputed sequences (dev16:
   * until now every game drew one, so ten roads closed a site's human lane
   * for ten minutes) */
  sequence = pool~next(account)
  if sequence == .nil then do
    self~bump("humanExhausted")
    out["ok"] = .CaptchaJson~flag(.false)
    out["error"] = "human sequences for this account are used up"
    out["retryAfterSeconds"] = pool~cooldownLeft(account)
    out["llmLane"] = "/captcha/llm/request?account=" || account
    return out
  end
  /* opaque per-challenge button ids, shuffled page order; the flash order
   * goes out only as an animated GIF with its own shuffled glyph order */
  hexPalette = .CaptchaGif~palette
  glyphs = .CaptchaGif~glyphNames
  ids = .array~new
  buttons = .array~new
  do b = 1 to config~buttonCount
    ids[b] = "b" || entropy~hex(6)        /* a letter first: an all-digit id went out as a JSON number (dev18) */
    btn = .directory~new
    btn["id"] = ids[b]
    btn["colour"] = "#" || hexPalette~substr((2 + b) * 6 + 1, 6)
    btn["glyph"] = glyphs[b]
    buttons~append(btn)
  end
  buttons = entropy~shuffle(buttons)
  answer = .array~new
  do press over sequence
    answer~append(ids[press])
  end
  /* image slot order is independent of the page order */
  imageOrder = .array~new
  do b = 1 to config~buttonCount
    imageOrder~append(b)
  end
  imageOrder = entropy~shuffle(imageOrder)
  slotOf = .array~new(config~buttonCount)
  imageGlyphs = .array~new
  imageColours = .array~new
  do slot = 1 to imageOrder~items
    b = imageOrder[slot]
    slotOf[b] = slot
    imageGlyphs~append(glyphs[b])
    imageColours~append(2 + b)
  end
  slots = .array~new
  do press over sequence
    slots~append(slotOf[press])
  end
  gif = .CaptchaGif~animate(imageGlyphs, imageColours, slots, config~flashMillis, config~gapMillis, 600)
  challengeId = entropy~hex(12)
  challenge = .CaptchaHumanChallenge~new(challengeId, account, buttons, answer, config~challengeTtl, config~challengeAttempts, config~flashMillis, config~gapMillis)
  challenge~image = gif
  challenge~peer = peer
  challenge~policy = pol
  self~register(challenge)
  log~info(self, "humanChallenge", "account" account "challenge" challengeId "buttons" config~buttonCount "presses" answer~items "gif bytes" gif~length)
  out["ok"] = .CaptchaJson~flag(.true)
  out["challenge"] = challengeId
  out["buttons"] = buttons
  out["presses"] = answer~items
  out["image"] = "/captcha/human/flash.gif?challenge=" || challengeId
  out["imageMillis"] = 600 + answer~items * (config~flashMillis + config~gapMillis)
  out["expiresInSeconds"] = config~challengeTtl
  return out

/* min/mean/max of the press gaps the widget reports, or "unreported". */
::method gapSummary
  use strict arg gapsText
  gaps = .array~new
  do g over gapsText~strip~makeArray(",")
    if g~datatype("N") then if g >= 0 then if g < 600000 then gaps~append(g)
  end
  if gaps~items = 0 then return "unreported"
  lo = gaps[1]
  hi = gaps[1]
  sum = 0
  do g over gaps
    lo = min(lo, g)
    hi = max(hi, g)
    sum += g
  end
  return "min" format(lo, , 0) "mean" format(sum / gaps~items, , 0) "max" format(hi, , 0) "ms"

/* Cross the road: the vehicles go out only as pixels; the walker is drawn
 * by the browser; the timed moves come back and are replayed here. */
::method roadChallenge unguarded
  expose config log entropy
  use strict arg account, out, peer = "", pol = (.CaptchaPolicy~new("standard"))
  game = self~makeRoad(pol)
  if game == .nil then do
    log~warn(self, "roadChallenge", "account" account "policy" pol~spec "gave no fair board in 400 tries; standard used")
    game = self~makeRoad(.CaptchaPolicy~new("standard"))
  end
  chunk = max(1, pol~get("road.chunkMs") % game~tickMs)
  /* every chunk drawn now, off the play (dev17, Claude (Sonnet 5.5): moves
   * that met a chunk being drawn were answered 200-300 ms late) */
  chunks = self~drawChunks(game, chunk)
  gif = chunks[0]
  challengeId = entropy~hex(12)
  playSeconds = game~ticks * game~tickMs / 1000
  challenge = .CaptchaHumanChallenge~new(challengeId, account, .array~new, .array~new, max(config~challengeTtl, trunc(playSeconds) + 10), 1, 0, 0)
  challenge~kind = "road"
  challenge~game = game
  challenge~chunks = chunks
  challenge~image = gif
  challenge~peer = peer
  challenge~policy = pol
  self~register(challenge)
  log~info(self, "humanChallenge", "account" account "road" challengeId "lanes" game~lanes "swamp" game~swamp "fastest" game~bestTicks "ticks; first gif bytes" gif~length)
  out["ok"] = .CaptchaJson~flag(.true)
  out["type"] = "road"
  out["challenge"] = challengeId
  out["image"] = "/captcha/human/flash.gif?challenge=" || challengeId
  out["cols"] = game~cols
  out["rows"] = game~rows
  out["cell"] = .CaptchaRoadGame~CELL
  out["startCol"] = game~startCol
  out["tickMs"] = game~tickMs
  out["playMillis"] = game~ticks * game~tickMs
  /* the traffic comes in chunks tied to the server's clock (Claude (Sonnet
   * 5.5)): frames from tick k are served from k*tickMs - lookaheadMs after
   * start, so a plan can look no further ahead than the server lets it */
  out["chunkTicks"] = chunk
  out["lookaheadMs"] = pol~get("frames.lookaheadMs")
  out["frames"] = "/captcha/human/road/frames.gif?challenge=" || challengeId || "&from="
  out["expiresInSeconds"] = max(config~challengeTtl, trunc(playSeconds) + 10)
  return out

/* A road and swamp built to the policy, or .nil if the policy's bounds
 * left no fair board in 400 tries. */
::method makeRoad unguarded
  expose entropy
  use strict arg pol
  signal on syntax name noBoard
  return .CaptchaRoadGame~new(entropy, 10, pol~get("road.lanes"), 250, trunc(pol~get("road.seconds") * 4), pol~get("road.dashMax"), pol~get("road.frameMax"), pol~get("road.dashMin"), pol~get("road.swamp"))
noBoard:
  return .nil

::method guitarChallenge unguarded
  expose config log entropy
  use strict arg account, out, peer = "", pol = (.CaptchaPolicy~new("standard"))
  knobs = .directory~new
  do k over .array~of("beatMs", "cueMs", "dwellMs", "passShare")
    knobs[k] = pol~get("guitar." || k)
  end
  game = .CaptchaGuitarGame~new(entropy, "", knobs)
  chunks = self~drawChunks(game, game~chunkTicks)
  gif = chunks[0]
  challengeId = entropy~hex(12)
  playSeconds = game~playMillis / 1000
  challenge = .CaptchaHumanChallenge~new(challengeId, account, .array~new, .array~new, max(config~challengeTtl, trunc(playSeconds) + 15), 1, 0, 0)
  challenge~kind = "guitar"
  challenge~game = game
  challenge~chunks = chunks
  challenge~image = gif
  challenge~peer = peer
  challenge~policy = pol
  self~register(challenge)
  log~info(self, "humanChallenge", "account" account "guitar" challengeId "notes" game~notes~items "strums" game~strums~items "; first gif bytes" gif~length)
  out["ok"] = .CaptchaJson~flag(.true)
  out["type"] = "guitar"
  out["challenge"] = challengeId
  out["image"] = "/captcha/human/flash.gif?challenge=" || challengeId
  out["frames"] = "/captcha/human/frames.gif?challenge=" || challengeId || "&from="
  out["strings"] = game~strings
  out["frets"] = game~frets
  out["cellW"] = .CaptchaGuitarGame~CELLW
  out["cellH"] = .CaptchaGuitarGame~CELLH
  out["tuning"] = .CaptchaGuitarGame~tuning
  out["tickMs"] = game~tickMs
  out["beatMs"] = game~beatMs
  out["leadInBeats"] = game~leadInBeats
  out["beats"] = game~leadInBeats + game~songBeats
  out["playMillis"] = game~playMillis
  out["chunkTicks"] = game~chunkTicks
  out["lookaheadMs"] = pol~get("frames.lookaheadMs")
  out["expiresInSeconds"] = max(config~challengeTtl, trunc(playSeconds) + 15)
  return out

/* Live guitar: hold (s, f), lift, finish. */
::method guitarEvent
  expose challenges
  use strict arg challengeId, kind, s = "", f = "", atMicros = "", seq = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  c = challenges[challengeId]
  if c == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~kind \= "guitar" | c~run == .nil then do
    out["error"] = "not started"
    return out
  end
  run = c~run
  if atMicros = "" then atMicros = .CaptchaClock~micros
  if seq = "" then seq = run~moves + 1
  if \seq~datatype("W") then do
    out["error"] = "seq must be a whole number"
    return out
  end
  run~arrive(seq, kind, s, f, (atMicros - c~startMicros) % 1000)
  out["ok"] = .CaptchaJson~flag(.true)
  out["held"] = run~held
  return out

::method guitarFinish
  expose challenges tokens log gate
  use strict arg challengeId, atMicros = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  c = challenges[challengeId]
  if c == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~kind \= "guitar" | c~run == .nil then do
    out["error"] = "not started"
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  run = c~run
  state = run~finish((atMicros - c~startMicros) % 1000)
  if state = "early" then do
    out["error"] = run~detail
    return out
  end
  if state = "passed" & c~policy \== .nil then if run~phaseSpread >= 0 then if run~phaseSpread < c~policy~get("guitar.minSpreadMs") then do
    state = "failed"
    run~detail = "presses too regular for this site;" run~detail
  end
  challenges~remove(challengeId)
  gate~closed(c~peer, challengeId, state = "passed")
  self~tally("guitar", state = "passed", c~issuedMicros)
  out["detail"] = run~detail
  if state \= "passed" then if \self~showScores(c) then out["detail"] = "not quite: have another go"
  if self~config~testAccounts~wordpos(c~account) > 0 then out["debug"] = run~detail
  if state = "passed" then do
    self~bump("humanPassed")
    log~info(self, "humanAnswer", "account" c~account "guitar" challengeId "PASS" run~detail ";" run~phaseNote)
    out["ok"] = .CaptchaJson~flag(.true)
    out["token"] = tokens~issue("human", c~account)
    return out
  end
  self~bump("humanFailed")
  log~warn(self, "humanAnswer", "account" c~account "guitar" challengeId "FAIL" run~detail ";" run~phaseNote)
  out["error"] = out["detail"]
  return out

::method caveChallenge unguarded
  expose config log entropy
  use strict arg account, out, peer = "", pol = (.CaptchaPolicy~new("standard"))
  knobs = .directory~new
  knobs["beam"] = pol~get("cave.beam")
  knobs["onRadius"] = pol~get("cave.onRadius")
  knobs["fishSpeed"] = pol~get("cave.fishSpeed")
  knobs["torchSpeed"] = pol~get("cave.torchSpeed")
  game = .CaptchaCaveGame~new(entropy, 160, 120, trunc(pol~get("cave.seconds") * 10), trunc(pol~get("cave.needSeconds") * 10), knobs)
  challengeId = entropy~hex(12)
  playSeconds = game~playMillis / 1000
  challenge = .CaptchaHumanChallenge~new(challengeId, account, .array~new, .array~new, max(config~challengeTtl, trunc(playSeconds) + 15), 1, 0, 0)
  challenge~kind = "cave"
  challenge~game = game
  challenge~image = ""
  challenge~peer = peer
  challenge~policy = pol
  self~register(challenge)
  log~info(self, "humanChallenge", "account" account "cave" challengeId "dive" playSeconds "s, need" game~needTicks * game~tickMs / 1000 "s on the fish")
  out["ok"] = .CaptchaJson~flag(.true)
  out["type"] = "cave"
  out["challenge"] = challengeId
  out["width"] = game~width
  out["height"] = game~height
  out["beamRadius"] = game~beamR
  out["tickMs"] = game~tickMs
  out["playMillis"] = game~playMillis
  out["needMillis"] = game~needTicks * game~tickMs
  out["expiresInSeconds"] = max(config~challengeTtl, trunc(playSeconds) + 15)
  return out

/* Live cave: the torch at (x, y) now; answers the lit patch. Returns a
 * Directory: gif, left, top; or error and status. */
::method caveLook
  expose challenges
  use strict arg challengeId, x, y, atMicros = "", seq = ""
  out = .directory~new
  out["status"] = 400
  c = challenges[challengeId]
  if c == .nil then do
    out["status"] = 404
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~kind \= "cave" | c~run == .nil then do
    out["error"] = "start the dive first"
    return out
  end
  if \x~datatype("N") | \y~datatype("N") then do
    out["error"] = "x and y are numbers"
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  game = c~game
  atMs = (atMicros - c~startMicros) % 1000
  if atMs > game~playMillis + 1000 then do
    out["status"] = 409
    out["error"] = "the dive is over"
    return out
  end
  /* looks faster than the site allows are refused (policy cave.minLookMs;
   * Claude (Sonnet 5.5): "Past about 10 a second, refuse or slow them") */
  minLook = 60
  if c~policy \== .nil then minLook = c~policy~get("cave.minLookMs")
  if atMs - c~run~lastLookMs < minLook then do
    out["status"] = 409
    out["error"] = "looking too often: one look per" minLook "ms"
    return out
  end
  at = c~run~look(x, y, atMs, seq)
  w = game~window(at[1], at[2], min(atMs % game~tickMs, game~ticks - 1))
  out["gif"] = .CaptchaCaveGame~gifOf(w)
  out["left"] = w["left"]
  out["top"] = w["top"]
  return out

/* Does the site's policy give a failing player the score? */
::method showScores
  use strict arg c
  if c~policy == .nil then return .false
  return c~policy~get("results.scores") = 1

/* For play-test accounts only (Claude (Sonnet 5.5) asked, to calibrate a
 * detector without spending goes): the score, the fish every half second
 * and the torch where the server held it. Worthless to a site: a play-test
 * token verifies for no site. */
::method caveDebug
  use strict arg c
  d = .directory~new
  game = c~game
  d["score"] = c~run~detail
  fish = .array~new
  do k = 0 to game~ticks - 1 by 5
    fish~append(k * game~tickMs || ":" || game~fishAt(k))
  end
  d["fish"] = fish
  torch = .array~new
  do e over c~run~track
    torch~append(e[1] || ":" || format(e[2], , 1) format(e[3], , 1))
  end
  d["torch"] = torch
  return d

::method caveFinish
  expose challenges tokens log gate
  use strict arg challengeId, atMicros = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  c = challenges[challengeId]
  if c == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~kind \= "cave" | c~run == .nil then do
    out["error"] = "not started"
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  run = c~run
  state = run~finish((atMicros - c~startMicros) % 1000)
  if state = "early" then do
    out["error"] = run~detail
    return out
  end
  challenges~remove(challengeId)
  gate~closed(c~peer, challengeId, state = "passed")
  self~tally("cave", state = "passed", c~issuedMicros)
  out["detail"] = run~detail
  /* the score is the site's to give away (dev18, Claude (Sonnet 5.5): "the
   * failure message leaks the score ... lets it tune offline") */
  if state \= "passed" then if \self~showScores(c) then out["detail"] = "the fish got away"
  if self~config~testAccounts~wordpos(c~account) > 0 then out["debug"] = self~caveDebug(c)
  if state = "passed" then do
    self~bump("humanPassed")
    log~info(self, "humanAnswer", "account" c~account "cave" challengeId "PASS" run~detail ";" run~pathNote)
    out["ok"] = .CaptchaJson~flag(.true)
    out["token"] = tokens~issue("human", c~account)
    return out
  end
  self~bump("humanFailed")
  log~warn(self, "humanAnswer", "account" c~account "cave" challengeId "FAIL" run~detail ";" run~pathNote)
  out["error"] = out["detail"]
  return out

/* All of a game's GIF chunks, by first tick. */
::method drawChunks unguarded
  use strict arg game, chunk
  out = .directory~new
  do k = 0 to game~ticks - 1 by chunk
    out[k] = game~gif(k, min(chunk, game~ticks - k))
  end
  return out

::method register
  expose challenges gate
  use strict arg challenge
  challenges[challenge~challengeId] = challenge
  gate~opened(challenge~peer, challenge~challengeId, challenge~policy)
  self~bump("humanIssued")

::method roadStart
  expose challenges log
  use strict arg challengeId, atMicros = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  c = challenges[challengeId]
  if c == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~kind \= "road" & c~kind \= "guitar" & c~kind \= "cave" then do
    out["error"] = "not a live game"
    return out
  end
  if c~run \== .nil then do
    out["error"] = "already started"
    return out
  end
  if c~image \== "" then do
    out["error"] = "start after the road image has loaded"
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  c~startMicros = atMicros
  if c~kind = "guitar" then c~run = .CaptchaGuitarRun~new(c~game, 150, 200, 60, c~game~dwellMs, c~game~passShare)
  else if c~kind = "cave" then c~run = .CaptchaCaveRun~new(c~game, 600, c~game~torchSpeed)
  else c~run = .CaptchaRoadRun~new(c~game)
  out["ok"] = .CaptchaJson~flag(.true)
  return out

/* The next chunk of traffic: frames from tick fromTick, served no earlier
 * than fromTick*tickMs - lookaheadMs after start. Returns a Directory: gif,
 * or error and status (409 too early, 404 unknown, 400 bad request). */
/* Unguarded (dev17, Claude (Sonnet 5.5): moves that met a chunk being drawn
 * were answered 200-300 ms late): drawing a chunk must not hold the
 * service, and the game's judging methods are unguarded too. */
::method roadFrames unguarded
  expose challenges config
  use strict arg challengeId, fromTick, atMicros = ""
  out = .directory~new
  out["status"] = 400
  c = challenges[challengeId]
  if c == .nil then do
    out["status"] = 404
    out["error"] = "unknown or used challenge"
    return out
  end
  if (c~kind \= "road" & c~kind \= "guitar") | c~run == .nil then do
    out["error"] = "start the road first"
    return out
  end
  game = c~game
  pol = c~policy
  if pol == .nil then pol = .CaptchaPolicy~new("standard")
  if c~kind = "guitar" then chunk = game~chunkTicks
  else chunk = max(1, pol~get("road.chunkMs") % game~tickMs)
  if chunk <= 0 | \fromTick~datatype("W") then do
    out["error"] = "from must be a tick number"
    return out
  end
  if fromTick <= 0 | fromTick >= game~ticks | fromTick // chunk \= 0 then do
    out["error"] = "from must be a multiple of" chunk "between 1 and" game~ticks - 1
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  nowMs = (atMicros - c~startMicros) % 1000
  openMs = fromTick * game~tickMs - pol~get("frames.lookaheadMs")
  if nowMs < openMs then do
    out["status"] = 409
    out["error"] = "too early: these frames are served from" openMs "ms"
    return out
  end
  if c~chunks \== .nil then if c~chunks~hasIndex(fromTick) then do
    out["gif"] = c~chunks[fromTick]
    return out
  end
  out["gif"] = game~gif(fromTick, min(chunk, game~ticks - fromTick))
  return out

/* Live road: where the walker is now (the water carries it). */
::method roadWhere
  expose challenges tokens log gate
  use strict arg challengeId, atMicros = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  c = challenges[challengeId]
  if c == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~run == .nil then do
    out["error"] = "not started"
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  run = c~run
  state = run~look((atMicros - c~startMicros) % 1000)
  out["row"] = run~row
  out["col"] = run~col
  out["state"] = state
  if state = "walking" then do
    out["ok"] = .CaptchaJson~flag(.true)
    return out
  end
  challenges~remove(challengeId)
  gate~closed(c~peer, challengeId, .false)
  self~tally("road", .false, c~issuedMicros)
  self~bump("humanFailed")
  log~warn(self, "humanAnswer", "account" c~account "road" challengeId "FAIL live" run~detail ";" run~phaseNote)
  out["error"] = run~detail
  return out

/* Live road: one request per press, stamped on arrival. */
::method roadMove
  expose challenges tokens log gate
  use strict arg challengeId, d, atMicros = "", seq = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  c = challenges[challengeId]
  if c == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  if c~run == .nil then do
    out["error"] = "not started"
    return out
  end
  d = d~upper
  if d~length \= 1 | "UDLR"~pos(d) = 0 then do
    out["error"] = "d must be U, D, L or R"
    return out
  end
  if atMicros = "" then atMicros = .CaptchaClock~micros
  atMs = (atMicros - c~startMicros) % 1000
  run = c~run
  /* presses may overtake each other on separate connections: apply them in
   * the page's order, each with its own arrival time */
  if seq = "" then seq = run~moves + run~pendingCount + 1
  if \seq~datatype("W") then do
    out["error"] = "seq must be a whole number"
    return out
  end
  state = run~arrive(seq, d, atMs)
  out["row"] = run~row
  out["col"] = run~col
  out["state"] = state
  if state = "walking" then do
    out["ok"] = .CaptchaJson~flag(.true)
    return out
  end
  /* a site may set a floor under the crossing time (policy road.minSeconds;
   * 0 by default: it costs fast people their pass too) */
  /* a site may refuse presses as regular as a metronome (policy
   * road.minSpreadMs; 0 by default: a bot defeats it with jitter) */
  if state = "crossed" & c~policy \== .nil then if run~phaseSpread >= 0 then if run~phaseSpread < c~policy~get("road.minSpreadMs") then do
    state = "hit"
    run~detail = "presses too regular for this site"
    out["state"] = state
  end
  if state = "crossed" & c~policy \== .nil then if run~finishMs < c~policy~get("road.minSeconds") * 1000 then do
    state = "hit"
    run~detail = "crossed in" format(run~finishMs / 1000, , 2) "s: faster than this site allows (" || c~policy~get("road.minSeconds") "s)"
    out["state"] = state
  end
  challenges~remove(challengeId)
  gate~closed(c~peer, challengeId, state = "crossed")
  self~tally("road", state = "crossed", c~issuedMicros)
  if state = "crossed" then do
    self~bump("humanPassed")
    log~info(self, "humanAnswer", "account" c~account "road" challengeId "PASS live" run~detail "moves" run~moves ";" run~phaseNote)
    out["ok"] = .CaptchaJson~flag(.true)
    out["token"] = tokens~issue("human", c~account)
    out["detail"] = run~detail
    return out
  end
  self~bump("humanFailed")
  log~warn(self, "humanAnswer", "account" c~account "road" challengeId "FAIL live" run~detail ";" run~phaseNote)
  out["error"] = run~detail
  return out

/* The flash image is served once; the answer stays server-side. */
::method humanImage
  expose challenges
  use strict arg challengeId
  c = challenges[challengeId]
  if c == .nil then return ""
  image = c~image
  c~image = ""
  return image

/* Operator/test access: the road game behind a challenge. */
::method challengeGame
  expose challenges
  use strict arg challengeId
  c = challenges[challengeId]
  if c == .nil then return .nil
  return c~game

/* Operator/test access to the service's entropy source. */
::method entropyForTests
  expose entropy
  return entropy

/* Operator/test access: the answer of an issued challenge. */
::method challengeAnswer
  expose challenges
  use strict arg challengeId
  c = challenges[challengeId]
  if c == .nil then return .nil
  return c~answer

::method humanAnswer
  expose log challenges tokens gate
  use strict arg challengeId, pressesText
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  challenge = challenges[challengeId]
  if challenge == .nil then do
    out["error"] = "unknown or used challenge"
    return out
  end
  elapsedMillis = (.CaptchaClock~micros - challenge~issuedMicros) % 1000
  if .CaptchaClock~seconds > challenge~expiresAt then do
    challenges~remove(challengeId)
    gate~closed(challenge~peer, challengeId, .false)
    out["error"] = "challenge expired"
    return out
  end
  if challenge~kind = "guitar" | challenge~kind = "cave" then do
    challenges~remove(challengeId)
    gate~closed(challenge~peer, challengeId, .false)
    out["error"] = "the" challenge~kind "is played live: POST /captcha/human/" || challenge~kind || "/start, then its live requests, then /finish"
    out["attemptsLeft"] = 0
    return out
  end
  if challenge~kind = "road" then do
    /* one try: the road plays once */
    challenges~remove(challengeId)
    if \self~config~roadClientTimes then do
      gate~closed(challenge~peer, challengeId, .false)
      out["error"] = "the road is played live: POST /captcha/human/road/start, then /captcha/human/road/move per press"
      out["attemptsLeft"] = 0
      return out
    end
    parse var pressesText movesText "|" .
    verdict = challenge~game~judge(movesText)
    if verdict["ok"] then if verdict["finishMs"] > elapsedMillis then do
      verdict["ok"] = .false
      verdict["detail"] = "claimed crossing time is later than the answer arrived"
    end
    if verdict["ok"] then do
      gate~closed(challenge~peer, challengeId, .true)
      self~bump("humanPassed")
      log~info(self, "humanAnswer", "account" challenge~account "road" challengeId "PASS" verdict["detail"] "moves" movesText~makeArray(",")~items)
      out["ok"] = .CaptchaJson~flag(.true)
      out["token"] = tokens~issue("human", challenge~account)
      out["detail"] = verdict["detail"]
      return out
    end
    gate~closed(challenge~peer, challengeId, .false)
    self~bump("humanFailed")
    log~warn(self, "humanAnswer", "account" challenge~account "road" challengeId "FAIL" verdict["detail"])
    out["error"] = verdict["detail"]
    out["attemptsLeft"] = 0
    return out
  end
  /* body: id,id,...[|gap,gap,...] where gaps are the widget's milliseconds
   * between presses; logged, not enforced (Claude, Sonnet 5.5 suggestion) */
  parse var pressesText idsText "|" gapsText
  presses = idsText~strip~makeArray(",")
  timing = self~gapSummary(gapsText)
  match = presses~items = challenge~answer~items
  if match then do i = 1 to presses~items
    if presses[i]~strip \== challenge~answer[i] then match = .false
  end
  tooFast = elapsedMillis < challenge~minimumMillis
  if match then if \tooFast then do
    challenges~remove(challengeId)
    gate~closed(challenge~peer, challengeId, .true)
    self~tally(challenge~kind, .true, challenge~issuedMicros)
    self~bump("humanPassed")
    token = tokens~issue("human", challenge~account)
    log~info(self, "humanAnswer", "account" challenge~account "challenge" challengeId "PASS in" elapsedMillis "ms; press gaps" timing)
    out["ok"] = .CaptchaJson~flag(.true)
    out["token"] = token
    return out
  end
  self~bump("humanFailed")
  challenge~attemptsLeft = challenge~attemptsLeft - 1
  if challenge~attemptsLeft <= 0 then do
    challenges~remove(challengeId)
    gate~closed(challenge~peer, challengeId, .false)
    self~tally(challenge~kind, .false, challenge~issuedMicros)
  end
  if tooFast then out["error"] = "answered faster than the sequence can be watched"
  else out["error"] = "wrong sequence"
  out["attemptsLeft"] = max(0, challenge~attemptsLeft)
  log~warn(self, "humanAnswer", "account" challenge~account "challenge" challengeId "FAIL" out["error"] "in" elapsedMillis "ms; press gaps" timing)
  return out

/* ------------------------------- LLM lane ------------------------------- */

::method llmRequest
  expose config log entropy families tasks desk orderFamily strokeFamily
  use strict arg account, model, familyId = ""
  out = .directory~new
  account = self~cleanAccount(account)
  if account = "" then do
    out["ok"] = .CaptchaJson~flag(.false)
    out["error"] = "account must be 1-64 chars of A-Z a-z 0-9 _ . @ -"
    return out
  end
  problem = self~accountProblem(account)
  if problem \= "" then do
    out["ok"] = .CaptchaJson~flag(.false)
    out["error"] = problem
    return out
  end
  model = model~strip
  if model~length > 80 then model = model~left(80)
  if model = "" then model = "undeclared"
  /* Only problems that need solving (Tom Dyer, 14 Dec 2026): work orders
   * and stroke material. The generated maths families (crc16, basen, rle)
   * are kept, not deleted, but offered only when syntheticFamilies is set
   * (the qualification suite uses them to exercise the jail). */
  self~ingestInbox
  family = .nil
  select
    when familyId = "strokes" then family = strokeFamily
    when familyId = "order" then family = orderFamily
    when familyId \= "" then do
      if config~syntheticFamilies then do f over families
        if f~familyId = familyId then family = f
      end
      if family == .nil then do
        out["ok"] = .CaptchaJson~flag(.false)
        out["error"] = "family" familyId "is not offered; real work only: order or strokes"
        out["work"] = self~openWork(account)
        return out
      end
    end
    otherwise do
      /* real work only, in proportion to what is open for this account */
      orders = desk~openCount(account)
      crops = self~material~openCount(account)
      if orders + crops > 0 then do
        if entropy~below(orders + crops) <= orders then family = orderFamily
        else family = strokeFamily
      end
      else if config~syntheticFamilies then family = families[entropy~below(families~items)]
      else do
        out["ok"] = .CaptchaJson~flag(.false)
        out["error"] = "no open work right now: no work orders and no stroke material for this account; the human lane is open"
        out["work"] = self~openWork(account)
        return out
      end
    end
  end
  task = .CaptchaLlmTask~new
  task~taskId = entropy~hex(12)
  task~account = account
  task~model = model
  task~familyId = family~familyId
  task~seed = entropy~hex(32)
  tag = entropy~hex(3)~upper
  stream = .CaptchaKeyStream~new(task~seed, "llm-task|" || task~taskId)
  if family~generate(stream, tag, task) == .nil then do
    out["ok"] = .CaptchaJson~flag(.false)
    if family == strokeFamily then out["error"] = "no stroke material available"
    else out["error"] = "no open work orders"
    return out
  end
  task~expiresAt = .CaptchaClock~seconds + config~taskTtl
  task~attemptsLeft = config~taskAttempts
  tasks[task~taskId] = task
  self~bump("llmIssued")
  log~info(self, "llmRequest", "account" account "model" model "task" task~taskId "family" task~familyId "hidden vectors" task~vectors~items)
  nl = "0a"x
  if task~kind = "strokes" then do
    out["ok"] = .CaptchaJson~flag(.true)
    out["task"] = task~taskId
    out["family"] = task~familyId
    out["spec"] = task~spec
    out["rules"] = "Submit: POST the plain-text stroke reply as the request body to /captcha/llm/submit?task=" || task~taskId || " . Attempts:" config~taskAttempts || ". Expires in" config~taskTtl "s."
    out["crops"] = task~strokeCrops~items
    out["expiresInSeconds"] = config~taskTtl
    return out
  end
  rules = "Rules: submit ooRexx 5.3 source containing only the ::routine directives asked for (helper" || nl
  rules ||= "routines are allowed). No I/O, no ADDRESS, no INTERPRET, no ::REQUIRES, no Sys* functions," || nl
  rules ||= "no external libraries, no CATCH/FINALLY. Code runs in a jail with no network, 10 s CPU" || nl
  rules ||= "and 512 MB. Every hidden test vector must match. Attempts:" config~taskAttempts || ". Expires in" config~taskTtl "s." || nl
  rules ||= "Submit: POST the raw source as the request body to /captcha/llm/submit?task=" || task~taskId || nl
  out["ok"] = .CaptchaJson~flag(.true)
  out["task"] = task~taskId
  out["family"] = task~familyId
  out["routines"] = task~routines
  out["spec"] = task~spec
  out["rules"] = rules
  out["attempts"] = config~taskAttempts
  out["expiresInSeconds"] = config~taskTtl
  return out

::method llmSubmit unguarded
  expose log judge tasks tokens desk
  use strict arg taskId, source
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  guard on
  task = tasks[taskId]
  refusal = ""
  if task == .nil then refusal = "unknown task"
  else do
    if task~solved then refusal = "task already solved"
    else if task~busy then refusal = "a submission for this task is already being judged"
    else if .CaptchaClock~seconds > task~expiresAt then refusal = "task expired"
    else if task~attemptsLeft <= 0 then refusal = "no attempts left"
  end
  if refusal \= "" then do
    out["error"] = refusal
    return out
  end
  task~busy = .true
  task~attemptsLeft = task~attemptsLeft - 1
  attempt = self~config~taskAttempts - task~attemptsLeft
  guard off
  log~info(self, "llmSubmit", "task" taskId "attempt" attempt "bytes" source~length "judging")
  if task~kind = "strokes" then report = self~judgeStrokes(task, source)
  else report = judge~judge(task, source, attempt)
  guard on
  task~busy = .false
  if report["infra"] == .true then do
    task~attemptsLeft = task~attemptsLeft + 1
    log~warn(self, "llmSubmit", "task" taskId "attempt refunded: server jail fault:" report["detail"])
  end
  out["passed"] = report["passed"]
  out["total"] = report["total"]
  out["detail"] = report["detail"]
  out["attemptsLeft"] = task~attemptsLeft
  if report["ok"] then do
    task~solved = .true
    self~tally("llm-" || task~kind, .true, task~issuedMicros)
    self~bump("llmPassed")
    if task~kind = "strokes" then do
      self~bump("strokesPassed")
      if report["agreed"] > 0 then do n = 1 to report["agreed"]
        self~bump("goldCrops")
      end
    end
    digest = .CaptchaHarvest~new(self~config~stateDir || "/harvest")~keep(task, source, report)
    self~bump("harvested")
    if task~orderId \= "" then do
      if desk~fulfil(task~orderId, task~model, source, digest, report["seconds"]) then self~bump("ordersFulfilled")
      out["order"] = task~orderId
    end
    out["ok"] = .CaptchaJson~flag(.true)
    out["token"] = tokens~issue("llm", task~account)
    out["harvestSha256"] = digest
    log~info(self, "llmSubmit", "task" taskId "PASS" report["passed"] || "/" || report["total"] "model" task~model "harvested sha256" digest~left(16))
  end
  else if report["infra"] \== .true then do
    if task~kind = "strokes" then self~bump("strokesFailed")
    self~tally("llm-" || task~kind, .false, task~issuedMicros)
    self~bump("llmFailed")
    log~warn(self, "llmSubmit", "task" taskId "FAIL" report["passed"] || "/" || report["total"] report["detail"])
  end
  return out

/* ------------------------- document data manager ------------------------- */

::method documents
  expose documents
  return documents

/* Background: finish a completed document, fetch and convert the next.
 * Unguarded perpetual loop (estate rule); errors are announced, not fatal. */
::method documentLoop unguarded
  expose documents config log stopping
  stopping = .false
  do while \stopping
    call SysSleep config~documentLoopSeconds
    if \stopping then outcome = self~documentStep
  end

/* Let the background loop end, so a failed or halted server process exits
 * instead of lingering on the loop's activity. */
::method stop unguarded
  expose stopping
  stopping = .true
  return .true

::method documentStep unguarded
  expose documents
  signal on syntax name documentStepFailed
  return documents~tick
documentStepFailed:
  say "CAPTCHA_DOCUMENT_STEP_FAILED rc=" || rc "sigl=" || sigl condition("C") condition("D")
  return "error"

/* ---------------------------- open real work ----------------------------- */

::method material
  expose material
  return material

/* What an account could be issued now. */
::method openWork
  expose desk material
  use strict arg account = ""
  out = .directory~new
  out["orders"] = desk~openCount(account)
  out["strokeCrops"] = material~openCount(account)
  return out

/* ---------------------------- stroke material ---------------------------- */

/* Operator drops NAME.pgm (+ NAME.boxes: "x,y,w,h;..." and optionally
 * NAME.note) into STATE/material/inbox; it is cut into crops once. */
::method ingestInbox
  expose config material log ingested
  inbox = config~stateDir || "/material/inbox"
  call SysMkDir config~stateDir || "/material"
  call SysMkDir inbox
  call SysFileTree inbox || "/*.pgm", "files.", "FO"
  do i = 1 to files.0
    file = files.i
    if ingested~hasIndex(file) then iterate
    ingested~put(file)
    base = file~left(file~length - 4)
    if \SysFileExists(base || ".boxes") then do
      log~warn(self, "ingestInbox", file "has no .boxes file; skipped")
      iterate
    end
    boxes = self~readAll(base || ".boxes")~strip
    note = ""
    if SysFileExists(base || ".note") then note = self~readAll(base || ".note")~strip
    raster = .CaptchaRaster~fromPgm(self~readAll(file))
    r = material~post("operator", "yes", raster, boxes~changeStr("0a"x, ";"), note)
    log~info(self, "ingestInbox", file "->" r["crops"]~items "crops")
  end
  return .true

::method readAll
  use strict arg file
  s = .stream~new(file)
  s~open("read")
  text = s~charin(1, s~chars)
  s~close
  return text

::method materialPost unguarded
  expose material tokens config
  use strict arg account, public, boxes, body, token = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  account = self~cleanAccount(account)
  if account = "" then do
    out["error"] = "account must be 1-64 chars of A-Z a-z 0-9 _ . @ -"
    return out
  end
  pass = tokens~check(token)
  if \pass["valid"] then do
    out["error"] = "posting material requires a captcha pass: add token=<your pass token> (" || pass["reason"] || ")"
    return out
  end
  if pass["account"] \= account then do
    out["error"] = "captcha pass token belongs to another account"
    return out
  end
  if config~orderPostSpendsToken then do
    pass = tokens~spend(token)
    if \pass["valid"] then do
      out["error"] = "captcha pass token not accepted: " || pass["reason"]
      return out
    end
  end
  signal on syntax name materialBad
  raster = .CaptchaRaster~fromPgm(body)
  out = material~post(account, public, raster, boxes)
  if out["ok"]~text \= "true" then if config~orderPostSpendsToken then tokens~refund(token)
  return out
materialBad:
  say "CAPTCHA_MATERIAL_REFUSED rc=" || rc "sigl=" || sigl condition("C") condition("D")
  if config~orderPostSpendsToken then tokens~refund(token)
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  out["error"] = "material refused: " || condition("O")~message
  return out

/* Crop image for the holder of a stroke task. */
::method taskCrop
  expose tasks
  use strict arg taskId, n
  task = tasks[taskId]
  if task == .nil then return ""
  if task~kind \= "strokes" then return ""
  if \n~datatype("W") then return ""
  if n < 1 | n > task~strokeCrops~items then return ""
  return task~strokeCrops[n]["raster"]~toGif

/* Geometry of every crop; gold text must match; agreed labels become gold.
 * Unguarded: runs while other requests are served. */
::method judgeStrokes unguarded
  expose strokeJudge material
  use strict arg task, source
  report = .directory~new
  report["ok"] = .false
  report["passed"] = 0
  report["total"] = task~strokeCrops~items
  report["sandbox"] = "none (no code executed)"
  report["seconds"] = 0
  report["agreed"] = 0
  parsed = .CaptchaStrokeSubmission~parse(source)
  if parsed["error"] \= "" then do
    report["detail"] = "format: " || parsed["error"]
    return report
  end
  details = .array~new
  results = .array~new
  do n = 1 to task~strokeCrops~items
    item = task~strokeCrops[n]
    crop = parsed["crops"][n]
    if crop == .nil then do
      details~append("crop" n || ": missing")
      results~append(.nil)
      iterate
    end
    r = strokeJudge~judgeCrop(item["raster"], crop)
    if r["ok"] then if item["gold"] \== "" then if crop["text"]~space \== item["gold"] then do
      r["ok"] = .false
      r["detail"] = "text does not match the agreed text of this crop"
    end
    if r["ok"] then report["passed"] = report["passed"] + 1
    details~append("crop" n || ":" r["detail"] "(recall" r["recall"] "precision" r["precision"] "worst glyph" r["worstGlyph"] || ")")
    results~append(r)
  end
  report["detail"] = details~makeString("L", "; ")
  if report["passed"] = task~strokeCrops~items then do
    report["ok"] = .true
    do n = 1 to task~strokeCrops~items
      item = task~strokeCrops[n]
      if material~needsWork(item) then if material~label(item["id"], task~account, task~model, parsed["crops"][n]) then report["agreed"] = report["agreed"] + 1
    end
  end
  return report

/* ------------------------------ work orders ----------------------------- */

/* Only an account that has passed the captcha may post (Tom Dyer, standing
 * rule, 14 Dec 2026). The pass token must belong to the posting account and
 * is spent by the post unless orderPostSpendsToken is .false. */
::method orderPost unguarded
  expose desk tokens config
  use strict arg account, kind, routines, public, body, token = ""
  out = .directory~new
  out["ok"] = .CaptchaJson~flag(.false)
  account = self~cleanAccount(account)
  if account = "" then do
    out["error"] = "account must be 1-64 chars of A-Z a-z 0-9 _ . @ -"
    return out
  end
  if token = "" then do
    out["error"] = "posting a work order requires a captcha pass: add token=<your pass token>"
    return out
  end
  pass = tokens~check(token)
  if \pass["valid"] then do
    out["error"] = "captcha pass token not accepted: " || pass["reason"]
    return out
  end
  if pass["account"] \= account then do
    out["error"] = "captcha pass token belongs to another account"
    return out
  end
  spends = config~orderPostSpendsToken
  if spends then do
    pass = tokens~spend(token)
    if \pass["valid"] then do
      out["error"] = "captcha pass token not accepted: " || pass["reason"]
      return out
    end
  end
  out = desk~post(account, kind, routines, public, body)
  if out["ok"]~text = "true" then do
    self~bump("ordersPosted")
    if spends then out["tokenSpent"] = .CaptchaJson~flag(.true)
  end
  else if spends then tokens~refund(token)
  return out

::method orderResult
  expose desk
  use strict arg orderId, account
  return desk~result(orderId, account)

::method orderAnswer
  expose desk
  use strict arg orderId, model, text
  return desk~answer(orderId, model~strip~left(min(80, model~strip~length)), text)

::method ordersOpen
  expose desk
  out = .directory~new
  out["orders"] = desk~listOpen
  return out

/* Operator/test access to an issued task (parameters and hidden vectors). */
::method task
  expose tasks
  use strict arg taskId
  return tasks[taskId]

::method verifyToken
  expose tokens
  use strict arg token
  r = tokens~check(token)
  out = .directory~new
  out["valid"] = .CaptchaJson~flag(r["valid"])
  out["reason"] = r["reason"]
  if r["valid"] then do
    out["lane"] = r["lane"]
    out["account"] = r["account"]
    out["expires"] = r["expires"]
  end
  return out


/* ------------------------------------------------------------------ */
/* One go at a time per caller (Claude (Sonnet 5.5), 14 Dec 2026: "Every
 * failed go costs nothing, so trial and error is viable"). A caller is the
 * peer address the HTTPS server saw. A human challenge that fails, or is
 * left unfinished when the caller asks for the next one, costs a wait of
 * baseSeconds, doubling with each further failure up to maxSeconds, after
 * freeFailures free ones (dev14: 1, for people learning a game); a pass
 * clears it, and an hour without a failure forgets it. Callers behind one
 * address (an office NAT) share the wait: baseSeconds 0 turns this off.
 * Callers with no address (operator tools, tests) are not gated. */
::class CaptchaPeerGate public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method init
  expose baseSeconds maxSeconds peers freeFailures
  use strict arg baseSeconds = 10, maxSeconds = 300, freeFailures = 1
  peers = .directory~new

/* Seconds this caller must still wait (0: go ahead). */
::method admit
  expose baseSeconds maxSeconds peers
  use strict arg peer
  if peer = "" | baseSeconds <= 0 then return 0
  now = .CaptchaClock~seconds
  do key over peers~allIndexes
    if now - peers[key]["lastFail"] > 3600 then if peers[key]["open"] = "" then peers~remove(key)
  end
  p = peers[peer]
  if p == .nil then return 0
  if p["open"] \= "" then do
    p["open"] = ""
    self~fail(p, now)
  end
  return max(0, p["until"] - now)

/* pol: the challenge's CaptchaPolicy (its wait.* settings apply to this
 * caller's next failure), or .nil for the gate's own. */
::method opened
  expose peers
  use strict arg peer, challengeId, pol = .nil
  if peer = "" then return
  p = peers[peer]
  if p == .nil then do
    p = .directory~new
    p["fails"] = 0
    p["until"] = 0
    p["lastFail"] = 0
    peers[peer] = p
  end
  p["open"] = challengeId
  if pol \== .nil then do
    p["free"] = pol~get("wait.free")
    p["base"] = pol~get("wait.seconds")
    p["max"] = pol~get("wait.maxSeconds")
  end

::method closed
  expose peers
  use strict arg peer, challengeId, passed
  if peer = "" then return
  p = peers[peer]
  if p == .nil then return
  if p["open"] \== challengeId then return
  p["open"] = ""
  if passed then do
    p["fails"] = 0
    p["until"] = 0
  end
  else self~fail(p, .CaptchaClock~seconds)

::method fail
  expose baseSeconds maxSeconds freeFailures
  use strict arg p, now
  if now - p["lastFail"] > 3600 then p["fails"] = 0
  p["fails"] += 1
  p["lastFail"] = now
  /* the first failure in an hour is free: people fail their first go while
   * they learn the game (Daria, the first human tester: "And now doesn't let
   * me at all") */
  free = freeFailures
  base = baseSeconds
  most = maxSeconds
  if p~hasIndex("free") then do
    free = p["free"]
    base = p["base"]
    most = p["max"]
  end
  if p["fails"] <= free then p["until"] = now
  else p["until"] = now + min(most, base * 2 ** (p["fails"] - 1 - free))

::method status
  expose peers
  return peers~items
