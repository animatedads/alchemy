/* run_cases.rex CASEDIR PRELUDE [filter] - regression cases for the Rexxmas C++ interpreter.
 * Architecture: Tom Dyer. Interpreter: Muse. This tool: Claude (Fable 5.2), 24 December 2026.
 * Each NAME.cpp (no #include lines) runs with PRELUDE in front; its output must equal NAME.exp. */
parse arg caseDir prelude filter
call SysFileTree caseDir"/*.cpp", "found.", "FO"
names = .array~new
do i = 1 to found.0
  names~append(found.i)
end
names = names~sort
head = readAll(prelude)
good = 0
bad = 0
do path over names
  if filter \= "", pos(filter, path) = 0 then iterate
  want = readAll(left(path, length(path) - 4)".exp")
  got = runOne(head || readAll(path))
  shortName = substr(path, lastpos("/", path) + 1)
  if got == "OK "want then do
    good += 1
    say "ok   " shortName
  end
  else do
    bad += 1
    say "FAIL " shortName "want ["want"] got ["got"]"
  end
end
say good "ok," bad "fail"
exit bad > 0
readAll: procedure
  use arg path
  s = .stream~new(path)
  s~open("read")
  text = s~charin(1, s~chars)
  s~close
  return text
runOne: procedure
  use arg source
  engine = .CppEngine~new
  engine~stepLimit = 100000
  signal on syntax name refused
  engine~run(source)
  return "OK "engine~output
  refused:
  message = condition("O")~message
  if message == .nil then message = condition("O")~errortext
  return "REFUSED "message "(line" condition("O")~position")"
::requires "CppInterpreter.cls"
