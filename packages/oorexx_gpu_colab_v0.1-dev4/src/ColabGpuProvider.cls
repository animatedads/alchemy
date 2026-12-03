/* ColabGpuProvider.cls - Google Colab GPU provider for rexx-gpu (oorexx_gpu).

   Architecture: Tom Dyer.
   Code: ChatGPT (0.1-dev1: the library-level transport, kernel and matmul
   operation this drives); Claude (Opus 5.5) from 0.1-dev2: this provider, the
   session control that replaces the estate Colab runner, the worker and the
   reaper. Contract: ChatGPT (Gpu.cls 0.1-dev2). Lifecycle:
   oorexx_gpu_provider_kit 0.1-dev1.

   0.1-dev1 needed an external "authority" (AUTHORITY.md) that nothing
   provided. 0.1-dev2 is that authority:
     begin     -> GpuRequestJournal claim: exact task binding, persisted SEQUENCE
     launch    -> a detached r13704+ worker (bin/colab_worker.rex) that asks Colab for
                  the session, runs ChatGPT's operation through the resident
                  library transport, and always releases the session, confirmed
     lookup    -> kit status: RUNNING, LOST, budget kill, verified commit
     uncertain -> LOST: never resubmitted; the session is released (onAbandon)
     cancel    -> SIGTERM, then CANCELLED only after the session release is confirmed
     quota     -> colab_cli consumption info (compute units) + the owner's daily ledger

   A script gives .Gpu a GpuTask and never names Colab, a session or a GPU.

   Classes
     ColabGpuConfig      subclass GpuKitConfig
     ColabGpuProvider    subclass GpuDetachedProvider
*/

::requires "GpuProviderKit.cls"
::requires "ColabGpu.cls"

/* ------------------------------------------------------------------------ */
::class ColabGpuConfig public subclass GpuKitConfig
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-03"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  use strict arg path = "", stateDir = ""
  here = .GpuKitFiles~directoryOf(.context~package~name)
  defaults = .directory~new
  defaults["STATE_DIR"] = "/var/tmp/rexx-gpu-colab"
  defaults["WORKER_REXX"] = "/opt/oorexx-5.3.0-beta-17d0d8c/bin/rexx"
  defaults["WORKER"] = here || "/../bin/colab_worker.rex"
  defaults["CONTROL"] = here || "/../bin/colab_control.rex"
  defaults["LOG_NAME"] = "colab-gpu"
  defaults["MODE"] = "LIVE"
  defaults["FIXTURE_BEHAVIOUR"] = "normal"
  defaults["DEFAULT_GPU"] = "T4"
  defaults["ALLOWED_GPUS"] = "T4"
  defaults["SESSION_OVERHEAD_SECONDS"] = "240"
  /* Allocation, attach and confirmed release take minutes: the budget kill allows for it. */
  defaults["GRACE_SECONDS"] = "900"
  self~init:super(path, stateDir, defaults)
  mode = self~value("MODE")~upper
  if wordpos(mode, "LIVE FIXTURE") = 0 then raise syntax 88.900 array("config: mode must be LIVE or FIXTURE, not" mode)

/* ------------------------------------------------------------------------ */
::class ColabGpuProvider public subclass GpuDetachedProvider
::method module_version class
  return "0.1-dev2"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-03"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  use strict arg config
  if \config~isA(.ColabGpuConfig) then raise syntax 88.900 array("ColabGpuProvider needs a ColabGpuConfig")
  self~init:super(config)
  /* The control program (r13704+) reads its mode from here. */
  lines = .array~of("MODE" config~value("MODE")~upper, "FIXTURE_BEHAVIOUR" config~value("FIXTURE_BEHAVIOUR"), "FIXTURE_LEDGER" config~value("STATE_DIR") || "/fixture_assignments.txt")
  .GpuKitFiles~writeLines(config~value("STATE_DIR") || "/control.conf", lines)

::method executionMode
  use strict arg
  return self~config~value("MODE")~upper

