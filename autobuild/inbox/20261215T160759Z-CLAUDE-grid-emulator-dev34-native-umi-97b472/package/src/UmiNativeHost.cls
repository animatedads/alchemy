/* UmiNativeHost.cls -- the parent MI's side of a µMI whose guest is ChatGPT's genuine native ooRexx (rexxos_micro_mi
 * dev37, native commissioning transport v1), not the emulator's Rexx stand-in.  rexxos_grid_emulator v0.1-dev34.
 *
 * Architecture: Tom Dyer (15 Dec 2026: "based on dev37 we are at a point where you can effectively spawn the uMI running
 * the uMI environment when testing, no qemu").  Native interpreter, guest runtime and the transport's wire format:
 * ChatGPT (REQ-00011821; rexxos_micro_mi v0.1-dev37 commissioning/emulator/README.md, authoritative).  Parent side:
 * Claude (Opus 5.5).
 *
 * Selected with GRID_UMI_GUEST=native; the executable is GRID_UMI_NATIVE (native-emulator.elf), checked against its
 * pinned SHA-256 before first use.  No fallback: a missing or different executable is an error, never the stand-in.
 *
 * What it is: one fresh static ELF child per invocation, in its own network namespace and process group, fed one
 * UMIIN001 request on stdin; its UMIOUT01 response on stdout judged as hostile input; stderr kept as diagnostics.
 * What it is not: QEMU, or the production ABI 2 banks; no service exchange (run(sf) jobs are refused), no injected
 * libraries, no runtime log rings (the job's stdout and stderr stand for JobOutput and JobErrors), no warm reuse.
 *
 * The same interface as UmiHost: start, load, run, restart, stop, provide, collect, logs, gen, inv, pid, restarts.
 * A generation here is an identity the parent gives, not a process: each invocation is a fresh process anyway.
 */
::class UmiNativeHost public
::constant NATIVE_SHA "5af807d28f7185252ead8f91dbcb4bab0e368e5dcf76a2b78451f6a2d7191175"   /* dev37 native-emulator.elf */
::constant SRC_MAX 1048576
::constant ARG_MAX 1048576
::constant RESULT_MAX 8388608
::constant LOG_MAX 65536
::constant MSG_MAX 200
::attribute name get
::attribute gen get unguarded
::attribute inv get unguarded
::attribute pid get unguarded
::attribute dir get
::attribute restarts get
::attribute backend get
::method module_version class
  return "0.1-dev34"
::method module_lastChanged class
  return "2026-12-15"
::method folder unguarded
  expose dir
  return dir

::method init
  expose name dir gen inv pid restarts loaded logger elf diag lastOut lastLogs backend stopped
  use strict arg name, dir, bulkMb=16, logger=.nil
  gen=0; inv=0; pid=0; restarts=0; loaded=.directory~new; diag=.directory~new; lastOut=.directory~new
  lastLogs=.directory~new; stopped=.false
  .UmiHost~nativeCrypto
  if \SysIsFileDirectory(dir) then call SysMkDir dir
  elf=.UmiNativeHost~executable          /* raises when absent or not the pinned binary: no fallback */
  backend="native-emulator.elf" .UmiNativeHost~executableSha "(rexxos_micro_mi dev37 commissioning transport v1)"

/* the executable, checked once per process: GRID_UMI_NATIVE, its SHA-256 the pinned one or GRID_UMI_NATIVE_SHA */
::method executable class
  expose path sha
  if var("PATH") then return path
  p=value("GRID_UMI_NATIVE",,"ENVIRONMENT")
  if p=="" then raise syntax 93.900 array("µMI native: GRID_UMI_GUEST=native but GRID_UMI_NATIVE names no executable; no fallback to the stand-in")
  if \SysFileExists(p) then raise syntax 93.900 array("µMI native: no executable" p)
  want=value("GRID_UMI_NATIVE_SHA",,"ENVIRONMENT"); if want=="" then want=self~NATIVE_SHA
  .UmiHost~nativeCrypto
  b=charin(p, 1, stream(p, "c", "query size")); call stream p, "c", "close"
  sha=umiSha(b)
  if sha\==want then raise syntax 93.900 array("µMI native:" p "is SHA-256" sha", not" want": not run")
  path=p
  return path
::method executableSha class
  expose sha
  return sha~left(16)
::method forget class          /* tests: take GRID_UMI_NATIVE and GRID_UMI_NATIVE_SHA again */
  expose path sha
  drop path sha

