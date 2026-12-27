/* test_machine.rex - what the assembler and the machines must accept, refuse and take back.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
signal on syntax name broken
.local~passed=0; .local~failed=0
nl="0A"x

/* ---- answers ---- */
call gives "x86-64","mov eax,7 / imul eax,6 / ret",42
call gives "m68000","moveq #7,d0 / mulu #6,d0 / rts",42
call gives "x86-64","mov eax,-7 / cdq / mov ecx,2 / idiv ecx / ret",-3
call gives "m68000","moveq #-7,d0 / ext.l d0 / divs #2,d0 / ext.l d0 / rts",-3
call gives "x86-64","mov edi,10 / call fib / ret / fib: cmp edi,2 / jl .small / push rbx / push rdi / dec edi / call fib / mov ebx,eax / pop rdi / sub edi,2 / call fib / add eax,ebx / pop rbx / ret / .small: mov eax,edi / ret",55
call gives "m68000","moveq #10,d1 / bsr fib / rts / fib: cmp.l #2,d1 / blt small / move.l d1,-(sp) / subq.l #1,d1 / bsr fib / move.l (sp)+,d1 / move.l d0,-(sp) / subq.l #2,d1 / bsr fib / add.l (sp)+,d0 / rts / small: move.l d1,d0 / rts",55
call gives "x86-64","mov rax,0x1122334455667788 / push rax / movzx eax,byte [rsp] / pop rcx / ret",x2d("88")            /* little-endian */
call gives "m68000","move.l #$11223344,-(sp) / moveq #0,d0 / move.b (sp),d0 / addq.l #4,sp / rts",x2d("11")                  /* big-endian */
call gives "m68000","move.w #$1F,-(sp) / pea back(pc) / move.w (sp)+,d1 / move.w (sp)+,d1 / bsr sub / addq.l #2,sp / bcs yes / moveq #0,d0 / rts / yes: moveq #1,d0 / rts / back: nop / sub: moveq #5,d0 / move.l (sp)+,a0 / move.w #1,-(sp) / move.l a0,-(sp) / move.l (sp)+,a0 / move.w (sp)+,ccr / jmp (a0)",1,.false
call gives "m68000","bsr s / bcs c / moveq #0,d0 / rts / c: moveq #1,d0 / rts / s: move.w #1,d3 / move.w d3,-(sp) / rtr",1,.true
call gives "x86-64","mov ecx,5 / xor eax,eax / again: add eax,ecx / loop again / ret",15
call gives "x86-64","section .data / a: dd 3,1,2 / n equ ($-a)/4 / section .text / main: xor eax,eax / xor ecx,ecx / .l: add eax,[a+rcx*4] / inc rcx / cmp rcx,n / jb .l / ret",6

/* ---- wrong on paper: refused by the assembler, with the line ---- */
call no "x86-64","mov eax,1 / mvo eax,2 / ret","UNKNOWN_INSTRUCTION",2,"MOV"
call no "x86-64","mov eax,rbx / ret","SIZE_MISMATCH",1
call no "x86-64","mov [rsp],5 / ret","SIZE_UNKNOWN",1
call no "x86-64","mov byte [rsp],300 / ret","OUT_OF_RANGE",1
call no "x86-64","add rax,0x123456789 / ret","OUT_OF_RANGE",1
call no "x86-64","mov [rax],[rbx]","NO_SUCH_FORM",1,"register first"
call no "x86-64","mov 5,eax","NO_SUCH_FORM",1,"first in Intel"
call no "x86-64","jmp nowhere","UNDEFINED_LABEL",1
call no "x86-64","jmp Loop / loop1: ret / LOOP: ret","UNDEFINED_LABEL",1,"case"
call no "x86-64","a: ret / a: ret","LABEL_TWICE",2
call no "x86-64","daa","NOT_ON_THIS_CHIP",1,"64-bit"
call no "x86-64","haddps xmm0,xmm1","NOT_ON_THIS_CHIP",1
call no "x86-64","movq rax,$5","WRONG_DIALECT NOT_ON_THIS_CHIP",1
call no "x86-64","mov %rax,%rbx","WRONG_DIALECT",1,"Intel"
call no "x86-64","mov ah,r8b","OUT_OF_RANGE",1
call no "x86-64","mov eax,[rcx+rdx*3]","BAD_OPERAND",1
call no "x86-64","move.l d0,d1","UNKNOWN_INSTRUCTION",1
call no "m68000","move.l d0,#5","NO_SUCH_FORM",1,"last"
call no "m68000","moveq #200,d0","OUT_OF_RANGE",1,"MOVE.L"
call no "m68000","addq.l #9,d0","OUT_OF_RANGE",1
call no "m68000","move.b a0,d0","NO_SUCH_FORM",1,"address register"
call no "m68000","lea (a0)+,a1","NO_SUCH_FORM",1
call no "m68000","muls.l d0,d1","BAD_SIZE",1
call no "m68000","extb.l d0","NOT_ON_THIS_CHIP",1,"68020"
call no "m68000","move.l 4(a0,d0.w*4),d1","NOT_ON_THIS_CHIP",1,"68020"
call no "m68000","move.l (d0),d1","BAD_OPERAND",1,"address register"
call no "m68000","moev.l d0,d1","UNKNOWN_INSTRUCTION",1,"MOVE"
call no "m68000","bra.s far / ds.b 200 / far: rts","OUT_OF_RANGE",1
call no "m68000","dc.b 1 / nop","ADDRESS_ERROR",2,"EVEN"
call no "m68000","org $1000 / nop / org $1000 / nop","OVERLAP",4

