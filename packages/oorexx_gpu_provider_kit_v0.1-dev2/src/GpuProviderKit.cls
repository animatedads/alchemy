/* GpuProviderKit.cls - shared lifecycle for rexx-gpu providers that run each
   job in a detached ooRexx worker (Intel accelerator, Colab, ...).

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Contract: ChatGPT (Gpu.cls).
   Package oorexx_gpu_provider_kit 0.1-dev2, lane rexx-gpu-intel.
   0.1-dev2: makeTree is native ooRexx (SysMkDir per level), no shell mkdir;
   the crypto warning names the bridge file and LD_LIBRARY_PATH.
   Moved out of oorexx_gpu_intel 0.1-dev1 (where it was qualified live on AMX)
   so every provider shares one tested lifecycle instead of each writing its own.

   GpuDetachedProvider subclass GpuProvider does, for every provider:
     request journal (mkdir claim, exact task binding, persisted SEQUENCE),
     detached worker with pid file, status reconciliation (RUNNING, LOST,
     CANCEL_REQUESTED, CANCELLED, budget kill), output verification (SHA-256
     through the crypto package, size, every FLOAT32 decoded against its
     text), the ledger and the oorexx_logging run log.

   A provider subclass supplies:
     choose(task)              -> Directory: ENGINE (Directory with ENGINE, KIND, NAME) and PRECISION,
                                  or ERROR_CODE and ERROR_DETAIL (REJECTED before dispatch)
     writeJob(task, choice, jobDir)   write request.txt and inputs for its worker
     workerCommand(jobDir)            the command that runs its worker on jobDir
     capabilities, quota              as the contract asks
     chargeFacts(outcome)             -> Directory of charge evidence for a SUCCEEDED commit
     ledgerSeconds(outcome)           -> seconds the ledger records for that commit
     onAbandon(requestId, snap, jobDir)   called when a worker is gone without an
                                  outcome (LOST, CANCELLED, budget kill); Colab stops its session here

   Worker protocol (JOBDIR): worker.pid, progress.log, outcome.txt written
   atomically with STATE=SUCCEEDED|FAILED, key=value evidence, and one line
   "OUTPUT C FLOAT32 rows,cols C.txt C.f32 sha256 bytes".
*/

::requires "Gpu.cls"
::requires "LoggingCore.cls"
::requires "crypto.cls"

/* ------------------------------------------------------------------------ */
::class GpuKitConfig public
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  /* path: a plain config file, or "" for defaults. stateDir overrides state_dir.
     defaults: Directory of KEY -> value from the provider; only those keys are allowed. */
  expose values
  use strict arg path = "", stateDir = "", defaults = (.directory~new)
  values = .directory~new
  values["STATE_DIR"] = "/var/tmp/rexx-gpu"
  values["WORKER_REXX"] = "rexx"
  values["WORKER"] = ""
  values["DAILY_LIMIT_SECONDS"] = "UNKNOWN"
  values["CRYPTO_BRIDGE"] = ""
  values["PROGRESS"] = "no"
  values["PROVIDER_ID"] = ""
  values["GRACE_SECONDS"] = "60"
  values["LOG_NAME"] = "rexx-gpu"
  do key over defaults~allIndexes
    values[key~upper] = defaults[key]
  end
  if path \== "" then do
    if \.GpuKitFiles~exists(path) then raise syntax 88.900 array("GpuKitConfig: no config file" path)
    do line over .GpuKitFiles~lines(path)
      line = line~strip
      if line == "" then iterate
      if line~left(1) == "#" then iterate
      parse var line key rest
      key = key~upper
      if \values~hasIndex(key) then raise syntax 88.900 array("config: unknown key" key "in" path)
      values[key] = rest~strip
    end
  end
  if stateDir \== "" then values["STATE_DIR"] = stateDir
  if values~hasIndex("CACHE_DIR") then if values["CACHE_DIR"] == "" then values["CACHE_DIR"] = values["STATE_DIR"] || "/cache"
  if values["PROVIDER_ID"] == "" then values["PROVIDER_ID"] = values["LOG_NAME"] || "@" || .GpuKitFiles~hostname

::method value
  expose values
  use strict arg key
  return values[key~upper]

