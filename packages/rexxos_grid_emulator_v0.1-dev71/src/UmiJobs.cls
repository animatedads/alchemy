/* UmiJobs.cls -- work farmed out to a pool of an MI's µMIs (rexxos_grid_emulator v0.1-dev27).
   Architecture: Tom Dyer, 13 Dec 2026:
       jobs = umijobs~new
       jobs~uMI(umi~mu("aa")~mi("123"))
       do while myfile~chunks > 0; jobs~add(processdatafromfile, myfile); end
       jobs~start      -- "uMI begin getting jobs in background, with results going back and forward, auto complete,
                       --  auto retry etc. with the uMI being assigned out of a pool"
       do until jobs~completed = .true; jobs~wait; end
       say jobs~results
   and: "process data from file would effectively be an rto".
   Coding: Claude (Opus 5.5), grid chat.  The µMI and its mailbox ABI are ChatGPT's (lane rexxos-micro-mi).

   UmiPool     an MI's µMIs: N UmiHosts, each its own process with no network, started when first needed.
   UmiJobs     items added in order, run on whichever µMI of the pool is free, each in the µMI only; results kept in
               the order the items were added.  A pure item is run again on a new generation after CRASHED, DEADLINE,
               TRAP or a refused reply (UmiHost has restarted that µMI), up to three attempts, on any µMI of the pool;
               a Rexx error in the item is the item's own and is not retried.  Each step of the run is a line in the
               MI's log.
   UmiChunks   a file's contents handed out a chunk at a time (whole lines, at most chunkBytes each).
   UmiGrid     umi~mu(name)~mi(name): an MI's pool.  A µMI belongs to its own MI and has no network, so only this
               MI's pool is given; another MI's work goes to that MI as a job (see emu.umifarm).
   The durable form, where every item's result is committed through RTO2 to a backup MI before it counts and a backup
   carries on from the last committed wave, is a grid job: JOB ... umi umiwidth=N (ClusterPart, dev27). */
::class UmiPool public
::method module_version class
  return "0.1-dev55"
::method module_lastChanged class
  return "2026-12-18"
::attribute size get
::attribute name get
::method init
  expose name size hosts dir logger personality
  use strict arg name, size, dir, logger=.nil, personality=""        /* dev36: rexx or java (bank); "" the process default */
  if \datatype(size, "W") | size<1 | size>64 then raise syntax 93.900 array("µMI pool: size" size "is not 1 to 64")
  hosts=.array~new(size); call SysMkDir dir
  /* dev55: "json:A,B,..." a pool of JSON workers of several kinds (an ooRexx, a cREXX, a NetRexx worker ...), host i
     the ((i-1)//n+1)-th: each step can name the kind that runs it, and a retry goes to another kind (UmiJobs) */
  self~kinds
::method kinds                 /* dev55: the JSON worker kinds of this pool, in host order ("" for every other pool) */
  expose personality kindList
  if var("KINDLIST") then return kindList
  kindList=.array~new
  if personality~left(5)=="json:" then do
    parse var personality . ":" ks
    do k over ks~makeArray(",")
      if k=="" | k~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_")>0 then raise syntax 93.900 array("µMI pool: worker kind" umiCut(k, 32) "is not a name")
      kindList~append(k)
    end
  end
  return kindList
