/* UmiJsonHost.cls -- dev47: the grid task contract's JSON mode: a worker spoken to in JSON lines (GRID-PROTOCOL.md
   draft 1, ChatGPT, rexxos_crexx_umi v0.1-dev6), beside the native wire to the µMI guests.  One contract, two
   encodings (Tom Dyer, 17 Dec 2026).  The contract, the same in both:
     - one request is one invocation of a pure operation; the MI assigns job, step, attempt and inv;
     - the MI enforces the deadline; an answer for another inv, or one whose digest is wrong, is refused;
     - a lost item runs again under a new attempt and a new inv (UmiJobs); results are committed by whole waves.
   The worker is any program that reads request lines on stdin and writes one reply line per request on stdout:
   GRID_UMI_JSON_WORKER holds its shell command (ChatGPT's grid_stdio.py, Marc Remes's NetRexx worker, the reference
   ooRexx worker examples/json_worker.rex ...).  Each invocation is a fresh worker process given one line, as each
   µMI invocation is a fresh guest: no state survives between invocations, and a killed worker loses nothing else.
   Same interface as UmiNativeHost (load, run, start, restart, stop, logs), so UmiPool and UmiJobs run it unchanged:
     pool=.UmiPool~new("MIJ", 4, dir, .nil, "json")
   The request:  {"op":entry,"job":...,"step":n,"attempt":n,"inv":n,"args":[...],"args_sha256":...,"deadline_ms":n}
   in that order, canonical (UmiJson.cls), at most 8192 bytes with its LF.  run's args is the JSON array text of the
   arguments (build it with .UmiJsonArgs); integers and strings only.  The reply must have exactly
   inv status code msg result result_sha256:
     ok 0           -> OK; the result an integer (its decimal), a string (its bytes) or an array of those (joined by
                       one blank: CustomerFile's six sums come back as compute's own "n sx sy sxy sxx syy");
                       result_sha256 must be the SHA-256 of the result's canonical JSON
     error 1        -> REXX_ERROR, the job's own (not run again)
     rejected 2     -> REFUSED: the worker refused the request as malformed (inv null allowed)
     unknown_outcome 3 -> CRASHED: the outcome is not known; UmiJobs runs it again under a new attempt and inv
   Anything else, or a reply for another inv, is REFUSED as a broken protocol and the generation ends.
   Architecture: Tom Dyer.  Draft 1: ChatGPT.  This file: Claude (Opus 5.5), grid chat, 17 Dec 2026. */

::class UmiJsonHost public
::constant MAX_LINE 8192
::method module_version class
  return "0.1-dev68"
::method nextInv class                 /* inv: unique in this MI process, never reused, retries included */
  expose last
  if \var("LAST") then last=0
  last+=1
  return last
