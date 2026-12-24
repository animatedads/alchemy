/* test_chips.rex - RISC-V, CH32V003, ARM and Thumb, 6502, Z80 and 8051: answers, refusals, stepping back, any memory.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
signal on syntax name broken
.local~passed=0; .local~failed=0
/* the same sum of 1 to 10 on each chip, on each memory, forward and back */
sums=.array~new
sums~append("riscv32| li a0,0 / li a1,10 /l: add a0,a0,a1 / addi a1,a1,-1 / bnez a1,l / ret")
sums~append("armv4t| mov r0,#0 / mov r1,#10 /l: add r0,r0,r1 / subs r1,r1,#1 / bne l / bx lr")
sums~append("armv4t| .thumb /main: movs r0,#0 / movs r1,#10 /l: adds r0,r0,r1 / subs r1,#1 / bne l / bx lr")
sums~append("mos6502| lda #0 / ldx #10 /l: stx $10 / clc / adc $10 / dex / bne l / rts")
sums~append("mcs51| clr a / mov r7,#10 /q: add a,r7 / djnz r7,q / ret")
sums~append("ch32v003| c.li a0,0 / c.li a1,10 /l: c.add a0,a1 / c.addi a1,-1 / c.bnez a1,l / ret")
sums~append("z80| xor a / ld b,10 /q: add a,b / djnz q / ret")
do s over sums
  parse var s chip "|" t
  do mem over "paged sparse cache"~makearray(" ")
    m=.AsmMachines~build(chip,t~makearray("/"),"",mem); marks=.array~of(state(m))
    do while m~step; marks~append(state(m)); if m~status\="READY" then leave; end
    good=(m~status="RETURNED" & m~cpu~resultValue=55); n=m~steps
    do i=n-1 to 0 by -1; m~back; good=good & state(m)==marks[i+1]; end
    do while m~forward; end
    call ok chip "on" mem "memory: 55, back through" n "steps and forward again", good & state(m)==marks[n+1]
  end
