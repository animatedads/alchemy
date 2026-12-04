/* test_job.rex - GpuMatmulJob without an accelerator: inputs, reference, verification.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_jobs 0.1-dev2.
   Runs on ooRexx r13196. The live runs are in tests/run.sh.
*/
signal on syntax name broken
.local~t.pass = 0
.local~t.fail = 0

parse arg workDir workerRexx
call check .GpuMatmulJob~module_version == "0.1-dev2", "module_version"
call check .GpuMatmulJob~module_lastChanged == "2026-12-04", "module_lastChanged"

/* inputs follow the fixed rule */
job = .GpuMatmulJob~new(2, 3, 2)
a = job~a
b = job~b
call check a~shape[1] = 2 & a~shape[2] = 3, "A is 2x3"
call check b~shape[1] = 3 & b~shape[2] = 2, "B is 3x2"
/* A(1,1) = ((7+3) mod 17 - 8)/4 = 0.5; A(1,2) = (13-8)/4 = 1.25; B(1,1) = ((5+11) mod 13 - 6)/4 = -0.75 */
call check a~payload[1] = 0.5 & a~payload[2] = 1.25, "A(1,1)=0.5, A(1,2)=1.25"
call check b~payload[1] = -0.75, "B(1,1)=-0.75"

/* the reference, by hand for C(1,1) */
c = job~reference
hand = a~payload[1] * b~payload[1] + a~payload[2] * b~payload[3] + a~payload[3] * b~payload[5]
call check c~items = 4 & c[1] = hand, "reference C(1,1) =" hand

/* every input is a quarter in [-2, 2]; every result a sixteenth, |C| <= 96 */
big = .GpuMatmulJob~new(64, 32, 64)
ok = .true
do v over big~a~payload
  if v * 4 \= trunc(v * 4) | abs(v) > 2 then ok = .false
end
do v over big~b~payload
  if v * 4 \= trunc(v * 4) | abs(v) > 2 then ok = .false
end
call check ok, "all inputs are quarters within [-2, 2]"
ok = .true
do v over big~reference
  if v * 16 \= trunc(v * 16) | abs(v) > 96 then ok = .false
end
call check ok, "all 64x32x64 results are sixteenths within [-96, 96]: exact in FP16"

/* verification: the reference itself passes; one changed value fails */
good = .GpuTensor~new("FLOAT32", .array~of(2, 2), c)
v = job~verify(good)
call check v["OK"] == .true & v["COUNT"] = 4 & v["MISMATCHES"] = 0, "reference passes verification"
same = .array~new
do x over c
  if datatype(x, "W") then same~append(x || ".0")
  else same~append(x || "0")
end
call check job~verify(.GpuTensor~new("FLOAT32", .array~of(2, 2), same))["OK"] == .true, "19.0 and 19 (0.50 and 0.5) are the same number"
wrong = c~copy
wrong[3] = wrong[3] + 0.0625
v = job~verify(.GpuTensor~new("FLOAT32", .array~of(2, 2), wrong))
call check v["OK"] == .false & v["MISMATCHES"] = 1, "one value off by 1/16 is caught"
call check v["FIRST"]~pos("C(2,1)") > 0, "and named:" v["FIRST"]
v = job~verify(.GpuTensor~new("FLOAT32", .array~of(1, 4), c))
call check v["OK"] == .false & v["FIRST"]~pos("1x4") > 0, "wrong shape is caught:" v["FIRST"]
call check job~verify("nonsense")["OK"] == .false, "a non-tensor is caught"

/* the task */
t = job~task("FP16", "INTEL_NPU", 30)
call check t~operation == "matrix.matmul@1" & t~computePrecision == "FP16" & t~model == "INTEL_NPU", "task carries operation, precision and model"

/* refusals */
call check raises("new", 4, 33, 4), "K over 32 refused (FP16 exactness)"
call check raises("new", 0, 4, 4), "a zero size refused"
call check raises("new", 300, 30, 300), "over 65,536 elements refused"
call check raises("provider", "cuda", "/dev/null"), "an unknown provider kind refused"

/* 0.1-dev2: auto (GpuPlacement) and store= */
if workDir \== "" then do
  address system "mkdir -p '" || workDir || "'"
  .GpuKitFiles~writeLines(workDir || "/fx.conf", .array~of("state_dir" workDir || "/fx", "mode FIXTURE", "worker_rexx" workerRexx, "provider_id colab-fixture"))
  .GpuKitFiles~writeLines(workDir || "/providers.txt", .array~of("state_dir" workDir || "/placement", "included colab" workDir || "/fx.conf"))
  auto = .GpuMatmulJob~providerFor("auto", workDir || "/providers.txt")
  call check auto~id~left(10) == "placement@", "auto is GpuPlacement:" auto~id
  call check auto~providers[1] == "INCLUDED colab-fixture", "over the providers file"
  .GpuKitFiles~writeLines(workDir || "/store.conf", .array~of("authority_root /nonexistent"))
  call check raisesStore(auto, workDir || "/store.conf"), "a store config without object_root etc. is refused"
end

say "RESULT" .local~t.pass "PASS," .local~t.fail "FAIL"
if .local~t.fail > 0 then exit 1
exit 0

broken:
  say "test_job: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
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

raisesStore: procedure
  use strict arg provider, path
  signal on syntax name raisedStore
  ignore = .GpuMatmulJob~storeFor(provider, path)
  return .false
raisedStore:
  return .true

raises: procedure
  use strict arg what, x, y, z = ""
  signal on syntax name raised
  if what == "provider" then ignore = .GpuMatmulJob~providerFor(x, y)
  else ignore = .GpuMatmulJob~new(x, y, z)
  return .false
raised:
  return .true

::requires "GpuMatmulJob.cls"
