/* UmiHost.cls -- the parent MI's side of a µMI, in the emulator.  rexxos_grid_emulator v0.1-dev24.
 *
 * Architecture: Tom Dyer (13 Dec 2026: "the main mi's are your work.  They get a bit of ooRexx which will allow them
 * to run the code on a umi which sits entirely slotless, running the work ... a box which has no doors and only a peep
 * hole").  Coding: Claude (Opus 5.5).  The µMI itself, its kernel, interpreter and guest mailbox are ChatGPT's
 * (lane rexxos-micro-mi); bin/umi-guest.rex here only stands in for that guest so the parent can be tested now.
 *
 * What the emulator stands in for, and how:
 *   the µMI            an OS process in its own network namespace (unshare -rn: loopback only, down), its own
 *                      process group; it reaches nothing but its folder
 *   the slots          one folder per µMI: the parent publishes in.<gen>.<inv>, the guest out.<gen>.<inv>; each is
 *                      written under a temporary name and renamed to a new name, so a record is whole or absent
 *   the bulk region    bulk.in.<gen> (the parent writes, the guest reads) and bulk.out.<gen> (the guest writes), each
 *                      at most half of bulkMb; a transfer is named by offset, length and SHA-256, never by pointer
 *   supervision        the parent alone: it times the RUN, sees the guest die, captures its log, stops it, scrubs
 *                      the generation's files and starts a new generation.  Cancelling is the parent's act (a stop
 *                      and a new generation), not a record in an occupied slot (ChatGPT, REQ-00011497 thread)
 *
 * The envelopes follow ChatGPT's mailbox.abi (proposed ABI 1, 13 Dec 2026, answering REQ-00011501; ABORT is not an
 * in-band op): ASCII printable, LF only, final LF, at most 4096 bytes, exactly one key=value per line.
 *   parent -> guest   v=1 gen inv op=LOAD|RUN; LOAD: pkg_sha256 pkg_off pkg_len; RUN: pkg_sha256 entry job step
 *                     attempt args_off args_len args_sha256 deadline_ms keys
 *   guest -> parent   v=1 gen inv status code msg out_off out_len out_sha256 steps (all of them, always)
 * The parent computes the output's digest itself; a guest digest may be blank, and if given must agree.
 * Everything the guest writes is hostile input: the reply is parsed with fixed limits, its gen and inv must be the
 * ones awaited, its output must lie inside bulk.out and match its hash.  Anything else is REFUSED and the guest is
 * restarted, because a guest that breaks the protocol may be hijacked.
 *
 *   h=.UmiHost~new("MI1.u1", folder, 16)            -- 16 MiB bulk
 *   gen=h~start
 *   sha=h~load(sourceText)
 *   r=h~run(sha, "work", "J1.P1", 7, 1, argsText, 5000, "")
 *   say r~status r~output                            -- CRASHED/DEADLINE: h has already started a new generation
 */
::class UmiHost public
::constant ENVELOPE_MAX 4096
::constant MSG_MAX 200
::attribute name get
::attribute gen get unguarded           /* dev27: unguarded, so a watcher can read them while a RUN waits */
::attribute inv get unguarded
::attribute pid get unguarded
::method folder unguarded    /* dev27 */
  expose dir
  return dir
::attribute dir get
::attribute restarts get
::method module_version class
  return "0.1-dev68"
::method module_lastChanged class
  return "2026-12-24"

::method init
  expose name dir bulkMb gen inv pid restarts loaded guestScript rexx logger inEnd outCap diag
  use strict arg name, dir, bulkMb=16, logger=.nil
  gen=0; inv=0; pid=0; restarts=0; loaded=.directory~new; diag=.directory~new
  .UmiHost~nativeCrypto                 /* dev27: pure-Rexx SHA-256 cost about a second per item (unit_umijobs) */
  outCap=bulkMb*1048576%2
  guestScript=.context~package~findClass("UmiHost")~package~name
  guestScript=filespec("location", guestScript)"../bin/umi-guest.rex"
  rexx=value("GRID_REXX",,"ENVIRONMENT"); if rexx=="" then rexx="rexx"
  if \SysIsFileDirectory(dir) then call SysMkDir dir

::method nativeCrypto class          /* dev27: the Crypto Foreign Runtime provider, installed once per process */
  expose installed
  if var("INSTALLED") then return
  installed=1
  signal on syntax name none
  broker=.RuntimeImplementationBroker~new; ignore=.CryptoForeignRuntimeInstaller~install(, broker)
