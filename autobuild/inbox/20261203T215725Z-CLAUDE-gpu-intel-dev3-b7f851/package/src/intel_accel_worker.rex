/* intel_accel_worker.rex - the device side of the ooRexx Intel AI accelerator provider.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_intel 0.1-dev3.
   Python bridge: Josep Maria Blasco's ooRexx/Python (python.cls), the estate's
   Python side. OpenVINO is driven from Rexx through it; there is no Python source.

   This runs as its own process, started detached by IntelAcceleratorProvider:
   a native crash in OpenVINO or a GPU/NPU driver kills this worker only, the
   job outlives the script that submitted it, and the time budget is enforced
   by killing this process. Needs ooRexx 5.3.0 r13704+ (the bridge does); the
   provider that starts it does not.

   Usage
     rexx intel_accel_worker.rex probe          key=value lines about OpenVINO devices
     rexx intel_accel_worker.rex run JOBDIR     run JOBDIR/request.txt

   JOBDIR files
     request.txt   provider -> worker   OPERATION, DEVICE, ACCELERATOR, PRECISION, PAD, CACHE_DIR, INPUT, OUTPUT
     A.f32 B.f32   provider -> worker   canonical little-endian FLOAT32 (application/x-rexx-gpu-tensor-le)
     progress.log  worker -> provider   relayed into oorexx_logging by the provider
     C.f32 C.txt   worker -> provider   output bytes and their decimal text, both verified by the provider
     outcome.txt   worker -> provider   written once, atomically

   For AMX the device profiler must name an AMX kernel, or the outcome is
   FAILED ACCELERATOR_NOT_ENGAGED: CPU work is never reported as accelerator work.
*/
parse arg mode jobDir
.local~worker.jobDir = jobDir~strip
signal on syntax name failed
select
  when mode == "probe" then call probe
  when mode == "run" then call runJob .local~worker.jobDir
  otherwise do
    say "usage: rexx intel_accel_worker.rex probe | run JOBDIR"
    exit 2
  end
end
exit 0

failed:
  say "intel_accel_worker: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  detail = condition("D")
  if co \== .nil then detail = co~message
  if .local~worker.jobDir \== "" then call outcomeFailed "WORKER_CONDITION", "rc" rc "line" sigl || ":" detail
  exit 1

/* ----------------------------------------------------------------------- */
probe:
  say "WORKER_VERSION=" || .IntelAccelWorker~module_version
  signal on syntax name noOpenVino
  ov = .py~import("openvino")
  signal on syntax name failed
  say "OPENVINO=" || ov~__version__
  core = ov~Core~new
  devices = ""
  do d over core~available_devices
    devices = devices d
  end
  devices = devices~strip
  say "DEVICES=" || devices~translate(",", " ")
  do d over devices~makeArray(" ")
    say "DEVICE." || d || ".NAME=" || .IntelAccelWorker~property(core, d, "FULL_DEVICE_NAME")
    caps = .IntelAccelWorker~property(core, d, "OPTIMIZATION_CAPABILITIES")
    say "DEVICE." || d || ".CAPS=" || caps~changeStr("'", "")~changeStr("[", "")~changeStr("]", "")~changeStr(" ", "")
    if d~left(3) == "GPU" then do
      say "DEVICE." || d || ".MEMORY=" || .IntelAccelWorker~property(core, d, "GPU_DEVICE_TOTAL_MEM_SIZE")
      say "DEVICE." || d || ".TYPE=" || .IntelAccelWorker~property(core, d, "DEVICE_TYPE")
    end
  end
  return
noOpenVino:
  say "intel_accel_worker: OpenVINO not importable rc=" || rc "line" sigl condition("C") condition("D")
  say "OPENVINO=MISSING"
  co = condition("O")
  if co \== .nil then say "OPENVINO_ERROR=" || co~message~translate("  ", "0d0a"x)
  return

