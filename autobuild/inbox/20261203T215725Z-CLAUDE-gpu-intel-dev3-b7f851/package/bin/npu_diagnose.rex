/* npu_diagnose.rex - why will OpenVINO not compile for this Intel accelerator?

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_intel 0.1-dev3.

   usage: rexx npu_diagnose.rex [DEVICE] [REPORT]
     DEVICE  OpenVINO device name, default NPU (CPU and GPU also work)
     REPORT  file to write the report to; it is always printed as well

   Read-only: compiles a ladder of small graphs, each on its own, and runs the
   ones that compile. Nothing is installed or changed; nothing outside REPORT
   is written. Needs ooRexx r13704+ with Josep Maria Blasco's ooRexx/Python
   bridge and OpenVINO importable in the bridge's Python.

   The ladder separates "the device compiles nothing" (driver / compiler
   mismatch) from "it compiles some graphs but not ours" (shape, inputs,
   config). Each line gives the case, COMPILE OK or FAIL, and for the cases
   that compile, INFER and the value expected and got.
*/
parse arg device reportPath .
if device == "" then device = "NPU"
.local~nd.lines = .array~new
signal on syntax name broken
call out "Architecture: Tom Dyer"
call out "Coding: Claude (Opus 5.5), oorexx_gpu_intel 0.1-dev3"
call out "Report written by: npu_diagnose.rex (no model wrote this text)"
call out ""
call out "host             " .IntelDiag~hostName
call out "observed at      " .DateTime~new~isoDate
call out "rexx             " .IntelDiag~rexxVersion
ov = .py~import("openvino")
ops = .py~import("openvino.opset13")
np = .py~import("numpy")
.local~nd.ov = ov
.local~nd.ops = ops
.local~nd.np = np
call out "openvino         " ov~get_version~string
core = ov~Core~new
.local~nd.core = core
found = ""
do d over core~available_devices
  found = found d~string
end
call out "devices          " found~strip
call out "device tested    " device
do name over .array~of("FULL_DEVICE_NAME", "DEVICE_ARCHITECTURE", "NPU_DRIVER_VERSION", "NPU_COMPILER_VERSION", "NPU_COMPILER_TYPE", "OPTIMIZATION_CAPABILITIES")
  call out left(name, 26) .IntelDiag~property(core, device, name)
end
call out ""
/* The ladder: simplest first. */
call case device, "add16", "Add f32 [1,16] + [1,16]", "add", 1, 16, 16, "f32", "", "2"
call case device, "mm16", "MatMul f32 [16,16] x [16,16], both inputs", "matmul", 16, 16, 16, "f32", "", "16"
call case device, "mm2", "MatMul f32 [2,2] x [2,2], both inputs (the canary's graph)", "matmul", 2, 2, 2, "f32", "", "2"
call case device, "mm16const", "MatMul f32 [16,16] x constant [16,16]", "matmulconst", 16, 16, 16, "f32", "", "16"
call case device, "mm16f16", "MatMul f16 [16,16] x [16,16]", "matmul", 16, 16, 16, "f16", "", "16"
call case device, "mm2cfg", "mm2 with the worker's config (PERF_COUNT, PERFORMANCE_HINT LATENCY)", "matmul", 2, 2, 2, "f32", "worker", "2"
if device~left(3) == "NPU" then call case device, "mm16plugin", "mm16 with NPU_COMPILER_TYPE PLUGIN (compiler inside OpenVINO, not the driver)", "matmul", 16, 16, 16, "f32", "plugin", "16"
call out ""
call out "read: if every case FAILs, the device's compiler (driver) rejects everything: driver and OpenVINO versions do not match."
call out "      if mm16 passes and mm2 fails, the shape is the problem: pad to 16 (PAD 16 in the worker)."
call out "      if mm2 passes and mm2cfg fails, the worker's config is the problem."
if reportPath \== "" then .IntelDiag~writeLines(reportPath, .local~nd.lines)
exit 0