none:
  return
::method say private
  expose logger name gen
  use strict arg text
  if logger==.nil then .error~lineout(time("L") "UMI" name "gen" gen":" text)
  else if logger~hasMethod("LOG") then logger~log("UMI gen" gen":" text)    /* an MI: its own log line */
  else logger~say(name, "", "UMI gen" gen":" text)

/* dev32: what every generation from the next start is given (UmiProvision): injected libraries, file slots, and
   the four log slots, which every generation has whether or not it is provisioned */
::method provide
  expose provision
  use strict arg provision
  return self
::method provision unguarded
  expose provision
  if \var("PROVISION") then return .nil
  return provision

/* a new generation: a scrubbed folder, a fresh guest process with no network */
::method start
  expose name dir gen inv pid loaded inEnd outEnd guestScript rexx provision
  gen+=1; inv=0; loaded=.directory~new; inEnd=0
  call umiScrub dir
  call umiPublish dir"/parent.pid", SysQueryProcess("PID")    /* the guest ends when this process ends */
  log=dir"/guest."gen".log"
  /* dev32: the provision goes in before the guest exists; its libraries are first on the guest's library path */
  ldp=""
  if var("PROVISION") then if provision\==.nil then do
    ldp="LD_LIBRARY_PATH="umiQuote(provision~install(dir, gen))"${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH} "
    ldp="cd" umiQuote(dir"/slot."gen) "&&" ldp      /* dev34: slots by name as streams too, as the native guest has them */
  end
  inner=ldp"exec" rexx "'"guestScript"'" "'"dir"'" gen
  cmd="setsid unshare -rn sh -c" umiQuote(inner)
  closeFds="for f in /proc/self/fd/*; do n=${f##*/}; case $n in 0|1|2) ;; *) eval ""exec $n>&-"" ;; esac; done;"
  cmd="bash -c" umiQuote(closeFds "exec" cmd)
  address system "nohup" cmd ">'"log"' 2>&1 &"
  /* the guest names its own process (setsid may fork, so $! is not it); it leads its process group */
  pidf=dir"/guest."gen".pid"; pid=0
  do 400 until pid>0
    if SysFileExists(pidf) then do; p=linein(pidf); call stream pidf, "c", "close"; if datatype(p, "W") then pid=p; end
    if pid=0 then call SysSleep 0.01
  end
  if pid=0 then raise syntax 93.900 array("µMI guest did not start: see" log)
  self~say("started: OS process" pid "in its own network namespace (no interfaces up), folder" dir)
  return gen

::method alive
  expose pid
  return pid>0 & SysIsFileDirectory("/proc/"pid)

/* out-of-band: stop the guest without its cooperation, keep what it said, start the next generation */
::method restart
  expose pid gen diag dir restarts
  use strict arg reason
  old=gen
  k9=pid; if k9>1 then do; ignore=SysKill(-k9, 9); ignore=SysKill(k9, 9); end      /* dev68: read once; -0 is this process's own group */
  do 100 while self~alive; call SysSleep 0.02; end
  diag[old]=reason || "0a"x || umiTail(dir"/guest."old".log", 2000)
  self~keepLogs(old)                             /* dev32: the log slots, read from outside, before the scrub */
  self~say("stopped by the parent ("reason"); guest log kept as diagnostics of generation" old)
  restarts+=1
  if self~stopped then return .false          /* dev30: a stopped µMI is not started again */
  return self~start
/* dev32: the four log slots of a generation, read by the parent alone (the guest may be dead): RuntimeEvents and
   RuntimeErrors for the generation, JobOutput and JobErrors for its last attempt.  Each is .UmiLogRing~read's
   directory (text total lost torn). */
::method logs unguarded
  expose dir gen kept
  use strict arg g=(self~gen)
  if \var("KEPT") then kept=.directory~new
  if g\==gen then return kept[g]
  d=.directory~new
  do n over .UmiLogRing~names; d[n]=.UmiLogRing~read(dir"/log."g"."n); end
  return d
::method keepLogs private
  expose kept gen
  use strict arg g
  if \var("KEPT") then kept=.directory~new
  d=self~logs(g); kept[g]=d
  do n over .array~of("RuntimeErrors", "JobErrors")
    t=d[n]["text"]~strip("T", "0a"x)
    if t\=="" then self~say("generation" g n "(from outside):" umiCut(t~substr(t~lastPos("0a"x)+1), 200))
  end