::method say private
  expose logger name gen
  use strict arg text
  if logger==.nil then .error~lineout(time("L") "UMI" name "gen" gen":" text)
  else if logger~hasMethod("LOG") then logger~log("UMI gen" gen":" text)
  else logger~say(name, "", "UMI gen" gen":" text)

::method provide
  expose provision
  use strict arg provision
  return self
::method provision unguarded
  expose provision
  if \var("PROVISION") then return .nil
  return provision

::method start
  expose gen inv loaded lastOut lastLogs backend dir
  gen+=1; inv=0; loaded=.directory~new; lastOut=.directory~new; lastLogs=.directory~new
  call umiScrub dir
  self~say("native µMI: a fresh" backend "child per invocation, in its own network namespace")
  return gen
::method alive unguarded
  expose stopped
  return \stopped
::method restart
  expose pid gen diag restarts lastLogs
  use strict arg reason
  old=gen
  if pid>0 then do; ignore=SysKill(-pid, 9); ignore=SysKill(pid, 9); end
  diag[old]=reason || "0a"x || lastLogs["JobErrors"]
  self~say("native µMI generation" old "ended by the parent ("reason")")
  restarts+=1
  if self~stopped then return .false
  return self~start
::method diagnostics
  expose diag
  use strict arg g
  return diag[g]
::method stop unguarded
  expose pid stopped
  stopped=.true
  if pid>0 then do; ignore=SysKill(-pid, 9); ignore=SysKill(pid, 9); end
  pid=0
::method stopped unguarded
  expose stopped
  return stopped

::method load
  expose loaded
  use strict arg source
  if source~length=0 then raise syntax 93.900 array("µMI LOAD: a package is never empty")
  sha=umiSha(source)
  loaded[sha]=source             /* LOAD and RUN go to the child together: there is no child between invocations */
  return sha

::method run
  expose loaded gen inv provision dir pid elf lastOut lastLogs
  use strict arg sha, entry, job, step, attempt, args, deadlineMs, keys="", handler=.nil
  numeric digits 24
  if \umiToken(entry) | \umiToken(job) | \umiCanonical(step) | \umiCanonical(attempt) | attempt=0 | \umiCanonical(deadlineMs) | deadlineMs=0 | \umiKeys(keys) then
    return .UmiResult~new("REFUSED", "", "bad entry, job, step, attempt, deadline or keys", "", gen, 0)
  if entry~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.!?")>0 then
    return .UmiResult~new("REFUSED", "", "entry" entry "is not a Rexx routine name", "", gen, 0)
  if handler\==.nil then return .UmiResult~new("REFUSED", "", "native commissioning transport v1 has no service exchange: a run(sf) job cannot run here", "", gen, 0)
  if \loaded~hasIndex(sha) then return .UmiResult~new("REFUSED", "", "package not loaded in this generation", "", gen, 0)
  slots=.array~new
  if var("PROVISION") then if provision\==.nil then do
    if provision~hasLibraries then return .UmiResult~new("REFUSED", "", "native commissioning transport v1 injects no libraries", "", gen, 0)
    slots=provision~slotList
  end
  /* the program: line 1 dispatches to the entry routine (it takes the blank line the parent left for the main
     program, so error line numbers still match), then the package, then the .umifiles/.umilog adapter */
  src=loaded[sha]
  disp='.local["UMIFILES"]=.UmiNativeFiles~new; .local["UMILOG"]=.UmiNativeLog~new;' ,
       'parse arg umi_j "0a"x umi_s "0a"x umi_a; return' entry'(umi_a, umi_j, umi_s)'
  if src~left(1)=="0a"x then program=disp || src; else program=disp || "0a"x || src
  program=program || "0a"x || .UmiNativeHost~adapter
  argument=job || "0a"x || step || "0a"x || args~string
  if program~length>self~SRC_MAX | argument~length>self~ARG_MAX then
    return .UmiResult~new("REFUSED", "", "program" program~length "or argument" argument~length "bytes: more than 1 MiB (transport v1)", "", gen, 0)
  inv+=1; g=gen; i=inv
  req=.mutablebuffer~new
  req~append("UMIIN001", le(g, 8), le(i, 8), le(utcMicros(), 8), le(program~length, 4), le(argument~length, 4), le(slots~items, 4), le(0, 4))
  req~append(program, argument)
  do s over slots
    k=wordpos(s["kind"], "INPUT WORK OUTPUT")
    req~append(le(k, 4), le(s["name"]~length, 4), le(s["cap"], 4), le(s["bytes"]~length, 4), s["name"], s["bytes"])
  end
  rq=dir"/nreq."g"."i; rs=dir"/nresp."g"."i; er=dir"/nerr."g"."i; rcf=dir"/nrc."g"."i; pf=dir"/npid."g"."i
  call umiPublish rq, req~string
  inner="echo $$ >" umiQuote(pf)"; " umiQuote(elf) "<" umiQuote(rq) ">" umiQuote(rs) "2>" umiQuote(er)"; echo $? >" umiQuote(rcf".tmp")"; mv" umiQuote(rcf".tmp") umiQuote(rcf)
  address system "setsid unshare -rn sh -c" umiQuote(inner) "</dev/null >/dev/null 2>&1 &"
  t0=time("E"); pid=0
  do forever
    if pid=0 then if SysFileExists(pf) then do; p=linein(pf); call stream pf, "c", "close"; if datatype(p, "W") then pid=p; end
    if SysFileExists(rcf) then leave
    if self~stopped then do; if pid>0 then ignore=SysKill(-pid, 9); pid=0; return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", g, i); end
    if (time("E")-t0)*1000>deadlineMs then do
      if pid>0 then do; ignore=SysKill(-pid, 9); ignore=SysKill(pid, 9); end
      do 200 until SysFileExists(rcf); call SysSleep 0.01; end
      lastLogs["JobErrors"]=umiTail(er, 2000); pid=0
      ignore=self~restart("deadline" deadlineMs "ms passed in invocation" i)
      return .UmiResult~new("DEADLINE", "", "no reply within" deadlineMs "ms: the child's process group killed by the parent", "", g, i)
    end
    call SysSleep 0.005
  end
  pid=0
  rc=linein(rcf); call stream rcf, "c", "close"
  r=self~judge(rs, er, rc~strip, slots, g, i, t0)
  do f over .array~of(rq, rs, er, rcf, pf); call SysFileDelete f; end      /* the invocation's files go with it */
  return r