end
/* recursion through the stack */
call gives "riscv32"," li a0,10 / call fib / j out /fib: li t0,2 / blt a0,t0,s / addi sp,sp,-12 / sw ra,0(sp) / sw a0,4(sp) / addi a0,a0,-1 / call fib / sw a0,8(sp) / lw a0,4(sp) / addi a0,a0,-2 / call fib / lw t0,8(sp) / add a0,a0,t0 / lw ra,0(sp) / addi sp,sp,12 /s: ret /out: li a7,93 / ecall","EXITED 55"
call gives "armv4t","main: push {r4,lr} / mov r0,#10 / bl fib / pop {r4,pc} /fib: cmp r0,#2 / bxlt lr / push {r4,r5,r6,lr} / mov r4,r0 / sub r0,r4,#1 / bl fib / mov r5,r0 / sub r0,r4,#2 / bl fib / add r0,r0,r5 / pop {r4,r5,r6,pc}",55
call gives "z80"," ld b,6 / call fac / ret /fac: ld a,1 /q: ld c,a / ld a,0 / ld d,b /m: add a,c / dec d / jr nz,m / djnz q / ret",208
/* what each chip is known for */
call gives "riscv32"," li a0,7 / li a1,0 / div a0,a0,a1 / ret",-1,"DIVIDE_BY_ZERO"
call gives "riscv32"," li a0,-7 / li a1,2 / rem a0,a0,a1 / ret",-1
call gives "riscv32"," la a1,w / lw a0,0(a1) / ret /w: .word 0x11223344",x2d("11223344")
call gives "riscv32"," la a1,w / lr.w a0,(a1) / sc.w a2,a0,(a1) / sc.w a0,a0,(a1) / ret /w: .word 5",1
call gives "armv4t"," ldr r1,=w+1 / ldr r0,[r1] / bx lr / .align 2 /w: .word 0x11223344",signed(x2d("44112233"),4),"UNALIGNED"
call gives "mos6502"," sed / sec / lda #$19 / clc / adc #$28 / rts",x2d("47")
call gives "mos6502"," lda #<h / sta $30FF / lda #>h / sta $3000 / jmp ($30FF) /h: lda #7 / rts / org $3000 / ds 1 / org $30FF / ds 2",7,"JMP_PAGE_WRAP"
call gives "z80"," ld a,$15 / add a,$27 / daa / ret",x2d("42")
call gives "z80"," ld hl,s / ld de,t / ld bc,3 / ldir / ld a,(t+2) / ret /s: db 1,2,3 /t: ds 3",3
/* wrong on paper */
call no "riscv32"," add a0,a0,5000 / ret","OUT_OF_RANGE",1
call no "riscv32"," sub a0,a0,4 / ret","NO_SUCH_FORM",1,"register"
call no "riscv32"," lw a0,a1 / ret","NO_SUCH_FORM",1
call no "riscv32"," ld a0,0(a1) / ret","NOT_ON_THIS_CHIP",1,"RV64"
call no "riscv32"," fadd.s f0,f1,f2","NOT_ON_THIS_CHIP",1
call no "riscv32"," adid a0,a0,1","UNKNOWN_INSTRUCTION",1,"ADDI"
call no "armv4t"," mov r0,#257 / bx lr","OUT_OF_RANGE",1,"LDR rX,=257"
call no "armv4t"," movw r0,#1","NOT_ON_THIS_CHIP",1,"ARMv7"
call no "armv4t"," udiv r0,r1,r2","NOT_ON_THIS_CHIP",1
call no "armv4t"," .thumb / addeq r0,r0,r1","NO_SUCH_FORM",2,"condition"
call no "armv4t"," .thumb / push {r8}","NO_SUCH_FORM",2,"R0 to R7"
call no "armv4t"," .thumb / ldr r0,[r1,#3]","OUT_OF_RANGE",2,"multiple"
call no "mos6502"," lda #300","OUT_OF_RANGE",1
call no "mos6502"," stx $1234,y","NO_SUCH_FORM",1
call no "mos6502"," stz $10","NOT_ON_THIS_CHIP",1,"65C02"
call no "mos6502"," bne far / ds 200 /far: rts","OUT_OF_RANGE",1
call no "z80"," ld (hl),(de)","NO_SUCH_FORM",1
call no "z80"," jr far / ds 200 /far: ret","OUT_OF_RANGE",1,"JP"
call no "z80"," rst 5","OUT_OF_RANGE",1
call no "z80"," ld a,(ix+200)","OUT_OF_RANGE",1
call no "z80","l: ret","BAD_LABEL",1
call no "z80"," sll b","NOT_ON_THIS_CHIP",1
/* wrong while running */
call no "riscv32"," add a0,a0,a1 / ret","UNINITIALISED",1
call no "riscv32"," li a1,65538 / lw a0,0(a1) / ret","ADDRESS_ERROR",2
call no "riscv32"," jal f / ret /f: ret","BAD_RETURN",2,"link register"
call no "armv4t","main: bl f / bx lr /f: bx lr","BAD_RETURN",2,"link register"
call no "armv4t"," bne x /x: bx lr","UNDEFINED_FLAG",1
call no "armv4t"," mov r1,#3 / mov r2,#4 / mul r1,r1,r2 / bx lr","UNDEFINED_RESULT",3,"Exchange"
call no "armv4t"," mov r1,#1 / bx r1","ILLEGAL_INSTRUCTION UNMAPPED_ADDRESS",2,,2
call no "mos6502"," adc #1 / rts","UNINITIALISED",1
call no "mos6502"," lda #1 / adc #1 / rts","UNDEFINED_FLAG",2,"C flag"
call no "mos6502"," lda #1 / pha / rts","BAD_RETURN",3,"1 byte(s) more"
call no "mos6502"," lda #1 / brk","BREAKPOINT_TRAP",2
call no "z80"," ld hl,5 / push hl / ret","BAD_RETURN",3,"2 byte(s) more"
call no "z80"," halt","HALTED",1
call no "z80"," in a,(5)","UNINITIALISED",1
call no "z80"," xor a / in a,(5)","NOT_MODELLED",2,"port"
/* output and input go back too */
m=.AsmMachines~build("z80",(" ld c,1 / call 5 / ld e,a / ld c,2 / call 5 / ret")~makearray("/"),"Q")
m~run; o=m~environment~output; do 4; m~back; end
call ok "Z80 echo prints, and steps back", o=="Q" & m~environment~output=="" & m~environment~at("INPUT")==""
/* MOV LR,PC and a jump is a call; the next line checks the way back */
/* a cached ARM instruction must not be used in Thumb state */
m=.AsmMachines~build("armv4t","main: push {lr} / ldr r2,=t+1 / mov lr,pc / bx r2 / pop {pc} / .thumb /t: movs r0,#9 / bx lr"~makearray("/")); m~run
call ok "ARM to Thumb and back", m~cpu~resultValue=9 & m~cpu~at("T")=0
/* RTI, which the vectors cover, and cycles */
m=.AsmMachines~build("mos6502",(" ldx #0 /l: dex / bne l / rts")~makearray("/")); m~run
call ok "6502 cycles: 2+256*2+255*3+2+6", m~cpu~at("CYCLES")=2+512+765+2+6
/* compressed RISC-V and the CH32V003 */
call gives "riscv32"," c.li a0,10 / c.mv a1,a0 /l: c.addi a1,-1 / c.add a0,a1 / c.bnez a1,l / c.jr ra",55
call no "riscv32"," c.lw a6,0(a0)","NO_SUCH_FORM",1,"S0, S1"
call no "riscv32"," c.lw a0,2(a1)","OUT_OF_RANGE",1,"multiple"
call no "riscv32"," c.addi a0,0","OUT_OF_RANGE",1,"0"
call no "riscv32"," c.lui sp,1","NO_SUCH_FORM",1
call gives "ch32v003"," li a0,40 / addi a0,a0,2 / ret",42
call no "ch32v003"," li a6,1 / ret","BAD_OPERAND",1,"X0 to X15"
call no "ch32v003"," mul a0,a0,a1","NOT_ON_THIS_CHIP",1,"M extension"
m=.AsmMachines~build("ch32v003",.array~of(" nop"," ret")); m~memory~poke(0,"13081000"x); m~run
call ok "machine code that names X16 is refused with advice", m~fault~code=="ILLEGAL_INSTRUCTION" & m~fault~hint~pos("ilp32e")>0
call no "ch32v003"," la a0,t / sw a0,0(a0) / ret /t: .word 1","WRITE_READ_ONLY",2
call no "ch32v003"," nop / .org 0x4000 / nop","DOES_NOT_FIT",0,"Flash is 0 to"
call no "ch32v003"," addi sp,sp,-1900 / addi sp,sp,-1900 / ret / .org 0x20000000 /v: .space 64","STACK_OVERFLOW",2,"variables"
call no "ch32v003"," li a0,0x40000000 / lw a0,0(a0)","NOT_MODELLED",2,"device register"
call no "ch32v003"," ecall","NO_HANDLER",1
call gives "ch32v003","l: j l","EXITED 0"
/* the four memories of the 8051 */
call gives "mcs51"," mov a,#0 / mov r7,#10 /l: add a,r7 / djnz r7,l / ret",55
call gives "mcs51"," mov dptr,#t / mov a,#2 / movc a,@a+dptr / ret /t: db 5,6,7",7
call gives "mcs51"," mov r0,#90h / mov @r0,#5 / mov 90h,#9 / mov a,@r0 / ret",5
call gives "mcs51"," mov a,#99h / add a,#1 / da a / ret",0
call gives "mcs51","n data 30h /f bit 20h.3 / setb f / mov n,#7 / jnb f,x / inc n /x: mov a,n / ret",8
call gives "mcs51","c1 equ r7 / mov c1,#high(1234h) / mov a,c1 / ret",18
call gives "mcs51"," mov a,#7 / mov b,#0 / div ab / mov a,#1 / ret",1,"DIVIDE_BY_ZERO"
call gives "mcs51"," setb rs1 / mov a,#1 / ret",1
call gives "mcs51"," lcall f / ret /f: setb rs0 / mov a,#1 / clr rs0 / ret",1,"BANK_ON_STACK"
/* the wrong one, on paper */
call no "mcs51"," mov a,buf / ret / xseg /buf: ds 4","WRONG_SPACE",1,"buf is in XDATA"
call no "mcs51"," mov a,text / ret /text: db 1","WRONG_SPACE",1,"text is in CODE"
call no "mcs51"," iseg /v: ds 1 / cseg / mov a,v / ret","WRONG_SPACE",4,"@R0"
call no "mcs51"," mov a,90h+1 / ret","WRONG_SPACE",1,"no special function register"
call no "mcs51"," dseg /v: ds 1 / cseg / setb v / ret","WRONG_SPACE",4,"bit"
call no "mcs51"," setb 30h.1 / ret","WRONG_SPACE",1,"not bit-addressable"
call no "mcs51"," dseg /v: ds 1 / cseg / ljmp v","WRONG_SPACE",4,"a jump goes to CODE"
call no "mcs51"," dseg / db 5","WRONG_SPACE",2,"nothing loads"
call no "mcs51"," dseg / mov a,#1","WRONG_SPACE",2,"CSEG"
/* the wrong one, while running */
call no "mcs51"," mov dptr,#t / movx a,@dptr / ret /t: db 5","UNMAPPED_ADDRESS",2,"XDATA 0x5, where there is no memory CODE has T at this address: MOVC"
call no "mcs51"," mov dptr,#200h / clr a / movc a,@a+dptr / ret / xseg at 200h /v: ds 1","UNMAPPED_ADDRESS",3,"XDATA has V at this address: MOVX"
call no "mcs51"," mov dptr,#v / movx a,@dptr / ret / xseg /v: ds 1","UNINITIALISED",2,"XDATA 0x0 (V)"
call no "mcs51"," mov a,30h / add a,#1 / ret","UNINITIALISED",2
call no "mcs51"," setb 20h.0 / mov c,20h.1 / ret","UNINITIALISED",2,"0x20.1"
call no "mcs51"," dseg at 8 /v: ds 4 / cseg / lcall f / ret /f: ret","STACK_ON_VARIABLE",4,"variable V"
call no "mcs51"," mov sp,#0FFh / push acc / ret","STACK_OVERFLOW",2,"wraps"
call no "mcs51"," lcall f / ret /f: push acc / ret","BAD_RETURN",4,"1 byte(s) more"
call no "mcs51"," setb ea / setb ex0","NOT_MODELLED",2,"Interrupts"
call no "mcs51"," setb ren /l: jnb ri,l","END_OF_INPUT",2,"--input"
call no "mcs51"," sjmp far / ds 200 /far: ret","OUT_OF_RANGE",1
call no "mcs51"," sub a,#1","NOT_ON_THIS_CHIP",1,"SUBB"
/* four memories go back together, on every kind of memory */
s=.stream~new("examples/hello.a51"); s~open("read"); hello=s~charin(1,s~chars); s~close
do mem over "paged sparse cache"~makearray(" ")
  m=.AsmMachines~build("mcs51",hello,"",mem); marks=.array~of(state(m))
  do while m~step; marks~append(state(m)); if m~status\="READY" then leave; end
  good=(m~status="EXITED" & m~environment~output=="Merry Rexxmas from four memories"||"0A"x); n=m~steps
  do i=n-1 to 0 by -1; m~back; good=good & state(m)==marks[i+1]; end
  do while m~forward; end
  call ok "mcs51 on" mem "memory: prints from four memories, back through" n "steps and forward again", good & state(m)==marks[n+1]
