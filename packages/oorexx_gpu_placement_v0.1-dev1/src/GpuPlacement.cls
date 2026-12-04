/* GpuPlacement.cls - choose the accelerator for a GpuTask, so the script never does.

   Architecture: Tom Dyer. Code: Claude (Opus 5.5). Package oorexx_gpu_placement 0.1-dev1.
   Contract: ChatGPT's oorexx_gpu (Gpu.cls). Runs on ooRexx r13196.

   GpuPlacement is itself a GpuProvider. It holds an ordered list of providers,
   each with a cost class, and places each request on the first one that takes it:

     1. LOCAL     hardware here, no charge (the Intel NPU, the AMX engine);
     2. INCLUDED  quota already paid for, used or lost (Colab compute units,
                  Hugging Face ZeroGPU minutes);
     3. PAID      anything that adds a charge.
   Within a class, the order of the providers file.

   Rules:
   - The choice is journalled before any effect: route.log names the provider
     BEFORE its submit is called. A restarted controller sends status, attach,
     cancel and a repeated submit to that same provider.
   - It moves to the next provider ONLY when this one answers REJECTED, which
     the contract defines as refused before dispatch. FAILED, LOST, UNCERTAIN or
     a raised condition never move the request: something may have run.
   - A repeated submit goes to the bound provider's own submit, which is
     idempotent by ID (oorexx_gpu_provider_kit journal): nothing runs twice.
   - The same ID with a different task is refused.
   - If every provider refuses, the request is REJECTED with every reason.

   Wraps unchanged in ChatGPT's GpuStorageProvider (oorexx_gpu_storage):
     .GpuStorageProvider~new(.GpuPlacement~fromFile(path), store)
*/

::class GpuPlacement public subclass GpuProvider
::method module_version class
  return "0.1-dev1"
::method module_version
  return self~class~module_version
::method module_lastChanged class
  return "2026-12-04"
::method module_lastChanged
  return self~class~module_lastChanged

::attribute id get
::attribute stateDir get

::method fromFile class
  /* A plain providers file:
       state_dir PATH
       local    intel        /path/npu.conf
       included colab        /path/colab.conf
       included huggingface  /path/hf.conf
       paid     ...
     '#' starts a comment. Providers are loaded from the packages on REXX_PATH. */
  use strict arg path
  stateDir = ""
  entries = .array~new
  if \.GpuKitFiles~exists(path) then raise syntax 88.900 array("providers file not found:" path)
  do line over .GpuKitFiles~lines(path)
    parse var line first rest
    if first == "" | first~left(1) == "#" then iterate
    if first~lower == "state_dir" then do
      stateDir = rest~strip
      iterate
    end
    parse var rest kind configPath .
    entries~append(.array~of(first~upper, .GpuPlacement~load(kind~lower, configPath)))
  end
  return self~new(stateDir, entries)

::method load class
  /* One provider by kind, from its package on REXX_PATH. */
  use strict arg kind, configPath
  select
    when kind == "intel" then do
      p = .context~package~loadPackage("IntelAccelerator.cls")
      return p~findClass("IntelAcceleratorProvider")~new(p~findClass("IntelAccelConfig")~new(configPath))
    end
    when kind == "colab" then do
      p = .context~package~loadPackage("ColabGpuProvider.cls")
      return p~findClass("ColabGpuProvider")~new(p~findClass("ColabGpuConfig")~new(configPath))
    end
    when kind == "huggingface" then do
      p = .context~package~loadPackage("HFGpuProvider.cls")
      return p~findClass("HFGpuProvider")~new(p~findClass("HFGpuConfig")~new(configPath))
    end
    otherwise raise syntax 88.900 array("provider kind" kind "is not known: intel, colab or huggingface")
  end

::method init
  /* ENTRIES: Array of Array(CLASS, provider), CLASS LOCAL | INCLUDED | PAID. */
  expose stateDir order id mode gate
  use strict arg stateDir, entries
  if stateDir == "" then raise syntax 88.900 array("placement state_dir required")
  if \SysIsFileDirectory(stateDir) then do
    address system "mkdir -p" .GpuKitFiles~quote(stateDir)
    if \SysIsFileDirectory(stateDir) then raise syntax 88.900 array("cannot create placement state_dir" stateDir)
  end
  if \entries~isA(.array) | entries~items = 0 then raise syntax 88.900 array("at least one provider required")
  order = .array~new
  mode = ""
  names = ""
  do rank over .array~of("LOCAL", "INCLUDED", "PAID")
    do e over entries
      if wordpos(e[1], "LOCAL INCLUDED PAID") = 0 then raise syntax 88.900 array("cost class" e[1] "is not LOCAL, INCLUDED or PAID")
      if e[1] \== rank then iterate
      p = e[2]
      if \p~isA(.GpuProvider) then raise syntax 88.900 array("not a GpuProvider:" p)
      if mode == "" then mode = p~executionMode
      if p~executionMode \== mode then raise syntax 88.900 array("providers mix" mode "and" p~executionMode "execution modes")
      if wordpos(p~id, names) > 0 then raise syntax 88.900 array("provider" p~id "listed twice")
      names = names p~id
      order~append(.array~of(rank, p))
    end
  end
  gate = .object~new
  id = "placement@" || .SHA256~new(names~strip)~digest~lower~left(16)

