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
::requires "rxunixsys" LIBRARY

::class CaptchaConfig public
::constant module_version "0.1-dev4"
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

::method init
  expose stateDir rexxPrefix bwrap buttonCount sequenceLength batchSize refillCooldown challengeTtl challengeAttempts flashMillis gapMillis tokenTtl taskTtl taskAttempts echoLog orderPostSpendsToken requireRegisteredSite
  stateDir = "./captcha-state"
  rexxPrefix = self~findRexxPrefix
  bwrap = "/usr/bin/bwrap"
  buttonCount = 4
  sequenceLength = 5
  batchSize = 10
  refillCooldown = 600
  challengeTtl = 120
  challengeAttempts = 2
  flashMillis = 450
  gapMillis = 200
  tokenTtl = 1800
  taskTtl = 1800
  taskAttempts = 3
  echoLog = .true
  orderPostSpendsToken = .true
  requireRegisteredSite = .false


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
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-14"
::attribute log get
::attribute pool get
::attribute tokens get
::attribute judge get
::attribute families get
::attribute config get

::method init
  expose config log entropy pool tokens judge harvest families challenges tasks counters desk orderFamily siteBook siteBookStamp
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
  challenges = .directory~new
  tasks = .directory~new
  counters = .directory~new
  do key over .array~of("humanIssued", "humanPassed", "humanFailed", "humanExhausted", "llmIssued", "llmPassed", "llmFailed", "harvested", "ordersPosted", "ordersFulfilled", "siteVerified", "siteRefused")
    counters[key] = 0
  end
  provider = "native ooRexx"
  if .CryptoLibraryBuild~referenceSwitch \== .nil then provider = "Foreign Runtime switch installed"
  selfTestText = "pass"
  if jailProblem \= "" then selfTestText = "FAIL"
  log~info(self, "init", "sites registered:" siteBook~sites~items "requireRegisteredSite:" config~requireRegisteredSite)
  log~info(self, "init", "state" config~stateDir "crypto:" provider "jail:" sandbox~name "self-test:" selfTestText "families:" families~items)

::method loadMasterKey private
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

::method bump private
  expose counters
  use strict arg key
  counters[key] = counters[key] + 1
  return counters[key]

::method cleanAccount private
  use strict arg account
  account = account~strip
  if account = "" then return ""
  if account~length > 64 then return ""
  if account~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.@-") > 0 then return ""
  return account

/* -------------------------------- sites --------------------------------- */

::method bookStamp private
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

::method humanChallenge
  expose config log entropy pool challenges
  use strict arg account, origin = ""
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
    ids[b] = entropy~hex(6)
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
  challenges[challengeId] = challenge
  self~bump("humanIssued")
  log~info(self, "humanChallenge", "account" account "challenge" challengeId "buttons" config~buttonCount "presses" answer~items "gif bytes" gif~length)
  out["ok"] = .CaptchaJson~flag(.true)
  out["challenge"] = challengeId
  out["buttons"] = buttons
  out["presses"] = answer~items
  out["image"] = "/captcha/human/flash.gif?challenge=" || challengeId
  out["imageMillis"] = 600 + answer~items * (config~flashMillis + config~gapMillis)
  out["expiresInSeconds"] = config~challengeTtl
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
  expose log challenges tokens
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
    out["error"] = "challenge expired"
    return out
  end
  presses = pressesText~strip~makeArray(",")
  match = presses~items = challenge~answer~items
  if match then do i = 1 to presses~items
    if presses[i]~strip \== challenge~answer[i] then match = .false
  end
  tooFast = elapsedMillis < challenge~minimumMillis
  if match then if \tooFast then do
    challenges~remove(challengeId)
    self~bump("humanPassed")
    token = tokens~issue("human", challenge~account)
    log~info(self, "humanAnswer", "account" challenge~account "challenge" challengeId "PASS in" elapsedMillis "ms")
    out["ok"] = .CaptchaJson~flag(.true)
    out["token"] = token
    return out
  end
  self~bump("humanFailed")
  challenge~attemptsLeft = challenge~attemptsLeft - 1
  if challenge~attemptsLeft <= 0 then challenges~remove(challengeId)
  if tooFast then out["error"] = "answered faster than the sequence can be watched"
  else out["error"] = "wrong sequence"
  out["attemptsLeft"] = max(0, challenge~attemptsLeft)
  log~warn(self, "humanAnswer", "account" challenge~account "challenge" challengeId "FAIL" out["error"] "in" elapsedMillis "ms")
  return out

/* ------------------------------- LLM lane ------------------------------- */

::method llmRequest
  expose config log entropy families tasks desk orderFamily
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
  family = .nil
  if familyId = "order" then family = orderFamily
  else if familyId \= "" then do f over families
    if f~familyId = familyId then family = f
  end
  /* open work orders take half the unspecified traffic */
  if family == .nil then if desk~openCount(account) > 0 then if entropy~below(2) = 2 then family = orderFamily
  if family == .nil then family = families[entropy~below(families~items)]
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
    out["error"] = "no open work orders"
    return out
  end
  task~expiresAt = .CaptchaClock~seconds + config~taskTtl
  task~attemptsLeft = config~taskAttempts
  tasks[task~taskId] = task
  self~bump("llmIssued")
  log~info(self, "llmRequest", "account" account "model" model "task" task~taskId "family" task~familyId "hidden vectors" task~vectors~items)
  nl = "0a"x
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
  report = judge~judge(task, source, attempt)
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
    self~bump("llmPassed")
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
    self~bump("llmFailed")
    log~warn(self, "llmSubmit", "task" taskId "FAIL" report["passed"] || "/" || report["total"] report["detail"])
  end
  return out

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
