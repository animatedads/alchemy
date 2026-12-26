/* run_gemnet_faults.rex - Gemini's gemnet.rex, unmodified, under a
 * loaded fault controller.
 *
 * gemnet listens on 15432 and connects to itself from an unguarded
 * worker thread.  The controller is loaded from
 * controllers/gemnet_controller.cls with a scenario argument; the
 * runner marks Socket's methods protected so sends/recvs reach the
 * METHOD checkpoint, and attaches the manager to gemnet's own
 * classes so the worker thread is covered too.
 *
 * Run from this directory (REXX_PATH must find socket.cls):
 *   rexx run_gemnet_faults.rex [scenario]
 * With no argument, every scenario runs in turn.
 */
parse arg only
signal on syntax name blewUp
scenarios = .array~of("none", "bind-fails", "connect-fails", ,
                      "recv-nil", "send-closes")
do scenario over scenarios
  if only \= "", only \= scenario then iterate
  say "=== gemnet, controller scenario:" scenario "==="
  mgr = .FaultSecurityManager~new(.FaultPlan~new)
  ctl = mgr~loadController("controllers/gemnet_controller.cls", ,
                           .nil, .array~of(scenario))
  say "loaded controller:" ctl~name "status:" ctl~status
  runner = .FaultRunner~new(mgr)
  options = .Directory~new
  options~protectClasses = .array~of("SOCKET")
  rc = runner~runFile("gemnet.rex", "", options)
  say "rc="rc "injected="mgr~injectedCount ,
      "attached="runner~lastAttachedCount ,
      "protected="runner~lastProtectedCount
  do entry over mgr~ledger
    if entry~decision \= "pass" then ,
      say "  injected:" entry~kind entry~operation entry~target ,
          "occ="entry~occurrence "->" entry~decision entry~message
  end
  say ""
  call SysSleep 0.3
end
exit 0

blewUp:
  say "SYNTAX:" condition("O")~message
  say "(REXX_PATH must find socket.cls; port 15432 must be free)"
  exit 1
::requires "../faultinject.cls"