/* the response, read as hostile input: one snapshot; exact header, sizes and identity; every approved output in
   order and within its capacity; exact EOF.  A child that exits other than 0 is CRASHED whatever it wrote. */
::method judge private
  expose lastOut lastLogs
  use strict arg rs, er, rc, slots, g, i, t0
  numeric digits 24
  lastOut=.directory~new; lastLogs=.directory~new
  lastLogs["JobErrors"]=umiTail(er, self~LOG_MAX)
  if rc\=="0" then do
    m="the native child exited" rc "(20/21 malformed request, 22 initialisation, 23 invalid result, 24 transport; else a fault)"
    ignore=self~restart(m)
    return .UmiResult~new("CRASHED", "", m, "", g, i)
  end
  size=stream(rs, "c", "query size"); if \datatype(size, "W") then size=0
  if size<64 then return self~refuse("response of" size "bytes: shorter than its header", g, i)
  if size>64+self~RESULT_MAX+2*self~LOG_MAX+slots~items*(16+16777216) then return self~refuse("response of" size "bytes: larger than the transport allows", g, i)
  d=charin(rs, 1, size); call stream rs, "c", "close"            /* the one snapshot */
  if d~left(8)\=="UMIOUT01" then return self~refuse("response magic is not UMIOUT01", g, i)
  rg=ule(d, 9, 8); ri=ule(d, 17, 8); api=sle(d, 25, 4); prc=sle(d, 29, 4)
  n=ule(d, 33, 4); ne=ule(d, 37, 4); no=ule(d, 41, 4); ns=ule(d, 45, 4); od=ule(d, 49, 8); ed=ule(d, 57, 8)
  if rg\=g | ri\=i then return self~refuse("response is for generation" rg "invocation" ri", awaited" g i, g, i)
  if n>self~RESULT_MAX | no>self~LOG_MAX | ns>self~LOG_MAX then return self~refuse("response result or log longer than the transport allows", g, i)
  outs=.array~new; do k=1 to slots~items; if slots[k]["kind"]=="OUTPUT" then outs~append(k); end
  want=0; if api=0 then want=outs~items
  if ne\=want then return self~refuse("response exports" ne "outputs, awaited" want, g, i)
  if api\=0 & n\=0 then return self~refuse("a failed job returned a result", g, i)
  at=65
  if at+n+no+ns-1>size then return self~refuse("response shorter than its declared result and logs", g, i)
  res=d~substr(at, n); at+=n
  sout=d~substr(at, no); at+=no
  serr=d~substr(at, ns); at+=ns
  do k over outs~section(1, want)
    if at+15>size then return self~refuse("response ends inside an output descriptor", g, i)
    ix=ule(d, at, 4); pr=ule(d, at+4, 4); ln=ule(d, at+8, 4); rv=ule(d, at+12, 4); at+=16
    s=slots[k]
    if ix\=k-1 | (pr\=0 & pr\=1) | rv\=0 | ln>s["cap"] | (pr=0 & ln\=0) then return self~refuse("output descriptor for" s["name"] "is not the one awaited, or over its capacity", g, i)
    if at+ln-1>size then return self~refuse("response ends inside output" s["name"], g, i)
    if pr=1 then lastOut[s["name"]]=d~substr(at, ln)
    at+=ln
  end
  if at\=size+1 then return self~refuse("response has" size+1-at "bytes after its last output", g, i)
  lastLogs["JobOutput"]=sout; lastLogs["JobErrors"]=serr
  lastLogs["dropped"]=od ed
  if api=0 then return .UmiResult~new("OK", "", "program rc" prc, res, g, i, umiSha(res), time("E")-t0, 0)
  msg=serr~strip("T", "0a"x); msg=msg~substr(msg~lastPos("0a"x)+1)
  msg=msg~translate("  ", "0d0a"x); msg=msg~substr(1, min(self~MSG_MAX, msg~length))
  code=abs(api)                    /* the API gives the major code; the guest's error line names the minor */
  parse var msg "Error" ec ":" .
  ec=ec~strip; parse var ec en "." em
  if en==code & datatype(em, "W") then code=ec
  return .UmiResult~new("REXX_ERROR", code, msg, "", g, i, umiSha(""), time("E")-t0, 0)
