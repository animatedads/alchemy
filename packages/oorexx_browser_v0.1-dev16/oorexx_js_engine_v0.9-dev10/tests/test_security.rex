/* Rexxmas v0.8 security-manager suite (Tom Dyer's design):
   policy on the dispatch flow -- callMethod, callFunction
   (captured references included) and UNKNOWN -- examined
   against the dispatch registry, self-adjusting by identity,
   with a ledger and an evaluator loop budget. Fatal asserts. */
signal on syntax name testFailed
numeric digits 17
.SecState~setup

call section "no manager: ordinary semantics"
engine = .Rexxmas~new
call checkRun engine, "var miner={mine:function(){return 'mining'}}; var captured=miner.mine; miner.mine()+captured()", "miningmining"

call section "watch: hot method throttled by identity"
manager = .JSSecurityManager~new
manager~watch("mine", 3)
engine~setSecurityManager(manager)
call checkRun engine, "miner.mine()+miner.mine()+miner.mine()", "miningminingmining"
call checkRun engine, "try { miner.mine(); 'ran' } catch(e) { e.name+':'+e.message }", "TypeError:SecurityManager denied mine: 'mine' crossed its call limit of 3 and was throttled by identity"
call checkRun engine, "try { captured(); 'ran' } catch(e) { e.message }", "SecurityManager denied mine: 'mine' crossed its call limit of 3 and was throttled by identity"
call checkRun engine, "miner.mine = function(){return 'renamed'}; miner.mine()", "renamed"
report = manager~report
call assertEq report["throttledFunctions"], 1, "one throttled function"
ledger = manager~ledger
call assertTrue ledger~items >= 2, "ledger recorded adjustment and denial"
call assertEq ledger[1]["event"], "policy-adjustment", "first ledger event is the self-adjustment"
call assertEq ledger[1]["via"], "callMethod", "adjustment arrived via callMethod"

call section "stub action and explicit relaxation"
manager2 = .JSSecurityManager~new
manager2~watch("mine", 1)
manager2~setAction("stub")
engine~setSecurityManager(manager2)
call checkRun engine, "miner.mine = captured; miner.mine()", "mining"
call checkRun engine, "String(miner.mine())+String(captured())", "undefinedundefined"
manager2~resetPolicyAdjustments
manager2~resetCounts
call checkRun engine, "miner.mine()", "mining"
engine~setSecurityManager(.nil)

call section "deny by name catches captured reference"
call checkRun engine, "var vault={secret:function(){return 'opened'}}; var capturedSecret=vault.secret; 'captured'", "captured"
manager3 = .JSSecurityManager~new
manager3~deny("secret")
engine~setSecurityManager(manager3)
call checkRun engine, "try { vault.secret(); 'ran' } catch(e) { e.message }", "SecurityManager denied secret: name 'secret' is denied by policy"
call checkRun engine, "try { capturedSecret(); 'ran' } catch(e) { e.message }", "SecurityManager denied secret: name 'secret' is denied by policy"
engine~setSecurityManager(.nil)
call checkRun engine, "vault.secret()", "opened"

call section "Rexx-side UNKNOWN dispatch is examined"
engine2 = .Rexxmas~new
obj = engine2~eval("({ greet: function(n) { return 'hi ' + n; } })")
manager4 = .JSSecurityManager~new
manager4~watch("greet", 1)
engine2~setSecurityManager(manager4)
call assertEq obj~greet("tom"), "hi tom", "first Rexx-side greet allowed"
signal on syntax name greetDenied
dummy = obj~greet("tom")
raise syntax 93.900 additional ("second Rexx-side greet should have been denied")
greetDenied:
co = condition("O")
signal on syntax name testFailed
call assertTrue pos("SecurityManager denied greet", co["ADDITIONAL"][1]~string) > 0, "UNKNOWN denial names the manager"
call assertEq manager4~ledger[1]["via"], "unknown", "adjustment arrived via UNKNOWN"

