/* ColabWorkerKit.cls - helpers for bin/colab_worker.rex and bin/colab_control.rex.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev4.
*/

::requires "ColabGpu.cls"

::class ColabWorkerKit public
::method module_version class
  return "0.1-dev4"
::method module_lastChanged class
  return "2026-12-03"

::method readRequest class
  use strict arg jobDir
  request = .directory~new
  request["INPUTS"] = .array~new
  request["PARAMS"] = .directory~new
  request["FIXTURE_BEHAVIOUR"] = "normal"
  do line over .GpuKitFiles~lines(jobDir || "/request.txt")
    parse var line key rest
    if key == "" then iterate
    select
      when key == "INPUT" then request["INPUTS"]~append(rest~strip)
      when key == "PARAM" then do
        parse var rest pkey pvalue
        request["PARAMS"][pkey] = pvalue~strip
      end
      otherwise request[key] = rest~strip
    end
  end
  return request

::method task class
  /* The same GpuTask the provider was given, rebuilt from the job files. */
  use strict arg request, jobDir
  inputs = .directory~new
  do spec over request["INPUTS"]
    parse var spec name dtype shapeText file .
    parse var shapeText rows "," cols
    values = .array~new
    do v over .GpuKitFiles~lines(jobDir || "/" || file)
      values~append(v~strip)
    end
    inputs[name] = .GpuTensor~new(dtype, .array~of(rows, cols), values)
  end
  return .GpuTask~new(request["OPERATION"], inputs, request["OUTPUTS"]~makeArray(" "), request["MAX_GPU_SECONDS"], request["PARAMS"], request["MODEL"], request["MIN_VRAM_BYTES"])

::method attempt class
  /* receiver~message(args...) -> Directory VALUE, or ERROR with the condition's message. */
  use arg receiver, message
  answer = .directory~new
  args = arg(3, "A")
  signal on syntax name failed
  answer["VALUE"] = receiver~sendWith(message, args)
  return answer
failed:
  co = condition("O")
  say "colab_worker:" message "raised rc=" || rc "line" sigl condition("C") condition("D")
  if co \== .nil then answer["ERROR"] = co~message
  else answer["ERROR"] = "rc" rc condition("D")
  return answer

::method usage class
  use strict arg control
  u = .directory~new
  u["BALANCE"] = "UNKNOWN"
  u["RATE"] = "UNKNOWN"
  u["ASSIGNMENTS"] = "UNKNOWN"
  got = self~attempt(control, "USAGE")
  if got~hasIndex("VALUE") then return got["VALUE"]
  return u

::method releaseUnknown class
  /* Release after an allocation that failed, when no endpoint.txt was written.
     A failed `new` can still have produced an assignment (Google assigned the VM,
     then something on our side failed). Endpoint first from the session store
     by name; if none, compare the account's assignments with BEFORE (taken just
     before allocating). Confirmed only with proof. An endpoint that appeared
     but cannot be proved this job's is reported as SUSPECT_ENDPOINTS, never
     unassigned automatically: it may be someone else's session.
     0.1-dev3, Claude (Opus 5.5). */
  use strict arg control, name, before
  endpoint = control~recordedEndpoint(name)
  if endpoint \== "" then return control~release(name, endpoint)
  ignore = self~attempt(control, "RELEASE", name, "", 1)
  answer = .directory~new
  answer["ATTEMPTS"] = 1
  answer["SUSPECT_ENDPOINTS"] = ""
  if before == .nil then do
    answer["CONFIRMED"] = .false
    answer["DETAIL"] = "no endpoint recorded and no list of the account's assignments from before allocation: cannot confirm; check `colab status`"
    return answer
  end
  gained = ""
  do e over control~endpoints
    if \before~hasItem(e) then gained = gained e
  end
  gained = gained~strip
  answer["SUSPECT_ENDPOINTS"] = gained
  if gained == "" then do
    answer["CONFIRMED"] = .true
    answer["DETAIL"] = "no endpoint recorded, and the account gained no assignment while this job allocated: nothing to release"
    return answer
  end
  answer["CONFIRMED"] = .false
  answer["DETAIL"] = "allocation failed, but the account gained" gained "while this job allocated. Not released automatically: it cannot be proved this job's. Check `colab status`"
  return answer

::method rexxNumber class
  /* A FLOAT32 value as Python's repr gives it, written as a Rexx number:
     19.0 -> 19, -0.0 -> 0, 1e-05 -> 1E-05 (the same rule as oorexx_gpu_intel).
     Text only: the provider still checks every value against the bytes. */
  use strict arg v
  v = v~string~upper
  if v~pos("E") = 0 then if v~pos(".") > 0 then v = v~strip("T", "0")~strip("T", ".")
  if v == "-0" | v == "" then return "0"
  return v

::method endpointList class
  /* One endpoint per line, or .nil when the file was never written. */
  use strict arg path
  if \.GpuKitFiles~exists(path) then return .nil
  list = .array~new
  do line over .GpuKitFiles~lines(path)
    if line~strip \== "" then list~append(line~strip)
  end
  return list

::method transportMode class
  /* Fixture behaviours that belong to the transport rather than the session. */
  use strict arg behaviour
  if wordpos(behaviour, "kernel-error bad-bytes cpu wrong-model") > 0 then return behaviour
  return "normal"

::method yesNo class
  use strict arg flag
  if flag == .true then return "YES"
  return "NO"

::method keyValues class
  use strict arg path
  d = .directory~new
  if \.GpuKitFiles~exists(path) then return d
  do line over .GpuKitFiles~lines(path)
    parse var line key rest
    if key \== "" then d[key] = rest~strip
  end
  return d
