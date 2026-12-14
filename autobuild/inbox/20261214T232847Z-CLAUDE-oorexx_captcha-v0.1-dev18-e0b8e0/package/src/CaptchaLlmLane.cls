/* CaptchaLlmLane.cls -- the LLM lane: admission paid in working software.
 *
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 14 Dec 2026.
 *
 * An agent asks for a task. A task family (plug-in) generates a unique,
 * fully specified ooRexx routine-writing job with parameters drawn from a
 * per-task seed, and keeps hidden test vectors. The agent submits source;
 * it is statically screened, then run in a jail (bubblewrap: no network,
 * read-only filesystem, CPU/memory/file limits, wall-clock timeout) against
 * the hidden inputs only. Expected outputs never enter the jail. A pass
 * earns an LLM-lane token and the code is harvested with its credit line.
 *
 * Families are pluggable: any class answering familyId, generate(stream,
 * tag) and describe can be registered. Planned next family: repair of a
 * failed Autobuild submission, graded by its own test suite in the jail.
 */

/* Clock values are 11-17 digits; default NUMERIC DIGITS 9 would round them. */
::options digits 20
::requires "CaptchaCore.cls"

/* ------------------------------------------------------------------ */
::class CaptchaLlmTask public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute taskId
::attribute account
::attribute model
::attribute familyId
::attribute parameters
::attribute spec
::attribute routines
::attribute vectors
::attribute seed
::attribute expiresAt
::attribute attemptsLeft
::attribute solved
::attribute busy
::attribute orderId
::attribute timeLimitSeconds
::attribute timeFactor
::attribute oracleSource
::attribute kind
::attribute strokeCrops
::attribute issuedMicros

::method init
  expose routines vectors parameters solved busy orderId timeLimitSeconds timeFactor oracleSource kind strokeCrops issuedMicros
  issuedMicros = .CaptchaClock~micros
  routines = .array~new
  vectors = .array~new
  parameters = .directory~new
  solved = .false
  busy = .false
  orderId = ""
  timeLimitSeconds = 0
  timeFactor = 0
  oracleSource = ""
  kind = "code"
  strokeCrops = .nil

::method addVector
  expose vectors
  use strict arg routine, input, expected
  v = .directory~new
  v["routine"] = routine
  v["input"] = input
  v["expected"] = expected
  v["expectError"] = .false
  vectors~append(v)
  return self

::method addErrorVector
  expose vectors
  use strict arg routine, input
  v = .directory~new
  v["routine"] = routine
  v["input"] = input
  v["expected"] = ""
  v["expectError"] = .true
  vectors~append(v)
  return self


/* ------------------------------------------------------------------ */
::class CaptchaTaskFamilyUtil public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method xor16 class
  use strict arg a, b
  return bitxor(a~d2c(2), b~d2c(2))~c2d

::method reflect class
  use strict arg value, width
  bits = value~d2x~x2b~right(width, "0")
  return bits~reverse~b2x~x2d

::method randomBytes class
  use strict arg stream, maxLength
  return stream~bytes(stream~below(maxLength + 1) - 1)

::method showHex class
  use strict arg data
  return "'" || data~c2x || "'x"


/* ------------------------------------------------------------------ */
/* Family 1: parameterised CRC-16 in the Rocksoft/Williams model. */
::class CaptchaCrcFamily public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method familyId
  return "crc16"

::method describe
  return "CRC-16 with task-specific polynomial, init, reflection and xorout"

