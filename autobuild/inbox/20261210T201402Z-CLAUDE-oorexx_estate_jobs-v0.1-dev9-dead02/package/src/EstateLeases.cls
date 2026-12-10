/* EstateLeases.cls - units placed by Job-to-Node, under signed leases.
 *
 * From dev8 the decider does not keep its own lease clock. Each unit
 * attempt is placed by the Job-to-Node allocator (job_node_allocator v0.6
 * zonal2):
 *   - each MI's capacity advert becomes a NodeCapabilityStatement (static:
 *     abilities, workgroup, jurisdictions, architecture, memory, disk, CPUs;
 *     its generation is the MI's start time, so a restarted MI invalidates
 *     every lease it held) and a NodeCapacityObservation (live: free memory,
 *     free disk, units running; it expires after three advert intervals);
 *   - a unit's JobPlacementRequest carries the kind's abilities and
 *     workgroup; its jobId is <planId>/<unitId>, so the ownership registry
 *     holds at most one current owner per unit: a unit cannot be running
 *     under two current leases;
 *   - the lease is signed by the decider's Ed25519 key (Crypto through
 *     OpenSSL) and every placement, renewal and release is checkpointed in
 *     the allocator's durable journal, signed with the same key;
 *   - the MI's heartbeats renew it; a renewal is bounded by the MI's last
 *     capacity observation, so an MI that stops advertising loses its
 *     leases without anyone deciding it is dead.
 *
 * The MI checks every lease it is given (EstateLeaseCheck): the decider's
 * signature, its own node id, the unit, and expiry with a clock allowance.
 * It stops a unit whose lease has run out, so work fenced off by the
 * decider does not carry on regardless.
 *
 * Which MIs may be considered for a placement (a free runner, enough free
 * memory) is the decider's count, given to the allocator through
 * EstatePlacementRegistry~candidates. Renewal and checks read the registry
 * directly, so a busy MI keeps the leases it already holds.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  9 Dec 2026.
 */

/* ------------------------------------------------------------------ */
/* UTC milliseconds since 1970: time("T") follows the local time zone   */
/* ------------------------------------------------------------------ */
::class EstateClock public
::method nowMs class
  numeric digits 20
  return (.DateTime~new~utcDate - 62135596800000000) % 1000

/* ------------------------------------------------------------------ */
/* The decider's signing key                                            */
/* ------------------------------------------------------------------ */
::class EstateLeaseProof public subclass JobNodeProofAuthority
::attribute publicHex get

::method init
  expose privateHex publicHex
  use strict arg seedHex
  kp = .Ed25519~keypair(seedHex)
  privateHex = kp["private"]
  publicHex = kp["public"]

/* the key in path (32 bytes of /dev/urandom, hex, mode 600), made once */
::method forFile class
  use strict arg path, issued = .false
  /* dev9: an issued key (on a grid MI, /etc/grid/lease-signing.key, made by
     the grid commissioning; REQ-00009427) is only ever read: a missing key,
     a symbolic link or anything but a regular file refuses the start. Off
     the grid the key is made here once. No shell either way: ooRexx's Unix
     extensions (rxunixsys) set the mask and the mode and read it back; the
     32 random bytes come from /dev/urandom read as a stream. */
  if issued then do
    if \SysFileExists(path) then raise syntax 88.900 array("the issued lease signing key" path "is missing; it is issued by the grid commissioning, never made here")
    if SysIsFileLink(path) then raise syntax 88.900 array("the issued lease signing key" path "is a symbolic link")
    if SysIsFileDirectory(path) then raise syntax 88.900 array("the issued lease signing key" path "is a folder")
  end
  if \issued & \SysFileExists(path) then do
    part = path || ".part"
    call SysFileDelete part
    old = SysUmask(63)              /* 077: nobody but the owner, from creation */
    seed = .EstateFs~randomHex(32)
    out = .Stream~new(part)
    out~open("write replace")
    out~lineOut(seed)
    out~close
    ignore = SysUmask(old)
    if seed~length \= 64 then raise syntax 88.900 array("cannot read 32 random bytes for the lease signing key")
    if SysChmod(part, "rw-------") \= 0 then raise syntax 88.900 array("cannot set mode 600 on" part)
    if SysFileMove(part, path) \= 0 then raise syntax 88.900 array("cannot make the lease signing key" path)
  end
  mode = SysStat(path, "P")
  if mode \== "-rw-------" then raise syntax 88.900 array("the lease signing key" path "must have mode 600 (-rw-------), not" mode)
  lines = .EstateFiles~readLines(path)
  seed = ""
  if lines~items > 0 then seed = lines[1]~strip~lower
  if seed~length \= 64 | verify(seed, "0123456789abcdef") \= 0 then raise syntax 88.900 array("the lease signing key" path "is not 32 bytes of hex")
  return self~new(seed)

