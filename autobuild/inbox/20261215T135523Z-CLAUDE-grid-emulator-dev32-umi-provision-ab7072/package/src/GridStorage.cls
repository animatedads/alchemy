/* GridStorage.cls -- the bulldozer test's half of the platform: Storage Fabric nodes per site, the catalogue that
   repairs replicas after a site is lost, a durable job part (RTO2 journal of a job's Storage Fabric calls), and the
   platform object a durable job is handed.  Architecture: Tom Dyer (10 Dec 2026: "the bulldozer test" -- a whole data
   centre disappears without warning; committed work survives; the application writes no recovery code).
   Coding: Claude (Opus 5.5), grid chat, 10 Dec 2026.  rexxos_grid_emulator v0.1-dev6.

   Replica policy is the Storage Fabric's own: StorageRef, StorageObject, StorageLocation, StorageReplicaRequirement
   and StorageReplicaPolicy~assess from oorexx_storage_fabric v0.1-dev23.  A write is admitted only when two
   AVAILABLE, VERIFIED, SAFE locations sit in two distinct sites (two failure domains): two machines, two racks or
   two power feeds in one site do not count.

   How a plain loop survives:  every Storage Fabric call a job makes is call n of its journal.  Before call n touches
   storage its intent (n and a chained hash of calls 1..n) is committed to the backup in another site through RTO2
   (DELTA, ACK, commit, COMMIT).  Then the object goes to two sites, keyed by its name, put-if-absent with the same
   SHA-256: a repeat is PRESENT, never a second copy.  A promoted backup runs the job again from the start: calls
   already done return at once without touching storage; the one call whose intent was committed but not known done
   is redone (idempotent); the chain must match, or the job did not repeat itself (REPLAY DIVERGED).  So the
   checkpoint and the side effects cannot disagree.  The job must be deterministic outside its platform calls. */

/* the Storage Fabric node of one site: objects by name, written to a temporary file, read back and checked, then
   renamed.  It lives at its MU: a bulldozer at the site takes it, its disk and its queue. */
::class GridStorageNode public
::method module_version class
  return "0.1-dev15"
::method module_lastChanged class
  return "2026-12-11"
::attribute name get unguarded    /* unguarded throughout: a node has one thread; KILL SITE, holding the Grid's */
::attribute site get unguarded    /* lock, reads its site, so a guarded node waiting on the Grid would deadlock */
::attribute gone get unguarded
::attribute inc get unguarded     /* the node's incarnation: a site rebuilt empty is a new provider holding nothing */
::method key unguarded            /* the provider identity a location belongs to: name#incarnation */
  expose name inc
  return name"#"inc
::method init
  expose name site dir grid gone objects inc
  use strict arg name, site, dir, grid, inc=1
  gone=0; objects=.directory~new
  call gridMkdirs dir
::method start unguarded
  expose name grid gone inc
  who=name"#"inc; call gridEnrol who               /* dev13: a participant in virtual time */
  reply
  call gridEnter who
  signal on syntax name died
  do while grid~running & \gone
    grid~beat(name)
    do forever
      if gone then leave
      m=grid~recv(name); if m==.nil then leave
      self~handle(m)
    end
    call gridPause who, 0.01
  end
  call gridLeave who
  return
died:
  call gridLeave who
  grid~threadDied(name, condition("O"))
