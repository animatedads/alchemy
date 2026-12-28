/* crosscheck.rex file.cpp - interpreter vs native compiler witness */
parse arg file
if file = "" then do
  say "usage: rexx crosscheck.rex file.cpp"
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
signal on syntax name ccError
result = engine~run(source, "")
say "interpreter output:" engine~output
if result~type = "int" then say "interpreter return:" result~value
say "native witness: compile with g++ -O2 and compare output/return;"
say "assembly witness: objdump -d the binary and step it on the"
say "Rexxmas asm machine (oorexx_asm_machine) checking registers/flags"
say "against the interpreter write ledger at each source statement."
exit 0
ccError:
  say "interpreter refused:" condition("O")~message
  exit 1
::requires "src/CppInterpreter.cls"
