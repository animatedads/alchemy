/* clock_check.rex - the calendar clock is the host's to give (v39.6).
   Architecture: Tom Dyer (decision of 29 December 2026). Coding: Claude (Fable 5.2). */
nl = "0a"x; fails = 0
chrono = '#include <chrono>'nl'#include <ctime>'nl'#include <iostream>'nl ,
 'int main(){ using namespace std::chrono; auto t = system_clock::now(); auto s = duration_cast<seconds>(t.time_since_epoch()).count();' ,
 'std::time_t c = system_clock::to_time_t(t); auto b = steady_clock::now();' ,
 'std::cout << s << " " << c << " " << (system_clock::to_time_t(system_clock::from_time_t(86400)) == 86400) << " " << (steady_clock::now() >= b) << " " << (system_clock::now() > t); }'nl
ctime = '#include <ctime>'nl'#include <iostream>'nl'int main(){ std::time_t a; std::time_t b = std::time(&a); std::cout << a << " " << (a == b) << " " << time(nullptr); }'nl
steady = '#include <chrono>'nl'#include <iostream>'nl'int main(){ using namespace std::chrono; auto a = steady_clock::now(); int n = 0; for (int i = 0; i < 50; ++i) n += i; auto d = duration_cast<nanoseconds>(steady_clock::now() - a).count(); std::cout << d; }'nl
e = .CppEngine~new; e~run(chrono, "")
fails += check("default: system_clock counts from 0, as before v39.6", e~output == "0 0 1 1 1" & e~clockMode == "steps")
e = .CppEngine~new; e~run(steady, ""); plain = e~output
e = .CppEngine~new; e~setClock("start", 1798536000 * 1000000000); e~run(steady, "")
fails += check("steady_clock does not move with the calendar clock", e~output == plain & plain > 0)
e~run(chrono, "")
fails += check("start: system_clock begins where the host says", e~output == "1798536000 1798536000 1 1 1")
e~run(ctime, "")
fails += check("start: time() and time(&t) give the seconds", e~output == "1798536000 1 1798536000")
e = .CppEngine~new; e~setClock("start", 1798536000 * 1000000000); e~run(chrono, ""); again = e~output; e~run(chrono, "")
fails += check("start: two runs give the same output", e~output == again)
before = time("T")
e = .CppEngine~new; e~setClock("real"); e~run(chrono, ""); first = e~output; began = e~clockStart; after = time("T")
fails += check("real: the first reading is the time of the host", word(first, 1) >= before - 1 & word(first, 1) <= after + 1)
r = .CppEngine~new; r~setClock("start", began); r~run(chrono, "")
fails += check("real: a replay from clockStart gives the same output", r~output == first)
e = .CppEngine~new
fails += refused("default: time() is refused by name", e, ctime, "no calendar clock")
e = .CppEngine~new; e~setClock("real"); e~setClock("steps")
fails += refused("steps again: time() is refused again", e, ctime, "no calendar clock")
fails += badClock("setClock refuses a start that is not a number", "start", "soon")
fails += badClock("setClock refuses a negative start", "start", -1)
fails += badClock("setClock refuses an unknown mode", "wall", "")
own = '#include <iostream>'nl'long time(long* p){ return 42; }'nl'int main(){ std::cout << time(nullptr); }'nl
e = .CppEngine~new; e~run(own, "")
fails += check("a function time of the program itself is called, not the clock", e~output == "42")
say "clock:" 13 - fails "of 13"
exit fails > 0
check: procedure
  use arg label, ok
  if ok then return 0
  say "FAIL" label; return 1
refused: procedure
  use arg label, engine, source, word
  signal on syntax name said
  engine~run(source, "")
  say "FAIL" label "- it ran:" engine~output; return 1
  said:
    if pos(word, condition("O")~message) > 0 then return 0
    say "FAIL" label "-" condition("O")~message; return 1
badClock: procedure
  use arg label, mode, start
  signal on syntax name no
  .CppEngine~new~setClock(mode, start)
  say "FAIL" label; return 1
  no: return 0
::requires "CppInterpreter.cls"
