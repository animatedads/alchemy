/* test_intel.rex - live qualification of the Intel accelerator provider.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Contract under test: ChatGPT's Gpu.cls.

   usage: rexx test_intel.rex STATE_DIR [CRYPTO_BRIDGE]

   Runs real jobs on this machine's Intel engines through .Gpu. On a host
   with no usable engine the live sections are reported SKIPPED, not PASS.
*/
parse arg stateDir bridge
if stateDir == "" then do
  say "usage: rexx test_intel.rex STATE_DIR [CRYPTO_BRIDGE]"
  exit 2
end
signal on syntax name broken
.local~t.pass = 0
.local~t.fail = 0
.local~t.skip = 0
address system "rm -rf" "'" || stateDir || "'"
configPath = stateDir || ".conf"
lines = .array~of("state_dir" stateDir, "daily_limit_seconds 3600", "grace_seconds 60")
if bridge \== "" then lines~append("crypto_bridge" bridge)
s = .stream~new(configPath)
ignore = s~open("WRITE REPLACE")
do line over lines
  ignore = s~lineOut(line)
end
s~close
config = .IntelAccelConfig~new(configPath)
provider = .IntelAcceleratorProvider~new(config)
gpu = .Gpu~new(provider)
.local~t.journal = .GpuRequestJournal~new(stateDir)

/* 1 every class answers module_version and module_lastChanged */
do c over .array~of(.IntelAccelConfig, .IntelAcceleratorProbe, .IntelAcceleratorProvider)
  call check c~module_version == "0.1-dev5", c~id "module_version"
  call check c~module_lastChanged == "2026-12-05", c~id "module_lastChanged"
end
do c over .array~of(.GpuKitConfig, .GpuDetachedProvider, .GpuRequestJournal, .GpuFloat32, .GpuKitLog, .GpuKitFiles)
  call check c~module_version == "0.1-dev2", c~id "kit module_version"
  call check c~module_lastChanged == "2026-12-04", c~id "kit module_lastChanged"
end
call check provider~module_version == "0.1-dev5", "instance module_version"

/* 2 exact FLOAT32 encoding: ties to even, subnormals, signed zero */
cases = .array~of("0.1 cdcccc3d", "1 0000803f", "-2.5 000020c0", "3.4028234663852886E38 ffff7f7f", "1E-45 01000000", "16777217 0000804b", "16777219 0200804b", "0.30000000000000004 9a99993e", "-0 00000080", "1.17549435E-38 00008000", "7E-46 00000000", "8E-46 01000000", "123456.789 6520f147", "1.000000059604644775390625 0000803f", "1.0000000596046447753906251 0100803f", "0.99999997 ffff7f3f")
do case over cases
  parse var case value expected
  got = .GpuFloat32~encode(value)~c2x~lower
  call check got == expected, "encode" value "->" got "(Python/numpy reference" expected || ")"
  call check .GpuFloat32~agrees(value, expected~x2c), "decode agrees" value
end
call check .GpuFloat32~agrees("19", "00009841"x), "decode 19"
call check \.GpuFloat32~agrees("19.00001", "00009841"x), "decode rejects a different float"

/* 3 probe, capabilities, quota (non-allocating) */
seen = provider~probe~observe
caps = gpu~capabilities
call check caps["OPERATIONS"] == "matrix.matmul@1", "capabilities name matrix.matmul@1"
call check caps["EXECUTION_MODE"] == "LIVE", "capabilities LIVE"
call check caps~hasIndex("OBSERVED_AT") & caps~hasIndex("PROVENANCE"), "capabilities carry provenance"
q = gpu~quota
call check q["CHARGED_SECONDS"] == "0", "local hardware is not billed"
call check q["LIMIT_SECONDS"] == 3600, "owner limit from config"
say "INFO engines on this host:" seen["ENGINES"] "| tags" provider~probe~tags
haveAmx = wordpos("INTEL_AMX", seen["ENGINES"]) > 0
haveXe = wordpos("INTEL_XE", seen["ENGINES"]) > 0
haveNpu = wordpos("INTEL_NPU", seen["ENGINES"]) > 0