::method executionMode
  expose mode
  return mode

::method providers
  /* Array of "CLASS providerId", in placement order. */
  expose order
  list = .array~new
  do e over order
    list~append(e[1] e[2]~id)
  end
  return list

::method capabilities
  expose order id mode
  caps = .directory~new
  caps["PROVIDER"] = id
  caps["EXECUTION_MODE"] = mode
  caps["PLACEMENT"] = "LOCAL, then INCLUDED, then PAID; next provider only after REJECTED (refused before dispatch)"
  n = 0
  do e over order
    n = n + 1
    caps["PROVIDER_" || n] = e[1] e[2]~id
  end
  caps["PROVIDER_COUNT"] = n
  return caps

::method quota
  /* Not a sum: local hardware has no seconds limit and Colab counts compute
     units. Each provider's own observation is reported beside it. */
  expose order id
  q = .directory~new
  q["SOURCE"] = "placement" id "over" order~items "providers; see PROVIDER_n_* for each"
  q["OBSERVED_AT"] = .GpuKitFiles~stamp
  q["PERIOD_START"] = "UNKNOWN"
  q["PERIOD_END"] = "UNKNOWN"
  do name over .array~of("LIMIT_SECONDS", "AVAILABLE_SECONDS", "RESERVED_SECONDS", "CONSUMED_SECONDS", "CHARGED_SECONDS")
    q[name] = "UNKNOWN"
  end
  n = 0
  do e over order
    n = n + 1
    q["PROVIDER_" || n] = e[1] e[2]~id
    child = self~childQuota(e[2])
    q["PROVIDER_" || n || "_AVAILABLE_SECONDS"] = child["AVAILABLE_SECONDS"]
    q["PROVIDER_" || n || "_SOURCE"] = child["SOURCE"]
  end
  return q

::method childQuota
  use strict arg provider
  signal on syntax name unavailable
  return provider~quota
unavailable:
  co = condition("O")
  d = .directory~new
  d["AVAILABLE_SECONDS"] = "UNKNOWN"
  d["SOURCE"] = "unavailable"
  if co \== .nil then d["SOURCE"] = "unavailable:" co~message~translate("  ", "0d0a"x)
  return d

::method submit
  expose order gate
  use strict arg task, requestId
  dir = self~claim(task, requestId)
  route = self~route(dir)
  if route["FINAL"] == "NONE" then return self~rejected(requestId, route, gate)
  start = 1
  if route["CURRENT"] \== "" then start = self~indexOf(route["CURRENT"])
  attempt = route["ATTEMPTS"]
  do i = start to order~items
    provider = order[i][2]
    /* A provider that refused this request already is not asked again. */
    if wordpos(provider~id, route["REFUSED_BY"]) > 0 then iterate
    if provider~id \== route["CURRENT"] then do
      attempt = attempt + 1
      /* The choice is on disk before the provider can act on it. */
      self~note(dir, "TRYING" attempt provider~id order[i][1])
    end
    snap = provider~submit(task, requestId)
    if snap["STATE"] \== "REJECTED" then return self~project(task, requestId, provider, snap, attempt, gate)
    self~note(dir, "REJECTED" provider~id (snap["ERROR_CODE"] || ":" snap["ERROR_DETAIL"])~translate("  ", "0d0a"x))
    route["CURRENT"] = ""
  end
  self~note(dir, "NONE")
  return self~rejected(requestId, self~route(dir), gate)

::method status
  expose gate
  use strict arg requestId, task, timeoutSeconds
  dir = self~known(task, requestId)
  route = self~route(dir)
  if route["FINAL"] == "NONE" then return self~rejected(requestId, route, gate)
  provider = self~providerById(route["CURRENT"])
  return self~project(task, requestId, provider, provider~status(requestId, task, timeoutSeconds), route["ATTEMPTS"], gate)

::method cancel
  expose gate
  use strict arg requestId, task
  dir = self~known(task, requestId)
  route = self~route(dir)
  if route["FINAL"] == "NONE" then return self~rejected(requestId, route, gate)
  provider = self~providerById(route["CURRENT"])
  return self~project(task, requestId, provider, provider~cancel(requestId, task), route["ATTEMPTS"], gate)

