/* P42hSupport.cls -- plan42 harvest: shared support classes
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * P42hStreamTarget  oorexx_logging v0.7 target: renders each LogEvent as one
 *                   progress line on stdout and in the run log file
 * P42hLogging       owns the LogService, the target and the rules
 * P42hHasher        SHA-256 through the estate crypto package; the Foreign
 *                   Runtime provider is installed when present, the native
 *                   ooRexx path is the fallover and is announced as such
 * P42hJson          canonical JSON (sorted keys, no whitespace): identity,
 *                   hashing and JSONL records all use the same bytes
 * P42hShell         runs one command and returns rc, stdout and stderr
 *
 * Rules kept: expose first; no labels inside DO; nested IF instead of
 * short-circuit; all arguments of a call on one line; no CATCH/FINALLY
 * (Tom's interpreter is 5.3.0 r13196).
 */

::class P42hStreamTarget public
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::attribute count get

::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-18"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose name scope scopeObject enabled count logStream echo
  use strict arg name = "p42h-stream", logPath = "", echo = .true
  scopeObject = .Log~normalizeScope(.Log~INTERNAL)
  scope = scopeObject~disclosure
  enabled = .true
  count = 0
  logStream = .nil
  if logPath \= "" then do
    logStream = .Stream~new(logPath)
    logStream~open("WRITE APPEND")
  end

::method accept public
  expose enabled count logStream echo
  use strict arg event
  if \enabled then return .false
  payload = event~payload
  text = ""
  if payload \== .nil then text = payload~string
  line = event~occurredAt "["event~levelName"]" event~methodName":" text
  if echo then say line
  if logStream \== .nil then logStream~lineout(line)
  count = count + 1
  return .true

::method close public
  expose logStream
  if logStream \== .nil then logStream~close
  return .true

::method enable public
  expose enabled
  enabled = .true
  return self

::method disable public
  expose enabled
  enabled = .false
  return self


/* One LogService per run.  watch() adds a BODY-point rule for one class and
 * method; for() hands that method its logger.  Progress calls look like
 *   log = .p42h.logging~for(self, "HARVEST")
 *   log~log(.Log~INFO, "target" id "files" n)
 */
::class P42hLogging public
::attribute service get
::attribute target get

::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-18"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose service target ruleCount watched
  use strict arg serviceId = "plan42-harvest", logPath = "", echo = .true
  service = .LogService~new(serviceId)
  target = .P42hStreamTarget~new("p42h-stream", logPath, echo)
  service~addTarget(target)
  ruleCount = 0
  watched = .table~new

::method watch public
  expose service ruleCount watched
  use strict arg className, methodName, minimumLevel = 30
  key = className~translate || "." || methodName~translate
  if watched~hasIndex(key) then return .false
  ruleCount = ruleCount + 1
  ruleId = "p42h-" || ruleCount
  rule = .LogRule~new(ruleId, "plan42-harvest", className, methodName, .Log~INTERNAL, .Log~INTERNAL, minimumLevel, .nil, .array~of("p42h-stream"), .array~of(.Log~BODY))
  service~addRule(rule)
  watched[key] = ruleId
  return .true

::method for public
  expose service
  use strict arg receiver, methodName, arguments = .nil
  return service~loggerFor(receiver, methodName, arguments)

::method close public
  expose target
  return target~close


/* SHA-256 through the estate crypto package.  install() asks for the Foreign
 * Runtime provider; if its package cannot be loaded here the native ooRexx
 * implementation answers (identical results, far slower) and providerNote
 * says so, so a run report never hides which path produced its hashes. */
::class P42hHasher public
::attribute providerNote get

::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-18"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose providerNote
  providerNote = "crypto native ooRexx (Foreign Runtime not installed)"
  self~tryForeignRuntime

::method tryForeignRuntime private
  expose providerNote
  signal on syntax name noForeign
  pkg = .context~package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer = pkg~findClass("CryptoForeignRuntimeInstaller")
  if installer == .nil then return
  ok = installer~install
  if ok \== .false then providerNote = "crypto Foreign Runtime (OpenSSL libcrypto)"
  return
noForeign:
  why = condition("D")~string~strip
  if why = "" then why = condition("C") "rc=" || rc
  providerNote = "crypto native ooRexx (Foreign Runtime not available:" why~left(60)")"
  return