/* 3a openvino_path (0.1-dev4): the worker's OpenVINO, with no hand-set environment */
call check config~workerEnvironment == "", "no openvino_path: no environment prefix"
call check badOpenvinoPath(stateDir), "an openvino_path that is not a directory is refused at config time"
if seen["OPENVINO"] \== "MISSING" then do
  root = seen["OPENVINO_ROOT"]
  call check root \== .nil, "probe reports OPENVINO_ROOT:" root
  call check seen["OPENVINO_BUILD"] \== .nil, "probe reports OPENVINO_BUILD:" seen["OPENVINO_BUILD"]
  ovParent = .GpuKitFiles~directoryOf(root)
  pathConf = stateDir || "-ovpath.conf"
  .GpuKitFiles~writeLines(pathConf, .array~of("state_dir" stateDir || "-ovpath", "openvino_path" ovParent))
  pathConfig = .IntelAccelConfig~new(pathConf)
  call check pathConfig~workerEnvironment == "env '" || "PYTHONPATH=" || ovParent || "'" || '"${PYTHONPATH:+:$PYTHONPATH}"', "openvino_path becomes the worker's PYTHONPATH, keeping the caller's"
  pathSeen = .IntelAcceleratorProbe~new(pathConfig)~observe
  call check pathSeen["OPENVINO_ROOT"] == root, "the probe imports OpenVINO from openvino_path:" pathSeen["OPENVINO_ROOT"]
end
else call skip "openvino_path probe: OpenVINO is not importable here"

/* 3b detection is not qualification (0.1-dev4) */
probe = provider~probe
do e over seen["ENGINE_LIST"]
  call check probe~qualifiedAt(e["ENGINE"], e["PRECISIONS"]~word(1)) == "", e["ENGINE"] "detected, not yet qualified"
  call check caps["ENGINE." || e["ENGINE"] || ".QUALIFIED"] == "NONE", e["ENGINE"] "capabilities QUALIFIED NONE before a canary"
end

/* 4 refusals happen before dispatch and say why */
call refused gpu, provider, task("matrix.matmul@1", 2, 2, 2, "FLOAT64", "EXACT", "ANY"), "rq-float64", "DTYPE_NOT_OFFERED"
call refused gpu, provider, task("matrix.matmul@1", 2, 2, 2, "FLOAT32", "INT8", "ANY"), "rq-int8", "PRECISION_NOT_OFFERED"
call refused gpu, provider, task("matrix.matmul@1", 2, 2, 2, "FLOAT32", "BF16", "NVIDIA_T4"), "rq-t4", "MODEL_NOT_OFFERED"
call refused gpu, provider, task("matrix.add@1", 2, 2, 2, "FLOAT32", "BF16", "ANY"), "rq-op", "UNSUPPORTED_OPERATION"
if \haveXe then do
  job = refused(gpu, provider, task("matrix.matmul@1", 2, 2, 2, "FLOAT32", "EXACT", "ANY"), "rq-exact", "NO_ELIGIBLE_ACCELERATOR")
  if haveAmx then call check job~evidence["ERROR_DETAIL"]~pos("COMPUTE_PRECISION=BF16") > 0, "EXACT refusal tells the caller how to use AMX"
  call refused gpu, provider, task("matrix.matmul@1", 2, 2, 2, "FLOAT32", "BF16", "ANY_GPU"), "rq-anygpu", "NO_ELIGIBLE_ACCELERATOR"
end

if \haveAmx then do
  call skip "AMX live sections: this host has no AMX engine"
  signal finish
end