/* ----------------------------------------------------------------------- */
runJob: procedure
  use strict arg jobDir
  started = time("R")
  call progress "worker" .IntelAccelWorker~module_version "pid" SysQueryProcess("PID") "started"
  request = .IntelAccelWorker~readRequest(jobDir)
  if request["OPERATION"] \== "matrix.matmul@1" then do
    call outcomeFailed "UNSUPPORTED_OPERATION", request["OPERATION"]
    return
  end
  np = .py~import("numpy")
  ov = .py~import("openvino")
  ops = .py~import("openvino.opset13")
  true = .py~eval("True")
  false = .py~eval("False")
  call progress "openvino" ov~__version__ "loaded through the ooRexx/Python bridge"
  shapes = .directory~new
  tensors = .directory~new
  do spec over request["INPUTS"]
    parse var spec name dtype shapeText file .
    if dtype \== "FLOAT32" then do
      call outcomeFailed "DTYPE_NOT_OFFERED", dtype
      return
    end
    parse var shapeText rows "," cols
    shapes[name] = .array~of(rows, cols)
    data = np~fromfile(jobDir || "/" || file, .py~kw("dtype", "<f4"))
    if data~size \= rows * cols then do
      call outcomeFailed "INPUT_COUNT", file "holds" data~size "values, shape" shapeText "needs" rows * cols
      return
    end
    tensors[name] = data~reshape(rows, cols)
  end
  m = shapes["A"][1]
  k = shapes["A"][2]
  n = shapes["B"][2]
  if shapes["B"][1] \= k then do
    call outcomeFailed "SHAPE", "A is" m || "x" || k "and B is" shapes["B"][1] || "x" || n
    return
  end
  call progress "inputs A" m || "x" || k "and B" k || "x" || n "read"
  pad = request["PAD"]
  pm = m
  pk = k
  pn = n
  a = tensors["A"]
  b = tensors["B"]
  if pad > 0 then do
    /* Zero padding leaves every real element of C exactly as it was (each
       extra product is 0*x); it only lets the matrix engine engage. */
    pm = .IntelAccelWorker~roundUp(m, pad)
    pk = .IntelAccelWorker~roundUp(k, pad)
    pn = .IntelAccelWorker~roundUp(n, pad)
    a = np~pad(a, .array~of(.array~of(0, pm - m), .array~of(0, pk - k)))
    b = np~pad(b, .array~of(.array~of(0, pk - k), .array~of(0, pn - n)))
    call progress "padded to" pm || "x" || pk "@" pk || "x" || pn "for the matrix engine"
  end
  core = ov~Core~new
  if request["CACHE_DIR"] \== "" then do
    cacheConfig = .py~dict~new
    cacheConfig["CACHE_DIR"] = request["CACHE_DIR"]
    core~set_property(cacheConfig)
  end
  pa = ops~parameter(.array~of(pm, pk), np~float32, .py~kw("name", "A"))
  pb = ops~parameter(.array~of(pk, pn), np~float32, .py~kw("name", "B"))
  product = ops~matmul(pa, pb, false, false)
  model = ov~Model~new(.py~list(.array~of(product)), .py~list(.array~of(pa, pb)), "rexx_gpu_matmul")
  device = request["DEVICE"]
  config = .py~dict~new
  config["PERF_COUNT"] = true
  /* The NPU computes FP16 by design and may not accept a precision hint. */
  if device~left(3) \== "NPU" then config["INFERENCE_PRECISION_HINT"] = request["PRECISION"]
  if device~left(3) == "GPU" then config["PERFORMANCE_HINT"] = "LATENCY"
  if device~left(3) == "NPU" then config["PERFORMANCE_HINT"] = "LATENCY"
  /* Which compiler builds the NPU graph (0.1-dev3). On Tom's PC the driver's
     compiler reports version 0 and rejects every graph
     (ZE_RESULT_ERROR_UNSUPPORTED_FEATURE); OpenVINO's own compiler works.
     Proven by bin/npu_diagnose.rex. */
  npuCompiler = ""
  if device~left(3) == "NPU" then do
    npuCompiler = request["NPU_COMPILER"]~upper
    driverCompiler = .IntelAccelWorker~property(core, device, "NPU_COMPILER_VERSION")
    if npuCompiler \== "DRIVER" & npuCompiler \== "PLUGIN" then do
      if driverCompiler == "0" | driverCompiler == "UNKNOWN" then npuCompiler = "PLUGIN"
      else npuCompiler = "DRIVER"
    end
    config["NPU_COMPILER_TYPE"] = npuCompiler
    call progress "NPU compiler" npuCompiler "(driver compiler version" driverCompiler || ")"
  end
  compiled = core~compile_model(model, device, config)
  call progress "compiled on" device "with INFERENCE_PRECISION_HINT=" || request["PRECISION"]
  /* The contract's tokens: f32 -> EXACT, f16 -> FP16, bf16 -> BF16. */
  hint = .IntelAccelWorker~compiledPrecision(compiled, device)
  select
    when hint == "f32" then actualPrecision = "EXACT"
    when hint == "f16" then actualPrecision = "FP16"
    when hint == "bf16" then actualPrecision = "BF16"
    otherwise actualPrecision = "UNKNOWN(" || hint || ")"
  end
  infer = compiled~create_infer_request
  feed = .py~dict~new
  feed["A"] = a
  feed["B"] = b
  ignore = infer~infer(feed)
  out = infer~get_output_tensor(0)~data
  c = np~ascontiguousarray(out[.py~slice(0, m), .py~slice(0, n)], .py~kw("dtype", "<f4"))
  call progress "inference done"
  /* Meter: what the device says it ran. */
  kernels = ""
  accelSeconds = 0
  accelNodes = 0
  engine = request["ACCELERATOR"]
  numeric digits 20
  do p over infer~get_profiling_info
    if p~status~name \== "EXECUTED" then iterate
    execType = p~exec_type~string
    if p~node_type == "MatMul" then if wordpos(execType, kernels) = 0 then kernels = kernels execType
    counted = .true
    if engine == "INTEL_AMX" then counted = execType~lower~pos("amx") > 0
    if counted then do
      accelSeconds = accelSeconds + p~real_time~total_seconds
      accelNodes = accelNodes + 1
    end
  end
  kernels = kernels~strip~translate(",", " ")
  if engine == "INTEL_AMX" then if accelNodes = 0 then do
    call outcomeFailed "ACCELERATOR_NOT_ENGAGED", "OpenVINO ran MatMul with" kernels || "; no AMX kernel ran, so this was CPU work and is not reported as accelerator work", "KERNEL=" || kernels
    return
  end
  if accelSeconds <= 0 then do
    call outcomeFailed "METER_ZERO", "the device profiler reported no time for the accelerator nodes", "KERNEL=" || kernels
    return
  end
  if \np~all(np~isfinite(c)) then do
    call outcomeFailed "NONFINITE_OUTPUT", "C holds inf or nan", "KERNEL=" || kernels
    return
  end
  /* Outputs: canonical bytes, and their decimal text (numpy's shortest repr). */
  binPath = jobDir || "/C.f32"
  c~tofile(binPath)
  text = .array~new
  do v over c~reshape(-1)~tolist
    text~append(.IntelAccelWorker~rexxNumber(v))
  end
  .IntelAccelWorker~writeLines(jobDir || "/C.txt", text)
  bytes = m * n * 4
  deviceName = .IntelAccelWorker~property(core, device, "FULL_DEVICE_NAME")
  if engine == "INTEL_AMX" then deviceName = deviceName "/ AMX tiles"
  meter = "openvino" ov~__version__ "profiling real_time;" accelNodes "node(s) on" device || "; kernels" kernels
  lines = .array~new
  lines~append("STATE=SUCCEEDED")
  lines~append("DEVICE=" || device)
  lines~append("DEVICE_NAME=" || deviceName)
  lines~append("ACCELERATOR=" || engine)
  lines~append("KERNEL=" || kernels)
  lines~append("ACTUAL_PRECISION=" || actualPrecision)
  lines~append("GPU_SECONDS=" || format(accelSeconds, , 9)~strip("T", "0")~strip("T", "."))
  lines~append("METER_SOURCE=" || meter)
  lines~append("WALL_SECONDS=" || format(time("E"), , 3))
  lines~append("PADDED_SHAPE=" || pm || "x" || pk || "@" || pk || "x" || pn)
  if npuCompiler \== "" then lines~append("NPU_COMPILER=" || npuCompiler)
  lines~append("OPENVINO_VERSION=" || ov~__version__)
  lines~append("WORKER_VERSION=" || .IntelAccelWorker~module_version)
  lines~append("PYTHON_BRIDGE=ooRexx/Python (Josep Maria Blasco) on Python" .py~import("sys")~version~word(1))
  lines~append("OUTPUT C FLOAT32" m || "," || n "C.txt C.f32" .IntelAccelWorker~sha256(binPath) bytes)
  call progress "committing outcome:" accelSeconds "s on" deviceName "(" || kernels || ")"
  .IntelAccelWorker~writeAtomic(jobDir || "/outcome.txt", lines)
  return

