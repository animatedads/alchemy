/* umi-guest.rex DIR GEN -- stands in for a µMI's guest in the emulator (rexxos_grid_emulator v0.1-dev25), so the
   parent MI's UmiHost can be tested before ChatGPT's native µMI exists.  It is not the µMI: the real guest, its
   kernel, interpreter and mailbox endpoint are ChatGPT's (lane rexxos-micro-mi).
   It runs in a network namespace with no interfaces up, reads only DIR's in.GEN.* and bulk.in.GEN, writes only
   DIR's out.GEN.* and bulk.out.GEN.  LOAD keeps a package for this generation; RUN calls a routine of it as
   routine(args, job, step) and returns what it returns.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5).
   dev32: the generation's provision (UmiProvision.cls): LOAD refuses a package whose ::REQUIRES ... LIBRARY names a
   library not injected; .umifiles reads and writes the declared slots only, within their capacities; the four log
   slots (RuntimeEvents, RuntimeErrors per generation; JobOutput, JobErrors per attempt) take what the job says and
   what goes wrong, where the parent can read them after this process is dead. */
parse arg dir gen .
broker=.RuntimeImplementationBroker~new; ignore=.CryptoForeignRuntimeInstaller~install(, broker)   /* native SHA-256 */
call umiPublish dir"/guest."gen".pid", SysQueryProcess("PID")
pkgs=.directory~new; inv=0; outEnd=0
ppid=linein(dir"/parent.pid"); call stream dir"/parent.pid", "c", "close"
.local["UMISERVICE"]=.UmiGuestService~new(dir, gen, ppid)   /* dev30: .umiservice~call(op, data): the one door out */
/* dev32: the provision the parent installed before this process started, and the log slots */
libs=.directory~new; slots=.directory~new
pf=dir"/provision."gen
if SysFileExists(pf) then do
  pt=charin(pf, 1, stream(pf, "c", "query size")); call stream pf, "c", "close"
  do l over pt~makeArray("0a"x)
    parse var l w1 nm kd cp .
    if w1=="lib" then libs[nm]=1
    if w1=="slot" then do; d=.directory~new; d["kind"]=kd; d["cap"]=cp; slots[nm]=d; end
  end
end
ev=.UmiLogRing~new(dir"/log."gen".RuntimeEvents"); er=.UmiLogRing~new(dir"/log."gen".RuntimeErrors")
jo=.UmiLogRing~new(dir"/log."gen".JobOutput"); je=.UmiLogRing~new(dir"/log."gen".JobErrors")
.local["UMIFILES"]=.UmiGuestFiles~new(dir"/slot."gen, slots)
.local["UMILOG"]=.UmiGuestLog~new(ev, er)
ev~write("generation" gen "up: libraries" libs~items", slots" slots~items)
do forever
  inv+=1; f=dir"/in."gen"."inv
  do w=1 until SysFileExists(f)
    call SysSleep 0.005
    if w//200=0 then if datatype(ppid, "W") then if \SysIsFileDirectory("/proc/"ppid) then exit 0   /* no parent MI: nothing to serve */
  end
  e=.directory~new
  sz=stream(f, "c", "query size"); text=charin(f, 1, sz); call stream f, "c", "close"
  do l over text~makeArray("0a"x); if l=="" then iterate; parse var l k "=" v; e[k]=v; end
  call handle e                  /* labels for SIGNAL ON SYNTAX may not sit inside a DO loop: they live in handle */
end

