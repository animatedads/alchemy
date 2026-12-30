/* unit_umi_native.rex WORK -- the parent MI's UmiNativeHost against ChatGPT's genuine native ooRexx guest
   (rexxos_micro_mi dev39, native commissioning transport v1), no QEMU (dev34).
   Architecture: Tom Dyer (15 Dec 2026: "spawn the uMI running the uMI environment when testing, no qemu").
   Native guest and wire format: ChatGPT.  Coding: Claude (Opus 5.5), 15 Dec 2026.
   GRID_UMI_NATIVE names native-emulator.elf (SHA-256 88927528...).  The hostile-response checks use small fake
   guests (shell scripts) given their own SHA-256 through GRID_UMI_NATIVE_SHA: what a hijacked child could write. */
parse arg work .
pass=0; fail=0
call gridInstallCrypto
if work=="" then work=value("TMPDIR",,"ENVIRONMENT")"/grid-emu.umin."SysQueryProcess("PID")
call SysMkDir work
elf=value("GRID_UMI_NATIVE",,"ENVIRONMENT")

/* no fallback: a binary that is not the pinned one is never run */
call value "GRID_UMI_NATIVE", work"/fake.sh", "ENVIRONMENT"; call charout work"/fake.sh", "#!/bin/sh"||"0a"x; call charout work"/fake.sh"
.UmiNativeHost~forget
call check refusedBy(".UmiNativeHost~new('N0.u1', work'/n0', 16)", "not run"), "an executable that is not the pinned dev37 native-emulator.elf is never run, and the stand-in is not used instead"
call value "GRID_UMI_NATIVE", elf, "ENVIRONMENT"; .UmiNativeHost~forget

h=.UmiNativeHost~new("N1.u1", work"/n1", 16)
g=h~start
call check h~backend~pos("889275288f41eb59")>0, "backend:" h~backend
src="0a"x"::routine work public"||"0a"x||"  use arg a, job, step"||"0a"x||"  say 'hello from' job"||"0a"x||"  return job':'step':'reverse(a)"||"0a"x|| ,
  "::routine fail public"||"0a"x||"  return 1/0"||"0a"x|| ,
  "::routine spin public"||"0a"x||"  do forever; end"||"0a"x|| ,
  "::routine json public"||"0a"x||"  use arg a"||"0a"x||"  j=.json~new; return j~fromJSON(a)~items"||"0a"x||"::requires 'json.cls'"||"0a"x
/* dev68: stopped in its first moments, before this parent has read the child's number: nothing may live on */
ended=0; do n=1 to 16
  z=.UmiNativeHost~new("Z."n, work"/z"n, 16); ignore=z~start; m=.Message~new(z, "run", "I", z~load(src), "spin", "J1.P1", 1, 1, "", 60000); m~start
  call SysSleep n*4/1000; z~stop; r=m~result; if r~status=="STOPPED" then ended+=1
end
call SysSleep 0.3; address system "pgrep -fc -- '"work"/[z]'" with output stem left. error stem e.
call check ended=16 & left.1=0, "stopped at sixteen early moments: each STOPPED ("ended"), none lives on ("left.1")"
mark=.stream~new(work"/mark"); mark~open("write replace"); mark~charout("x")
z=.UmiNativeHost~new("Z.f", work"/zf", 16); ignore=z~start; m=.Message~new(z, "run", "I", z~load(src), "spin", "J1.P1", 1, 1, "", 60000); m~start; call SysSleep 0.5
address system "for p in $(pgrep -f -- '"work"/[z]f'); do ls -l /proc/$p/fd; done; true" with output stem fds. error stem e.; z~stop; ignore=m~result; held=0; seen=0
do i=1 to fds.0; if fds.i~pos(work"/mark")>0 then held+=1; if fds.i~pos("->")>0 then seen+=1; end; mark~close
call check seen>0 & held=0, "a child holds none of this parent's open files ("seen "of its own)"
sha=h~load(src)
r=h~run(sha, "work", "J1.P1", 7, 1, "abc", 5000)
call check r~ok & r~output=="J1.P1:7:cba" & r~digest==umiSha("J1.P1:7:cba"), "genuine native ooRexx runs the entry routine; result with the parent's own digest ("r~string")"
call check h~logs~at("JobOutput")["text"]=="hello from J1.P1"||"0a"x, "what the job says is its JobOutput (the child's stdout)"
r=h~run(sha, "fail", "J1.P1", 8, 1, "", 5000)
call check r~status=="REXX_ERROR" & r~code=="42.3", "a Rexx error in the native guest: REXX_ERROR" r~code "("r~msg")"
r=h~run(sha, "json", "J1.P1", 9, 1, "[1,2,3]", 5000)
call check r~ok & r~output==3, "the native personality's json.cls works (3 items)"
r=h~run(sha, "spin", "J1.P1", 10, 1, "", 1500)
call check r~status=="DEADLINE" & h~gen==g+1, "a native job that never ends: DEADLINE, its process group killed by the parent, generation" h~gen
r=h~run(sha, "work", "J1.P1", 10, 2, "x", 5000)
call check r~status=="REFUSED" & r~msg~pos("not loaded")>0, "a new generation holds nothing: loaded again before it runs"
r=h~run(h~load(src), "work", "J1.P1", 10, 3, "x", 5000, "", .EchoService~new)
call check r~status=="REFUSED" & r~msg~pos("no service exchange")>0, "a run that needs the MI's services is refused: transport v1 has no service exchange"