::method handle unguarded
  expose name site grid gone
  use strict arg m
  t=m["type"]
  select
    when t=="PUT" then do
      st=self~store(m["obj"], m["data"], m["digest"], m["part"], m["epoch"], m["label"])
      if gone then return
      a=.directory~new; a["type"]="SFACK"; a["obj"]=m["obj"]; a["call"]=m["call"]; a["part"]=m["part"]
      a["status"]=st; a["node"]=name; a["site"]=site; a["label"]=m["label"]; a["digest"]=m["digest"]
      a["key"]=self~key; a["epoch"]=m["epoch"]        /* dev8: the provider incarnation and the owner epoch */
      ignore=grid~send(name, m["from"], a)
    end
    when t=="GET" then do              /* a repair copy asked for by another node: the bytes go over the links */
      a=m~copy; a["type"]="GOT"; a["data"]=self~read(m["obj"]); a["found"]=(a["data"]\==.nil)
      if a["data"]==.nil then a["data"]=""
      ignore=grid~send(name, m["from"], a)
    end
    when t=="GOT" then do
      if \m["found"] then do; grid~catalogue~repairFailed(m["obj"], name); return; end
      st=self~store(m["obj"], m["data"], m["digest"], "", 0, m["label"])
      grid~catalogue~repaired(m["obj"], name, st)
    end
    otherwise nop
  end
/* put-if-absent by name; the same digest again is PRESENT; a different one is CONFLICT; a stale epoch is FENCED */
::method store unguarded
  expose name site dir grid gone objects
  use strict arg obj, data, digest, part, epoch, label
  if gone then return "GONE"
  if part\=="" then if epoch<grid~liveEpoch(part".LIVE", name) then do
    grid~say(name, grid~zoneOfSite(site), "FENCED write of" obj "for" part "at epoch" epoch": the service is at epoch" grid~liveEpoch(part".LIVE", name))
    return "FENCED"
  end
  if .CryptoHash~hashString(data, "SHA256")~lower\==digest then do
    grid~say(name, grid~zoneOfSite(site), "STORAGE CORRUPT" obj": the data offered does not match its digest" digest~left(12) "("data~length "bytes)")
    return "CORRUPT"
  end
  if objects~hasIndex(obj) then do
    if objects[obj]\==digest then do
      grid~say(name, grid~zoneOfSite(site), "STORAGE CONFLICT" obj": held" objects[obj]~left(12) "offered" digest~left(12))
      return "CONFLICT"
    end
    grid~catalogue~located(obj, digest, self~key, site, label)
    return "PRESENT"
  end
  f=dir"/"self~fileName(obj); tmp=f".tmp"
  call SysFileDelete tmp
  /* dev15: every step of the write is checked and a failure says which (a host with a full disk or no inodes
     left gave CORRUPT on every retry, with nothing to say why) */
  s=.stream~new(tmp); st=s~open("write replace")
  if st\=="READY:" then do; grid~say(name, grid~zoneOfSite(site), "STORAGE CORRUPT" obj": cannot open" tmp "for writing:" st s~description); return "CORRUPT"; end
  left=s~charout(data); s~close
  s=.stream~new(tmp); st=s~open("read")
  if st\=="READY:" then do; grid~say(name, grid~zoneOfSite(site), "STORAGE CORRUPT" obj": cannot read back" tmp":" st s~description); call SysFileDelete tmp; return "CORRUPT"; end
  back=s~charin(1, s~chars); s~close
  if .CryptoHash~hashString(back, "SHA256")~lower\==digest then do
    grid~say(name, grid~zoneOfSite(site), "STORAGE CORRUPT" obj": wrote" data~length "bytes ("left "not written), read back" back~length "(disk full, or out of inodes?)" dir)
    call SysFileDelete tmp; return "CORRUPT"
  end
  if gone then do; call SysFileDelete tmp; return "GONE"; end
  /* dev8 (REQ-00009569): the fence is checked again at publication, not only before the write */
  if part\=="" then if epoch<grid~liveEpoch(part".LIVE", name) then do
    call SysFileDelete tmp
    grid~say(name, grid~zoneOfSite(site), "FENCED write of" obj "for" part "at epoch" epoch "at publication: the service is at epoch" grid~liveEpoch(part".LIVE", name))
    return "FENCED"
  end
  rc=SysFileMove(tmp, f)
  if rc\==0 then do; call SysFileDelete tmp; return "WRITE-FAILED rename rc" rc; end
  s=.stream~new(f); if s~open("read")\=="READY:" then return "WRITE-FAILED unreadable after rename"
  back=s~charin(1, s~chars); s~close
  if .CryptoHash~hashString(back, "SHA256")~lower\==digest then do; call SysFileDelete f; return "WRITE-FAILED digest after rename"; end
  objects[obj]=digest
  grid~catalogue~located(obj, digest, self~key, site, label)
  return "STORED"