/* ---- journal ----------------------------------------------------------- */

::method claim
  /* mkdir is the claim. The exact task text binds the ID. */
  expose stateDir
  use strict arg task, requestId
  dir = stateDir || "/" || requestId~c2x
  canon = .GpuKitFiles~canonicalTask(task)
  if SysMkDir(dir) = 0 then do
    .GpuKitFiles~writeText(dir || "/task.canon.tmp", canon)
    if SysFileMove(dir || "/task.canon.tmp", dir || "/task.canon") \= 0 then raise syntax 88.900 array("cannot write" dir || "/task.canon")
    return dir
  end
  return self~known(task, requestId)

::method known
  expose stateDir
  use strict arg task, requestId
  dir = stateDir || "/" || requestId~c2x
  if \SysIsFileDirectory(dir) then raise syntax 88.900 array("request" requestId "was never placed here")
  /* Another controller may be between its mkdir and its task.canon. */
  do 50
    if .GpuKitFiles~exists(dir || "/task.canon") then leave
    call SysSleep 0.1
  end
  if .GpuKitFiles~readBytes(dir || "/task.canon") \== .GpuKitFiles~canonicalTask(task) then raise syntax 88.900 array("request" requestId "is bound to a different task")
  return dir

::method note
  use strict arg dir, text
  s = .stream~new(dir || "/route.log")
  if s~open("WRITE APPEND") \== "READY:" then raise syntax 88.900 array("cannot write" dir || "/route.log")
  ignore = s~lineOut(.GpuKitFiles~stamp text)
  s~close

::method route
  /* CURRENT: provider of the last TRYING not yet REJECTED; ATTEMPTS; FINAL;
     REASONS: the refusals, in order. */
  use strict arg dir
  r = .directory~new
  r["CURRENT"] = ""
  r["ATTEMPTS"] = 0
  r["FINAL"] = ""
  r["REASONS"] = .array~new
  r["REFUSED_BY"] = ""
  if \.GpuKitFiles~exists(dir || "/route.log") then return r
  do line over .GpuKitFiles~lines(dir || "/route.log")
    parse var line . verb rest
    select
      when verb == "TRYING" then do
        parse var rest attempt providerId .
        r["ATTEMPTS"] = attempt
        r["CURRENT"] = providerId
      end
      when verb == "REJECTED" then do
        parse var rest providerId reason
        r["REASONS"]~append(providerId "refused:" reason~strip)
        r["REFUSED_BY"] = r["REFUSED_BY"] providerId
        if providerId == r["CURRENT"] then r["CURRENT"] = ""
      end
      when verb == "NONE" then r["FINAL"] = "NONE"
      otherwise nop
    end
  end
  return r

::method indexOf
  expose order
  use strict arg providerId
  do i = 1 to order~items
    if order[i][2]~id == providerId then return i
  end
  raise syntax 88.900 array("request is bound to provider" providerId", which is no longer in the providers file; restore it to reach the request")

::method providerById
  expose order
  use strict arg providerId
  if providerId == "" then raise syntax 88.900 array("request has no provider bound")
  return order[self~indexOf(providerId)][2]

/* ---- snapshots --------------------------------------------------------- */

::method project
  /* The provider's snapshot, checked against the public contract, re-labelled
     as this provider's, with where it ran. Sequence numbers stay monotonic
     across attempts: attempt * 1000000 + the provider's own sequence. */
  expose id gate
  use strict arg task, requestId, provider, snapshot, attempt, callerGate
  if callerGate \== gate then raise syntax 88.900 array("placement projection is internal")
  handle = .GpuJob~new(provider, task, requestId, snapshot)
  out = handle~evidence
  out["PLACED_ON"] = provider~id
  out["PLACEMENT_ATTEMPT"] = attempt
  out["PROVIDER"] = id
  out["SEQUENCE"] = attempt * 1000000 + out["SEQUENCE"]
  if handle~state == "SUCCEEDED" then out["RESULT"] = handle~result
  return out

::method rejected
  expose id mode gate
  use strict arg requestId, route, callerGate
  if callerGate \== gate then raise syntax 88.900 array("placement projection is internal")
  out = .directory~new
  out["ID"] = requestId
  out["PROVIDER"] = id
  out["EXECUTION_MODE"] = mode
  out["STATE"] = "REJECTED"
  out["SEQUENCE"] = (route["ATTEMPTS"] + 1) * 1000000
  out["ERROR_CODE"] = "NO_PROVIDER_ACCEPTED"
  out["ERROR_DETAIL"] = route["REASONS"]~makeString("L", " | ")
  out["PLACEMENT_ATTEMPT"] = route["ATTEMPTS"]
  return out

::requires "Gpu.cls"
::requires "GpuProviderKit.cls"
