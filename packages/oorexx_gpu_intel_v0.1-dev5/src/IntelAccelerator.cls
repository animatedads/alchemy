/* IntelAccelerator.cls - Intel AI accelerator provider for rexx-gpu (oorexx_gpu).

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Contract: ChatGPT (Gpu.cls).
   Package oorexx_gpu_intel 0.1-dev5 (on oorexx_gpu_provider_kit 0.1-dev2), lane rexx-gpu-intel.

   0.1-dev5 (after the 0.1-dev4 live run on Tom's PC, REQ-00008079):
     cache precision  a GPU model loaded from the blob cache does not report its
                      precision; the worker accepts it only when a cold compile
                      of the same shape and precision was verified in the same
                      namespace (PRECISION_SOURCE CACHE_VERIFIED).
     failed canary    revokes qualification: the newest canary result for an
                      engine and precision on this OpenVINO build decides.

   0.1-dev4 (after the first live Arc GPU run on Tom's PC, 4 Dec 2026):
     openvino_path    config key: the OpenVINO install the worker imports, put
                      first on the worker's PYTHONPATH, so a placed job needs no
                      hand-set environment. Reported as OPENVINO_ROOT.
     cache namespace  the worker keeps one blob cache per runtime identity (see
                      intel_accel_worker.rex); a changed runtime never reuses one.
     qualified        an engine and precision count as qualified only after a
                      passed canary on the same OpenVINO build; detection and
                      qualification are reported apart (probe report,
                      capabilities ENGINE.x.QUALIFIED).

   An ordinary ooRexx script gives .Gpu a GpuTask. This provider decides by
   itself which Intel engine on this machine can do it, and refuses, with the
   reason, when none can:

     INTEL_XE   Intel Xe / Arc GPU     DEVICE_KIND GPU            EXACT (FP32), FP16
     INTEL_NPU  Intel NPU ("AI Boost") DEVICE_KIND NPU            FP16
     INTEL_AMX  AMX tiles in Xeon cores DEVICE_KIND MATRIX_ENGINE BF16 (FP16 with amx_fp16)

   Plain CPU work is never reported as accelerator work. For AMX the device
   profiler must name an AMX kernel, or the job FAILS (ACCELERATOR_NOT_ENGAGED).

   The device work runs in a separate ooRexx process (intel_accel_worker.rex)
   that drives OpenVINO through Josep Maria Blasco's ooRexx/Python bridge. That
   worker needs ooRexx r13704+; this file does not, and runs on r13196.

   Classes
     IntelAccelConfig            subclass GpuKitConfig: one plain config file, no environment variables
     IntelAcceleratorProbe       what this machine has: CPU flags, /dev/accel, /dev/dri, OpenVINO
     IntelAcceleratorProvider    subclass GpuDetachedProvider: choose the engine, write the job,
                                 start intel_accel_worker.rex; the lifecycle (journal, status,
                                 cancel, verification, ledger, log) is the shared kit's
*/

::requires "GpuProviderKit.cls"

/* ------------------------------------------------------------------------ */
::class IntelAccelConfig public subclass GpuKitConfig
::method module_version class
  return "0.1-dev5"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-05"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  use strict arg path = "", stateDir = ""
  defaults = .directory~new
  defaults["STATE_DIR"] = "/var/tmp/rexx-gpu-intel"
  defaults["WORKER"] = .GpuKitFiles~directoryOf(.context~package~name) || "/intel_accel_worker.rex"
  defaults["CACHE_DIR"] = ""
  /* The OpenVINO install for the worker (0.1-dev4): a directory that holds the
     openvino package, put first on the worker's PYTHONPATH. "" = the
     worker Python's own. */
  defaults["OPENVINO_PATH"] = ""
  /* NPU compiler: AUTO uses the driver's compiler when it reports a version,
     otherwise OpenVINO's own (PLUGIN). DRIVER or PLUGIN forces one. 0.1-dev3. */
  defaults["NPU_COMPILER"] = "AUTO"
  defaults["LOG_NAME"] = "intel-accel"
  self~init:super(path, stateDir, defaults)
  ovPath = self~value("OPENVINO_PATH")
  if ovPath \== "" then if \.GpuKitFiles~isDirectory(ovPath) then raise syntax 88.900 array("openvino_path" ovPath "is not a directory")

