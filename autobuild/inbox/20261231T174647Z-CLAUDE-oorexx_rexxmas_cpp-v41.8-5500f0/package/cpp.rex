/* cpp.rex [--clock real|NANOSECONDS] file.cpp [input] - run C++ on the ooRexx interpreter */
parse arg file input
clock = ""
if file == "--clock" then parse var input clock file input          /* --clock real, or --clock NANOSECONDS since 1970: the calendar clock the host gives the program */
if file = "" then do
  say "usage: rexx cpp.rex [--clock real|NANOSECONDS] file.cpp [input]"
  exit 2
end
stream = .Stream~new(file)
lines = stream~makeArray("LINE")
stream~close
source = ""
do line over lines
  source ||= line || "0a"x
end
engine = .CppEngine~new
signal on syntax name cppError
if clock \== "" then do
  if clock == "real" then engine~setClock("real"); else engine~setClock("start", clock)
end
made = engine~run(source, input)
if engine~errorOutput \== "" then .error~charOut(engine~errorOutput)
say engine~output
if made~type = "int" then exit made~value
exit 0
cppError:
  say "error:" condition("O")~message
  exit 1
::requires "src/CppInterpreter.cls"