handle: procedure expose dir gen inv pkgs outEnd libs ev er jo je
  use arg e
  select
    when e["op"]=="LOAD" then do
      src=bulkIn(dir, gen, e["pkg_off"], e["pkg_len"])
      lib=notInjected(src, libs)
      if sha(src)\==e["pkg_sha256"] then call answer "REFUSED", "", "package does not match its SHA-256"
      else if lib\=="" then do
        er~write("LOAD refused: library" lib "is not injected in generation" gen)
        call answer "REFUSED", "", "library" lib "is not injected in this generation"
      end
      else do
        signal on syntax name rexxError
        pkgs[e["pkg_sha256"]]=.Package~new("umi-"e["pkg_sha256"]~left(12), src~makeArray("0a"x))
        signal off syntax
        ev~write("LOAD" e["pkg_sha256"]~left(12) "ok")
        call answer "OK", "", "loaded"
      end
    end
    when e["op"]=="RUN" then do
      p=pkgs[e["pkg_sha256"]]
      args=bulkIn(dir, gen, e["args_off"], e["args_len"])
      if p==.nil then call answer "REFUSED", "", "package not loaded"
      else if sha(args)\==e["args_sha256"] then call answer "REFUSED", "", "arguments do not match their SHA-256"
      else do
        r=p~findRoutine(e["entry"])
        if r==.nil then call answer "REFUSED", "", "no routine" e["entry"]
        else do
          .umiservice~invocation(inv)
          jo=.UmiLogRing~new(dir"/log."gen".JobOutput"); je=.UmiLogRing~new(dir"/log."gen".JobErrors")   /* per attempt */
          ev~write("RUN" e["entry"] e["job"] "step" e["step"] "attempt" e["attempt"])
          .output~destination(.UmiRingStream~new(jo)); .error~destination(.UmiRingStream~new(je))
          signal on syntax name rexxError
          res=r~call(args, e["job"], e["step"])
          signal off syntax
          .output~destination; .error~destination
          if \var("RES") then res=""
          res=res~string
          if outEnd+res~length>16*1048576%2 then call answer "OUT_TOO_BIG", "", "output of" res~length "bytes"
          else do
            o=.stream~new(dir"/bulk.out."gen); ignore=o~open("write append"); ignore=o~charout(res); ignore=o~close
            call answer "OK", "", "", outEnd, res~length, sha(res)
            outEnd+=res~length
          end
        end
      end
    end
    otherwise call answer "REFUSED", "", "unknown op"
  end
  return
rexxError:
  .output~destination; .error~destination
  co=condition("O"); m=co["ERRORTEXT"]~string; if co~hasIndex("MESSAGE") then if co["MESSAGE"]\==.nil then m=co["MESSAGE"]~string
  if var("JE") then je~write("REXX_ERROR" co["CODE"] m)
  er~write("REXX_ERROR" co["CODE"] "in" e["entry"] e["job"] "step" e["step"]":" m)
  call answer "REXX_ERROR", co["CODE"], m~translate("  ", "0d0a"x)~substr(1, min(200, m~length))~strip("T")   /* dev27: never padded */
  return

answer: procedure expose dir gen inv
  use arg status, code, msg, off="", len="", osha=""
  if off=="" then do; off=0; len=0; osha=""; end                   /* mailbox.abi: every response field, always */
  do while msg~verify(xrange("20"x, "7e"x))>0; msg=msg~overlay("?", msg~verify(xrange("20"x, "7e"x))); end   /* printable ASCII only */
  t="v=1"||"0a"x||"gen="gen||"0a"x||"inv="inv||"0a"x||"status="status||"0a"x||"code="code||"0a"x||"msg="msg||"0a"x
  t=t||"out_off="off||"0a"x||"out_len="len||"0a"x||"out_sha256="osha||"0a"x||"steps=0"||"0a"x
  call umiPublish dir"/out."gen"."inv, t
  return
bulkIn: procedure
  use arg dir, gen, off, len
  if len=0 then return ""
  f=dir"/bulk.in."gen; d=charin(f, off+1, len); call stream f, "c", "close"
  return d
sha: procedure
  return .CryptoHash~hashString(arg(1), "SHA256")~lower
/* dev32: the first ::REQUIRES ... LIBRARY naming a library this generation was not given, or "".  A lexical check of
   the package's directives: the stand-in's rule, not a wall (in ChatGPT's µMI no other library exists). */
notInjected: procedure
  use arg src, libs
  do l over src~makeArray("0a"x)
    s=l~strip; if s~left(10)~upper\=="::REQUIRES" then iterate
    parse var s . nm rest
    if wordpos("LIBRARY", rest~upper)=0 then iterate
    nm=nm~strip("B", '"')~strip("B", "'")
    if \libs~hasIndex(nm) & wordpos(nm, .UmiProvision~IMAGE_LIBRARIES)=0 then return nm
  end
  return ""
/* dev30: a service request to the parent (ABI 2: request UP, answer DOWN).  The guest has no other way out: the
   parent decides whether the operation is offered and does it.  An ERROR answer is raised here as a Rexx error. */
