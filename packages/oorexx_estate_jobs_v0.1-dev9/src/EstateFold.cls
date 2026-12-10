/* EstateFold.cls - units that run as RTO2 pairs (standing rule 4, Tom Dyer,
 * 9 Dec 2026: "the module used using rto2 and failover is the way it was
 * designed").  dev9.
 *
 * A fold job is a class with the grid emulator's step-fold contract:
 *   init(data, rows)  steps  zero  add(a, b)  compute(k)  report(total)
 * (rexxos_grid_emulator's examples/CustomerFile.cls runs unchanged).  It
 * knows nothing of nodes, places, residency or failover.
 *
 * Each unit of a fold plan is one part: a range of the job's steps.  The
 * decider places it twice under Job-to-Node leases (EstatePlacements~
 * placePair): a LIVE that runs it and a SPARE, at another site and within
 * the unit's jurisdictions, that holds the LIVE's committed state and
 * runs nothing.  The LIVE mirrors every step to the SPARE before it
 * commits it (alchemy_rto_pair, on alchemy_rto_core).  When the LIVE's MI
 * is lost the decider promotes the SPARE at the new LIVE lease's epoch;
 * it carries on from its last commit, and a new SPARE is brought up.
 * Nothing is run again from the start.
 *
 *   EstateFoldApp       the application: plan, and the plan's summary
 *   EstateFoldHost      in an MI: the parts it holds, LIVE or SPARE
 *   EstateFoldDirector  in the decider: who is LIVE and SPARE for each part
 *
 * The part class is the grid emulator's ClusterPart, required from that
 * package, not copied.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  10 Dec 2026.
 */

/* ------------------------------------------------------------------ */
/* The application                                                      */
/* ------------------------------------------------------------------ */
::class EstateFoldApp public subclass EstateApp

::method appId
  return "estate.fold"

::method unitKinds
  return .array~of(.EstateUnitKind~new("FOLD", .array~new, 32, 64, "", .false))

::method isFold
  return .true

/* request: input (objectId), package and class (the fold job), rows (per
   step), parts, jurisdictions (e.g. ["GB"]; default: the material's zone
   policy, else anywhere), protection (PREFERRED or REQUIRED), headerLines
   (lines at the top of the material that are not data, e.g. 1 for a CSV
   header: the job is handed the rest, as the grid emulator hands it) */
::method plan
  use strict arg planId, request, pctx
  do k over .array~of("input", "package", "class")
    if \request~hasIndex(k) then raise syntax 88.900 array("INPUT an estate.fold request needs" k)
  end
  ref = pctx~describe(request["input"])
  rows = valueOr(request, "rows", 50)
  header = valueOr(request, "headerLines", 0)
  if \datatype(header, "W") | header < 0 then raise syntax 88.900 array("INPUT headerLines must be a whole number, 0 or more")
  job = .EstateFoldApp~jobFor(request["package"], request["class"], .EstateFoldApp~dataOf(pctx~material, ref, header), rows)
  steps = job~steps
  if \datatype(steps, "W") | steps < 1 then raise syntax 88.900 array("INPUT the fold job has no steps")
  parts = min(max(1, valueOr(request, "parts", 2)), steps)
  jur = ""
  if request~hasIndex("jurisdictions") then do j over request["jurisdictions"]
    jur = jur ("" || j)~upper
  end
  else if ref~zonePolicyRef \== "" then jur = ref~zonePolicyRef~upper~translate(" ", ",")
  protection = valueOr(request, "protection", "PREFERRED")~upper
  units = .array~new
  first = 1
  do i = 1 to parts
    last = (steps * i) % parts
    p = .table~new
    p["package"] = request["package"]
    p["class"] = request["class"]
    p["rows"] = rows
    p["headerLines"] = header
    p["jurisdictions"] = jur~space
    p["protection"] = protection
    range = .EstateRange~new("RECORDS", first, last, first, last, "steps of" rows "rows of the fold job")
    units~append(.EstateUnit~new(planId, "part-" || i, self~appId, "FOLD", .array~of(ref), range, p))
    first = last + 1
  end
  return units

/* the plan's result: the parts' totals added by the job, and its report */
::method foldSummary
  use strict arg plan, pctx
  request = plan~request
  first = plan~unit(plan~leaves[1])
  job = .EstateFoldApp~jobFor(request["package"], request["class"], .EstateFoldApp~dataOf(pctx~material, first~inputs[1], valueOr(request, "headerLines", 0)), valueOr(request, "rows", 50))
  total = job~zero
  do id over plan~leaves
    total = job~add(total, plan~result(id)~counters["acc"])
  end
  return job~report(total)

::method jobFor class
  use strict arg package, className, data, rows
  pkg = .context~package~loadPackage(package)
  cls = pkg~findClass(className)
  if cls == .nil then raise syntax 88.900 array("INPUT class" className "is not in" package)
  return cls~new(data, rows)

/* the whole of a material, less its header lines: a fold job is handed
   its data */