::method read unguarded
  expose dir objects
  use strict arg obj
  if \objects~hasIndex(obj) then return .nil
  s=.stream~new(dir"/"self~fileName(obj)); if s~open("read")\=="READY:" then return .nil
  d=s~charin(1, s~chars); s~close
  return d
::method fileName
  use strict arg obj
  return obj~changestr("%", "%25")~changestr("/", "%2F")
/* what is on this node's disk now, read back and hashed: name -> SHA-256 (the acceptance test reads this) */
::method contents unguarded
  expose dir gone
  out=.directory~new
  if gone then return out
  call SysFileTree dir"/*", "f.", "FO"
  do i=1 to f.0
    n=filespec("N", f.i); if n~right(4)==".tmp" then iterate
    s=.stream~new(f.i); s~open("read"); d=s~charin(1, s~chars); s~close
    out[n~changestr("%2F", "/")~changestr("%25", "%")]=.CryptoHash~hashString(d, "SHA256")~lower
  end
  return out
/* the bulldozer: the node, its disk and its queue are gone at once; files are deleted, nothing is flushed */
::method destroy unguarded
  expose dir gone objects
  gone=1
  call SysFileTree dir"/*", "f.", "FO"
  do i=1 to f.0; call SysFileDelete f.i; end
  call SysRmDir dir
  return

/* the Storage authority's catalogue: every object, its digest, its label and the nodes that hold it.  Every second it
   assesses each object with the Storage Fabric's own replica policy (2 replicas, 2 sites, 2 failure domains) over
   the nodes that are up; an object below that is copied node to node to a lawful site that does not hold it.
   OFFLINE is not LOST: a down node's copies stop counting, they are not forgotten.  A location belongs to one node
   incarnation (name#n): a site rebuilt empty is a new provider, and the copies the bulldozer took never count again
   (dev6: found by the acceptance test, which reads the nodes' disks rather than trusting this catalogue).  In the estate the authority is
   itself replicated across sites; here it is not at any site (not emulated in dev6). */
::class GridStorageCatalogue public
::method module_version class
  return "0.1-dev13"
::method module_lastChanged class
  return "2026-12-11"
::method init
  expose grid objs pending policy req waiting repairing done
  use strict arg grid
  objs=.directory~new; pending=.directory~new; policy=.StorageReplicaPolicy~new
  req=.StorageReplicaRequirement~new(2, 0, 2, 2)
  waiting=0; repairing=0; done=0
::method located
  expose objs
  use strict arg obj, digest, node, site, label
  o=objs[obj]
  numeric digits 20
  if o==.nil then do; o=.directory~new; o["digest"]=digest; o["label"]=label; o["nodes"]=.directory~new; o["at"]=gridNowT(); objs[obj]=o; end
  o["nodes"][node]=site
::method assess
  expose objs policy req grid
  use strict arg obj
  o=objs[obj]; if o==.nil then return .nil
  so=.StorageObject~new(.StorageRef~new(obj, o["digest"]), obj, 0)
  do n over o["nodes"]~allIndexes
    st="AVAILABLE"; if \grid~storageLive(n) then st="OFFLINE"
    so~addLocation(.StorageLocation~new("storage.fabric.emulator", n":"obj, "", st, "", .true, o["digest"], "SAFE", "STABLE", n, "emulator", o["nodes"][n], o["nodes"][n]))
  end
  return policy~assess(so, req)
::method satisfiedObject
  use strict arg obj
  a=self~assess(obj); if a==.nil then return .false
  return a~satisfied
