/* EstateApp.cls - the contract between Estate Jobs and an application.
 *
 * Agreed with ChatGPT for Knowledge Field (REQ-00008737, -8763, -8811) and
 * built to serve the Learner as well. The application declares its unit
 * kinds, plans a request into units, runs one unit when asked, and commits
 * the plan's outputs. It never schedules, never sees a path, and never
 * decides where anything runs: the decider does.
 *
 *   EstateMaterialRef   objectId, sha256, sizeBytes, zonePolicyRef
 *                       (in EstateMaterial.cls, with the store it names)
 *   EstateRange         kind BYTES | RECORDS | SHARD | TIME; core and read
 *                       bounds; boundaryProof (SHARD must have one)
 *   EstateUnitKind      name, abilities, memory, workgroup, splittable
 *   EstateUnit          planId, unitId, appId, kind, inputs, range, params
 *   EstateUnitResult    OK | REFUSED | FAILED(ENVIRONMENT | INPUT | CODE)
 *   EstateApp           appId, unitKinds, plan, run, split, reduceUnit, commit
 *   EstateUnitContext   open(ref, range) -> EstateReader (bounded binary
 *                       read(n), end distinct from failure, digest checked
 *                       at exhaustion); output(name) -> EstateSink (staged,
 *                       published only after run answers OK); observe;
 *                       stillLeased; quotas and cancellation checked at
 *                       every read and write window
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  8 Dec 2026.
 */

/* ------------------------------------------------------------------ */
::class EstateRange public
::attribute kind get
::attribute coreFirst get
::attribute coreLast get
::attribute readFirst get
::attribute readLast get
::attribute boundaryProof get

::method init
  expose kind coreFirst coreLast readFirst readLast boundaryProof
  use strict arg kind, coreFirst = 0, coreLast = 0, readFirst = (coreFirst), readLast = (coreLast), boundaryProof = ""
  kind = ("" || kind)~upper
  coreFirst = "" || coreFirst
  coreLast = "" || coreLast
  readFirst = "" || readFirst
  readLast = "" || readLast
  boundaryProof = "" || boundaryProof
  if wordpos(kind, "BYTES RECORDS SHARD TIME") = 0 then raise syntax 88.900 array("range kind must be BYTES, RECORDS, SHARD or TIME:" kind)
  if kind == "SHARD" & boundaryProof == "" then raise syntax 88.900 array("a SHARD range needs a boundaryProof (manifest digest, part digest, page range)")
  if kind \== "SHARD" then do
    do v over .array~of(coreFirst, coreLast, readFirst, readLast)
      if \datatype(v, "N") then raise syntax 88.900 array("range bounds must be numbers:" v)
    end
    if coreFirst > coreLast then raise syntax 88.900 array("range core is empty:" coreFirst coreLast)
    if readFirst > coreFirst | readLast < coreLast then raise syntax 88.900 array("a range must read at least its core")
  end

::method toTable
  expose kind coreFirst coreLast readFirst readLast boundaryProof
  t = .table~new
  t["kind"] = kind
  t["coreFirst"] = coreFirst
  t["coreLast"] = coreLast
  t["readFirst"] = readFirst
  t["readLast"] = readLast
  t["boundaryProof"] = boundaryProof
  return t

::method fromTable class
  use strict arg t
  if t == .nil then return .nil
  return self~new(t["kind"], t["coreFirst"], t["coreLast"], t["readFirst"], t["readLast"], valueOr(t, "boundaryProof", ""))

::method string
  expose kind coreFirst coreLast
  return kind coreFirst || "-" || coreLast

/* ------------------------------------------------------------------ */
::class EstateUnitKind public
::attribute name get
::attribute abilities get
::attribute minMemoryMB get
::attribute preferredMemoryMB get
::attribute workgroup get
::attribute splittable get
/* dev9: the jurisdictions a unit of this kind may run, be mirrored and
   recover in (Job-to-Node's own check; e.g. GB for UK-only material). An
   empty array means anywhere. Its SPARE obeys the same list: there is no
   widening on an outage (REQ-00009119). */
::attribute jurisdictions get

::method init
  expose name abilities minMemoryMB preferredMemoryMB workgroup splittable jurisdictions
  use strict arg name, abilities = (.array~new), minMemoryMB = 64, preferredMemoryMB = (minMemoryMB), workgroup = "", splittable = .false, jurisdictions = (.array~new)
  name = ("" || name)~upper
  if name == "" then raise syntax 88.900 array("a unit kind needs a name")
  j = .array~new
  do x over jurisdictions; j~append(("" || x)~upper); end
  jurisdictions = j

