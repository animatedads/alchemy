/* test_provider.rex - the Colab provider's whole lifecycle, in FIXTURE mode.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev2.
   Contract under test: ChatGPT's Gpu.cls 0.1-dev2. Operation, kernel and
   fixture transport: ChatGPT.

   usage: rexx test_provider.rex WORKDIR WORKER_REXX

   FIXTURE: no network, no GPU, every snapshot says EXECUTION_MODE FIXTURE.
   What it proves is the order of things, above all that every session that
   was asked for is released, and the release confirmed, on every path. Live
   proof is the Codex canary.
*/
parse arg workDir workerRexx
if workerRexx == "" then do
  say "usage: rexx test_provider.rex WORKDIR WORKER_REXX"
  exit 2
end
signal on syntax name broken
.local~t.pass = 0
.local~t.fail = 0
.local~t.work = workDir
.local~t.rexx = workerRexx
address system "rm -rf '" || workDir || "'; mkdir -p '" || workDir || "'"

/* 1 versions */
do c over .array~of(.ColabGpuConfig, .ColabGpuProvider)
  call check c~module_version == "0.1-dev2", c~id "module_version"
end
call check .ColabWorkerKit~module_version == "0.1-dev4", "COLABWORKERKIT module_version"
call check .ColabFixtureControl~module_version == "0.1-dev3", "COLABFIXTURECONTROL module_version"

/* 2 the success path */
gpu = makeGpu("normal")
job = run(gpu, task("EXACT", "ANY_GPU"), "p-ok")
ev = job~evidence
call check job~state == "SUCCEEDED", "SUCCEEDED (" || ev["ERROR_CODE"] ev["ERROR_DETAIL"] || ")"
call check job~result["C"]~payload~makeString("L", " ") == "19 22 43 50", "C = 19 22 43 50"
call check ev["EXECUTION_MODE"] == "FIXTURE", "says FIXTURE, never LIVE"
call check ev["RELEASE_CONFIRMED"] == "YES", "session release confirmed"
call check ev["RECEIPT"]~left(14) == "LOCAL-VERIFIED", "values checked against the VM's bytes, bytes hashed"
call check ledgerHas("normal", "ASSIGN") & ledgerHas("normal", "UNASSIGN"), "one session asked for and given back"
call check ev["CHARGED_SECONDS"] == "UNKNOWN", "charge UNKNOWN, not invented"

/* 3 refusals before any session is asked for */
call refused gpu, task("BF16", "ANY"), "p-bf16", "NOT_OFFERED"
call refused gpu, task("EXACT", "V100"), "p-v100", "NOT_OFFERED"
call refused gpu, task("EXACT", "L4"), "p-l4", "MODEL_NOT_ENTITLED"
tight = makeGpu("normal", "tight", "100")
call refused tight, task("EXACT", "ANY"), "p-quota", "QUOTA_EXHAUSTED"
call check assignCount("normal") = 1, "no refusal asked Colab for a session"

/* 4 the same ID again, and a different task under it */
again = gpu~submit(task("EXACT", "ANY_GPU"), "p-ok")
call check again~state == "SUCCEEDED", "same ID + same task returns the committed result"
call check assignCount("normal") = 1, "no second session"
call check raises(gpu, task("EXACT", "T4"), "p-ok"), "same ID + different task is refused"

/* 5 Colab refuses the session */
g = makeGpu("refuse")
job = run(g, task("EXACT", "ANY"), "p-refused")
call check job~state == "FAILED", "allocation refused is FAILED"
call check job~evidence["ERROR_CODE"] == "COLAB_ALLOCATE_FAILED", "reason COLAB_ALLOCATE_FAILED:" job~evidence["ERROR_DETAIL"]
call check job~evidence["RELEASE_CONFIRMED"] == "YES", "refused: the account gained nothing, so nothing to release (" || job~evidence["RELEASE_DETAIL"] || ")"

/* 5b Colab assigned a VM, then our side failed before endpoint.txt (0.1-dev3).
   Not confirmed, and the stray endpoint is named, never silently passed. */
g = makeGpu("orphan")
job = run(g, task("EXACT", "ANY"), "p-orphan")
ev = job~evidence
call check job~state == "FAILED", "allocation failed after assignment is FAILED"
call check ev["RELEASE_CONFIRMED"] == "NO", "release NOT confirmed when an assignment appeared (" || ev["RELEASE_DETAIL"] || ")"
call check ev["SUSPECT_ENDPOINTS"]~pos("fixture-orphan-") > 0, "the stray endpoint is named:" ev["SUSPECT_ENDPOINTS"]
call check \ledgerHas("orphan", "UNASSIGN fixture-orphan-"), "and not unassigned automatically (it cannot be proved this job's)"

