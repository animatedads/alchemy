/* test_live_standin.rex - the LIVE code path end to end, with only Google stood in.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev3.

   usage (from tests/run.sh, which sets the environment):
     HOME=SCRATCH/home REXX_GPU_COLAB_STANDIN=SCRATCH/account PYTHONPATH=tests/standin \
       rexx test_live_standin.rex WORKDIR WORKER_REXX

   Real: ColabGpuProvider in MODE LIVE, colab_worker.rex and colab_control.rex,
   ColabSessionControl, google-colab-cli's own new / stop / get_session and
   session store, Josep Maria Blasco's bridge, ChatGPT's ColabUpstreamTransport,
   ColabKernel and ColabMatrixOperation.
   Stood in (tests/standin/sitecustomize.py): Google's network client and the
   VM's kernel, whose "GPU" is plain arithmetic and says so in its device name.

   Needs ooRexx r13704+ with the bridge, and google-colab-cli in the bridge's
   Python. Never contacts Colab: HOME is a scratch directory and the client
   is replaced before any call.
*/
parse arg workDir workerRexx
if workerRexx == "" then do
  say "usage: rexx test_live_standin.rex WORKDIR WORKER_REXX"
  exit 2
end
signal on syntax name broken
.local~t.pass = 0
.local~t.fail = 0
.local~t.work = workDir
.local~t.rexx = workerRexx
account = value("REXX_GPU_COLAB_STANDIN", , "ENVIRONMENT")
if account == "" then do
  say "test_live_standin: REXX_GPU_COLAB_STANDIN is not set; run it from tests/run.sh"
  exit 2
end
.local~t.account = account
address system "mkdir -p '" || workDir || "'"
control = .ColabSessionControl~new

/* 1 the canary, LIVE path */
call behaviour "normal"
gpu = makeGpu("canary")
job = run(gpu, matTask(.array~of(2, 2), .array~of(1, 2, 3, 4), .array~of(2, 2), .array~of(5, 6, 7, 8)), "s-canary")
ev = job~evidence
call check job~state == "SUCCEEDED", "canary SUCCEEDED (" || ev["ERROR_CODE"] ev["ERROR_DETAIL"] || ")"
if job~state == "SUCCEEDED" then call check job~result["C"]~payload~makeString("L", " ") == "19 22 43 50", "C = 19 22 43 50"
call check ev["EXECUTION_MODE"] == "LIVE", "the LIVE code path ran (MODE LIVE)"
call check ev["DEVICE_NAME"]~pos("STANDIN") > 0, "and the device says it is the stand-in:" ev["DEVICE_NAME"]
call check ev["RELEASE_CONFIRMED"] == "YES", "release confirmed (" || ev["RELEASE_DETAIL"] || ")"
call check ev["ACTIVE_ASSIGNMENTS_AFTER"] == "0", "account has no assignment after the job"
call check ev["RECEIPT"]~left(14) == "LOCAL-VERIFIED", "values checked against the VM's bytes"
call check control~endpoints~items == 0, "nothing left assigned"
call check events("ASSIGN ") == 1 & events("UNASSIGN ") == 1, "one assignment, one unassign"

/* 2 non-square, negative values: row-major order survives the round trip */
a = .array~of(1, -2, 3, 4, 0, 5, -6, 7, 8, 9, -1, 2)
b = .array~of(2, -1, 0, 3, 4, 1, -5, 6)
job = run(gpu, matTask(.array~of(3, 4), a, .array~of(4, 2), b), "s-shape")
ev = job~evidence
call check job~state == "SUCCEEDED", "3x4 times 4x2 SUCCEEDED (" || ev["ERROR_CODE"] ev["ERROR_DETAIL"] || ")"
if job~state == "SUCCEEDED" then call check job~result["C"]~payload~makeString("L", " ") == reference(a, b, 3, 4, 2), "C equals the ooRexx reference" reference(a, b, 3, 4, 2)
call check control~endpoints~items == 0, "nothing left assigned"