::method sign
  expose privateHex
  use strict arg text
  return .Ed25519~sign(text, privateHex)

::method verify
  expose publicHex
  use strict arg text, signature
  if signature == "" then return .false
  return .Ed25519~verify(text, signature, publicHex)

/* ------------------------------------------------------------------ */
/* The MI's check of a lease it is given                                */
/* ------------------------------------------------------------------ */
::class EstateLeaseCheck public
/* "" when the lease is the decider's, for this MI and this unit, and not
   expired; otherwise why not */
::method reason class
  use strict arg leaseTable, publicHex, miId, jobId, nowMs, allowanceMs
  numeric digits 20
  if \leaseTable~isA(.MapCollection) then return "no lease"
  lease = .JobNodeNetworkCodec~decodeLease(leaseTable)
  if publicHex == "" then return "no decider key pinned"
  if \.Ed25519~verify(lease~canonical, lease~signature, publicHex) then return "the lease signature is not the decider's"
  if lease~nodeId~lower \== miId~lower then return "the lease is for" lease~nodeId
  if lease~jobId \== jobId then return "the lease is for unit" lease~jobId
  if nowMs > lease~expiresEpochMs + allowanceMs then return "the lease expired" (nowMs - lease~expiresEpochMs) % 1000 "s ago"
  return ""

::method expiresMs class
  use strict arg leaseTable
  return leaseTable["expiresEpochMs"]

/* ------------------------------------------------------------------ */
/* A registry whose allocation candidates the decider chooses           */
/* ------------------------------------------------------------------ */
::class EstatePlacementRegistry public subclass NodeCapabilityRegistry
::method init
  expose candidates
  candidates = .nil
  self~init:super

::method candidates
  expose candidates
  use strict arg ids
  candidates = ids

/* allocation iterates nodeIds; renewal and checks do not */
::method nodeIds
  expose candidates
  all = self~nodeIds:super
  if candidates == .nil then return all
  out = .array~new
  do id over all
    if candidates~hasItem(id) then out~append(id)
  end
  return out

/* ------------------------------------------------------------------ */
/* The decider's placements                                             */
/* ------------------------------------------------------------------ */
::class EstatePlacements public
::attribute proof get

::method init
  expose registry ownership allocator manager proof ownerId capGens journalPath sites
  use strict arg keyPath, journalPath, ownerId, issued = .false
  proof = .EstateLeaseProof~forFile(keyPath, issued)
  registry = .EstatePlacementRegistry~new
  ownership = .JobNodeOwnershipRegistry~new
  allocator = .JobNodeAllocator~new(registry, .nil, .nil, .nil, proof, "1", .nil, ownership)
  manager = .JobNodeDurablePlacementManager~new(allocator, ownership, .JobNodeDurableJournal~new(journalPath, .nil, proof))
  capGens = .table~new
  sites = .table~new

/* Job-to-Node's journal appends a whole snapshot per change, and each
   snapshot lists every ownership epoch ever issued: one per unit, for
   good. Measured: 400 units, 5.7 MB; the growth is quadratic. The
   decider therefore rebases it from time to time, through Job-to-Node's
   own API: a new ownership registry holding the current leases and the
   epochs of the units that can still be placed (keepJobIds), a new
   allocator at the same placement sequence, one signed snapshot of them
   in a new journal, which replaces the old by a rename. Units no longer
   wanted are never placed again, so their epochs fence nothing. */
