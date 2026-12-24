/* test_programs.rex - SSE on x86-64, ELF files, the kept refusal, freezing and thawing.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
signal on syntax name broken
.local~passed=0; .local~failed=0
data=" / section .data / align 16 /v: dd 1,2,3,4 /d: dq 0x3FF8000000000000,0x4004000000000000 /m: dd 0x1F00 /z: dq 0 / section .bss / align 16 /u: resb 32"
/* SSE */
call x86 " movsd xmm0,[d] / addsd xmm0,[d+8] / cvttsd2si eax,xmm0 / ret",4
call x86 " movapd xmm0,[d] / mulpd xmm0,xmm0 / haltme: / unpckhpd xmm0,xmm0 / cvtsd2si eax,xmm0 / ret",6
call x86 " movdqa xmm1,[v] / pshufd xmm2,xmm1,0x1B / paddd xmm1,xmm2 / movd eax,xmm1 / ret",5
call x86 " pxor xmm7,xmm7 / movq rax,xmm7 / ret",0
call x86 " pcmpeqd xmm7,xmm7 / pmovmskb eax,xmm7 / ret",65535
call x86 " movsd xmm0,[d] / cmpltsd xmm0,[d+8] / movmskpd eax,xmm0 / and eax,1 / ret",1
call x86 " cvtsi2sd xmm0,dword [v+8] / sqrtsd xmm0,xmm0 / mulsd xmm0,xmm0 / ucomisd xmm0,[z] / seta al / movzx eax,al / ret",1
call x86 " stmxcsr [m] / mov eax,[m] / ret",8064
call x86 " movd xmm0,[u] / movd [u+16],xmm0 / mov eax,1 / ret",1
call refuse " movd eax,xmm3 / test eax,eax / jz x /x: ret","UNINITIALISED",3,"XMM3"
call refuse " movsd xmm0,[d] / ucomisd xmm0,xmm3 / ja x /x: ret","UNINITIALISED",3,"XMM3"
call refuse " movaps xmm0,[v+4] / ret","ADDRESS_ERROR",1,"MOVUPS"
call refuse " addps xmm0,[v+4] / ret","ADDRESS_ERROR",1,"multiple of 16"
call refuse " ldmxcsr [m] / movsd xmm0,[d] / divsd xmm0,[z] / ret","UNMASKED",0,""
call refuse " mov dword [m],0x1D80 / ldmxcsr [m] / movsd xmm0,[d] / divsd xmm0,[z] / ret","FLOATING_POINT",4,"division by zero"
call refuse " haddps xmm0,xmm1","NOT_ON_THIS_CHIP",1,"SSE3"
call refuse " rcpss xmm0,xmm1","NOT_ON_THIS_CHIP",1,"differs between processors"
call refuse " addsd xmm0,xmm16","BAD_OPERAND",1,"XMM15"
call refuse " addsd xmm0,ymm1","NOT_ON_THIS_CHIP",1,"AVX"
call refuse " addsd xmm0,eax","SIZE_MISMATCH",1,"xmm2/m64"
call refuse " cvtsi2sd xmm0,[v]","SIZE_UNKNOWN",1,"DWORD"
/* the arithmetic itself: bits in, bits out, flags raised */
f=.AsmFloat~new
do t over .array~of("add 3FB999999999999A 3FC999999999999A 0 3FD3333333333334 32","add 3FB999999999999A 3FC999999999999A 3 3FD3333333333333 32","divide 3FF0000000000000 4008000000000000 0 3FD5555555555555 32",-
    "divide 3FF0000000000000 0 0 7FF0000000000000 4","multiply 7FEFFFFFFFFFFFFF 4000000000000000 0 7FF0000000000000 40","multiply 7FEFFFFFFFFFFFFF 4000000000000000 3 7FEFFFFFFFFFFFFF 40",-
    "multiply 0010000000000000 3FE0000000000001 0 0008000000000000 48","subtract 7FF0000000000000 7FF0000000000000 0 FFF8000000000000 1","subtract 3FF0000000000000 3FF0000000000000 1 8000000000000000 0",-
    "maximum 0000000000000000 8000000000000000 0 8000000000000000 0","add 0000000000000001 0000000000000001 0 0000000000000002 2")
  parse var t op a b mode want flags
  f~begin(8064+8192*mode); v=f~send(op,x2d(a),x2d(b),8)
  call ok op a b "->" d2x(v,16) f~flags, d2x(v,16)=want & f~flags=flags
