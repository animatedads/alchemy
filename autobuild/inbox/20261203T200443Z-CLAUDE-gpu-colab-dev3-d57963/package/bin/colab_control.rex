/* colab_control.rex - Colab session control for the provider: release, usage, reap.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev3.
   LIVE needs ooRexx r13704+ (the bridge); FIXTURE loads no bridge.

   rexx colab_control.rex release JOBDIR    release a job's session, confirmed
   rexx colab_control.rex usage STATE_DIR   compute-unit balance, rate, assignments
   rexx colab_control.rex reap STATE_DIR    release sessions this provider started and no
                                            live job owns; report, never touch, any other

   Output: KEY=value lines, read by ColabGpuProvider.
*/
parse arg verb target
target = target~strip
signal on syntax name broken
select
  when verb == "release" then do
    stateDir = .ColabWorkerKit~readRequest(target)["STATE_DIR"]
    control = makeControl(stateDir)
    name = .GpuKitFiles~firstLine(target || "/session.txt")
    endpoint = .GpuKitFiles~firstLine(target || "/endpoint.txt")
    if name == "" then do
      say "CONFIRMED=YES"
      say "DETAIL=no session was asked for"
      exit 0
    end
    if endpoint == "" then answer = .ColabWorkerKit~releaseUnknown(control, name, .ColabWorkerKit~endpointList(target || "/endpoints_before.txt"))
    else answer = control~release(name, endpoint)
    lines = .array~of("CONFIRMED=" || .ColabWorkerKit~yesNo(answer["CONFIRMED"]), "DETAIL=" || answer["DETAIL"], "AT=" || .GpuKitFiles~stamp)
    .GpuKitFiles~writeLines(target || "/release.txt", lines)
    do line over lines
      say line
    end
    exit 0
  end
  when verb == "usage" then do
    u = makeControl(target)~usage
    say "BALANCE=" || u["BALANCE"]
    say "RATE=" || u["RATE"]
    say "ASSIGNMENTS=" || u["ASSIGNMENTS"]
    exit 0
  end
  when verb == "reap" then do
    control = makeControl(target)
    live = control~endpoints
    owned = .directory~new
    call SysFileTree target || "/requests/*", "dirs.", "DO"
    do i = 1 to dirs.0
      jobDir = dirs.i~strip || "/job"
      endpoint = .GpuKitFiles~firstLine(jobDir || "/endpoint.txt")
      /* No endpoint.txt: the session store may still know it by the job's name. */
      if endpoint == "" then do
        sessionName = .GpuKitFiles~firstLine(jobDir || "/session.txt")
        if sessionName \== "" then endpoint = control~recordedEndpoint(sessionName)
      end
      if endpoint == "" then iterate
      state = "UNKNOWN"
      do line over .GpuKitFiles~lines(dirs.i~strip || "/snapshot.txt")
        parse var line key "=" rest
        if key == "STATE" then state = rest
      end
      owned[endpoint] = .array~of(jobDir, state)
    end
    released = 0
    do endpoint over live
      if \owned~hasIndex(endpoint) then do
        say "SKIPPED=" || endpoint "not started by this provider: left alone"
        iterate
      end
      jobDir = owned[endpoint][1]
      state = owned[endpoint][2]
      if wordpos(state, "SUBMITTING SUBMITTED RUNNING") > 0 then do
        say "SKIPPED=" || endpoint "job still" state
        iterate
      end
      answer = control~release(.GpuKitFiles~firstLine(jobDir || "/session.txt"), endpoint)
      say "REAPED=" || endpoint "job state" state "confirmed=" || .ColabWorkerKit~yesNo(answer["CONFIRMED"])
      if answer["CONFIRMED"] then released = released + 1
    end
    say "RELEASED=" || released
    exit 0
  end
  otherwise do
    say "usage: rexx colab_control.rex release JOBDIR | usage STATE_DIR | reap STATE_DIR"
    exit 2
  end
end

broken:
  say "colab_control: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then say "ERROR=" || co~message
  exit 1

makeControl: procedure
  use strict arg stateDir
  conf = .ColabWorkerKit~keyValues(stateDir || "/control.conf")
  if conf["MODE"] == "LIVE" then return .context~package~loadPackage("ColabSessionControl.cls")~findClass("ColabSessionControl")~new
  return .context~package~loadPackage("ColabFixtures.cls")~findClass("ColabFixtureControl")~new(conf["FIXTURE_LEDGER"], conf["FIXTURE_BEHAVIOUR"])

::requires "ColabWorkerKit.cls"
