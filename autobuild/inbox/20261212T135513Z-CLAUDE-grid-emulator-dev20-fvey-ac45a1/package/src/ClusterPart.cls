/* ClusterPart.cls -- one part of a split job as an RTO2 replica (ACTIVE or REPLAY).  Architecture: Tom Dyer.
   Coding: Claude (Opus 5.5), 9 Dec 2026, on AlchemyClusteredApp (alchemy_rto_core dev6; dev3 core by ChatGPT).
   The job object is handed in; the part asks it only zero, add and compute(k).
   State: the next index into the part's range and the running total (the job says what zero and add are), plus the committed copies. */
::class ClusterPart subclass AlchemyClusteredApp public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-09"
::attribute lo get
::attribute hi get
::attribute idx get
::attribute acc get
::attribute cIdx get
::attribute cAcc get
::method init
  expose lo hi idx acc cIdx cAcc job
  use strict arg partId, nodeId, role, lo, hi, job=.nil
  idx=0; acc=0; cIdx=0; cAcc=0
  if job==.nil then raise syntax 93.900 array("ClusterPart needs a job object")
  acc=job~zero; cAcc=acc
  forward class (super) array (partId, nodeId, role, .nil)
::method finished
  expose lo hi cIdx
  return lo+cIdx>hi
/* the job's step, as a state image: nothing is changed here */
::method proposeNext
  expose lo idx acc job cIdx cAcc
  numeric digits 30
  d=.Directory~new; d["idx"]=cIdx+1; d["acc"]=job~add(cAcc, job~compute(lo+cIdx)); d["cIdx"]=cIdx; d["cAcc"]=cAcc
  return d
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
  expose idx acc cIdx cAcc
  cIdx=idx; cAcc=acc
::method rtoCommitReplayState
  expose idx acc cIdx cAcc
  cIdx=idx; cAcc=acc
::method rtoRollbackToCommitted
  expose idx acc cIdx cAcc
  idx=cIdx; acc=cAcc
::method rtoBind; return .true
::method rtoActivate; return .true
::requires "AlchemyClusteredApp.cls"