::attribute name get
::attribute gen get
::attribute restarts get
::attribute backend get
::attribute kind get                   /* dev55: the worker's name ("json:crexx" -> crexx); "" for plain json */
::method init
  expose name dir gen restarts loaded logger diag lastLogs stopped backend worker pid kind
  use strict arg name, dir, bulkMb=16, logger=.nil, personality="json"
  /* dev55: "json:NAME" names one of several workers, each its own command in GRID_UMI_JSON_WORKER_<NAME> (an
     ooRexx, a cREXX, a NetRexx worker ...); plain "json" is GRID_UMI_JSON_WORKER, as before */
  parse var personality p ":" kind
  if p\=="json" | (personality~pos(":")>0 & (kind=="" | kind~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_")>0 | kind~length>32)) then
    raise syntax 93.900 array("UmiJsonHost: personality" umiCut(personality, 48) "is not json or json:NAME")
  if kind=="" then do
    worker=value("GRID_UMI_JSON_WORKER",,"ENVIRONMENT")
    if worker=="" then raise syntax 93.900 array("UmiJsonHost: GRID_UMI_JSON_WORKER names no worker command")
  end
  else do
    worker=value("GRID_UMI_JSON_WORKER_"kind~upper,,"ENVIRONMENT")
    if worker=="" then raise syntax 93.900 array("UmiJsonHost: GRID_UMI_JSON_WORKER_"kind~upper "names no worker command for worker" kind)
  end
  gen=0; restarts=0; loaded=.directory~new; diag=.directory~new; lastLogs=.directory~new; stopped=.false; pid=0
  .UmiHost~nativeCrypto
  if \SysIsFileDirectory(dir) then call SysMkDir dir
  backend="JSON worker (grid task contract draft 1):" worker~left(min(120, worker~length))
  if kind\=="" then backend="JSON worker" kind "(grid task contract):" worker~left(min(120, worker~length))
::method say private
  expose logger name gen
  use strict arg text
  line=time("L") "UMI" name "gen" gen":" text
  if logger\==.nil then logger~say(line); else say line
::method provide
  use strict arg provision
  raise syntax 93.900 array("UmiJsonHost: a JSON worker takes no provision (its libraries and slots are its own)")
::method provision unguarded
  return .nil
::method start
  expose gen loaded lastLogs
  gen+=1; loaded=.directory~new; lastLogs=.directory~new
  self~say("JSON worker: a fresh" self~backend "process per invocation")
  return gen
::method alive unguarded
  expose stopped
  return \stopped
::method restart
  expose gen diag restarts lastLogs pid
  use strict arg reason
  k9=pid; if k9>1 then do; ignore=SysKill(-k9, 9); ignore=SysKill(k9, 9); end      /* dev68: read once; -0 is this process's own group */
  diag[gen]=reason
  self~say("JSON worker generation" gen "ended by the parent ("reason")")
  restarts+=1
  if self~stopped then return .false
  return self~start
::method diagnostics
  expose diag
  use strict arg g
  return diag[g]
::method stop unguarded
  expose stopped pid
  stopped=.true
  k9=pid; if k9>1 then do; ignore=SysKill(-k9, 9); ignore=SysKill(k9, 9); end      /* dev68: read once; -0 is this process's own group */
  pid=0
::method stopped unguarded
  expose stopped
  return stopped
::method load
  expose loaded
  use strict arg source
  if source~length=0 then raise syntax 93.900 array("µMI LOAD: a package is never empty")
  sha=umiSha(source)
  loaded[sha]=source         /* the worker holds its own operations; the package names them for the MI's records */
  return sha
::method logs unguarded
  expose lastLogs
  use strict arg g=(self~gen)
  d=.directory~new
  do n over .UmiLogRing~names
    r=.directory~new; r["total"]=0; r["lost"]=0; r["torn"]=""; r["text"]=""
    if n~left(3)=="Job" then do; t=lastLogs[n]; if t\==.nil then r["text"]=t; end
    else r["torn"]="a JSON worker has no" n "ring"
    d[n]=r
  end
  return d
::method collect
  use strict arg name
  raise syntax 93.900 array("µMI collect: a JSON worker has no output slots")

::method run
  expose loaded gen dir lastLogs worker pid
  use strict arg sha, entry, job, step, attempt, args, deadlineMs, keys="", handler=.nil
  numeric digits 24
  if handler\==.nil then return .UmiResult~new("REFUSED", "", "a JSON worker has no service exchange: a run(sf) job cannot run here", "", gen, 0)
  if keys\=="" then return .UmiResult~new("REFUSED", "", "a JSON worker takes no keys", "", gen, 0)
  if \loaded~hasIndex(sha) then return .UmiResult~new("REFUSED", "", "package not loaded in this generation", "", gen, 0)
  if \jsonOpName(entry) then return .UmiResult~new("REFUSED", "", "op" umiCut(entry, 64) "is not a dotted name of letters, digits and _", "", gen, 0)
  if job~length<1 | job~length>128 | job~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-")>0 then
    return .UmiResult~new("REFUSED", "", "job" umiCut(job, 64) "is not 1 to 128 of [A-Za-z0-9_.-]", "", gen, 0)
  do x over .array~of(step, attempt, deadlineMs)
    if \datatype(x, "W") then return .UmiResult~new("REFUSED", "", "step, attempt and deadline are whole numbers", "", gen, 0)
    if x<1 | x>=2**63 then return .UmiResult~new("REFUSED", "", "step, attempt and deadline are 1 to 2**63-1", "", gen, 0)
  end
  signal on syntax name badArgs
  an=jsonParse(args~string)
  signal off syntax
  if an["t"]\=="arr" then return .UmiResult~new("REFUSED", "", "args is not a JSON array (build it with .UmiJsonArgs)", "", gen, 0)
  do e over an["v"]
    if e["t"]\=="int" & e["t"]\=="str" then return .UmiResult~new("REFUSED", "", "an argument is not an integer or a string", "", gen, 0)
    if e["t"]=="int" then if e["v"]< -(2**63) | e["v"]>=2**63 then return .UmiResult~new("REFUSED", "", "an integer argument is outside signed 64 bits", "", gen, 0)
  end
  i=.UmiJsonHost~nextInv
  line=jsonRequest(entry, job, step, attempt, i, an, deadlineMs) || "0a"x
  if line~length>self~MAX_LINE then return .UmiResult~new("REFUSED", "", "the request line is" line~length "bytes, over the contract's" self~MAX_LINE, "", gen, 0)
  /* a fresh worker for this invocation: its own process group, killed at the deadline */
  wd=dir"/inv"i; call SysMkDir wd
  call charout wd"/req", line; call stream wd"/req", "c", "close"
  secs=format(deadlineMs/1000,, 3)
  t0=time("E")
  cmd="cd" umiQuote(wd) "&& exec setsid timeout -s KILL" secs "sh -c" umiQuote(worker) "< req > resp 2> err"
  address system "sh -c" umiQuote(cmd) "2>/dev/null"          /* the shell's own "Killed" is not news */
  wrc=rc
  out=fileText(wd"/resp"); err=fileText(wd"/err")
  lastLogs["JobOutput"]=out~left(min(4096, out~length)); lastLogs["JobErrors"]=err~left(min(4096, err~length))
  address system "rm -rf --" umiQuote(wd)
  el=time("E")-t0
  if wrc=137 | wrc=124 then do
    ignore=self~restart("deadline" deadlineMs "ms passed in invocation" i)
    return .UmiResult~new("DEADLINE", "", "no reply within" deadlineMs "ms: the worker was killed by the parent", "", gen, i)
  end
  if out=="" then do
    ignore=self~restart("the worker gave no reply (exit" wrc")")
    return .UmiResult~new("CRASHED", "", "the worker gave no reply (exit" wrc"):" lastLine(err), "", gen, i)
  end
  return self~judge(out, i, el)
badArgs:
  return .UmiResult~new("REFUSED", "", "args is not valid JSON:" condition("O")["ADDITIONAL"][1], "", gen, 0)

/* the reply, judged as hostile input */
::method judge private
  expose gen
  use strict arg out, i, el
  numeric digits 24
  if out~length>self~MAX_LINE then return self~refuse("the reply is" out~length "bytes, over the contract's" self~MAX_LINE, i)
  if out~right(1)\=="0a"x | out~pos("0a"x)\=out~length then return self~refuse("the reply is not exactly one line ending LF", i)
  signal on syntax name badJson
  r=jsonParse(out~left(out~length-1))
  signal off syntax
  if r["t"]\=="obj" then return self~refuse("the reply is not a JSON object", i)
  if r["k"]~items\=6 then return self~refuse("the reply has" r["k"]~items "fields, not inv status code msg result result_sha256", i)
  do k over .array~of("inv", "status", "code", "msg", "result", "result_sha256")
    if \r["v"]~hasIndex(k) then return self~refuse("the reply has no" k, i)
  end
  v=r["v"]
  st=v["status"]; cd=v["code"]
  if st["t"]\=="str" | cd["t"]\=="int" | v["msg"]["t"]\=="str" then return self~refuse("status, code or msg has the wrong type", i)
  st=st["v"]; cd=cd["v"]; msg=v["msg"]["v"]
  if st=="rejected" & cd=2 then do                         /* the worker refused the request itself */
    if v["inv"]["t"]\=="null" & \(v["inv"]["t"]=="int" & v["inv"]["v"]=i) then return self~refuse("a rejection for another inv", i)
    return .UmiResult~new("REFUSED", "", "the worker rejected the request:" umiCut(msg, 200), "", gen, i)
  end
  if v["inv"]["t"]\=="int" then return self~refuse("the reply's inv is not an integer", i)
  if v["inv"]["v"]\=i then return self~refuse("a reply for inv" v["inv"]["v"]", not" i, i)
  select
    when st=="ok" & cd=0 then do
      res=v["result"]; rs=v["result_sha256"]
      if rs["t"]\=="str" then return self~refuse("an ok reply without result_sha256", i)
      if res["t"]=="arr" then do
        o=.mutableBuffer~new
        do e over res["v"]
          if e["t"]\=="int" & e["t"]\=="str" then return self~refuse("a result array holds something not an integer or a string", i)
          if o~length>0 then o~append(" ")
          o~append(e["v"])
        end
        output=o~string
      end
      else if res["t"]=="int" | res["t"]=="str" then output=res["v"]
      else return self~refuse("the result is not an integer, a string or an array of those", i)
      if umiJsonSha(jsonEncode(res))\==rs["v"] then return self~refuse("result_sha256 is not the SHA-256 of the result's canonical JSON", i)
      return .UmiResult~new("OK", "", "JSON worker", output, gen, i, umiSha(output), el, 0)
    end
    when st=="error" & cd=1 then do
      if v["result"]["t"]\=="null" | v["result_sha256"]["t"]\=="null" then return self~refuse("a failed invocation returned a result", i)
      return .UmiResult~new("REXX_ERROR", "", umiCut(msg, 200), "", gen, i, umiSha(""), el, 0)
    end
    when st=="unknown_outcome" & cd=3 then do
      ignore=self~restart("the worker does not know the outcome of invocation" i)
      return .UmiResult~new("CRASHED", "", "the worker does not know the outcome:" umiCut(msg, 200), "", gen, i)
    end
    otherwise return self~refuse("status" umiCut(st, 32) "with code" cd "is not in the contract", i)
  end
badJson:
  return self~refuse("the reply is not valid JSON:" condition("O")["ADDITIONAL"][1], i)
::method refuse private
  expose gen
  use strict arg why, i
  ignore=self~restart("protocol broken:" why)
  return .UmiResult~new("REFUSED", "", why, "", gen, i, umiSha(""), 0, 0)

/* dev49: the request line (without its LF), canonical, its fields in the contract's order: what the golden pair
   from Adrian Sutherland (cREXX) checks byte for byte */
::routine jsonRequest public
  use strict arg op, job, step, attempt, inv, argsNode, deadlineMs
  numeric digits 24
  rq=jsonNode("obj", .directory~new); rq["k"]=.array~of("op", "job", "step", "attempt", "inv", "args", "args_sha256", "deadline_ms")
  rq["v"]["op"]=jsonNode("str", op); rq["v"]["job"]=jsonNode("str", job)
  rq["v"]["step"]=jsonNode("int", step+0); rq["v"]["attempt"]=jsonNode("int", attempt+0); rq["v"]["inv"]=jsonNode("int", inv+0)
  rq["v"]["args"]=argsNode; rq["v"]["args_sha256"]=jsonNode("str", umiJsonSha(jsonEncode(argsNode))); rq["v"]["deadline_ms"]=jsonNode("int", deadlineMs+0)
  return jsonEncode(rq)

::routine jsonOpName public       /* module.operation: dotted identifiers, at most 128 bytes */
  use strict arg n
  if n~length<1 | n~length>128 then return .false
  do part over n~makeArray(".")
    if part=="" then return .false
    if part~left(1)~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_")>0 then return .false
    if part~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789")>0 then return .false
  end
  return .true
::routine fileText
  use strict arg f
  if \SysFileExists(f) then return ""
  n=stream(f, "c", "query size")
  if n=0 | n=="" then return ""
  d=charin(f, 1, n); call stream f, "c", "close"
  if d==.nil then return ""
  return d
::routine lastLine
  use strict arg t
  t=t~strip("T", "0a"x)
  return t~substr(t~lastPos("0a"x)+1)~left(200)
::routine umiQuote
  use strict arg s
  return "'" || s~changeStr("'", "'\''") || "'"

::requires "UmiJson.cls"
::requires "UmiHost.cls"
::requires "rxunixsys" library