end
call ok "square root of 2", d2x(f~squareRoot(x2d("4000000000000000"),8))="3FF6A09E667F3BCD"
call ok "0.1 is shown as 0.1", floatText(x2d("3FB999999999999A"),8)=0.1 & floatText(x2d("40490FDB"),4)="3.1415927"
/* a refusal stays readable */
m=build(" mov eax,1 / mov ebx,2 / div ecx / ret"); m~run; r=m~lastRefusal
call ok "the refusal is kept", r~code=="UNINITIALISED" & r~step=3 & r==m~fault
m~goTo(1)
call ok "and after moving away", m~fault==.nil & m~lastRefusal==r
m~goTo(2); m~step
call ok "going on refuses again at the same step", m~status=="REFUSED" & m~lastRefusal~step=3
/* ELF, built here byte by byte */
code="B82A000000C3"x||"B807000000C3"x; x64=elf(62,8,.false,x2d("400000"),code,.array~of("_start",0,"seven",6),7)
p=.AsmElf~read(x64)
call ok "ELF: chip, entry, segment, padding, names", p~chip="x86-64" & p~entry=x2d("400000") & p~startsProcess & p~segments[1]~size=code~length+7 & p~segments[1]~perm="rx" & p~symbols["seven"]=x2d("400006")
m=.AsmMachines~machineFor(.AsmMachines~newCpu("x86-64"),.AsmElf~read(x64,"seven")); m~run
call ok "ELF: one function", m~status=="RETURNED" & m~cpu~resultValue=7
m68=elf(4,4,.true,4096,"702A4E75"x,.array~of("_start",0),0); m=.AsmMachines~machineFor(.AsmMachines~newCpu("m68000"),.AsmElf~read(m68)); m~run
call ok "ELF: high byte first, MC68000", m~status=="RETURNED" & m~cpu~resultValue=42
call elfNo "not an ELF file","text","BAD_ELF"
call elfNo "cut short",x64~left(70),"BAD_ELF","outside the file"
call elfNo "the segment is missing",x64~left(121),"BAD_ELF","outside the file"
call elfNo "another chip",x64~overlay("B700"x,19),"UNKNOWN_CHIP","AArch64"
call elfNo "an object file",x64~overlay("0100"x,17),"NOT_LINKED","object file"
call elfNo "dynamic",x64~overlay("02"x,65),"NOT_LINKED","shared libraries"
call elfNo "thread-local storage",x64~overlay("07"x,65),"NOT_MODELLED","--entry"
call elfNo "a terabyte of memory",x64~overlay("0000000000010000"x,105),"DOES_NOT_FIT","16777216"
call elfNo "more in the file than in memory",x64~overlay("0100000000000000"x,105),"BAD_ELF","only 1 in memory"
call elfNo "an offset that wraps round",x64~overlay("F0FFFFFFFFFFFFFF"x,73),"BAD_ELF","outside the file"
call elfNo "the entry is nowhere",x64~overlay("0000500000000000"x,25),"BAD_ELF","not in an executable segment"
call elfNo "the entry is data",x64~overlay("06"x,69),"BAD_ELF","not in an executable segment"
call elfNo "65535 program headers",x64~overlay("FFFF"x,57),"BAD_ELF","128"
call elfNo "sections outside",x64~overlay("00000001"x,41),"BAD_ELF","section headers"
call elfNo "no such function",x64,"UNDEFINED_LABEL","seven","eight"
/* freeze and thaw on every chip, in the middle of a call */
s=.AsmState~new
progs=.array~new
progs~append("x86-64|main: mov ecx,5 / call f / ret /f: movsd xmm1,[k] / mov eax,0 /l: add eax,ecx / dec ecx / jnz l / ret / section .data /k: dq 0x3FF0000000000000")
progs~append("m68000| moveq #5,d1 / bsr f / rts /f: moveq #0,d0 /l: add.l d1,d0 / subq.l #1,d1 / bne l / rts")
progs~append("riscv32| mv s0,ra / li a1,5 / call f / mv ra,s0 / ret /f: li a0,0 /l: add a0,a0,a1 / addi a1,a1,-1 / bnez a1,l / ret")
progs~append("ch32v003| mv t2,ra / li a1,5 / call f / mv ra,t2 / ret /f: li a0,0 /l: add a0,a0,a1 / addi a1,a1,-1 / bnez a1,l / ret")
progs~append("armv4t| push {lr} / mov r1,#5 / bl f / pop {pc} /f: mov r0,#0 /l: add r0,r0,r1 / subs r1,r1,#1 / bne l / bx lr")
progs~append("mos6502| ldx #5 / jsr f / rts /f: lda #0 /l: stx $10 / clc / adc $10 / dex / bne l / rts")
progs~append("z80| ld b,5 / call f / ret /f: xor a /l1: add a,b / djnz l1 / ret")
progs~append("mcs51| mov r7,#5 / lcall f / ret /f: setb 20h.1 / clr a /l: add a,r7 / djnz r7,l / ret")
do x over progs
  parse var x chip "|" t
  do mem over "paged sparse cache"~makearray(" ")
    a=.AsmMachines~build(chip,t~makearray("/"),"",mem)
    do 7; a~step; end
    one=s~freeze(a)~encoded; b=s~thaw(one); same=(s~freeze(b)~encoded==one)
    a~back; a~forward; a~back; a~step; same=same & s~freeze(a)~encoded==one      /* history stays out */
    a~run; b~run
    call ok chip "on" mem "memory: freeze, thaw, same end", same & a~status=="RETURNED" & b~status=="RETURNED" & a~cpu~resultValue=15 & b~cpu~resultValue=15 & s~freeze(a)~encoded==s~freeze(b)~encoded
    call ok chip "goes back to the freeze and not further", b~goTo(7) & \b~back & b~steps=7 & s~freeze(b)~encoded==one
  end