::method workerEnvironment
  /* The env prefix that puts openvino_path first on the worker's PYTHONPATH,
     keeping whatever PYTHONPATH the caller already had; "" when unset. */
  use strict arg
  ovPath = self~value("OPENVINO_PATH")
  if ovPath == "" then return ""
  return "env" .GpuKitFiles~quote("PYTHONPATH=" || ovPath) || '"${PYTHONPATH:+:$PYTHONPATH}"'

/* ------------------------------------------------------------------------ */
::class IntelAcceleratorProbe public
::method module_version class
  return "0.1-dev5"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-05"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose config observation
  use strict arg config
  observation = .nil

::method observe
  /* Non-allocating. Reads the machine and asks OpenVINO for its devices.
     Returns a Directory; ENGINES holds the engine names that can be used. */
  expose config observation
  use strict arg refresh = .false
  if observation \== .nil then if \refresh then return observation
  seen = .directory~new
  seen["OBSERVED_AT"] = .GpuKitFiles~stamp
  seen["HOST"] = .GpuKitFiles~hostname
  flags = ""
  model = "UNKNOWN"
  if .GpuKitFiles~exists("/proc/cpuinfo") then do line over .GpuKitFiles~lines("/proc/cpuinfo")
    parse var line key ":" rest
    key = key~strip
    if key == "flags" then if flags == "" then flags = rest~strip
    if key == "model name" then if model == "UNKNOWN" then model = rest~strip
  end
  seen["CPU_MODEL"] = model
  cpuAccel = ""
  do flag over .array~of("amx_tile", "amx_bf16", "amx_int8", "amx_fp16", "avx512_vnni", "avx512_bf16", "avx512_fp16", "avx_vnni", "avx_vnni_int8")
    if wordpos(flag, flags) > 0 then cpuAccel = cpuAccel flag
  end
  seen["CPU_ACCEL_FLAGS"] = cpuAccel~strip
  seen["NPU_NODES"] = self~deviceNodes("/sys/class/accel", "accel")
  seen["DRI_NODES"] = self~deviceNodes("/sys/class/drm", "renderD")
  /* OpenVINO's own view of the devices. */
  output = .array~new
  errors = .array~new
  command = (config~workerEnvironment .GpuKitFiles~quote(config~value("WORKER_REXX")) .GpuKitFiles~quote(config~value("WORKER")) "probe")~strip
  address system command with output using (output) error using (errors)
  seen["OPENVINO"] = "MISSING"
  seen["DEVICES"] = ""
  do line over output
    parse var line key "=" rest
    if key \== "" then seen[key] = rest
  end
  if seen["OPENVINO"] == "MISSING" then do
    if errors~items > 0 then seen["OPENVINO_ERROR"] = errors[errors~last]
  end
  devices = seen["DEVICES"]~translate(" ", ",")
  /* Engines. */
  engines = .array~new
  if wordpos("amx_tile", cpuAccel) > 0 then if wordpos("amx_bf16", cpuAccel) > 0 then if wordpos("CPU", devices) > 0 then do
    precisions = "BF16"
    if wordpos("amx_fp16", cpuAccel) > 0 then precisions = precisions "FP16"
    engines~append(self~engine("INTEL_AMX", "CPU", "MATRIX_ENGINE", model "(AMX tiles)", precisions, 16, "0"))
  end
  do device over devices~makeArray(" ")
    if device~left(3) == "GPU" then do
      name = seen["DEVICE." || device || ".NAME"]
      if name == .nil then name = device
      if pos("INTEL", name~upper) > 0 then do
        memory = seen["DEVICE." || device || ".MEMORY"]
        if memory == .nil then memory = "UNKNOWN"
        engines~append(self~engine("INTEL_XE", device, "GPU", name, "EXACT FP16", 0, memory))
      end
    end
    if device~left(3) == "NPU" then do
      name = seen["DEVICE." || device || ".NAME"]
      if name == .nil then name = device
      engines~append(self~engine("INTEL_NPU", device, "NPU", name, "FP16", 0, "0"))
    end
  end
  seen["ENGINE_LIST"] = engines
  names = ""
  do e over engines
    names = names e["ENGINE"]
  end
  seen["ENGINES"] = names~strip
  observation = seen
  return seen