/* dev32: an OUTPUT slot of the current generation, after a RUN, read as hostile: declared OUTPUT by this parent, no
   bigger than its capacity, one snapshot.  A slot over its capacity is a breach: the guest is restarted. */
::method collect
  expose dir gen provision
  use strict arg name
  if \var("PROVISION") then raise syntax 93.900 array("µMI collect: no provision")
  if provision~kindOf(name)\=="OUTPUT" then raise syntax 93.900 array("µMI collect:" umiCut(name, 64) "is not an output slot of the provision")
  f=dir"/slot."gen"/"name; cap=provision~capOf(name)
  if \SysFileExists(f) then raise syntax 93.900 array("µMI collect: output slot" name "is gone")
  size=stream(f, "c", "query size")
  if \datatype(size, "W") | size>cap then do
    g=gen; ignore=self~restart("protocol broken: output slot" name "holds" size "bytes, its capacity" cap)
    raise syntax 93.900 array("µMI collect: output slot" name "of generation" g "holds" size "bytes, more than" cap": refused, the guest restarted")
  end
  if size=0 then return ""
  bytes=charin(f, 1, size); call stream f, "c", "close"
  return bytes
::method diagnostics
  expose diag
  use strict arg g
  return diag[g]
::method stop unguarded       /* dev30: unguarded, and for good: a RUN waiting in another thread holds the lock */
  expose pid stopped
  stopped=.true
  k9=pid; if k9>1 then do; ignore=SysKill(-k9, 9); ignore=SysKill(k9, 9); end      /* dev68: read once; -0 is this process's own group */
  pid=0
::method stopped unguarded
  expose stopped
  return var("STOPPED")

::method load
  expose loaded shaOf
  use strict arg source
  if source~length=0 then raise syntax 93.900 array("µMI LOAD: a package is never empty (mailbox.abi)")
  if \var("SHAOF") then shaOf=.directory~new         /* dev27: a package's digest is worked out once */
  sha=shaOf[source]; if sha==.nil then do; sha=umiSha(source); shaOf[source]=sha; end
  if loaded~hasIndex(sha) then return sha
  where=self~putBulk(source)
  e=.array~of("op=LOAD", "pkg_sha256="sha, "pkg_off="where, "pkg_len="source~length)
  r=self~exchange(e, 10000)
  if r~status\=="OK" then raise syntax 93.900 array("µMI LOAD refused:" r~status r~code r~msg)
  loaded[sha]=1
  return sha

::method run
  expose loaded
  use strict arg sha, entry, job, step, attempt, args, deadlineMs, keys="", handler=.nil
  if \umiToken(entry) | \umiToken(job) | \umiCanonical(step) | \umiCanonical(attempt) | attempt=0 | \umiCanonical(deadlineMs) | deadlineMs=0 | \umiKeys(keys) then
    return .UmiResult~new("REFUSED", "", "bad entry, job, step, attempt, deadline or keys (mailbox.abi)", "", self~gen, 0)
  if \loaded~hasIndex(sha) then return .UmiResult~new("REFUSED", "", "package not loaded in this generation", "", self~gen, 0)
  where=self~putBulk(args)
  e=.array~of("op=RUN", "pkg_sha256="sha, "entry="entry, "job="job, "step="step, "attempt="attempt, ,
    "args_off="where, "args_len="args~length, "args_sha256="umiSha(args), "deadline_ms="deadlineMs, "keys="keys)
  return self~exchange(e, deadlineMs, handler)

::method putBulk private          /* append to this generation's bulk IN half; the offset where it went */
  expose dir gen inEnd outCap
  use strict arg bytes
  if inEnd+bytes~length>outCap then raise syntax 93.900 array("µMI bulk IN half full:" inEnd+bytes~length ">" outCap)
  f=dir"/bulk.in."gen
  s=.stream~new(f); ignore=s~open("write append")
  ignore=s~charout(bytes); ignore=s~close
  where=inEnd; inEnd+=bytes~length
  return where