/* ---- wrong while running: refused at the instruction, which is not carried out ---- */
/* bits without a value travel with the result and are refused where they decide something */
do t over .array~of("add eax,1 / ret","mov al,1 / add eax,1 / ret","or eax,1 / ret","lea eax,[rcx+1] / ret")
  m=built("x86-64",t); m~run
  call ok t "returns no result and knows where it began", m~status="RETURNED" & m~cpu~resultValue==.nil & m~cpu~at("O.RAX")\==.nil
end
call no "x86-64","add ebx,1 / jz x / x: ret","UNINITIALISED",2,"RBX"
call no "x86-64","add ecx,1 / mov edx,ecx / shl edx,2 / mov eax,[rdx] / ret","UNINITIALISED",4,"RCX"
call no "x86-64","add ecx,1 / mov eax,5 / xor edx,edx / div ecx / ret","UNINITIALISED",4,"RCX"
call no "x86-64","or ecx,1 / push rcx / mov eax,1 / mov edi,1 / mov rsi,rsp / mov edx,1 / syscall / ret","UNINITIALISED",7,"output"
call no "x86-64","or ecx,1 / and ecx,3 / cmp ecx,1 / je x / x: ret","UNINITIALISED",4,"RCX"
/* what gcc really writes (REQ-00014825) */
call gives "x86-64","xor eax,eax / cmp eax,0 / setne sil / or esi,eax / movzx eax,sil / ret",0
call gives "x86-64","mov al,5 / mov ecx,eax / shl ecx,31 / sar ecx,31 / and ecx,7 / mov eax,ecx / ret",7
call gives "x86-64","mov r12b,250 / lea esi,[r12+6] / movzx eax,sil / ret",0
call gives "x86-64","or eax,1 / and eax,1 / jz x / ret / x: ud2",1
call no "x86-64","mov eax,10 / mov ecx,2 / div ecx / ret","UNINITIALISED",3,"XOR EDX"
call no "x86-64","mov eax,10 / mov edx,7 / mov ecx,2 / div ecx / ret","DIVIDE_OVERFLOW",4
call no "x86-64","mov eax,1 / xor edx,edx / xor ecx,ecx / div ecx / ret","DIVIDE_BY_ZERO",4
call no "x86-64","jz x / x: ret","UNDEFINED_FLAG",1
call no "x86-64","mov eax,3 / mul eax / jz x / x: ret","UNDEFINED_FLAG",3,"MUL"
call no "x86-64","xor eax,eax / mov eax,[rax] / ret","UNMAPPED_ADDRESS",2
call no "x86-64","push 5 / ret","BAD_RETURN",2,"8 byte(s) more"
call no "x86-64","mov eax,1 / mov byte [main],0x90 / main: ret","WRITE_TO_CODE",2,"--selfmod",.true
call no "x86-64","section .rodata / k: dd 5 / section .text / main: mov dword [k],6 / ret","WRITE_READ_ONLY",4
call no "x86-64","mov eax,1 / nop","UNMAPPED_ADDRESS EXECUTE_DATA",2,"",,2
call no "x86-64","jmp $","ENDLESS_LOOP",1
call no "x86-64","hlt","PRIVILEGED",1
call no "x86-64","section .text / _start: xor edi,edi / ret","RETURN_WITHOUT_CALL",3,"SYSCALL"
call no "m68000","move.l $1001,d0 / rts","ADDRESS_ERROR",1
call no "m68000","moveq #0,d0 / divu d0,d0 / rts","DIVIDE_BY_ZERO",2
call no "m68000","moveq #26,d0 / moveq #1,d1 / andi #0,ccr / abcd d1,d0 / rts","NOT_DECIMAL",4
call no "m68000","move.l d1,-(sp) / rts","BAD_RETURN UNINITIALISED",2
call no "m68000","lea v,a0 / add.w (a0),d0 / rts / v: ds.w 1","UNINITIALISED",2
call no "m68000","lea x,a0 / move.w (a0)+,d1 / add.w d1,d1 / x: dc.w 5","EXECUTE_DATA",4,"",,3
call no "m68000","stop #$2700","PRIVILEGED",1

