/* CaptchaCore.cls -- ooRexx dual-lane CAPTCHA, core classes.
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 * Human lane: an account owns a batch of precomputed button sequences
 * (default 10). Each challenge consumes one. When the batch is used up the
 * next batch is precomputed, subject to a refill cooldown, so a machine that
 * burns sequences is pushed to the LLM lane instead of being blocked.
 *
 * Crypto goes through oorexx_crypto (HMAC-SHA-512 for sequence derivation,
 * SipHash-2-4-128 key ring for pass tokens). Install the Foreign Runtime
 * switch (CryptoForeignRuntimeInstaller~install) in the host process so both
 * run in OpenSSL; the native ooRexx path is fallover only.
 *
 * Progress and decisions are logged through oorexx_logging (LogService).
 */

/* Clock values are 11-17 digits; default NUMERIC DIGITS 9 would round them. */
::options digits 20
::requires "crypto.cls"
::requires "LoggingCore.cls"

/* ------------------------------------------------------------------ */
::class CaptchaLineTarget public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute name get
::attribute echo

::method init
  expose name fileName echo lines
  use strict arg name, fileName, echo = .true
  lines = 0

::method accept public unguarded
  expose fileName echo lines
  use strict arg event
  guard on
  stamp = .DateTime~new~isoDate
  line = stamp event~levelName~left(5) event~receiverClass || "~" || event~methodName~lower ":" event~payload~string
  if fileName \= "" then do
    call lineout fileName, line
    call lineout fileName
  end
  if echo then say line
  lines += 1
  return .true

::method count
  expose lines
  return lines


/* ------------------------------------------------------------------ */
/* Thin facade over LogService: one rule per class/method pair that logs. */
::class CaptchaLog public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute service get
::attribute target get

::method init
  expose service target
  use strict arg logFile, echo = .true
  service = .LogService~new("captcha")
  target = .CaptchaLineTarget~new("captcha-line", logFile, echo)
  service~addTarget(target)

::method watch
  expose service
  use strict arg className, methodNames
  do methodName over methodNames
    ruleId = "captcha-" || className~lower || "-" || methodName~lower
    rule = .LogRule~new(ruleId, "captcha", className, methodName, .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("captcha-line"), .array~of(.Log~BODY))
    service~addRule(rule)
  end
  return self

::method info unguarded
  expose service
  use strict arg receiver, methodName, text
  service~loggerFor(receiver, methodName)~log(.Log~INFO, text)
  return .true

::method warn unguarded
  expose service
  use strict arg receiver, methodName, text
  service~loggerFor(receiver, methodName)~log(.Log~WARN, text)
  return .true


/* ------------------------------------------------------------------ */
/* Operating-system entropy. Read once per request, never seeded by us. */
::class CaptchaEntropy public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"

::method init
  expose source
  use strict arg path = "/dev/urandom"
  source = .stream~new(path)
  /* ooRexx 5.3.0 (GitHub head, 14 Dec 2026) answers ERROR:2 from an explicit
   * open("read") of /dev/urandom although reads then succeed, so the source
   * is proved by reading from it rather than by the open result. */
  if source~charin(, 16)~length \= 16 then raise syntax 88.900 array("entropy source not readable: " || path)

::method bytes
  expose source
  use strict arg count
  data = source~charin(, count)
  if data~length \= count then raise syntax 88.900 array("short entropy read")
  return data

::method hex
  use strict arg count
  return self~bytes(count)~c2x~lower