call section "loop budget: loops that never dispatch"
manager5 = .JSSecurityManager~new
manager5~setLoopLimit(500)
engine2~setSecurityManager(manager5)
out = engine2~runSafe("while (true) { }")
call assertTrue out["status"] \= "ok", "infinite while stopped"
call assertTrue pos("loop iteration budget of 500", .JSConvert~inspect(out["error"])) > 0, "loop budget named"
call assertEq manager5~report["loopIterations"], 501, "loop ticks counted"
manager5~setLoopLimit(0)
manager5~resetCounts
call checkRun engine2, "var s=0; for (var i=0;i<10;i++) s+=i; s", "45"

call section "total call budget"
manager6 = .JSSecurityManager~new
manager6~setTotalCallLimit(2)
engine2~setSecurityManager(manager6)
call checkRun engine2, "function f(){return 'f'}; f()+f()", "ff"
call checkRun engine2, "try { f(); 'ran' } catch(e) { e.message }", "SecurityManager denied f: total call budget of 2 exhausted"
engine2~setSecurityManager(.nil)

call section "host unknown dispatch is examined"
counter = .Counter~new
engine2~registerHost("counter", counter)
call checkRun engine2, "counter.ping()", "pong"
manager7 = .JSSecurityManager~new
manager7~deny("ping")
engine2~setSecurityManager(manager7)
call checkRun engine2, "try { counter.ping(); 'ran' } catch(e) { e.message }", "SecurityManager denied ping: name 'ping' is denied by policy"
wrapper = engine2~wrapHost(counter)
signal on syntax name pingDenied
dummy = wrapper~ping
raise syntax 93.900 additional ("Rexx-side host ping should have been denied")
pingDenied:
co = condition("O")
signal on syntax name testFailed
call assertTrue pos("SecurityManager denied PING", co["ADDITIONAL"][1]~string) > 0, "host UNKNOWN denial names the manager"

call section "time budget: wall clock, rearmed by resetCounts"
manager8 = .JSSecurityManager~new
manager8~setTimeLimit(0.5)
engine2~setSecurityManager(manager8)
call time "R"
out = engine2~runSafe("var x=0; while (true) { x = x + 1; }")
elapsed = time("E")
call assertTrue out["status"] \= "ok", "runaway loop stopped by time budget"
call assertTrue pos("time budget of 0.5 seconds exhausted", .JSConvert~inspect(out["error"])) > 0, "time budget named"
call assertTrue elapsed < 5, "stopped near the limit, not at an iteration count ("elapsed"s)"
call assertTrue manager8~report["windowElapsedSeconds"] >= 0.5, "report shows elapsed window"
manager8~resetCounts
call checkRun engine2, "var s=0; for (var i=0;i<100;i++) s+=i; s", "4950"
manager8~setTimeLimit(0)
manager8~resetCounts
call checkRun engine2, "var s=0; for (var i=0;i<100;i++) s+=i; s", "4950"
engine2~setSecurityManager(.nil)

say "PASS test_security (" .SecState~count "asserts)"
exit 0

testFailed:
co = condition("O")
say "FAIL test_security:" co["MESSAGE"]
if co~hasIndex("ADDITIONAL") then say "   " co["ADDITIONAL"]~string
exit 1

::routine section
  use strict arg name
  say "--" name
  return

::routine checkRun
  use strict arg engine, source, expected
  out = engine~runSafe(source)
  if out["status"] \= "ok" then do
    raise syntax 93.900 additional ("checkRun failed for: "source" -> "out["error"]~string)
  end
  call assertEq stringify(out["value"]), expected, source
  return

::routine stringify
  use strict arg v
  if v~isA(.JSString) then return v~value
  if v~isA(.JSUndefined) then return "undefined"
  if v~isA(.JSNull) then return "null"
  return .JSConvert~toStringJS(v)

::routine assertEq
  use strict arg actual, expected, label
  .SecState~bump
  if actual \== expected then do
    raise syntax 93.900 additional ("assertEq ["label"]: expected ["expected"] got ["actual"]")
  end
  return

::routine assertTrue
  use strict arg cond, label
  .SecState~bump
  if \cond then do
    raise syntax 93.900 additional ("assertTrue failed ["label"]")
  end
  return

::class SecState public
::method setup class unguarded
  expose count
  count = 0
::method count class unguarded
  expose count
  return count
::method bump class unguarded
  expose count
  count = count + 1
  return count

::class Counter public
::method ping unguarded
  return "pong"

::requires "Rexxmas.cls"