::method dataOf class
  use strict arg store, ref, header = 0
  path = store~localPath(ref)
  s = .stream~new(path)
  if s~open("read") \= "READY:" then raise syntax 88.900 array("cannot read material" ref~objectId)
  data = s~charIn(1, ref~sizeBytes)
  s~close
  if data~length \= ref~sizeBytes then raise syntax 88.900 array("material" ref~objectId "was read short")
  do header
    at = data~pos("0a"x)
    if at = 0 then return ""
    data = data~substr(at + 1)
  end
  return data

/* the placement kind of a fold unit: its jurisdictions are its own */
::method kindOf class
  use strict arg unit
  jur = .array~new
  do j over valueOr(unit~params, "jurisdictions", "")~makeArray(" ")
    jur~append(j)
  end
  return .EstateUnitKind~new("FOLD", .array~new, 32, 64, "", .false, jur)

/* ------------------------------------------------------------------ */
/* A sealer by the node's own Ed25519 key (alchemy_rto_core's sealer     */
/* contract: keyId, algorithm, seal)                                     */
/* ------------------------------------------------------------------ */
::class EstateNodeSealer public
::attribute keyId get
::method init
  expose keyId proof
  use strict arg keyId, proof
::method algorithm
  return "Ed25519"
::method seal
  expose proof
  use strict arg digest
  return proof~sign(digest)

/* what a part's runtime sends through: its one peer, by MI name */
::class EstateFoldSender public
::method init
  expose host entry
  use strict arg host, entry
::method pairSend
  expose host entry
  use strict arg toRole, type, partId, fields
  return host~sendPeer(entry, type, fields)

/* ------------------------------------------------------------------ */
/* In an MI: the parts it holds                                         */
/* ------------------------------------------------------------------ */
::class EstateFoldHost public

::method init
  expose node id store parts proof allowanceMs
  use strict arg node, id, store, proof, allowanceMs
  parts = .table~new

::method publicKey
  expose proof
  return proof~publicHex

::method count
  expose parts
  return parts~items

/* --- from the decider ------------------------------------------------- */
::method onAssign
  expose parts
  use strict arg p
  op = p["op"]
  select
    when op == "HOST" then self~host(p)
    when op == "PROMOTE" then self~promote(p)
    when op == "RESPARE" then self~respare(p)
    when op == "RENEW" then self~renew(p)
    when op == "STOP" then self~stop(p)
    otherwise .EstateLog~warn("PAIR", "unknown pair operation" op)
  end

::method host private
  expose node id store parts proof
  use strict arg p
  numeric digits 20
  partId = p["part"]
  role = p["role"]
  e = parts[partId]
  if e \== .nil then do
    /* the same HOST again (the decider resends until it hears) */
    if e["role"] == role & e["hostEpoch"] = p["epoch"] then return
    if p["epoch"] < e["app"]~activationEpoch then do
      .EstateLog~warn("PAIR", "HOST" partId role "at epoch" p["epoch"] "is older than this MI's" e["app"]~activationEpoch || "; ignored")
      return
    end
    if e["live"] \== .nil then e["live"]~standDown
    .EstateLog~progress("PAIR", partId || ": this MI's" e["role"] "copy is replaced by a new" role "at epoch" p["epoch"])
  end
  why = node~pairLeaseProblem(p, role == "ACTIVE")
  if why \== "" then do
    .EstateLog~error("PAIR", "REFUSED" partId role || ":" why)
    self~report("PAIR.REFUSED", partId, role, why)
    return
  end
  unit = .EstateUnit~fromTable(p["unit"])
  /* the MI's own check, whatever the decider thought: material under a
     jurisdiction this MI is not in never gets as far as being read */
  jur = valueOr(unit~params, "jurisdictions", "")
  if jur \== "" then do
    lawful = .false
    do j over node~jurisdictions
      if wordPos(("" || j)~upper, jur) > 0 then lawful = .true
    end
    if \lawful then do
      .EstateLog~error("PAIR", "REFUSED" partId role || ": its material is" jur "only, and this MI is in" node~jurisdictions~makeString("L", " "))
      self~report("PAIR.REFUSED", partId, role, "not lawful here:" jur)
      return
    end
  end
  signal on syntax name hostFailed
  job = .EstateFoldApp~jobFor(unit~params["package"], unit~params["class"], .EstateFoldApp~dataOf(store, unit~inputs[1], valueOr(unit~params, "headerLines", 0)), unit~params["rows"])
  app = .ClusterPart~new(partId, id~lower, role, unit~range~coreFirst, unit~range~coreLast, job)
  ignore = app~negotiateRole(role, p["epoch"])
  signal off syntax
  e = .directory~new
  e["partId"] = partId
  e["app"] = app
  e["role"] = role
  e["hostEpoch"] = p["epoch"]
  e["peer"] = valueOr(p, "peer", "")
  e["peerKey"] = valueOr(p, "peerKey", "")
  e["jur"] = jur
  e["protection"] = valueOr(unit~params, "protection", "PREFERRED")
  e["leaseExpiresMs"] = .EstateLeaseCheck~expiresMs(p["lease"])
  e["live"] = .nil
  e["spare"] = .nil
  e["resultAt"] = 0
  e["outAt"] = 0
  e["said"] = ""
  e["of"] = unit~range~coreLast - unit~range~coreFirst + 1
  parts[partId] = e
  sender = .EstateFoldSender~new(self, e)
  if role == "ACTIVE" then do
    e["live"] = .RTO2PairLive~new(app, partId, sender, .EstateNodeSealer~new(id~lower, proof), e["protection"])
    .EstateLog~progress("PAIR", "RUNNING" partId "(" || e["of"] "steps) at epoch" p["epoch"] || ", backup" e["peer"] jur)
    if e["peer"] \== "" then ignore = e["live"]~pairWith(time("T"))
  end
  else do
    verifier = .AlchemyRTOEd25519Verifier~new~trustKey(e["peer"], e["peerKey"]~lower)
    e["spare"] = .RTO2PairSpare~new(app, partId, sender, verifier)
    .EstateLog~progress("PAIR", "BACKUP" partId "for" e["peer"] "at epoch" p["epoch"] || ", holding state, running nothing" jur)
  end
  return
