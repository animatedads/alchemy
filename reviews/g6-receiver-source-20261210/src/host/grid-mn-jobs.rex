/* grid-mn-jobs.rex -- G5.3 job runner inside an MI.
 *
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 8 Dec 2026, on ChatGPT's candidate3.
 *
 * Pulls jobs from the owning MU over Level 2 XTP (JOB-POLL on the MU's Queue Fabric endpoint, the
 * channel and pairwise key the MI already registers with: no new keys).  Each job runs as its own
 * rexx process under BusyBox timeout, with an output cap.  The result goes back to the MU as a
 * Queue Fabric message (schema rexxos.grid.job.result/0.1); the transfer receipt is the job's receipt.
 *
 * init starts this program and reboots the MI if it ever exits, so it never exits: every fault is
 * logged and the loop goes on.
 */
fast=.RexxOSFastCryptoProbe~require("grid-mi-jobs")
parse arg gridId nodeId muId xtpPeer routeFile keyHex helperPath meshRouteId idle
if nodeId="" | muId="" | xtpPeer="" | routeFile="" | keyHex="" | helperPath="" | meshRouteId="" then do
  say "usage: grid-mn-jobs.rex GRID NODE MU XTP_PEER ROUTE_FILE KEY QF_XTP_HELPER ROUTE_ID [IDLE_SECONDS]"
  do forever; call SysSleep 3600; end
end
if idle="" then idle=10
signal on halt name halted          /* init stops the agents with SIGTERM before it reboots the MI: go at once */
sourceManager="GRID.MN."||nodeId~upper
remoteManager="GRID.MU."||muId~upper
channel="REG."||nodeId~upper
work="/tmp/grid-jobs"
call SysMkDir work
call SysSleep 20                    /* let the MI register first: the MU answers one request at a time */
runner=.GridMiJobRunner~new(sourceManager,remoteManager,channel,xtpPeer,routeFile,keyHex,helperPath,meshRouteId,work)
ran=0
say "GRID JOBS READY node="||nodeId||" mu="||muId||" idle="||idle||"s transport=queue.transport/2-over-xtp"
do forever
  /* G6: no F14 renewal; Queue Fabric v0.9-dev8 in MI mode keeps the manager bounded (ChatGPT, REQ-00009493) */
  if runner~once then ran+=1
  else call SysSleep idle
end
halted:
  say "GRID JOBS STOPPED (HALT)"
  exit 0

::class GridMiJobRunner
::method init
  expose src mu channel tr fab alias opts work node mgr
  use strict arg src,mu,channel,xtpPeer,routeFile,keyHex,helperPath,routeId,work
  node=src~substr(9)
  tr=.GridXtpTransport~client   /* G6: in-process XTP sessions (helperPath is no longer used) */
  ignore=tr~registerEndpoint(mu,xtpPeer,routeFile,"grid-node","k1",keyHex,3000,6,routeId+0,0,"none")
  /* G6 Q2: MI mode as ChatGPT specified for a dedicated sender (Queue Fabric v0.9-dev8, REQ-00009493); the root is
     recovered after a restart, never deleted */
  mgr=.ObjectQueueManager~new("/var/grid/jobs-qf",.QueueGraphPayloadCodec~new,"admin",.nil,.nil,"STRICT",.nil,.QueueMiRetentionPolicy~new("STANDALONE",64,32768,0,128))
  q="XMIT.JOBS"
  if mgr~queue(q)==.nil then do
    r=mgr~createQueue(q,"TEMPORARY","GRID",8,"admin")
    if \r~ok then say "GRID JOBS xmit queue failed" r~code r~detail
  end
  fab=.QueueChannelFabric~new(src,mgr,tr,"admin")
  r=fab~defineSenderChannel("JOBS.TO.MU",q,mu,channel,"admin","grid-node",1,"TEMPORARY","admin")
  if \r~ok & r~code<>"CHANNEL_EXISTS" then say "GRID JOBS sender channel failed" r~code r~detail
  ignore=fab~startSenderChannel("JOBS.TO.MU","admin")
  alias="MU.JOBRESULT"
  /* the MU's peer row names one destination queue per MI (GRID.REG.<node>); results go there too and the
     MU handler tells them apart by payload schema */
  r=fab~defineRemoteQueue(alias,"GRID.REG."||node~upper,mu,q,"JOBS.TO.MU","GRID","TEMPORARY","admin","admin")
  if \r~ok & r~code<>"REMOTE_QUEUE_EXISTS" then say "GRID JOBS remote queue failed" r~code r~detail
  ignore=fab~grantRemotePut(alias,"grid-node","admin")
  opts=.table~new; opts["persistent"]=.true; opts["securityDomain"]="GRID"