/* ------------------------------------------------------------------------ */
::class GpuDetachedProvider public subclass GpuProvider
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose config journal log canons hashPath
  use strict arg config
  canons = .identityTable~new
  .GpuKitFiles~makeTree(config~value("STATE_DIR"))
  journal = .GpuRequestJournal~new(config~value("STATE_DIR"))
  progress = wordpos(config~value("PROGRESS")~lower, "yes true on 1") > 0
  log = .GpuKitLog~new(config~value("STATE_DIR") || "/provider.log", progress, config~value("LOG_NAME"))
  hashPath = "crypto package, ooRexx SHA-256 (slow on large outputs)"
  bridge = config~value("CRYPTO_BRIDGE")
  if bridge == "" then do
    /* Found without configuration: the crypto package keeps its bridge
       description next to its source, in ../native. */
    cryptoSource = SysSearchPath("REXX_PATH", "crypto.cls")
    if cryptoSource \== "" then do
      candidate = cryptoSource~left(cryptoSource~lastPos("/") - 1) || "/../native/openssl_direct.bridge.json"
      if SysFileExists(candidate) then bridge = candidate
    end
  end
  if bridge \== "" then if self~installCrypto(bridge) then hashPath = "crypto package through Foreign Runtime / OpenSSL"
  if hashPath~pos("slow") > 0 then log~say("WARNING receipts use ooRexx SHA-256: outputs over a few KB will take minutes; install Foreign Runtime (libforeign_runtime.so) or set crypto_bridge")
  log~say("provider" config~value("PROVIDER_ID") self~module_version "ready, state" config~value("STATE_DIR") || "; receipts hash through" hashPath)

::method config
  expose config
  use strict arg
  return config

::method journal
  expose journal
  use strict arg
  return journal

::method log
  expose log
  use strict arg
  return log

::method hashPath
  expose hashPath
  use strict arg
  return hashPath

::method installCrypto
  /* Foreign Runtime / OpenSSL SHA-256 when the node has it; otherwise the
     crypto package's own ooRexx SHA-256 (correct, slow on large outputs). */
  expose hashPath
  use strict arg bridge
  signal on syntax name noForeign
  package = .context~package~loadPackage("CryptoForeignRuntimeProvider.cls")
  installer = package~findClass("CryptoForeignRuntimeInstaller")
  ignore = installer~install(bridge)
  /* Prove it: a known digest through the installed path. */
  if .SHA256~new("abc")~digest~lower \== "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then return .false
  return .true
noForeign:
  say "GpuDetachedProvider: Foreign Runtime crypto not installed from" bridge "rc=" || rc "line" sigl condition("C") condition("D")
  say "GpuDetachedProvider: the bridge needs libforeign_runtime.so on LD_LIBRARY_PATH (now:" value("LD_LIBRARY_PATH", , "ENVIRONMENT") || "); receipts fall back to ooRexx SHA-256"
  return .false

::method id
  expose config
  use strict arg
  return config~value("PROVIDER_ID")

::method executionMode
  use strict arg
  return "LIVE"

::method submit
  expose config journal log
  use strict arg task, requestId
  canon = self~canonical(task)
  binding = journal~claim(requestId, canon, config~value("PROVIDER_ID"))
  if binding == "EXISTING" then do
    log~say(requestId "submit repeated with the same task: no new dispatch")
    return self~status(requestId, task, 10)
  end
  log~say(requestId "ACCEPTED" task~operation "model" task~model "maxGpuSeconds" task~maxGpuSeconds)
  choice = self~choose(task)
  if choice["ENGINE"] == .nil then do
    snap = journal~advance(requestId, "REJECTED", choice)
    log~say(requestId "REJECTED" choice["ERROR_CODE"] choice["ERROR_DETAIL"])
    return self~public(snap, requestId)
  end
  engine = choice["ENGINE"]
  jobDir = journal~jobDirectory(requestId)
  self~writeJob(task, choice, jobDir)
  facts = .directory~new
  facts["ACCELERATOR"] = engine["ENGINE"]
  facts["DEVICE_KIND"] = engine["KIND"]
  facts["REQUESTED_PRECISION"] = choice["PRECISION"]
  facts["MAX_GPU_SECONDS"] = task~maxGpuSeconds
  facts["SUBMITTED_AT_EPOCH"] = .GpuKitFiles~epoch
  ignore = journal~advance(requestId, "SUBMITTING", facts)
  /* The only effect: start a detached worker. Its pid file is written by the
     same shell command, so "no pid file" means it never started. */
  command = "nohup" self~workerCommand(jobDir) "> " || .GpuKitFiles~quote(jobDir || "/worker.out") "2>&1 < /dev/null & echo $! > " || .GpuKitFiles~quote(jobDir || "/worker.pid")
  address system command
  pid = .GpuKitFiles~firstLine(jobDir || "/worker.pid")
  facts = .directory~new
  facts["WORKER_PID"] = pid
  snap = journal~advance(requestId, "SUBMITTED", facts)
  log~say(requestId "SUBMITTED to" engine["ENGINE"] "(" || engine["NAME"] || ") precision" choice["PRECISION"] "worker pid" pid)
  return self~public(snap, requestId)

::method refuse
  use strict arg answer, code, detail
  answer["ERROR_CODE"] = code
  answer["ERROR_DETAIL"] = detail
  return answer