::method engine
  use strict arg engineName, device, kind, name, precisions, pad, memory
  e = .directory~new
  e["ENGINE"] = engineName
  e["DEVICE"] = device
  e["KIND"] = kind
  e["NAME"] = name
  e["PRECISIONS"] = precisions
  e["PAD"] = pad
  e["MEMORY"] = memory
  return e

::method deviceNodes
  /* Names under a sysfs class directory, each with its kernel driver. */
  use strict arg base, prefix
  found = ""
  if \.GpuKitFiles~isDirectory(base) then return found
  call SysFileTree base || "/" || prefix || "*", "nodes.", "DO"
  do i = 1 to nodes.0
    node = nodes.i~strip
    driver = .GpuKitFiles~linkName(node || "/device/driver")
    found = found (node~substr(node~lastPos("/") + 1) || ":" || driver)
  end
  return found~strip

::method qualificationFile
  expose config
  use strict arg
  return config~value("STATE_DIR") || "/qualified.txt"

::method recordQualified
  /* A passed canary: ENGINE PRECISION build=OPENVINO_BUILD at=STAMP request=ID device=NAME.
     Appended; the newest line for an engine and precision wins. */
  use strict arg engineName, precision, evidence, requestId
  build = evidence["OPENVINO_BUILD"]
  if build == .nil then build = "UNKNOWN"
  line = engineName precision "build=" || build "at=" || .GpuKitFiles~stamp "request=" || requestId "device=" || evidence["DEVICE_NAME"]
  self~appendQualification(line)

::method recordFailed
  /* A failed canary (0.1-dev5): ENGINE PRECISION result=FAIL build=... It
     revokes an earlier pass on the same build, because the newest line wins. */
  use strict arg engineName, precision, requestId, reason
  build = self~observe["OPENVINO_BUILD"]
  if build == .nil then build = "UNKNOWN"
  line = engineName precision "result=FAIL build=" || build "at=" || .GpuKitFiles~stamp "request=" || requestId "reason=" || reason~word(1)
  self~appendQualification(line)

::method appendQualification
  use strict arg line
  s = .stream~new(self~qualificationFile)
  if s~open("WRITE APPEND") \== "READY:" then raise syntax 88.900 array("cannot write" self~qualificationFile)
  ignore = s~lineOut(line)
  s~close

::method qualifiedAt
  /* When ENGINE PRECISION last passed a canary on the OpenVINO build the probe
     sees now; "" if never, only on another build, or if the newest canary on
     this build failed (0.1-dev5). */
  use strict arg engineName, precision
  seen = self~observe
  current = seen["OPENVINO_BUILD"]
  if current == .nil then return ""
  if \.GpuKitFiles~exists(self~qualificationFile) then return ""
  at = ""
  do line over .GpuKitFiles~lines(self~qualificationFile)
    parse var line e p . "build=" build "at=" stamp .
    if e \== engineName | p \== precision then iterate
    if build~strip \== current then iterate
    if line~pos(" result=FAIL ") > 0 then at = ""
    else at = stamp
  end
  return at

::method tags
  /* For node.selftest and Job-to-Node: accel=INTEL_AMX,INTEL_NPU or accel=none. */
  use strict arg
  names = self~observe["ENGINES"]
  if names == "" then return "accel=none"
  return "accel=" || names~translate(",", " ")

::method report
  /* Lines for a person or a mailbox reply. */
  use strict arg
  seen = self~observe
  lines = .array~new
  lines~append("host            " seen["HOST"])
  lines~append("observed at     " seen["OBSERVED_AT"])
  lines~append("cpu             " seen["CPU_MODEL"])
  lines~append("cpu accel flags " seen["CPU_ACCEL_FLAGS"])
  lines~append("npu nodes       " seen["NPU_NODES"])
  lines~append("dri nodes       " seen["DRI_NODES"])
  lines~append("openvino        " seen["OPENVINO"])
  if seen~hasIndex("OPENVINO_BUILD") then lines~append("openvino build  " seen["OPENVINO_BUILD"])
  if seen~hasIndex("OPENVINO_ROOT") then lines~append("openvino root   " seen["OPENVINO_ROOT"])
  if seen~hasIndex("OPENVINO_ERROR") then lines~append("openvino error  " seen["OPENVINO_ERROR"])
  lines~append("devices         " seen["DEVICES"])
  do e over seen["ENGINE_LIST"]
    lines~append("detected        " e["ENGINE"] "kind" e["KIND"] "device" e["DEVICE"] "precisions" e["PRECISIONS"]~translate(",", " ") "name" e["NAME"])
  end
  if seen["ENGINES"] == "" then lines~append("detected         none usable")
  do e over seen["ENGINE_LIST"]
    do precision over e["PRECISIONS"]~makeArray(" ")
      at = self~qualifiedAt(e["ENGINE"], precision)
      if at == "" then lines~append("qualified       " e["ENGINE"] precision "NO (no passed canary on this OpenVINO build, or the newest one failed)")
      else lines~append("qualified       " e["ENGINE"] precision "YES, canary passed" at)
    end
  end
  lines~append("tags            " self~tags)
  return lines