/* One poll; runs and returns a job if there was one.  Returns .true when a job ran. */
::method once
  expose src mu channel tr
  signal on syntax name faulted
  r=tr~call(src,mu,channel,"grid-node","JOB-POLL",.array~new)
  if \r~ok then do
    say "GRID JOBS POLL FAIL code="||r~code||" detail="||r~detail
    return .false
  end
  row=r~value
  if row[1]<>"JOB" | row~items<3 then do; say "GRID JOBS POLL FAIL code=JOB_REPLY_INVALID"; return .false; end
  if row[3]<>"1" then do
    if row~items>=4 then if row[4]<>"NONE" then say "GRID JOBS POLL" row[4]
    return .false
  end
  /* JOB|proto|1|token|lease|attempt|id|entry|timeout|maxout|submitted|nfiles|name|data... */
  job=.Directory~new
  job["token"]=row[4]; job["lease"]=row[5]; job["attempt"]=row[6]; job["id"]=row[7]; job["entry"]=row[8]
  job["timeout"]=row[9]; job["max_output"]=row[10]; job["submitted_at"]=row[11]
  files=.Directory~new
  do i=13 to row~items-1 by 2; files[row[i]]=row[i+1]; end
  say "GRID JOB LEASED id="||job["id"]||" attempt="||job["attempt"]||" files="||files~items||" timeout="||job["timeout"]||"s"
  result=self~run(job,files)
  self~report(job,result)
  return .true
faulted:
  c=condition("O")
  say "GRID JOBS FAULT" c["CODE"] c["MESSAGE"]
  if c["CODE"]~left(2)=="4." then exit 0      /* HALT (SIGTERM from init) arrives as error 4 inside a method */
  return .false