/* publish one envelope and wait for its reply: the guest's answer, or the parent's verdict */
::method exchange private
  expose dir gen inv t0
  use strict arg lines, waitMs, handler=.nil
  inv+=1
  text="v=1"||"0a"x||"gen="gen||"0a"x||"inv="inv||"0a"x
  do l over lines; text=text||l||"0a"x; end
  call umiPublish dir"/in."gen"."inv, text
  out=dir"/out."gen"."inv
  t0=time("E"); seq=0
  do forever
    if SysFileExists(out) then leave
    if self~stopped then return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", gen, inv)   /* dev30 */
    /* dev30: a service request from the guest (ABI 2: request UP, answer DOWN).  The guest's own work is timed;
       the parent's time spent serving it is not counted against the deadline. */
    sv=dir"/svc."gen"."inv"."seq+1
    if SysFileExists(sv) then do
      g=gen; i=inv; ts=time("E")
      bad=self~serve(sv, g, i, seq+1, handler)
      if bad\==.nil then return bad
      seq+=1; t0+=time("E")-ts
      iterate
    end
    if \self~alive then do
      g=gen; i=inv; ignore=self~restart("the guest died during invocation" i)
      return .UmiResult~new("CRASHED", "", "the guest process ended during the invocation", "", g, i)
    end
    if (time("E")-t0)*1000>waitMs then do
      g=gen; i=inv; ignore=self~restart("deadline" waitMs "ms passed in invocation" i)
      return .UmiResult~new("DEADLINE", "", "no reply within" waitMs "ms: cancelled by the parent", "", g, i)
    end
    call SysSleep 0.005
  end
  return self~judge(out, gen, inv)

/* the guest's reply, read as hostile input, by mailbox.abi (ChatGPT, proposed ABI 1, 13 Dec 2026): one snapshot,
   ASCII printable and LF only, final LF, exactly the response fields, canonical unsigned integers, bounds checked
   before any read, the output's digest computed here (a guest digest, if given, must agree) */
::method judge private
  expose dir outCap t0
  use strict arg file, g, i
  size=stream(file, "c", "query size")
  if \datatype(size, "W") | size>self~ENVELOPE_MAX then return self~refuse("reply of" size "bytes: more than" self~ENVELOPE_MAX, g, i)
  text=charin(file, 1, size); call stream file, "c", "close"          /* the one snapshot; never read again */
  if text~right(1)\=="0a"x then return self~refuse("reply has no final LF", g, i)
  if text~verify(xrange("20"x, "7e"x)||"0a"x)>0 then return self~refuse("reply has bytes that are not printable ASCII or LF", g, i)
  r=.directory~new
  fields="v gen inv status code msg out_off out_len out_sha256 steps"
  do l over text~left(text~length-1)~makeArray("0a"x)
    if l=="" then return self~refuse("reply has an empty line", g, i)
    parse var l k "=" v
    if wordpos(k, fields)=0 | r~hasIndex(k) | l~pos("=")=0 then return self~refuse("reply field" k~left(20) "unknown or repeated", g, i)
    r[k]=v
  end
  do k over fields~makeArray(" ")
    if \r~hasIndex(k) then return self~refuse("reply lacks field" k, g, i)
  end
  do k over .array~of("v", "gen", "inv", "out_off", "out_len", "steps")
    if \umiCanonical(r[k]) then return self~refuse("reply field" k "is not a canonical unsigned integer", g, i)
  end
  if r["v"]\==1 | r["gen"]\==g | r["inv"]\==i then return self~refuse("reply is for generation" r["gen"]~left(12) "invocation" r["inv"]~left(12)", awaited" g i, g, i)
  st=r["status"]
  if wordpos(st, "OK REXX_ERROR TRAP OUT_TOO_BIG REFUSED")=0 then return self~refuse("reply status" st~left(20) "is not one a guest may give", g, i)
  if r["msg"]~length>self~MSG_MAX then return self~refuse("reply message too long", g, i)
  code=r["code"]; if code\=="" then do
    parse var code n "." m
    if \umiCanonical(n) | (m\=="" & \umiCanonical(m)) | code~length>12 then return self~refuse("reply code is not a Rexx n.m", g, i)
  end
  dg=r["out_sha256"]
  if dg\=="" & (dg~length\=64 | dg~verify("0123456789abcdef")>0) then return self~refuse("reply digest is not 64 lower-case hex digits", g, i)
  off=r["out_off"]; len=r["out_len"]
  if off>outCap | len>outCap-off then return self~refuse("reply output outside the bulk OUT half", g, i)
  output=""
  if len>0 then do
    bo=dir"/bulk.out."g
    bsz=stream(bo, "c", "query size"); if \datatype(bsz, "W") then bsz=0
    if off+len>bsz then return self~refuse("reply output past the end of what the guest wrote", g, i)
    output=charin(bo, off+1, len); call stream bo, "c", "close"      /* a copy: the caller never sees shared bytes */
  end
  digest=umiSha(output)                                              /* the parent's own digest is the evidence */
  if dg\=="" & dg\==digest then return self~refuse("reply output does not match its SHA-256", g, i)
  return .UmiResult~new(st, code, r["msg"], output, g, i, digest, time("E")-t0, r["steps"])
