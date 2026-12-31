/* debug_demo.rex - step, rewind, inject: the testing platform.
   Deterministic replay: rewind = rerun to an earlier step.
   Fault injection at a chosen step; dummy API for external calls. */
source = 'int fetch(); int main() { int total = 0;' || -
  ' for (int i = 1; i <= 5; i++) { total += fetch(); }' || -
  ' std::cout << total; return 0; }'

/* dummy API: fetch() returns 10 without any real service */
engine = .CppEngine~new
engine~traceEnabled = 1
engine~registerDummy("fetch", 0, .CppValue~new("int", 10))
engine~run(source)
say "dummy api output:" engine~output "steps:" engine~steps "trace entries:" engine~trace~items

/* step/rewind: rerun stopping at step 12, inspect partial output */
engine2 = .CppEngine~new
engine2~registerDummy("fetch", 0, .CppValue~new("int", 10))
engine2~stepLimit = 12
signal on syntax name stopped
engine2~run(source)
stopped:
say "rewound/stopped at step limit 12, partial output [" || engine2~output || "]"

/* fault injection: dummy API fails */
engine3 = .CppEngine~new
engine3~registerDummy("fetch", 0, "FAIL")
signal on syntax name injected
engine3~run(source)
injected:
say "injected dummy failure:" condition("O")~message

/* fault injection at step: throw inside program, catchable */
source2 = 'int main() { try { int x = 1; std::cout << x; }' || -
  ' catch (...) { std::cout << "caught injected"; } return 0; }'
engine4 = .CppEngine~new
engine4~injectFaultAt(3, "throw")
engine4~run(source2)
say "step fault output:" engine4~output
exit 0
::requires "src/CppInterpreter.cls"