progress: procedure
  use strict arg text
  jobDir = .local~worker.jobDir
  if jobDir == "" then return
  s = .stream~new(jobDir || "/progress.log")
  ignore = s~open("WRITE APPEND")
  ignore = s~lineOut(date("S") time("N") text~translate("  ", "0d0a"x))
  ignore = s~close
  return

outcomeFailed: procedure
  use strict arg code, detail, extra = ""
  lines = .array~new
  lines~append("STATE=FAILED")
  lines~append("ERROR_CODE=" || code)
  lines~append("ERROR_DETAIL=" || detail~translate("  ", "0d0a"x))
  if extra \== "" then lines~append(extra)
  call progress "FAILED" code detail
  .IntelAccelWorker~writeAtomic(.local~worker.jobDir || "/outcome.txt", lines)
  return

/* ----------------------------------------------------------------------- */
::class IntelAccelWorker public
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-03"

::method property class
  use strict arg core, device, name
  signal on syntax name unknownProperty
  return core~get_property(device, name)~string~translate("  ", "0d0a"x)
unknownProperty:
  co = condition("O")
  say "intel_accel_worker: property" name "of" device "unavailable rc=" || rc "line" sigl condition("C") condition("D") co~message
  return "UNKNOWN"

::method compiledPrecision class
  /* What the compiled model says it computes in. The NPU plugin may not
     report it; its arithmetic is FP16 by design, so that is what it reports. */
  use strict arg compiled, device
  signal on syntax name noHint
  return compiled~get_property("INFERENCE_PRECISION_HINT")~get_type_name~string~lower
