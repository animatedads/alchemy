/* test_kit.rex - oorexx_gpu_provider_kit 0.1-dev2 on its own (no device needed).
   Architecture: Tom Dyer. Code: Claude (Opus 5.5).
   The lifecycle itself is qualified through its two providers:
   oorexx_gpu_intel (live on AMX) and the Colab provider (emulator). */
signal on syntax name broken
pass = 0
fail = 0
do c over .array~of(.GpuKitConfig, .GpuDetachedProvider, .GpuRequestJournal, .GpuFloat32, .GpuKitLog, .GpuKitFiles)
  if c~module_version == "0.1-dev2" then pass = pass + 1
  else do
    fail = fail + 1
    say "FAIL:" c~id "module_version"
  end
end
cases = .array~of("0.1 cdcccc3d", "1 0000803f", "-2.5 000020c0", "3.4028234663852886E38 ffff7f7f", "1E-45 01000000", "16777217 0000804b", "16777219 0200804b", "-0 00000080", "7E-46 00000000", "8E-46 01000000", "1.000000059604644775390625 0000803f", "1.0000000596046447753906251 0100803f")
do case over cases
  parse var case value expected
  got = .GpuFloat32~encode(value)~c2x~lower
  if got == expected then pass = pass + 1
  else do
    fail = fail + 1
    say "FAIL: encode" value got "expected" expected
  end
  if .GpuFloat32~agrees(value, expected~x2c) then pass = pass + 1
  else do
    fail = fail + 1
    say "FAIL: decode" value
  end
end
/* Liveness: /proc files report size 0, and a positioned charIn reads nothing
   there; until 2026-12-03 every running worker read as dead. A live worker
   must read alive; killed (a zombie until reaped) it must read dead. */
jobDir = "/tmp/kit-live-" || date("S") || time("S")~changeStr(":", "")
.GpuKitFiles~makeTree(jobDir)
/* A stand-in worker shaped like a real one: an ooRexx program with the job
   directory in its arguments. (sh -c 'sleep N' is not: bash execs sleep and
   the job directory vanishes from the command line.) */
.GpuKitFiles~writeLines(jobDir || "/sleeper.rex", .array~of("call SysSleep 20"))
address system "nohup rexx " || jobDir || "/sleeper.rex run " || jobDir || " > /dev/null 2>&1 < /dev/null & echo $! > " || jobDir || "/worker.pid"
call SysSleep 0.5
pid = .GpuKitFiles~firstLine(jobDir || "/worker.pid")
if .GpuKitFiles~workerAlive(pid, jobDir) then pass = pass + 1
else do
  fail = fail + 1
  say "FAIL: a running worker reads as dead"
end
if \.GpuKitFiles~workerAlive(pid, "/tmp/some-other-job") then pass = pass + 1
else do
  fail = fail + 1
  say "FAIL: a reused pid (another job's command line) reads as our worker"
end
address system "kill -KILL" pid
call SysSleep 0.5
if \.GpuKitFiles~workerAlive(pid, jobDir) then pass = pass + 1
else do
  fail = fail + 1
  say "FAIL: a killed worker reads as alive"
end
/* makeTree (0.1-dev2): native, one SysMkDir per level. Absolute and
   relative paths several levels deep, doubled and trailing slashes, an
   existing tree, and a file in the way. */
base = "/tmp/kit-tree-" || date("S") || time("S")~changeStr(":", "")
deep = base || "/a/b//c/d/"
.GpuKitFiles~makeTree(deep)
if SysIsFileDirectory(base || "/a/b/c/d") then pass = pass + 1
else do
  fail = fail + 1
  say "FAIL: makeTree absolute four levels"
end
.GpuKitFiles~makeTree(deep)
pass = pass + 1   /* an existing tree is not an error: we got here */
here = directory()
call directory base
.GpuKitFiles~makeTree("./r1/r2/r3")
call directory here
if SysIsFileDirectory(base || "/r1/r2/r3") then pass = pass + 1
else do
  fail = fail + 1
  say "FAIL: makeTree relative three levels"
end
.GpuKitFiles~writeLines(base || "/blocker", .array~of("a file, not a directory"))
refused = 0
signal on syntax name treeRefused
.GpuKitFiles~makeTree(base || "/blocker/x/y")
signal on syntax name broken
treeChecked:
if refused then pass = pass + 1
else do
  fail = fail + 1
  say "FAIL: makeTree through a file did not raise"
end
call SysFileTree base || "/*", "all.", "BSO"
if all.0 == 8 then pass = pass + 1   /* a a/b a/b/c a/b/c/d r1 r1/r2 r1/r2/r3 blocker; nothing under blocker */
else do
  fail = fail + 1
  say "FAIL: makeTree made" all.0 "entries, expected 8"
end
config = .GpuKitConfig~new("", "/tmp/kit-test-" || date("S") || time("S"))
if config~value("STATE_DIR")~left(14) == "/tmp/kit-test-" then pass = pass + 1
else fail = fail + 1
say "RESULT" pass "PASS," fail "FAIL"
if fail > 0 then exit 1
exit 0
treeRefused:
  text = condition("O")["MESSAGE"]
  refused = (text~pos("cannot create directory" base || "/blocker (SysMkDir") > 0)
  if \refused then say "FAIL: makeTree raised" text
  signal on syntax name broken
  signal treeChecked
broken:
  say "test_kit: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  exit 3
::requires "GpuProviderKit.cls"
