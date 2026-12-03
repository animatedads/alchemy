/* colab_worker.rex - runs one rexx-gpu job on a Colab GPU, start to confirmed release.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5), 0.1-dev2/dev3; the operation,
   kernel and transport it drives are ChatGPT's (0.1-dev1).

   Started detached by ColabGpuProvider (oorexx_gpu_provider_kit). LIVE needs
   ooRexx r13704+ (Josep Maria Blasco's ooRexx/Python bridge); FIXTURE loads
   no bridge and talks to nothing.

   usage: rexx colab_worker.rex run JOBDIR

   Order, so nothing is ever left running:
     1. session.txt, and the account's assignments as they were
        (endpoints_before.txt), are written BEFORE Colab is asked for anything;
     2. allocate (google-colab-cli's own `new`, via the bridge); endpoint.txt;
     3. attach and run ChatGPT's matmul through the resident library transport;
     4. release the session and CONFIRM it against the account's assignments,
        whatever happened in 3;
     5. outcome.txt, last. SUCCEEDED only with a confirmed release.
*/
parse arg verb jobDir
jobDir = jobDir~strip
if verb \== "run" then do
  say "usage: rexx colab_worker.rex run JOBDIR"
  exit 2
end
.local~cw.jobDir = jobDir
signal on syntax name broken
call progress "worker" .ColabWorkerKit~module_version "pid" SysQueryProcess("PID") "started"
request = .ColabWorkerKit~readRequest(jobDir)
mode = request["MODE"]
if mode == "LIVE" then do
  control = .context~package~loadPackage("ColabSessionControl.cls")~findClass("ColabSessionControl")~new
  factory = .context~package~loadPackage("ColabUpstreamTransport.cls")~findClass("ColabUpstreamFactory")~new
end
else do
  fixtures = .context~package~loadPackage("ColabFixtures.cls")
  control = fixtures~findClass("ColabFixtureControl")~new(request["STATE_DIR"] || "/fixture_assignments.txt", request["FIXTURE_BEHAVIOUR"])
  factory = fixtures~findClass("ColabFixtureFactory")~new(.ColabWorkerKit~transportMode(request["FIXTURE_BEHAVIOUR"]))
end
name = request["SESSION"]
lines = .array~new
lines~append("EXECUTION_MODE=" || mode)
lines~append("COLAB_SESSION=" || name)
lines~append("REQUESTED_GPU=" || request["GPU"])
lines~append("WORKER_VERSION=" || .ColabWorkerKit~module_version)
before = .ColabWorkerKit~usage(control)
lines~append("COMPUTE_UNITS_BEFORE=" || before["BALANCE"])

/* 1-2: name first, then the session. */
.GpuKitFiles~writeLines(jobDir || "/session.txt", .array~of(name))
.local~cw.control = control
.local~cw.name = name
listed = .ColabWorkerKit~attempt(control, "ENDPOINTS")
before = .nil
if listed~hasIndex("VALUE") then do
  before = listed["VALUE"]
  .GpuKitFiles~writeLines(jobDir || "/endpoints_before.txt", before)
end
.local~cw.before = before
.local~cw.asked = .true
call time "R"
call progress "asking Colab for a" request["GPU"] "session" name
allocation = .ColabWorkerKit~attempt(control, "ALLOCATE", name, request["GPU"])
if allocation~hasIndex("ERROR") then do
  /* The request may still have produced an assignment: find it and release it,
     confirmed only with proof (0.1-dev3). */
  .local~cw.releasing = .true
  released = .ColabWorkerKit~releaseUnknown(control, name, before)
  lines~append("RELEASE_CONFIRMED=" || .ColabWorkerKit~yesNo(released["CONFIRMED"]))
  lines~append("RELEASE_DETAIL=" || released["DETAIL"])
  if released~hasIndex("SUSPECT_ENDPOINTS") then lines~append("SUSPECT_ENDPOINTS=" || released["SUSPECT_ENDPOINTS"])
  lines~append("SESSION_SECONDS=" || format(time("E"), , 3))
  call finish "FAILED", lines, "COLAB_ALLOCATE_FAILED", allocation["ERROR"]
  exit 0
end
endpoint = allocation["VALUE"]["ENDPOINT"]
.GpuKitFiles~writeLines(jobDir || "/endpoint.txt", .array~of(endpoint))
.local~cw.endpoint = endpoint
lines~append("ACCELERATOR_GRANTED=" || allocation["VALUE"]["ACCELERATOR"])
call progress "session" name "allocated (" || allocation["VALUE"]["ACCELERATOR"] || ")"
if request["FIXTURE_BEHAVIOUR"] == "slow" then call SysSleep 6
/* FIXTURE only: an unexpected condition after allocation, to prove the
   session is still released (0.1-dev4). Never in LIVE. */
if mode == "FIXTURE" & request["FIXTURE_BEHAVIOUR"] == "crash" then raise syntax 88.900 array("fixture: deliberate worker condition after allocation")