/* ------------------------------------------------------------------------ */
::class IntelAcceleratorProvider public subclass GpuDetachedProvider
::method module_version class
  return "0.1-dev5"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-05"
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose probe
  use strict arg config
  if \config~isA(.IntelAccelConfig) then raise syntax 88.900 array("IntelAcceleratorProvider needs an IntelAccelConfig")
  probe = .IntelAcceleratorProbe~new(config)
  self~init:super(config)

::method probe
  expose probe
  use strict arg
  return probe

::method capabilities
  expose probe
  use strict arg
  config = self~config
  seen = probe~observe
  caps = .directory~new
  caps["PROVIDER"] = config~value("PROVIDER_ID")
  caps["EXECUTION_MODE"] = "LIVE"
  caps["OPERATIONS"] = "matrix.matmul@1"
  caps["DTYPES"] = "FLOAT32"
  caps["PRECISIONS"] = "EXACT BF16 FP16 (per engine; see ENGINE.*)"
  caps["ENGINES"] = seen["ENGINES"]
  do e over seen["ENGINE_LIST"]
    stem = "ENGINE." || e["ENGINE"] || "."
    caps[stem || "KIND"] = e["KIND"]
    caps[stem || "DEVICE"] = e["DEVICE"]
    caps[stem || "NAME"] = e["NAME"]
    caps[stem || "PRECISIONS"] = e["PRECISIONS"]
    caps[stem || "MEMORY_BYTES"] = e["MEMORY"]
    qualified = ""
    do precision over e["PRECISIONS"]~makeArray(" ")
      if probe~qualifiedAt(e["ENGINE"], precision) \== "" then qualified = qualified precision
    end
    if qualified == "" then qualified = "NONE"
    caps[stem || "QUALIFIED"] = qualified~strip
  end
  caps["CPU_ACCEL_FLAGS"] = seen["CPU_ACCEL_FLAGS"]
  caps["OPENVINO"] = seen["OPENVINO"]
  if seen~hasIndex("OPENVINO_BUILD") then caps["OPENVINO_BUILD"] = seen["OPENVINO_BUILD"]
  if seen~hasIndex("OPENVINO_ROOT") then caps["OPENVINO_ROOT"] = seen["OPENVINO_ROOT"]
  caps["QUALIFICATION"] = "ENGINE.x.QUALIFIED: precisions with a passed canary on this OpenVINO build (" || probe~qualificationFile || "); ENGINES lists what is detected"
  caps["PROVENANCE"] = "/proc/cpuinfo flags, /sys/class/accel, /sys/class/drm, OpenVINO available_devices"
  caps["OBSERVED_AT"] = seen["OBSERVED_AT"]
  caps["EXPIRES_AT"] = "on hardware or driver change; re-probe with probe~observe(.true)"
  caps["ARTIFACT_INPUTS"] = "UNKNOWN (Storage Fabric not bound in 0.1-dev1)"
  caps["TAGS"] = probe~tags
  caps["RECEIPT_HASH"] = self~hashPath
  return caps