::method capabilities
  use strict arg
  config = self~config
  caps = .directory~new
  caps["PROVIDER"] = config~value("PROVIDER_ID")
  caps["EXECUTION_MODE"] = self~executionMode
  caps["OPERATIONS"] = "matrix.matmul@1"
  caps["DEVICE_KINDS"] = "GPU"
  caps["COMPUTE_PRECISIONS"] = "EXACT"
  caps["DTYPES"] = "FLOAT32"
  caps["MODELS_ALLOWED"] = config~value("ALLOWED_GPUS")
  caps["DEFAULT_GPU"] = config~value("DEFAULT_GPU")
  caps["MAX_INLINE_ELEMENTS"] = 65536
  caps["GPU_IDENTITY"] = "UNKNOWN until allocated: a Colab GPU name is a request; the VM reports the real device"
  caps["SESSION"] = "allocated per job and released, release confirmed against the account's assignments"
  caps["ARTIFACT_INPUTS"] = "UNKNOWN (Storage Fabric not bound)"
  caps["PROVENANCE"] = "provider config (allowed GPUs are the owner's entitlement); google-colab-cli library via the ooRexx/Python bridge"
  caps["OBSERVED_AT"] = .GpuKitFiles~stamp
  caps["EXPIRES_AT"] = "per allocation: Colab capacity and entitlement change without notice"
  caps["RECEIPT_HASH"] = self~hashPath
  return caps

::method quota
  use strict arg
  config = self~config
  journal = self~journal
  usage = self~control("usage", config~value("STATE_DIR"))
  today = date("S")
  consumed = journal~consumedOn(today)
  reserved = journal~reservedSeconds
  limit = config~value("DAILY_LIMIT_SECONDS")
  q = .directory~new
  q["SOURCE"] = "colab_cli consumption info (compute units) + ledger" config~value("STATE_DIR") || "/ledger.txt of measured session seconds against the owner's daily limit"
  q["OBSERVED_AT"] = .GpuKitFiles~stamp
  q["PERIOD_START"] = today~left(4) || "-" || today~substr(5, 2) || "-" || today~right(2) || "T00:00:00"
  q["PERIOD_END"] = today~left(4) || "-" || today~substr(5, 2) || "-" || today~right(2) || "T23:59:59"
  q["LIMIT_SECONDS"] = limit
  q["RESERVED_SECONDS"] = reserved
  q["CONSUMED_SECONDS"] = consumed
  q["CHARGED_SECONDS"] = "UNKNOWN"
  if limit == "UNKNOWN" then q["AVAILABLE_SECONDS"] = "UNKNOWN"
  else q["AVAILABLE_SECONDS"] = max(0, limit - consumed - reserved)
  q["COMPUTE_UNITS_BALANCE"] = self~field(usage, "BALANCE")
  q["COMPUTE_UNITS_RATE_PER_HOUR"] = self~field(usage, "RATE")
  q["ACTIVE_ASSIGNMENTS"] = self~field(usage, "ASSIGNMENTS")
  return q

::method field
  use strict arg d, key
  if d~hasIndex(key) then return d[key]
  return "UNKNOWN"

::method control
  /* Run bin/colab_control.rex (r13704+: it loads the bridge) and read its key=value lines. */
  use strict arg verb, target
  config = self~config
  output = .array~new
  command = .GpuKitFiles~quote(config~value("WORKER_REXX")) .GpuKitFiles~quote(config~value("CONTROL")) verb .GpuKitFiles~quote(target)
  address system command with output using (output) error using (.array~new)
  answer = .directory~new
  answer["RC"] = rc
  do line over output
    parse var line key "=" rest
    if key \== "" then if key~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ_") = 0 then answer[key] = rest
  end
  return answer

