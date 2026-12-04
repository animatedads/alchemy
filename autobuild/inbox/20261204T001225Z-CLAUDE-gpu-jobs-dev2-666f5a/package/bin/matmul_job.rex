/* matmul_job.rex - multiply two matrices on an accelerator, as a plain ooRexx job.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_jobs 0.1-dev2.

   usage: rexx matmul_job.rex PROVIDER CONFIG REPORT [PRECISION] [MODEL] [MxKxN] [ID] [store=STORECONF]

     PROVIDER   auto | intel | colab | huggingface
                auto: GpuPlacement chooses (local, then included quota, then paid)
     CONFIG     that provider's config file; for auto, the providers file
     store=     commit C to the Storage Fabric through ChatGPT's GpuStorageProvider
                (oorexx_gpu_storage); STORECONF names authority_root, object_root,
                node, vendor, site and safety SAFE
     REPORT     report file to write; the run log goes to REPORT.log
     PRECISION  EXACT | FP16 | BF16   default: intel and auto FP16, colab EXACT
     MODEL      accelerator wanted    default: intel INTEL_NPU, colab T4, auto ANY
     MxKxN      sizes, K <= 32        default 32x24x16
     ID         request ID            default matmul-PROVIDER-MxKxN-PRECISION-stamp
                (the same ID again returns the committed result; nothing reruns)

   The script asks .Gpu for C = A x B and never names a device, a session or
   Python: the provider does that. Every value of C is then checked against
   ooRexx's own arithmetic, which is exact for these inputs (see
   GpuMatmulJob.cls). Exit 0 only when the job SUCCEEDED and every value
   agrees. Runs on ooRexx r13196; the provider's worker needs r13704+ with the
   ooRexx/Python bridge (worker_rexx in CONFIG).
*/
parse arg kind configPath reportPath rest
storeConfig = ""
positional = ""
do w over rest~space~makeArray(" ")
  if w~left(6)~lower == "store=" then storeConfig = w~substr(7)
  else positional = positional w
end
parse var positional precision model size requestId .
if reportPath == "" then do
  say "usage: rexx matmul_job.rex PROVIDER CONFIG REPORT [PRECISION] [MODEL] [MxKxN] [ID] [store=STORECONF]"
  exit 2
end
if precision == "" then do
  if kind == "colab" then precision = "EXACT"
  else precision = "FP16"
end
if model == "" then do
  select
    when kind == "colab" then model = "T4"
    when kind == "auto" then model = "ANY"
    otherwise model = "INTEL_NPU"
  end
end
if size == "" then size = "32x24x16"
parse var size m "x" k "x" n
if requestId == "" then requestId = "matmul-" || kind || "-" || size || "-" || precision~lower || "-" || date("S") || time("S")~changeStr(":", "")
maxSeconds = 30
if kind \== "intel" then maxSeconds = 60
signal on syntax name broken
log = .GpuKitLog~new(reportPath || ".log", .true, "gpu-job")
.local~job.log = log
log~say("matmul job" requestId": C = A x B," m || "x" || k "x" k || "x" || n || "," precision "on" kind "model" model)
job = .GpuMatmulJob~new(m, k, n)
provider = .GpuMatmulJob~providerFor(kind, configPath)
if kind == "auto" then log~say("placement over:" provider~providers~makeString("L", ", "))
store = .nil
if storeConfig \== "" then do
  wrapped = .GpuMatmulJob~storeFor(provider, storeConfig)
  provider = wrapped[1]
  store = wrapped[2]
  log~say("results commit to the Storage Fabric through" provider~id)
end
gpu = .Gpu~new(provider)
log~say("provider" provider~id "mode" provider~executionMode)
handle = gpu~submit(job~task(precision, model, maxSeconds), requestId)
log~say("submitted:" handle~state)
/* Wait in steps, so the run log shows it is alive. */
call time "R"
limit = 1200
do while \handle~terminal & time("E") < limit
  handle~wait(30)
  if \handle~terminal then log~say("still" handle~state "after" format(time("E"), , 0) "s")
end
state = handle~state
ev = handle~evidence
log~say("final:" state)
verdict = .nil
if state == "SUCCEEDED" then do
  verdict = job~verify(handle~result["C"])
  if verdict["OK"] then log~say("VERIFIED: all" verdict["COUNT"] "values of C equal ooRexx's arithmetic")
  else log~say("WRONG:" verdict["MISMATCHES"] "of" verdict["COUNT"] "values differ:" verdict["FIRST"])
  if store \== .nil then do
    /* Read the committed object back from the Fabric, independently. */
    stored = store~storedTensor(handle)
    log~say("stored in the Fabric:" stored~payload~objectId stored~shape~makeString("L", "x"))
  end
end
call writeReport reportPath, requestId, kind, model, precision, size, job, handle, ev, verdict
log~close
if state \== "SUCCEEDED" then exit 1
if \verdict["OK"] then exit 1
exit 0

broken:
  co = condition("O")
  detail = condition("D")
  if co \== .nil then detail = co~message
  say "matmul_job: SYNTAX rc=" || rc "line" sigl || ":" detail
  if .local~job.log \== .nil then .local~job.log~say("ABORTED: rc" rc "line" sigl || ":" detail)
  exit 3

writeReport: procedure
  use strict arg path, requestId, kind, model, precision, size, job, handle, ev, verdict
  lines = .array~new
  lines~append("Architecture: Tom Dyer")
  lines~append("Coding: Claude (Opus 5.5): oorexx_gpu_jobs" .GpuMatmulJob~module_version || ", provider kit, placement, Intel and Colab providers; ChatGPT: Gpu.cls contract, Storage Fabric completion, Colab transport, kernel and operation, Hugging Face provider")
  lines~append("Report written by: matmul_job.rex (no model wrote this text)")
  lines~append("")
  lines~append("job              " requestId)
  lines~append("operation         C = A x B," size "(MxKxN), FLOAT32 in and out")
  lines~append("asked for        " kind "model" model "precision" precision)
  lines~append("state            " handle~state)
  width = 0
  do key over ev~allIndexes
    width = max(width, key~length)
  end
  do key over ev~allIndexes~sort
    lines~append(left(key, width + 1) ev[key])
  end
  lines~append("")
  if verdict == .nil then lines~append("verification      not done: the job did not succeed")
  else do
    if verdict["OK"] then lines~append("verification      VERIFIED: all" verdict["COUNT"] "values equal ooRexx's arithmetic exactly")
    else lines~append("verification      WRONG:" verdict["MISMATCHES"] "of" verdict["COUNT"] "values differ:" verdict["FIRST"])
    c = handle~result["C"]~payload
    want = job~reference
    first = ""
    rexx = ""
    do i = 1 to min(job~n, 8)
      first = first c[i]
      rexx = rexx want[i]
    end
    lines~append("C row 1 (device)  " first~strip)
    lines~append("C row 1 (ooRexx)  " rexx~strip)
  end
  s = .stream~new(path)
  if s~open("WRITE REPLACE") \== "READY:" then return
  do line over lines
    ignore = s~lineOut(line)
  end
  s~close
  do line over lines
    say line
  end
  return

::requires "GpuMatmulJob.cls"
::requires "GpuProviderKit.cls"