/* 3: ChatGPT's operation, through the resident library transport. */
task = .ColabWorkerKit~task(request, jobDir)
run = .ColabWorkerKit~attempt(.ColabGpuWorker, "EXECUTE", factory, name, request["NAMESPACE"], task)
call progress "operation" .ColabWorkerKit~yesNo(\run~hasIndex("ERROR"))

/* 4: release, confirmed, whatever happened in 3. */
.local~cw.releasing = .true
released = control~release(name, endpoint)
sessionSeconds = format(time("E"), , 3)
call progress "release confirmed=" || .ColabWorkerKit~yesNo(released["CONFIRMED"]) released["DETAIL"]
lines~append("RELEASE_CONFIRMED=" || .ColabWorkerKit~yesNo(released["CONFIRMED"]))
lines~append("RELEASE_DETAIL=" || released["DETAIL"])
lines~append("SESSION_SECONDS=" || sessionSeconds)
after = .ColabWorkerKit~usage(control)
lines~append("COMPUTE_UNITS_AFTER=" || after["BALANCE"])
lines~append("ACTIVE_ASSIGNMENTS_AFTER=" || after["ASSIGNMENTS"])

if run~hasIndex("ERROR") then do
  call finish "FAILED", lines, "COLAB_EXECUTION_FAILED", run["ERROR"]
  exit 0
end
ev = run["VALUE"]
do key over .array~of("DEVICE_KIND", "DEVICE_NAME", "GPU_SECONDS", "ACTUAL_PRECISION", "METER_SOURCE", "VRAM_BYTES", "ENDPOINT")
  lines~append(key || "=" || ev[key])
end
/* 5: outputs, then the outcome. Values and the VM's own bytes both go to the
   provider, which checks one against the other and hashes the bytes. */
c = ev["RESULT"]["C"]
bytes = x2c(ev["RESULT_BYTES_HEX"])
.GpuKitFiles~writeText(jobDir || "/C.f32", bytes)
text = .array~new
do v over c~payload
  text~append(.ColabWorkerKit~rexxNumber(v))
end
.GpuKitFiles~writeLines(jobDir || "/C.txt", text)
shape = c~shape
lines~append("OUTPUT C FLOAT32" shape[1] || "," || shape[2] "C.txt C.f32" .SHA256~new(bytes)~digest~lower bytes~length)
if \released["CONFIRMED"] then do
  call finish "FAILED", lines, "RELEASE_UNCONFIRMED", "the result was computed but session" name "may still be assigned:" released["DETAIL"] || "; run colab_control.rex reap"
  exit 0
end
call finish "SUCCEEDED", lines, "", ""
exit 0

broken:
  say "colab_worker: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  detail = condition("D")
  if co \== .nil then detail = co~message
  lines = .array~new
  /* A session was asked for and its release had not started: release it now
     (0.1-dev3). A condition inside the release itself is not retried here. */
  if .local~cw.asked == .true then do
    if .local~cw.releasing \== .true then call releaseAfterCondition lines
    else do
      lines~append("RELEASE_CONFIRMED=NO")
      lines~append("RELEASE_DETAIL=the release itself raised a condition; run colab_control.rex release on this job")
    end
  end
  call finish "FAILED", lines, "WORKER_CONDITION", "rc" rc "line" sigl || ":" detail
  exit 1

releaseAfterCondition: procedure
  use strict arg lines
  .local~cw.releasing = .true
  signal on syntax name releaseBroken
  endpoint = .local~cw.endpoint
  if endpoint == .nil then released = .ColabWorkerKit~releaseUnknown(.local~cw.control, .local~cw.name, .local~cw.before)
  else released = .local~cw.control~release(.local~cw.name, endpoint)
  call progress "release after condition confirmed=" || .ColabWorkerKit~yesNo(released["CONFIRMED"]) released["DETAIL"]
  lines~append("RELEASE_CONFIRMED=" || .ColabWorkerKit~yesNo(released["CONFIRMED"]))
  lines~append("RELEASE_DETAIL=" || released["DETAIL"])
  if released~hasIndex("SUSPECT_ENDPOINTS") then lines~append("SUSPECT_ENDPOINTS=" || released["SUSPECT_ENDPOINTS"])
  return
releaseBroken:
  lines~append("RELEASE_CONFIRMED=NO")
  lines~append("RELEASE_DETAIL=the release raised a condition too; run colab_control.rex release on this job")
  return

finish: procedure
  use strict arg state, lines, code, detail
  out = .array~of("STATE=" || state)
  do line over lines
    out~append(line)
  end
  if code \== "" then do
    out~append("ERROR_CODE=" || code)
    out~append("ERROR_DETAIL=" || detail~string~translate("  ", "0d0a"x))
  end
  call progress "outcome" state code
  .GpuKitFiles~writeLinesAtomic(.local~cw.jobDir || "/outcome.txt", out)
  return

progress: procedure
  use strict arg text
  s = .stream~new(.local~cw.jobDir || "/progress.log")
  ignore = s~open("WRITE APPEND")
  ignore = s~lineOut(date("S") time("N") text~translate("  ", "0d0a"x))
  ignore = s~close
  return

::requires "ColabWorkerKit.cls"