/* dev70: one frame of 14 MiB each way */
big="0a"x"::routine len public"||"0a"x||"  use arg a; return copies('0123456789abcdef', a~length/4)"||"0a"x||"/*"copies("x", 9000000)"*/"||"0a"x
r=h~run(h~load(big), "len", "J1.P1", 10, 4, copies("a", 3000000), 15000)
call check r~ok & r~output==copies("0123456789abcdef", 750000), "a program of 9 MB and an argument of 3 MB, a result of 12 MB:" r~status r~output~length r~msg

/* slots: ChatGPT's names, read-only inputs, work, approved outputs, absent outputs */
p=.UmiProvision~new; p~input("input/data", "abc"); p~work("work/temp", 64); p~output("output/result", 64); p~output("output/absent", 64)
h~provide(p)
s2="0a"x"::routine slots public"||"0a"x||"  use arg a"||"0a"x||"  x=.umifiles~read('input/data')"||"0a"x|| ,
  "  .umifiles~write('work/temp', x||a)"||"0a"x||"  .umifiles~append('work/temp', '!')"||"0a"x|| ,
  "  .umifiles~write('output/result', .umifiles~read('work/temp'))"||"0a"x||"  return .umifiles~size('work/temp')"||"0a"x|| ,
  "::routine poke public"||"0a"x||"  use arg a"||"0a"x||"  parse var a name data"||"0a"x||"  .umifiles~write(name, data)"||"0a"x||"  return 'written'"||"0a"x
k=h~load(s2)
r=h~run(k, "slots", "J1.P1", 11, 1, "XYZ", 5000)
call check r~ok & r~output==7 & h~collect("output/result")=="abcXYZ!" & h~collect("output/absent")=="", "an input read, a work slot written and appended, an output collected, an absent output empty:" h~collect("output/result")
r=h~run(k, "poke", "J1.P1", 12, 1, "input/data X", 5000)
call check r~status=="REXX_ERROR" & r~msg~pos("refused the write")>0, "an input slot is read-only in the native guest ("r~msg")"
r=h~run(k, "poke", "J1.P1", 12, 2, "elsewhere X", 5000)
call check r~status=="REXX_ERROR" & r~msg~pos("refused the write")>0, "a name that was not provisioned cannot be written ("r~msg")"
r=h~run(k, "poke", "J1.P1", 12, 3, "output/result" copies("y", 65), 5000)
call check r~status=="REXX_ERROR", "an output slot takes no more than its capacity ("r~msg")"
q=.UmiProvision~new; q~library("umimath", work"/fake.sh", umiSha(charin(work"/fake.sh", 1, stream(work"/fake.sh", "c", "query size")))); call stream work"/fake.sh", "c", "close"
h~provide(q)
r=h~run(h~load(s2), "slots", "J1.P1", 13, 1, "", 5000)
call check r~status=="REFUSED" & r~msg~pos("injects no libraries")>0, "a provision with libraries is refused: transport v1 injects none"
h~provide(p)