::method status
  expose config journal log
  use strict arg requestId, task, timeoutSeconds
  canon = self~canonical(task)
  journal~verifyBinding(requestId, canon)
  snap = journal~snapshot(requestId)
  state = snap["STATE"]
  if wordpos(state, "SUCCEEDED FAILED CANCELLED REJECTED") > 0 then return self~public(snap, requestId)
  jobDir = journal~jobDirectory(requestId)
  self~relayProgress(requestId, jobDir)
  outcome = self~readOutcome(jobDir)
  if outcome == .nil then do
    pid = .GpuKitFiles~firstLine(jobDir || "/worker.pid")
    alive = .GpuKitFiles~workerAlive(pid, jobDir)
    if \alive then do
      /* Death needs two observations a second apart: a single read can land
         in a fork/exec window, and LOST releases what the worker holds. */
      call SysSleep 1
      alive = .GpuKitFiles~workerAlive(pid, jobDir)
    end
    if \alive then do
      /* It may have committed between the two reads. */
      outcome = self~readOutcome(jobDir)
    end
    if outcome == .nil then do
      facts = .directory~new
      select
        when alive then do
          started = snap["SUBMITTED_AT_EPOCH"]
          limit = snap["MAX_GPU_SECONDS"] + config~value("GRACE_SECONDS")
          if started \== .nil then if .GpuKitFiles~epoch - started > limit then do
            .GpuKitFiles~killWorker(pid)
            self~onAbandon(requestId, snap, jobDir)
            facts["ERROR_CODE"] = "BUDGET_EXCEEDED"
            facts["ERROR_DETAIL"] = "worker still running after maxGpuSeconds plus" config~value("GRACE_SECONDS") || "s grace; killed"
            snap = journal~advance(requestId, "FAILED", facts)
            log~say(requestId "FAILED BUDGET_EXCEEDED, worker" pid "killed")
            return self~public(snap, requestId)
          end
          if state == "CANCEL_REQUESTED" then return self~public(snap, requestId)
          if state \== "RUNNING" then snap = journal~advance(requestId, "RUNNING", facts)
        end
        when state == "CANCEL_REQUESTED" then do
          self~onAbandon(requestId, snap, jobDir)
          facts["CANCELLED_AT"] = .GpuKitFiles~stamp
          snap = journal~advance(requestId, "CANCELLED", facts)
          log~say(requestId "CANCELLED; worker" pid "has gone, no outcome committed")
        end
        when pid == "" then do
          if state \== "LOST" then do
            facts["ERROR_DETAIL"] = "no worker pid recorded: the launch may not have happened; not resubmitted"
            snap = journal~advance(requestId, "LOST", facts)
            log~say(requestId "LOST: no worker pid")
          end
        end
        otherwise do
          if state \== "LOST" then do
            self~onAbandon(requestId, snap, jobDir)
            facts["ERROR_DETAIL"] = "worker" pid "ended without an outcome; see" jobDir || "/worker.out"
            snap = journal~advance(requestId, "LOST", facts)
            log~say(requestId "LOST: worker" pid "ended without an outcome")
          end
        end
      end
      return self~public(snap, requestId)
    end
  end
  /* An outcome exists: commit it, or record the failure. */
  if outcome["STATE"] == "SUCCEEDED" then do
    verdict = self~verifyOutputs(task, outcome, jobDir)
    if verdict["OK"] then do
      facts = .directory~new
      do key over "DEVICE_KIND"~makeArray(" ")
        facts[key] = snap[key]
      end
      do key over outcome~allIndexes
        if key \== "STATE" then if key \== "OUTPUT" then facts[key] = outcome[key]
      end
      charge = self~chargeFacts(outcome)
      do key over charge~allIndexes
        facts[key] = charge[key]
      end
      facts["RECEIPT"] = verdict["RECEIPT"]
      facts["STORAGE_FABRIC"] = "NOT_BOUND (local verified receipt only)"
      facts["OUTPUT_FILES"] = verdict["FILES"]
      snap = journal~advance(requestId, "SUCCEEDED", facts)
      journal~charge(requestId, self~ledgerSeconds(outcome))
      kernelName = "n/a"
      if outcome~hasIndex("KERNEL") then kernelName = outcome["KERNEL"]
      log~say(requestId "SUCCEEDED on" outcome["DEVICE_NAME"] "kernel" kernelName outcome["GPU_SECONDS"] "s" verdict["RECEIPT"])
      return self~public(snap, requestId)
    end
    facts = .directory~new
    facts["ERROR_CODE"] = "OUTPUT_INTEGRITY"
    facts["ERROR_DETAIL"] = verdict["DETAIL"]
    snap = journal~advance(requestId, "FAILED", facts)
    log~say(requestId "FAILED OUTPUT_INTEGRITY" verdict["DETAIL"])
    return self~public(snap, requestId)
  end
  facts = .directory~new
  do key over outcome~allIndexes
    if key \== "STATE" then facts[key] = outcome[key]
  end
  snap = journal~advance(requestId, "FAILED", facts)
  /* A failed job can still have spent real time (a Colab session): record it. */
  spent = self~ledgerSeconds(outcome)
  if spent \== .nil then if datatype(spent, "N") then journal~charge(requestId, spent)
  log~say(requestId "FAILED" outcome["ERROR_CODE"] outcome["ERROR_DETAIL"])
  return self~public(snap, requestId)