::method sha256 public
  use strict arg text
  return .SHA256~new(text~string)~digest

::method short public
  use strict arg text, size = 16
  return self~sha256(text)~left(size)


::class P42hJson public

::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-23"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* Force a value to encode as a JSON string even if it looks numeric. */
::method str class
  use strict arg value
  return .JsonString~new(value~string)

::method bool class
  use strict arg value
  if value then return .Json~true
  return .Json~false

::method parse class
  use strict arg text
  return .Json~new~fromJSON(self~utf8Escapes(text))

/* dev5: ooRexx's json.cls reads \uXXXX below 0100 as one Latin-1 byte (not
 * UTF-8) and keeps \uXXXX from 0100 up as the six characters \uXXXX, which
 * encode back as \\uXXXX: a different string.  The front ends write JSON
 * with ASCII escapes, so every non-ASCII character of a harvested string
 * was changed.  Here every \uXXXX from 0080 up (and a surrogate pair) is
 * replaced by its UTF-8 bytes before json.cls reads the text; json.cls
 * passes UTF-8 bytes through.  A lone surrogate becomes U+FFFD, counted in
 * .P42hJson~replacedSurrogates.  Escapes below 0080 are left to json.cls. */
::attribute replacedSurrogates class

::method utf8Escapes class
  expose replacedSurrogates
  use strict arg text
  if symbol("replacedSurrogates") \== "VAR" then replacedSurrogates = 0
  if text~pos("\u") = 0 then return text
  out = .MutableBuffer~new
  at = 1
  do forever
    b = text~pos("\", at)
    if b = 0 then leave
    out~append(text~substr(at, b - at))
    nextChar = text~substr(b + 1, 1)
    if nextChar \== "u" then do
      out~append(text~substr(b, 2))             /* \" \\ \n ... as they are */
      at = b + 2
      iterate
    end
    hex = text~substr(b + 2, 4)
    if \datatype(hex, "X") | hex~length < 4 then do
      out~append(text~substr(b, 2))
      at = b + 2
      iterate
    end
    cp = x2d(hex)
    used = 6
    if cp >= 55296 & cp <= 56319 then do        /* a high surrogate */
      low = ""
      if text~substr(b + 6, 2) == "\u" then low = text~substr(b + 8, 4)
      ok = .false
      if low~length = 4 then do
        if datatype(low, "X") then do
          lc = x2d(low)
          if lc >= 56320 & lc <= 57343 then do
            cp = 65536 + (cp - 55296) * 1024 + (lc - 56320)
            used = 12
            ok = .true
          end
        end
      end
      if \ok then do
        cp = 65533
        replacedSurrogates = replacedSurrogates + 1
      end
    end
    else if cp >= 56320 & cp <= 57343 then do   /* a low surrogate alone */
      cp = 65533
      replacedSurrogates = replacedSurrogates + 1
    end
    if cp < 128 then out~append(text~substr(b, 6))
    else out~append(self~utf8(cp))
    at = b + used
  end
  out~append(text~substr(at))
  return out~string

/* dev5: text that is valid UTF-8 (a JSONL line must be) */
::method isUtf8 class
  use strict arg text
  if text~verify(xrange("00"x, "7F"x)) = 0 then return .true
  i = 1
  n = text~length
  do while i <= n
    c = c2d(text~substr(i, 1))
    if c < 128 then do
      i = i + 1
      iterate
    end
    select
      when c >= 194 & c <= 223 then need = 1
      when c >= 224 & c <= 239 then need = 2
      when c >= 240 & c <= 244 then need = 3
      otherwise return .false
    end
    if i + need > n then return .false
    do k = 1 to need
      d = c2d(text~substr(i + k, 1))
      if d < 128 | d > 191 then return .false
    end
    i = i + need + 1
  end
  return .true

::method utf8 class
  use strict arg cp
  if cp < 128 then return d2c(cp)
  if cp < 2048 then return d2c(192 + cp % 64) || d2c(128 + cp // 64)
  if cp < 65536 then return d2c(224 + cp % 4096) || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)
  return d2c(240 + cp % 262144) || d2c(128 + (cp % 4096) // 64) || d2c(128 + (cp % 64) // 64) || d2c(128 + cp // 64)

::method parseFile class
  use strict arg path
  s = .Stream~new(path)
  s~open("READ")
  text = s~charin(1, s~chars)
  s~close
  return self~parse(text)

::method encode class
  use strict arg value
  buffer = .MutableBuffer~new
  self~emit(buffer, value)
  return buffer~string

::method emit class private
  use strict arg buffer, value
  if value == .nil then do
    buffer~append("null")
    return
  end
  if value~isA(.JsonBoolean) then do
    buffer~append(value~makeJSON)
    return
  end
  /* dev3: text that is already JSON, written as it stands */
  if value~isA(.P42hJsonText) then do
    buffer~append(value~text)
    return
  end
  if value~isA(.Array) then do
    buffer~append("[")
    first = .true
    do item over value
      if \first then buffer~append(",")
      first = .false
      self~emit(buffer, item)
    end
    buffer~append("]")
    return
  end
  if value~isA(.MapCollection) then do
    keys = value~allIndexes~sort
    buffer~append("{")
    first = .true
    do key over keys
      if \first then buffer~append(",")
      first = .false
      self~emitString(buffer, key)
      buffer~append(":")
      self~emit(buffer, value[key])
    end
    buffer~append("}")
    return
  end
  if value~isA(.JsonString) then do
    self~emitString(buffer, value)
    return
  end
  if value~isA(.String) then do
    if self~isNumber(value) then buffer~append(value)
    else self~emitString(buffer, value)
    return
  end
  self~emitString(buffer, value~string)
  return

::method isNumber class private
  use strict arg s
  if s = "" then return .false
  if \datatype(s, "N") then return .false
  if s~verify("0123456789.-eE+") \= 0 then return .false
  if s~left(1) = "+" then return .false
  if s~left(1) = "." then return .false
  if s~right(1) = "." then return .false
  body = s
  if body~left(1) = "-" then body = body~substr(2)
  if body~length > 1 then do
    if body~left(1) = "0" then do
      if body~substr(2, 1) \= "." then return .false
    end
  end
  return .true

::method emitString class private
  use strict arg buffer, s
  s = s~string
  buffer~append('"')
  do i = 1 to s~length
    c = s~substr(i, 1)
    select
      when c == '"' then buffer~append('\"')
      when c == '\' then buffer~append('\\')
      when c == '0a'x then buffer~append('\n')
      when c == '0d'x then buffer~append('\r')
      when c == '09'x then buffer~append('\t')
      when c~c2d < 32 then buffer~append('\u00' || c~c2x~lower)
      otherwise buffer~append(c)
    end
  end
  buffer~append('"')
  return


/* Runs one shell command.  Arguments are quoted by the caller with q(). */
/* dev3: a value held as its JSON text.  The harvest keeps one concrete tree
 * for every instance of every cluster; as ooRexx Directory trees they filled
 * the machine (over 6 GB on the 19 Python targets).  P42hJson~encode writes
 * map keys in sorted order, so the text written later is byte for byte what
 * encoding the tree would have written. */
::class P42hJsonText public

::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-22"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose text
  use strict arg value
  text = .P42hJson~encode(value)

::method text
  expose text
  return text

::class P42hShell public

::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-18"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method q class
  use strict arg s
  return "'" || s~string~changeStr("'", "'\''") || "'"

::method run class
  use strict arg command
  outLines = .array~new
  errLines = .array~new
  address system command with output using (outLines) error using (errLines)
  answer = .directory~new
  answer["rc"] = rc
  answer["out"] = outLines
  answer["err"] = errLines
  return answer

::method readText class
  use strict arg path
  s = .Stream~new(path)
  if s~query("exists") = "" then return .nil
  s~open("READ")
  text = s~charin(1, s~chars)
  s~close
  return text

::method readLines class
  use strict arg path
  s = .Stream~new(path)
  if s~query("exists") = "" then return .nil
  s~open("READ")
  lines = s~arrayIn
  s~close
  return lines

::method writeText class
  use strict arg path, text
  s = .Stream~new(path)
  s~open("WRITE REPLACE")
  s~charout(text)
  s~close
  return .true

::requires "LoggingCore.cls"
::requires "crypto.cls"
::requires "json.cls"
