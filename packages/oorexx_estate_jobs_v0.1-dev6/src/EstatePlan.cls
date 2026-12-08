/* EstatePlan.cls - the decider's record of one plan, on disk.
 *
 * A plan is the units an application's plan() answered for one submitted
 * request, and what has become of them. It lives in
 *   state/nodes/<decider>/plans/<planId>/plan.json     definition and state
 *   state/nodes/<decider>/plans/<planId>/results/<unitId>.json
 * Each file is written whole and renamed into place (EstateFiles~writeJson),
 * so a decider killed at any moment leaves a record it can start from.
 *
 * States: PLANNING -> RUNNING -> REDUCING -> COMMITTED, or FAILED.
 *   leaves    the units whose results make the plan: a unit split for
 *             memory is replaced here by its parts
 *   queued    the units known to be in ESTATE.UNITS; a leaf that is not
 *             queued after a restart is queued again
 *   reduceId  the one combining unit, once every leaf is done
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */
::class EstatePlan public
::attribute planId get
::attribute appId get
::attribute request get
::attribute state get
::attribute reason get
::attribute summary get
::attribute dir get

::method init
  expose dir planId appId request state reason summary units leaves queued reduceId results createdAt updatedAt splits
  use strict arg dir, planId, appId, request
  units = .table~new
  leaves = .array~new
  queued = .table~new
  splits = .table~new
  results = .table~new
  reduceId = ""
  state = "PLANNING"
  reason = ""
  summary = ""
  createdAt = date("S") time("L")
  updatedAt = createdAt

::method create class
  use strict arg plansDir, planId, appId, request
  dir = plansDir || "/" || planId
  r = .EstateCommand~run("umask 077 && mkdir -p" .EstateCommand~quote(dir || "/results"))
  if \r["ok"] then raise syntax 88.900 array("cannot make the plan folder" dir)
  plan = self~new(dir, planId, appId, request)
  plan~save
  return plan

/* the plan in a folder, with every result recorded there */
::method load class
  use strict arg dir
  t = .EstateFiles~plain(.EstateFiles~readJson(dir || "/plan.json"))
  plan = self~new(dir, t["planId"], t["appId"], t["request"])
  plan~restore(t)
  files = .EstateCommand~run("ls -1" .EstateCommand~quote(dir || "/results"))["out"]
  do f over files
    if f~right(5) \== ".json" then iterate
    rt = .EstateFiles~plain(.EstateFiles~readJson(dir || "/results/" || f))
    plan~restoreResult(f~left(f~length - 5), rt)
  end
  return plan

::method restore
  expose state reason summary units leaves queued reduceId createdAt updatedAt splits
  use strict arg t
  state = t["state"]
  reason = t["reason"]
  summary = t["summary"]
  createdAt = t["createdAt"]
  updatedAt = t["updatedAt"]
  reduceId = t["reduceId"]
  units = t["units"]
  leaves = t["leaves"]
  queued = .table~new
  do u over t["queued"]
    queued[u] = .true
  end
  splits = t["splits"]

::method restoreResult
  expose results
  use strict arg unitId, t
  results[unitId] = t

::method save
  expose dir planId appId request state reason summary units leaves queued reduceId createdAt updatedAt splits results
  updatedAt = date("S") time("L")
  t = .table~new
  t["schema"] = "estate.jobs.plan/1"
  t["planId"] = planId
  t["appId"] = appId
  t["request"] = request
  t["state"] = state
  t["reason"] = reason
  t["summary"] = summary
  t["createdAt"] = createdAt
  t["updatedAt"] = updatedAt
  t["units"] = units
  t["leaves"] = leaves
  t["queued"] = queued~allIndexes~sort
  t["reduceId"] = reduceId
  t["splits"] = splits
  /* counts for estate.rex plans, which reads this file without loading
     the results */
  t["leafCount"] = leaves~items
  done = 0
  do u over leaves
    if results~hasIndex(u) then done += 1
  end
  t["leavesDone"] = done
  .EstateFiles~writeJson(dir || "/plan.json", t)

::method setState
  expose state reason
  use strict arg newState, why = ""
  state = newState
  if why \== "" then reason = why
  self~save

