/* Load actual PT_LOAD bytes via the accepted ooRexx assembly machine. */
parse arg file
s=.stream~new(file)
s~open("read")
parse value s~linein with entry stop resultAddr budget failName failOrdinal
cpu=.AsmMachines~newCpu("x86-64")
p=.AsmProgram~new
do while s~lines>0
  parse value s~linein with vaddr perm hex
  b=x2c(hex)
  p~segments~append(.AsmSegment~new(vaddr,b~length,perm,"ELF",b,copies("1",b~length)))
end
s~close
p~entry=entry; p~entryName="_start"; p~symbols["_start"]=entry
if failName="" then failName="none"
if failOrdinal="" then failOrdinal=0
env=.ApiEnvironment~new(failName,failOrdinal)
mem=.ApiMemory~new; mem~api=env
m=.AsmMachine~new(cpu,mem,env)~load(p)
stops=.directory~new; stops[stop]=1
how=m~run(budget,stops)
sep="09"x
select
  when how="BREAKPOINT" then do
    raw=m~memory~peek(resultAddr,4)
    if raw~right(4)\=="1111" then say "REFUSE"||sep||m~steps||sep||cpu~pc||sep||c2x("OBSERVATION_UNINITIALISED: result bytes not initialised")||sep||c2x(env~callTrace)||sep||env~liveBlocks
    else do
      finalStep=m~steps; finalPC=cpu~pc; finalOut=env~output; calls=env~callTrace; heap=env~heapSnapshot; live=env~liveBlocks
      blocks=.array~new
      do i=1 to env~at("BLOCKS"); blocks~append(env~at("BLOCK."i)); end
      replay=0
      if m~goTo(0) then do
        cleared=1
        do block over blocks
          parse var block base len .
          if len>0 then if mem~peek(base,len)~right(len)\==copies("0",len) then cleared=0
        end
        if cleared & env~callTrace=="" & env~at("BLOCKS")=0 & env~at("NEXT")=env~heapBase then do
          if m~goTo(finalStep) then do
            if env~heapSnapshot==heap & env~callTrace==calls & mem~peek(resultAddr,4)==raw & cpu~pc=finalPC & env~output==finalOut then replay=1
          end
        end
      end
      say "STOP"||sep||finalStep||sep||finalPC||sep||c2x(raw~left(4))||sep||c2x(finalOut)||sep||c2x(calls)||sep||replay||sep||live
    end
  end
  when how="REFUSED" then say "REFUSE"||sep||m~steps||sep||cpu~pc||sep||c2x(m~fault~code":" m~fault~message)||sep||c2x(env~callTrace)||sep||env~liveBlocks
  when how="STEP_LIMIT" then say "LIMIT"||sep||m~steps||sep||cpu~pc||sep||c2x("step budget")
  otherwise say "ERROR"||sep||m~steps||sep||cpu~pc||sep||c2x(how)
end
exit 0
::requires "ApiEnvironment.cls"
::options digits 45