/* 5 the canary on AMX, through .Gpu */
canary = canaryTask("BF16")
job = gpu~submit(canary, "amx-canary-1")
job~wait(120)
call check job~state == "SUCCEEDED", "AMX canary SUCCEEDED (" || job~state job~evidence["ERROR_DETAIL"] || ")"
if job~state == "SUCCEEDED" then do
  ev = job~evidence
  call check job~result["C"]~payload~makeString("L", " ") == "19 22 43 50", "AMX canary C = 19 22 43 50"
  call check ev["DEVICE_KIND"] == "MATRIX_ENGINE", "AMX reports MATRIX_ENGINE, not GPU"
  call check ev["KERNEL"]~lower~pos("amx") > 0, "device profiler names an AMX kernel:" ev["KERNEL"]
  call check ev["ACTUAL_PRECISION"] == "BF16", "actual precision BF16"
  call check ev["GPU_SECONDS"] > 0 & ev["GPU_SECONDS"] <= 20, "measured accelerator seconds in budget:" ev["GPU_SECONDS"]
  call check ev["RECEIPT"]~left(14) == "LOCAL-VERIFIED", "verified local receipt"
  call check ev["STORAGE_FABRIC"]~left(9) == "NOT_BOUND", "Storage Fabric gap stated, not hidden"
  call check ev["PADDED_SHAPE"] == "16x16@16x16", "2x2 padded to engage AMX"
  /* 0.1-dev4: the blob cache is namespaced by runtime identity. */
  ns = ev["CACHE_NAMESPACE"]
  call check ns~length == 16 & ns~verify("0123456789abcdef") == 0, "evidence names the cache namespace:" ns
  call check ev["OPENVINO_BUILD"] == seen["OPENVINO_BUILD"], "evidence names the OpenVINO build:" ev["OPENVINO_BUILD"]
  nsFile = config~value("CACHE_DIR") || "/" || ns || "/NAMESPACE.txt"
  identity = ""
  if .GpuKitFiles~exists(nsFile) then identity = .GpuKitFiles~lines(nsFile)~makeString("L", "|")
  call check identity~pos("precision bf16") > 0 & identity~pos("openvino_build" ev["OPENVINO_BUILD"]) > 0, "NAMESPACE.txt records the identity:" identity
  /* What the canary does after a pass. */
  probe~recordQualified("INTEL_AMX", "BF16", ev, "amx-canary-1")
  call check probe~qualifiedAt("INTEL_AMX", "BF16") \== "", "a passed canary qualifies INTEL_AMX BF16"
  call check gpu~capabilities["ENGINE.INTEL_AMX.QUALIFIED"] == "BF16", "capabilities: INTEL_AMX QUALIFIED BF16"
  other = .directory~new
  other["OPENVINO_BUILD"] = "2025.0.0-other-build"
  other["DEVICE_NAME"] = ev["DEVICE_NAME"]
  probe~recordQualified("INTEL_AMX", "FP16", other, "amx-elsewhere")
  call check probe~qualifiedAt("INTEL_AMX", "FP16") == "", "a canary on another OpenVINO build does not qualify this one"
  /* 0.1-dev5: a later failed canary on this build revokes, a later pass restores. */
  probe~recordFailed("INTEL_AMX", "BF16", "amx-canary-2", "PRECISION_NOT_HONOURED detail")
  call check probe~qualifiedAt("INTEL_AMX", "BF16") == "", "a failed canary on this build revokes INTEL_AMX BF16"
  call check gpu~capabilities["ENGINE.INTEL_AMX.QUALIFIED"] == "NONE", "capabilities: QUALIFIED NONE after the failure"
  probe~recordQualified("INTEL_AMX", "BF16", ev, "amx-canary-3")
  reportText = probe~report~makeString("L", "|")
  call check reportText~pos("qualified        INTEL_AMX BF16 YES") > 0, "probe report: INTEL_AMX BF16 qualified"
  call check reportText~pos("detected         INTEL_AMX") > 0, "probe report lists detection apart"
end

/* 6 idempotent submit, conflicting task, restart and attach */
jobDir = .local~t.journal~jobDirectory("amx-canary-1")
pid1 = .GpuKitFiles~firstLine(jobDir || "/worker.pid")
again = gpu~submit(canary, "amx-canary-1")
call check again~state == "SUCCEEDED", "same ID + same task returns the existing result"
call check .GpuKitFiles~firstLine(jobDir || "/worker.pid") == pid1, "no second worker started"
call check raises(gpu, canaryTask("FP16"), "amx-canary-1"), "same ID + different task is refused"
call check .GpuKitFiles~firstLine(jobDir || "/worker.pid") == pid1, "refusal dispatched nothing"
fresh = .Gpu~new(.IntelAcceleratorProvider~new(.IntelAccelConfig~new(configPath)))
attached = fresh~attach(canary, "amx-canary-1")
call check attached~state == "SUCCEEDED", "a restarted provider attaches to the committed job"
call check attached~result["C"]~payload~makeString("L", " ") == "19 22 43 50", "attached result re-verified from its receipt"

/* 7 a real size against an ooRexx reference */
call matmulCheck gpu, 48, 40, 24, "amx-int-48x40x24", "INT"
call matmulCheck gpu, 33, 17, 9, "amx-dec-33x17x9", "DEC"