::method unsatisfied
  expose objs
  n=0; do k over objs~allIndexes; if \self~satisfiedObject(k) then n+=1; end
  return n
::method count
  expose objs
  return objs~items
::method repaired
  expose objs pending done
  use strict arg obj, node, st
  pending~remove(obj)
  if st=="STORED" | st=="PRESENT" then done+=1
::method repairFailed
  expose pending
  use strict arg obj, node
  pending~remove(obj)
/* one repair pass: copy every object below the requirement to a lawful site that does not hold it */
::method pass
  expose objs pending grid waiting repairing done
  numeric digits 20
  started=0; stuck=0; now=gridNowT()
  do obj over objs~allIndexes
    if now-objs[obj]["at"]<10 then iterate        /* a write still in flight is the writer's business, not repair's */
    if self~satisfiedObject(obj) then iterate
    if pending~hasIndex(obj) then if now-pending[obj]<5 then iterate
    o=objs[obj]; src=""; held=.directory~new
    do n over o["nodes"]~allIndexes
      if grid~storageLive(n) then do; held[o["nodes"][n]]=1; if src=="" then src=n~left(n~pos("#")-1); end
    end
    if src=="" then do; stuck+=1; iterate; end        /* no copy up anywhere: offline, not lost; wait */
    dst=""
    do n over grid~storageNodes
      if \grid~isAlive(n) | held~hasIndex(grid~site(n)) | \grid~lawful(o["label"], n) then iterate
      dst=n; leave
    end
    if dst=="" then do; stuck+=1; iterate; end
    m=.directory~new; m["type"]="GET"; m["obj"]=obj; m["digest"]=o["digest"]; m["label"]=o["label"]; m["part"]=""
    if grid~send(dst, src, m) then do; pending[obj]=now; started+=1; end
  end
  if started>0 then do
    if repairing=0 then do; done=0; grid~say("SF.AUTHORITY", "", "REPAIR started: objects below 2 sites are being copied to a lawful site that does not hold them"); end
    repairing=1
  end
  if (stuck>0)\=(waiting>0) then do        /* once on the way in, once on the way out */
    if stuck>0 then grid~say("SF.AUTHORITY", "", "REPAIR WAITING: objects below 2 sites and no lawful site without a copy is up (offline, not lost)")
    else grid~say("SF.AUTHORITY", "", "REPAIR no longer waiting: a lawful site is up")
  end
  waiting=stuck
  if repairing & started=0 & pending~items=0 & self~unsatisfied=0 then do
    grid~say("SF.AUTHORITY", "", "REPAIR complete:" done "copies made; every object is at 2 sites again")
    repairing=0
  end
::method repairer unguarded
  expose grid
  call gridEnrol "SF.repair"
  reply
  call gridEnter "SF.repair"
  signal on syntax name died
  do while grid~running
    grid~mark("storage-repair")
    self~pass
    call gridPause "SF.repair", 1
  end
  call gridLeave "SF.repair"
  return
died:
  call gridLeave "SF.repair"
  grid~threadDied("storage-repair", condition("O"))

/* one part of a durable job as an RTO2 replica.  State: n (calls whose intent is committed), done (calls known
   admitted), chain (SHA-256 chained over every call's op, name and data digest), fin (the job returned). */
::class DurablePart subclass AlchemyClusteredApp public
::method module_version class
  return "0.1-dev6"
::method module_lastChanged class
  return "2026-12-10"
::attribute n get
::attribute done get
::attribute chain get
::attribute fin get
::attribute cN get
::attribute cDone get
::attribute cChain get
::attribute cFin get
::method init
  expose n done chain fin cN cDone cChain cFin
  use strict arg partId, nodeId, role
  n=0; done=0; chain=""; fin=0; cN=0; cDone=0; cChain=""; cFin=0
  forward class (super) array (partId, nodeId, role, .nil)
