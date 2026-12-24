/* UmiJob.cls -- a step job run in the MI's µMI (rexxos_grid_emulator v0.1-dev25).
   Architecture: Tom Dyer, 13 Dec 2026: the main MI gets "a bit of ooRexx which will allow them to run the code on a umi
   which sits entirely slotless, running the work.  It's during processing of work that things break and get hacked with
   overflows etc, so this isolates them in a box which has no doors and only a peep hole".
   Coding: Claude (Opus 5.5), grid chat.  The µMI and its mailbox ABI are ChatGPT's (lane rexxos-micro-mi).

   The parent MI never parses or runs the job's source.  This object stands where the job object stood, with the
   same four messages a ClusterPart sends (steps, zero, add, compute), and each one is a RUN in the µMI: the job's
   source plus a small adapter routine (umi_job) is LOADed once per µMI generation; the adapter makes the job object
   from the part's data and answers the one message.  The µMI keeps nothing between RUNs that the parent relies on.

   A step's compute is pure: it changes nothing outside the µMI.  So a µMI that CRASHED, ran past its DEADLINE, TRAPped
   or gave a reply the parent REFUSED is restarted by UmiHost and the same message is run again on the new generation,
   up to three attempts.  A Rexx error in the job is the job's own and is not retried: it is raised in the MI with the
   job's code, and the MI reports a JOB ERROR as it always has.  After three failed attempts the step is a JOB ERROR
   too; the MI, its other parts and its other jobs carry on.  Work with outside effects (durable and service jobs)
   does not run here in dev25: an outside effect after a crash is uncertain, and that needs the HELD rule first. */
::class UmiJob public
::method module_version class
  return "0.1-dev34"
::method module_lastChanged class
  return "2026-12-15"
::constant ATTEMPTS 3
::attribute host get
::method init
  expose host pkg className data rows part deadline mi pool
  use strict arg host, src, className, data, rows, part, deadline=30000, mi=.nil
  pool=.nil
  if host~isA(.UmiPool) then do; pool=host; host=pool~host(1); end   /* dev27: a pool; its first µMI for one-off messages */
  if \umiToken(part) then raise syntax 93.900 array("µMI job: part" part "is not a name the envelope can carry")
  src=umiDirectivesOnly(src, className)    /* dev27: a job's main program never runs in a µMI */
  pkg=src || .UmiJob~adapter
::method adapter class        /* dev30: the adapter is a resource (UmiAdapter, below), appended to the job's source */
  return .resources~umiadapter~makeString("L", "0a"x) || "0a"x
::method kind                 /* dev30: DURABLE (a run(sf) job) or STEPS, asked of the µMI: this MI never parses the source */
  return self~ask("kind", "", "", 0)
/* dev30 (architecture Tom Dyer: the µMI has no doors; the MI is resilient, the µMI need not be).  A durable job's
   run(sf) runs in the µMI.  Each Storage Fabric call it makes is a service request to this MI, which does it through
   the platform exactly as for a job in the MI: intent journalled to the backup, then the effect, then done.  So the µMI
   never does an outside effect itself, and a µMI that dies leaves no effect uncertain: the run starts again in a new
   generation, and every call already done returns at once from the platform's journal (rewind), the last of them
   checked against the chain.  What may be uncertain is an effect the MI itself was doing when the MI died: that is
   the HELD rule's, at the backup (GridEmulator, ONCE effects). */
::method run
  expose host pkg className data rows part deadline sf
  use strict arg sf
  args=className || "0a"x || rows || "0a"x || data
  do attempt=1 to self~ATTEMPTS
    if attempt>1 then sf~rewind
    sha=host~load(pkg)
    r=host~run(sha, "UMI_DURABLE", part, 1, attempt, args, deadline, "", self)
    if r~ok then return
    if r~status=="STOPPED" | sf~stopped then raise syntax 93.900 array("GRID-STOPPED")   /* the MI is stopping */
    if r~status=="REXX_ERROR" then do
      code=r~code; parse var code n "." mm
      if \datatype(n, "W") | \datatype(mm, "W") then code=93.900
      raise syntax (code) array("µMI" part "run:" r~msg)
    end
    self~note(part "run attempt" attempt":" r~status r~msg"; µMI generation now" host~gen"; calls done so far return at once")
  end
  raise syntax 93.900 array("µMI gave up on" part "run after" self~ATTEMPTS "attempts, last" r~status r~msg)
::method umiOps               /* what this job's µMI may ask of its MI */
  return "SF.CREATE SF.ONCE"
::method umiService
  expose sf
  use strict arg op, data
  parse var data name "0a"x rest
  if name=="" | name~length>256 then raise syntax 93.900 array("a Storage Fabric name of 1 to 256 bytes")
  if op=="SF.CREATE" then return sf~create(name, rest)
  if op=="SF.ONCE" then return sf~once(name, rest)
  raise syntax 93.900 array("not offered:" op)
::method steps
  return self~ask("steps", "", "", 0)
::method zero
  return self~ask("zero", "", "", 0)
::method add
  use strict arg a, b
  return self~ask("add", a, b, 0)
::method compute
  use strict arg k
  return self~ask("compute", k, "", k)
::method report                 /* dev32: the job's own report, asked of the µMI (a job needing an injected library) */
  use strict arg v
  return self~ask("report", v, "", 0)
