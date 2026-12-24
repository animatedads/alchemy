/* bench_check.rex - Cornerman Bench surface check (REQ-00014901).
   Program with a class, a vector and an exception. Run to the
   end; for every step, stop there twice and compare line,
   variables and writeLedger. Then one failed allocation and
   one changed value. */
source = 'struct Box { int v; Box(int n) { v = n; } ~Box() { std::cout << "d"; } };' || "0a"x || -
  'int main() {' || "0a"x || -
  '  Box b(40);' || "0a"x || -
  '  std::vector<int> v;' || "0a"x || -
  '  v.push_back(1); v.push_back(2);' || "0a"x || -
  '  int total = b.v;' || "0a"x || -
  '  int* heap = (int*)malloc(8);' || "0a"x || -
  '  if (heap == nullptr) total += 100;' || "0a"x || -
  '  try { total += v[0] + v[1]; throw 7; }' || "0a"x || -
  '  catch (int e) { total -= e; }' || "0a"x || -
  '  std::cout << total;' || "0a"x || -
  '  return 0;' || "0a"x || -
  '}'
full = .CppEngine~new
full~run(source)
say "full run output [" || full~output || "] steps" full~steps
totalSteps = full~steps
mismatches = 0
do mode = 1 to 3
do step = 1 to totalSteps
  first = stopAt(source, step, mode)
  second = stopAt(source, step, mode)
  if first \= second then do
    mismatches += 1
    say "MISMATCH step" step
    say " first:" first
    say " second:" second
  end
end
end
say "stop-twice every step, 3 modes (plain, alloc-fail, value-change):" totalSteps "steps," mismatches "mismatches"

/* failed allocation: new throws bad_alloc, malloc returns null */
allocSource = 'struct P { int v; P() { v = 1; } }; int main() {' || -
  ' try { P* p = new P(); std::cout << p->v; }' || -
  ' catch (std::bad_alloc& e) { std::cout << "badalloc"; }' || -
  ' int* q = (int*)malloc(16);' || -
  ' if (q == nullptr) std::cout << " null"; else std::cout << " ptr";' || -
  ' return 0; }'
e1 = .CppEngine~new
e1~injectAllocFailure(1)
e1~run(allocSource)
say "alloc fail 1 (new): [" || e1~output || "]"
e2 = .CppEngine~new
e2~injectAllocFailure(2)
e2~run(allocSource)
say "alloc fail 2 (malloc): [" || e2~output || "]"

/* changed value by hand, and refusals by name */
changeSource = 'int main() {' || "0a"x || '  int x = 1;' || "0a"x || -
  '  x = x + 1;' || "0a"x || '  std::cout << x;' || "0a"x || '  return 0; }'
probe = .CppEngine~new
probe~run(changeSource)
say "change probe output [" || probe~output || "] steps" probe~steps
e3 = .CppEngine~new
e3~injectValueChange(2, "main", "x", 40)
e3~run(changeSource)
say "value change x=40 before step 2: [" || e3~output || "]"
do entry over e3~writeLedger
  if entry["origin"] = "outside" then ,
    say " ledger outside entry: step" entry["step"] "line" entry["line"] entry["where"] entry["old"] "->" entry["new"]
end
call expectRefusal "change not-live variable", changeSource, 3, "main", "nope", 1
call expectRefusal "change does-not-fit", changeSource, 3, "main", "x", 9999999999
call expectRefusal "change not-live function", changeSource, 3, "nope", "x", 1

/* refusal gives code, line, sentence separately */
e4 = .CppEngine~new
signal on syntax name refused
e4~run('int main() {' || "0a"x || '  int x = 1;' || "0a"x || '  return x / 0;' || "0a"x || '}')
say "FAIL refusal not raised"
exit 1
refused:
say "refusal code" e4~lastRefusal["code"] "line" e4~lastRefusal["line"] "message" e4~lastRefusal["message"]
if mismatches > 0 then exit 1
exit 0

::routine stopAt
  use strict arg source, step, mode
  engine = .CppEngine~new
  if mode = 2 then engine~injectAllocFailure(1)
  if mode = 3 then engine~injectValueChange(10, "main", "total", 1)
  engine~stopAtStep = step
  engine~run(source)
  if \engine~stopped then return "NOT STOPPED"
  snap = engine~snapshot
  text = "step" snap["step"] "line" snap["line"] "fn" snap["function"] "out[" || snap["output"] || "]"
  do frame over snap["frames"]
    text ||= " frame:" frame["function"]
    do var over frame["variables"]
      text ||= " " var["name"] ":" var["type"] "=" var["value"] "/" var["initialized"]
      do field over var["fields"]
        text ||= "." field["name"] "=" field["value"]
      end
    end
  end
  do entry over snap["writeLedger"]
    text ||= " ledger:" entry["id"] "@" entry["step"] "L" entry["line"] entry["writer"] entry["where"] entry["old"] "->" entry["new"] entry["origin"]
  end
  return text

::routine expectRefusal
  use strict arg label, source, step, fn, var, value
  engine = .CppEngine~new
  engine~injectValueChange(step, fn, var, value)
  signal on syntax name gotRefusal
  engine~run(source)
  signal off syntax
  say "FAIL" label "not refused"
  return
  gotRefusal:
    say label "refused:" engine~lastRefusal["code"] "-" engine~lastRefusal["message"]
    return

::requires "src/CppInterpreter.cls"
