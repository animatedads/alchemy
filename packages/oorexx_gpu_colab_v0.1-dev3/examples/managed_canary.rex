/* managed_canary.rex - one Colab GPU job through the whole 0.1-dev3 lifecycle.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev3.

   usage: rexx managed_canary.rex CONFIG [REQUEST_ID]

   The provider allocates a Colab session for the job, runs the 2x2 canary on
   its GPU, releases the session and confirms the release, then commits a
   verified result. Prints the evidence. Exit 0 only for C = 19 22 43 50 with
   a confirmed release. Runs on r13196; the worker named in CONFIG must be
   r13704+ with the ooRexx/Python bridge.
*/
parse arg configPath requestId
if configPath == "" then do
  say "usage: rexx managed_canary.rex CONFIG [REQUEST_ID]"
  exit 2
end
if requestId == "" then requestId = "managed-canary-" || date("S") || time("S")~changeStr(":", "")
signal on syntax name broken
provider = .ColabGpuProvider~new(.ColabGpuConfig~new(configPath))
gpu = .Gpu~new(provider, provider~executionMode == "FIXTURE")
inputs = .directory~new
inputs["A"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(1, 2, 3, 4))
inputs["B"] = .GpuTensor~new("FLOAT32", .array~of(2, 2), .array~of(5, 6, 7, 8))
say "request" requestId "mode" provider~executionMode
job = gpu~submit(.GpuTask~new("matrix.matmul@1", inputs, .array~of("C"), 30, .directory~new, "ANY_GPU"), requestId)
say "submitted:" job~state
job~wait(900)
say "final:" job~state
ev = job~evidence
do key over ev~allIndexes~sort
  say "  " key "=" ev[key]
end
if job~state \== "SUCCEEDED" then exit 1
c = job~result["C"]~payload~makeString("L", " ")
say "C =" c
if c \== "19 22 43 50" then exit 1
if ev["RELEASE_CONFIRMED"] \== "YES" then exit 1
exit 0
broken:
  say "managed_canary: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "  " co~message
  exit 3
::requires "Gpu.cls"
::requires "ColabGpuProvider.cls"