/* ---- saving a register that has no value yet is not a use of it ---- */
call gives "x86-64","push rbx / mov ebx,5 / mov eax,ebx / pop rbx / ret",5
call gives "m68000","movem.l d2-d7/a2-a6,-(sp) / moveq #5,d2 / move.l d2,d0 / movem.l (sp)+,d2-d7/a2-a6 / rts",5
m=built("x86-64","mov ebx,5 / mov eax,ebx / ret"); m~run
call ok "a clobbered RBX is noted", m~notes~items=1 & m~status="RETURNED"

/* ---- found by ChatGPT's 765 compiler-built programs, 24 December 2026 ---- */
call gives "x86-64","or eax,-1 / ret",-1
call gives "x86-64","and eax,0 / ret",0
call gives "x86-64","mov eax,5 / db 0x66,0x2E,0x0F,0x1F,0x84,0,0,0,0,0 / db 0x2E,0x0F,0x1F,0x40,0 / ret",5
call gives "x86-64","mov eax,1 / mov ecx,42 / db 0x48,0x91 / ret",42
call gives "x86-64","mov rax,-1 / nop / db 0x66,0x90 / xchg eax,eax / shr rax,32 / ret",0
call gives "m68000","ori.l #-1,d0 / rts",-1

/* ---- modules are interchangeable: any chip on any memory, same answer, same steps ---- */
progs=.array~of(.array~of("x86-64",linesOf("section .data / t: times 40 db 7 / section .text / main: xor eax,eax / mov ecx,40 / lea rsi,[t] / .l: movzx edx,byte [rsi] / add eax,edx / mov [rsi],al / inc rsi / dec ecx / jnz .l / ret")),.array~of("m68000",linesOf("lea t,a0 / moveq #0,d0 / moveq #39,d1 / l: moveq #0,d2 / move.b (a0),d2 / add.l d2,d0 / move.b d0,(a0)+ / dbra d1,l / rts / t: dcb.b 40,7")))
do p over progs
  first=""
  do mem over "paged sparse cache"~makearray(" ")
    m=.AsmMachines~build(p[1],p[2],"",mem); m~run
    a=m~program~symbols["t"]
    r=m~status m~cpu~resultValue m~steps c2x(m~memory~peek(a,40)) wholeState(m)
    if first=="" then first=r
    call ok p[1] "on" mem "memory gives 280 and the same bytes", r==first & m~cpu~resultValue=280
  end
  call ok "the cache counted", m~memory~statistics~word(3)>0
end