::method run
  expose work
  use strict arg job,files
  res=.Directory~new; res["rc"]=-1; res["timed_out"]="0"; res["truncated"]="0"; res["output"]=""
  res["started_at"]=.GridJobStore~stamp
  if \.GridJobStore~validId(job["id"]) | \.GridJobStore~validFileName(job["entry"]) then do
    res["rc"]=-2; res["output"]="JOB_REFUSED: invalid id or entry"; res["ended_at"]=.GridJobStore~stamp; return res
  end
  dir=work||"/"||job["id"]
  .GridXtpTransport~removeTree(dir)   /* G6: was busybox rm -rf through a shell */
  call SysMkDir dir
  do n over files~allIndexes
    if \.GridJobStore~validFileName(n) then do
      res["rc"]=-2; res["output"]="JOB_REFUSED: file name" n; res["ended_at"]=.GridJobStore~stamp; return res
    end
    s=.stream~new(dir||"/"||n); s~open("write replace"); s~charout(files[n]); s~close
  end
  limit=job["timeout"]
  if \datatype(limit,"W") | limit<1 then limit=.GridJobStore~DEFAULT_TIMEOUT
  cap=job["max_output"]
  if \datatype(cap,"W") | cap<1 | cap>.GridJobStore~MAX_OUTPUT_BYTES then cap=.GridJobStore~MAX_OUTPUT_BYTES
  /* the MI kernel runs no #! scripts: the job is run by rexx itself; BusyBox timeout kills it with KILL */
  /* G5.4: a job finds the grid services (GridJobApi.cls in /boot) and NewShell (/opt/newshell) on its path */
  /* G6 (Claude (Opus 5.5)): ADDRESS PATH runs busybox timeout directly (execve, no /bin/sh); the job's
     environment and folder are set in this process for the run and put back after it.  stdout goes to .out,
     stderr to .err (they were one stream through the shell's 2>&1); the result is .out then .err. */
  saved=.Directory~new
  do v over .array~of("REXX_PATH","LD_LIBRARY_PATH","GRID_JOB_ID"); saved[v]=value(v,,"ENVIRONMENT"); end
  call value "REXX_PATH","/boot:/opt/newshell/src:"||saved["REXX_PATH"],"ENVIRONMENT"
  call value "LD_LIBRARY_PATH","/opt/newshell/lib:"||saved["LD_LIBRARY_PATH"],"ENVIRONMENT"
  call value "GRID_JOB_ID",job["id"],"ENVIRONMENT"
  here=directory(); call directory dir
  address path "/bin/busybox timeout -s KILL" limit "/usr/local/bin/rexx" job["entry"] with input using (.array~new) output stream (dir||"/.out") error stream (dir||"/.err")
  rc=RC
  call directory here
  do v over saved~allIndexes; call value v,saved[v],"ENVIRONMENT"; end
  res["rc"]=rc
  /* BusyBox timeout kills with KILL: ooRexx gives RC -9 for a command killed by signal 9 (rehearsal), a shell 137 */
  if rc=-9 | rc=137 | rc=124 then res["timed_out"]="1"
  out=""; size=0
  do f over .array~of(dir||"/.out", dir||"/.err")
    s=.stream~new(f)
    if s~open("read")=="READY:" then do
      n=s~chars; size+=n
      if out~length<cap then out||=s~charin(1,min(n,cap-out~length))
      s~close
    end
  end
  if size>cap then res["truncated"]="1"
  res["output"]=out
  res["ended_at"]=.GridJobStore~stamp
  .GridXtpTransport~removeTree(dir)   /* G6: was busybox rm -rf through a shell */
  return res

::method report
  /* At least once: a result that cannot be sent is dropped after three tries, and the MU's lease runs out
     and the job runs again.  A failed delivery leaves the message on the transmission queue and can stop the
     channel, so the queue is drained and the channel restarted before the next result. */
  expose fab alias opts mu mgr
  use strict arg job,res
  p=.Directory~new
  p["schema"]=.GridJobStore~SCHEMA_RESULT
  p["job_id"]=job["id"]; p["lease_token"]=job["token"]; p["attempt"]=job["attempt"]
  p["rc"]=res["rc"]; p["timed_out"]=res["timed_out"]; p["truncated"]=res["truncated"]
  p["started_at"]=res["started_at"]; p["ended_at"]=res["ended_at"]; p["output"]=res["output"]
  self~drain
  r=fab~put(alias,p,opts,"grid-node")
  if \r~ok then do; say "GRID JOB RESULT enqueue FAIL id="||job["id"] r~code r~detail; return; end
  do try=1 to 3
    ignore=fab~startSenderChannel("JOBS.TO.MU","admin")
    r=fab~pump("JOBS.TO.MU",1,"admin")
    if r~ok then do
      say "GRID JOB RESULT-ACK id="||job["id"]||" rc="||res["rc"]||" timed_out="||res["timed_out"]||" truncated="||res["truncated"]||" bytes="||res["output"]~length
      return
    end
    say "GRID JOB RESULT transport FAIL id="||job["id"] "try="||try r~code r~detail~left(120)
    if r~detail~pos("XTP_FRAME_TOO_LARGE")>0 then leave
    call SysSleep 2*try
  end
  self~drain
  say "GRID JOB RESULT DROPPED id="||job["id"]||" (the MU's lease will run out and the job will run again)"

::method drain
  expose mgr
  do 16
    g=mgr~get("XMIT.JOBS","admin")
    if \g~ok then leave
  end

::requires "RexxOSFastCryptoProbe.cls"
::requires "ObjectQueueXTPTransport.cls"
::requires "GridXtpTransport.cls"
::requires "GridJobStore.cls"
