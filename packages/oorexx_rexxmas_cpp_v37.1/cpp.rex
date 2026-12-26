/* cpp.rex [--ile | --aix] file.cpp [input] - run C++ on the ooRexx interpreter; --ile: as ILE C++ of IBM i defines things; --aix: as IBM Open XL C/C++ for AIX does */
parse arg file input
ile = 0; aix = 0; if file = "--ile" | file = "--aix" then do; ile = file = "--ile"; aix = file = "--aix"; parse var input file input; end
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
if ile then engine~dialect = .CppDialectIle~new
if aix then engine~dialect = .CppDialectOpenXlAix~new
signal on syntax name cppError
result = engine~run(source, input)
if engine~errorOutput \== "" then .error~charOut(engine~errorOutput)
say engine~output
if result~type = "int" then exit result~value
exit 0
cppError:
  say "error:" condition("O")~message
  exit 1
::requires "src/CppDialectIle.cls"
::requires "src/CppDialectOpenXlAix.cls"