/* a pool of six native µMIs, Tom Dyer's UmiJobs, 27 items */
call value "GRID_UMI_GUEST", "native", "ENVIRONMENT"
jobs=.UmiJobs~new(.nil, "T1")
pl=.UmiPool~new("MI7", 6, work"/pool")
jobs~uMI(pl)
item="0a"x"::routine chunk public"||"0a"x||"  use arg a"||"0a"x||"  return a*a"||"0a"x
do n=1 to 27; ignore=jobs~addEntry(item, "chunk", n); end
t0=time("E"); jobs~start
do until jobs~completed = .true; jobs~wait; end
res=jobs~results; ok=(res~items==27)
do n=1 to 27; if res[n]\=n*n then ok=.false; end
call check ok & pl~host(1)~isA(.UmiNativeHost), "27 items on a pool of six native µMIs (GRID_UMI_GUEST=native), each result the routine's, in" format(time("E")-t0,,1)"s"
pl~stop

/* hostile children: what a hijacked guest could write; each refused, never trusted */
call fake work, "crash", "#!/bin/sh"||"0a"x||"cat >/dev/null; echo 'fault' >&2; exit 22"
r=fakeRun(work, "crash")
call check r~status=="CRASHED" & r~msg~pos("exited 22")>0, "a child that exits 22 is CRASHED, whatever it wrote ("r~msg")"
call fake work, "magic", "#!/bin/sh"||"0a"x||"cat >/dev/null; printf 'UMIOUTXX'; head -c 56 /dev/zero"
r=fakeRun(work, "magic")
call check r~status=="REFUSED" & r~msg~pos("magic")>0, "a response with another magic is refused ("r~msg")"
call fake work, "ident", "#!/bin/sh"||"0a"x||"cat >/dev/null; printf 'UMIOUT01\001\000\000\000\000\000\000\000\077\000\000\000\000\000\000\000'; head -c 40 /dev/zero"
r=fakeRun(work, "ident")
call check r~status=="REFUSED" & r~msg~pos("awaited")>0, "a response for another invocation is refused ("r~msg")"
call fake work, "trail", "#!/bin/sh"||"0a"x||"cat >/dev/null; printf 'UMIOUT01\001\000\000\000\000\000\000\000\001\000\000\000\000\000\000\000'; head -c 40 /dev/zero; printf 'extra'"
r=fakeRun(work, "trail")
call check r~status=="REFUSED" & r~msg~pos("after its last output")>0, "a response with bytes after its end is refused ("r~msg")"
call fake work, "short", "#!/bin/sh"||"0a"x||"cat >/dev/null; printf 'UMIOUT01'"
r=fakeRun(work, "short")
call check r~status=="REFUSED" & r~msg~pos("shorter than its header")>0, "a torn response is refused ("r~msg")"
call fake work, "long", "#!/bin/sh"||"0a"x||"cat >/dev/null; printf 'UMIOUT01\001\000\000\000\000\000\000\000\001\000\000\000\000\000\000\000\000\000\000\000\000\000\000\000\377\377\377\000'; head -c 28 /dev/zero"
r=fakeRun(work, "long")
call check r~status=="REFUSED" & r~msg~pos("longer than the transport allows")>0, "a response declaring a 16 MiB result is refused before any read of it ("r~msg")"
address system "chmod -R u+w '"work"'; rm -rf -- '"work"'"
say "RESULT pass="pass "fail="fail
exit (fail>0)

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
fake: procedure
  use arg work, n, text
  f=work"/fake-"n".sh"; call SysFileDelete f
  call charout f, text||"0a"x; call charout f
  address system "chmod 755 '"f"'"
  return
fakeRun: procedure expose elf      /* one invocation against a fake child, given its own SHA-256 */
  use arg work, n
  f=work"/fake-"n".sh"
  b=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
  call value "GRID_UMI_NATIVE", f, "ENVIRONMENT"; call value "GRID_UMI_NATIVE_SHA", umiSha(b), "ENVIRONMENT"
  .UmiNativeHost~forget
  x=.UmiNativeHost~new("F."n, work"/f-"n, 16); ignore=x~start
  r=x~run(x~load("return 1"), "work", "J9.P1", 1, 1, "", 5000)
  call value "GRID_UMI_NATIVE", elf, "ENVIRONMENT"; call value "GRID_UMI_NATIVE_SHA", "", "ENVIRONMENT"
  .UmiNativeHost~forget
  return r
::class EchoService
::method umiOps
  return "ECHO"
::method umiService
  use strict arg op, data
  return data
::requires "UmiNativeHost.cls"
::requires "UmiProvision.cls"
::requires "UmiJobs.cls"
::requires "GridEmulator.cls"
