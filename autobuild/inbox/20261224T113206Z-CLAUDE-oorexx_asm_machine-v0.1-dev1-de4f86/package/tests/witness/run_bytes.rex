/* run_bytes.rex - run raw x86-64 machine code, entry at the first byte: rexx run_bytes.rex FILE
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg file
s=.stream~new(file); s~open("read"); b=s~charin(1,s~chars); s~close
cpu=.AsmMachines~newCpu("x86-64")
p=.AsmProgram~new; base=x2d("401000")
p~segments~append(.AsmSegment~new(base,b~length,"rx",".text",b,copies("1",b~length)))
p~entry=base; p~entryName="entry"; p~symbols["entry"]=base
m=.AsmMachine~new(cpu,.PagedMemory~new,.LinuxEnvironment~new)~load(p)
call time "R"
how=m~run(500000); t=time("E")
if how="REFUSED" then do; say "REFUSED" m~fault~string m~fault~hint; exit 1; end
say m~cpu~resultValue
do n over m~notes; say "note" n~message; end
.stderr~lineout(how "after" m~steps "instructions in" t~format(,2) "s")
exit 0
::requires "AsmMachines.cls"