noHint:
  say "intel_accel_worker: compiled model reports no precision rc=" || rc "line" sigl condition("C") condition("D")
  if device~left(3) == "NPU" then return "f16"
  return "unknown"

::method readRequest class
  use strict arg jobDir
  request = .directory~new
  request["INPUTS"] = .array~new
  request["PAD"] = 0
  request["CACHE_DIR"] = ""
  request["NPU_COMPILER"] = "AUTO"
  s = .stream~new(jobDir || "/request.txt")
  if s~open("READ") \== "READY:" then raise syntax 88.900 array("cannot read" jobDir || "/request.txt")
  do line over s~arrayIn
    parse var line key rest
    if key == "" then iterate
    if key == "INPUT" then request["INPUTS"]~append(rest~strip)
    else request[key] = rest~strip
  end
  s~close
  return request

::method roundUp class
  use strict arg value, step
  if value <= step then return step
  return ((value + step - 1) % step) * step

::method rexxNumber class
  /* Python's repr of the float holding a FLOAT32, as a Rexx number: 19.0 -> 19, 1e-05 -> 1E-05. */
  use strict arg v
  v = v~string~upper
  if v~pos("E") = 0 then if v~pos(".") > 0 then v = v~strip("T", "0")~strip("T", ".")
  if v == "-0" then return "0"
  if v == "" then return "0"
  return v

::method sha256 class
  /* A claim only: the provider recomputes it with the estate's crypto package. */
  use strict arg path
  /* Hashed inside Python: bytes crossing into Rexx would become a string. */
  f = .py~open(path, "rb")
  digest = .py~import("hashlib")~file_digest(f, "sha256")~hexdigest
  f~close
  return digest

::method writeLines class
  use strict arg path, lines
  s = .stream~new(path)
  if s~open("WRITE REPLACE") \== "READY:" then raise syntax 88.900 array("cannot write" path)
  do line over lines
    ignore = s~lineOut(line)
  end
  s~close

::method writeAtomic class
  use strict arg path, lines
  self~writeLines(path || ".tmp", lines)
  ignore = .py~import("os")~replace(path || ".tmp", path)

::requires "python.cls"