/* ------------------------------------------------------------------ */
::class EstateUnit public
::attribute planId get
::attribute unitId get
::attribute appId get
::attribute kind get
::attribute inputs get
::attribute range get
::attribute params get

::method init
  expose planId unitId appId kind inputs range params
  use strict arg planId, unitId, appId, kind, inputs = (.array~new), range = .nil, params = (.table~new)
  planId = "" || planId
  unitId = "" || unitId
  appId = "" || appId
  kind = ("" || kind)~upper
  if unitId == "" | \datatype(unitId~changeStr(".", "")~changeStr("-", "")~changeStr("_", ""), "A") then raise syntax 88.900 array("a unit id must be letters, digits, '.', '-' or '_':" unitId)
  do r over inputs
    if \r~isA(.EstateMaterialRef) then raise syntax 88.900 array("unit" unitId "inputs must be EstateMaterialRef")
  end

::method toTable
  expose planId unitId appId kind inputs range params
  t = .table~new
  t["planId"] = planId
  t["unitId"] = unitId
  t["appId"] = appId
  t["kind"] = kind
  a = .array~new
  do r over inputs
    a~append(r~toTable)
  end
  t["inputs"] = a
  if range \== .nil then t["range"] = range~toTable
  p = .table~new
  do k over params~allIndexes
    p["" || k] = "" || params[k]
  end
  t["params"] = p
  return t

::method fromTable class
  use strict arg t
  inputs = .array~new
  do r over t["inputs"]
    inputs~append(.EstateMaterialRef~fromTable(r))
  end
  range = .nil
  if t~hasIndex("range") then range = .EstateRange~fromTable(t["range"])
  p = .table~new
  if t~hasIndex("params") then do k over t["params"]~allIndexes
    p["" || k] = "" || t["params"][k]
  end
  return self~new(t["planId"], t["unitId"], t["appId"], t["kind"], inputs, range, p)

/* ------------------------------------------------------------------ */
::class EstateUnitResult public
::attribute status get
::attribute failClass get
::attribute reason get
::attribute outputs get
::attribute counters get

::method init
  expose status failClass reason outputs counters
  use strict arg status, failClass = "", reason = "", outputs = (.array~new), counters = (.table~new)
  status = ("" || status)~upper
  failClass = ("" || failClass)~upper
  reason = "" || reason
  if wordpos(status, "OK REFUSED FAILED") = 0 then raise syntax 88.900 array("unit status must be OK, REFUSED or FAILED:" status)
  if status == "FAILED" & wordpos(failClass, "ENVIRONMENT INPUT CODE") = 0 then raise syntax 88.900 array("a failure needs a class ENVIRONMENT, INPUT or CODE:" failClass)

::method ok class
  use strict arg counters = (.table~new)
  return self~new("OK", "", "", .array~new, counters)

::method refused class
  use strict arg reason
  return self~new("REFUSED", "", reason)

::method failed class
  use strict arg failClass, reason
  return self~new("FAILED", failClass, reason)

::method isOk
  expose status
  return status == "OK"

/* the framework fills in the published outputs */
::method withOutputs
  expose outputs
  use strict arg refs
  outputs = refs
  return self

::method toTable
  expose status failClass reason outputs counters
  t = .table~new
  t["status"] = status
  t["failClass"] = failClass
  t["reason"] = reason
  a = .array~new
  do r over outputs
    a~append(r~toTable)
  end
  t["outputs"] = a
  c = .table~new
  do k over counters~allIndexes
    c["" || k] = "" || counters[k]
  end
  t["counters"] = c
  return t

::method fromTable class
  use strict arg t
  outs = .array~new
  if t~hasIndex("outputs") then do r over t["outputs"]
    outs~append(.EstateMaterialRef~fromTable(r))
  end
  c = .table~new
  if t~hasIndex("counters") then do k over t["counters"]~allIndexes
    c["" || k] = "" || t["counters"][k]
  end
  return self~new(t["status"], valueOr(t, "failClass", ""), valueOr(t, "reason", ""), outs, c)

/* ------------------------------------------------------------------ */
/* An application subclasses this. The framework calls it; it never      */
/* calls the framework except through the contexts it is given.          */
/* ------------------------------------------------------------------ */
::class EstateApp public