::method cIdx            /* the summary and the client read the committed call count */
  expose cN
  return cN
::method finished
  expose cFin
  return cFin==1
::method proposeIntent
  expose done cN cDone cChain cFin
  use strict arg nn, ch
  d=.Directory~new; d["n"]=nn; d["chain"]=ch; d["done"]=done; d["fin"]=0
  d["cN"]=cN; d["cDone"]=cDone; d["cChain"]=cChain; d["cFin"]=cFin
  return d
::method proposeFinish
  expose n chain done cN cDone cChain cFin
  d=.Directory~new; d["n"]=n; d["chain"]=chain; d["done"]=done; d["fin"]=1
  d["cN"]=cN; d["cDone"]=cDone; d["cChain"]=cChain; d["cFin"]=cFin
  return d
::method commitMirrored
  expose n done chain fin
  use strict arg state, seq
  n=state["n"]; chain=state["chain"]; done=max(done, state["done"]); fin=state["fin"]
  return self~commitMirroredState("CALL-"seq, seq)
::method markDone       /* the live knows call k is admitted; the backup learns it with the next intent */
  expose done cDone
  use strict arg k
  done=max(done, k); cDone=max(cDone, k)
::method rtoExportState
  expose n done chain fin cN cDone cChain cFin
  d=.Directory~new; d["n"]=n; d["done"]=done; d["chain"]=chain; d["fin"]=fin
  d["cN"]=cN; d["cDone"]=cDone; d["cChain"]=cChain; d["cFin"]=cFin
  return d
::method rtoImportState
  expose n done chain fin cN cDone cChain cFin
  use strict arg d
  n=d["n"]; done=d["done"]; chain=d["chain"]; fin=d["fin"]
  cN=d["cN"]; cDone=d["cDone"]; cChain=d["cChain"]; cFin=d["cFin"]
::method rtoCommitLocalState
  expose n done chain fin cN cDone cChain cFin
  cN=n; cDone=done; cChain=chain; cFin=fin
::method rtoCommitReplayState
  expose n done chain fin cN cDone cChain cFin
  cN=n; cDone=done; cChain=chain; cFin=fin
::method rtoRollbackToCommitted
  expose n done chain fin cN cDone cChain cFin
  n=cN; done=cDone; chain=cChain; fin=cFin
::method rtoBind; return .true
::method rtoActivate; return .true

/* what a durable job is handed: the Storage Fabric by name.  The job calls create(name, data) in a plain loop; it has
   no checkpoint, retry, replication or failover code.  The job runs on its own thread; each call waits while the
   MI journals it through RTO2 and writes it to two sites. */
::class GridPlatform public
::method module_version class
  return "0.1-dev30"
::method module_lastChanged class
  return "2026-12-14"
::method init
  expose calls chain jN jDone jChain req result stopped finished failure posted
  use strict arg jN, jDone, jChain
  calls=0; chain=""; req=.nil; result=.nil; stopped=0; finished=0; failure=.nil; posted=0
::method create unguarded  /* the Storage Fabric verb a job uses (unguarded: invoke is the one guarded level, so its GUARD ON WHEN releases the lock) */
  use strict arg name, data
  return self~invoke("CREATE", name~string, data~string)
/* dev30: an effect at an outside service that must happen at most once (a payment, a message sent): ONCE.  It is
   journalled like a create (intent first), but it is not idempotent, so after a fault between its intent and its
   done it is never simply redone: the backup HOLDS it until its outcome is known (GridEmulator, the HELD rule).
   Returns the effect's key (part#call), which the outside service records. */
::method once unguarded
  use strict arg target, data
  return self~invoke("ONCE", target~string, data~string)
/* dev30: a µMI's run starts again from the top (the µMI died; UmiJob): every call made so far returns at once, the
   last of them checked against the chain.  Only between calls: invoke is synchronous, so none is in flight. */