hostFailed:
  why = self~conditionText(condition("O"))
  .EstateLog~error("PAIR", "JOB ERROR" partId "while hosting:" why)
  self~report("PAIR.FAILED", partId, role, why)
  return

/* the LIVE is lost: this MI's SPARE carries on from its last commit */
::method promote private
  expose node id parts proof
  use strict arg p
  numeric digits 20
  partId = p["part"]
  e = parts[partId]
  if e == .nil then do
    .EstateLog~warn("PAIR", "PROMOTE" partId || ": not held here")
    self~report("PAIR.REFUSED", partId, "ACTIVE", "PROMOTE for a part this MI does not hold")
    return
  end
  if e["live"] \== .nil then return                 /* already promoted: the decider resent */
  why = node~pairLeaseProblem(p, .true)
  if why \== "" then do
    .EstateLog~error("PAIR", "PROMOTE" partId "refused:" why)
    self~report("PAIR.REFUSED", partId, "ACTIVE", why)
    return
  end
  e["peer"] = valueOr(p, "peer", "")
  live = e["spare"]~promote(p["epoch"], .EstateFoldSender~new(self, e), .EstateNodeSealer~new(id~lower, proof), e["protection"])
  if live == .nil then do
    .EstateLog~error("PAIR", "PROMOTE" partId "at epoch" p["epoch"] "refused: this copy is at epoch" e["app"]~activationEpoch)
    return
  end
  e["live"] = live
  e["spare"] = .nil
  e["role"] = "ACTIVE"
  e["hostEpoch"] = p["epoch"]
  e["leaseExpiresMs"] = .EstateLeaseCheck~expiresMs(p["lease"])
  e["promotedAt"] = e["app"]~cIdx
  .EstateLog~progress("PAIR", "PROMOTED: now RUNNING" partId "at epoch" p["epoch"] "from committed step" e["app"]~cIdx "of" e["of"] || ", backup" e["peer"])
  if e["peer"] \== "" then ignore = live~pairWith(time("T"))

/* a new SPARE (or none) for a part this MI runs */
::method respare private
  expose parts
  use strict arg p
  e = parts[p["part"]]
  if e == .nil then return
  if e["live"] == .nil then return
  if p["epoch"] \= e["app"]~activationEpoch then return
  e["live"]~loseSpare
  e["peer"] = valueOr(p, "peer", "")
  if e["peer"] == "" then .EstateLog~warn("PAIR", e["partId"] "has no backup: UNPROTECTED (" || e["protection"] || ")")
  else do
    .EstateLog~progress("PAIR", "NEW BACKUP for" e["partId"] "on" e["peer"] || ", baseline sent at step" e["app"]~cIdx)
    ignore = e["live"]~pairWith(time("T"))
  end

::method renew private
  expose node parts
  use strict arg p
  e = parts[p["part"]]
  if e == .nil then return
  why = node~pairLeaseProblem(p, .false)
  if why \== "" then do
    .EstateLog~warn("PAIR", "renewal for" p["part"] "refused:" why)
    return
  end
  e["leaseExpiresMs"] = .EstateLeaseCheck~expiresMs(p["lease"])

::method stop private
  expose parts
  use strict arg p
  e = parts[p["part"]]
  if e == .nil then return
  if p~hasIndex("epoch") then if p["epoch"] < e["app"]~activationEpoch then return     /* for an older copy */
  if e["live"] \== .nil then e["live"]~standDown
  ignore = parts~remove(p["part"])
  .EstateLog~progress("PAIR", "STOPPED" p["part"] "(" || e["role"] || "):" valueOr(p, "reason", ""))

/* --- between the two halves ------------------------------------------- */
::method sendPeer
  expose node id
  use strict arg e, type, fields, to = (e["peer"])
  if to == "" then return .false
  m = .table~new
  m["type"] = type
  m["part"] = e["partId"]
  m["from"] = id~lower
  do k over fields~allIndexes
    m["" || k] = fields[k]
  end
  return node~pairPut(to, m)

