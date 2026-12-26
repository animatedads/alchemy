engine = .CppEngine~new
engine~run('int main() { int shared = 0;' || -
  ' std::thread a([&shared]() { shared += 1; });' || -
  ' std::thread b([&shared]() { shared += 1; }); a.join(); b.join();' || -
  ' std::atomic<int> safe = 0;' || -
  ' std::thread c([&safe]() { safe += 1; });' || -
  ' std::thread d([&safe]() { safe += 1; }); c.join(); d.join();' || -
  ' std::cout << shared << " " << safe; return 0; }')
say "output:" engine~output
do race over engine~raceReport
  say "DATA RACE on" race["where"] "written by" race["writers"] "threads"
end
do entry over engine~writeLedger
  say " step" entry["step"] entry["writer"] "wrote" entry["where"] entry["old"] "->" entry["new"]
end
::requires "src/CppInterpreter.cls"