/* 6 the operation fails on the VM: the session is still released */
g = makeGpu("kernel-error")
job = run(g, task("EXACT", "ANY"), "p-kernel")
call check job~state == "FAILED", "remote library error is FAILED"
call check job~evidence["ERROR_CODE"] == "COLAB_EXECUTION_FAILED", "reason COLAB_EXECUTION_FAILED"
call check job~evidence["RELEASE_CONFIRMED"] == "YES", "session released after the failure"
call check ledgerHas("kernel-error", "UNASSIGN"), "fixture ledger shows the release"

/* 7 no CUDA on the VM: never a CPU result */
g = makeGpu("cpu")
job = run(g, task("EXACT", "ANY"), "p-cpu")
call check job~state == "FAILED", "no CUDA is FAILED"
call check job~evidence["ERROR_DETAIL"]~pos("CUDA unavailable") > 0, "reason names CUDA:" job~evidence["ERROR_DETAIL"]
call check job~evidence["RELEASE_CONFIRMED"] == "YES", "session released"

/* 8 values and bytes disagree: OUTPUT_INTEGRITY */
g = makeGpu("bad-bytes")
job = run(g, task("EXACT", "ANY"), "p-bytes")
call check job~state == "FAILED", "values that are not the bytes: FAILED"
call check job~evidence["ERROR_CODE"] == "OUTPUT_INTEGRITY", "reason OUTPUT_INTEGRITY:" job~evidence["ERROR_DETAIL"]

/* 9 release does not take: no SUCCEEDED; the reaper finishes the job */
g = makeGpu("stuck")
job = run(g, task("EXACT", "ANY"), "p-stuck")
call check job~state == "FAILED", "unconfirmed release is never SUCCEEDED"
call check job~evidence["ERROR_CODE"] == "RELEASE_UNCONFIRMED", "reason RELEASE_UNCONFIRMED"
call check \job~evidence~hasIndex("RESULT"), "no result while the session may still be running"
stuckDir = workDir || "/stuck"
.GpuKitFiles~writeLines(stuckDir || "/control.conf", .array~of("MODE FIXTURE", "FIXTURE_BEHAVIOUR normal", "FIXTURE_LEDGER" stuckDir || "/fixture_assignments.txt"))
call ledgerAppend "stuck", "ASSIGN tom-own-endpoint tom-own-session T4"
out = control("reap", stuckDir)
call check out~pos("REAPED=fixture-rexxgpu-") > 0, "reaper releases the stuck session it started"
call check out~pos("SKIPPED=tom-own-endpoint") > 0, "reaper leaves a session it did not start alone"
call check \ledgerHas("stuck", "UNASSIGN tom-own-endpoint"), "and never unassigns it"

/* 9b an unexpected condition in the worker after allocation (0.1-dev4):
   the worker still releases the session, confirmed */
g = makeGpu("crash")
job = run(g, task("EXACT", "ANY"), "p-crash")
ev = job~evidence
call check job~state == "FAILED", "worker condition after allocation is FAILED"
call check ev["ERROR_CODE"] == "WORKER_CONDITION", "reason WORKER_CONDITION:" ev["ERROR_DETAIL"]
call check ev["RELEASE_CONFIRMED"] == "YES", "session released after the condition (" || ev["RELEASE_DETAIL"] || ")"
call check ledgerHas("crash", "UNASSIGN"), "fixture ledger shows the release"

/* 10 the worker dies with a session open: LOST, and the provider releases it */
g = makeGpu("slow")
p = .local~t.provider
t = task("EXACT", "ANY", "lost")
snap = p~submit(t, "p-lost")
jobDir = p~journal~jobDirectory("p-lost")
call waitFor jobDir || "/endpoint.txt"
address system "kill -KILL" .GpuKitFiles~firstLine(jobDir || "/worker.pid")
call SysSleep 0.5
snap = p~status("p-lost", t, 10)
call check snap["STATE"] == "LOST", "killed worker is LOST:" snap["STATE"]
call check releaseConfirmed(jobDir), "the provider released the abandoned session, confirmed"
call check ledgerHas("slow", "UNASSIGN"), "fixture ledger shows that release"

