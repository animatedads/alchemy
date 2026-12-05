/* test_worker_cache.rex - oorexx_gpu_intel 0.1-dev5: the worker's blob cache
   namespace and its precision check, run live on this machine's CPU.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5).

   usage: rexx test_worker_cache.rex WORKDIR WORKER_REXX

   Runs intel_accel_worker.rex directly (no provider) on DEVICE CPU, so it
   needs only the ooRexx/Python bridge with OpenVINO: no accelerator. A
   process that has loaded OpenVINO can segfault while exiting (rc 139) after
   its work is done, so each run is judged by its outcome.txt, not its rc.
*/
parse arg workDir workerRexx
if workDir == "" | workerRexx == "" then do
  say "usage: rexx test_worker_cache.rex WORKDIR WORKER_REXX"
  exit 2
end
signal on syntax name broken
.local~t.pass = 0
.local~t.fail = 0
.local~t.rexx = workerRexx
here = .GpuKitFiles~directoryOf(.context~package~name)
.local~t.worker = here || "/../src/intel_accel_worker.rex"
.local~t.standin = here || "/standin_precision"
cacheDir = workDir || "/cache"
.GpuKitFiles~makeTree(workDir)

/* 1 two precisions: two namespaces, each recording its identity */
o1 = runWorker(workDir || "/j1", "f32", cacheDir, "")
call check o1["STATE"] == "SUCCEEDED", "CPU f32 SUCCEEDED (" || o1["ERROR_CODE"] o1["ERROR_DETAIL"] || ")"
call check o1["WORKER_VERSION"] == "0.1-dev5", "worker reports version 0.1-dev5"
n1 = o1["CACHE_NAMESPACE"]
call check n1~length == 16, "f32 run names its cache namespace:" n1
call check o1["OPENVINO_BUILD"] \== .nil & o1["OPENVINO_ROOT"] \== .nil, "outcome names the OpenVINO build and install"
ident1 = identity(cacheDir, n1)
call check ident1~pos("precision f32") > 0, "NAMESPACE.txt records precision f32"
call check ident1~pos("openvino_build" o1["OPENVINO_BUILD"]) > 0, "NAMESPACE.txt records the OpenVINO build"
call check ident1~pos("openvino_root" o1["OPENVINO_ROOT"]) > 0, "NAMESPACE.txt records the OpenVINO install"
call check ident1~pos("plugin ") > 0 & ident1~pos("plugin UNKNOWN") = 0, "NAMESPACE.txt records the device plugin build"
call check ident1~pos("device CPU") > 0, "NAMESPACE.txt records the device"
o2 = runWorker(workDir || "/j2", "bf16", cacheDir, "")
/* A CPU without BF16 (Tom's Meteor Lake) computes FP32 instead: the worker
   must then refuse, not report BF16 work. Either answer is honest. */
if o2["STATE"] == "SUCCEEDED" then call check o2["ACTUAL_PRECISION"] == "BF16", "CPU bf16 SUCCEEDED at BF16"
else call check o2["ERROR_CODE"] == "PRECISION_NOT_HONOURED" & o2["ACTUAL_PRECISION"] == "EXACT", "CPU without BF16: refused PRECISION_NOT_HONOURED (" || o2["ERROR_CODE"] o2["ERROR_DETAIL"] || ")"
n2 = o2["CACHE_NAMESPACE"]
call check n2~length == 16 & n2 \== n1, "another precision gets another namespace:" n1 n2
call check identity(cacheDir, n2)~pos("precision bf16") > 0, "its NAMESPACE.txt records precision bf16"

/* 2 the same identity finds the same namespace again */
o3 = runWorker(workDir || "/j3", "f32", cacheDir, "")
call check o3["STATE"] == "SUCCEEDED" & o3["CACHE_NAMESPACE"] == n1, "the same identity reuses its namespace:" o3["CACHE_NAMESPACE"]
call check sameC(workDir || "/j1", workDir || "/j3"), "a run from the cache gives the same C bytes"

/* 3 a compiled model that does not compute what was asked is refused here */
o4 = runWorker(workDir || "/j4", "f32", cacheDir, "f16")
call check o4["STATE"] == "FAILED", "precision not honoured: FAILED (" || o4["STATE"] || ")"
call check o4["ERROR_CODE"] == "PRECISION_NOT_HONOURED", "reason PRECISION_NOT_HONOURED:" o4["ERROR_DETAIL"]
call check o4["ACTUAL_PRECISION"] == "FP16" & o4["CACHE_NAMESPACE"] == n1, "the failure names what ran and which namespace"
call check \.GpuKitFiles~exists(workDir || "/j4/C.f32"), "no output is written for a refused run"

/* 3a 0.1-dev5: a model that will not say its precision (the Arc GPU, loaded
   from the cache) is accepted only on a verified cold compile of the same
   shape and precision in the same namespace. */