/* 3 the VM has no CUDA: FAILED, never a CPU result, session released */
call behaviour "nocuda"
job = run(makeGpu("nocuda"), matTask(.array~of(2, 2), .array~of(1, 2, 3, 4), .array~of(2, 2), .array~of(5, 6, 7, 8)), "s-nocuda")
ev = job~evidence
call check job~state == "FAILED", "no CUDA is FAILED"
call check ev["ERROR_DETAIL"]~pos("CUDA unavailable") > 0, "reason names CUDA:" ev["ERROR_DETAIL"]
call check ev["RELEASE_CONFIRMED"] == "YES", "session released after the failure"
call check control~endpoints~items == 0, "nothing left assigned"

/* 4 Colab refuses the session (google-colab-cli's own 412 handling) */
call behaviour "refuse"
job = run(makeGpu("refuse"), matTask(.array~of(2, 2), .array~of(1, 2, 3, 4), .array~of(2, 2), .array~of(5, 6, 7, 8)), "s-refuse")
ev = job~evidence
call check job~state == "FAILED", "refused allocation is FAILED"
call check ev["ERROR_CODE"] == "COLAB_ALLOCATE_FAILED", "reason COLAB_ALLOCATE_FAILED:" ev["ERROR_DETAIL"]
call check ev["RELEASE_CONFIRMED"] == "YES", "nothing was assigned, and that is proved (" || ev["RELEASE_DETAIL"] || ")"

/* 5 unassign does not take: never SUCCEEDED; the reaper finishes it later */
call behaviour "stuck"
stuck = makeGpu("stuck")
job = run(stuck, matTask(.array~of(2, 2), .array~of(1, 2, 3, 4), .array~of(2, 2), .array~of(5, 6, 7, 8)), "s-stuck")
ev = job~evidence
call check job~state == "FAILED", "unconfirmed release is FAILED"
call check ev["ERROR_CODE"] == "RELEASE_UNCONFIRMED", "reason RELEASE_UNCONFIRMED"
call check control~endpoints~items == 1, "the stuck session is still assigned"
call behaviour "normal"
call addForeignAssignment "tom-own-endpoint"
out = colabControl("reap", workDir || "/stuck")
call check out~pos("REAPED=standin-") > 0, "reaper releases the session its job left"
call check out~pos("SKIPPED=tom-own-endpoint") > 0, "reaper leaves a session it did not start alone"
call check control~endpoints~items == 1 & control~endpoints~hasItem("tom-own-endpoint"), "only the foreign session remains"
call removeForeignAssignment "tom-own-endpoint"

/* 6 quota through the provider (colab_control.rex usage) */
q = gpu~quota
call check q["COMPUTE_UNITS_BALANCE"] == "98.5", "compute units through the control program:" q["COMPUTE_UNITS_BALANCE"]
call check q["CHARGED_SECONDS"] == "UNKNOWN", "charged UNKNOWN"

/* 7 ChatGPT's transport quota (0.1-dev3 fix: .DateTime~now does not exist) */
alloc = control~allocate("standin-quota", "T4")
transport = .ColabUpstreamTransport~new("standin-quota")
tq = transport~quota
call check tq["OBSERVED_AT"]~length > 0, "transport quota has OBSERVED_AT" tq["OBSERVED_AT"]
call check tq["ACTIVE_ASSIGNMENTS"] == "1", "and sees the one session"
transport~close
released = control~release("standin-quota", alloc["ENDPOINT"])
call check released["CONFIRMED"] == .true, "test session released"

/* 8 ChatGPT's named-session canary example, run exactly as the live brief
   runs it: a command line with three words (0.1-dev4; the first live run
   failed on its argument parsing) */
alloc = control~allocate("standin-named", "T4")
out = runExample("named_session_canary.rex", "standin-named canary000001 30")
call check out~pos("UNCOMMITTED LIVE OBSERVATION") > 0, "named-session canary runs from the command line"
call check out~pos("C = 19") > 0, "and prints C:" out~substr(out~pos("C =") + 0, 40)
released = control~release("standin-named", alloc["ENDPOINT"])
call check released["CONFIRMED"] == .true, "its session released"
out = runExample("named_session_canary.rex", "")
call check out~pos("usage:") > 0, "without arguments it prints its usage"