/* ---- the tape ---- */
do p over progs
  m=.AsmMachines~build(p[1],p[2],"")
  marks=.array~of(wholeState(m))
  do while m~step; marks~append(wholeState(m)); if m~status\="READY" then leave; end
  end_=m~steps; good=.true
  do n=end_-1 to 0 by -1; m~back; good=good & wholeState(m)==marks[n+1]; end
  call ok p[1] "back through all" end_ "steps, each state exact", good
  good=.true
  do n=1 to end_; m~forward; good=good & wholeState(m)==marks[n+1]; end
  call ok p[1] "forward again from the tape", good
  m~goTo(end_%2); call ok p[1] "straight to the middle", wholeState(m)==marks[end_%2+1]
  m~goTo(5); c=m~cpu; r=c~resultValue
  m~poke(c,c~registerNames[2],3); call ok "a change by hand is a step and drops the old future", m~steps=6 & m~recordedSteps=6
  m~back; call ok "and it can be taken back", wholeState(m)==marks[6]
end
m=.AsmMachines~build("x86-64",progs[1][2],"","paged",.false,20); m~run
call ok "a short tape keeps the newest steps", m~recordedSteps-m~oldestStep<=20 & \m~goTo(5) & m~goTo(m~steps-10)
m=built("x86-64","xor eax,eax / div eax"); before=""; m~step; before=wholeState(m); m~step
call ok "a refused instruction changes nothing", m~status="REFUSED" & wholeState(m)~changestr("REFUSED","READY")==before
m~back; call ok "back from a refusal is where it was refused", m~status="READY" & m~steps=1

/* ---- output is taken back too ---- */
m=.AsmMachines~build("m68000",linesOf("moveq #6,d0 / moveq #'A',d1 / trap #15 / trap #15 / moveq #9,d0 / trap #15"))
m~run; o=m~environment~output; do 3; m~back; end
call ok "printing is taken back", o=="AA" & m~environment~output=="A"
m=.AsmMachines~build("m68000",linesOf("moveq #4,d0 / trap #15 / move.l d1,d2 / trap #15 / add.l d2,d1 / moveq #3,d0 / trap #15 / moveq #9,d0 / trap #15"),"30"nl"12"nl)
m~run; call ok "numbers are read and printed", m~environment~output="42" & m~status="EXITED"

/* ---- the estate's journal contract (StateOfNationController of oorexx_journal_pointed_state) ---- */
m=.AsmMachines~build("x86-64",progs[1][2]); w=.Watcher~new; m~journalAttachController(w,"cpu0")
do 10; m~step; end
p10=m~journalPoint; at10=wholeState(m); do 10; m~step; end
call ok "the controller hears every step", w~heard=20
call ok "journalMoveTo", m~journalCanMoveTo(p10) & wholeState(m)\==at10
m~journalMoveTo(p10); call ok "is exact", wholeState(m)==at10
m~goTo(5); m~poke(m~cpu,"R9",1); do 8; m~step; end
call ok "a point of a dropped future is refused", \m~journalCanMoveTo(p10)

/* ---- the published sets ---- */
cpu=.AsmMachines~newCpu("m68000"); legal=0; twice=0
do w=0 to 65535
  n=cpu~formsOf(d2c(w,2))~items
  if n>0 then legal=legal+1
  if n>1 then twice=twice+1
end
call ok "MC68000: 45816 legal operation words, none with two meanings (" || legal twice")", legal=45816 & twice=0

/* ---- a third chip, made here, to prove that the core knows no chip ---- */
cpu=.TinyCpu~new(.TinySet~new); mem=.SparseMemory~new("8-bit memory",8)
m=.AsmMachine~new(cpu,mem,.TinyWorld~new("tiny",256,255))
mem~map(0,16,"rx","rom"); mem~poke(0,"0105010302020300"x); cpu~reset(0)
do 4; m~step; end
call ok "a toy accumulator chip runs on the same machine", cpu~at("A")=32
do 3; m~back; end; call ok "and steps back", cpu~at("A")=5
do 5; m~step; end; call ok "and is refused readably", m~status="REFUSED" & m~fault~code="ILLEGAL_INSTRUCTION"

/* ---- every class can say its version ---- */
missing=""
do pk over .context~package~importedPackages
  missing=missing||without(pk)
end
call ok "every class answers module_version and module_lastChanged" missing, missing==""

say .local~passed "passed," .local~failed "failed"
exit .local~failed>0

broken:
  co=condition("O"); f=faultFrom(co)
  say "BROKEN" f~string f~hint "line" sigl
  exit 2