cache2 = workDir || "/cache2"
o6 = runWorker(workDir || "/j6", "f32", cache2, "raise")
call check o6["STATE"] == "FAILED" & o6["ERROR_CODE"] == "PRECISION_NOT_HONOURED" & o6["ACTUAL_PRECISION"] == "UNREPORTED", "never verified, precision unreported: refused (" || o6["ERROR_DETAIL"] || ")"
o7 = runWorker(workDir || "/j7", "f32", cache2, "")
call check o7["STATE"] == "SUCCEEDED" & o7["PRECISION_SOURCE"] == "COMPILED_MODEL", "the model reports f32: SUCCEEDED, PRECISION_SOURCE COMPILED_MODEL"
ns2 = o7["CACHE_NAMESPACE"]
verified = ""
if .GpuKitFiles~exists(cache2 || "/" || ns2 || "/VERIFIED.txt") then verified = .GpuKitFiles~lines(cache2 || "/" || ns2 || "/VERIFIED.txt")~makeString("L", "|")
call check verified~word(1) == "2x2@2x2" & verified~word(2) == "f32", "VERIFIED.txt records shape and precision:" verified
o8 = runWorker(workDir || "/j8", "f32", cache2, "raise")
call check o8["STATE"] == "SUCCEEDED", "unreported again, now verified: SUCCEEDED (" || o8["ERROR_CODE"] o8["ERROR_DETAIL"] || ")"
call check o8["PRECISION_SOURCE"]~word(1) == "CACHE_VERIFIED" & o8["ACTUAL_PRECISION"] == "EXACT", "evidence says CACHE_VERIFIED:" o8["PRECISION_SOURCE"]
call check o8["LOADED_FROM_CACHE"] \== .nil, "evidence says whether the model came from the cache:" o8["LOADED_FROM_CACHE"]
call check sameC(workDir || "/j7", workDir || "/j8"), "the cache-verified run gives the same C bytes"
o9 = runWorker(workDir || "/j9", "bf16", cache2, "raise")
call check o9["ERROR_CODE"] == "PRECISION_NOT_HONOURED" & o9["CACHE_NAMESPACE"] \== ns2, "another precision is not covered by that verification: refused"

/* 4 no CACHE_DIR: no namespace, no cache */
o5 = runWorker(workDir || "/j5", "f32", "", "")
call check o5["STATE"] == "SUCCEEDED" & o5["CACHE_NAMESPACE"] == .nil, "without a cache_dir the worker caches nothing"

say "RESULT" .local~t.pass "PASS," .local~t.fail "FAIL"
if .local~t.fail > 0 then exit 1
exit 0

broken:
  say "test_worker_cache: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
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

runWorker: procedure
  /* One 2x2 matmul on the CPU through the worker; returns its outcome. */
  use strict arg jobDir, precision, cacheDir, lie
  .GpuKitFiles~makeTree(jobDir)
  lines = .array~of("OPERATION matrix.matmul@1", "DEVICE CPU", "ACCELERATOR CPU_TEST", "PRECISION" precision, "PAD 0", "MAX_SECONDS 60")
  if cacheDir \== "" then lines~append("CACHE_DIR" cacheDir)
  lines~append("NPU_COMPILER AUTO")
  lines~append("INPUT A FLOAT32 2,2 A.f32")
  lines~append("INPUT B FLOAT32 2,2 B.f32")
  lines~append("OUTPUT C")
  .GpuKitFiles~writeLines(jobDir || "/request.txt", lines)
  .GpuKitFiles~writeText(jobDir || "/A.f32", .GpuFloat32~encodeAll(.array~of(1, 2, 3, 4)))
  .GpuKitFiles~writeText(jobDir || "/B.f32", .GpuFloat32~encodeAll(.array~of(5, 6, 7, 8)))
  prefix = ""
  if lie \== "" then prefix = "env REXX_GPU_LIE_PRECISION=" || lie .GpuKitFiles~quote("PYTHONPATH=" || .local~t.standin) || '"${PYTHONPATH:+:$PYTHONPATH}"'
  command = (prefix .GpuKitFiles~quote(.local~t.rexx) .GpuKitFiles~quote(.local~t.worker) "run" .GpuKitFiles~quote(jobDir))~strip
  address system command "> " || .GpuKitFiles~quote(jobDir || "/worker.out") "2>&1"
  outcome = .directory~new
  if \.GpuKitFiles~exists(jobDir || "/outcome.txt") then do
    outcome["STATE"] = "NO_OUTCOME"
    outcome["ERROR_DETAIL"] = "rc" rc
    return outcome
  end
  do line over .GpuKitFiles~lines(jobDir || "/outcome.txt")
    parse var line key "=" rest
    if key~pos(" ") = 0 then outcome[key] = rest
  end
  return outcome

identity: procedure
  use strict arg cacheDir, namespace
  path = cacheDir || "/" || namespace || "/NAMESPACE.txt"
  if \.GpuKitFiles~exists(path) then return ""
  return .GpuKitFiles~lines(path)~makeString("L", "|")

sameC: procedure
  use strict arg dirA, dirB
  if \.GpuKitFiles~exists(dirA || "/C.f32") then return .false
  if \.GpuKitFiles~exists(dirB || "/C.f32") then return .false
  return .GpuKitFiles~readBytes(dirA || "/C.f32") == .GpuKitFiles~readBytes(dirB || "/C.f32")

::requires "GpuProviderKit.cls"