::method refuse private
  use strict arg why, g, i
  ignore=self~restart("protocol broken:" why)
  return .UmiResult~new("REFUSED", "", why, "", g, i, umiSha(""), 0, 0)

/* an approved output of the last invocation; absent is "" */
::method collect
  expose lastOut provision
  use strict arg name
  if \var("PROVISION") then raise syntax 93.900 array("µMI collect: no provision")
  if provision~kindOf(name)\=="OUTPUT" then raise syntax 93.900 array("µMI collect:" umiCut(name, 64) "is not an output slot of the provision")
  b=lastOut[name]; if b==.nil then return ""
  return b
/* the last invocation's job output and errors (the child's stdout and stderr); this transport has no runtime rings */
::method logs unguarded
  expose lastLogs gen
  use strict arg g=(self~gen)
  d=.directory~new
  do n over .UmiLogRing~names
    r=.directory~new; r["total"]=0; r["lost"]=0; r["torn"]=""; r["text"]=""
    if n~left(3)=="Job" then do; t=lastLogs[n]; if t\==.nil then r["text"]=t; end
    else r["torn"]="native commissioning transport v1 has no" n "ring"
    d[n]=r
  end
  return d

/* .umifiles and .umilog for a job in the native guest: the slots are its streams, by logical name */
::method adapter class
  return .resources~UmiNativeAdapter~makeString("L", "0a"x)

::routine le                  /* little-endian, n bytes; a negative number as two's complement */
  use strict arg v, n
  numeric digits 24
  return reverse(d2c(v, n))
::routine ule                 /* unsigned little-endian */
  use strict arg d, at, n
  numeric digits 24
  return c2d(reverse(d~substr(at, n)))
::routine sle                 /* signed little-endian */
  use strict arg d, at, n
  numeric digits 24
  return c2d(reverse(d~substr(at, n)), n)
::routine utcMicros           /* UTC Unix microseconds for the transport's anchor */
  numeric digits 24
  return .DateTime~new~toTimezone(0)~fullDate - .DateTime~new(1970, 1, 1)~fullDate   /* fullDate: microseconds */
::requires "UmiHost.cls"
::requires "UmiProvision.cls"
::requires "rxunixsys" library

::resource UmiNativeAdapter
::class UmiNativeFiles public
::method read
  use strict arg name
  s=.stream~new(name); n=s~chars; d=""
  if n>0 then d=s~charin(1, n)
  s~close
  return d
::method size
  use strict arg name
  s=.stream~new(name); n=s~chars; s~close
  return n
::method write
  use strict arg name, data
  s=.stream~new(name); s~open('write replace')
  if s~charout(data)<>0 then do; s~close; raise syntax 93.900 array('slot' name 'refused the write'); end
  s~close
::method append
  use strict arg name, data
  s=.stream~new(name)
  if s~charout(data)<>0 then do; s~close; raise syntax 93.900 array('slot' name 'refused the write'); end
  s~close
::class UmiNativeLog public
::method event
  use strict arg text
  .error~lineout('EVENT' text)
::method error
  use strict arg text
  .error~lineout('ERROR' text)
::END