::method onPair
  expose node id parts
  use strict arg m
  e = parts[m["part"]]
  if e == .nil then return
  /* this MI runs the part, and an image arrives from an older epoch: its
     sender is a deposed LIVE, and is told so */
  if e["live"] \== .nil then if m["type"] == "DELTA" | m["type"] == "BASELINE" then if datatype(m["epoch"], "W") then if m["epoch"] < e["app"]~activationEpoch then do
    .EstateLog~warn("PAIR", "REFUSED" m["type"] m["part"] "from" m["from"] "at epoch" m["epoch"] || ": RTO_FENCED, this MI is LIVE at epoch" e["app"]~activationEpoch)
    self~fenced(e, m)
    return
  end
  if m["from"] \== e["peer"] then do
    .EstateLog~warn("PAIR", m["type"] "for" m["part"] "from" m["from"] || ", which is not this copy's peer (" || e["peer"] || "); ignored")
    return
  end
  type = m["type"]
  select
    when type == "DELTA" | type == "BASELINE" then do
      if e["spare"] == .nil then return
      said = e["spare"]~onImage(type, m["env"])
      if said~word(1) == "REFUSED" then do
        .EstateLog~warn("PAIR", "REFUSED" type m["part"] "from" m["from"] || ":" said~subword(2)~left(110))
        if said~pos("RTO_FENCED") > 0 then self~fenced(e, m)
      end
      else if type == "BASELINE" then .EstateLog~progress("PAIR", "<- BASELINE" m["part"] "from" m["from"] || ", state at step" e["app"]~cIdx || ": backup is up")
    end
    when type == "COMMIT" then if e["spare"] \== .nil then do
      if e["spare"]~onCommit(m["seq"], m["epoch"]) == "REFUSED" then .EstateLog~warn("PAIR", "REFUSED COMMIT" m["part"] "step" m["seq"] "epoch" m["epoch"] || ": fenced or out of order")
    end
    when type == "ACK" then if e["live"] \== .nil then do
      if e["live"]~onAck(m["seq"], m["epoch"]) == "REFUSED" then .EstateLog~warn("PAIR", "COMMIT REFUSED" m["part"] "step" m["seq"])
    end
    when type == "BASELINE_ACK" then if e["live"] \== .nil then do
      if e["live"]~onBaselineAck(m["seq"], m["epoch"]) == "PAIRED" then do
        .EstateLog~progress("PAIR", "PAIRED" m["part"] "with backup" m["from"] "at step" e["app"]~cIdx)
        self~report("PAIR.PAIRED", m["part"], "ACTIVE", "")
      end
    end
    when type == "FENCED" then if e["live"] \== .nil then do
      if e["live"]~onFenced(m["epoch"]) == "STOOD_DOWN" then do
        .EstateLog~warn("PAIR", "STALE:" m["part"] "is LIVE on" m["from"] "at epoch" m["epoch"] || "; this MI stands down at epoch" e["app"]~activationEpoch "having committed step" e["app"]~cIdx)
        e["said"] = "STOOD_DOWN"
      end
    end
    otherwise nop
  end

/* tell a deposed LIVE that the part has moved on */
::method fenced private
  use strict arg e, m
  f = .directory~new
  f["epoch"] = e["app"]~activationEpoch
  ignore = self~sendPeer(e, "FENCED", f, m["from"])

/* --- the MI's turn: step the LIVE parts -------------------------------- */
::method tick
  expose parts allowanceMs
  numeric digits 20
  now = time("T")
  nowMs = .EstateClock~nowMs
  do partId over parts~allIndexes
    e = parts[partId]
    live = e["live"]
    if live == .nil then iterate
    if live~stoodDown then iterate
    /* Job-to-Node fencing: a LIVE whose lease ran out and was not renewed
       stops; the decider will have promoted its SPARE */
    if nowMs > e["leaseExpiresMs"] + allowanceMs then do
      live~standDown
      e["said"] = "STOOD_DOWN"
      .EstateLog~warn("PAIR", partId || ": the LIVE lease expired" (nowMs - e["leaseExpiresMs"]) % 1000 "s ago with no renewal; this MI stands down at step" e["app"]~cIdx)
      iterate
    end
    ignore = live~tick(now)
    signal on syntax name stepFailed
    do 25
      said = live~step(now)
      if said \== "ALONE" then leave
    end
    signal off syntax
    if said \== e["said"] then do
      if said == "SUSPENDED" then .EstateLog~warn("PAIR", "SUSPENDED" partId || ": no backup, and its protection is REQUIRED; holding at step" e["app"]~cIdx)
      e["said"] = said
    end
    if said == "FINISHED" then do
      if now - e["resultAt"] >= 3 then do
        if e["resultAt"] = 0 then .EstateLog~progress("PAIR", "FINISHED" partId "at step" e["app"]~cIdx "epoch" e["app"]~activationEpoch)
        e["resultAt"] = now
        self~report("PAIR.RESULT", partId, "ACTIVE", "")
      end
    end
    else if now - e["outAt"] >= 1 then do
      e["outAt"] = now
      self~report("PAIR.OUT", partId, "ACTIVE", "")
    end
  end
  return
stepFailed:
  /* the job's own error is not a node failure: its SPARE would fail the
     same way, so nothing is promoted (REQ-00009327) */
  why = self~conditionText(condition("O"))
  live~standDown
  e["said"] = "FAILED"
  .EstateLog~error("PAIR", "JOB ERROR" partId "at step" e["app"]~cIdx + 1 || ":" why)
  self~report("PAIR.FAILED", partId, "ACTIVE", why)
  return