end
m=.AsmMachines~build("mcs51"," mov r3,#5 / mov 4,#6 / ret"~makearray("/")); m~run; p=m~cpu~placeOf("R3")
call ok "why R3 finds the instruction, in IRAM", m~lastChange(p[1],p[2])~line=1 & p[1]~space=="IRAM"
m=.AsmMachines~build("mcs51",(" mov scon,#50h /l: jnb ri,$ / clr ri / mov a,sbuf / mov sbuf,a / cjne a,#'.',l / sjmp $")~makearray("/"),"ab."); m~run
call ok "8051 serial echo", m~environment~output=="ab." & m~status="EXITED"
signal on syntax name fewer
m=.AsmMachine~new(.AsmMachines~newCpu("mcs51"),.PagedMemory~new,.AsmMachines~newEnvironment(.AsmMachines~newCpu("mcs51")))
call ok "one memory is not enough for an 8051", .false
signal afterwards
fewer:
call ok "one memory is not enough for an 8051", faultFrom(condition("O"))~code=="MODULES_DO_NOT_FIT"
afterwards:
signal on syntax name broken
do c over .AsmMachines~chips
  set=.AsmMachines~publishedSet(c); good=.true
  do i over set~instructions; good=good & i~forms~items>0 & i~summary\==""; end
  call ok c "publishes" set~instructions~items "entries, each with a form and a summary", good
