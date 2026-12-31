/* pins.rex CHIP ELF [STIMULI] [PIN=VALUE]... - a program's output pins with the clock of each change, as simavr_run.c writes them.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg chip elf stimuli rest
s=.stream~new(elf); s~open("read"); p=.AsmElf~read(s~charin(1,s~chars)); s~close
m=.AsmMachines~machineFor(.AsmMachines~newCpu(p~chip),p,"","paged",10); d=m~devices[1]
if stimuli\="" & stimuli\="-" then do; s=.stream~new(stimuli); s~open("read"); d~addStimuli(s~charin(1,s~chars)); s~close; end
do x over rest~makearray(" "); parse var x a "=" b; d~setRegister(a,b); end
d~watch=.PinLog~new
how=m~run(3000000)
say m~environment~output; say "== pins"
do l over d~watch~lines; say l; end
say "==" m~cpu~at("CYCLES") "clocks" how
::class PinLog
::attribute lines get
::method init; expose lines; lines=.array~new
::method pinMoved; expose lines; use arg pin,old,new,now; lines~append(pin now new)
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
