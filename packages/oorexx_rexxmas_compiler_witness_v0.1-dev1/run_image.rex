/* Load actual PT_LOAD bytes via the accepted ooRexx assembly machine. */
parse arg file
s=.stream~new(file)
s~open("read")
parse value s~linein with entry stop resultAddr budget
cpu=.AsmMachines~newCpu("x86-64")
p=.AsmProgram~new
do while s~lines>0
  parse value s~linein with vaddr perm hex
  b=x2c(hex)
  p~segments~append(.AsmSegment~new(vaddr,b~length,perm,"ELF",b,copies("1",b~length)))
end
s~close
p~entry=entry; p~entryName="_start"; p~symbols["_start"]=entry
m=.AsmMachine~new(cpu,.PagedMemory~new,.LinuxEnvironment~new)~load(p)
stops=.directory~new; stops[stop]=1
how=m~run(budget,stops)
sep="09"x
select
  when how="BREAKPOINT" then do
    raw=m~memory~peek(resultAddr,4)
    if raw~right(4)\=="1111" then say "ERROR"||sep||m~steps||sep||cpu~pc||sep||c2x("result bytes not initialised")
    else say "STOP"||sep||m~steps||sep||cpu~pc||sep||c2x(raw~left(4))||sep||c2x(m~environment~output)
  end
  when how="REFUSED" then say "REFUSE"||sep||m~steps||sep||cpu~pc||sep||c2x(m~fault~code":" m~fault~message)
  when how="STEP_LIMIT" then say "LIMIT"||sep||m~steps||sep||cpu~pc||sep||c2x("step budget")
  otherwise say "ERROR"||sep||m~steps||sep||cpu~pc||sep||c2x(how)
end
exit 0
::requires "AsmMachines.cls"
::options digits 45