::method rewind
  expose calls chain jN jDone jChain
  if calls>=jN then do; jN=calls; jDone=calls; jChain=chain; end
  calls=0; chain=""
::method invoke private
  expose calls chain jN jDone jChain req result stopped posted
  use strict arg op, name, data
  if stopped then raise syntax 93.900 array("GRID-STOPPED")
  digest=.CryptoHash~hashString(data, "SHA256")~lower
  n=calls+1; calls=n
  chain=.CryptoHash~hashString(chain"|"op"|"name"|"digest, "SHA256")~lower
  if n==jN & chain\==jChain then
    raise syntax 93.900 array("REPLAY DIVERGED at call" n": the job did not repeat its own calls (time, random or input not through the platform?)")
  if n<=jDone then return name                     /* admitted before the fault: nothing to do */
  d=.directory~new; d["n"]=n; d["op"]=op; d["name"]=name; d["data"]=data; d["digest"]=digest; d["chain"]=chain
  d["taken"]=0; d["redo"]=(n<=jN)
  result=.nil; req=d; posted=1
  guard on when result\==.nil | stopped
  req=.nil
  if stopped then raise syntax 93.900 array("GRID-STOPPED")
  return result
::method settle             /* dev13, virtual time: wait until the job has posted its next call, ended or failed */
  expose posted finished failure stopped
  guard on when stopped | finished | failure\==.nil | posted
::method take               /* the MI takes the waiting call, once */
  expose req posted
  if req==.nil then return .nil
  if req["taken"] then return .nil
  req["taken"]=1; posted=0
  return req
::method complete
  expose req result
  use strict arg n, value
  if req\==.nil then if req["n"]==n then result=value
::method stop
  expose stopped
  stopped=1
::method calls
  expose calls
  return calls
::method replayFrom
  expose jN jDone
  return jDone jN
::method finished
  expose finished
  return finished
::method failure
  expose failure
  return failure
::method setFinished private
  expose finished calls jN failure
  if calls<jN then failure="REPLAY DIVERGED: the job returned after" calls "calls; the journal holds" jN
  else finished=1
::method setFailure private
  expose failure
  use strict arg c
  failure=c
::method stopped
  expose stopped
  return stopped
::method run unguarded
  use strict arg job
  reply
  signal on syntax name failed
  job~run(self)
  self~setFinished
  return
failed:
  c=condition("O")
  if self~stopped then return
  self~setFailure(c)
  return

/* the uninterrupted reference run for the acceptance test: the same job, no grid, every create recorded */
::class GridRecorder public
::method module_version class
  return "0.1-dev30"
::method module_lastChanged class
  return "2026-12-14"
::method init
  expose names
  names=.directory~new
::method create
  expose names
  use strict arg name, data
  names[name~string]=.CryptoHash~hashString(data~string, "SHA256")~lower
  return name
::method once            /* dev30: the reference run counts its ONCE effects; it sends nothing */
  expose onces
  use strict arg target, data
  if \var("ONCES") then onces=0
  onces+=1
  return target"#"onces
::method onces
  expose onces
  if \var("ONCES") then return 0
  return onces
::method names
  expose names
  return names

/* a durable job: its own classes (not .Object, whose run method every object has) define run.  dev6. */
::routine gridDurableClass public
  use strict arg cls
  todo=.array~of(cls)
  do while todo~items>0
    c=todo[1]; todo~delete(1)
    if c==.object then iterate
    if c~methods(.nil)~allIndexes~hasItem("RUN") then return .true
    do sc over c~superClasses; todo~append(sc); end
  end
  return .false

::routine gridMkdirs public
  use strict arg path
  p=""
  do part over path~makeArray("/"); if part=="" then iterate; p=p"/"part; if \SysIsFileDirectory(p) then call SysMkDir p; end

::requires "AlchemyClusteredApp.cls"
::requires "crypto.cls"
::requires "StorageFabric.cls"
::requires "GridClock.cls"