::method stopPool               /* dev32 */
  expose pool host
  if pool\==.nil then pool~stop; else host~stop
::method ask private
  expose host pkg className data rows part deadline mi
  use strict arg op, a, b, step
  a=a~string; b=b~string
  if a~pos("0a"x)>0 | b~pos("0a"x)>0 then raise syntax 93.900 array("µMI job: a value with a line feed in it cannot be carried")
  args=className || "0a"x || rows || "0a"x || op || "0a"x || a || "0a"x || b || "0a"x || data
  do attempt=1 to self~ATTEMPTS
    sha=host~load(pkg)                     /* once per generation: a new generation holds nothing */
    r=host~run(sha, "umi_job", part, step, attempt, args, deadline, "")
    if r~ok then return r~output
    if r~status=="STOPPED" then raise syntax 93.900 array("µMI" part op": its µMI was stopped by the MI")   /* dev30 */
    if r~status=="REXX_ERROR" then do     /* the job's own error: raised here with its code, not retried */
      code=r~code; parse var code n "." m
      if \datatype(n, "W") | (m\=="" & \datatype(m, "W")=0) then code=93.900   /* dev34: a major code alone (native guest) stands */
      raise syntax (code) array("µMI" part op"("a"):" r~msg)
    end
    self~note(part op"("a") attempt" attempt":" r~status r~msg"; µMI generation now" host~gen)
  end
  raise syntax 93.900 array("µMI gave up on" part op"("a") after" self~ATTEMPTS "attempts, last" r~status r~msg)
/* dev27: a wave of compute(k) at once, one to each µMI of the pool.  The results in the order of ks; or, when a µMI
   side failure (CRASHED, DEADLINE, TRAP, REFUSED) left a step without one, a string saying why: the caller
   (ClusterPart) rolls its state back to the committed state first and decides what next.  One attempt per step here:
   the retry belongs to the RTO, after the rollback.  A Rexx error in the job is raised with the job's own code. */
::method computeWave
  expose pkg className data rows part deadline mi pool
  use strict arg ks
  if pool==.nil then raise syntax 93.900 array("µMI wave: this job has no µMI pool")
  w=.UmiJobs~new(.nil, part~changestr(".", "-")".w"ks[1], mi, deadline, 1)
  w~uMI(pool)
  do k over ks; ignore=w~addEntry(pkg, "UMI_JOB", className || "0a"x || rows || "0a"x || "compute" || "0a"x || k || "0a"x || "0a"x || data); end
  w~start
  do until w~completed; ignore=w~wait(5); end
  why=""
  do i=1 to ks~items
    if w~status(i)=="OK" then iterate
    m=w~message(i)
    if m~word(1)=="REXX_ERROR" then do
      parse var m . code rest; parse var code n "." mm
      if \datatype(n, "W") | \datatype(mm, "W") then code=93.900
      raise syntax (code) array("µMI" part "compute("ks[i]"):" rest)
    end
    why=why "step" ks[i]":" m~word(1)
  end
  if why\=="" then return why~strip
  return w~results
::method say                    /* dev27: a line in the MI's log (ClusterPart's waves) */
  use strict arg text
  self~note(text)
::method note private
  expose mi
  use strict arg text
  if mi==.nil then .error~lineout("UMI" text)
  else mi~log("UMI" text)
::requires "UmiHost.cls"

::resource UmiAdapter
::routine umi_job public
  use strict arg args, job, step
  parse var args cn '0a'x rows '0a'x op '0a'x a '0a'x b '0a'x data
  cls=.context~package~findClass(cn)
  if cls==.nil then raise syntax 93.900 array('class' cn 'is not in the job''s source')
  if op=='kind' then do
    todo=.array~of(cls)
    do while todo~items>0
      c=todo[1]; todo~delete(1)
      if c==.object then iterate
      if c~methods(.nil)~allIndexes~hasItem('RUN') then return 'DURABLE'
      do sc over c~superClasses; todo~append(sc); end
    end
    return 'STEPS'
  end
  j=cls~new(data, rows)
  select
    when op=='steps' then return j~steps
    when op=='zero' then return j~zero
    when op=='add' then return j~add(a, b)
    when op=='compute' then return j~compute(a)
    when op=='report' then return j~report(a)
    otherwise raise syntax 93.900 array('umi_job: unknown message' op)
  end
::routine umi_durable public
  use strict arg args, job, step
  parse var args cn '0a'x rows '0a'x data
  cls=.context~package~findClass(cn)
  if cls==.nil then raise syntax 93.900 array('class' cn 'is not in the job''s source')
  j=cls~new(data, rows)
  j~run(.UmiSfProxy~new)
  return 'FINISHED'
::class UmiSfProxy
::method create
  use strict arg name, data
  return self~ask('SF.CREATE', name, data)
::method once
  use strict arg target, data
  return self~ask('SF.ONCE', target, data)
::method ask private
  use strict arg op, name, data
  name=name~string
  if name~pos('0a'x)>0 then raise syntax 93.900 array('a Storage Fabric name has no line feed')
  return .umiservice~call(op, name || '0a'x || data~string)
::END
::requires "UmiJobs.cls"                    /* dev27: waves over a pool */