::method journalBytes
  expose journalPath
  size = stream(journalPath, "c", "query size")
  if \datatype(size, "W") then return 0
  return size

::method rebase
  expose registry ownership allocator manager proof journalPath
  use strict arg keepJobIds
  before = self~journalBytes
  own2 = .JobNodeOwnershipRegistry~new
  do entry over ownership~epochEntries
    if keepJobIds~hasItem(entry[1]) then ignore = own2~restoreEpoch(entry[1], entry[2])
  end
  do lease over ownership~activeLeases
    ignore = own2~restoreEpoch(lease~jobId, lease~ownershipEpoch)
    if \own2~restoreCurrent(lease) then raise syntax 88.900 array("rebase could not carry lease" lease~placementId)
  end
  alloc2 = .JobNodeAllocator~new(registry, .nil, .nil, .nil, proof, "1", .nil, own2)
  ignore = alloc2~restoreSequence(allocator~sequenceValue)
  part = journalPath || ".rebase"
  call SysFileDelete part
  j2 = .JobNodeDurableJournal~new(part, .nil, proof)
  if \j2~appendSnapshot(alloc2~sequenceValue, own2, alloc2) then raise syntax 88.900 array("rebase could not write" part)
  /* the new journal must restore to the same state before it replaces
     the old one */
  own3 = .JobNodeOwnershipRegistry~new
  alloc3 = .JobNodeAllocator~new(registry, .nil, .nil, .nil, proof, "1", .nil, own3)
  rr = .JobNodeDurablePlacementManager~new(alloc3, own3, .JobNodeDurableJournal~new(part, .nil, proof))~restore(.EstateClock~nowMs)
  if \rr~ok then raise syntax 88.900 array("rebased journal does not restore:" rr~code)
  if alloc3~sequenceValue \= allocator~sequenceValue then raise syntax 88.900 array("rebased journal restores sequence" alloc3~sequenceValue "not" allocator~sequenceValue)
  /* dev9: no shell (an MI has none). ooRexx cannot rename over an existing
     file (SysFileMove and File~renameTo both refuse), so the old journal
     is deleted first. A crash between the two steps leaves only the
     verified .rebase file, which restore takes (see restore). */
  if SysFileExists(journalPath) then if SysFileDelete(journalPath) \= 0 then raise syntax 88.900 array("cannot replace" journalPath)
  if SysFileMove(part, journalPath) \= 0 then raise syntax 88.900 array("cannot rename" part "to" journalPath)
  ownership = own2
  allocator = alloc2
  /* the journal object numbers its snapshots from the file it reads */
  journal = .JobNodeDurableJournal~new(journalPath, .nil, proof)
  ignore = journal~loadLatest
  manager = .JobNodeDurablePlacementManager~new(alloc2, own2, journal)
  return .array~of(before, self~journalBytes, own2~epochEntries~items, own2~activeLeases~items)

/* after a decider restart: placement sequence, ownership epochs and the
   leases still current, from the last committed journal snapshot */
::method restore
  expose manager journalPath proof allocator ownership
  /* a rebase interrupted after it deleted the old journal: its new
     journal was verified before the delete, so it is taken */
  part = journalPath || ".rebase"
  if \SysFileExists(journalPath) & SysFileExists(part) then do
    if SysFileMove(part, journalPath) \= 0 then raise syntax 88.900 array("cannot recover" part)
    .EstateLog~warn("LEASES", "an interrupted journal rebase was completed:" journalPath)
    manager = .JobNodeDurablePlacementManager~new(allocator, ownership, .JobNodeDurableJournal~new(journalPath, .nil, proof))
  end
  r = manager~restore(.EstateClock~nowMs)
  return r

/* an MI's capacity advert: its capability once per MI run, its capacity
   every time */