::method crc
  use strict arg data, poly, init, refin, refout, xorout
  table = .array~new(256)
  do i = 0 to 255
    reg = i * 256
    do 8
      if reg >= 32768 then reg = .CaptchaTaskFamilyUtil~xor16((reg * 2) // 65536, poly)
      else reg = (reg * 2) // 65536
    end
    table[i + 1] = reg
  end
  reg = init
  do i = 1 to data~length
    b = data~substr(i, 1)~c2d
    if refin then b = .CaptchaTaskFamilyUtil~reflect(b, 8)
    idx = bitxor((reg % 256)~d2c(1), b~d2c(1))~c2d
    reg = .CaptchaTaskFamilyUtil~xor16((reg * 256) // 65536, table[idx + 1])
  end
  if refout then reg = .CaptchaTaskFamilyUtil~reflect(reg, 16)
  reg = .CaptchaTaskFamilyUtil~xor16(reg, xorout)
  return reg~d2x~right(4, "0")

::method generate
  use strict arg stream, tag, task
  do forever
    poly = stream~below(32768) * 2 - 1
    if poly > 255 then leave
  end
  init = stream~below(65536) - 1
  xorout = stream~below(65536) - 1
  refin = stream~below(2) = 2
  refout = stream~below(2) = 2
  name = "CRC16_" || tag
  p = task~parameters
  p["poly"] = poly~d2x~right(4, "0")
  p["init"] = init~d2x~right(4, "0")
  p["xorout"] = xorout~d2x~right(4, "0")
  p["refin"] = .CaptchaJson~flag(refin)
  p["refout"] = .CaptchaJson~flag(refout)
  check = self~crc("123456789", poly, init, refin, refout, xorout)
  p["check"] = check
  task~routines~append(name)
  nl = "0a"x
  s = "Write an ooRexx 5.3 public routine named" name "(::routine" name "public)." || nl
  s ||= "It takes one argument: a string of arbitrary bytes (any value 00-FF, including 00)." || nl
  s ||= "It returns the CRC-16 of those bytes as exactly 4 UPPERCASE hexadecimal characters." || nl
  s ||= "CRC parameters (Rocksoft/Williams model, as used by the CRC catalogue):" || nl
  s ||= "  width=16 poly=" || p["poly"] "init=" || p["init"] "refin=" || refin~string~translate("FT", "01")~left(1) || " refout=" || refout~string~translate("FT", "01")~left(1) "xorout=" || p["xorout"] || nl
  s ||= "  (refin/refout: T = reflected, F = not reflected; poly is the normal, MSB-first form)" || nl
  s ||= "Check value:" name || "('123456789') returns '" || check || "'." || nl
  task~spec = s
  /* hidden vectors */
  task~addVector(name, "123456789", check)
  task~addVector(name, "", self~crc("", poly, init, refin, refout, xorout))
  do 7
    data = .CaptchaTaskFamilyUtil~randomBytes(stream, 64)
    task~addVector(name, data, self~crc(data, poly, init, refin, refout, xorout))
  end
  data = stream~bytes(1500)
  task~addVector(name, data, self~crc(data, poly, init, refin, refout, xorout))
  return task


/* ------------------------------------------------------------------ */
/* Family 2: base-N codec with a task-specific alphabet (base58 rules). */
::class CaptchaBaseNFamily public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method familyId
  return "basen"

::method describe
  return "base-N encoder/decoder with a task-specific alphabet and base58-style leading zeros"

::method encode
  use strict arg data, alphabet
  numeric digits data~length * 3 + 20
  base = alphabet~length
  zeros = 0
  do while zeros < data~length
    if data~substr(zeros + 1, 1) \== "00"x then leave
    zeros += 1
  end
  rest = data~substr(zeros + 1)
  out = ""
  if rest \== "" then do
    n = rest~c2d
    do while n > 0
      out = alphabet~substr(n // base + 1, 1) || out
      n = n % base
    end
  end
  return alphabet~left(1)~copies(zeros) || out

::method decode
  use strict arg text, alphabet
  numeric digits text~length * 2 + 20
  base = alphabet~length
  zeros = 0
  do while zeros < text~length
    if text~substr(zeros + 1, 1) \== alphabet~left(1) then leave
    zeros += 1
  end
  n = 0
  do i = zeros + 1 to text~length
    n = n * base + alphabet~pos(text~substr(i, 1)) - 1
  end
  bytes = ""
  if n > 0 then bytes = n~d2c
  return "00"x~copies(zeros) || bytes

/* Base 36..62. dev1-dev4 drew 36..63 from a 62-character pool, so about one
 * task in 28 got an alphabet ending in "The NIL object" (found by this
 * package's own suite under a non-root run, 14 Dec 2026). */
::method pickBase
  use strict arg stream
  return 35 + stream~below(27)

::method generate
  use strict arg stream, tag, task
  pool = .array~new
  chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  do i = 1 to chars~length
    pool~append(chars~substr(i, 1))
  end
  do i = pool~items to 2 by -1
    j = stream~below(i)
    swap = pool[i]
    pool[i] = pool[j]
    pool[j] = swap
  end
  base = self~pickBase(stream)
  alphabet = ""
  do i = 1 to base
    alphabet ||= pool[i]
  end
  enc = "BASE" || base || "ENC_" || tag
  dec = "BASE" || base || "DEC_" || tag
  p = task~parameters
  p["base"] = base
  p["alphabet"] = alphabet
  task~routines~append(enc)
  task~routines~append(dec)
  nl = "0a"x
  sample = "0000ff10"x
  s = "Write two ooRexx 5.3 public routines:" enc "and" dec "(::routine NAME public)." || nl
  s ||= "Base:" base". Alphabet, digit value 0 first:" alphabet || nl
  s ||= enc"(bytes): bytes is any byte string (00-FF). Each leading 00 byte becomes one copy of" || nl
  s ||= "  the first alphabet character. The remaining bytes are a big-endian unsigned integer," || nl
  s ||= "  written in base" base "most significant digit first with no padding; if nothing remains, write nothing." || nl
  s ||= dec"(text): the exact inverse; returns the original byte string." || nl
  s ||= "Inputs may be up to 2000 bytes, so set NUMERIC DIGITS large enough inside your routines." || nl
  s ||= "Example:" enc || "(" || .CaptchaTaskFamilyUtil~showHex(sample) || ") returns '" || self~encode(sample, alphabet) || "'." || nl
  task~spec = s
  task~addVector(enc, "", "")
  task~addVector(enc, "000000"x, self~encode("000000"x, alphabet))
  task~addVector(enc, sample, self~encode(sample, alphabet))
  do 5
    data = .CaptchaTaskFamilyUtil~randomBytes(stream, 48)
    if stream~below(2) = 2 then data = "00"x~copies(stream~below(3)) || data
    task~addVector(enc, data, self~encode(data, alphabet))
  end
  data = stream~bytes(400)
  task~addVector(enc, data, self~encode(data, alphabet))
  do 5
    data = .CaptchaTaskFamilyUtil~randomBytes(stream, 48)
    if stream~below(2) = 2 then data = "00"x~copies(stream~below(3)) || data
    task~addVector(dec, self~encode(data, alphabet), data)
  end
  return task


/* ------------------------------------------------------------------ */
/* Family 3: run-length coding with a task-specific escape byte. */
::class CaptchaRleFamily public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method familyId
  return "rle"

::method describe
  return "escaped run-length encoder/decoder with task-specific escape byte and minimum run"

::method encode
  use strict arg data, escape, minRun
  out = ""
  i = 1
  do while i <= data~length
    b = data~substr(i, 1)
    j = i
    do while j < data~length
      if data~substr(j + 1, 1) \== b then leave
      j += 1
    end
    runLength = j - i + 1
    if b == escape | runLength >= minRun then do
      left = runLength
      do while left > 0
        n = min(left, 255)
        out ||= escape || b || n~d2c(1)
        left -= n
      end
    end
    else out ||= b~copies(runLength)
    i = j + 1
  end
  return out

::method decode
  use strict arg data, escape
  out = ""
  i = 1
  do while i <= data~length
    b = data~substr(i, 1)
    if b == escape then do
      out ||= data~substr(i + 1, 1)~copies(data~substr(i + 2, 1)~c2d)
      i += 3
    end
    else do
      out ||= b
      i += 1
    end
  end
  return out

::method runData
  use strict arg stream, escape, pieces
  symbols = "ab" || escape || "00"x || "ff"x
  data = ""
  do pieces
    b = symbols~substr(stream~below(symbols~length), 1)
    if stream~below(8) = 8 then b = stream~bytes(1)
    roll = stream~below(20)
    select
      when roll = 20 then n = 250 + stream~below(70)
      when roll > 14 then n = 3 + stream~below(8)
      otherwise n = stream~below(3)
    end
    data ||= b~copies(n)
  end
  return data

::method generate
  use strict arg stream, tag, task
  escape = (32 + stream~below(94))~d2c
  minRun = 2 + stream~below(4)
  enc = "RLE_" || tag
  dec = "UNRLE_" || tag
  p = task~parameters
  p["escape"] = escape~c2x
  p["minRun"] = minRun
  task~routines~append(enc)
  task~routines~append(dec)
  nl = "0a"x
  sample = "41414141"x || escape || "42"x
  s = "Write two ooRexx 5.3 public routines:" enc "and" dec "(::routine NAME public)." || nl
  s ||= "Escape byte E = '" || escape~c2x || "'x. Minimum run R =" minRun || "." || nl
  s ||= enc"(data): split data (any bytes 00-FF) into maximal runs of one repeated byte b of length L." || nl
  s ||= "  If b = E or L >= R, emit the run as tokens E || b || d2c(n,1), each n at most 255," || nl
  s ||= "  covering the whole run in order (so L = 300 gives n = 255 then n = 45)." || nl
  s ||= "  Otherwise emit the L bytes unchanged." || nl
  s ||= dec"(data): the exact inverse (an E byte always starts a 3-byte token)." || nl
  s ||= "Example:" enc || "(" || .CaptchaTaskFamilyUtil~showHex(sample) || ") returns" .CaptchaTaskFamilyUtil~showHex(self~encode(sample, escape, minRun)) || "." || nl
  task~spec = s
  task~addVector(enc, "", "")
  task~addVector(enc, sample, self~encode(sample, escape, minRun))
  do 7
    data = self~runData(stream, escape, 3 + stream~below(25))
    task~addVector(enc, data, self~encode(data, escape, minRun))
  end
  do 4
    data = self~runData(stream, escape, 3 + stream~below(25))
    task~addVector(dec, self~encode(data, escape, minRun), data)
  end
  return task


/* ------------------------------------------------------------------ */
/* Static screen. Defence in depth only: the jail is the real boundary.
 * Submissions are pure functions; anything that reaches outside the
 * routine is refused before it is run. */
::class CaptchaSourceScreen public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::constant MAX_BYTES 65536

::method check class
  use strict arg source
  if source~length = 0 then return "empty submission"
  if source~length > self~MAX_BYTES then return "submission larger than" self~MAX_BYTES "bytes"
  if source~verify("0a0d09"x || xrange("20"x, "7e"x)) > 0 then return "submission must be printable ASCII text"
  /* always refused */
  banned = .set~of("ADDRESS", "INTERPRET", "RXFUNCADD", "RXFUNCDROP", "RXFUNCQUERY", "EXTERNAL", "::REQUIRES", "CHARIN", "CHAROUT", "LINEIN", "LINEOUT", ".LOCAL", ".ENVIRONMENT", ".STREAM", ".FILE", "BSF")
  /* refused only as function calls: common variable names otherwise */
  callBanned = .set~of("VALUE", "STREAM", "LINES", "CHARS")
  upper = source~upper
  word = ""
  do i = 1 to upper~length + 1
    c = upper~substr(i, 1)
    if c \== "" then if "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.:!?"~pos(c) > 0 then do
      word ||= c
      iterate
    end
    if word \== "" then do
      if banned~hasIndex(word) then return "refused token" word "(no I/O, environment, external calls or dynamic code)"
      if c == "(" then if callBanned~hasIndex(word) then return "refused call" word || "() (no I/O or environment access)"
      if word~left(3) = "SYS" then if word~length > 3 then if word \= "SYSTEM" then return "refused token" word "(no Sys* functions)"
    end
    word = ""
  end
  return ""


/* ------------------------------------------------------------------ */
/* Jail runners. Pluggable: anything with name, available and
 * run(jobDir, nonce) returning the captured output text. */
::class CaptchaBwrapSandbox public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute name get
::attribute cpuSeconds
::attribute wallSeconds
::attribute memoryMB
::attribute outputBytes

::method init
  expose name bwrap rexxPrefix cpuSeconds wallSeconds memoryMB outputBytes launcher
  use strict arg rexxPrefix, bwrap = "/usr/bin/bwrap", cpuSeconds = 10, wallSeconds = 20, memoryMB = 512, outputBytes = 262144
  name = "bwrap"
  /* bwrap (non-setuid) dies with "Unexpected capabilities but not setuid"
   * when its non-root caller holds any capability. A service started with
   * systemd AmbientCapabilities=CAP_NET_BIND_SERVICE (to bind 443) passes
   * that capability to every child. setpriv clears the inheritable and
   * ambient sets so bwrap starts with none. Found on newyork1, 14 Dec 2026,
   * by Muse (Muse Spark 1.3) as a visiting agent. */
  launcher = ""
  if SysFileExists("/usr/bin/setpriv") then launcher = "/usr/bin/setpriv --inh-caps=-all --ambient-caps=-all --"

::method available
  expose bwrap rexxPrefix
  if \SysFileExists(bwrap) then return .false
  return SysFileExists(rexxPrefix || "/bin/rexx")

::method run
  expose bwrap rexxPrefix cpuSeconds wallSeconds memoryMB outputBytes launcher
  use strict arg jobDir, nonce
  outFile = jobDir || "/output.txt"
  binds = "--ro-bind /usr /usr --ro-bind /lib /lib"
  if SysFileExists("/lib64") then binds = binds "--ro-bind /lib64 /lib64"
  if SysFileExists("/etc/ld.so.cache") then binds = binds "--ro-bind /etc/ld.so.cache /etc/ld.so.cache"
  if rexxPrefix~left(5) \= "/usr/" then binds = binds "--ro-bind" rexxPrefix rexxPrefix
  binds = binds "--ro-bind" jobDir "/job"
  jail = bwrap "--unshare-all --die-with-parent --new-session --cap-drop ALL" binds "--tmpfs /tmp --proc /proc --dev /dev --chdir /job --clearenv --setenv HOME /tmp --setenv PATH" rexxPrefix || "/bin:/usr/bin --setenv LD_LIBRARY_PATH" rexxPrefix || "/lib:" || rexxPrefix || "/lib64"
  limits = "/usr/bin/prlimit --cpu=" || cpuSeconds "--as=" || (memoryMB * 1048576) "--fsize=1048576 --nofile=64 --"
  command = "timeout -k 2" wallSeconds launcher jail limits rexxPrefix || "/bin/rexx /job/harness.rex" nonce "2>&1 | head -c" outputBytes ">" outFile
  address system command
  text = ""
  if SysFileExists(outFile) then do
    s = .stream~new(outFile)
    text = s~charin(1, s~chars)
    s~close
  end
  return text


/* Run a converter (e.g. poppler on a fetched PDF) in the same jail. PDFs
 * from the internet are hostile input, so the parser never runs outside.
 * jobDir is bound writable at /job; nothing else is writable; no network. */
::method runTool
  expose bwrap launcher
  use strict arg jobDir, toolCommand, cpuSeconds = 60, wallSeconds = 120
  binds = "--ro-bind /usr /usr --ro-bind /lib /lib"
  if SysFileExists("/lib64") then binds = binds "--ro-bind /lib64 /lib64"
  if SysFileExists("/etc/ld.so.cache") then binds = binds "--ro-bind /etc/ld.so.cache /etc/ld.so.cache"
  if SysFileExists("/etc/fonts") then binds = binds "--ro-bind /etc/fonts /etc/fonts"
  binds = binds "--bind" jobDir "/job"
  jail = bwrap "--unshare-all --die-with-parent --new-session --cap-drop ALL" binds "--tmpfs /tmp --proc /proc --dev /dev --chdir /job --clearenv --setenv HOME /tmp --setenv PATH /usr/local/bin:/usr/bin"
  limits = "/usr/bin/prlimit --cpu=" || cpuSeconds "--as=" || (1024 * 1048576) "--fsize=" || (300 * 1048576) "--nofile=64 --"
  command = "timeout -k 2" wallSeconds launcher jail limits toolCommand "> '" || jobDir || "/tool.log' 2>&1"
  address system command
  return rc


/* Fail-closed runner used when no jail is installed. Never runs code. */
::class CaptchaRefusingSandbox public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::method name
  return "refusing"
::method available
  return .false
::method run
  use strict arg jobDir, nonce
  return "NOJAIL|no working jail; submissions are not executed"

::method reason
  expose reason
  if symbol("REASON") \= "VAR" then return "no jail installed"
  return reason

::method init
  expose reason
  use strict arg reason = "no jail installed"


/* ------------------------------------------------------------------ */
/* Builds the job directory and harness, runs the jail, grades output. */
::class CaptchaSubmissionJudge public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"
::attribute sandbox

/* A jail that cannot start is a server fault, not the submitter's. Lines
 * from the launcher tools themselves identify it. */
::method infraFault class
  use strict arg output
  do line over output~makeArray("0a"x)
    do tool over .array~of("bwrap:", "setpriv:", "prlimit:")
      if line~left(tool~length) == tool then return line~strip
    end
  end
  return ""

/* Run a do-nothing harness through the jail. Returns "" when it works,
 * otherwise the reason. Run at service start, before any task is issued. */
::method selfTest
  expose jobRoot sandbox entropy
  if \sandbox~available then return sandbox~name "not available"
  jobDir = jobRoot || "/selftest"
  call SysMkDir jobDir
  nonce = entropy~hex(8)
  self~writeFile(jobDir || "/harness.rex", "parse arg nonce" || "0a"x || "say 'DONE|' || nonce" || "0a"x)
  output = sandbox~run(jobDir, nonce)
  if output~pos("DONE|" || nonce) > 0 then return ""
  fault = .CaptchaSubmissionJudge~infraFault(output)
  if fault \= "" then return fault
  return "jail self-test produced no result: " || output~left(200)

::method init
  expose jobRoot sandbox entropy
  use strict arg jobRoot, sandbox, entropy
  call SysMkDir jobRoot

::method writeFile
  use strict arg path, text
  s = .stream~new(path)
  s~open("write replace")
  s~charout(text)
  s~close
  return .true

::method harness
  use strict arg vectors
  nl = "0a"x
  h = "/* generated harness: inputs only, expected values stay outside the jail */" || nl
  h ||= "parse arg nonce" || nl
  h ||= "call time 'R'" || nl
  do i = 1 to vectors~items
    v = vectors[i]
    h ||= "call captchaRun nonce," i || ", '" || v["routine"] || "', '" || v["input"]~c2x || "'" || nl
  end
  h ||= "say 'T|' || nonce || '|0|' || time('E')" || nl
  h ||= "say 'DONE|' || nonce" || nl
  h ||= "exit 0" || nl
  h ||= "captchaRun: procedure" || nl
  h ||= "  use arg nonce, idx, name, inputHex" || nl
  h ||= "  signal on syntax name captchaRunFailed" || nl
  h ||= "  r = .context~package~findRoutine(name)" || nl
  h ||= "  if r == .nil then do" || nl
  h ||= "    say 'E|' || nonce || '|' || idx || '|routine not found: ' || name" || nl
  h ||= "    return" || nl
  h ||= "  end" || nl
  h ||= "  res = r~call(x2c(inputHex))" || nl
  h ||= "  say 'R|' || nonce || '|' || idx || '|' || c2x(res)" || nl
  h ||= "  return" || nl
  h ||= "captchaRunFailed:" || nl
  h ||= "  say 'E|' || nonce || '|' || idx || '|rc=' || rc || ' sigl=' || sigl || ' ' || condition('C') || ' ' || condition('D')" || nl
  h ||= "  return" || nl
  h ||= "::requires 'submission.rex'" || nl
  return h

/* Run source against the inputs of vectors in the jail. Returns a Directory:
 * done, results (index -> Directory kind R|E, value), seconds, output.
 * Also used to run a work-order requester's original code as the oracle. */
::method execute
  expose jobRoot sandbox entropy
  use strict arg jobName, source, vectors
  run = .directory~new
  run["done"] = .false
  run["results"] = .directory~new
  run["seconds"] = -1
  run["output"] = ""
  jobDir = jobRoot || "/" || jobName
  call SysMkDir jobDir
  self~writeFile(jobDir || "/submission.rex", source)
  self~writeFile(jobDir || "/harness.rex", self~harness(vectors))
  nonce = entropy~hex(8)
  output = sandbox~run(jobDir, nonce)
  run["output"] = output
  do line over output~makeArray("0a"x)
    parse var line kind "|" lineNonce "|" idx "|" value
    if lineNonce \== nonce then iterate
    if kind == "DONE" then run["done"] = .true
    if kind == "T" then run["seconds"] = value
    if kind == "R" | kind == "E" then if \run["results"]~hasIndex(idx) then do
      r = .directory~new
      r["kind"] = kind
      r["value"] = value
      run["results"][idx] = r
    end
  end
  return run

/* Returns a Directory: ok, passed, total, detail, sandbox, seconds. */
::method judge
  expose sandbox
  use strict arg task, source, attempt
  report = .directory~new
  report["ok"] = .false
  report["passed"] = 0
  report["total"] = task~vectors~items
  report["sandbox"] = sandbox~name
  report["seconds"] = -1
  screen = .CaptchaSourceScreen~check(source)
  if screen \= "" then do
    report["detail"] = "screen: " || screen
    return report
  end
  if \sandbox~available then do
    detail = "no working jail on this server; submission not executed"
    if sandbox~hasMethod("REASON") then detail = detail "(" || sandbox~reason || ")"
    report["detail"] = detail
    report["infra"] = .true
    return report
  end
  run = self~execute(task~taskId || "-" || attempt, source, task~vectors)
  if \run["done"] then if run["results"]~items = 0 then do
    fault = .CaptchaSubmissionJudge~infraFault(run["output"])
    if fault \= "" then do
      report["detail"] = "server jail failed to start (" || fault || "); your code was not run and this attempt is not counted"
      report["infra"] = .true
      return report
    end
  end
  results = run["results"]
  report["seconds"] = run["seconds"]
  passed = 0
  firstFail = ""
  firstError = ""
  do i = 1 to task~vectors~items
    v = task~vectors[i]
    got = results[i]
    good = .false
    if got \== .nil then do
      if v["expectError"] == .true then good = got["kind"] == "E"
      else if got["kind"] == "R" then good = got["value"] == v["expected"]~c2x
      if got["kind"] == "E" then if firstError = "" then firstError = "vector" i || ":" got["value"]
    end
    if good then do
      passed += 1
      iterate
    end
    if firstFail = "" then do
      firstFail = "vector" i "(" || v["routine"] || ") input length" v["input"]~length
      select
        when got == .nil then firstFail ||= ": no result"
        when v["expectError"] == .true then firstFail ||= ": an error was required"
        otherwise firstFail ||= ": wrong result"
      end
    end
  end
  report["passed"] = passed
  allPassed = .false
  if passed = task~vectors~items then if run["done"] then allPassed = .true
  detail = ""
  if \run["done"] then detail = "harness did not complete (compile error, crash, timeout or limit)"
  if firstFail \= "" then detail = strip(detail firstFail)
  if firstError \= "" then if \allPassed then detail = strip(detail "first error:" firstError)
  if \run["done"] then if firstError = "" then detail = strip(detail "output:" run["output"]~left(400))
  if allPassed then do
    detail = "all hidden vectors passed"
    report["ok"] = .true
    if task~timeLimitSeconds > 0 then do
      limit = task~timeLimitSeconds
      /* paired timing: re-run the original now, in the same jail, and hold
       * the submission to the factor of the faster of the two original runs */
      if task~oracleSource \= "" then do
        again = self~execute(task~taskId || "-" || attempt || "-oracle", task~oracleSource, task~vectors)
        if again["done"] then if again["seconds"] >= 0 then limit = min(limit, format(again["seconds"] * task~timeFactor, , 3))
      end
      report["limitSeconds"] = limit
      if run["seconds"] > limit then do
        report["ok"] = .false
        detail = "correct but not fast enough:" run["seconds"] "s against a limit of" limit "s"
      end
    end
  end
  report["detail"] = detail
  return report


/* ------------------------------------------------------------------ */
/* Accepted solutions are kept with their credit line: Tom's design gets
 * Tom's credit, the solving model gets the coding credit. */
::class CaptchaHarvest public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-14"

::method init
  expose root
  use strict arg root
  call SysMkDir root

::method keep
  expose root
  use strict arg task, source, report
  dir = root || "/" || task~familyId
  call SysMkDir dir
  dir = dir || "/" || task~taskId
  call SysMkDir dir
  digest = .SHA256~new(source)~digest
  nl = "0a"x
  r = "Task:" task~taskId || nl
  r ||= "Family:" task~familyId || nl
  r ||= "Architecture (CAPTCHA and task design): Tom Dyer" || nl
  r ||= "Task generator coding: Claude (Opus 5.5)" || nl
  r ||= "Solution coding (declared by submitter):" task~model || nl
  r ||= "Account:" task~account || nl
  r ||= "Hidden vectors passed:" report["passed"] || "/" || report["total"] || nl
  r ||= "Jail:" report["sandbox"] || nl
  r ||= "SHA-256 of the submission:" digest || nl
  r ||= "Accepted:" .DateTime~new~toTimeZone(0)~isoDate || "Z" || nl
  if task~kind = "strokes" then self~put(dir || "/strokes.txt", source)
  else self~put(dir || "/submission.rex", source)
  self~put(dir || "/SPEC.txt", task~spec)
  self~put(dir || "/CREDITS.txt", r)
  return digest

::method put
  use strict arg path, text
  s = .stream~new(path)
  s~open("write replace")
  s~charout(text)
  s~close
  return .true