::method readOutcome
  use strict arg jobDir
  path = jobDir || "/outcome.txt"
  if \.GpuKitFiles~exists(path) then return .nil
  outcome = .directory~new
  do line over .GpuKitFiles~lines(path)
    if line~left(7) == "OUTPUT " then do
      outcome["OUTPUT"] = line~substr(8)
      iterate
    end
    parse var line key "=" rest
    if key \== "" then outcome[key] = rest
  end
  if \outcome~hasIndex("STATE") then return .nil
  return outcome

::method verifyOutputs
  /* The worker's hash is a claim. Recompute it from the bytes with the
     estate's crypto package, check size, decode every FLOAT32 and check the
     text value is that float, then build the GpuTensor. */
  use strict arg task, outcome, jobDir
  verdict = .directory~new
  verdict["OK"] = .false
  if \outcome~hasIndex("OUTPUT") then return self~bad(verdict, "outcome names no output")
  parse value outcome["OUTPUT"] with name dtype shapeText textFile binFile claimed bytes .
  if name \== "C" then return self~bad(verdict, "outcome output is" name || ", declared output is C")
  if dtype \== "FLOAT32" then return self~bad(verdict, "output dtype" dtype "is not FLOAT32")
  parse var shapeText rows "," cols
  inputs = task~inputs
  if rows \= inputs["A"]~shape[1] then return self~bad(verdict, "C has" rows "rows, A has" inputs["A"]~shape[1])
  if cols \= inputs["B"]~shape[2] then return self~bad(verdict, "C has" cols "columns, B has" inputs["B"]~shape[2])
  count = rows * cols
  if bytes \= count * 4 then return self~bad(verdict, "outcome claims" bytes "bytes for" count "FLOAT32 values")
  data = .GpuKitFiles~readBytes(jobDir || "/" || binFile)
  if data~length \= bytes then return self~bad(verdict, "output file holds" data~length "bytes, receipt claims" bytes)
  digest = .SHA256~new(data)~digest~lower
  if digest \== claimed~lower then return self~bad(verdict, "SHA-256 of the output bytes is" digest || ", worker claimed" claimed)
  values = .GpuKitFiles~lines(jobDir || "/" || textFile)
  if values~items \= count then return self~bad(verdict, "output text holds" values~items "values, shape needs" count)
  do i = 1 to count
    v = values[i]~strip
    if \datatype(v, "N") then return self~bad(verdict, "output value" i "is not a number:" v)
    if \.GpuFloat32~agrees(v, data~substr(4 * i - 3, 4)) then return self~bad(verdict, "output value" i "(" || v || ") is not the FLOAT32 in the bytes")
    values[i] = v
  end
  tensor = .GpuTensor~new("FLOAT32", .array~of(rows + 0, cols + 0), values)
  outputs = .directory~new
  outputs["C"] = tensor
  verdict["OK"] = .true
  verdict["RESULT"] = outputs
  verdict["RECEIPT"] = "LOCAL-VERIFIED sha256=" || digest "bytes=" || bytes
  verdict["FILES"] = "C" textFile binFile digest bytes rows || "," || cols
  return verdict

::method bad
  use strict arg verdict, detail
  verdict["DETAIL"] = detail
  return verdict

::method public
  /* The contract snapshot: scalar evidence, plus RESULT rebuilt (and
     re-verified) from the committed files when SUCCEEDED. */
  expose config journal
  use strict arg snap, requestId
  out = .directory~new
  do key over snap~allIndexes
    if key == "OUTPUT_FILES" then iterate
    if key == "SUBMITTED_AT_EPOCH" then iterate
    out[key] = snap[key]
  end
  out["ID"] = requestId
  out["PROVIDER"] = config~value("PROVIDER_ID")
  out["EXECUTION_MODE"] = self~executionMode
  if snap["STATE"] == "SUCCEEDED" then do
    out["RESULT"] = journal~committedResult(requestId)
  end
  return out

