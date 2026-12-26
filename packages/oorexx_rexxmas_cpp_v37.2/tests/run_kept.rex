/* run_kept.rex DIR [filter] - whole programs with the compilers' answer beside them.
 * Architecture: Tom Dyer. This tool: Claude (Fable 5.2), 24 December 2026.
 * NAME.cpp with NAME.cpp.expected. The answer is in one of two forms:
 *   the witness form  RETURN<tab>status<tab>hex of output<tab>   or   REFUSE<tab>...
 *   plain text: the output itself, or a line that starts "undefined:" (must be refused).
 * The interpreter is the CppInterpreter.cls that REXX_PATH finds first. */
parse arg dir filter
call SysFileTree dir"/*.cpp", "found.", "FO"
names = .array~new
do i = 1 to found.0
  names~append(found.i)
end
counts = .directory~new
do path over names~sort
  if filter \= "", pos(filter, path) = 0 then iterate
  if \SysFileExists(path".expected") then iterate
  want = readAll(path".expected")
  mustRefuse = 0
  if left(want, 7) = "RETURN" || "09"x then do
    parse var want . "09"x . "09"x hexOutput "09"x .
    want = x2c(hexOutput)
  end
  else if left(want, 7) = "REFUSE" || "09"x then mustRefuse = 1
  else if left(want, 10) = "undefined:" then mustRefuse = 1
  got = runOne(readAll(path))
  shortName = substr(path, lastpos("/", path) + 1)
  answered = (left(got, 3) = "OK ")
  select
    when mustRefuse, \answered then verdict = "NAMED"
    when mustRefuse then verdict = "MISSED"
    when got == "OK "want then verdict = "AGREE"
    when answered, strip(substr(got, 4), "T", "0a"x) == strip(want, "T", "0a"x) then verdict = "AGREE"
    when answered then verdict = "WRONG"
    otherwise verdict = "REFUSED"
  end
  if \counts~hasIndex(verdict) then counts[verdict] = 0
  counts[verdict] += 1
  if wordpos(verdict, "AGREE NAMED") = 0 then say verdict shortName "want ["want"] got ["got"]"
end
summary = ""
do verdict over counts~allIndexes~sort
  summary = summary verdict counts[verdict]
end
say "TOTAL" summary
bad = 0
do verdict over counts~allIndexes
  if wordpos(verdict, "AGREE NAMED") = 0 then bad += counts[verdict]
end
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
  engine~stepLimit = 200000
  signal on syntax name refused
  engine~run(source)
  return "OK "engine~output
  refused:
  message = condition("O")~message
  if message == .nil then message = condition("O")~errortext
  return "REFUSED "message
::requires "CppInterpreter.cls"