/* dev30: one service request from the guest, read as hostile input as a reply is: one snapshot, at most 4096 bytes,
   printable ASCII and LF, final LF, exactly the fields, canonical integers, this generation and invocation, the next
   sequence number, an operation the handler offers, its data no longer than SVC_DATA_MAX and matching its SHA-256.
   A breach is REFUSED and the guest restarted.  The handler's own error is an answer (status ERROR), not a breach.
   The answer is published whole: data first, then the record. */
::constant SVC_DATA_MAX 1048576
::method serve private
  expose dir
  use strict arg file, g, i, k, handler
  if handler==.nil then return self~refuse("service request" k "with no service granted to this run", g, i)
  size=stream(file, "c", "query size")
  if \datatype(size, "W") | size>self~ENVELOPE_MAX then return self~refuse("service request of" size "bytes", g, i)
  text=charin(file, 1, size); call stream file, "c", "close"
  r=umiRecord(text, "v gen inv seq op data_len data_sha256")
  if \r~isA(.Directory) then return self~refuse("service request" k":" r, g, i)
  do f over .array~of("v", "gen", "inv", "seq", "data_len")
    if \umiCanonical(r[f]) then return self~refuse("service request field" f "is not a canonical unsigned integer", g, i)
  end
  if r["v"]\==1 | r["gen"]\==g | r["inv"]\==i | r["seq"]\==k then return self~refuse("service request for" umiCut(r["gen"], 12)"."umiCut(r["inv"], 12)"."umiCut(r["seq"], 12)", awaited" g"."i"."k, g, i)
  op=r["op"]
  if \umiToken(op) | op~length>64 | wordpos(op, handler~umiOps)=0 then return self~refuse("service operation" umiCut(op, 64) "is not offered", g, i)
  n=r["data_len"]
  if n>self~SVC_DATA_MAX then return self~refuse("service data of" n "bytes: more than" self~SVC_DATA_MAX, g, i)
  dg=r["data_sha256"]
  if dg~length\=64 | dg~verify("0123456789abcdef")>0 then return self~refuse("service data digest is not 64 lower-case hex digits", g, i)
  df=dir"/svcdata."g"."i"."k; data=""
  if n>0 then do
    have=stream(df, "c", "query size")
    if have\==n then return self~refuse("service data is" have "bytes, declared" n, g, i)
    data=charin(df, 1, n); call stream df, "c", "close"          /* the one snapshot */
  end
  if umiSha(data)\==dg then return self~refuse("service data does not match its SHA-256", g, i)
  return self~answerService(handler, op, data, g, i, k)
::method answerService private
  expose dir
  use strict arg handler, op, data, g, i, k
  status="OK"; msg=""; ans=""
  signal on syntax name failed
  ans=handler~umiService(op, data)~string
  signal off syntax
  signal answer
failed:
  co=condition("O"); status="ERROR"; msg=co["CODE"] (co["MESSAGE"]~string)
answer:
  signal off syntax
  msg=msg~translate("  ", "0d0a"x); msg=msg~substr(1, min(self~MSG_MAX, msg~length))
  if ans~length>0 then call umiPublish dir"/ansdata."g"."i"."k, ans
  call umiPublish dir"/ans."g"."i"."k, "v=1"||"0a"x||"gen="g||"0a"x||"inv="i||"0a"x||"seq="k||"0a"x||"status="status||"0a"x||"msg="msg||"0a"x||"data_len="ans~length||"0a"x||"data_sha256="umiSha(ans)||"0a"x
  return .nil
::method refuse private
  use strict arg why, g, i
  ignore=self~restart("protocol broken:" why)
  return .UmiResult~new("REFUSED", "", why, "", g, i, umiSha(""), 0, 0)

::class UmiResult public
::attribute status get
::attribute code get
::attribute msg get
::attribute output get
::attribute gen get
::attribute inv get
::attribute digest get        /* the parent's SHA-256 of the output (mailbox.abi: the evidence) */
::attribute elapsed get
::attribute steps get
::method init
  expose status code msg output gen inv digest elapsed steps
  use strict arg status, code, msg, output, gen, inv, digest="", elapsed=0, steps=0
::method ok
  expose status
  return status=="OK"
::method string
  expose status code msg gen inv
  return "UmiResult" status code "gen" gen "inv" inv":" msg