::method quota
  /* Local hardware: nobody bills it. Consumption is the measured accelerator
     seconds of committed jobs; the limit is the owner's, from the config. */
  use strict arg
  config = self~config
  journal = self~journal
  today = date("S")
  consumed = journal~consumedOn(today)
  reserved = journal~reservedSeconds
  limit = config~value("DAILY_LIMIT_SECONDS")
  q = .directory~new
  q["SOURCE"] = "local-hardware ledger" config~value("STATE_DIR") || "/ledger.txt; owner-operated, no provider billing"
  q["OBSERVED_AT"] = .GpuKitFiles~stamp
  q["PERIOD_START"] = today~left(4) || "-" || today~substr(5, 2) || "-" || today~right(2) || "T00:00:00"
  q["PERIOD_END"] = today~left(4) || "-" || today~substr(5, 2) || "-" || today~right(2) || "T23:59:59"
  q["LIMIT_SECONDS"] = limit
  q["RESERVED_SECONDS"] = reserved
  q["CONSUMED_SECONDS"] = consumed
  q["CHARGED_SECONDS"] = "0"
  if limit == "UNKNOWN" then q["AVAILABLE_SECONDS"] = "UNKNOWN"
  else q["AVAILABLE_SECONDS"] = max(0, limit - consumed - reserved)
  return q

::method choose
  /* Hard eligibility, then the first engine that fits. Returns a Directory
     with ENGINE and PRECISION, or ERROR_CODE and ERROR_DETAIL. */
  expose probe
  use strict arg task
  answer = .directory~new
  if task~operation \== "matrix.matmul@1" then return self~refuse(answer, "UNSUPPORTED_OPERATION", task~operation "is not offered; this provider offers matrix.matmul@1")
  inputs = task~inputs
  outputs = task~outputs
  if inputs~items \= 2 then return self~refuse(answer, "SIGNATURE", "matrix.matmul@1 takes exactly inputs A and B")
  if \inputs~hasIndex("A") then return self~refuse(answer, "SIGNATURE", "input A is missing")
  if \inputs~hasIndex("B") then return self~refuse(answer, "SIGNATURE", "input B is missing")
  if outputs~items \= 1 then return self~refuse(answer, "SIGNATURE", "matrix.matmul@1 has exactly one output, C")
  if outputs[1] \== "C" then return self~refuse(answer, "SIGNATURE", "matrix.matmul@1 has exactly one output, C")
  a = inputs["A"]
  b = inputs["B"]
  if a~isA(.GpuArtifact) then return self~refuse(answer, "ARTIFACT_STORAGE_UNBOUND", "artifact inputs need Storage Fabric, not bound in 0.1-dev1; pass an inline GpuTensor")
  if b~isA(.GpuArtifact) then return self~refuse(answer, "ARTIFACT_STORAGE_UNBOUND", "artifact inputs need Storage Fabric, not bound in 0.1-dev1; pass an inline GpuTensor")
  if \a~payload~isA(.Array) then return self~refuse(answer, "ARTIFACT_STORAGE_UNBOUND", "artifact-backed tensors need Storage Fabric, not bound in 0.1-dev1")
  if \b~payload~isA(.Array) then return self~refuse(answer, "ARTIFACT_STORAGE_UNBOUND", "artifact-backed tensors need Storage Fabric, not bound in 0.1-dev1")
  if a~dtype \== b~dtype then return self~refuse(answer, "SIGNATURE", "A and B must have the same dtype")
  if a~dtype \== "FLOAT32" then return self~refuse(answer, "DTYPE_NOT_OFFERED", a~dtype "matmul is not offered by an Intel accelerator through OpenVINO; FLOAT32 is")
  sa = a~shape
  sb = b~shape
  if sa~items \= 2 then return self~refuse(answer, "SIGNATURE", "A must be rank 2")
  if sb~items \= 2 then return self~refuse(answer, "SIGNATURE", "B must be rank 2")
  if sa[2] \= sb[1] then return self~refuse(answer, "SIGNATURE", "A is" sa[1] || "x" || sa[2] "and B is" sb[1] || "x" || sb[2] || "; A.cols must equal B.rows")
  if sa[1] = 0 then return self~refuse(answer, "SIGNATURE", "zero-length axis: nothing for an accelerator to do")
  if sa[2] = 0 then return self~refuse(answer, "SIGNATURE", "zero-length axis: nothing for an accelerator to do")
  if sb[2] = 0 then return self~refuse(answer, "SIGNATURE", "zero-length axis: nothing for an accelerator to do")
  params = task~parameters
  precision = "EXACT"
  if params~hasIndex("COMPUTE_PRECISION") then precision = params["COMPUTE_PRECISION"]~upper
  if wordpos(precision, "EXACT BF16 FP16 INT8") = 0 then return self~refuse(answer, "PRECISION", "COMPUTE_PRECISION must be EXACT, BF16, FP16 or INT8, not" precision)
  if precision == "INT8" then return self~refuse(answer, "PRECISION_NOT_OFFERED", "INT8 needs a quantised operation; matrix.matmul@1 on FLOAT32 is offered at EXACT, BF16 or FP16")
  model = task~model~upper
  wanted = ""
  select
    when model == "ANY" then wanted = "INTEL_XE INTEL_AMX INTEL_NPU"
    when model == "ANY_GPU" then wanted = "INTEL_XE"
    when model == "INTEL_GPU" then wanted = "INTEL_XE"
    when wordpos(model, "INTEL_XE INTEL_AMX INTEL_NPU") > 0 then wanted = model
    otherwise return self~refuse(answer, "MODEL_NOT_OFFERED", task~model "is not an Intel engine; use ANY, ANY_GPU, INTEL_XE, INTEL_AMX or INTEL_NPU")
  end
  seen = probe~observe
  have = ""
  do e over seen["ENGINE_LIST"]
    have = have e["ENGINE"] || "(" || e["PRECISIONS"]~translate(",", " ") || ")"
    if wordpos(e["ENGINE"], wanted) = 0 then iterate
    if wordpos(precision, e["PRECISIONS"]) = 0 then iterate
    if task~minVramBytes > 0 then do
      if e["KIND"] \== "GPU" then iterate
      if e["MEMORY"] == "UNKNOWN" then iterate
      if e["MEMORY"] < task~minVramBytes then iterate
    end
    answer["ENGINE"] = e
    answer["PRECISION"] = precision
    return answer
  end
  if have == "" then have = " none"
  hint = ""
  if precision == "EXACT" then if wordpos("INTEL_AMX", seen["ENGINES"]) > 0 then hint = "; FLOAT32 EXACT needs an Intel GPU, AMX computes BF16: set COMPUTE_PRECISION=BF16 to use it"
  if precision == "EXACT" then if wordpos("INTEL_NPU", seen["ENGINES"]) > 0 then hint = hint || "; the NPU computes FP16: set COMPUTE_PRECISION=FP16 to use it"
  return self~refuse(answer, "NO_ELIGIBLE_ACCELERATOR", "no engine on" seen["HOST"] "does" precision "for model" task~model || ". This host has:" || have || hint)

