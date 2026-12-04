/* test_placement.rex - GpuPlacement over FIXTURE Colab providers (no network, no GPU).

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_placement 0.1-dev2.
   usage: rexx test_placement.rex WORKDIR WORKER_REXX
*/
parse arg workDir workerRexx
if workerRexx == "" then do
  say "usage: rexx test_placement.rex WORKDIR WORKER_REXX"
  exit 2
end
signal on syntax name broken
.local~t.pass = 0
.local~t.fail = 0
.local~t.work = workDir
.local~t.rexx = workerRexx
address system "rm -rf '" || workDir || "'; mkdir -p '" || workDir || "'"

call check .GpuPlacement~module_version == "0.1-dev2", "module_version"
call check .GpuPlacement~module_lastChanged == "2026-12-04", "module_lastChanged"

/* FIXTURE providers, each with its own ID */
l4only = colab("l4only", "allowed_gpus L4")                 /* refuses a T4 job before dispatch */
ok = colab("ok", "")
tight = colab("tight", "daily_limit_seconds 100")           /* refuses: quota */
broken = colab("broken", "fixture_behaviour refuse")        /* Colab refuses the session: FAILED after dispatch */
ok2 = colab("ok2", "")

/* 1 order: LOCAL before INCLUDED before PAID, whatever the file order */
p = .GpuPlacement~new(workDir || "/pl1", .array~of(.array~of("INCLUDED", ok), .array~of("LOCAL", l4only)))
list = p~providers
call check list[1] == "LOCAL colab-l4only" & list[2] == "INCLUDED colab-ok", "LOCAL is tried before INCLUDED:" list~makeString("L", ", ")
call check p~id~left(10) == "placement@", "its own provider ID:" p~id
call check p~executionMode == "FIXTURE", "execution mode of its providers"

/* 2 the first provider refuses before dispatch: the request moves on */
gpu = .Gpu~new(p, .true)
job = gpu~submit(task(20), "pl-001")
job~wait(120)
ev = job~evidence
call check job~state == "SUCCEEDED", "placed and SUCCEEDED (" || ev["ERROR_CODE"] ev["ERROR_DETAIL"] || ")"
call check ev["PLACED_ON"] == "colab-ok", "placed on the provider that accepted:" ev["PLACED_ON"]
call check ev["PLACEMENT_ATTEMPT"] = 2, "on the second attempt"
call check ev["PROVIDER"] == p~id, "reported as the placement provider"
call check job~result["C"]~payload~makeString("L", " ") == "19 22 43 50", "C = 19 22 43 50"
log = routeLog("pl1", "pl-001")
call check log~pos("TRYING 1 colab-l4only") > 0 & log~pos("REJECTED colab-l4only MODEL_NOT_ENTITLED") > 0 & log~pos("TRYING 2 colab-ok") > 0, "route.log records each choice before it was acted on"
call check assigns("l4only") = 0, "the refusing provider asked Colab for nothing"
call check assigns("ok") = 1, "one session, on the accepting provider"

/* 3 the same ID again: the committed result, nothing runs twice */
again = gpu~submit(task(20), "pl-001")
call check again~state == "SUCCEEDED", "same ID: committed result"
call check assigns("ok") = 1, "no second session"
call check countOf(routeLog("pl1", "pl-001"), "TRYING") = 2, "and no new placement"

/* 4 a restarted controller: attach goes to the same provider */
p2 = .GpuPlacement~new(workDir || "/pl1", .array~of(.array~of("LOCAL", l4only), .array~of("INCLUDED", ok)))
re = .Gpu~new(p2, .true)~attach(task(20), "pl-001")
call check re~state == "SUCCEEDED" & re~evidence["PLACED_ON"] == "colab-ok", "after restart, attach finds it on colab-ok"

/* 5 the same ID, a different task: refused */
call check raises(gpu, task(21), "pl-001"), "same ID with a different task is refused"

/* 6 every provider refuses: REJECTED with every reason, nothing dispatched */
pr = .GpuPlacement~new(workDir || "/pl2", .array~of(.array~of("LOCAL", l4only), .array~of("INCLUDED", tight)))
job = .Gpu~new(pr, .true)~submit(task(20), "pl-002")
ev = job~evidence
call check job~state == "REJECTED", "all refuse: REJECTED"
call check ev["ERROR_CODE"] == "NO_PROVIDER_ACCEPTED", "reason NO_PROVIDER_ACCEPTED"
call check ev["ERROR_DETAIL"]~pos("MODEL_NOT_ENTITLED") > 0 & ev["ERROR_DETAIL"]~pos("QUOTA_EXHAUSTED") > 0, "with both reasons:" ev["ERROR_DETAIL"]
call check assigns("tight") = 0, "and no session asked for"
call check .Gpu~new(pr, .true)~attach(task(20), "pl-002")~state == "REJECTED", "attach afterwards: still REJECTED"