/* Uniform integer in 1..limit without modulo bias (limit <= 65535). */
::method below
  use strict arg limit
  ceiling = (65536 % limit) * limit
  do forever
    value = self~bytes(2)~c2d
    if value < ceiling then return (value // limit) + 1
  end

/* Fisher-Yates shuffle of a copy of an Array. */
::method shuffle
  use strict arg items
  copy = items~copy
  do i = copy~items to 2 by -1
    j = self~below(i)
    swap = copy[i]
    copy[i] = copy[j]
    copy[j] = swap
  end
  return copy

::method close
  expose source
  source~close
  return .true


/* ------------------------------------------------------------------ */
/* Deterministic byte stream from HMAC-SHA-512(key, label|counter).
 * Used to expand a short secret into sequences and test parameters. */
::class CaptchaKeyStream public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"

::method init
  expose keyHex label counter buffer
  use strict arg keyHex, label
  counter = 0
  buffer = ""

::method bytes
  expose keyHex label counter buffer
  use strict arg count
  do while buffer~length < count
    counter += 1
    buffer ||= x2c(.HMACSHA512~digest(keyHex, label || "|" || counter))
  end
  data = buffer~left(count)
  buffer = buffer~substr(count + 1)
  return data

::method below
  use strict arg limit
  ceiling = (65536 % limit) * limit
  do forever
    value = self~bytes(2)~c2d
    if value < ceiling then return (value // limit) + 1
  end


/* ------------------------------------------------------------------ */
/* One account's sequence batch. Persisted as batch number, salt and the
 * next unused index only; the sequences themselves are re-derived from the
 * master key so no answer is ever written to disk. */
::class CaptchaAccountPool public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute account get
::attribute batch get
::attribute nextIndex get
::attribute batchSalt get
::attribute refilledAt get
::attribute sequences get

::method init
  expose account batch nextIndex batchSalt refilledAt sequences
  use strict arg account, batch = 0, nextIndex = 1, batchSalt = "", refilledAt = 0
  sequences = .array~new

::method remaining
  expose sequences nextIndex
  return sequences~items - nextIndex + 1

::method adopt
  expose batch nextIndex batchSalt refilledAt sequences
  use strict arg newBatch, newSalt, newSequences, newIndex, newRefilledAt
  batch = newBatch
  batchSalt = newSalt
  sequences = newSequences
  nextIndex = newIndex
  refilledAt = newRefilledAt
  return self

::method take
  expose sequences nextIndex
  if nextIndex > sequences~items then return .nil
  sequence = sequences[nextIndex]
  nextIndex += 1
  return sequence


/* ------------------------------------------------------------------ */
::class CaptchaSequencePool public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute buttonCount get
::attribute sequenceLength get
::attribute batchSize get
::attribute refillCooldown get

::method init
  expose stateDir masterKey entropy log pools buttonCount sequenceLength batchSize refillCooldown precomputed
  use strict arg stateDir, masterKey, entropy, log, buttonCount = 4, sequenceLength = 5, batchSize = 10, refillCooldown = 600
  pools = .directory~new
  precomputed = 0
  call SysMkDir stateDir || "/accounts"

::method precomputedCount
  expose precomputed
  return precomputed

::method poolFile
  expose stateDir
  use strict arg account
  return stateDir || "/accounts/" || account~c2x~lower || ".pool"

/* Derive one batch: batchSize sequences of sequenceLength presses over
 * buttonCount buttons. No sequence is a single button repeated. */
::method derive
  expose masterKey buttonCount sequenceLength batchSize precomputed
  use strict arg account, batch, salt
  stream = .CaptchaKeyStream~new(masterKey, "human-seq|" || account || "|" || batch || "|" || salt)
  sequences = .array~new
  do i = 1 to batchSize
    do forever
      presses = .array~new
      distinct = .set~new
      do p = 1 to sequenceLength
        b = stream~below(buttonCount)
        presses~append(b)
        distinct~put(b)
      end
      if distinct~items > 1 then leave
    end
    sequences~append(presses)
  end
  precomputed += batchSize
  return sequences

::method load
  expose pools
  use strict arg account
  if pools~hasIndex(account) then return pools[account]
  pool = .CaptchaAccountPool~new(account)
  file = self~poolFile(account)
  if SysFileExists(file) then do
    parse value linein(file) with batch salt nextIndex refilledAt
    call lineout file
    if batch~datatype("W") then pool~adopt(batch, salt, self~derive(account, batch, salt), nextIndex, refilledAt)
  end
  pools[account] = pool
  return pool

::method save
  use strict arg pool
  file = self~poolFile(pool~account)
  call SysFileDelete file
  call lineout file, pool~batch pool~batchSalt pool~nextIndex pool~refilledAt
  call lineout file
  return .true

/* Returns an Array of button numbers, or .nil when the account is in its
 * refill cooldown (human lane exhausted; LLM lane remains open). */
::method next
  expose entropy log refillCooldown batchSize
  use strict arg account
  pool = self~load(account)
  if pool~remaining <= 0 then do
    now = .CaptchaClock~seconds
    if pool~batch > 0 then if now - pool~refilledAt < refillCooldown then do
      log~warn(self, "next", "account" account "batch" pool~batch "used up; cooldown" (refillCooldown - (now - pool~refilledAt)) "s")
      return .nil
    end
    newBatch = pool~batch + 1
    salt = entropy~hex(16)
    pool~adopt(newBatch, salt, self~derive(account, newBatch, salt), 1, now)
    log~info(self, "next", "account" account "precomputed batch" newBatch "of" batchSize "sequences")
  end
  sequence = pool~take
  self~save(pool)
  return sequence

::method cooldownLeft
  expose refillCooldown
  use strict arg account
  pool = self~load(account)
  if pool~remaining > 0 then return 0
  return max(0, refillCooldown - (.CaptchaClock~seconds - pool~refilledAt))


/* ------------------------------------------------------------------ */
::class CaptchaClock public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"

::method seconds class
  return .DateTime~new~utcDate % 1000000

::method micros class
  return .DateTime~new~utcDate


/* ------------------------------------------------------------------ */
/* Pass tokens: lane|account|expiry|nonce signed with a SipHash-2-4-128
 * key ring (rotatable keyIds). Format: <payloadHex>.<keyId>.<tag> */
::class CaptchaTokenAuthority public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute ttl get

::method init
  expose ring entropy ttl spent
  use strict arg entropy, ttl = 1800, keyId = "k1", keyHex = ""
  if keyHex = "" then keyHex = entropy~hex(16)
  ring = .CryptoMacKeyRing~new
  ring~addSipHash128Key(keyId, keyHex)
  spent = .directory~new

/* Spend a token once (e.g. to post a work order). Returns the check
 * Directory; valid is false if the token was bad, expired or already spent.
 * Spent nonces are kept until their token would have expired. */
::method spend
  expose spent
  use strict arg token
  r = self~check(token)
  if \r["valid"] then return r
  now = .CaptchaClock~seconds
  do key over spent~allIndexes
    if spent[key] < now then spent~remove(key)
  end
  spent[token] = r["expires"]
  return r

::method refund
  expose spent
  use strict arg token
  spent~remove(token)
  return .true

::method issue
  expose ring entropy ttl
  use strict arg lane, account
  payload = lane || "|" || account || "|" || (.CaptchaClock~seconds + ttl) || "|" || entropy~hex(8)
  proof = ring~sign(payload)
  return payload~c2x~lower || "." || proof~keyId || "." || proof~tag

/* Returns a Directory: valid, reason, lane, account, expires. */
::method check
  expose ring spent
  use strict arg token
  out = .directory~new
  out["valid"] = .false
  parse var token payloadHex "." keyId "." tag
  if payloadHex = "" | keyId = "" | tag = "" then do
    out["reason"] = "malformed"
    return out
  end
  if \payloadHex~datatype("X") then do
    out["reason"] = "malformed"
    return out
  end
  payload = x2c(payloadHex)
  proof = .CryptoMacProof~new("SIPHASH-2-4-128", keyId, tag)
  if \ring~verify(payload, proof) then do
    out["reason"] = "bad signature"
    return out
  end
  parse var payload lane "|" account "|" expires "|" .
  out["lane"] = lane
  out["account"] = account
  out["expires"] = expires
  if .CaptchaClock~seconds > expires then do
    out["reason"] = "expired"
    return out
  end
  if spent~hasIndex(token) then do
    out["reason"] = "spent"
    return out
  end
  out["valid"] = .true
  out["reason"] = "ok"
  return out


/* ------------------------------------------------------------------ */
/* One issued human challenge. Button ids are per-challenge opaque tokens and
 * screen positions are shuffled, so a sequence cannot be answered from a
 * previous page. The answer is held only in memory. */
::class CaptchaHumanChallenge public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute challengeId get
::attribute account get
::attribute buttons get
::attribute answer get
::attribute issuedMicros get
::attribute expiresAt get
::attribute attemptsLeft
::attribute flashMillis get
::attribute gapMillis get
::attribute image
::attribute game
::attribute kind
::attribute run
::attribute startMicros
::attribute peer
::attribute policy
::attribute chunks

::method init
  expose challengeId account buttons answer issuedMicros expiresAt attemptsLeft flashMillis gapMillis
  use strict arg challengeId, account, buttons, answer, ttl, attempts, flashMillis, gapMillis
  issuedMicros = .CaptchaClock~micros
  expiresAt = .CaptchaClock~seconds + ttl
  attemptsLeft = attempts
  self~game = .nil
  self~peer = ""
  self~policy = .nil
  self~chunks = .nil
  self~kind = "simon"
  self~run = .nil
  self~startMicros = 0

/* Time a person needs to watch the sequence (600 ms lead-in included)
 * and start pressing. */
::method minimumMillis
  expose answer flashMillis gapMillis
  return 600 + answer~items * (flashMillis + gapMillis) + 400


/* ------------------------------------------------------------------ */
::class CaptchaJson public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"

::method str class
  use strict arg value
  value = value~string
  out = '"'
  do i = 1 to value~length
    c = value~substr(i, 1)
    code = c~c2d
    select
      when c == '"' then out ||= '\"'
      when c == '\' then out ||= '\\'
      when code = 10 then out ||= '\n'
      when code = 13 then out ||= '\r'
      when code = 9 then out ||= '\t'
      when code < 32 then out ||= '\u00' || c~c2x
      otherwise out ||= c
    end
  end
  return out || '"'

/* Booleans must be wrapped: in ooRexx .true is the string "1". */
::method flag class
  use strict arg value
  if value then return .CaptchaJsonLiteral~new("true")
  return .CaptchaJsonLiteral~new("false")

/* Directory/Array/String to JSON. Numbers stay numbers. */
::method encode class
  use strict arg value
  if value~isA(.Directory) then do
    parts = .array~new
    do key over value~allIndexes~sortWith(.CaseLessComparator~new)
      parts~append(self~str(key) || ":" || self~encode(value[key]))
    end
    return "{" || parts~makeString("L", ",") || "}"
  end
  if value~isA(.Array) then do
    parts = .array~new
    do item over value
      parts~append(self~encode(item))
    end
    return "[" || parts~makeString("L", ",") || "]"
  end
  if value~isA(.CaptchaJsonLiteral) then return value~text
  if value~isA(.String) then if value~datatype("W") then if value~length < 16 then return value
  return self~str(value)


::class CaptchaJsonLiteral public
::constant module_version "0.1-dev17"
::constant module_lastChanged "2026-12-14"
::attribute text get
::method init
  expose text
  use strict arg text