::method cancel
  expose journal log
  use strict arg requestId, task
  canon = self~canonical(task)
  journal~verifyBinding(requestId, canon)
  snap = journal~snapshot(requestId)
  state = snap["STATE"]
  if wordpos(state, "SUCCEEDED FAILED CANCELLED REJECTED CANCEL_REQUESTED") > 0 then return self~public(snap, requestId)
  jobDir = journal~jobDirectory(requestId)
  pid = .GpuKitFiles~firstLine(jobDir || "/worker.pid")
  if .GpuKitFiles~workerAlive(pid, jobDir) then .GpuKitFiles~stopWorker(pid)
  facts = .directory~new
  facts["CANCEL_REQUESTED_AT"] = .GpuKitFiles~stamp
  snap = journal~advance(requestId, "CANCEL_REQUESTED", facts)
  log~say(requestId "CANCEL_REQUESTED; SIGTERM to worker" pid)
  return self~public(snap, requestId)

::method canonical
  /* GpuTask is immutable (its getters copy), so its canonical text is cached
     per task object; status polling would otherwise rebuild it every time. */
  expose canons
  use strict arg task
  text = canons[task]
  if text == .nil then do
    text = .GpuKitFiles~canonicalTask(task)
    canons[task] = text
  end
  return text

::method relayProgress
  /* New worker progress lines go into the estate log, so the run is never a black box. */
  expose log
  use strict arg requestId, jobDir
  path = jobDir || "/progress.log"
  if \.GpuKitFiles~exists(path) then return
  seenPath = jobDir || "/progress.relayed"
  done = 0
  if .GpuKitFiles~exists(seenPath) then done = .GpuKitFiles~firstLine(seenPath)
  if done == "" then done = 0
  lines = .GpuKitFiles~lines(path)
  if lines~items <= done then return
  do i = done + 1 to lines~items
    log~say(requestId "worker:" lines[i])
  end
  .GpuKitFiles~writeLines(seenPath, .array~of(lines~items))

::method choose abstract
::method writeJob abstract
::method workerCommand abstract
::method capabilities abstract
::method quota abstract
::method chargeFacts abstract
::method ledgerSeconds abstract

::method onAbandon
  /* Default: nothing to release. A remote provider stops its session here. */
  use strict arg requestId, snap, jobDir
  return

/* ------------------------------------------------------------------------ */
::class GpuRequestJournal public
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose root
  use strict arg stateDir
  root = stateDir || "/requests"
  .GpuKitFiles~makeTree(root)

::method directory
  expose root
  use strict arg requestId
  return root || "/" || requestId~c2x

::method jobDirectory
  use strict arg requestId
  return self~directory(requestId) || "/job"

::method claim
  /* mkdir is the atomic claim. Returns NEW, or EXISTING when the same ID is
     already bound to the same task; raises when bound to a different task. */
  use strict arg requestId, canon, providerId
  dir = self~directory(requestId)
  if SysMkDir(dir) \= 0 then do
    self~verifyBinding(requestId, canon)
    return "EXISTING"
  end
  .GpuKitFiles~writeText(dir || "/request.canon", canon)
  .GpuKitFiles~makeTree(dir || "/job")
  facts = .directory~new
  facts["BOUND_AT"] = .GpuKitFiles~stamp
  facts["PROVIDER_BINDING"] = providerId
  ignore = self~write(requestId, 1, "ACCEPTED", facts)
  return "NEW"

::method verifyBinding
  use strict arg requestId, canon
  dir = self~directory(requestId)
  path = dir || "/request.canon"
  /* A claim in progress in another process: give it a moment to write. */
  do 50
    if .GpuKitFiles~exists(path) then leave
    call SysSleep 0.1
  end
  if \.GpuKitFiles~exists(path) then raise syntax 88.900 array("Unknown request ID" requestId || ": no binding here")
  if .GpuKitFiles~readBytes(path) \== canon then raise syntax 88.900 array("Request ID" requestId "is bound to a different task")

::method snapshot
  use strict arg requestId
  path = self~directory(requestId) || "/snapshot.txt"
  snap = .directory~new
  do line over .GpuKitFiles~lines(path)
    parse var line key "=" rest
    if key \== "" then snap[key] = rest
  end
  return snap

::method advance
  /* Next persisted observation: SEQUENCE + 1, previous evidence kept unless replaced. */
  use strict arg requestId, state, facts
  old = self~snapshot(requestId)
  return self~write(requestId, old["SEQUENCE"] + 1, state, facts, old)

