/* transparency_tests.rex - the harness must not break programs
 * when no fault is armed, and bad rules must load loudly.
 * Categories from Claude's trial of v0.1.0, 26 Dec 2026 (20 checks,
 * all failed on v0.1.0 on r13938 and trunk r14398).  This file is
 * Muse's regression version until Claude's own file arrives.
 * Exit code is the number of failures.
 * Architecture: Tom Dyer.  Tests: Muse (Muse Spark 1.3),
 * categories Claude (Opus 5.6).
 */
parse source . . selfPath
testDir = filespec("P", selfPath)
call directory testDir
failures = 0
checks = 0

/* 1. Real NOTREADY on /dev/full reaches the program, no fault armed */
mgr = .FaultSecurityManager~new(.FaultPlan~new)
runner = .FaultRunner~new(mgr)
src = .array~of( ,
  "signal on notready name nr", ,
  "s = .stream~new('/dev/full')", ,
  "s~open('write')", ,
  "r = s~charout(copies('x', 100000))", ,
  "say 'NO-TRAP'", ,
  "exit 0", ,
  "nr: say 'TRAPPED'", ,
  "exit 3")
rc = runner~runSource("full.rex", src)
call check "dev/full NOTREADY traps under harness, no fault", rc = 3

/* 2. Read-until-NOTREADY loop terminates at EOF */
call writeFile "tt-in.txt", "one" || "0a"x || "two" || "0a"x
src = .array~of( ,
  "signal on notready name done", ,
  "s = .stream~new('tt-in.txt')", ,
  "s~open('read')", ,
  "n = 0", ,
  "do forever", ,
  "  d = s~linein", ,
  "  n = n + 1", ,
  "  if n > 10 then exit 9", ,
  "end", ,
  "done: exit n")
rc = runner~runSource("eof.rex", src)
call check "EOF NOTREADY ends read loop (2 lines then trap)", rc = 2

/* 3. Failed open: native return and state */
src = .array~of( ,
  "s = .stream~new('tt-nope/x.txt')", ,
  "r = s~open('read')", ,
  "if r~left(6) = 'ERROR:' & s~state = 'ERROR' then exit 0", ,
  "exit 1")
rc = runner~runSource("open.rex", src)
call check "failed open returns ERROR and state ERROR", rc = 0

/* 4. Omitted arguments */
src = .array~of( ,
  "s = .stream~new('tt-in.txt')", ,
  "s~open('read')", ,
  "a = s~charin(, 5)", ,
  "s~close", ,
  "s~open('read')", ,
  "b = s~linein(, 1)", ,
  "c = charin('tt-in.txt', , 5)", ,
  "if a = 'one' || '0a'x || 't' & b = 'one' & c = a then exit 0", ,
  "exit 1")
rc = runner~runSource("omitted.rex", src)
call check "charin(,5) linein(,1) BIF charin(name,,5)", rc = 0

/* 5. arrayOut/arrayIn native signatures: (array [, LINES|CHARS]) */
src = .array~of( ,
  "s = .stream~new('tt-out.txt')", ,
  "s~open('write replace')", ,
  "r = s~arrayOut(.array~of('a', 'b', 'c'))", ,
  "s~close", ,
  "s~open('read')", ,
  "lines = s~arrayIn", ,
  "s~close", ,
  "s~open('write replace')", ,
  "r2 = s~arrayOut(.array~of('x', 'y'), 'CHARS')", ,
  "s~close", ,
  "s~open('read')", ,
  "chars = s~arrayIn('CHARS')", ,
  "ok = (r = 0) & (lines~items = 3) & (lines[2] = 'b')", ,
  "ok = ok & (r2 = 0) & (chars~items = 2)", ,
  "ok = ok & (chars[1] = 'x') & (chars[2] = 'y')", ,
  "if ok then exit 0", ,
  "exit 1")
rc = runner~runSource("array.rex", src)
call check "arrayOut/arrayIn LINES and CHARS", rc = 0

/* 6. lines option letters match native */
native = .stream~new("tt-in.txt")
native~open("read")
nativeN = native~lines("N")
nativeC = native~lines("C")
native~close
src = .array~of( ,
  "s = .stream~new('tt-in.txt')", ,
  "s~open('read')", ,
  "say s~lines('N') s~lines('C')", ,
  "exit 0")
mgr2 = .FaultSecurityManager~new(.FaultPlan~new)
s2 = mgr2~streamFor("tt-in.txt")
s2~open("read")
call check "lines('N') matches native", s2~lines("N") = nativeN
call check "lines('C') matches native", s2~lines("C") = nativeC
s2~close

/* 7. Programs returning no result */
src = .array~of("say 'plain exit'", "exit")
rc = runner~runSource("plain.rex", src)
call check "plain exit returns .nil, no 91.999", rc~isNil
src = .array~of("return")
rc = runner~runSource("ret.rex", src)
call check "bare return returns .nil", rc~isNil
src = .array~of("exit 0")
rc = runner~runSource("zero.rex", src)
call check "exit 0 still returns 0", rc = 0

/* 8. status/disarm from another thread while program runs */
ctl = .FaultController~new
mgr3 = .FaultSecurityManager~new(ctl)
runner3 = .FaultRunner~new(mgr3)
ctl~schedule(50, "status")
ctl~schedule(100, "disarm")
ctl~schedule(150, "status")
src = .array~of( ,
  "s = .stream~new('tt-loop.txt')", ,
  "s~open('write replace')", ,
  "do i = 1 to 40", ,
  "  s~lineout('line' i)", ,
  "  call SysSleep 0.01", ,
  "end", ,
  "s~close", ,
  "exit 0")