::method kind                  /* dev55: the worker kind of host i ("" when the pool has no kinds) */
  use strict arg i
  ks=self~kinds
  if ks~items=0 then return ""
  return ks[(i-1)//ks~items+1]
::method host                  /* the i-th µMI, started when first asked for */
  expose name hosts dir logger provision personality
  use strict arg i
  if hosts[i]==.nil then do
    if personality=="json" then h=.UmiJsonHost~new(name".u"i, dir"/u"i, 16, logger, "json")         /* dev47: JSON mode */
    else if personality~left(5)=="json:" then h=.UmiJsonHost~new(name".u"i, dir"/u"i, 16, logger, "json:"self~kind(i))   /* dev55 */
    else if wordpos(value("GRID_UMI_GUEST",,"ENVIRONMENT"), "native bank")>0 | wordpos(personality, "java python rust ga crexx")>0 then h=.UmiNativeHost~new(name".u"i, dir"/u"i, 16, logger, personality)   /* dev34; dev35 bank; dev36 personality */
    else h=.UmiHost~new(name".u"i, dir"/u"i, 16, logger)
    if var("PROVISION") then h~provide(provision)          /* dev32 */
    ignore=h~start; hosts[i]=h
  end
  return hosts[i]
/* dev32: a provision named by a job (JOB ... umiprovide=FILE).  One image per MI (Tom Dyer): the first job's
   provision is the pool's; the same again is nothing; another is refused.  µMIs already running are restarted so the
   job's LOAD finds its libraries. */
::method provideText
  expose hosts provText
  use strict arg text
  if var("PROVTEXT") then do
    if provText==text then return self
    raise syntax 93.900 array("µMI pool" self~name": it already has another provision (one image per MI)")
  end
  provText=text
  self~provide(.UmiProvision~fromText(text))
  do h over hosts; if h\==.nil then ignore=h~restart("provision given by a job"); end
  return self
/* dev32: one provision for the pool's µMIs (Tom Dyer: one shared image per MI): injected libraries, file slots.  A
   µMI already running takes it at its next generation. */
::method provide
  expose hosts provision
  use strict arg provision
  do h over hosts; if h\==.nil then h~provide(provision); end
  return self
::method restarts
  expose hosts
  n=0; do h over hosts; if h\==.nil then n+=h~restarts; end
  return n
::method alive
  expose hosts
  n=0; do h over hosts; if h\==.nil then if h~alive then n+=1; end
  return n
::method stop
  expose hosts size
  do i=1 to size; if hosts[i]\==.nil then do; hosts[i]~stop; hosts[i]=.nil; end; end

::class UmiJobs public
::method module_version class
  return "0.1-dev55"
::method module_lastChanged class
  return "2026-12-18"
::attribute completed get
::attribute name get
::method init
  expose pool pkg items queue results status attempts msgs done failed completed started name logger deadline progress maxAttempts hist avoid
  use strict arg pkg=.nil, name="UMIJOBS", logger=.nil, deadline=30000, maxAttempts=3
  pool=.nil; items=.array~new; queue=.queue~new; results=.array~new; status=.array~new; attempts=.array~new
  hist=.array~new; avoid=.array~new
  msgs=.array~new; done=0; failed=0; completed=.false; started=.false; progress=0
  if \umiToken(name) then raise syntax 93.900 array("UmiJobs: name" name "is not a name the envelope can carry")
::method uMI                   /* the pool the items run on: an MI's UmiPool (umi~mu(...)~mi(...)) */
  expose pool
  use strict arg p
  if \p~isA(.UmiPool) then raise syntax 93.900 array("UmiJobs~uMI wants an MI's µMI pool (umi~mu(name)~mi(name))")
  pool=p
/* add(routine, source): routine is a Routine object (.routines~name) or its name, found in the package given to new;
   source is an object with nextChunk (a UmiChunks: one chunk is taken), or the data itself */
::method add
  expose pkg items started
  use strict arg routine, source, kind=""
  if started then raise syntax 93.900 array("UmiJobs: add after start")
  if routine~isA(.Routine) then do         /* Routine has no name: find it among its package's routines */
    p=routine~package; entry=""
    rs=p~routines; do k over rs~allIndexes; if rs[k]==routine then entry=k; end
  end
  else do
    if pkg==.nil then raise syntax 93.900 array("UmiJobs: give the routine as .routines~"routine", or the package to new (.UmiJobs~new(.context~package))")
    p=pkg; entry=routine~string~upper
    if p~findRoutine(entry)==.nil then raise syntax 93.900 array("UmiJobs: no routine" entry "in" p~name)
  end
  if routine~isA(.Routine) & entry=="" then raise syntax 93.900 array("UmiJobs: that routine is not one of its package's own")
  if source~hasMethod("NEXTCHUNK") then data=source~nextChunk; else data=source~string
  it=.directory~new; it["entry"]=entry; it["src"]=umiSource(p); it["data"]=data; it["kind"]=kind
  items~append(it)
  return items~items
::method addEntry                        /* dev27: an item by its source, entry routine and data (UmiJob's waves) */
  expose items started
  use strict arg src, entry, data, kind=""     /* dev55: kind names the worker that must run it ("" any) */
  if started then raise syntax 93.900 array("UmiJobs: add after start")
  it=.directory~new; it["entry"]=entry; it["src"]=src; it["data"]=data; it["kind"]=kind
  items~append(it)
  return items~items
::method statusCode                      /* REXX_ERROR, DEADLINE, ... of a failed item */
  expose msgs
  use strict arg i
  return msgs[i]~word(1)
::method start
  expose pool items queue results status attempts done failed completed started name workers byKind hist avoid
  if pool==.nil then raise syntax 93.900 array("UmiJobs: no µMI pool (jobs~uMI(...))")
  if started then return
  started=.true
  do i=1 to items~items; queue~queue(i); status[i]="PENDING"; attempts[i]=0; hist[i]=""; avoid[i]=""; end
  if items~items=0 then do; completed=.true; return; end
  self~note(items~items "item(s) on a pool of" pool~size "µMI(s)")
  /* dev55: a step that names a kind no µMI of the pool has fails now, said once */
  ks=pool~kinds; have=" "; do k over ks; have=have k" "; end
  do i=1 to items~items
    k=items[i]["kind"]
    if k=="" then iterate
    if have~pos(" "k" ")=0 then raise syntax 93.900 array("UmiJobs: item" i "names worker" k "and the pool has" have~strip)
  end
  workers=min(pool~size, items~items)
  if ks~items>0 then do                         /* every kind present, whatever the item count */
    workers=pool~size; byKind=.directory~new
    do w=1 to workers; k=pool~kind(w); if byKind~hasIndex(k) then byKind[k]+=1; else byKind[k]=1; end
  end
  do w=1 to workers; self~worker(w); end
::method worker unguarded private       /* one per µMI: takes the next item, runs it, says how it went */
  expose pool items name deadline
  use strict arg w
  reply
  signal on syntax name noHost
  h=pool~host(w)
  signal off syntax
  k=pool~kind(w)
  do forever
    i=self~take(k)
    if i==0 then leave
    if i<0 then do; call SysSleep 0.02; iterate; end      /* dev55: only items for other kinds queued: wait */
    a=self~attempt(i)
    r=self~runOne(h, i, a)
    self~outcome(i, a, w, r, k)
  end
  self~workerGone(w, "")
  return
noHost:
  self~workerGone(w, "did not start:" condition("O")["MESSAGE"]~string~left(100))
  return
::method workerGone private              /* guarded: the last worker gone with items left fails them, so wait ends */
  expose workers items status msgs failed completed done queue byKind pool progress
  use strict arg w, why
  workers-=1
  if why\=="" then self~note("µMI" w why)
  /* dev55: the last worker of a kind gone: the items that name that kind can no longer run */
  if var("BYKIND") then if why\=="" then do
    k=pool~kind(w); byKind[k]-=1
    if byKind[k]=0 & \completed then do
      do i=1 to items~items
        if items[i]["kind"]==k & status[i]\=="OK" & status[i]\=="FAILED" then do
          status[i]="FAILED"; msgs[i]="no worker" k "left to run it"; failed+=1; progress+=1
        end
      end
      if done+failed=items~items then do; completed=.true; self~note("completed:" done "done," failed "failed"); end
    end
  end
  if workers>0 | completed then return
  do i=1 to items~items
    if status[i]\=="OK" & status[i]\=="FAILED" then do; status[i]="FAILED"; msgs[i]="no µMI left to run it"; failed+=1; end
  end
  queue~empty; completed=.true
  self~note("completed with no µMI left:" done "done," failed "failed")
::method runOne unguarded private        /* one attempt of one item on one µMI; a parent-side error is that attempt's TRAP */
  expose items name deadline
  use strict arg h, i, a
  it=items[i]
  signal on syntax name broken
  sha=h~load(it["src"])
  return h~run(sha, it["entry"], name".i"i, i, a, it["data"], deadline, "")
broken:
  co=condition("O")
  return .UmiResult~new("TRAP", "", "parent:" co["CODE"] co["MESSAGE"]~string~left(120), "", h~gen, 0)
::method take private                    /* guarded: the next item to run, or 0 */
  /* dev55: for a worker of kind k (""= a pool without kinds, which takes anything): the first queued item that names
     k or no kind and that k did not just fail, unless no other kind of the pool still has a worker.  0 once the
     items are all done or failed; -1 when this worker should wait (a running item may come back for a retry). */
  expose queue items avoid completed pool status byKind
  use strict arg k=""
  if k=="" then do
    if queue~items=0 then return 0
    return queue~pull
  end
  if completed then return 0
  if queue~items=0 then return -1          /* a running item may come back for a retry: workers stay until completed */
  ks=pool~kinds
  do n=1 to queue~items
    i=queue~pull
    ok=0
    if items[i]["kind"]==k then ok=1
    else if items[i]["kind"]=="" then do
      if avoid[i]\==k then ok=1
      else do                                             /* another kind could take it: leave it for that one */
        other=0; do x over ks; if x\==k then if byKind[x]>0 then other=1; end
        if \other then ok=1
      end
    end
    if ok then do; status[i]="RUNNING"; return i; end
    queue~queue(i)
  end
  return -1
::method attempt private
  expose attempts status
  use strict arg i
  attempts[i]+=1; status[i]="RUNNING"
  return attempts[i]
::method outcome private                 /* guarded: record a result, queue a retry, or fail the item */
  expose items results status msgs done failed completed queue progress maxAttempts hist avoid
  use strict arg i, a, w, r, k=""
  progress+=1
  /* dev55: what each attempt did, where and on which worker: "attempt A uMI W KIND STATUS inv N" */
  kd=k; if kd=="" then kd="-"
  hist[i]=(hist[i] "|attempt" a "uMI" w kd r~status "inv" r~inv)~strip
  if \r~ok & k\=="" then avoid[i]=k                  /* a retry goes to another kind of worker when there is one */
  if r~ok then do
    results[i]=r~output; status[i]="OK"; done+=1
    on=""; if k\=="" then on=" worker" k","
    self~note("item" i "done on µMI" w "(generation" r~gen","on "attempt" a", digest" r~digest~left(12)")")
  end
  else if r~status=="REXX_ERROR" then do
    status[i]="FAILED"; msgs[i]="REXX_ERROR" r~code r~msg; failed+=1
    self~note("item" i "FAILED on µMI" w": Rexx error" r~code umiShort(r~msg, 80) "(not retried: it is the item's own)")
  end
  else if a<maxAttempts then do
    queue~queue(i); status[i]="RETRY"
    on=""; if k\=="" then on=" (worker" k")"
    self~note("item" i "on µMI" w || on":" r~status umiShort(r~msg, 60)" in generation" r~gen"; queued again (attempt" a+1")")
  end
  else do
    status[i]="FAILED"; msgs[i]=r~status r~msg; failed+=1
    self~note("item" i "FAILED after" a "attempts, last" r~status umiShort(r~msg, 60))
  end
  if done+failed=items~items then do
    completed=.true
    self~note("completed:" done "done," failed "failed, µMI restarts" self~poolRestarts)
  end
::method poolRestarts private
  expose pool
  return pool~restarts
::method wait unguarded                  /* until something happens or it is all done (at most seconds) */
  expose progress completed
  use strict arg seconds=5
  seen=progress; t0=time("E")
  do while \completed & progress==seen & time("E")-t0<seconds; call SysSleep 0.02; end
  return completed
::method results                         /* in the order the items were added; a failed item's place is .nil */
  expose results items
  out=.UmiResults~new
  do i=1 to items~items; out~append(results[i]); end
  return out
::method status
  expose status
  use strict arg i
  return status[i]
::method history                         /* dev55: "attempt A uMI W KIND STATUS inv N |attempt ..." for item i */
  expose hist
  use strict arg i
  return hist[i]
::method failures
  expose failed
  return failed
::method message
  expose msgs
  use strict arg i
  return msgs[i]
::method note unguarded private
  expose name logger
  use strict arg text
  if logger==.nil then .error~lineout(time("L") "UMIJOBS" name":" text)
  else if logger~hasMethod("LOG") then logger~log("UMIJOBS" name":" text)
  else logger~say(name, "", "UMIJOBS" name":" text)

::class UmiResults subclass Array public  /* say jobs~results: one result a line */
::method string
  out=.mutablebuffer~new
  do i=1 to self~items
    if i>1 then out~append("0a"x)
    v=self[i]; if v==.nil then out~append("(failed)"); else out~append(v)
  end
  return out~string

::class UmiChunks public
::attribute chunks get                   /* how many chunks are left */
::method init
  expose parts chunks at
  use strict arg data, chunkBytes=65536
  parts=.array~new; cur=.mutablebuffer~new
  do l over data~makeArray("0a"x)
    if cur~length>0 & cur~length+l~length+1>chunkBytes then do; parts~append(cur~string); cur=.mutablebuffer~new; end
    cur~append(l"0a"x)
  end
  if cur~length>0 then parts~append(cur~string)
  chunks=parts~items; at=0
::method nextChunk
  expose parts chunks at
  if chunks=0 then raise syntax 93.900 array("UmiChunks: no chunk left")
  at+=1; chunks-=1
  return parts[at]

::class UmiGrid public                   /* umi~mu(name)~mi(name): this MI's pool */
::method init
  expose mu mi pool
  use strict arg mu, mi, pool
::method mu
  expose mu mi pool
  use strict arg m
  return .UmiGridMu~new(m, mu, mi, pool)
::class UmiGridMu
::method init
  expose asked mu mi pool
  use strict arg asked, mu, mi, pool
::method mi
  expose asked mu mi pool
  use strict arg m
  if asked\==mu | m\==mi then raise syntax 93.900 array("µMI pool of" asked"/"m": a µMI belongs to its own MI ("mu"/"mi" here) and has no network; send that work to" asked"/"m "as a job")
  return pool

/* a package's directives as one string, for a µMI to LOAD.  Its main program (every line before the first directive)
   is left out, each line blanked so error line numbers still match: ooRexx runs a package's main program when the
   package is first used, and the caller's main program must never run in a µMI (the first unit_umijobs run shipped it,
   and each µMI ran the whole test again, nested, until the host ran out of memory). */
::routine umiSource public
  use strict arg p
  s=.mutablebuffer~new; do l over p~source; s~append(l"0a"x); end
  return umiDirectivesOnly(s~string, p~name)
::requires "UmiHost.cls"
::requires "UmiNativeHost.cls"                /* dev34: GRID_UMI_GUEST=native */
::requires "UmiJsonHost.cls"                  /* dev47: personality json, the JSON mode */
::routine umiShort                       /* at most n characters, never padded */
  use strict arg s, n
  s=s~string~strip
  return s~substr(1, min(n, s~length))
