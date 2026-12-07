/* Alchemy GPU interface 0.1-dev3. Architecture: Tom Dyer. Code: ChatGPT.
   Native ooRexx object boundary. No network or CPU emulation is implicit. */
::class GpuTensor public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::attribute dtype get
::attribute elements get
::method init
  expose dtype shape payload elements
  use strict arg dtype, shape, payload
  numeric digits 30
  call gpuToken dtype, "Tensor dtype"
  dtype = translate(dtype)
  if words(dtype) \= 1 | wordpos(dtype, "FLOAT32 FLOAT64 INT32 INT64 UINT8 BOOL") = 0 then call gpuFail "Unsupported tensor dtype"
  if \shape~isA(.Array) then call gpuFail "Shape must be an Array"
  if shape~dimension > 1 then call gpuFail "Shape must be a one-dimensional Array"
  shape = shape~copy
  elements = 1
  do i = 1 to shape~size
    if \shape~hasIndex(i) then call gpuFail "Sparse shape"
    n = shape[i]
    call gpuWhole n, 0, "Dimension"
    elements = elements * n
  end
  if payload~isA(.GpuArtifact) then do
    widths = .directory~new
    widths~setEntry("FLOAT32", 4)
    widths~setEntry("FLOAT64", 8)
    widths~setEntry("INT32", 4)
    widths~setEntry("INT64", 8)
    widths~setEntry("UINT8", 1)
    widths~setEntry("BOOL", 1)
    if payload~bytes \= elements * widths[dtype] then call gpuFail "Tensor artifact size does not match shape and dtype"
    if payload~mediaType \== "application/x-rexx-gpu-tensor-le" then call gpuFail "Tensor artifact format must be canonical little-endian"
    return
  end
  if \payload~isA(.Array) then call gpuFail "Tensor payload must be Array or GpuArtifact"
  if payload~dimension > 1 then call gpuFail "Tensor payload must be a one-dimensional Array"
  if payload~size \= elements then call gpuFail "Tensor element count mismatch"
  payload = payload~copy
  do i = 1 to payload~size
    if \payload~hasIndex(i) then call gpuFail "Sparse tensor payload"
    v = payload[i]
    if \v~isA(.String) then call gpuFail "Tensor element must be numeric"
    if \datatype(v, "N") then call gpuFail "Tensor element must be numeric"
    select
      when dtype = "UINT8" then do
        call gpuWhole v, 0, "UINT8"
        if v > 255 then call gpuFail "UINT8 overflow"
      end
      when dtype = "BOOL" then do
        if v \= 0 & v \= 1 then call gpuFail "BOOL requires 0 or 1"
      end
      when dtype = "INT32" then do
        call gpuWhole v, -2147483648, "INT32"
        if v > 2147483647 then call gpuFail "INT32 overflow"
      end
      when dtype = "INT64" then do
        call gpuWhole v, -9223372036854775808, "INT64"
        if v > 9223372036854775807 then call gpuFail "INT64 overflow"
      end
      when dtype = "FLOAT32" then do
        if abs(v) > 3.4028234663852886E38 then call gpuFail "FLOAT32 overflow"
      end
      when dtype = "FLOAT64" then do
        if abs(v) > 1.7976931348623157E308 then call gpuFail "FLOAT64 overflow"
      end
    end
  end
::method shape
  expose shape
  use strict arg
  return shape~copy
::method payload
  expose payload
  use strict arg
  if payload~isA(.Array) then return payload~copy
  return payload

::class GpuArtifact public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::attribute objectId get
::attribute sha256 get
::attribute bytes get
::attribute mediaType get
::method init
  expose objectId sha256 bytes mediaType
  use strict arg objectId, sha256, bytes, mediaType
  call gpuText objectId, "Storage Fabric object ID"
  call gpuText mediaType, "Media type"
  if \sha256~isA(.String) then call gpuFail "Invalid SHA-256"
  if length(sha256) \= 64 | verify(translate(sha256), "0123456789ABCDEF") \= 0 then call gpuFail "Invalid SHA-256"
  sha256 = translate(sha256)
  call gpuWhole bytes, 0, "Artifact bytes"