::method conditionText private
  use strict arg co
  t = ""
  if co["ADDITIONAL"] \== .nil then t = co["ADDITIONAL"]~makeString("L", " ")
  if t == "" then t = co["MESSAGE"]
  if t == .nil then t = co["ERRORTEXT"]
  return t "(line" co["POSITION"] || ")"

::method report private
  expose node id parts
  use strict arg kind, partId, role, reason
  r = .table~new
  r["kind"] = kind
  r["part"] = partId
  r["mi"] = id~lower
  r["role"] = role
  r["reason"] = reason
  e = parts[partId]
  if e \== .nil then do
    app = e["app"]
    r["epoch"] = app~activationEpoch
    r["step"] = app~cIdx
    r["of"] = e["of"]
    r["acc"] = "" || app~cAcc
    live = e["live"]
    if live \== .nil then do
      r["paired"] = live~paired
      r["alone"] = live~alone
      r["mirrored"] = live~committed
    end
  end
  node~pairReport(r)

/* one line per part, for the status file */
::method statusLines
  expose parts
  out = .array~new
  do partId over parts~allIndexes~sort
    e = parts[partId]
    app = e["app"]
    line = "part" partId e["role"] "epoch" app~activationEpoch "step" app~cIdx "of" e["of"] "peer" e["peer"]
    if e["live"] \== .nil then line = line "paired=" || e["live"]~paired "alone=" || e["live"]~alone "state=" || e["said"]
    out~append(line)
  end
  return out

/* ------------------------------------------------------------------ */
/* In the decider: who is LIVE and who is SPARE for each part           */
/* ------------------------------------------------------------------ */
::class EstateFoldDirector public

::method init
  expose node placements pairs
  use strict arg node, placements
  pairs = .table~new

::method partId class
  use strict arg planId, unitId
  return planId || "/" || unitId

/* a plan's units, newly planned or found open after a restart */
::method adopt
  expose placements pairs
  use strict arg plan, resuming = .false
  do unitId over plan~pending
    partId = .EstateFoldDirector~partId(plan~planId, unitId)
    if pairs~hasIndex(partId) then iterate
    c = .directory~new
    c["partId"] = partId
    c["planId"] = plan~planId
    c["unitId"] = unitId
    c["unit"] = plan~unit(unitId)
    c["kind"] = .EstateFoldApp~kindOf(c["unit"])
    c["state"] = "UNPLACED"
    c["liveMi"] = ""; c["spareMi"] = ""; c["epoch"] = 0
    c["step"] = 0; c["retryAt"] = 0; c["why"] = ""; c["heardAt"] = 0; c["hostAt"] = 0; c["spareTryAt"] = 0
    c["liveGen"] = ""; c["spareGen"] = ""; c["promotions"] = 0
    c["liveMsg"] = .nil; c["live"] = .nil; c["spare"] = .nil
    if resuming then do
      /* the lease journal says who held each half when the decider stopped */
      lv = placements~current(placements~jobId(plan~planId, unitId, "LIVE"))
      /* a lease that ran out while the decider was down holds nothing */
      if lv \== .nil then if lv~expiresEpochMs < .EstateClock~nowMs then lv = .nil
      if lv \== .nil then do
        c["state"] = "RUNNING"
        c["liveMi"] = lv~nodeId
        c["epoch"] = lv~ownershipEpoch
        c["live"] = lv
        sp = placements~current(placements~jobId(plan~planId, unitId, "SPARE"))
        if sp \== .nil then if sp~expiresEpochMs < .EstateClock~nowMs then sp = .nil
        if sp \== .nil then do
          c["spareMi"] = sp~nodeId
          c["spare"] = sp
        end
        c["heardAt"] = time("T")
        .EstateLog~progress("DECIDE", "pair" partId "found in the lease journal: LIVE" c["liveMi"] "SPARE" c["spareMi"] "epoch" c["epoch"])
      end
    end
    pairs[partId] = c
  end

/* the decider's turn */
::method tick
  expose node placements pairs
  numeric digits 20
  now = time("T")
  mis = node~freshMis
  do partId over pairs~allIndexes~sort
    c = pairs[partId]
    if c["state"] == "DONE" then iterate
    if c["state"] == "UNPLACED" then do
      if now >= c["retryAt"] then self~placeNew(c, mis, now)
      iterate
    end
    liveLost = self~lost(mis, c["liveMi"], c, "liveGen")
    spareLost = .false
    if c["spareMi"] \== "" then spareLost = self~lost(mis, c["spareMi"], c, "spareGen")
    select
      when liveLost & (c["spareMi"] == "" | spareLost) then self~startAgain(c, "its LIVE" c["liveMi"] "is lost and it had no SPARE to take over")
      when liveLost then self~promote(c, mis, now)
      when spareLost then self~replaceSpare(c, mis, now, "its SPARE" c["spareMi"] "is lost")
      when c["spareMi"] == "" then do
        if now >= c["spareTryAt"] then self~replaceSpare(c, mis, now, "")
      end
      otherwise nop
    end
    if c["state"] \== "RUNNING" then iterate
    self~renew(c, now)
    /* a LIVE that has said nothing since it was told to host is told again */
    if c["state"] == "RUNNING" then if now - c["heardAt"] > 10 & now - c["hostAt"] > 10 then do
      c["hostAt"] = now
      if c["liveMsg"] \== .nil then node~pairAssign(c["liveMi"], c["liveMsg"])
      if c["spareMi"] \== "" & c["spare"] \== .nil then self~sendHost(c, "SPARE")
    end
  end

