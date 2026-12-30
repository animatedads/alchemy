/* unit_umislots.rex -- a µMI generation's provision: injected libraries, file slots and log slots (dev32).
   Architecture: Tom Dyer (15 Dec 2026: injection of specially compiled external libraries; "in the emulator we will
   use normal libraries to load"; the log and file slots).  Slot and log layouts: ChatGPT's µMI dev20 and dev21.
   Coding: Claude (Opus 5.5), 15 Dec 2026.
   The "specially compiled" library here is an ordinary one: ooRexx's own librxmath.so, copied under a name that
   exists nowhere else (libumimath.so), so a package that loads it can only have loaded the injected copy. */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
base=value("TMPDIR",,"ENVIRONMENT"); if base=="" then base="/tmp"
if work=="" then work=base"/grid-emu.umislots."SysQueryProcess("PID")
call SysMkDir work
dir=work"/umi"
/* the library to inject, from the interpreter's own folder */
/* dev33: found beside the interpreter's own librexx (ldd), not by a guessed layout: the Autobuild host's ooRexx keeps its
   libraries elsewhere than this host's (dev32 failed there on ../lib) */
src=value("GRID_RXMATH",,"ENVIRONMENT")
if src=="" then src=gridRxmath()
lib=work"/libumimath.so"
if src=="" | \SysFileExists(src) then do; say "FAIL the interpreter's librxmath.so was not found (ldd of rexx)"; exit 1; end
address system "cp '"src"' '"lib"'"
bytes=charin(lib, 1, stream(lib, "c", "query size")); call stream lib, "c", "close"
libSha=umiSha(bytes)

/* the provision: refused before anything starts when a library is not what it is said to be */
p=.UmiProvision~new
call check refusedBy("p~library('umimath', lib, copies('0', 64))", "does not match"), "a library whose file is not the SHA-256 given is not injected"
call check refusedBy("p~library('um/math', lib, libSha)", "is not 1-249"), "a library name with a '/' is refused (ChatGPT: exact name, no directory search)"
p~library("umimath", lib, libSha)
p~input("rates", "1.5")
p~work("scratch", 100)
p~output("result", 64)
call check refusedBy("p~work('rates', 10)", "declared twice"), "a slot declared twice is refused"
call check refusedBy("p~output('big', 16777217)", "capacity"), "a slot over 16 MiB is refused"
q=.UmiProvision~new; do i=1 to 64; q~work("w"i, 1); end
call check refusedBy("q~work('w65', 1)", "more than 64 writable"), "at most 64 writable slots (ChatGPT dev20)"

h=.UmiHost~new("MI1.u1", dir, 16)
h~provide(p)
g=h~start
call check SysFileExists(dir"/lib."g"/libumimath.so") & SysFileExists(dir"/provision."g), "generation" g": the library and the manifest are installed before the guest starts"
pkg="::requires 'umimath' LIBRARY"||"0a"x|| ,
    "::routine root public"||"0a"x||"  use arg a"||"0a"x||"  return RxCalcSqrt(a, 6)"||"0a"x
sha=h~load(pkg)
r=h~run(sha, "root", "J1.P1", 1, 1, "16", 5000)
call check r~ok & r~output=4, "the injected library loads and runs: RxCalcSqrt(16) =" r~output "("r~string")"