/* dev27: source for a µMI to LOAD: its directives only.  The main program (every line before the first directive)
   is blanked line for line, so error line numbers still match: ooRexx runs a package's main program when the package is
   first used, and no caller's or job's main program may run in a µMI. */
::routine umiDirectivesOnly public
  use strict arg src, what="the package"
  out=.mutablebuffer~new; inMain=.true
  do l over src~makeArray("0a"x)
    if inMain then if l~strip~left(2)=="::" then inMain=.false
    if inMain then out~append("0a"x); else out~append(l"0a"x)
  end
  if inMain then raise syntax 93.900 array("µMI:" what "has no directives: nothing a µMI could run")
  return out~string
/* dev30: a record by envelope rules: final LF, printable ASCII and LF only, one key=value a line, exactly these
   fields, none twice.  A Directory, or a String saying what is wrong. */
::routine umiCut public         /* dev30: at most n characters, never padded */
  use strict arg s, n
  return s~substr(1, min(n, s~length))
::routine umiRecord public
  use strict arg text, fields
  if text~right(1)\=="0a"x then return "no final LF"
  if text~verify(xrange("20"x, "7e"x)||"0a"x)>0 then return "bytes that are not printable ASCII or LF"
  r=.directory~new
  do l over text~left(text~length-1)~makeArray("0a"x)
    parse var l k "=" v
    if l=="" | l~pos("=")=0 | wordpos(k, fields)=0 | r~hasIndex(k) then return "field" k~left(20) "unknown, empty or repeated"
    r[k]=v
  end
  do k over fields~makeArray(" "); if \r~hasIndex(k) then return "lacks field" k; end
  return r
::routine umiPublish public     /* a record appears whole or not at all: written under a temporary name, renamed */
  use strict arg file, text
  tmp=file".tmp"
  call SysFileDelete tmp
  s=.stream~new(tmp); ignore=s~open("write replace"); ignore=s~charout(text); ignore=s~close
  if \.File~new(tmp)~renameTo(.File~new(file)) then raise syntax 93.900 array("µMI publish failed:" file)
::routine umiSha public
  use strict arg bytes
  return .CryptoHash~hashString(bytes, "SHA256")~lower
::routine umiToken public       /* an entry or job (mailbox.abi): 1-256 printable non-space bytes, no '=' or ',' */
  use strict arg t
  return t~length>0 & t~length<=256 & t~verify(xrange("21"x, "7e"x))==0 & t~verify("=,", "M")==0
::routine umiCanonical public   /* an unsigned decimal with no leading zero (0 itself allowed), at most 20 digits */
  use strict arg n
  if n=="" | n~length>20 | n~verify("0123456789")>0 then return .false
  return n=="0" | n~left(1)\=="0"
::routine umiKeys public        /* handles: comma-separated tokens of at most 128 bytes, 1024 in all, or none */
  use strict arg k
  if k=="" then return .true
  if k~length>1024 then return .false
  do t over k~makeArray(","); if t=="" | t~length>128 | \umiToken(t) then return .false; end
  return .true
::routine umiScrub public       /* the generation's files go before the next one starts */
  use strict arg dir
  call SysFileTree dir"/*", "f.", "FO"
  do i=1 to f.0
    n=filespec("name", f.i)
    if n~left(3)=="in." | n~left(4)=="out." | n~left(5)=="bulk." | n~right(4)==".pid" | n~right(4)==".tmp" then call SysFileDelete f.i
    else if n~left(4)=="svc." | n~left(8)=="svcdata." | n~left(4)=="ans." | n~left(8)=="ansdata." then call SysFileDelete f.i   /* dev30 */
  end
  call umiScrubTrees dir                                     /* dev32: lib.<gen>, slot.<gen>, log.<gen>.*, provision.<gen> */
::routine umiTail public
  use strict arg file, n
  if \SysFileExists(file) then return "(no guest log)"
  sz=stream(file, "c", "query size"); if \datatype(sz, "W") | sz=0 then return "(empty guest log)"
  from=max(1, sz-n+1)
  t=charin(file, from, sz-from+1); call stream file, "c", "close"
  return t
::routine umiQuote public
  use strict arg s
  return "'"s~changestr("'", "'\''")"'"
::requires "crypto.cls"
::requires "UmiProvision.cls"                    /* dev32 */
::requires "CryptoForeignRuntimeProvider.cls"     /* dev27: native SHA-256 in the parent too */
::requires "RuntimeImplementationReference.cls"
::requires "rxunixsys" library