/* an MI is lost when its adverts have stopped, or when it has restarted
   (a new capability generation: whatever it held in memory is gone) */
::method lost private
  use strict arg mis, mi, c, genKey
  if \mis~hasIndex(mi) then return .true
  if c[genKey] == "LAPSED" then return .true
  gen = mis[mi]["capGen"]
  if c[genKey] == "" then do
    c[genKey] = gen
    return .false
  end
  return c[genKey] \== gen

/* candidates: MIs holding nothing first, so parts spread across the estate */
::method tiers private
  expose pairs
  use strict arg mis, without = ""
  used = .table~new
  do c over pairs~allItems
    if c["state"] == "DONE" then iterate
    if c["liveMi"] \== "" then used[c["liveMi"]] = 1
    if c["spareMi"] \== "" then used[c["spareMi"]] = 1
  end
  free = .array~new
  all = .array~new
  do mi over mis~allIndexes~sort
    if wordPos(mi, without) > 0 then iterate
    all~append(mi)
    if \used~hasIndex(mi) then free~append(mi)
  end
  return .array~of(free, all)

::method placeNew private
  expose node placements
  use strict arg c, mis, now
  t = self~tiers(mis)
  d = .nil
  do ids over t
    if ids~items = 0 then iterate
    d = placements~placePair(c["planId"], c["unitId"], c["kind"], ids, t[2], node~leaseSeconds)
    if d["code"] == "PAIR_PLACED" then leave
  end
  if d == .nil then why = "no MI is advertising"
  else if d["code"] \== "PAIR_PLACED" then why = d["code"] d["detail"]
  else why = ""
  if why \== "" then do
    if why \== c["why"] then .EstateLog~warn("DECIDE", "pair" c["partId"] "waits:" why)
    c["why"] = why
    c["retryAt"] = now + 3
    return
  end
  c["why"] = ""
  c["live"] = d["live"]; c["spare"] = d["spare"]
  c["liveMi"] = d["live"]~nodeId; c["spareMi"] = d["spare"]~nodeId
  c["epoch"] = d["epoch"]
  c["liveGen"] = mis[c["liveMi"]]["capGen"]; c["spareGen"] = mis[c["spareMi"]]["capGen"]
  c["state"] = "RUNNING"
  c["heardAt"] = now; c["hostAt"] = now
  .EstateLog~progress("DECIDE", "pair" c["partId"] "placed: LIVE" c["liveMi"] "(" || node~siteOf(c["liveMi"]) || ") SPARE" c["spareMi"] "(" || node~siteOf(c["spareMi"]) || ") epoch" c["epoch"] valueOr(c["unit"]~params, "jurisdictions", ""))
  self~sendHost(c, "SPARE")
  self~sendHost(c, "LIVE")

::method sendHost private
  expose node placements
  use strict arg c, half
  m = .table~new
  m["kind"] = "PAIR"
  m["op"] = "HOST"
  m["part"] = c["partId"]
  m["unit"] = c["unit"]~toTable
  m["epoch"] = c["epoch"]
  m["deciderKey"] = placements~proof~publicHex
  if half == "LIVE" then do
    m["role"] = "ACTIVE"
    m["peer"] = c["spareMi"]
    m["lease"] = .EstatePlacements~encode(c["live"])
    m["jobId"] = c["live"]~jobId
    c["liveMsg"] = m
    node~pairAssign(c["liveMi"], m)
  end
  else do
    m["role"] = "REPLAY"
    m["peer"] = c["liveMi"]
    m["peerKey"] = node~nodeKeyOf(c["liveMi"])
    m["lease"] = .EstatePlacements~encode(c["spare"])
    m["jobId"] = c["spare"]~jobId
    node~pairAssign(c["spareMi"], m)
  end

/* the LIVE's MI is lost: the SPARE's MI takes a new LIVE lease, whose
   epoch is the one its part is promoted at */