::method writeJob
  use strict arg task, choice, jobDir
  config = self~config
  engine = choice["ENGINE"]
  precision = choice["PRECISION"]
  inputs = task~inputs
  lines = .array~new
  lines~append("OPERATION" task~operation)
  lines~append("DEVICE" engine["DEVICE"])
  lines~append("ACCELERATOR" engine["ENGINE"])
  select
    when precision == "EXACT" then hint = "f32"
    when precision == "BF16" then hint = "bf16"
    otherwise hint = "f16"
  end
  lines~append("PRECISION" hint)
  lines~append("PAD" engine["PAD"])
  lines~append("MAX_SECONDS" task~maxGpuSeconds)
  lines~append("CACHE_DIR" config~value("CACHE_DIR"))
  lines~append("NPU_COMPILER" config~value("NPU_COMPILER")~upper)
  do name over .array~of("A", "B")
    t = inputs[name]
    shape = t~shape
    lines~append("INPUT" name t~dtype shape[1] || "," || shape[2] name || ".f32")
    .GpuKitFiles~writeText(jobDir || "/" || name || ".f32", .GpuFloat32~encodeAll(t~payload))
  end
  lines~append("OUTPUT C")
  .GpuKitFiles~writeLines(jobDir || "/request.txt", lines)

::method workerCommand
  use strict arg jobDir
  config = self~config
  return (config~workerEnvironment .GpuKitFiles~quote(config~value("WORKER_REXX")) .GpuKitFiles~quote(config~value("WORKER")) "run" .GpuKitFiles~quote(jobDir))~strip

::method chargeFacts
  /* Local hardware: nobody bills it. */
  use strict arg outcome
  facts = .directory~new
  facts["CHARGED_SECONDS"] = "0"
  facts["CHARGE_SOURCE"] = "local hardware, owner-operated: no provider billing"
  return facts

::method ledgerSeconds
  /* The owner's daily limit counts measured accelerator seconds. */
  use strict arg outcome
  return outcome["GPU_SECONDS"]