broken:
  co = condition("O")
  detail = condition("D")
  if co \== .nil then detail = co~message
  call out "npu_diagnose: SYNTAX rc=" || rc "line" sigl || ":" detail
  if reportPath \== "" then .IntelDiag~writeLines(reportPath, .local~nd.lines)
  exit 3

out: procedure
  use strict arg text
  say text
  .local~nd.lines~append(text)
  return

case: procedure
  use strict arg device, tag, label, kind, m, k, n, dtype, configKind, expected
  call out "case" left(tag, 11) label
  answer = .IntelDiag~try(device, kind, m, k, n, dtype, configKind)
  if answer~left(10) == "COMPILE OK" then answer = answer "(expected" expected || ")"
  call out "     " left(tag, 11) answer
  return

::class IntelDiag public
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-03"

::method hostName class
  /* /proc files report size 0: read them with lineIn. */
  s = .stream~new("/proc/sys/kernel/hostname")
  if s~open("READ") \== "READY:" then return "unknown"
  name = s~lineIn
  s~close
  return name

::method rexxVersion class
  parse version v
  return v

::method property class
  use strict arg core, device, name
  signal on syntax name missing
  return core~get_property(device, name)~string
missing:
  return "(not reported)"

::method try class
  /* Build, compile and (if it compiles) run one graph. Never raises. */
  use strict arg device, kind, m, k, n, dtype, configKind
  ov = .local~nd.ov
  ops = .local~nd.ops
  np = .local~nd.np
  core = .local~nd.core
  stage = "build"
  signal on syntax name failed
  if dtype == "f16" then npType = np~float16
  else npType = np~float32
  ones = np~ones(.array~of(m, k), .py~kw("dtype", npType))
  pa = ops~parameter(.array~of(m, k), npType, .py~kw("name", "A"))
  select
    when kind == "add" then do
      pb = ops~parameter(.array~of(m, k), npType, .py~kw("name", "B"))
      node = ops~add(pa, pb)
      inputs = .array~of(pa, pb)
    end
    when kind == "matmulconst" then do
      pb = ops~constant(np~ones(.array~of(k, n), .py~kw("dtype", npType)))
      node = ops~matmul(pa, pb, .py~eval("False"), .py~eval("False"))
      inputs = .array~of(pa)
    end
    otherwise do
      pb = ops~parameter(.array~of(k, n), npType, .py~kw("name", "B"))
      node = ops~matmul(pa, pb, .py~eval("False"), .py~eval("False"))
      inputs = .array~of(pa, pb)
    end
  end
  model = ov~Model~new(.py~list(.array~of(node)), .py~list(inputs), "npu_diagnose_" || kind)
  config = .py~dict~new
  if configKind == "worker" then do
    config["PERF_COUNT"] = .py~eval("True")
    config["PERFORMANCE_HINT"] = "LATENCY"
  end
  if configKind == "plugin" then config["NPU_COMPILER_TYPE"] = "PLUGIN"
  stage = "compile"
  call time "R"
  compiled = core~compile_model(model, device, config)
  compileSeconds = format(time("E"), , 3)
  stage = "infer"
  request = compiled~create_infer_request
  feed = .py~dict~new
  feed["A"] = ones
  if inputs~items = 2 then feed["B"] = np~ones(.array~of(k, n), .py~kw("dtype", npType))
  if kind == "add" then feed["B"] = np~ones(.array~of(m, k), .py~kw("dtype", npType))
  ignore = request~infer(feed)
  first = request~get_output_tensor(0)~data~flatten~item(0)~string
  return "COMPILE OK (" || compileSeconds || "s)  INFER OK  first value" first
failed:
  co = condition("O")
  text = condition("D")
  if co \== .nil then text = co~message
  text = text~translate("  ", "0d0a"x)~space
  /* The useful part of an OpenVINO error is at its end. */
  if text~length > 400 then text = "..." || text~right(400)
  return stage~upper "FAIL" text

::method writeLines class
  use strict arg path, lines
  s = .stream~new(path)
  if s~open("WRITE REPLACE") \== "READY:" then return
  do line over lines
    ignore = s~lineOut(line)
  end
  s~close

::requires "python.cls"