rc = runner3~runSource("loop.rex", src)
call check "status/disarm during run: no deadlock, rc 0", rc = 0

/* 9. delay fault in one thread does not stall another */
plan = .FaultPlan~new
plan~when("stream.write")~target("tt-slow.txt")~once~fail(.Fault~delay(800))
mgr4 = .FaultSecurityManager~new(plan)
slow = mgr4~streamFor("tt-slow.txt")
slow~open("write replace")
fast = mgr4~streamFor("tt-fast.txt")
fast~open("write replace")
worker = .DelayWorker~new(slow)
started = time("R")
worker~start("go")
call SysSleep 0.05
r = fast~lineout("quick")
elapsed = time("R") - started
call check "delay in one thread, other writes at once", elapsed < 0.5
worker~goWait
slow~close
fast~close

/* 10. Script: words after fail are not dropped */
call writeFile "tt-bad1.ctl", ,
  "when stream.write fail diskFull target tt-out.txt" || "0a"x
call check "script 'fail diskFull target x' raises", ,
  loadFails("tt-bad1.ctl")
/* 11. Misspelt kinds raise, script and plan and arm */
call writeFile "tt-bad2.ctl", ,
  "when stream.wriet fail diskFull" || "0a"x
call check "script misspelt kind raises", loadFails("tt-bad2.ctl")
call check "plan misspelt kind raises", planKindFails()
call check "armNext misspelt kind raises", armKindFails()
/* 12. Nonsense fault for the surface raises at rule creation */
call check "eof on stream.write raises at rule creation", ,
  nonsenseFails()
call check "commandFailure on stream.write raises", ,
  nonsense2Fails()

/* 13. .stream inside ::RESOURCE is not rewritten */
src = .array~of( ,
  "say .resources~note[1]", ,
  "exit 0", ,
  "::resource note", ,
  "the .stream class", ,
  "::END")
rc = runner~runSource("resource.rex", src)
call check "resource program runs, .stream untouched", ,
  rc = 0 & runner~lastRewriteCount = 0

/* 14. State after injected disk-full is ERROR */
plan5 = .FaultPlan~new
plan5~when("stream.write")~target("tt-state.txt")~afterBytes(2) ,
  ~fail(.Fault~diskFull)
mgr5 = .FaultSecurityManager~new(plan5)
s5 = mgr5~streamFor("tt-state.txt")
s5~open("write replace")
before = s5~state
after = stateAfterWrite(s5)
call check "state READY before, ERROR after injected disk-full", ,
  before = "READY" & after = "ERROR"
s5~close

/* 15. Corrupt read at EOF: real NOTREADY still propagates */
plan6 = .FaultPlan~new
plan6~when("stream.read")~target("tt-in.txt")~fail(.Fault~corrupt)
mgr6 = .FaultSecurityManager~new(plan6)
runner6 = .FaultRunner~new(mgr6)
src = .array~of( ,
  "signal on notready name done", ,
  "s = .stream~new('tt-in.txt')", ,
  "s~open('read')", ,
  "n = 0", ,
  "do forever", ,
  "  d = s~linein", ,
  "  n = n + 1", ,
  "  if n > 10 then exit 9", ,
  "end", ,
  "done: exit n")
rc = runner6~runSource("corrupteof.rex", src)
call check "corrupt reads still end with real NOTREADY", rc = 2

say ""
say checks - failures "of" checks "transparency checks passed"
exit failures

check: procedure expose failures checks
  use arg name, ok
  checks = checks + 1
  if ok then say "ok -" name
  else do
    failures = failures + 1
    say "FAIL -" name
  end
  return

writeFile: procedure
  use arg path, content
  s = .stream~new(path)
  s~open("write replace")
  s~charout(content)
  s~close
  return

loadFails: procedure
  use arg path
  signal on syntax name failed
  ctl = .FaultControllerLoader~loadScript(path)
  return .false
  failed: return .true

planKindFails: procedure
  signal on syntax name failed
  plan = .FaultPlan~new
  rule = plan~when("stream.wriet")
  return .false
  failed: return .true

armKindFails: procedure
  signal on syntax name failed
  ctl = .FaultController~new
  ctl~raiseNext("socket.sned", .Fault~socketClosed)
  return .false
  failed: return .true

nonsenseFails: procedure
  signal on syntax name failed
  plan = .FaultPlan~new
  plan~when("stream.write")~fail(.Fault~eof)
  return .false
  failed: return .true

nonsense2Fails: procedure
  signal on syntax name failed
  plan = .FaultPlan~new
  plan~when("stream.write")~fail(.Fault~commandFailure(28))
  return .false
  failed: return .true


stateAfterWrite: procedure
  use arg stream
  signal on notready name trapped
  r = stream~charout("0123456789")
  return stream~state
  trapped: return stream~state

::class DelayWorker
::method init
  expose stream done
  use arg stream
  done = .false
::method go unguarded
  expose stream done
  r = stream~lineout("slow")
  done = .true
::method goWait
  expose done
  do while \done
    call SysSleep 0.01
  end

::requires "../faultinject.cls"