/* 11 cancel while the session is open: CANCELLED, released */
t = task("EXACT", "ANY", "cancel")
snap = p~submit(t, "p-cancel")
jobDir = p~journal~jobDirectory("p-cancel")
call waitFor jobDir || "/endpoint.txt"
snap = p~cancel("p-cancel", t)
call check snap["STATE"] == "CANCEL_REQUESTED", "cancel answers CANCEL_REQUESTED"
final = waitState(p, t, "p-cancel")
call check final["STATE"] == "CANCELLED", "cancel ends CANCELLED:" final["STATE"]
call check releaseConfirmed(jobDir), "cancelled job's session released, confirmed"

/* 12 quota */
q = gpu~quota
call check q["COMPUTE_UNITS_BALANCE"] == "98.50", "compute units from the control program"
call check q["CHARGED_SECONDS"] == "UNKNOWN", "charged UNKNOWN"
call check q["CONSUMED_SECONDS"] >= 0, "session seconds on the ledger:" q["CONSUMED_SECONDS"]

say "RESULT" .local~t.pass "PASS," .local~t.fail "FAIL"
if .local~t.fail > 0 then exit 1
exit 0

broken:
  say "test_provider: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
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

makeGpu: procedure
  use strict arg behaviour, dirName = (behaviour), limit = "UNKNOWN"
  stateDir = .local~t.work || "/" || dirName
  path = stateDir || ".conf"
  .GpuKitFiles~writeLines(path, .array~of("state_dir" stateDir, "mode FIXTURE", "fixture_behaviour" behaviour, "worker_rexx" .local~t.rexx, "daily_limit_seconds" limit, "grace_seconds 120"))
  provider = .ColabGpuProvider~new(.ColabGpuConfig~new(path))
  .local~t.provider = provider
  return .Gpu~new(provider, .true)

task: procedure
  use strict arg precision, model, tag = ""
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(1, 2, 3, 4))
  inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(5, 6, 7, 8))
  params = .directory~new
  params["COMPUTE_PRECISION"] = precision
  if tag \== "" then params["COMPUTE_PRECISION"] = precision
  return .GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 20 + (tag \== ""), params, model)

run: procedure
  use strict arg gpu, t, id
  job = gpu~submit(t, id)
  job~wait(120)
  return job

refused: procedure
  use strict arg gpu, t, id, code
  job = gpu~submit(t, id)
  ev = job~evidence
  call check job~state == "REJECTED", id "REJECTED before dispatch"
  call check ev["ERROR_CODE"] == code, id "reason" code ":" ev["ERROR_DETAIL"]
  return

raises: procedure
  use strict arg gpu, t, id
  signal on syntax name raised
  ignore = gpu~submit(t, id)
  return .false
raised:
  return .true

waitFor: procedure
  use strict arg path
  do 160
    if .GpuKitFiles~exists(path) then return
    call SysSleep 0.25
  end
  return

waitState: procedure
  use strict arg provider, t, id
  do 120
    snap = provider~status(id, t, 10)
    if wordpos(snap["STATE"], "SUCCEEDED FAILED CANCELLED REJECTED") > 0 then return snap
    call SysSleep 0.5
  end
  return snap

ledgerPath: procedure
  use strict arg dirName
  return .local~t.work || "/" || dirName || "/fixture_assignments.txt"

ledgerHas: procedure
  use strict arg dirName, text
  path = ledgerPath(dirName)
  if \.GpuKitFiles~exists(path) then return .false
  do line over .GpuKitFiles~lines(path)
    if line~pos(text) = 1 then return .true
  end
  return .false

ledgerAppend: procedure
  use strict arg dirName, text
  s = .stream~new(ledgerPath(dirName))
  ignore = s~open("WRITE APPEND")
  ignore = s~lineOut(text)
  s~close
  return

assignCount: procedure
  use strict arg dirName
  n = 0
  path = ledgerPath(dirName)
  if \.GpuKitFiles~exists(path) then return 0
  do line over .GpuKitFiles~lines(path)
    if line~word(1) == "ASSIGN" then n = n + 1
  end
  return n

releaseConfirmed: procedure
  use strict arg jobDir
  if \.GpuKitFiles~exists(jobDir || "/release.txt") then return .false
  do line over .GpuKitFiles~lines(jobDir || "/release.txt")
    if line == "CONFIRMED=YES" then return .true
  end
  return .false

control: procedure
  use strict arg verb, target
  here = .GpuKitFiles~directoryOf(.context~package~name)
  output = .array~new
  address system .GpuKitFiles~quote(.local~t.rexx) .GpuKitFiles~quote(here || "/../bin/colab_control.rex") verb .GpuKitFiles~quote(target) with output using (output)
  return output~makeString("L", " ")

::requires "Gpu.cls"
::requires "ColabGpuProvider.cls"
::requires "ColabWorkerKit.cls"
::requires "ColabFixtures.cls"
