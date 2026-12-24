parse arg file
s=.stream~new(file); s~open("read")
parse value s~linein with entry stop resultAddr budget
script=s~linein
branchScript=s~linein
cpu=.AsmMachines~newCpu("x86-64")
p=.AsmProgram~new
do while s~lines>0
  parse value s~linein with vaddr perm hex
  b=x2c(hex)
  p~segments~append(.AsmSegment~new(vaddr,b~length,perm,"ELF",b,copies("1",b~length)))
end
s~close
p~entry=entry; p~entryName="_start"; p~symbols["_start"]=entry
env=.IoEnvironment~new(script)
mem=.ApiMemory~new; mem~api=env
m=.AsmMachine~new(cpu,mem,env)~load(p)
initial=env~ioSnapshot
stops=.directory~new; stops[stop]=1
how=m~run(budget,stops)
sep="09"x
if how=="BREAKPOINT" then do
  raw=mem~peek(resultAddr,4)
  if raw~right(4)\=="1111" then do
    say "REFUSE"||sep||m~steps||sep||cpu~pc||sep||c2x("OBSERVATION_UNINITIALISED")||sep||c2x(env~ioTrace)||sep||c2x(env~at("V.FILE.output"))||sep||c2x(env~at("V.TX"))
    exit 0
  end
  finalStep=m~steps; finalPC=cpu~pc; final=env~ioSnapshot
  trace=env~ioTrace; outFile=env~at("V.FILE.output"); tx=env~at("V.TX")
  clock=env~at("V.CLOCK"); live=env~at("V.OPEN"); err=c2d(mem~peek(env~errnoAddr,4)~left(4)~reverse)
  rewind=0
  if m~goTo(0) then if env~ioSnapshot==initial then if m~goTo(finalStep) then if env~ioSnapshot==final & mem~peek(resultAddr,4)==raw & cpu~pc==finalPC then rewind=1
  say "STOP"||sep||finalStep||sep||finalPC||sep||c2x(raw~left(4))||sep||c2x(trace)||sep||c2x(outFile)||sep||c2x(tx)||sep||clock||sep||live||sep||err||sep||rewind
  if branchScript\=="" then do
    /* Locate the first write transaction using actual journal changes. */
    boundary=-1
    do i=1 to m~steps
      c=m~tapeAt(i)~changes
      do j=1 to c~items by 4
        if c[j]==env & c[j+1]=="IO.ORD.write" & c[j+3]==1 then boundary=i-1
      end
    end
    if boundary<0 then do; say "BRANCH_ERROR no boundary"; exit 1; end
    if \m~goTo(boundary) then do; say "BRANCH_ERROR rewind"; exit 1; end
    priorOutput=env~at("V.FILE.output")
    priorTrace=env~ioTrace
    env~set("V.SCRIPT",env~validateScript(branchScript))
    how=m~run(budget,stops)
    r=mem~peek(resultAddr,4)
    say "BRANCH"||sep||boundary||sep||how||sep||c2x(r~left(4))||sep||r~right(4)||sep||c2x(priorOutput)||sep||c2x(priorTrace)||sep||c2x(env~at("V.FILE.output"))||sep||env~at("V.OPEN")||sep||c2x(env~ioTrace)
  end
end
else if how=="REFUSED" then say "REFUSE"||sep||m~steps||sep||cpu~pc||sep||c2x(m~fault~code":" m~fault~message)||sep||c2x(env~ioTrace)||sep||c2x(env~at("V.FILE.output"))||sep||c2x(env~at("V.TX"))
else say "ERROR"||sep||m~steps||sep||cpu~pc||sep||c2x(how)
exit 0
::requires "IoEnvironment.cls"
::options digits 45