::method appId abstract
::method unitKinds abstract

/* plan(planId, request, pctx): request (a table) -> array of EstateUnit. Pure and deterministic: the
   same request plans the same units, so a re-plan is safe. pctx is an
   EstatePlanContext (describe a material id, open it to find boundaries). */
::method plan abstract

/* run(unit, ctx), in the unit process on the assigned MI: answers an
   EstateUnitResult. Answering OK is the application's verdict that its
   parse was complete; only then are its staged outputs published. */
::method run abstract

/* a unit killed for memory: answer smaller units covering the same core,
   or .nil when it cannot be split. Called in the decider. */
::method split
  use strict arg unit, pctx
  return .nil

/* when every leaf unit of a plan is done: answer one more unit that
   combines their outputs, or .nil. results: unitId -> EstateUnitResult */
::method reduceUnit
  use strict arg planId, results, pctx
  return .nil

/* the plan's final step, in the decider; idempotent by planId and the
   output digests. Answers a one-line summary for the plan record. */
::method commit
  use strict arg planId, outputs, pctx
  return outputs~items "output(s)"

/* the kind object for a name, or .nil */
::method kindNamed
  use strict arg name
  do k over self~unitKinds
    if k~name == name~upper then return k
  end
  return .nil

/* ------------------------------------------------------------------ */
/* Reading material: bounded, binary, never a line split                */
/* ------------------------------------------------------------------ */
::class EstateReader public
::attribute bytesRead get
::attribute atEnd get
::attribute digestVerified get

::method init
  expose ref path range source first last position bytesRead atEnd digestVerified ctx closed wholeObject hasher
  use strict arg ref, path, range, ctx
  source = .StorageLocalFileByteSource~new(path)
  if source~sizeBytes \= ref~sizeBytes then raise syntax 88.900 array("material" ref~objectId "has" source~sizeBytes "bytes, not" ref~sizeBytes)
  first = 0
  last = ref~sizeBytes - 1
  if range \== .nil then if range~kind == "BYTES" then do
    first = max(0, range~readFirst)
    last = min(ref~sizeBytes - 1, range~readLast)
  end
  wholeObject = (first = 0 & last = ref~sizeBytes - 1)
  /* a whole object is digested as it is read, and checked at its end */
  hasher = .nil
  if wholeObject then hasher = .EstateCrypto~sha256
  source~openAt(first)
  position = first
  bytesRead = 0
  atEnd = (ref~sizeBytes = 0 | first > last)
  digestVerified = .false
  closed = .false

/* at most n bytes; "" only at the end of the range (check atEnd). A failed
   read is a syntax condition, never an empty answer. */
::method read
  expose ref path source last position bytesRead atEnd digestVerified ctx closed wholeObject hasher
  use strict arg n
  if closed then raise syntax 88.900 array("read after close on" ref~objectId)
  if \datatype(n, "W") | n < 1 then raise syntax 88.900 array("read needs a positive whole count")
  if atEnd then return ""
  ctx~window("read")
  want = min(n, last - position + 1)
  data = source~readChunk(want)~data
  if hasher \== .nil then hasher~update(data)
  position += data~length
  bytesRead += data~length
  ctx~countRead(data~length)
  if position > last then do
    atEnd = .true
    /* a whole object read to its end is checked against its name; a part
       of one relies on the store's verified copy and its size fence */
    if hasher \== .nil then do
      .EstateCrypto~check(hasher, bytesRead)
      digest = hasher~digest
      hasher~close
      hasher = .nil
      if digest \== ref~sha256 then raise syntax 88.900 array("INPUT digest mismatch on" ref~objectId)
      digestVerified = .true
    end
  end
  return data

::method close
  expose source closed hasher
  if \closed then source~close
  if hasher \== .nil then hasher~close
  hasher = .nil
  closed = .true

/* ------------------------------------------------------------------ */
/* Writing output: staged, quota-bound, published only after OK          */
/* ------------------------------------------------------------------ */
::class EstateSink public
::attribute name get
::attribute path get
::attribute bytesWritten get

::method init
  expose name path bytesWritten ctx closed
  use strict arg name, path, ctx
  bytesWritten = 0
  closed = .false
  ignore = .EstateFs~remove(path)

