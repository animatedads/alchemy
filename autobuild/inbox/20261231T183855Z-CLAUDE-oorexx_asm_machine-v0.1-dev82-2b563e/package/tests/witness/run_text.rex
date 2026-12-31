/* run_text.rex - assemble the text a compiler wrote (-S) with the chip's own assembler, and call one function.
 *   rexx run_text.rex FILE CHIP FUNCTION
 * Prints the function result.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
parse arg file chip start .
signal on syntax name refused
s=.stream~new(file); s~open("read"); text=s~charin(1,s~chars); s~close
cpu=.AsmMachines~newCpu(chip)
p=.AsmMachines~newAssembler(cpu)~assemble(text)
if p~symbols[start]==.nil then do; say "REFUSED there is no label" start; exit 1; end
p~entry=p~symbols[start]; p~entryName=start
m=.AsmMachines~machineFor(cpu,p)
call time "R"
how=m~run(500000); t=time("E")
if how="REFUSED" then do; say "REFUSED" m~fault~string m~fault~hint "line" m~fault~line "after" m~steps; exit 1; end
say cpu~resultValue
.stderr~lineout(how "after" m~steps "instructions in" t~format(,2) "s")
exit 0
refused:
  f=faultFrom(condition("O")); say "REFUSED" f~string f~hint "line" f~line
  exit 1
::requires "AsmMachines.cls"
::options digits 45