::method write
  use strict arg requestId, sequence, state, facts, old = (.directory~new)
  snap = .directory~new
  do key over old~allIndexes
    snap[key] = old[key]
  end
  /* An error from an earlier state does not belong to a new one. */
  if state \== "FAILED" then if state \== "REJECTED" then if state \== "LOST" then do
    snap~remove("ERROR_CODE")
    snap~remove("ERROR_DETAIL")
  end
  do key over facts~allIndexes
    if key == "ENGINE" then iterate
    if key == "PRECISION" then iterate
    snap[key] = .GpuKitFiles~oneLine(facts[key])
  end
  snap["SEQUENCE"] = sequence
  snap["STATE"] = state
  snap["OBSERVED_AT"] = .GpuKitFiles~stamp
  lines = .array~new
  keys = snap~allIndexes
  keys~sort
  do key over keys
    lines~append(key || "=" || snap[key])
  end
  .GpuKitFiles~writeLinesAtomic(self~directory(requestId) || "/snapshot.txt", lines)
  return snap

::method committedResult
  /* Rebuild RESULT from the committed files, re-checking the hash each time. */
  use strict arg requestId
  snap = self~snapshot(requestId)
  parse value snap["OUTPUT_FILES"] with name textFile binFile digest bytes shapeText .
  parse var shapeText rows "," cols
  jobDir = self~jobDirectory(requestId)
  data = .GpuKitFiles~readBytes(jobDir || "/" || binFile)
  if .SHA256~new(data)~digest~lower \== digest then raise syntax 88.900 array("Committed output of" requestId "no longer matches its receipt")
  values = .array~new
  do v over .GpuKitFiles~lines(jobDir || "/" || textFile)
    values~append(v~strip)
  end
  outputs = .directory~new
  outputs[name] = .GpuTensor~new("FLOAT32", .array~of(rows + 0, cols + 0), values)
  return outputs

::method charge
  /* The ledger records measured accelerator seconds once, at commit. */
  expose root
  use strict arg requestId, seconds
  path = root || "/../ledger.txt"
  s = .stream~new(path)
  ignore = s~open("WRITE APPEND")
  ignore = s~lineout(date("S") requestId seconds)
  ignore = s~close

::method consumedOn
  expose root
  use strict arg day
  numeric digits 20
  path = root || "/../ledger.txt"
  total = 0
  if \.GpuKitFiles~exists(path) then return 0
  do line over .GpuKitFiles~lines(path)
    parse var line when . seconds .
    if when == day then total = total + seconds
  end
  return total

::method reservedSeconds
  expose root
  use strict arg
  total = 0
  call SysFileTree root || "/*", "dirs.", "DO"
  do i = 1 to dirs.0
    path = dirs.i~strip || "/snapshot.txt"
    if \.GpuKitFiles~exists(path) then iterate
    state = ""
    budget = 0
    do line over .GpuKitFiles~lines(path)
      parse var line key "=" rest
      if key == "STATE" then state = rest
      if key == "MAX_GPU_SECONDS" then budget = rest
    end
    if wordpos(state, "SUBMITTING SUBMITTED RUNNING CANCEL_REQUESTED") > 0 then total = total + budget
  end
  return total

/* ------------------------------------------------------------------------ */
::class GpuFloat32 public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-04"

::method encodeAll class
  /* Inline values -> canonical little-endian FLOAT32 bytes
     (application/x-rexx-gpu-tensor-le), as the contract asks. */
  use strict arg values
  out = .mutableBuffer~new
  do v over values
    out~append(self~encode(v))
  end
  return out~string

::method encode class
  /* One decimal -> four little-endian bytes, IEEE-754 round to nearest,
     ties to even, decided on the exact decimal value (no double rounding). */
  use strict arg text
  numeric digits 120
  text = text~strip
  sign = 0
  if text~left(1) == "-" then sign = 1
  a = abs(text)
  if a = 0 then return reverse(d2c(sign * 2147483648, 4))
  /* 2**e <= a < 2**(e+1) */
  e = 0
  if a >= 1 then do while a >= 2 ** (e + 1)
    e = e + 1
  end
  else do while a < 2 ** e
    e = e - 1
  end
  if e < -126 then do
    m = self~roundEven(a * 2 ** 149)
    /* m = 2**23 rounds up into the smallest normal: the same bit pattern. */
    bits = m
  end
  else do
    m = self~roundEven(a * 2 ** (23 - e))
    if m = 16777216 then do
      m = 8388608
      e = e + 1
    end
    if e > 127 then raise syntax 88.900 array("FLOAT32 overflow:" text)
    bits = (e + 127) * 8388608 + (m - 8388608)
  end
  return reverse(d2c(sign * 2147483648 + bits, 4))

::method roundEven class
  use strict arg x
  numeric digits 120
  whole = trunc(x)
  part = x - whole
  if part > 0.5 then return whole + 1
  if part < 0.5 then return whole
  return whole + whole // 2