end
/* two futures from one state */
a=build(" mov eax,1 / add eax,1 / add eax,1 / ret"); a~step; b=s~twin(a); b~poke(b~cpu,"RAX",100); a~run; b~run
call ok "a twin has a future of its own", a~cpu~resultValue=3 & b~cpu~resultValue=102
m=build(" mov eax,1 / div ecx / ret"); m~run; r=s~twin(m)
call ok "a refused machine freezes as it stood, without its history", r~lastRefusal==.nil & r~status=="READY" & \r~step & r~fault~code=="UNINITIALISED"
/* what is not a state is refused */
one=s~freeze(a)~encoded
call stateNo "one changed digit",one~changestr("=mov","=nov")~overlay("9",one~pos("STEPS")+200),"BAD_STATE","digest"
call stateNo "cut short",one~left(one~length-30),"BAD_STATE"
call stateNo "another version",one~changestr("STATE 1","STATE 2"),"BAD_STATE","ASM_MACHINE_STATE/1"
call stateNo "a record twice",signedAgain(one,"CHIP x86-64","CHIP x86-64"||"0A"x||"CHIP x86-64"),"BAD_STATE","twice"
call stateNo "an unknown record",signedAgain(one,"CHIP x86-64","CHIP x86-64"||"0A"x||"DEVICE 1"),"BAD_STATE","unknown"
call stateNo "a missing record",signedAgain(one,"CHIP x86-64"||"0A"x,""),"BAD_STATE","missing"
call stateNo "a page of the wrong size",signedAgain(one,"PAGE 1 401000 B8","PAGE 1 401000 "),"BAD_STATE","size"
m=.AsmMachine~new(.AsmMachines~newCpu("x86-64"),.OddMemory~new,.LinuxEnvironment~new)~load(build(" ret")~program)
call freezeNo "an unknown memory module",m,"OddMemory"
m=.AsmMachine~new(.AsmMachines~newCpu("x86-64"),.PagedMemory~new,.OddWorld~new)~load(build(" ret")~program)
call freezeNo "an unknown environment",m,"ODDWORLD"
m=build(" ret"); m~environment~restore("SECRET",.directory~new)
call freezeNo "a state without a codec",m,"no codec"
m=.AsmMachine~new(.AsmMachines~newCpu("x86-64"),.PagedMemory~new,.KnownWorld~new)~load(build(" mov eax,9 / ret")~program)
one=s~freeze(m)~encoded; b=s~thaw(one,.KnownWorld~new); b~run
call ok "an environment that answers the contract", b~cpu~resultValue=9
call stateNo "and it must be given again",one,"BAD_STATE","KNOWN_WORLD/1"
call ok "the digest is SHA-256", sha256(.array~of("abc"))==sha256Slowly("abc"||"0A"x) & sha256Slowly("abc")=="BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD"
say .local~passed "passed," .local~failed "failed"
exit .local~failed>0
broken:
  f=faultFrom(condition("O")); say "BROKEN" f~string f~hint "line" sigl
  exit 2
build: procedure
  use arg t
  return .AsmMachines~build("x86-64",t~makearray("/"))
x86: procedure expose data
  parse arg t,want
  signal on syntax name x86Off
  m=.AsmMachines~build("x86-64",(t||data)~makearray("/")); how=m~run(1000); v=how
  if how=="RETURNED" then v=m~cpu~resultValue
  if how=="REFUSED" then v=m~fault~string
  call ok t "->" v", not" want, v==want
  do while m~steps>0; m~back; end
  call ok t "went back", m~cpu~at("K.XMM0")==copies("0",16) & m~cpu~at("MXCSR")=8064
  return