::method choose
  use strict arg task
  config = self~config
  answer = .directory~new
  /* ChatGPT's validation is the hard eligibility check: it runs before any dispatch. */
  reason = self~invalid(task)
  if reason \== "" then return self~refuse(answer, "NOT_OFFERED", reason)
  model = task~model~upper
  if model~left(7) == "NVIDIA_" then model = model~substr(8)
  exact = "1"
  if model == "ANY" then do
    gpu = config~value("DEFAULT_GPU")~upper
    exact = "0"
  end
  else if model == "ANY_GPU" then do
    gpu = config~value("DEFAULT_GPU")~upper
    exact = "0"
  end
  else gpu = model
  if wordpos(gpu, config~value("ALLOWED_GPUS")~upper) = 0 then return self~refuse(answer, "MODEL_NOT_ENTITLED", gpu "is not in this account's allowed GPUs (" || config~value("ALLOWED_GPUS") || "); set allowed_gpus in the config if the account has it")
  limit = config~value("DAILY_LIMIT_SECONDS")
  if limit \== "UNKNOWN" then do
    journal = self~journal
    needed = task~maxGpuSeconds + config~value("SESSION_OVERHEAD_SECONDS")
    left = limit - journal~consumedOn(date("S")) - journal~reservedSeconds
    if needed > left then return self~refuse(answer, "QUOTA_EXHAUSTED", "this job may need" needed "session seconds; the owner's daily limit leaves" max(0, left))
  end
  engine = .directory~new
  engine["ENGINE"] = "COLAB_" || gpu
  engine["KIND"] = "GPU"
  engine["NAME"] = "Google Colab" gpu "(requested; the VM reports the real GPU)"
  engine["GPU"] = gpu
  engine["EXACT"] = exact
  answer["ENGINE"] = engine
  answer["PRECISION"] = "EXACT"
  return answer

::method invalid
  use strict arg task
  signal on syntax name refused
  ignore = .ColabMatrixOperation~validate(task)
  return ""
refused:
  co = condition("O")
  if co \== .nil then return co~message
  return "not offered"

::method writeJob
  use strict arg task, choice, jobDir
  config = self~config
  engine = choice["ENGINE"]
  hexId = jobDir~substr(jobDir~lastPos("/requests/") + 10)
  hexId = hexId~left(hexId~pos("/") - 1)
  tag = .SHA256~new(x2c(hexId))~digest~lower~left(16)
  lines = .array~new
  lines~append("MODE" config~value("MODE")~upper)
  lines~append("FIXTURE_BEHAVIOUR" config~value("FIXTURE_BEHAVIOUR"))
  lines~append("STATE_DIR" config~value("STATE_DIR"))
  lines~append("OPERATION" task~operation)
  lines~append("MODEL" task~model)
  lines~append("GPU" engine["GPU"])
  lines~append("EXACT_MODEL" engine["EXACT"])
  lines~append("MAX_GPU_SECONDS" task~maxGpuSeconds)
  lines~append("MIN_VRAM_BYTES" task~minVramBytes)
  /* One session per request, named from a hash of the request ID. */
  lines~append("SESSION rexxgpu-" || tag)
  lines~append("NAMESPACE rg" || tag)
  params = task~parameters
  do key over params~allIndexes
    lines~append("PARAM" key params[key])
  end
  outputs = ""
  do name over task~outputs
    outputs = outputs name
  end
  lines~append("OUTPUTS" || outputs)
  inputs = task~inputs
  do name over inputs~allIndexes
    t = inputs[name]
    shape = t~shape
    lines~append("INPUT" name t~dtype shape[1] || "," || shape[2] name || ".txt")
    .GpuKitFiles~writeLines(jobDir || "/" || name || ".txt", t~payload)
  end
  .GpuKitFiles~writeLines(jobDir || "/request.txt", lines)

::method workerCommand
  use strict arg jobDir
  config = self~config
  return .GpuKitFiles~quote(config~value("WORKER_REXX")) .GpuKitFiles~quote(config~value("WORKER")) "run" .GpuKitFiles~quote(jobDir)

::method chargeFacts
  use strict arg outcome
  facts = .directory~new
  facts["CHARGED_SECONDS"] = "UNKNOWN"
  facts["CHARGE_SOURCE"] = "Colab bills compute units for session time; the library reports balance and rate, not a per-session charge (see COMPUTE_UNITS_BEFORE/AFTER, SESSION_SECONDS)"
  return facts

::method ledgerSeconds
  /* The owner's daily limit counts whole session seconds: that is what Colab spends. */
  use strict arg outcome
  return outcome["SESSION_SECONDS"]

::method onAbandon
  /* The worker is gone without an outcome (LOST, cancelled, budget kill):
     release its session and confirm the release. */
  use strict arg requestId, snap, jobDir
  if \.GpuKitFiles~exists(jobDir || "/session.txt") then do
    self~log~say(requestId "no Colab session was asked for: nothing to release")
    return
  end
  answer = self~control("release", jobDir)
  self~log~say(requestId "release of abandoned session" .GpuKitFiles~firstLine(jobDir || "/session.txt") || ": confirmed=" || self~field(answer, "CONFIRMED") self~field(answer, "DETAIL"))
