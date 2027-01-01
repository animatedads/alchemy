/* test_virtloop.rex - virtual commands, stage 2: a loop that the program writes out itself, in one snap or turn by turn (x86-64).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
.local~passed=0; .local~failed=0; nl="0A"x
head="section .data"nl"src: db '0123456789ABCDEF'"nl"dst: times 32 db '.'"nl"tab: times 16 dd 0"nl"section .bss"nl"raw: resb 64"nl"big: resb 300000"nl"section .text"nl"global _start"nl"_start:"nl
tail="done: mov eax, 60"nl"  xor edi, edi"nl"  syscall"nl
copy=head"  lea rsi, [src]"nl"  lea rdi, [dst]"nl"  mov ecx, 16"nl".f: mov al, [rsi]"nl"  mov [rdi], al"nl"  inc rsi"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
fill=head"  lea rdi, [dst]"nl"  mov ecx, 20"nl".f: mov byte [rdi], '*'"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
freg=head"  lea rdi, [dst]"nl"  mov eax, 0x23232323"nl"  mov ecx, 8"nl".f: mov [rdi], eax"nl"  add rdi, 4"nl"  loop .f"nl||tail
patt=head"  lea rdi, [dst]"nl"  mov ecx, 26"nl".f: mov [rdi], cl"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
wait=head"  mov rcx, 1000000"nl".f: dec rcx"nl"  jnz .f"nl||tail
upto=head"  lea rdi, [tab]"nl"  xor ecx, ecx"nl"  mov eax, 7"nl".f: mov [rdi+rcx*4], eax"nl"  inc ecx"nl"  cmp ecx, 16"nl"  jb .f"nl"  mov ebx, [tab+60]"nl||tail
rev=head"  lea rsi, [src]"nl"  lea rdi, [dst+15]"nl"  mov ecx, 16"nl".f: mov al, [rsi]"nl"  mov [rdi], al"nl"  inc rsi"nl"  dec rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
wide=head"  lea rsi, [src]"nl"  lea rdi, [dst+8]"nl"  mov rcx, 24"nl".f: mov ax, [rsi]"nl"  mov [rdi], ax"nl"  add rsi, 2"nl"  add rdi, 2"nl"  sub rcx, 3"nl"  ja .f"nl||tail
sum=head"  lea rsi, [src]"nl"  mov ecx, 16"nl"  xor ebx, ebx"nl".f: movzx eax, byte [rsi]"nl"  add ebx, eax"nl"  inc rsi"nl"  dec ecx"nl"  jnz .f"nl||tail
over=head"  lea rsi, [src]"nl"  lea rdi, [src+1]"nl"  mov ecx, 12"nl".f: mov al, [rsi]"nl"  mov [rdi], al"nl"  inc rsi"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
out=head"  lea rdi, [dst]"nl"  mov ecx, 900000"nl".f: mov byte [rdi], '*'"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
unset=head"  lea rsi, [rsp-64]"nl"  lea rdi, [dst]"nl"  mov ecx, 16"nl".f: mov al, [rsi]"nl"  mov [rdi], al"nl"  inc rsi"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl||tail
long=head"  lea rdi, [big]"nl"  mov ecx, 300000"nl".f: mov byte [rdi], 'x'"nl"  inc rdi"nl"  dec ecx"nl"  jnz .f"nl"  movzx edi, byte [big+299999]"nl"  mov eax, 60"nl"  syscall"nl
flags=head"  mov rcx, 50"nl".f: sub rcx, 7"nl"  jns .f"nl"  setc bl"nl"  sets bh"nl||tail

call is "on: a copy of 16 bytes, written as a loop, takes few steps",steps(copy,.true),"18 0123456789ABCDEF................"
call is "off: the same copy turn by turn",steps(copy,.false),"102 0123456789ABCDEF................"
call is "on: a fill with a constant",steps(fill,.true),"13 ********************............"
call is "off: a fill with a constant",steps(fill,.false),"85 ********************............"
call is "on: a fill with a register, four bytes at a turn, closed by LOOP",steps(freg,.true),"12 ################################"
call is "off: the same fill",steps(freg,.false),"30 ################################"
call is "a counter that is stored makes the same pattern, on and off",bytes(patt,.true,"dst",26) (bytes(patt,.true,"dst",26)==bytes(patt,.false,"dst",26)),"1A191817161514131211100F0E0D0C0B0A090807060504030201 1"
call is "on: a loop that only counts to a million",machineSteps(wait,.true) regs(wait,.true),"8 RCX=0 RBX=0 OF=0 SF=0 ZF=1 AF=0 PF=1 CF=?"
call is "on: a table filled through a 32-bit index, up to a limit",machineSteps(upto,.true) regs(upto,.true)~word(2),"15 RBX=7"
call is "the table gives the same registers and flags, on and off",regs(upto,.true),regs(upto,.false)
call is "on: a copy that turns the text round",steps(rev,.true),"18 FEDCBA9876543210................"
call is "off: a copy that turns the text round",steps(rev,.false),"102 FEDCBA9876543210................"
call is "on: words, and an end by SUB and JA",steps(wide,.true),"18 ........0123456789ABCDEF........"
call is "off: words, and an end by SUB and JA",steps(wide,.false),"54 ........0123456789ABCDEF........"
call is "a sum needs every turn: the same number of steps on and off",machineSteps(sum,.true) machineSteps(sum,.false) regs(sum,.true)~word(2),"86 86 RBX=930"
call is "a copy onto itself one place on repeats the first character, on and off",text(over,.true,"src",16) text(over,.false,"src",16),"0000000000000DEF 0000000000000DEF"
call is "a fill that runs out of memory ends in the same refusal at the same place, on and off",refused(out,.true),refused(out,.false)
call is "the refusal is the chip's own",refused(out,.true)~word(1),"UNMAPPED_ADDRESS"
call is "a copy of bytes that were never set is stepped, and they stay unset",machineSteps(unset,.true) machineSteps(unset,.false) known(unset,.true),"102 102 0000000000000000"
call is "on: 300000 turns in a few steps",machineSteps(long,.true) exitOf(long,.true),"13 120"
call is "the flags behind a loop are the chip's own",regs(flags,.true),regs(flags,.false)
call is "the step says how many turns it did",turnsOf(copy),"14 turns of this loop in one snap"
call is "one step back takes the whole snap back",undone(copy),"0123456789ABCDE................. 0..............................."
call is "a breakpoint in the loop: every turn is stepped",stopped(copy,.true),"BREAKPOINT 102"
call is "a breakpoint behind the loop does not hinder the snap",stopped(copy,.false),"BREAKPOINT 15"
call is "a watch: every turn is stepped",watching(copy),102
say .passed "passed," .failed "failed"
exit .failed>0

is: procedure
  use arg what,got,want
  if got==want then .local~passed=.passed+1; else do; .local~failed=.failed+1; say "FAILED" what; say "   got " got; say "   want" want; end
  return
machine: procedure; use arg source,virt; m=.AsmMachines~build("x86-64",source); m~virtcomm=virt; return m
steps: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); return m~steps fromBytes(m~memory~peek(m~program~symbols["dst"],32))
text: procedure; use arg source,virt,label,n; m=machine(source,virt); m~run(900000); return fromBytes(m~memory~peek(m~program~symbols[label],n))
bytes: procedure; use arg source,virt,label,n; m=machine(source,virt); m~run(900000); return fromBytes(m~memory~peek(m~program~symbols[label],n))~c2x
known: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); return m~memory~peek(m~program~symbols["dst"],16)~right(16)
exitOf: procedure; use arg source,virt; m=machine(source,virt); m~run(900000); return m~environment~exitCode
machineSteps: procedure; use arg source,virt; m=machine(source,virt); m~run(1900000); return m~steps
regs: procedure; use arg source,virt; m=machine(source,virt); bp=.directory~new; bp[m~program~symbols["done"]]=1; m~run(3900000,bp)
  t=""; do r over .array~of("RCX","RBX"); t=t r"="m~cpu~register(r)[1]; end; do f over m~cpu~flagNames; t=t f"="m~cpu~at(f); end; return t~strip
refused: procedure; use arg source,virt; m=machine(source,virt); m~run(1900000); if m~fault==.nil then return "no refusal"
  return m~fault~code m~fault~address m~cpu~register("RCX")[1] m~cpu~register("RDI")[1] fromBytes(m~memory~peek(m~program~symbols["dst"],32))
turnsOf: procedure; use arg source; m=machine(source,.true); m~run(900000); v=.AsmView~new(m)
  do i=1 to m~steps; s=m~tapeAt(i); if s~turns>0 then do; l=v~stepLine(s); return s~turns substr(l,pos("turns of",l),30); end; end; return "no snap"
undone: procedure; use arg source; m=machine(source,.true); a=""
  do while m~step; if m~tapeAt(m~steps)~turns>0 then leave; end
  a=fromBytes(m~memory~peek(m~program~symbols["dst"],32)); m~back; return a fromBytes(m~memory~peek(m~program~symbols["dst"],32))
stopped: procedure; use arg source,inside; m=machine(source,.true); bp=.directory~new
  if inside then bp[m~program~symbols["_start.f"]+2]=1; else bp[m~program~symbols["done"]]=1
  how=m~run(900000,bp); n=0; do while how=="BREAKPOINT" & inside; n=n+1; how=m~run(900000,bp); end
  if inside then return "BREAKPOINT" m~steps; return how m~steps
watching: procedure; use arg source; m=machine(source,.true); m~watched=.true; m~run(900000); return m~steps
fromBytes: procedure; use arg raw; return raw~left(raw~length%2)

::requires "AsmMachines.cls"
::requires "AsmFrontEnd.cls"