work2="::routine slots public"||"0a"x|| ,
  "  use arg a"||"0a"x|| ,
  "  rate=.umifiles~read('rates')"||"0a"x|| ,
  "  .umifiles~write('scratch', 'abc')"||"0a"x|| ,
  "  .umifiles~append('scratch', 'def')"||"0a"x|| ,
  "  .umifiles~write('result', a*rate .umifiles~read('scratch'))"||"0a"x|| ,
  "  say 'slots done for' a"||"0a"x|| ,
  "  return .umifiles~size('scratch')"||"0a"x|| ,
  "::routine poke public"||"0a"x||"  use arg a"||"0a"x||"  parse var a name data"||"0a"x||"  .umifiles~write(name, data)"||"0a"x||"  return 'written'"||"0a"x|| ,
  "::routine peek public"||"0a"x||"  use arg name"||"0a"x||"  return .umifiles~read(name)"||"0a"x|| ,
  "::routine bypass public"||"0a"x||"  use arg f"||"0a"x||"  call charout f, copies('x', 100); call charout f"||"0a"x||"  return 'bypassed'"||"0a"x|| ,
  "::routine chatter public"||"0a"x||"  do i=1 to 2000; say 'line' right(i, 5, 0) copies('.', 8); end"||"0a"x||"  return i"||"0a"x|| ,
  "::routine last public"||"0a"x||"  say 'before the end'"||"0a"x||"  call SysSleep 30"||"0a"x||"  return 'late'"||"0a"x|| ,
  "::routine oops public"||"0a"x||"  .umilog~event('about to fail')"||"0a"x||"  return 1/0"||"0a"x
s2=h~load(work2)
r=h~run(s2, "slots", "J1.P1", 2, 1, "10", 5000)
call check r~ok & r~output==6 & h~collect("result")=="15.0 abcdef", "an input read, a work slot written and appended, an output collected by the parent:" h~collect("result")
call check h~logs~at("JobOutput")["text"]~pos("slots done for 10")>0, "what the job says goes to its JobOutput log slot"
call check h~logs~at("RuntimeEvents")["text"]~pos("RUN slots J1.P1 step 2")>0, "the runtime's own events go to RuntimeEvents"
r=runPoke(h, s2, "rates", "9")
call check r~status=="REXX_ERROR" & r~msg~pos("read only")>0, "an input slot is read only ("r~msg")"
r=runPoke(h, s2, "scratch", copies("y", 101))
call check r~status=="REXX_ERROR" & r~msg~pos("at most 100")>0, "a work slot holds no more than its capacity ("r~msg")"
r=runPoke(h, s2, "etc", "x")
call check r~status=="REXX_ERROR" & r~msg~pos("not provisioned")>0, "a slot that was not declared does not exist ("r~msg")"
call check h~logs~at("JobErrors")["text"]~pos("not provisioned")>0, "the error is in the attempt's JobErrors log slot"
r=h~run(s2, "oops", "J1.P1", 4, 1, "", 5000)
lg=h~logs
call check r~status=="REXX_ERROR" & lg["RuntimeErrors"]["text"]~pos("in oops J1.P1 step 4")>0 & lg["RuntimeEvents"]["text"]~pos("about to fail")>0, "a Rexx error reaches RuntimeErrors; .umilog~event reaches RuntimeEvents"
call check refusedBy("h~collect('scratch')", "not an output slot"), "the parent collects output slots only"
r=h~run(s2, "chatter", "J1.P1", 5, 1, "", 10000)
jo=h~logs~at("JobOutput")
call check r~ok & jo["lost"]>0 & jo["text"]~length==16384 & jo["text"]~right(20)=="line 02000 ........"||"0a"x, "a log slot is a 16 KiB ring: the last 16384 bytes kept, oldest lost ("jo["total"] "written," jo["lost"] "lost)"

/* from outside: the guest dies with its log slots full of what it said, and the parent reads them */
g=h~gen
t=.Killer~new; t~kill(h~pid, 0.5)
r=h~run(s2, "last", "J1.P1", 6, 1, "", 10000)
call check r~status=="CRASHED" & h~gen==g+1, "the guest killed mid-RUN: CRASHED, generation" h~gen
kl=h~logs(g)
call check kl~isA(.directory), "the dead generation's log slots were kept"
if kl~isA(.directory) then call check kl["JobOutput"]["text"]~pos("before the end")>0, "the dead generation's JobOutput, read by the parent from outside: what it said before it died"
/* every generation is given its provision fresh: inputs again, work slots empty */
s2=h~load(work2)
r=h~run(s2, "peek", "J1.P1", 7, 1, "scratch", 5000)
r2=h~run(s2, "peek", "J1.P1", 7, 2, "rates", 5000)
call check r~ok & r~output=="" & r2~output=="1.5", "generation" h~gen": the work slot is empty again, the input is there again"