::class UmiGuestService
::method init
  expose dir gen ppid inv seq
  use strict arg dir, gen, ppid
  inv=0; seq=0
::method invocation
  expose inv seq
  use strict arg inv
  seq=0
::method call
  expose dir gen ppid inv seq
  use strict arg op, data=""
  seq+=1; k=seq; data=data~string
  if data~length>0 then call umiPublish dir"/svcdata."gen"."inv"."k, data
  call umiPublish dir"/svc."gen"."inv"."k, "v=1"||"0a"x||"gen="gen||"0a"x||"inv="inv||"0a"x||"seq="k||"0a"x||"op="op||"0a"x||"data_len="data~length||"0a"x||"data_sha256="umiSha(data)||"0a"x
  f=dir"/ans."gen"."inv"."k
  do w=1 until SysFileExists(f)
    call SysSleep 0.002
    if w//500=0 then if datatype(ppid, "W") then if \SysIsFileDirectory("/proc/"ppid) then exit 0
  end
  sz=stream(f, "c", "query size"); t=charin(f, 1, sz); call stream f, "c", "close"
  a=.directory~new; do l over t~makeArray("0a"x); if l=="" then iterate; parse var l x "=" v; a[x]=v; end
  out=""
  if a["data_len"]>0 then do; g=dir"/ansdata."gen"."inv"."k; out=charin(g, 1, a["data_len"]); call stream g, "c", "close"; end
  if a["status"]\=="OK" then raise syntax 93.900 array("service" op":" a["msg"])
  return out
/* dev32: the declared slots, and nothing else, within their capacities; an input is read-only */
::class UmiGuestFiles
::method init
  expose sd slots
  use strict arg sd, slots
::method names
  expose slots
  return slots~allIndexes
::method kind
  expose slots
  use strict arg name
  return self~slot(name)["kind"]
::method slot private
  expose slots
  use strict arg name
  if \slots~hasIndex(name) then raise syntax 93.900 array("slot" umiCut(name~string, 64) "is not provisioned")
  return slots[name]
::method size
  expose sd
  use strict arg name
  ignore=self~slot(name)
  n=stream(sd"/"name, "c", "query size"); if \datatype(n, "W") then n=0
  return n
::method read
  expose sd
  use strict arg name
  n=self~size(name); if n=0 then return ""
  d=charin(sd"/"name, 1, n); call stream sd"/"name, "c", "close"
  return d
::method write
  use strict arg name, data
  self~put(name, data~string, "replace")
::method append
  use strict arg name, data
  self~put(name, data~string, "append")
::method put private
  expose sd
  use strict arg name, data, how
  s=self~slot(name)
  if s["kind"]=="INPUT" then raise syntax 93.900 array("slot" name "is an input: read only")
  have=0; if how=="append" then have=self~size(name)
  if have+data~length>s["cap"] then raise syntax 93.900 array("slot" name "holds at most" s["cap"] "bytes:" have+data~length "refused")
  o=.stream~new(sd"/"name); ignore=o~open("write" how); ignore=o~charout(data); ignore=o~close
/* dev32: the job's own lines to the runtime's log slots */
::class UmiGuestLog
::method init
  expose ev er
  use strict arg ev, er
::method event
  expose ev
  use strict arg text
  ev~write(text)
::method error
  expose er
  use strict arg text
  er~write(text)
/* dev32: SAY and .error output into a log slot, a line at a time */
::class UmiRingStream
::method init
  expose ring buf
  use strict arg ring
  buf=""
::method lineout
  expose ring buf
  use arg text=""
  ring~write(buf||text~string); buf=""
  return 0
::method say
  forward message("LINEOUT")
::method charout
  expose ring buf
  use arg text=""
  buf=buf||text~string
  do while buf~pos("0a"x)>0; ring~write(buf~left(buf~pos("0a"x)-1)); buf=buf~substr(buf~pos("0a"x)+1); end
  return 0
::method unknown
  return 0
::requires "UmiHost.cls"
::requires "UmiProvision.cls"
::requires "CryptoForeignRuntimeProvider.cls"
::requires "RuntimeImplementationReference.cls"