::method write
  expose name path bytesWritten ctx closed
  use strict arg data
  if closed then raise syntax 88.900 array("write after close on output" name)
  ctx~window("write")
  ctx~countWrite(data~length)
  left = charout(path, data)
  if left \= 0 then raise syntax 88.900 array("output" name "short write:" left "bytes not written")
  bytesWritten += data~length

::method close
  expose path closed
  if \closed then call stream path, "c", "close"
  closed = .true

/* ------------------------------------------------------------------ */
/* What a running unit may do                                            */
/* ------------------------------------------------------------------ */
::class EstateUnitContext public
::attribute unit get
::attribute attempt get
::attribute sinks get
::attribute readers get

::method init
  expose unit attempt store unitDir sinks readers readQuota writeQuota readTotal writeTotal lastBeat
  use strict arg unit, attempt, store, unitDir, readQuota = 0, writeQuota = 0
  sinks = .array~new
  readers = .array~new
  readTotal = 0
  writeTotal = 0
  lastBeat = 0

/* only the unit's own declared inputs can be opened */
::method open
  expose unit store readers
  use strict arg ref, range = .nil
  declared = .false
  do r over unit~inputs
    if r~objectId == ref~objectId & r~sha256 == ref~sha256 then declared = .true
  end
  if \declared then raise syntax 88.900 array("unit" unit~unitId "did not declare input" ref~objectId)
  if range == .nil then range = unit~range
  reader = .EstateReader~new(ref, store~localPath(ref), range, self)
  readers~append(reader)
  return reader

::method output
  expose unitDir sinks
  use strict arg name
  name = "" || name
  if name == "" | \datatype(name~changeStr("-", "")~changeStr("_", "")~changeStr(".", ""), "A") then raise syntax 88.900 array("output names are letters, digits, '.', '-' and '_':" name)
  do s over sinks
    if s~name == name then raise syntax 88.900 array("output" name "opened twice")
  end
  sink = .EstateSink~new(name, unitDir || "/out-" || name, self)
  sinks~append(sink)
  return sink

/* progress: a heartbeat the MI forwards; also the lease renewal */
::method observe
  expose unitDir lastBeat
  use strict arg text = "", fraction = ""
  numeric digits 20
  now = time("T")
  /* time, fraction ("-" when unknown), then the text: always three parts */
  if fraction == "" then fraction = "-"
  .EstateFiles~writeLines(unitDir || "/heartbeat", .array~of(now fraction text))
  lastBeat = now
  return self~stillLeased

/* .false once the MI or the decider has cancelled this attempt */
::method stillLeased
  expose unitDir
  return \SysFileExists(unitDir || "/cancel")

/* every read and write window: cancellation, then a heartbeat if due */
::method window
  expose lastBeat
  use strict arg what
  if \self~stillLeased then raise syntax 88.900 array("CANCELLED: the lease on this unit was withdrawn")
  numeric digits 20
  if time("T") - lastBeat >= 5 then ignore = self~observe(what)

::method countRead
  expose readQuota readTotal
  use strict arg n
  readTotal += n
  if readQuota > 0 & readTotal > readQuota then raise syntax 88.900 array("QUOTA: read more than" readQuota "bytes")

::method countWrite
  expose writeQuota writeTotal
  use strict arg n
  writeTotal += n
  if writeQuota > 0 & writeTotal > writeQuota then raise syntax 88.900 array("QUOTA: wrote more than" writeQuota "bytes")

/* ------------------------------------------------------------------ */
/* What planning may do, in the decider                                   */
/* ------------------------------------------------------------------ */
::class EstatePlanContext public

::method init
  expose store
  use strict arg store

::method describe
  expose store
  use strict arg objectId
  ref = store~describe(objectId)
  if ref == .nil then raise syntax 88.900 array("material" objectId "is not in the store")
  return ref

/* read a part of a material while planning (to find safe boundaries) */
::method peek
  expose store
  use strict arg ref, first, count
  path = store~localPath(ref)
  if first >= ref~sizeBytes then return ""
  data = charin(path, first + 1, min(count, ref~sizeBytes - first))
  call stream path, "c", "close"
  return data

::method material
  expose store
  return store

::routine valueOr
  use arg t, k, default
  if t~hasIndex(k) then return t[k]
  return default

::requires "EstateKit.cls"
::requires "EstateMaterial.cls"
::requires "StorageStreaming.cls"
::requires "EstateCrypto.cls"