::method agrees class
  /* .true when the decimal text is within half an ulp of the FLOAT32 held in
     four little-endian bytes, i.e. the text names exactly that float. */
  use strict arg text, four
  numeric digits 60
  bits = x2d(four~reverse~c2x)
  sign = bits % 2147483648
  rest = bits // 2147483648
  exponent = rest % 8388608
  mantissa = rest // 8388608
  if exponent = 255 then return .false
  if exponent = 0 then do
    value = mantissa * 2 ** -149
    ulp = 2 ** -149
  end
  else do
    value = (8388608 + mantissa) * 2 ** (exponent - 150)
    ulp = 2 ** (exponent - 150)
  end
  if sign = 1 then value = -value
  return abs(text - value) <= ulp / 2

/* ------------------------------------------------------------------------ */
::class GpuKitLog public
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  /* One LogService, one INTERNAL rule, one file target (Heel Turn pattern). */
  expose log target
  use strict arg path, progress = .false, name = "rexx-gpu"
  target = .GpuKitLogTarget~new(path, progress, name)
  service = .LogService~new(name)
  service~addTarget(target)
  rule = .LogRule~new(name || "-run", name, "GpuKitLog", "say", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .LogConditionAlways~new, .array~of(target~name), .array~of(.Log~BODY))
  service~addRule(rule)
  log = service~loggerFor(self, "say", .array~new, .Log~INTERNAL)
  if \log~active then raise syntax 93.900 array(name "log is inactive")

::method say
  expose log
  use strict arg line
  if \log~log(.Log~INFO, .GpuKitFiles~stamp line) then raise syntax 93.900 array("run log line not delivered")

::method close
  expose target
  target~close

::class GpuKitLogTarget
::attribute name get
::attribute scope get
::attribute enabled get
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged
::method init
  expose name scope enabled out progress prefix
  use strict arg path, progress, logName = "rexx-gpu"
  name = logName || "-file"
  prefix = logName || "|"
  scope = .Log~INTERNAL
  enabled = .true
  out = .stream~new(path)
  if out~open("WRITE APPEND") \== "READY:" then raise syntax 93.900 array("Cannot open run log:" path)
::method accept
  expose out enabled progress prefix
  use strict arg event
  if \enabled then return .false
  if event~deliveryScope \== .Log~INTERNAL then return .false
  if out~lineout(event~payload) \= 0 then return .false
  if progress then say prefix || event~payload
  return .true
::method close
  expose out enabled
  enabled = .false
  out~close

/* ------------------------------------------------------------------------ */
::class GpuKitFiles public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-04"

::method packageDirectory class
  use strict arg
  name = .context~package~name
  return name~left(name~lastPos("/") - 1)

::method directoryOf class
  /* The directory part of a path, e.g. of .context~package~name. */
  use strict arg path
  return path~left(path~lastPos("/") - 1)

::method exists class
  use strict arg path
  return SysFileExists(path)

::method isDirectory class
  use strict arg path
  return SysIsFileDirectory(path)

::method makeTree class
  /* Create path and every missing parent. RexxUtil's SysMkDir makes one
     level and fails when the parent is missing, so walk the path from its
     root and make each missing level in turn. A level that another process
     makes between the check and SysMkDir counts as made: the test after
     SysMkDir is whether the directory is there, not SysMkDir's return code. */
  use strict arg path
  if path == "" then raise syntax 88.900 array("makeTree: empty path")
  if SysIsFileDirectory(path) then return
  if path~left(1) == "/" then prefix = "/"
  else prefix = ""
  rest = path
  do while rest \== ""
    parse var rest part "/" rest
    if part == "" | part == "." then iterate
    if prefix == "" | prefix~right(1) == "/" then prefix = prefix || part
    else prefix = prefix || "/" || part
    if SysIsFileDirectory(prefix) then iterate
    made = SysMkDir(prefix)
    if \SysIsFileDirectory(prefix) then raise syntax 88.900 array("cannot create directory" prefix "(SysMkDir" made || ") on the way to" path)
  end

::method lines class
  use strict arg path
  s = .stream~new(path)
  if s~open("READ") \== "READY:" then raise syntax 88.900 array("cannot read" path)
  all = s~arrayIn
  s~close
  return all

::method firstLine class
  use strict arg path
  if \SysFileExists(path) then return ""
  all = self~lines(path)
  if all~items = 0 then return ""
  return all[1]~strip

::method readBytes class
  use strict arg path
  if \SysFileExists(path) then return ""
  s = .stream~new(path)
  if s~open("READ") \== "READY:" then raise syntax 88.900 array("cannot read" path)
  size = s~chars
  data = ""
  if size > 0 then data = s~charIn(1, size)
  s~close
  return data

::method writeLines class
  use strict arg path, lines
  s = .stream~new(path)
  if s~open("WRITE REPLACE") \== "READY:" then raise syntax 88.900 array("cannot write" path)
  do line over lines
    ignore = s~lineOut(line)
  end
  s~close

