/* ColabWorkerKit.cls - helpers for bin/colab_worker.rex and bin/colab_control.rex.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_colab 0.1-dev2.
*/

::requires "ColabGpu.cls"

::class ColabWorkerKit public
::method module_version class
  return "0.1-dev2"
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