/* a library not given to this generation: refused at LOAD, whether it exists elsewhere on the host or not */
r=loadMsg(h, "::requires 'rxmath' LIBRARY"||"0a"x||"::routine x public"||"0a"x||"  return 1"||"0a"x)
call check r~pos("rxmath is not injected")>0, "a package needing a library the host has but this generation was not given: refused ("r")"
h2=.UmiHost~new("MI1.u2", work"/umi2", 16)
g2=h2~start
r=loadMsg(h2, pkg)
call check r~pos("umimath is not injected")>0, "the same package in a µMI given nothing: refused ("r")"
h2~stop

/* hostile output: a guest writes its output slot past the API, past the capacity; the parent refuses and restarts */
g=h~gen
r=h~run(s2, "bypass", "J1.P1", 8, 1, dir"/slot."g"/result", 5000)
call check r~ok & refusedBy("h~collect('result')", "more than 64") & h~gen==g+1, "an output slot over its capacity is a breach: refused, the guest restarted (generation" h~gen")"
/* hostile log slot: torn, it is reported, never trusted.  dev60: first wait for the new generation's guest to have
   made its log rings (umi-guest.rex creates them, "write replace", as it boots, after start returns): tampered with
   before that, the guest's own fresh header replaced the torn one (seen once, 19 Dec 2026, in the full suite) */
g=h~gen
do 100 while h~logs~at("RuntimeErrors")["torn"]\=="" | h~logs~at("JobErrors")["torn"]\==""; call SysSleep 0.1; end
call charout dir"/log."g".RuntimeErrors", "v=1 total=00012", 1; call charout dir"/log."g".RuntimeErrors"
call check h~logs~at("RuntimeErrors")["torn"]=="header unreadable", "a log slot with a header the parent cannot parse is reported torn, not read"
address system "truncate -s 100 '"dir"/log."g".JobErrors'"
call check h~logs~at("JobErrors")["torn"]~pos("size 100")>0, "a log slot of the wrong size is reported torn"
h~stop
/* a pool's µMIs, one provision for the MI (Tom Dyer: one shared image per MI) */
pl=.UmiPool~new("MI9", 2, work"/pool"); pl~provide(p)
r=loadMsg(pl~host(2), pkg)
call check r=="loaded", "a pool's µMI is given the pool's provision: the package needing umimath loads ("r")"
pl~stop
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

gridRxmath: procedure          /* librxmath.so in the folder ldd gives for the interpreter's librexx */
  rexx=value("GRID_REXX",,"ENVIRONMENT"); if rexx=="" then rexx="rexx"
  address system "ldd ""$(readlink -f ""$(command -v '"rexx"')"")"" 2>/dev/null | sed -n 's/.*librexx\.so[^ ]* => \([^ ]*\) .*/\1/p' | head -1" with output stem l.
  if l.0=0 then return ""
  return filespec("L", l.1)"librxmath.so"
check:
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
refusedBy:
  signal on syntax name refusedOk
  interpret "ignore=" arg(1)
  return .false
refusedOk:
  m=condition("O")~additional; if m~isA(.array) then m=m[1]
  return m~string~pos(arg(2))>0
runPoke:
  pk=value("PK"); if \datatype(pk, "W") then pk=0
  pk+=1
  return h~run(s2, "poke", "J1.P1", 3, pk, arg(3) arg(4), 5000)
loadMsg: procedure
  use arg host, text
  signal on syntax name loadFailed
  ignore=host~load(text)
  return "loaded"
loadFailed:
  m=condition("O")~additional; if m~isA(.array) then m=m[1]
  return m~string
::class Killer
::method kill
  use strict arg pid, after
  reply
  call SysSleep after
  ignore=SysKill(-pid, 9); ignore=SysKill(pid, 9)
::requires "UmiHost.cls"
::requires "UmiProvision.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