::method writeText class
  use strict arg path, text
  s = .stream~new(path)
  if s~open("WRITE REPLACE") \== "READY:" then raise syntax 88.900 array("cannot write" path)
  ignore = s~charOut(text)
  s~close

::method writeLinesAtomic class
  use strict arg path, lines
  temp = path || ".tmp"
  self~writeLines(temp, lines)
  address system "mv -f" self~quote(temp) self~quote(path)
  if rc \= 0 then raise syntax 88.900 array("cannot replace" path "rc=" || rc)

::method quote class
  use strict arg text
  return "'" || text~changeStr("'", "'\''") || "'"

::method oneLine class
  use strict arg value
  return value~string~translate("  ", "0d0a"x)

::method stamp class
  use strict arg
  d = date("S")
  return d~left(4) || "-" || d~substr(5, 2) || "-" || d~right(2) || "T" || time("N")

::method epoch class
  use strict arg
  return date("T")

::method hostname class
  use strict arg
  output = .array~new
  address system "hostname" with output using (output)
  if output~items = 0 then return "unknown-host"
  return output[1]~strip~translate("-", " ")

::method linkName class
  /* Last part of a symlink target, e.g. the driver bound to a device. */
  use strict arg path
  output = .array~new
  address system "readlink" self~quote(path) with output using (output) error using (.array~new)
  if output~items = 0 then return "none"
  target = output[1]~strip
  return target~substr(target~lastPos("/") + 1)

::method workerAlive class
  /* Alive, and really our worker: /proc/PID/cmdline names this job directory. */
  use strict arg pid, jobDir
  if pid == "" then return .false
  if \datatype(pid, "W") then return .false
  path = "/proc/" || pid || "/cmdline"
  if \SysFileExists(path) then return .false
  /* A zombie (Z) or dead (X) process still has a /proc entry: it is gone. */
  st = .stream~new("/proc/" || pid || "/stat")
  if st~open("READ") == "READY:" then do
    statLine = st~lineIn
    st~close
    procState = statLine~substr(statLine~lastPos(")") + 2, 1)
    if procState == "Z" then return .false
    if procState == "X" then return .false
  end
  /* /proc files report size 0: a positioned charIn returns nothing there, so
     they are read with lineIn (cmdline has no newline; lineIn returns it all).
     A process caught between fork and exec has an empty or unreadable
     command line: that is a live worker starting, not a dead one. Only a
     readable command line that names another job means the pid was reused. */
  s = .stream~new(path)
  if s~open("READ") \== "READY:" then return SysIsFileDirectory("/proc/" || pid)
  cmdline = s~lineIn
  s~close
  if cmdline == "" then return SysIsFileDirectory("/proc/" || pid)
  return cmdline~pos(jobDir) > 0

::method stopWorker class
  use strict arg pid
  address system "kill -TERM" pid "2>/dev/null"

::method killWorker class
  use strict arg pid
  address system "kill -KILL" pid "2>/dev/null"

::method canonicalTask class
  /* The exact task, as text: the request binding compares it byte for byte. */
  use strict arg task
  lines = .array~new
  lines~append("rexx.gpu.request/1")
  lines~append("OPERATION" task~operation)
  lines~append("MODEL" task~model)
  lines~append("MAX_GPU_SECONDS" task~maxGpuSeconds)
  lines~append("MIN_VRAM_BYTES" task~minVramBytes)
  outputs = ""
  do name over task~outputs
    outputs = outputs name
  end
  lines~append("OUTPUTS" || outputs)
  params = task~parameters
  keys = params~allIndexes
  keys~sort
  do key over keys
    lines~append("PARAM" key params[key])
  end
  inputs = task~inputs
  keys = inputs~allIndexes
  keys~sort
  do key over keys
    v = inputs[key]
    if v~isA(.GpuArtifact) then do
      lines~append("INPUT" key "ARTIFACT" v~objectId v~sha256 v~bytes v~mediaType)
      iterate
    end
    shape = ""
    do n over v~shape
      shape = shape n
    end
    p = v~payload
    if p~isA(.GpuArtifact) then do
      lines~append("INPUT" key "TENSOR" v~dtype "SHAPE" || shape "ARTIFACT" p~objectId p~sha256 p~bytes p~mediaType)
      iterate
    end
    lines~append("INPUT" key "TENSOR" v~dtype "SHAPE" || shape "VALUES" p~items)
    do x over p
      lines~append(x)
    end
  end
  /* A MutableBuffer: joining with || in a loop is quadratic (5.6 s at 128x128). */
  text = .mutableBuffer~new
  do line over lines
    text~append(line, "0a"x)
  end
  return text~string