::class GpuTask public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::attribute operation get
::attribute maxGpuSeconds get
::attribute model get
::attribute minVramBytes get
::attribute computePrecision get
::method init
  expose operation inputs outputs params maxGpuSeconds model minVramBytes computePrecision
  use strict arg operation, inputs, outputs, maxGpuSeconds, params = (.directory~new), model = "ANY", minVramBytes = 0
  call gpuToken operation, "Operation"
  parse var operation opname "@" version
  if opname = "" | version = "" then call gpuFail "Operation must include @version"
  if verify(version, "0123456789") \= 0 | left(version,1) = "0" then call gpuFail "Require positive canonical integer operation version"
  call gpuWhole version, 1, "Operation version"
  call gpuToken model, "Accelerator model"
  call gpuWhole minVramBytes, 0, "Minimum VRAM"
  call gpuWhole maxGpuSeconds, 1, "Maximum GPU seconds"
  inputs = gpuValues(inputs)
  if \outputs~isA(.Array) then call gpuFail "Output names must be Array"
  if outputs~dimension \= 1 | outputs~size = 0 then call gpuFail "Declare at least one output"
  outputs = outputs~copy
  seen = .directory~new
  do i = 1 to outputs~size
    if \outputs~hasIndex(i) then call gpuFail "Sparse output names"
    name = outputs[i]
    call gpuToken name, "Output name"
    if seen~hasIndex(name) then call gpuFail "Duplicate output name"
    seen[name] = .true
  end
  if \params~isA(.Directory) then call gpuFail "Parameters must be Directory"
  params = params~copy
  do name over params~allIndexes
    call gpuToken name, "Parameter name"
    if \params[name]~isA(.String) then call gpuFail "Parameters must be scalar strings"
  end
  computePrecision="EXACT"
  if params~hasIndex("COMPUTE_PRECISION") then computePrecision=params["COMPUTE_PRECISION"]
  call gpuToken computePrecision, "Compute precision"
  if wordpos(computePrecision,"EXACT BF16 FP16 INT8")=0 then call gpuFail "Unknown compute precision"

::method inputs
  expose inputs
  use strict arg
  return inputs~copy
::method outputs
  expose outputs
  use strict arg
  return outputs~copy
::method parameters
  expose params
  use strict arg
  return params~copy

/* Implementations must be explicitly bound by the composition root. */
::class GpuProvider public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::method id abstract
::method executionMode abstract
::method capabilities abstract
::method quota abstract
::method submit abstract
::method status abstract
::method cancel abstract

::class Gpu public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::method configureDefault class
  expose defaultProvider
  use strict arg provider
  if provider \== .nil then if \provider~isA(.GpuProvider) then call gpuFail "Default must be a GpuProvider"
  defaultProvider=provider
::method defaultProvider class
  expose defaultProvider
  if symbol("defaultProvider")="LIT" then return .nil
  return defaultProvider
::method init
  expose provider
  use strict arg provider=.nil, allowFixture = .false
  if provider==.nil then provider=.Gpu~defaultProvider
  if \provider~isA(.GpuProvider) then call gpuFail "Bind a GpuProvider explicitly"
  call gpuToken provider~id, "Provider ID"
  mode = provider~executionMode
  if mode \== "LIVE" & mode \== "FIXTURE" then call gpuFail "Unknown provider execution mode"
  if mode == "FIXTURE" & allowFixture \== .true then call gpuFail "Fixture requires explicit opt-in"
::method capabilities
  expose provider
  use strict arg
  return provider~capabilities
::method quota
  expose provider
  use strict arg
  q = provider~quota
  if \q~isA(.Directory) then call gpuFail "Invalid quota report"
  do name over "SOURCE OBSERVED_AT PERIOD_START PERIOD_END"~makeArray(" ")
    if \q~hasIndex(name) then call gpuFail "Missing quota field:" name
    call gpuText q[name], "Quota" name
  end
  do name over "LIMIT_SECONDS AVAILABLE_SECONDS RESERVED_SECONDS CONSUMED_SECONDS CHARGED_SECONDS"~makeArray(" ")
    if \q~hasIndex(name) then call gpuFail "Missing quota field:" name
    v = q[name]
    if \v~isA(.String) then call gpuFail "Invalid quota field:" name
    if v == "UNKNOWN" then iterate
    if \datatype(v, "N") then call gpuFail "Invalid quota field:" name
    if v < 0 then call gpuFail "Negative quota field:" name
  end
  /* Quota is an observation, never an admission or reservation. */
  return q~copy
::method submit
  expose provider
  use strict arg task, requestId
  call gpuRequest task, requestId
  /* No retry: on ambiguous outcome caller attaches using the same ID. */
  return .GpuJob~new(provider, task, requestId, provider~submit(task, requestId))