/* 7 a failure after dispatch never moves the request */
pf = .GpuPlacement~new(workDir || "/pl3", .array~of(.array~of("LOCAL", broken), .array~of("INCLUDED", ok2)))
job = .Gpu~new(pf, .true)~submit(task(20), "pl-003")
job~wait(120)
ev = job~evidence
call check job~state == "FAILED", "FAILED on the first provider stays FAILED"
call check ev["PLACED_ON"] == "colab-broken" & ev["ERROR_CODE"] == "COLAB_ALLOCATE_FAILED", "on colab-broken:" ev["ERROR_CODE"]
call check assigns("ok2") = 0, "the second provider was never asked"

/* 8 construction refusals */
call check raisesNew(workDir || "/pl4", .array~of(.array~of("LOCAL", ok), .array~of("LOCAL", ok))), "the same provider twice is refused"
call check raisesNew(workDir || "/pl4", .array~of(.array~of("CHEAP", ok))), "an unknown cost class is refused"
call check raisesNew(workDir || "/pl4", .array~new), "no providers is refused"
call check raisesNew("", .array~of(.array~of("LOCAL", ok))), "no state_dir is refused"

/* 9 capabilities and quota */
caps = p~capabilities
call check caps["PROVIDER_COUNT"] = 2 & caps["PROVIDER_1"] == "LOCAL colab-l4only", "capabilities list the providers in order"
q = gpu~quota
call check q["PROVIDER_2"] == "INCLUDED colab-ok" & q["AVAILABLE_SECONDS"] == "UNKNOWN", "quota per provider, no invented total"

/* 10 the providers file */
file = workDir || "/providers.txt"
.GpuKitFiles~writeLines(file, .array~of("# test", "state_dir" workDir || "/pl5", "included colab" workDir || "/ok.conf", "local colab" workDir || "/l4only.conf"))
/* 0.1-dev2: a state_dir whose parents do not exist is made natively, level by level. */
deepDir = workDir || "/missing/parent/levels/pl"
pd = .GpuPlacement~new(deepDir, .array~of(.array~of("LOCAL", l4only)))
call check SysIsFileDirectory(deepDir), "state_dir three missing parents deep is made (native makeTree)"
pfile = .GpuPlacement~fromFile(file)
call check pfile~providers[1] == "LOCAL colab-l4only" & pfile~providers~items = 2, "fromFile reads classes, kinds and configs"

say "RESULT" .local~t.pass "PASS," .local~t.fail "FAIL"
if .local~t.fail > 0 then exit 1
exit 0

broken:
  say "test_placement: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "  " co~message
  exit 3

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

colab: procedure
  use strict arg name, extra
  stateDir = .local~t.work || "/" || name
  lines = .array~of("state_dir" stateDir, "mode FIXTURE", "worker_rexx" .local~t.rexx, "provider_id colab-" || name, "grace_seconds 120")
  if extra \== "" then lines~append(extra)
  if extra~word(1) \== "fixture_behaviour" then lines~append("fixture_behaviour normal")
  .GpuKitFiles~writeLines(.local~t.work || "/" || name || ".conf", lines)
  return .ColabGpuProvider~new(.ColabGpuConfig~new(.local~t.work || "/" || name || ".conf"))

task: procedure
  use strict arg seconds
  inputs = .directory~new
  inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(1, 2, 3, 4))
  inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(5, 6, 7, 8))
  return .GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), seconds, .directory~new, "ANY")

routeLog: procedure
  use strict arg dir, id
  path = .local~t.work || "/" || dir || "/" || id~c2x || "/route.log"
  if \SysFileExists(path) then return ""
  return .GpuKitFiles~lines(path)~makeString("L", " | ")

countOf: procedure
  use strict arg text, word
  return text~countStr(word)

assigns: procedure
  use strict arg name
  path = .local~t.work || "/" || name || "/fixture_assignments.txt"
  if \SysFileExists(path) then return 0
  n = 0
  do line over .GpuKitFiles~lines(path)
    if line~word(1) == "ASSIGN" then n = n + 1
  end
  return n

raises: procedure
  use strict arg gpu, t, id
  signal on syntax name raised
  ignore = gpu~submit(t, id)
  return .false
raised:
  return .true

raisesNew: procedure
  use strict arg dir, entries
  signal on syntax name raisedNew
  ignore = .GpuPlacement~new(dir, entries)
  return .false
raisedNew:
  return .true

::requires "GpuPlacement.cls"
::requires "ColabGpuProvider.cls"
