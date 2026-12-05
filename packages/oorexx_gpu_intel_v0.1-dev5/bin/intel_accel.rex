/* intel_accel.rex - look at, and prove, this machine's Intel AI accelerator.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Contract: ChatGPT (Gpu.cls).
   Package oorexx_gpu_intel 0.1-dev5.

   rexx intel_accel.rex probe  [CONFIG]          read-only: what the machine has
   rexx intel_accel.rex canary REPORT [CONFIG]   run the canary on every Intel engine found,
                                                 through .Gpu, and write REPORT

   CONFIG is an optional plain config file (see README). Without one the state
   goes to /var/tmp/rexx-gpu-intel. Nothing outside the state directory and
   REPORT is written.
*/
parse arg verb rest
signal on syntax name broken
select
  when verb == "probe" then do
    parse var rest configPath .
    provider = .IntelAcceleratorProvider~new(.IntelAccelConfig~new(configPath))
    do line over provider~probe~report
      say line
    end
    exit 0
  end
  when verb == "canary" then do
    parse var rest reportPath configPath .
    if reportPath == "" then do
      say "usage: rexx intel_accel.rex canary REPORT [CONFIG]"
      exit 2
    end
    exit canary(reportPath, configPath)
  end
  otherwise do
    say "usage: rexx intel_accel.rex probe [CONFIG] | canary REPORT [CONFIG]"
    exit 2
  end
end

broken:
  say "intel_accel: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  exit 3

canary: procedure
  use strict arg reportPath, configPath
  lines = .array~new
  lines~append("Architecture: Tom Dyer")
  lines~append("Coding: Claude (oorexx_gpu_intel" .IntelAcceleratorProvider~module_version || "); ChatGPT (Gpu.cls contract)")
  lines~append("Report written by: intel_accel.rex canary (no model wrote this text)")
  lines~append("")
  provider = .IntelAcceleratorProvider~new(.IntelAccelConfig~new(configPath))
  do line over provider~probe~report
    lines~append(line)
  end
  caps = provider~capabilities
  lines~append("receipts        " caps["RECEIPT_HASH"])
  lines~append("")
  gpu = .Gpu~new(provider)
  runs = .array~new
  do e over provider~probe~observe["ENGINE_LIST"]
    do precision over e["PRECISIONS"]~makeArray(" ")
      runs~append(e["ENGINE"] precision)
    end
  end
  if runs~items = 0 then lines~append("canary          no Intel engine usable here: nothing run")
  failures = 0
  stamp = date("S") || time("S")
  do run over runs
    parse var run engine precision
    id = "canary-" || engine~lower || "-" || precision~lower || "-" || stamp
    outcome = canaryRun(gpu, provider, engine, precision, id)
    if outcome~left(4) \== "PASS" then do
      failures = failures + 1
      provider~probe~recordFailed(engine, precision, id, outcome~subword(2))
    end
    lines~append("canary          " engine precision outcome)
  end
  lines~append("")
  lines~append("result          " runs~items - failures "of" runs~items "canary run(s) passed")
  s = .stream~new(reportPath)
  if s~open("WRITE REPLACE") \== "READY:" then do
    say "cannot write" reportPath
    return 2
  end
  do line over lines
    ignore = s~lineOut(line)
    say line
  end
  s~close
  if failures > 0 then return 1
  return 0

canaryRun: procedure
  use strict arg gpu, provider, engine, precision, id
  signal on syntax name refused
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(1, 2, 3, 4))
  inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(5, 6, 7, 8))
  params = .directory~new
  params["COMPUTE_PRECISION"] = precision
  job = gpu~submit(.GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20, params, engine), id)
  job~wait(180)
  ev = job~evidence
  if job~state \== "SUCCEEDED" then return "FAIL" job~state ev["ERROR_CODE"] ev["ERROR_DETAIL"]
  c = job~result["C"]~payload~makeString("L", " ")
  if c \== "19 22 43 50" then return "FAIL wrong C" c
  /* Qualified, on this OpenVINO build (0.1-dev4). */
  provider~probe~recordQualified(engine, precision, ev, id)
  return "PASS C=" || c~changeStr(" ", ",") "kind" ev["DEVICE_KIND"] "device" ev["DEVICE_NAME"] "kernel" ev["KERNEL"] "precision" ev["ACTUAL_PRECISION"] "seconds" ev["GPU_SECONDS"] "receipt" ev["RECEIPT"]
refused:
  co = condition("O")
  return "FAIL contract refused:" co~message

::requires "Gpu.cls"
::requires "IntelAccelerator.cls"