::method attach
  expose provider
  use strict arg task, requestId, timeoutSeconds = 10
  call gpuRequest task, requestId
  call gpuWhole timeoutSeconds, 1, "Status timeout"
  /* Non-dispatching; provider must verify the exact original task binding. */
  return .GpuJob~new(provider, task, requestId, provider~status(requestId, task, timeoutSeconds))

::class GpuJob public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-07"
::attribute id get
::method init
  expose provider task id snapshot acceptGate
  use strict arg provider, task, id, initial
  call gpuRequest task, id
  if \provider~isA(.GpuProvider) then call gpuFail "Invalid provider"
  snapshot = .nil
  acceptGate=.object~new
  self~accept(initial,acceptGate)
::method state
  expose snapshot
  use strict arg
  return snapshot["STATE"]
::method terminal
  use strict arg
  return wordpos(self~state, "SUCCEEDED FAILED CANCELLED REJECTED") > 0
::method refresh
  expose provider task id acceptGate
  use strict arg timeoutSeconds = 10
  call gpuWhole timeoutSeconds, 1, "Status timeout"
  if \self~terminal then self~accept(provider~status(id, task, timeoutSeconds),acceptGate)
  return self
::method cancel
  expose provider task id acceptGate
  use strict arg
  if \self~terminal then self~accept(provider~cancel(id, task),acceptGate)
  return self
::method wait
  use strict arg timeoutSeconds, pollSeconds = 1
  call gpuWhole timeoutSeconds, 0, "Wait timeout"
  call gpuWhole pollSeconds, 1, "Poll interval"
  call time "R"
  do while \self~terminal
    remaining = timeoutSeconds - time("E")
    if remaining < 1 then leave
    self~refresh(min(trunc(remaining), 10))
    if self~terminal then leave
    remaining = timeoutSeconds - time("E")
    if remaining > 0 then call SysSleep min(remaining, pollSeconds)
  end
  return self
::method evidence
  expose snapshot
  use strict arg
  r = snapshot~copy
  r~remove("RESULT")
  return r
::method result
  expose snapshot
  use strict arg
  if self~state \== "SUCCEEDED" then call gpuFail "Result is not committed"
  return snapshot["RESULT"]~copy