/* 8 integrity: tampered bytes, and text that is not the bytes */
call tamper provider, "amx-tamper-bytes", "BIN"
call tamper provider, "amx-tamper-text", "TXT"

/* 9 cancel while the worker starts */
t = canaryTask("BF16", "cancel")
snap = provider~submit(t, "amx-cancel-1")
snap = provider~cancel("amx-cancel-1", t)
call check wordpos(snap["STATE"], "CANCEL_REQUESTED SUCCEEDED") > 0, "cancel answers CANCEL_REQUESTED (or the race already committed)"
final = waitState(provider, t, "amx-cancel-1")
call check wordpos(final["STATE"], "CANCELLED SUCCEEDED") > 0, "cancel ends CANCELLED (or SUCCEEDED by the allowed race):" final["STATE"]
if final["STATE"] \== "SUCCEEDED" then call check \final~hasIndex("RESULT"), "a cancelled job has no result"

/* 10 a worker that dies is LOST, not FAILED and not resubmitted */
t = canaryTask("BF16", "lost")
snap = provider~submit(t, "amx-lost-1")
lostDir = .local~t.journal~jobDirectory("amx-lost-1")
pid = .GpuKitFiles~firstLine(lostDir || "/worker.pid")
address system "kill -KILL" pid "2>/dev/null"
call SysSleep 0.5
snap = provider~status("amx-lost-1", t, 10)
if .GpuKitFiles~exists(lostDir || "/outcome.txt") then call skip "LOST: the worker finished before it could be killed"
else do
  call check snap["STATE"] == "LOST", "killed worker is LOST:" snap["STATE"]
  lostJob = gpu~attach(t, "amx-lost-1")
  call check \lostJob~terminal, "LOST is not terminal for .Gpu"
  call check .GpuKitFiles~firstLine(lostDir || "/worker.pid") == pid, "LOST is not resubmitted"
end

/* 11 quota after work */
q = gpu~quota
call check q["CONSUMED_SECONDS"] > 0, "measured seconds reach the ledger:" q["CONSUMED_SECONDS"]
call check q["AVAILABLE_SECONDS"] < 3600, "available falls with use:" q["AVAILABLE_SECONDS"]

finish:
  say "RESULT" .local~t.pass "PASS," .local~t.fail "FAIL," .local~t.skip "SKIPPED"
  if .local~t.fail > 0 then exit 1
  exit 0

broken:
  say "test_intel: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then do line over co~traceback
    say "  " line
  end
  exit 3

/* --------------------------------------------------------------------- */
check: procedure
  use strict arg ok, label
  if ok then do
    .local~t.pass = .local~t.pass + 1
    say "PASS:" label
  end
  else do
    .local~t.fail = .local~t.fail + 1
    say "FAIL:" label
  end
  return

skip: procedure
  use strict arg label
  .local~t.skip = .local~t.skip + 1
  say "SKIPPED:" label
  return

task: procedure
  use strict arg op, m, k, n, dtype, precision, model, tag = ""
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new(dtype, .array~of(m, k), counting(m * k, 1))
  inputs["B"] = .GpuTensor~new(dtype, .array~of(k, n), counting(k * n, 2))
  params = .directory~new
  params["COMPUTE_PRECISION"] = precision
  if tag \== "" then params["TAG"] = tag
  return .GpuTask~new(op, inputs, .array~of("C"), 20, params, model)

counting: procedure
  use strict arg count, start
  values = .array~new
  do i = 1 to count
    values~append(start + i - 1)
  end
  return values

canaryTask: procedure
  use strict arg precision, tag = ""
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(1, 2, 3, 4))
  inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(5, 6, 7, 8))
  params = .directory~new
  params["COMPUTE_PRECISION"] = precision
  if tag \== "" then params["TAG"] = tag
  return .GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20, params)

refused: procedure
  use strict arg gpu, provider, t, id, code
  job = gpu~submit(t, id)
  ev = job~evidence
  call check job~state == "REJECTED", id "REJECTED before dispatch (" || ev["ERROR_CODE"] || ")"
  call check ev["ERROR_CODE"] == code, id "reason" code ":" ev["ERROR_DETAIL"]
  call check \.GpuKitFiles~exists(.local~t.journal~jobDirectory(id) || "/worker.pid"), id "started no worker"
  return job

