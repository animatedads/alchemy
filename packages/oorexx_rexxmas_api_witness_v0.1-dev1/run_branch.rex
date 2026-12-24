/* Rewind before the second malloc syscall. Change external test policy.
   Execute new instructions from the same machine, not tape forward. */
parse arg file
s=.stream~new(file); s~open("read")
parse value s~linein with entry stop resultAddr budget .
cpu=.AsmMachines~newCpu("x86-64")
p=.AsmProgram~new
do while s~lines>0
  parse value s~linein with vaddr perm hex
  b=x2c(hex)
  p~segments~append(.AsmSegment~new(vaddr,b~length,perm,"ELF",b,copies("1",b~length)))
end
s~close
p~entry=entry; p~entryName="_start"; p~symbols["_start"]=entry
env=.ApiEnvironment~new("none",0)
mem=.ApiMemory~new; mem~api=env
m=.AsmMachine~new(cpu,mem,env)~load(p)
stops=.directory~new; stops[stop]=1
call assert m~run(budget,stops)=="BREAKPOINT","baseline stop"
call assert mem~peek(resultAddr,4)=="0F000000"x||"1111","baseline result 15"
boundary=0
do i=1 to m~steps
  c=m~tapeAt(i)~changes
  do j=1 to c~items by 4
    if c[j]==env & c[j+1]=="ORD.malloc" & c[j+3]==2 then boundary=i-1
  end
end
call assert boundary>0,"found second allocation transaction by tape"
call assert m~goTo(boundary),"rewound to before second allocation"
call assert env~at("ORD.malloc")==1 & env~liveBlocks=1,"first allocation remains live"
call assert pos("malloc 2",env~callTrace)=0,"second allocation removed"
env~set("FAIL.NAME","malloc"); env~set("FAIL.ORDINAL",2)
call assert m~run(budget,stops)=="BREAKPOINT","new execution stopped"
call assert mem~peek(resultAddr,4)=="FEFFFFFF"x||"1111","new result -2"
call assert env~liveBlocks=0,"new path released first allocation"
call assert pos("malloc 2 4 0 1",env~callTrace)>0,"new failure journaled"
say "10 assertions, branch boundary" boundary "new steps" m~steps "trace" env~callTrace
exit 0
::routine assert
  use strict arg ok,msg
  if \ok then do
    say "FAIL" msg
    exit 1
  end
  say "PASS" msg
::requires "ApiEnvironment.cls"
::options digits 45