::method accept
  expose provider task id snapshot acceptGate
  use strict arg incoming, gate
  if gate\==acceptGate then call gpuFail "Snapshot acceptance is internal to this handle"
  numeric digits 30
  if \incoming~isA(.Directory) then call gpuFail "Invalid provider snapshot"
  /* Only scalar evidence and validated result values cross this boundary. */
  mandatory = "ID PROVIDER SEQUENCE STATE EXECUTION_MODE"
  do name over mandatory~makeArray(" ")
    if \incoming~hasIndex(name) then call gpuFail "Missing snapshot field:" name
  end
  if incoming["ID"] \== id | incoming["PROVIDER"] \== provider~id then call gpuFail "Snapshot identity mismatch"
  if incoming["EXECUTION_MODE"] \== provider~executionMode then call gpuFail "Execution mode mismatch"
  call gpuWhole incoming["SEQUENCE"], 0, "Snapshot sequence"
  state = incoming["STATE"]
  call gpuToken state, "Snapshot state"
  if words(state) \= 1 | wordpos(state, "ACCEPTED ADMITTED STAGING SUBMITTING SUBMITTED QUEUED RUNNING COMMITTING CANCEL_REQUESTED HELD UNCERTAIN LOST SUCCEEDED FAILED CANCELLED REJECTED") = 0 then call gpuFail "Unknown job state"
  if snapshot \== .nil then do
    if incoming["SEQUENCE"] < snapshot["SEQUENCE"] then call gpuFail "Stale provider snapshot"
    if incoming["SEQUENCE"] = snapshot["SEQUENCE"] then do
      if state \== snapshot["STATE"] then call gpuFail "Conflicting snapshot sequence"
      return
    end
    if self~terminal then call gpuFail "Terminal state changed"
    /* Polling may skip states. Recovery/cancellation are provider-authoritative. */
  end
  clean = .directory~new
  do name over incoming~allIndexes
    if name == "RESULT" then iterate
    if \incoming[name]~isA(.String) then call gpuFail "Non-scalar snapshot evidence:" name
    clean[name] = incoming[name]
  end
  if state == "SUCCEEDED" then do
    required = "DEVICE_KIND DEVICE_NAME GPU_SECONDS METER_SOURCE CHARGED_SECONDS RECEIPT ACTUAL_PRECISION RESULT"
    do name over required~makeArray(" ")
      if \incoming~hasIndex(name) then call gpuFail "Missing success evidence:" name
    end
    kind=clean["DEVICE_KIND"]
    call gpuToken kind, "Observed accelerator kind"
    if kind=="CPU" then do
      if provider~executionMode\=="FIXTURE" | clean["TEST_FALLBACK"]\=="CPU_REFERENCE" then call gpuFail "CPU is permitted only as explicit test reference"
      if task~model\=="ANY" | task~minVramBytes\=0 | task~computePrecision\=="EXACT" then call gpuFail "CPU reference cannot satisfy accelerator-only or reduced-precision request"
      if clean["GPU_SECONDS"]\==0 | clean["CHARGED_SECONDS"]\==0 then call gpuFail "CPU fixture cannot count GPU seconds or charge"
      if clean["METER_SOURCE"]\=="CPU_REFERENCE_WALL" then call gpuFail "CPU reference meter must be labelled"
      if \clean~hasIndex("CPU_WALL_SECONDS") then call gpuFail "Missing CPU reference timing"
      if \datatype(clean["CPU_WALL_SECONDS"],"N") then call gpuFail "Invalid CPU reference timing"
      if clean["CPU_WALL_SECONDS"]<0 then call gpuFail "Negative CPU reference timing"
    end
    else if wordpos(kind,"GPU NPU MATRIX_ENGINE")=0 then call gpuFail "Unknown accelerator kind"
    if task~model=="ANY_GPU" & kind\=="GPU" then call gpuFail "GPU-only task cannot use a non-GPU accelerator"
    if clean["ACTUAL_PRECISION"] \== task~computePrecision then call gpuFail "Actual compute precision does not match task"
    call gpuText clean["DEVICE_NAME"], "Observed GPU"
    call gpuText clean["METER_SOURCE"], "GPU meter source"
    call gpuText clean["RECEIPT"], "Verified output receipt"
    consumed = clean["GPU_SECONDS"]
    if \datatype(consumed, "N") then call gpuFail "GPU seconds must be numeric"
    if kind\=="CPU" then if consumed <= 0 | consumed > task~maxGpuSeconds then call gpuFail "Invalid or over-budget GPU usage"
    if clean["CHARGED_SECONDS"] \== "UNKNOWN" then do
      if \datatype(clean["CHARGED_SECONDS"], "N") then call gpuFail "Invalid charged seconds"
      if clean["CHARGED_SECONDS"] < 0 then call gpuFail "Invalid charged seconds"
    end
    outputsData = gpuValues(incoming["RESULT"])
    expected = task~outputs
    if outputsData~items \= expected~items then call gpuFail "Output set mismatch"
    do name over expected
      if \outputsData~hasIndex(name) then call gpuFail "Missing declared output:" name
    end
    clean["RESULT"] = outputsData
  end
  else if incoming~hasIndex("RESULT") then call gpuFail "Uncommitted result"
  snapshot = clean

::routine gpuFail
  use strict arg message
  raise syntax 88.900 array(message)

::routine gpuText
  use strict arg value, label
  if \value~isA(.String) then call gpuFail label "must be a string"
  if strip(value) = "" then call gpuFail label "must not be empty"

::routine gpuToken
  use strict arg value, label
  call gpuText value, label
  if length(value) > 128 | verify(value, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-@") \= 0 then call gpuFail "Invalid" label

::routine gpuWhole
  use strict arg value, lower, label
  numeric digits 30
  if \value~isA(.String) then call gpuFail label "must be whole"
  if \datatype(value, "W") then call gpuFail label "must be whole"
  if value < lower then call gpuFail label "below minimum"

::routine gpuValues
  use strict arg values
  if \values~isA(.Directory) then call gpuFail "Named values must be Directory"
  clean = .directory~new
  do name over values~allIndexes
    call gpuToken name, "Value name"
    value = values[name]
    if \value~isA(.GpuTensor) & \value~isA(.GpuArtifact) then call gpuFail "Value must be GpuTensor or GpuArtifact:" name
    clean[name] = value
  end
  return clean

::routine gpuRequest
  use strict arg task, requestId
  if \task~isA(.GpuTask) then call gpuFail "Expected a GpuTask"
  call gpuToken requestId, "Request ID"
