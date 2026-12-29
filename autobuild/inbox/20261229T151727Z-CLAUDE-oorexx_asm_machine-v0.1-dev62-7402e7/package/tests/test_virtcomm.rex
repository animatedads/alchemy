/* test_virtcomm.rex - virtual commands: a repeated move or fill of x86-64 in one snap, or element by element.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
.local~passed=0; .local~failed=0; nl="0A"x
head="section .data"nl"src: db '0123456789ABCDEF'"nl"dst: times 32 db '.'"nl"section .bss"nl"big: resb 400000"nl"section .text"nl"global _start"nl"_start:"nl"  cld"nl
tail="  mov eax, 60"nl"  xor edi, edi"nl"  syscall"nl
fill=head"  lea rdi, [dst]"nl"  mov al, '*'"nl"  mov ecx, 20"nl"  rep stosb"nl||tail
move=head"  lea rsi, [src]"nl"  lea rdi, [dst+8]"nl"  mov ecx, 2"nl"  rep movsq"nl||tail
over=head"  lea rsi, [src]"nl"  lea rdi, [src+2]"nl"  mov ecx, 12"nl"  rep movsb"nl||tail
down=head"  std"nl"  lea rsi, [src+15]"nl"  lea rdi, [dst+31]"nl"  mov ecx, 16"nl"  rep movsb"nl"  cld"nl||tail
none=head"  lea rdi, [dst]"nl"  mov al, '*'"nl"  xor ecx, ecx"nl"  rep stosb"nl||tail
long=head"  lea rdi, [big]"nl"  mov al, 'x'"nl"  mov ecx, 300000"nl"  rep stosb"nl"  movzx edi, byte [big+299999]"nl"  mov eax, 60"nl"  syscall"nl
out=head"  lea rdi, [dst+24]"nl"  mov al, '*'"nl"  mov ecx, 500000"nl"  rep stosb"nl||tail
keep="  mov rbx, rcx"nl"  mov rdx, rdi"nl"  mov eax, 60"nl"  mov edi, 0"nl"  syscall"nl      /* an end that keeps the count, the place and the flags */
scan=head"  lea rdi, [src]"nl"  mov al, '9'"nl"  mov ecx, 16"nl"  repne scasb"nl||keep
comp=head"  lea rsi, [src]"nl"  lea rdi, [dst]"nl"  mov ecx, 8"nl"  repe cmpsb"nl||keep
same=head"  lea rsi, [src]"nl"  lea rdi, [src]"nl"  mov ecx, 8"nl"  repe cmpsb"nl||keep

call is "the switch is on when nobody sets it",.AsmMachines~build("x86-64",fill)~virtcomm,1
call is "on: a fill of 20 is one step",steps(fill,.true),"8 ********************............"
call is "off: a fill of 20 is 20 steps, with the same result",steps(fill,.false),"27 ********************............"
call is "on: a move of two quadwords",steps(move,.true),"8 ........0123456789ABCDEF........"
call is "off: a move of two quadwords",steps(move,.false),"9 ........0123456789ABCDEF........"
call is "on: a move downwards",steps(down,.true),"10 ................0123456789ABCDEF"
call is "off: a move downwards",steps(down,.false),"25 ................0123456789ABCDEF"
call is "a move onto itself two places on repeats the first two characters, on and off",text(over,.true,"src",16) text(over,.false,"src",16),"01010101010101EF 01010101010101EF"
call is "on: no elements, nothing happens",steps(none,.true),"8 ................................"
call is "off: no elements, nothing happens",steps(none,.false),"8 ................................"
call is "on: 300000 elements in one step",steps(long,.true)~word(1) exitOf(long,.true),"8 120"
call is "off: the instruction stays where it is, and RCX counts down",stays(fill),"same place 19 18 17"
call is "on: one step back takes the whole fill back",undone(fill),"********************............ ................................"
call is "on: a fill that runs out of memory is refused, and nothing of it stays",refused(out,.true),"UNMAPPED_ADDRESS 500000 ................................"
call is "off: the elements before the wrong one are done, as on the chip",refused(out,.false)~word(1) (refused(out,.false)~word(2)<500000) refused(out,.false)~word(3),"UNMAPPED_ADDRESS 1 ........................********"
call is "a scan gives the same on and off",regs(scan,.true),regs(scan,.false)
call is "a scan stops behind what it looks for",regs(scan,.true)~word(1),"RBX=6"
call is "a compare gives the same on and off",regs(comp,.true),regs(comp,.false)
call is "a compare of equal bytes runs to the end, on and off",regs(same,.true)~word(1) regs(same,.false)~word(1),"RBX=0 RBX=0"
call is "off: a scan is one element at a step",(machineSteps(scan,.false)-machineSteps(scan,.true)),9
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure
  use arg what,got,want
  if got==want then .local~passed=.passed+1; else do; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; end
  return
machine: procedure; use arg source,virt; m=.AsmMachines~build("x86-64",source); m~virtcomm=virt; return m
steps: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); return m~steps fromBytes(m~memory~peek(m~program~symbols["dst"],32))
text: procedure; use arg source,virt,label,n; m=machine(source,virt); m~run(900000); return fromBytes(m~memory~peek(m~program~symbols[label],n))
exitOf: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); return m~environment~exitCode
stays: procedure; use arg source; m=machine(source,.false); do 4; m~step; end; at=m~cpu~pc; t=""
  do 3; m~step; if m~cpu~pc\=at then return "moved"; t=t m~cpu~register("RCX")[1]; end; return "same place"t
undone: procedure; use arg source; m=machine(source,.true); do 5; m~step; end; a=fromBytes(m~memory~peek(m~program~symbols["dst"],32)); m~back; return a fromBytes(m~memory~peek(m~program~symbols["dst"],32))
refused: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); if m~fault==.nil then return "no refusal"; return m~fault~code m~cpu~register("RCX")[1] fromBytes(m~memory~peek(m~program~symbols["dst"],32))
regs: procedure; use arg source,virt; m=machine(source,virt); m~run(900000)
  t=""; do r over .array~of("RBX","RDX","RSI"); t=t r"="m~cpu~register(r)[1]; end; do f over m~cpu~flagNames; t=t f"="m~cpu~at(f); end; return t~strip
machineSteps: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); return m~steps
fromBytes: procedure; use arg raw; return raw~left(raw~length%2)

::requires "AsmMachines.cls"
