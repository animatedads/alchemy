/* cpp.rex file.cpp [input] - run C++ on the ooRexx interpreter */
parse arg file input
if file = "" then do
  say "usage: rexx cpp.rex file.cpp [input]"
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
result = engine~run(source, input)
if engine~errorOutput \== "" then .error~charOut(engine~errorOutput)
say engine~output
if result~type = "int" then exit result~value
exit 0
cppError:
  say "error:" condition("O")~message
  exit 1
::requires "src/CppInterpreter.cls"