say "RESULT" .local~t.pass "PASS," .local~t.fail "FAIL"
if .local~t.fail > 0 then exit 1
exit 0

broken:
  say "test_live_standin: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "  " co~message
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

behaviour: procedure
  use strict arg mode
  .GpuKitFiles~writeLines(.local~t.account || "/behaviour", .array~of(mode))
  return

events: procedure
  /* How many events.log lines start with PREFIX. */
  use strict arg prefix
  n = 0
  do line over .GpuKitFiles~lines(.local~t.account || "/events.log")
    if line~startsWith(prefix) then n = n + 1
  end
  return n

addForeignAssignment: procedure
  /* A session somebody else started on the same account (written straight
     into the stand-in account, as Google would hold it). */
  use strict arg endpoint
  path = .local~t.account || "/assignments.json"
  text = .GpuKitFiles~firstLine(path)~strip
  entry = '"' || endpoint || '": "T4"'
  if text == "" | text == "{}" then text = "{" || entry || "}"
  else text = "{" || entry || ", " || text~substr(2)
  .GpuKitFiles~writeLines(path, .array~of(text))
  return

removeForeignAssignment: procedure
  /* Called when the foreign session is the only one left. */
  use strict arg endpoint
  .GpuKitFiles~writeLines(.local~t.account || "/assignments.json", .array~of("{}"))
  return

makeGpu: procedure
  use strict arg name
  stateDir = .local~t.work || "/" || name
  path = stateDir || ".conf"
  .GpuKitFiles~writeLines(path, .array~of("state_dir" stateDir, "mode LIVE", "worker_rexx" .local~t.rexx, "grace_seconds 120"))
  return .Gpu~new(.ColabGpuProvider~new(.ColabGpuConfig~new(path)), .false)

matTask: procedure
  use strict arg shapeA, valuesA, shapeB, valuesB
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new("FLOAT32", shapeA, valuesA)
  inputs["B"] = .GpuTensor~new("FLOAT32", shapeB, valuesB)
  params = .directory~new
  params["COMPUTE_PRECISION"] = "EXACT"
  return .GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20, params, "T4")

reference: procedure
  /* Row-major A (m x k) times B (k x n), in ooRexx. */
  use strict arg a, b, m, k, n
  out = .array~new
  do i = 0 to m - 1
    do j = 0 to n - 1
      sum = 0
      do p = 0 to k - 1
        sum = sum + a[i * k + p + 1] * b[p * n + j + 1]
      end
      out~append(sum)
    end
  end
  return out~makeString("L", " ")

run: procedure
  use strict arg gpu, t, id
  job = gpu~submit(t, id)
  job~wait(120)
  return job

runExample: procedure
  use strict arg script, args
  here = .context~package~name
  dir = here~left(here~lastPos("/") - 1)
  path = dir~left(dir~lastPos("/")) || "examples/" || script
  address system .local~t.rexx "'" || path || "'" args with output stem out. error stem err.
  text = ""
  do i = 1 to out.0
    text = text out.i
  end
  do i = 1 to err.0
    text = text err.i
  end
  return text

colabControl: procedure
  use strict arg verb, target
  here = .context~package~name
  bin = here~left(here~lastPos("/") - 1)
  bin = bin~left(bin~lastPos("/")) || "bin/colab_control.rex"
  address system .local~t.rexx "'" || bin || "'" verb "'" || target || "'" with output stem out.
  text = ""
  do i = 1 to out.0
    text = text out.i
  end
  return text

::requires "Gpu.cls"
::requires "GpuProviderKit.cls"
::requires "ColabGpuProvider.cls"
::requires "ColabSessionControl.cls"
::requires "ColabUpstreamTransport.cls"
