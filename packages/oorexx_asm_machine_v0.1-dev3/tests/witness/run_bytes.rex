/* run_bytes.rex - run raw machine code, entry at its first byte.
 *   rexx run_bytes.rex FILE [CHIP] [ADDRESS] [EXTRA_BYTES]     address in hex; extra zeroed bytes behind the code
 * Prints the function result: 32 bits, or 16 bits on the 8-bit chips.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg file chip base extra
if chip="" then chip="x86-64"
if base="" then base="401000"
if extra="" then extra=0
s=.stream~new(file); s~open("read"); b=s~charin(1,s~chars); s~close
thumb=(chip="thumb")
cpu=.AsmMachines~newCpu(chip); base=x2d(base); perm="rx"
if extra>0 then do; b=b||copies("00"x,extra); perm="rwx"; end      /* 8-bit code keeps its variables in the same block */
p=.AsmProgram~new
p~segments~append(.AsmSegment~new(base,b~length,perm,".text",b,copies("1",b~length),cpu~spaces[1]~strip))
p~entry=base+thumb; p~entryName="entry"; p~symbols["entry"]=base
m=.AsmMachine~new(cpu,.AsmMachines~newMemories(cpu),.AsmMachines~newEnvironment(cpu))~load(p)
if cpu~isA(.Mcs51) then m~memoryNamed("XDATA")~map(0,65536,"rw","external memory")
call time "R"
how=m~run(500000); t=time("E")
if how="REFUSED" then do; say "REFUSED" m~fault~string m~fault~hint "after" m~steps; exit 1; end
select
  when cpu~isA(.Mos6502) then say cpu~need("A")+256*cpu~need("X")
  when cpu~isA(.Mcs51) then say c2d(m~environment~output~reverse)      /* firmware: sent through the serial port */
  when cpu~isA(.Z80) then say cpu~need("D")*256+cpu~need("E")
  otherwise say cpu~resultValue
end
do n over m~notes; say "note" n~message; end
c=cpu~at("CYCLES")
if c==.nil then c=""
else c="," c "cycles"
.stderr~lineout(how "after" m~steps "instructions"c "in" t~format(,2) "s")
exit 0
::requires "AsmMachines.cls"
::options digits 45