x86Off: call ok t "->" faultFrom(condition("O"))~string, .false; return
refuse: procedure expose data
  parse arg t,code,line,saying
  signal on syntax name refuseOff
  m=.AsmMachines~build("x86-64",(t||data)~makearray("/")); how=m~run(1000)
  if code="UNMASKED" then do                /* every exception but the invalid one stays quiet */
    call ok t "->" how, how=="RETURNED" & m~cpu~at("MXCSR")//64=4
    return
  end
  if how\=="REFUSED" then do; call ok t "was not refused but" how, .false; return; end
  f=m~fault
  signal judge
refuseOff: f=faultFrom(condition("O"))
judge:
  call ok t "->" f~string "|" f~hint "line" f~line, f~code==code & f~line=line & (f~message f~hint)~pos(saying)>0
  return
elfNo: procedure
  use arg what,bytes,code,saying="",start=""
  signal on syntax name elfNoOff
  p=.AsmElf~read(bytes,start)
  call ok "ELF:" what "was accepted", .false
  return
elfNoOff: f=faultFrom(condition("O"))
  call ok "ELF:" what "->" f~string f~hint, f~code==code & (saying=="" | (f~message f~hint)~pos(saying)>0)
  return
stateNo: procedure expose s
  use arg what,text,code,saying=""
  signal on syntax name stateNoOff
  m=s~thaw(text)
  call ok "state:" what "was accepted", .false
  return
stateNoOff: f=faultFrom(condition("O"))
  call ok "state:" what "->" f~string, f~code==code & (saying=="" | f~message~pos(saying)>0)
  return
freezeNo: procedure expose s
  use arg what,m,saying
  signal on syntax name freezeNoOff
  x=s~freeze(m)
  call ok "freeze:" what "was accepted", .false
  return
freezeNoOff: f=faultFrom(condition("O"))
  call ok "freeze:" what "->" f~string, f~code=="NOT_FREEZABLE" & f~message~caselessPos(saying)>0
  return
signedAgain: procedure                     /* a forger who can count and hash */
  use arg text,from,to
  a=text~changestr(from,to)~makearray("0A"x); n=a~items
  a~delete(n); a~delete(n-1); a[n-2]="COUNT" n-2
  return a~makestring("L","0A"x)||"0A"x||"STATESHA256" sha256(a)||"0A"x||"END"||"0A"x
/* a small ELF file: header, one program header, code, symbols, their names, three section headers */
elf: procedure
  use arg machine,w,big,at,code,names,more
  .local~elfBig=big
  h=52+12*(w=8); ph=32+24*(w=8); from=h+ph; tab="00"x; sym=copies("00"x,16+8*(w=8))
  do i=1 to names~items by 2
    n=num(tab~length,4); v=num(at+names[i+1],w); z=num(0,w)
    if w=8 then sym=sym||n||"12"x||"00"x||num(1,2)||v||z
    else sym=sym||n||v||z||"12"x||"00"x||num(1,2)
    tab=tab||names[i]||"00"x
  end
  so=from+code~length; to=so+sym~length; sh=to+tab~length
  e="7F454C46"x||d2c(1+(w=8))||d2c(1+big)||"01"x||copies("00"x,9)||num(2,2)num(machine,2)num(1,4)num(at,w)num(h,w)num(sh,w)num(0,4)num(h,2)num(ph,2)num(1,2)num(40+24*(w=8),2)num(3,2)num(0,2)
  if w=8 then p=num(1,4)num(5,4)num(from,8)num(at,8)num(at,8)num(code~length,8)num(code~length+more,8)num(1,8)
  else p=num(1,4)num(from,4)num(at,4)num(at,4)num(code~length,4)num(code~length+more,4)num(5,4)num(1,4)
  s=copies("00"x,40+24*(w=8))
  s=s||num(0,4)num(2,4)num(0,w)num(0,w)num(so,w)num(sym~length,w)num(2,4)num(0,4)num(1,w)num(16+8*(w=8),w)
  s=s||num(0,4)num(3,4)num(0,w)num(0,w)num(to,w)num(tab~length,w)num(0,4)num(0,4)num(1,w)num(0,w)
  return e||p||code||sym||tab||s
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
::requires "AsmState.cls"
::requires "AsmFloat.cls"
::options digits 45
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
::routine num
  use arg v,n
  if .local~elfBig then return d2c(v,n)
  return d2c(v,n)~reverse
::class OddMemory subclass PagedMemory
::class OddWorld subclass LinuxEnvironment
::class KnownWorld subclass LinuxEnvironment
::method stateSchema
  return "KNOWN_WORLD/1"