::method finish
  expose state summary
  use strict arg text
  state = "COMMITTED"
  summary = text
  self~save

::method isOpen
  expose state
  return state == "RUNNING" | state == "REDUCING"

/* --- units ------------------------------------------------------------ */
::method addLeaf
  expose units leaves planId appId
  use strict arg unit
  self~checkUnit(unit)
  units[unit~unitId] = unit~toTable
  leaves~append(unit~unitId)

::method checkUnit private
  expose units planId appId
  use strict arg unit
  if \unit~isA(.EstateUnit) then raise syntax 88.900 array("the application answered something that is not an EstateUnit")
  if unit~planId \== planId then raise syntax 88.900 array("unit" unit~unitId "names plan" unit~planId "in plan" planId)
  if unit~appId \== appId then raise syntax 88.900 array("unit" unit~unitId "names application" unit~appId "in a plan of" appId)
  if units~hasIndex(unit~unitId) then raise syntax 88.900 array("unit id" unit~unitId "used twice in plan" planId)

/* a leaf killed for memory, replaced by its parts */
::method replaceLeaf
  expose units leaves splits
  use strict arg parentId, parts
  if parts~items < 2 then raise syntax 88.900 array("a split must answer at least two units")
  do p over parts
    self~checkUnit(p)
  end
  at = 0
  do i = 1 to leaves~items
    if leaves[i] == parentId then at = i
  end
  if at = 0 then raise syntax 88.900 array("unit" parentId "is not a leaf of this plan")
  kept = .array~new
  do i = 1 to leaves~items
    if i \= at then kept~append(leaves[i])
    else do p over parts
      units[p~unitId] = p~toTable
      kept~append(p~unitId)
    end
  end
  leaves = kept
  ids = .array~new
  do p over parts
    ids~append(p~unitId)
  end
  splits[parentId] = ids
  self~save

::method setReduce
  expose units reduceId state
  use strict arg unit
  self~checkUnit(unit)
  units[unit~unitId] = unit~toTable
  reduceId = unit~unitId
  state = "REDUCING"
  self~save

::method reduceId
  expose reduceId
  return reduceId

::method unit
  expose units
  use strict arg unitId
  if \units~hasIndex(unitId) then return .nil
  return .EstateUnit~fromTable(units[unitId])

::method leaves
  expose leaves
  return leaves

/* the units whose result this plan is waiting for */
::method pending
  expose leaves reduceId results state
  out = .array~new
  if state == "REDUCING" then do
    if \results~hasIndex(reduceId) then out~append(reduceId)
    return out
  end
  do u over leaves
    if \results~hasIndex(u) then out~append(u)
  end
  return out

::method wants
  use strict arg unitId
  return self~isOpen & self~pending~hasItem(unitId)

::method markQueued
  expose queued
  use strict arg ids
  do u over ids
    queued[u] = .true
  end
  self~save

::method isQueued
  expose queued
  use strict arg unitId
  return queued~hasIndex(unitId)

/* --- results ---------------------------------------------------------- */
::method recordResult
  expose dir results
  use strict arg unitId, t
  .EstateFiles~writeJson(dir || "/results/" || unitId || ".json", t)
  results[unitId] = t
  self~save

::method hasResult
  expose results
  use strict arg unitId
  return results~hasIndex(unitId)

::method result
  expose results
  use strict arg unitId
  if \results~hasIndex(unitId) then return .nil
  return .EstateUnitResult~fromTable(results[unitId])

::method leafResults
  expose leaves
  t = .table~new
  do u over leaves
    t[u] = self~result(u)
  end
  return t

::method leavesDone
  expose leaves results
  do u over leaves
    if \results~hasIndex(u) then return .false
  end
  return .true

::method progressLine
  expose planId appId state leaves results reduceId summary reason
  done = 0
  do u over leaves
    if results~hasIndex(u) then done += 1
  end
  line = "plan" planId appId state "leaves=" || leaves~items "done=" || done
  if reduceId \== "" then line = line "reduce=" || reduceId
  if summary \== "" then line = line "summary=" || summary~translate("_", " ")
  if reason \== "" then line = line "reason=" || reason~translate("_", " ")
  return line

::requires "EstateKit.cls"
::requires "EstateApp.cls"
