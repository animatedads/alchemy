/* ClusterPart.cls -- one part of a split job as an RTO2 replica (ACTIVE or REPLAY).  Architecture: Tom Dyer.
   Coding: Claude (Opus 5.5), 9 Dec 2026, on AlchemyClusteredApp (alchemy_rto_core dev6; dev3 core by ChatGPT).
   The job object is handed in; the part asks it only zero, add and compute(k).
   State: the next index into the part's range and the running total (the job says what zero and add are), plus the committed copies. */
::class ClusterPart subclass AlchemyClusteredApp public
::method module_version class
  return "0.1-dev27"
::method module_lastChanged class
  return "2026-12-13"
::attribute lo get
::attribute hi get
::attribute idx get
::attribute acc get
::attribute cIdx get
::attribute cAcc get
::attribute waveFirst get     /* dev27: the first step of the last committed wave (one step when width is 1) */
::method init
  expose lo hi idx acc cIdx cAcc job width waveFirst part
  use strict arg partId, nodeId, role, lo, hi, job=.nil, width=1
  idx=0; acc=0; cIdx=0; cAcc=0; waveFirst=1; part=partId
  if job==.nil then raise syntax 93.900 array("ClusterPart needs a job object")
  acc=job~zero; cAcc=acc
  forward class (super) array (partId, nodeId, role, .nil)
::method finished
  expose lo hi cIdx
  return lo+cIdx>hi
/* the job's step, as a state image: nothing is changed here */
::method proposeNext
  expose lo idx acc job cIdx cAcc width
  numeric digits 30
  if width>1 then if job~hasMethod("COMPUTEWAVE") then return self~proposeWave
  d=.Directory~new; d["idx"]=cIdx+1; d["acc"]=job~add(cAcc, job~compute(lo+cIdx)); d["cIdx"]=cIdx; d["cAcc"]=cAcc
  return d
/* dev27 (Tom Dyer, 13 Dec 2026: the work handed to µMIs "would effectively be an rto"; "if the uMI runs fail, your
   initial move is state~rollback"; "a very neat snapshot point for mi -> mi replication").  A wave of up to width
   steps runs at once, one step to each µMI of this MI's pool.  The wave is one RTO step: committed (and mirrored to the
   backup MI) only whole, so a backup carries on from the last committed wave and no committed step runs again.  If
   any µMI run in the wave fails, the first move is state~rollback to the committed state; the wave then runs again,
   whole, up to three times.  A Rexx error in the job is the job's own: rollback, then a JOB ERROR. */
::method proposeWave private
  expose lo hi job cIdx cAcc width part
  numeric digits 30
  n=min(width, hi-(lo+cIdx)+1)
  ks=.array~new; do k=0 to n-1; ks~append(lo+cIdx+k); end
  do attempt=1 to 3
    signal on syntax name jobError
    r=job~computeWave(ks)                /* the results in order, or why the µMI side failed */
    signal off syntax
    if r~isA(.Array) then leave
    self~rtoRollbackToCommitted
    tail=""; if attempt<3 then tail="; running it again"
    job~say("STATE ROLLBACK" part "to committed step" cIdx": wave" ks[1]"-"ks[n] "failed ("r")"tail)
  end
  if \r~isA(.Array) then raise syntax 93.900 array("µMI wave" ks[1]"-"ks[n] "failed three times, rolled back each time:" r)
  a=cAcc; do v over r; a=job~add(a, v); end
  d=.Directory~new; d["idx"]=cIdx+n; d["acc"]=a; d["cIdx"]=cIdx; d["cAcc"]=cAcc
  job~say("WAVE" part "steps" ks[1]"-"ks[n] "on" n "µMI(s): proposed, waiting for commit")
  return d
jobError:
  co=condition("O")
  self~rtoRollbackToCommitted
  job~say("STATE ROLLBACK" part "to committed step" cIdx": wave" ks[1]"-"ks[n] "raised" co["CODE"])
  raise propagate
::method commitMirrored
  expose idx acc
  use strict arg state, seq
  idx=state["idx"]; acc=state["acc"]
  return self~commitMirroredState("STEP-"seq, seq)
::method commitLocal
  expose idx acc
  use strict arg state
  idx=state["idx"]; acc=state["acc"]
  return self~commitState("STEP-"idx)
::method rtoExportState
  expose idx acc cIdx cAcc
  d=.Directory~new; d["idx"]=idx; d["acc"]=acc; d["cIdx"]=cIdx; d["cAcc"]=cAcc
  return d
::method rtoImportState
  expose idx acc cIdx cAcc
  use strict arg d
  idx=d["idx"]; acc=d["acc"]; cIdx=d["cIdx"]; cAcc=d["cAcc"]
::method rtoCommitLocalState
  expose idx acc cIdx cAcc waveFirst
  waveFirst=cIdx+1; cIdx=idx; cAcc=acc
::method rtoCommitReplayState
  expose idx acc cIdx cAcc waveFirst
  waveFirst=cIdx+1; cIdx=idx; cAcc=acc
::method rtoRollbackToCommitted
  expose idx acc cIdx cAcc
  idx=cIdx; acc=cAcc
::method rtoBind; return .true
::method rtoActivate; return .true
::requires "AlchemyClusteredApp.cls"