::method promote private
  expose node placements
  use strict arg c, mis, now
  oldLive = c["liveMi"]
  t = self~tiers(mis, oldLive)
  pr = placements~promotePair(c["planId"], c["unitId"], c["kind"], t[2], node~leaseSeconds)
  if pr["live"] == .nil then do
    .EstateLog~error("DECIDE", "pair" c["partId"] || ": LIVE" oldLive "is lost and its SPARE could not be promoted:" pr["code"] pr["detail"])
    self~startAgain(c, "promotion failed:" pr["code"])
    return
  end
  c["promotions"] = c["promotions"] + 1
  c["live"] = pr["live"]
  c["liveMi"] = pr["live"]~nodeId
  c["liveGen"] = c["spareGen"]
  c["epoch"] = pr["epoch"]
  c["spare"] = pr["spare"]
  c["spareMi"] = ""; c["spareGen"] = ""
  if pr["spare"] \== .nil then do
    c["spareMi"] = pr["spare"]~nodeId
    c["spareGen"] = mis[c["spareMi"]]["capGen"]
  end
  c["heardAt"] = now; c["hostAt"] = now; c["spareTryAt"] = now + 3
  .EstateLog~progress("DECIDE", "pair" c["partId"] || ": LIVE" oldLive "is lost;" pr["code"] || ": LIVE is now" c["liveMi"] "at epoch" c["epoch"] || ", SPARE" c["spareMi"] pr["detail"])
  if c["spareMi"] \== "" then self~sendHost(c, "SPARE")
  m = .table~new
  m["kind"] = "PAIR"; m["op"] = "PROMOTE"
  m["part"] = c["partId"]; m["epoch"] = c["epoch"]
  m["peer"] = c["spareMi"]
  m["lease"] = .EstatePlacements~encode(c["live"]); m["jobId"] = c["live"]~jobId
  m["deciderKey"] = placements~proof~publicHex
  c["liveMsg"] = m
  node~pairAssign(c["liveMi"], m)
  /* for the deposed LIVE, should it come back: it reaches it then */
  self~sendStop(oldLive, c, "the part is LIVE on" c["liveMi"] "at epoch" c["epoch"], c["epoch"] - 1)

/* the SPARE is lost, or there is none: bring one up at another site within
   the unit's jurisdictions, or run on without and say so */
::method replaceSpare private
  expose node placements
  use strict arg c, mis, now, because
  if because == "" then because = "it has no SPARE"
  c["spareTryAt"] = now + 3
  if c["spareMi"] \== "" then do
    sp = placements~current(placements~jobId(c["planId"], c["unitId"], "SPARE"))
    if sp \== .nil then ignore = placements~release(sp)
  end
  lostSpare = c["spareMi"]
  t = self~tiers(mis, c["liveMi"] lostSpare)
  s = placements~placeSpare(c["planId"], c["unitId"], c["kind"], c["liveMi"], t[2], node~leaseSeconds)
  m = .table~new
  m["kind"] = "PAIR"; m["op"] = "RESPARE"
  m["part"] = c["partId"]; m["epoch"] = c["epoch"]
  if s~placed then do
    c["spare"] = s~lease
    c["spareMi"] = s~lease~nodeId
    c["spareGen"] = mis[c["spareMi"]]["capGen"]
    .EstateLog~progress("DECIDE", "pair" c["partId"] || ":" because "- new SPARE" c["spareMi"] "(" || node~siteOf(c["spareMi"]) || ")")
    self~sendHost(c, "SPARE")
    m["peer"] = c["spareMi"]
    node~pairAssign(c["liveMi"], m)
    return
  end
  if lostSpare \== "" then do
    c["spare"] = .nil
    c["spareMi"] = ""; c["spareGen"] = ""
    .EstateLog~warn("DECIDE", "pair" c["partId"] || ":" because || "; no other MI at another site within its jurisdictions (" || s~code || "): UNPROTECTED")
    m["peer"] = ""
    node~pairAssign(c["liveMi"], m)
  end

/* both halves are gone: the part's state is lost and it starts again.
   Its jurisdictions are unchanged. */
::method startAgain private
  expose placements
  use strict arg c, because
  do half over .array~of("LIVE", "SPARE")
    l = placements~current(placements~jobId(c["planId"], c["unitId"], half))
    if l \== .nil then ignore = placements~release(l)
  end
  .EstateLog~error("DECIDE", "pair" c["partId"] || ":" because || "; its state is lost and it starts again from step 0")
  self~sendStop(c["liveMi"], c, "the part starts again", c["epoch"])
  self~sendStop(c["spareMi"], c, "the part starts again", c["epoch"])
  c["liveMsg"] = .nil; c["live"] = .nil; c["spare"] = .nil
  c["state"] = "UNPLACED"
  c["liveMi"] = ""; c["spareMi"] = ""; c["liveGen"] = ""; c["spareGen"] = ""
  c["step"] = 0; c["retryAt"] = 0; c["restarts"] = valueOr(c, "restarts", 0) + 1

::method renew private
  expose node placements
  use strict arg c, now
  numeric digits 20
  nowMs = .EstateClock~nowMs
  do half over .array~of("live", "spare")
    l = c[half]
    if l == .nil then iterate
    if l~expiresEpochMs - nowMs > node~leaseSeconds * 500 then iterate
    r = placements~renew(l, placements~request(c["planId"], c["unitId"], c["kind"], half~upper), node~leaseSeconds)
    if \r~placed then do
      .EstateLog~warn("DECIDE", "pair" c["partId"] || ": the" half~upper "lease on" l~nodeId "could not be renewed (" || r~code || "); that half is lost")
      /* its MI fences itself when the lease runs out; the decider counts
         the half as lost from now (lost() sees the generation change) */
      c[half || "Gen"] = "LAPSED"
      c[half] = .nil
      iterate
    end
    c[half] = r~lease
    m = .table~new
    m["kind"] = "PAIR"; m["op"] = "RENEW"
    m["part"] = c["partId"]
    m["lease"] = .EstatePlacements~encode(r~lease); m["jobId"] = r~lease~jobId
    m["deciderKey"] = placements~proof~publicHex
    node~pairAssign(r~lease~nodeId, m)
  end