badOpenvinoPath: procedure
  use strict arg stateDir
  path = stateDir || "-badov.conf"
  .GpuKitFiles~writeLines(path, .array~of("state_dir" stateDir || "-badov", "openvino_path /nonexistent/openvino-here"))
  signal on syntax name refusedPath
  ignore = .IntelAccelConfig~new(path)
  return .false
refusedPath:
  return condition("O")["MESSAGE"]~pos("is not a directory") > 0

raises: procedure
  use strict arg gpu, t, id
  signal on syntax name raised
  ignore = gpu~submit(t, id)
  return .false
raised:
  return .true

waitState: procedure
  use strict arg provider, t, id
  do 120
    snap = provider~status(id, t, 10)
    if wordpos(snap["STATE"], "SUCCEEDED FAILED CANCELLED REJECTED") > 0 then return snap
    call SysSleep 0.5
  end
  return snap

matmulCheck: procedure
  /* AMX BF16 against an exact ooRexx reference. INT uses small integers,
     exact in BF16 and in AMX's FP32 accumulators, so C must be exact.
     DEC uses decimals: the bound is BF16 input rounding, 2**-8 relative to
     sum |a||b| per element. */
  use strict arg gpu, m, k, n, id, kind
  numeric digits 30
  a = .array~new
  b = .array~new
  do i = 1 to m * k
    if kind == "INT" then a~append((i * 7) // 8)
    else a~append(format(((i * 37) // 200 - 100) / 30, , 6))
  end
  do i = 1 to k * n
    if kind == "INT" then b~append((i * 5) // 8)
    else b~append(format(((i * 53) // 300 - 150) / 70, , 6))
  end
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(m, k), a)
  inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(k, n), b)
  params = .directory~new
  params["COMPUTE_PRECISION"] = "BF16"
  job = gpu~submit(.GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20, params, "INTEL_AMX"), id)
  job~wait(120)
  call check job~state == "SUCCEEDED", id "SUCCEEDED (" || job~state job~evidence["ERROR_DETAIL"] || ")"
  if job~state \== "SUCCEEDED" then return
  c = job~result["C"]~payload
  worst = 0
  within = .true
  do i = 1 to m
    do j = 1 to n
      exact = 0
      scale = 0
      do p = 1 to k
        x = a[(i - 1) * k + p]
        y = b[(p - 1) * n + j]
        exact = exact + x * y
        scale = scale + abs(x) * abs(y)
      end
      err = abs(c[(i - 1) * n + j] - exact)
      if err > worst then worst = err
      if kind == "INT" then do
        if err \= 0 then within = .false
      end
      else if err > scale * 2 ** -7 then within = .false
    end
  end
  call check within, id "matches the ooRexx reference (worst abs error" worst || ")"
  call check job~evidence["KERNEL"]~lower~pos("amx") > 0, id "ran on AMX:" job~evidence["KERNEL"]
  return

tamper: procedure
  use strict arg provider, id, what
  t = canaryTask("BF16", id)
  snap = provider~submit(t, id)
  /* Wait for the worker's outcome file, then change the output before the provider reads it. */
  jobDir = .local~t.journal~jobDirectory(id)
  do 240
    if .GpuKitFiles~exists(jobDir || "/outcome.txt") then leave
    call SysSleep 0.25
  end
  if what == "BIN" then do
    data = .GpuKitFiles~readBytes(jobDir || "/C.f32")
    data = data~overlay("00"x, 3)
    .GpuKitFiles~writeText(jobDir || "/C.f32", data)
  end
  else do
    lines = .GpuKitFiles~lines(jobDir || "/C.txt")
    lines[2] = "23"
    .GpuKitFiles~writeLines(jobDir || "/C.txt", lines)
  end
  snap = provider~status(id, t, 10)
  call check snap["STATE"] == "FAILED", id "tampered" what "is FAILED:" snap["STATE"]
  call check snap["ERROR_CODE"] == "OUTPUT_INTEGRITY", id "reason OUTPUT_INTEGRITY:" snap["ERROR_DETAIL"]
  call check \snap~hasIndex("RESULT"), id "carries no result"
  return

::requires "Gpu.cls"
::requires "IntelAccelerator.cls"