::method observe
  expose registry capGens sites
  use strict arg p, intervalSeconds
  numeric digits 20
  mi = p["mi"]
  gen = p["capGen"]
  if gen == .nil then return .false
  if capGens[mi] \== gen then do
    tags = .array~new
    if valueOr(p, "workgroup", "") \== "" then tags~append("WORKGROUP:" || p["workgroup"]~upper)
    if valueOr(p, "site", "") \== "" then tags~append("SITE:" || p["site"]~upper)
    c = .NodeCapabilityStatement~new(mi, gen, "estate-advert:" || mi || ":" || gen, valueOr(p, "jurisdictions", .array~new), .nil, .nil, .nil, valueOr(p, "abilities", .array~new), .nil, tags, valueOr(p, "arch", ""), valueOr(p, "memTotalMB", 0), valueOr(p, "diskTotalMB", 0), valueOr(p, "cpus", 1))
    registry~advertiseCapability(c)
    capGens[mi] = gen
    sites[mi] = valueOr(p, "site", "")~upper
  end
  /* observed by the decider when it arrives: lease expiry and freshness
     are judged on one clock, the decider's */
  observed = .EstateClock~nowMs
  o = .NodeCapacityObservation~new(mi, gen, p["obsSeq"], observed, observed + intervalSeconds * 3000, valueOr(p, "memFreeMB", 0), valueOr(p, "diskFreeMB", 0), max(0, valueOr(p, "runners", 1) - valueOr(p, "unitsRunning", 0)), 0, 0, valueOr(p, "unitsRunning", 0), "estate-advert:" || mi || ":" || p["obsSeq"])
  return registry~observeCapacity(o)

/* what a unit asks of a node: deterministic, so its digest is stable */
::method request
  expose ownerId
  use strict arg planId, unitId, kind, role = ""
  tags = .array~new
  if kind~workgroup \== "" then tags~append("WORKGROUP:" || kind~workgroup~upper)
  jur = .nil
  if kind~hasMethod("JURISDICTIONS") then if kind~jurisdictions~items > 0 then jur = kind~jurisdictions
  req = .JobNodeRequirement~new(jur, .nil, .nil, .nil, kind~abilities, .nil, tags)
  return .JobPlacementRequest~new(self~jobId(planId, unitId, role), req, ownerId)

/* dev9: a unit runs as an RTO2 pair, each half under its own lease:
   plan/unit#LIVE and plan/unit#SPARE.  No role: the dev8 single lease. */
::method jobId
  use strict arg planId, unitId, role = ""
  if role == "" then return planId || "/" || unitId
  return planId || "/" || unitId || "#" || role~upper

::method siteOf
  expose sites
  use strict arg mi
  if sites~hasIndex(mi) then return sites[mi]
  return ""

/* the MI for one unit among the candidates the decider counts free */
::method place
  expose registry manager
  use strict arg request, candidateIds, leaseSeconds
  registry~candidates(candidateIds)
  signal on syntax name failed
  d = manager~allocate(request, .EstateClock~nowMs, leaseSeconds * 1000)
  registry~candidates(.nil)
  return d
failed:
  registry~candidates(.nil)
  raise propagate

/* ------------------------------------------------------------------ */
/* dev9: a unit as an RTO2 pair (standing rule 4).  The LIVE runs; the   */
/* SPARE holds the LIVE's committed state and runs nothing.  Both obey   */
/* the kind's jurisdictions.  The SPARE must be at another site: two     */
/* MIs at one site are not two failure domains, and an MI whose site is  */
/* not known is not one either.  If no such SPARE can be placed the LIVE */
/* is not placed either: the unit waits, RECOVERY_UNAVAILABLE, and is    */
/* never widened to another jurisdiction (REQ-00009119, -9135).          */
/* Answers a Directory: code (PAIR_PLACED, RECOVERY_UNAVAILABLE or       */
/* Job-to-Node's own code for the LIVE), live, spare (leases), epoch     */
/* (the LIVE lease's ownership epoch, which is the RTO2 activation       */
/* epoch), detail.                                                       */
/* ------------------------------------------------------------------ */
::method placePair
  use strict arg planId, unitId, kind, liveIds, spareIds, leaseSeconds
  out = .directory~new
  d = self~place(self~request(planId, unitId, kind, "LIVE"), liveIds, leaseSeconds)
  if \d~placed then do
    out["code"] = d~code; out["detail"] = "LIVE:" d~code
    return out
  end
  live = d~lease
  s = self~placeSpare(planId, unitId, kind, live~nodeId, spareIds, leaseSeconds)
  if s~placed then do
    out["code"] = "PAIR_PLACED"; out["live"] = live; out["spare"] = s~lease
    out["epoch"] = live~ownershipEpoch; out["detail"] = ""
    return out
  end
  ignore = self~release(live)
  out["code"] = "RECOVERY_UNAVAILABLE"
  out["detail"] = "no SPARE at another site within the unit's jurisdictions (SPARE:" s~code || "); the LIVE lease on" live~nodeId "was released"
  return out