::method sendStop private
  expose node
  use strict arg mi, c, reason, epoch = ""
  if mi == "" then return
  m = .table~new
  m["kind"] = "PAIR"; m["op"] = "STOP"
  m["part"] = c["partId"]; m["reason"] = reason
  if epoch \== "" then m["epoch"] = epoch
  node~pairAssign(mi, m)

/* --- what the MIs report ----------------------------------------------- */
::method onReport
  expose node placements pairs
  use strict arg p
  c = pairs[p["part"]]
  if c == .nil then return
  kind = p["kind"]
  current = (p["mi"] == c["liveMi"] & valueOr(p, "epoch", "") = c["epoch"] & c["state"] == "RUNNING")
  select
    when kind == "PAIR.OUT" | kind == "PAIR.PAIRED" then if current then do
      c["step"] = p["step"]
      c["heardAt"] = time("T")
      c["paired"] = valueOr(p, "paired", .false)
    end
    when kind == "PAIR.RESULT" then do
      if c["state"] == "DONE" then do
        self~sendStop(p["mi"], c, "the plan has this part's result")
        return
      end
      if \current then do
        /* Job-to-Node's fence: only the holder of the current LIVE lease, at
           its epoch, can give the result */
        .EstateLog~warn("DECIDE", "pair" c["partId"] || ": a result from" p["mi"] "at epoch" valueOr(p, "epoch", "?") "is refused; the LIVE is" c["liveMi"] "at epoch" c["epoch"])
        self~sendStop(p["mi"], c, "deposed", c["epoch"] - 1)
        return
      end
      c["state"] = "DONE"
      c["step"] = p["step"]
      do half over .array~of("LIVE", "SPARE")
        l = placements~current(placements~jobId(c["planId"], c["unitId"], half))
        if l \== .nil then ignore = placements~release(l)
      end
      self~sendStop(c["liveMi"], c, "done")
      self~sendStop(c["spareMi"], c, "done")
      .EstateLog~progress("DECIDE", "pair" c["partId"] "DONE on" c["liveMi"] "at epoch" c["epoch"] || ":" p["step"] "steps," valueOr(p, "alone", 0) "of them with no SPARE," c["promotions"] "promotion(s)")
      node~pairDone(c["planId"], c["unitId"], p, c)
    end
    when kind == "PAIR.FAILED" then if p["mi"] == c["liveMi"] | p["mi"] == c["spareMi"] then do
      /* the job's own error: nothing is promoted; the plan fails */
      c["state"] = "DONE"
      do half over .array~of("LIVE", "SPARE")
        l = placements~current(placements~jobId(c["planId"], c["unitId"], half))
        if l \== .nil then ignore = placements~release(l)
      end
      self~sendStop(c["liveMi"], c, "the job failed")
      self~sendStop(c["spareMi"], c, "the job failed")
      node~pairFailed(c["planId"], c["unitId"], "JOB ERROR on" p["mi"] || ":" p["reason"])
    end
    when kind == "PAIR.REFUSED" then do
      .EstateLog~error("DECIDE", "pair" c["partId"] || ":" p["mi"] "refused to be its" p["role"] || ":" p["reason"])
      if c["state"] == "RUNNING" then do
        if p["mi"] == c["liveMi"] then self~startAgain(c, "its LIVE" p["mi"] "refused it")
        else if p["mi"] == c["spareMi"] then c["spareGen"] = "LAPSED"
      end
    end
    otherwise nop
  end

/* a plan has ended some other way: stop its parts */
::method drop
  expose placements pairs
  use strict arg planId, reason
  do c over pairs~allItems
    if c["planId"] \== planId | c["state"] == "DONE" then iterate
    c["state"] = "DONE"
    do half over .array~of("LIVE", "SPARE")
      l = placements~current(placements~jobId(c["planId"], c["unitId"], half))
      if l \== .nil then ignore = placements~release(l)
    end
    self~sendStop(c["liveMi"], c, reason)
    self~sendStop(c["spareMi"], c, reason)
  end

::method statusLines
  expose pairs
  out = .array~new
  do partId over pairs~allIndexes~sort
    c = pairs[partId]
    out~append("pair" partId c["state"] "live=" || c["liveMi"] "spare=" || c["spareMi"] "epoch=" || c["epoch"] "step=" || c["step"] "promotions=" || c["promotions"] "restarts=" || valueOr(c, "restarts", 0))
  end
  return out

::routine valueOr
  use arg t, k, default
  if t~hasIndex(k) then return t[k]
  return default

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "EstateApp.cls"
::requires "EstateMaterial.cls"
::requires "EstateLeases.cls"
::requires "ClusterPart.cls"
::requires "RTO2Pair.cls"
::requires "AlchemyRTO.cls"
