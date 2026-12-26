/* run_controller_loading.rex - the clear ways to load up a fault
 * controller, each one exercised.
 *
 * Run from this directory:  rexx run_controller_loading.rex
 */
signal on syntax name blewUp
call writeFile "input.txt", ,
  "the quick brown fox jumps over the lazy dog" || "0a"x

say "=== 1. by script file (.ctl) ==="
mgr = .FaultSecurityManager~new(.FaultPlan~new)
ctl = mgr~loadController("controllers/disk_full.ctl")
say "loaded:" ctl~name ctl~status
runner = .FaultRunner~new(mgr)
rc = runner~runFile("transform_file.rex", "input.txt output.txt")
say "rc="rc "output bytes:" readFile("output.txt")~length

say ""
say "=== 2. by bare name (controllers/disk_full.ctl) ==="
mgr = .FaultSecurityManager~new(.FaultPlan~new)
ctl = mgr~loadController("disk_full")
say "loaded:" ctl~name ctl~status
runner = .FaultRunner~new(mgr)
rc = runner~runFile("transform_file.rex", "input.txt output.txt")
say "rc="rc "output bytes:" readFile("output.txt")~length

say ""
say "=== 3. by class, then live commands while it runs ==="
mgr = .FaultSecurityManager~new(.FaultController)
ctl = mgr~controller
say "loaded:" ctl~status
/* Arm a fault from here, raise it at the next matching write.
 * The same call from another thread, or ctl~schedule(ms, command),
 * raises faults arbitrarily during the run. */
say ctl~command("arm stream.write diskFull target output.txt")
runner = .FaultRunner~new(mgr)
rc = runner~runFile("transform_file.rex", "input.txt output.txt")
say "rc="rc "output bytes:" readFile("output.txt")~length ,
    "status:" ctl~status
say ctl~command("disarm")
say ctl~command("status")

say ""
say "=== 4. loading failures are loud, never silent ==="
signal on syntax name loadFailed
mgr~loadController("no_such_controller")
say "ERROR: load should have raised"
exit 1
loadFailed:
  say "raised as it should:" condition("O")~message
  exit 0

blewUp:
  say "SYNTAX:" condition("O")~message
  exit 1

::routine writeFile
  use arg name, data
  s = .stream~new(name)
  s~open("write replace")
  s~charout(data)
  s~close
::routine readFile
  use arg name
  s = .stream~new(name)
  if s~query("exists") = "" then return ""
  s~open("read")
  data = s~charin(1, s~chars)
  s~close
  return data
::requires "../faultinject.cls"