end
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0
broken:
  f=faultFrom(condition("O")); say "BROKEN" f~string f~hint "line" sigl
  exit 2
::requires "AsmMachines.cls"
::options digits 45
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
::routine gives
  use arg chip,t,want,note=""
  signal on syntax
  m=.AsmMachines~build(chip,t~makearray("/")); how=m~run(5000)
  v=how
  if how="RETURNED" then v=m~cpu~resultValue
  if how="EXITED" then v=how m~environment~exitCode
  if how="REFUSED" then v=m~fault~string "line" m~fault~line
  good=(v==want)
  if note\=="" then do
    seen=.false; do n over m~notes; if n~code=note then seen=.true; end
    good=good & seen
  end
  call ok chip":" t "->" v", not" want note, good
  return
syntax:
  f=faultFrom(condition("O")); call ok chip":" t "->" f~string "line" f~line, .false
::routine no
  use arg chip,t,codes,line,saying="",orLine=0
  signal on syntax
  m=.AsmMachines~build(chip,t~makearray("/")); how=m~run(1000)
  if how\="REFUSED" then do; call ok chip":" t "was not refused but" how, .false; return; end
  f=m~fault
  signal judge
syntax:
  f=faultFrom(condition("O"))
judge:
  good=wordpos(f~code,codes)>0
  if f~line\=line & orLine=0 then good=.false
  if saying\=="" then if (f~message f~hint)~pos(saying)=0 then good=.false
  call ok chip":" t "->" f~string "|" f~hint "| line" f~line, good
::routine state
  use arg m
  t=m~cpu~pc m~status m~cpu~at("T") m~cpu~at("CYCLES")
  do r over m~cpu~registerNames; t=t m~cpu~at(r)":"m~cpu~at("K."r); end
  do f over m~cpu~flagNames; t=t m~cpu~at(f); end
  do x over m~memories; do r over x~regions; if r~top-r~base<5000 then t=t c2x(x~peek(r~base,r~top-r~base)); end; end
  return t