/* the SPARE for a LIVE on liveNode: never at liveNode's site, never at an
   unknown site */
::method placeSpare
  use strict arg planId, unitId, kind, liveNode, spareIds, leaseSeconds
  liveSite = self~siteOf(liveNode)
  ok = .array~new
  do mi over spareIds
    site = self~siteOf(mi)
    if mi \== liveNode & site \== "" & site \== liveSite then ok~append(mi)
  end
  return self~place(self~request(planId, unitId, kind, "SPARE"), ok, leaseSeconds)

/* The LIVE is lost.  The SPARE's MI becomes the LIVE under a new lease,
   whose ownership epoch is higher than any the old LIVE held: that is the
   epoch the SPARE is promoted at, and every envelope from the deposed
   LIVE is fenced by it.  Then a new SPARE is placed at another site.  If
   none can be, the job goes on UNPROTECTED and says so: stopping a job
   that has already failed over gains nothing.
   Answers a Directory: code (PROMOTED, PROMOTED_UNPROTECTED, NO_SPARE,
   or Job-to-Node's code for the new LIVE), live, spare, epoch, detail. */
::method promotePair
  use strict arg planId, unitId, kind, spareIds, leaseSeconds
  out = .directory~new
  spare = self~current(self~jobId(planId, unitId, "SPARE"))
  if spare == .nil then do
    out["code"] = "NO_SPARE"; out["detail"] = "no current SPARE lease for" planId || "/" || unitId
    return out
  end
  old = self~current(self~jobId(planId, unitId, "LIVE"))
  oldEpoch = 0
  if old \== .nil then do
    oldEpoch = old~ownershipEpoch
    ignore = self~release(old)
  end
  node = spare~nodeId
  ignore = self~release(spare)
  d = self~place(self~request(planId, unitId, kind, "LIVE"), .array~of(node), leaseSeconds)
  if \d~placed then do
    out["code"] = d~code; out["detail"] = "the SPARE's MI" node "could not take the LIVE:" d~code
    return out
  end
  out["live"] = d~lease; out["epoch"] = d~lease~ownershipEpoch
  if old \== .nil & out["epoch"] <= oldEpoch then raise syntax 88.900 array("promotion did not raise the epoch:" oldEpoch "to" out["epoch"])
  s = self~placeSpare(planId, unitId, kind, node, spareIds, leaseSeconds)
  if s~placed then do
    out["code"] = "PROMOTED"; out["spare"] = s~lease; out["detail"] = ""
  end
  else do
    out["code"] = "PROMOTED_UNPROTECTED"; out["spare"] = .nil
    out["detail"] = "no new SPARE at another site within the unit's jurisdictions (" || s~code || ")"
  end
  return out

::method renew
  expose manager
  use strict arg lease, request, leaseSeconds
  return manager~renewPlacement(lease, request, .EstateClock~nowMs, leaseSeconds * 1000)

::method release
  expose manager
  use strict arg lease
  return manager~releasePlacement(lease)

::method current
  expose ownership
  use strict arg jobId
  return ownership~current(jobId, .EstateClock~nowMs)

::method encode class
  use strict arg lease
  return .JobNodeNetworkCodec~encodeLease(lease)

::method decode class
  use strict arg t
  return .JobNodeNetworkCodec~decodeLease(t)

::routine valueOr
  use arg t, k, d
  if t~hasIndex(k) then return t[k]
  return d

::requires "EstateKit.cls"
::requires "EstateLog.cls"
::requires "rxunixsys" LIBRARY
::requires "crypto.cls"
::requires "JobNodeAllocator.cls"
::requires "JobNodeLiveness.cls"
::requires "JobNodeDurableState.cls"
::requires "JobNodeNetworkService.cls"