::requires "AsmMachines.cls"
::options digits 45
::routine without
  use arg pk
  t=""
  do c over pk~classes~allItems
    if \c~hasMethod("MODULE_VERSION") | \c~hasMethod("MODULE_LASTCHANGED") then t=t c~id
  end
  do q over pk~importedPackages; t=t||without(q); end
  return t
::routine linesOf
  use arg t
  a=.array~new
  do while t\==""
    parse var t l " / " t
    parse upper var l w .
    if w~right(1)=":" | w~pos(":")>0 then a~append(l)
    else a~append(" "l)
  end
  return a
::routine built
  use arg chip,t
  return .AsmMachines~build(chip,linesOf(t))
::routine ok
  use arg what,good
  if good then .local~passed=.local~passed+1
  else do; .local~failed=.local~failed+1; say "FAILED" what; end
::routine gives
  use arg chip,t,want,abi=.true
  signal on syntax
  m=built(chip,t); m~cpu~checkAbi=abi
  how=m~run
  if how="RETURNED" then v=m~cpu~resultValue
  else v=how
  if how="REFUSED" then v=m~fault~string "line" m~fault~line
  call ok chip":" t "->" v", not" want, v==want
  return
syntax:
  f=faultFrom(condition("O"))
  call ok chip":" t "->" f~string "line" f~line, .false
::routine no                               /* refused with this code, on this line, saying this */
  use arg chip,t,codes,line,saying="",firstLabelIsEntry=.false,orLine=0
  signal on syntax
  if firstLabelIsEntry then t=t~changestr("main:","other:")~changestr("[main]","[other]")
  m=built(chip,t); how=m~run(1000)
  if how\="REFUSED" then do
    call ok chip":" t "was not refused but" how, .false
    return
  end
  f=m~fault
  signal judge
syntax:
  f=faultFrom(condition("O"))
judge:
  good=wordpos(f~code,codes)>0
  if f~line\=line & orLine=0 then good=.false
  if saying\=="" then if (f~message f~hint)~pos(saying)=0 then good=.false
  call ok chip":" t "->" f~string "|" f~hint "| line" f~line, good
::routine wholeState
  use arg m
  t=m~cpu~pc m~status
  do r over m~cpu~registerNames; t=t m~cpu~at(r)":"m~cpu~at("K."r); end
  do f over m~cpu~flagNames; t=t m~cpu~at(f); end
  do r over m~memory~regions; if r~name\="the stack" then t=t c2x(m~memory~peek(r~base,r~top-r~base)); end
  sp=m~cpu~at(m~cpu~stackPointer)
  return t c2x(m~memory~peek(sp-64,64)) m~environment~output m~environment~at("INPUT")
::class Watcher
::attribute heard
::method init
  self~heard=0
::method participantChanged
  self~heard=self~heard+1

::class TinySet                            /* the published set of the toy chip */
::method flags
  return .array~of("Z")
::class TinyWorld subclass AsmEnvironment
::class TinyCpu subclass AsmCpu
::method init
  use arg set
  self~init:super("tiny",set,8)
::method registerNames
  return .array~of("A","S")
::method registerSize
  return 1
::method stackPointer
  return "S"
::method resultValue
  return self~at("A")
::method reset
  use arg entry
  self~clearRegisters; self~set("PC",entry)
::method decode
  use arg a
  b=self~memory~fetchCode(a,2); op=c2d(b~left(1)); arg_=c2d(b~right(1))
  i=.AsmInstruction~new(a)
  select
    when op=1 then do; i~op="OP_ADD"; i~length=2; i~size=arg_; end       /* 01 nn  add nn */
    when op=2 then do; i~op="OP_DOUBLE"; i~length=1; end                 /* 02     double */
    when op=3 then do; i~op="OP_NOTHING"; i~length=1; end
    otherwise call fault "ILLEGAL_INSTRUCTION","the toy chip has no instruction" op
  end
  return i
::method execute
  use arg i
  self~set("PC",self~pc+i~length)
  self~sendWith(i~op,.array~of(i~size))
::method op_add
  use arg n
  self~setRegister("A",self~at("A")+n)
::method op_double
  self~setRegister("A",self~at("A")*2)
::method op_nothing
  return
