/* test_ppc.rex - the ppc64 chip: answers, what the book leaves undefined, refusals, stepping back, any memory.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
signal on syntax name broken
.local~passed=0; .local~failed=0
/* the sum of 1 to 10 on each memory, forward and back */
t=" li r3,0 / li r4,10 / mtctr r4 /l: add r3,r3,r4 / addi r4,r4,-1 / bdnz l / blr"
do mem over "paged sparse cache"~makearray(" ")
  m=.AsmMachines~build("ppc64",t~makearray("/"),"",mem); marks=.array~of(state(m))
  do while m~step; marks~append(state(m)); if m~status\="READY" then leave; end
  good=(m~status="RETURNED" & m~cpu~resultValue=55); n=m~steps
  do i=n-1 to 0 by -1; m~back; good=good & state(m)==marks[i+1]; end
  do while m~forward; end
  call ok "ppc64 on" mem "memory: 55, back through" n "steps and forward again", good & state(m)==marks[n+1]
end
/* recursion: the link register and a frame on the stack, as the 64-bit ABIs lay it out */
fib=" li r3,10 / bl fib / li r0,1 / sc /fib: cmpdi r3,2 / bltlr / mflr r0 / std r0,16(r1) / stdu r1,-48(r1) / std r3,32(r1) / addi r3,r3,-1 / bl fib / std r3,40(r1) / ld r3,32(r1) / addi r3,r3,-2 / bl fib / ld r4,40(r1) / add r3,r3,r4 / addi r1,r1,48 / ld r0,16(r1) / mtlr r0 / blr"
call gives fib,"EXITED 55"
/* answers */
call gives " li r3,-7 / li r4,2 / divd r3,r3,r4 / blr",-3
call gives " li r3,-7 / li r4,2 / modsd r3,r3,r4 / blr",-1
call gives " lis r3,0x1234 / ori r3,r3,0x5678 / sldi r3,r3,32 / oris r3,r3,0x9abc / ori r3,r3,0xdef0 / rotldi r3,r3,16 / blr",x2d("56789ABCDEF01234")
call gives " li r3,-1 / srdi r3,r3,60 / blr",15
call gives " li r3,-16 / sradi r3,r3,2 / blr",-4
call gives " li r3,-1 / clrldi r3,r3,32 / blr",4294967295
call gives " lis r3,0x8000 / extsw r3,r3 / blr",-2147483648
call gives " li r3,0x7f / slwi r3,r3,25 / blr",x2d("FE000000")
call gives " li r4,1 / cntlzd r3,r4 / blr",63
call gives " li r4,0 / cnttzw r3,r4 / blr",32
call gives " li r4,-1 / popcntd r3,r4 / blr",64
call gives " li r4,-1 / li r5,-1 / mulhdu r3,r4,r5 / blr",-2
call gives " li r4,-1 / li r5,-1 / mulhd r3,r4,r5 / blr",0
call gives " li r4,3 / li r5,5 / li r6,7 / maddld r3,r4,r5,r6 / blr",22
call gives " lis r4,w@ha / addi r4,r4,w@l / ld r3,0(r4) / blr /w: .quad 0x1122334455667788",x2d("1122334455667788")
call gives " lis r4,w@ha / addi r4,r4,w@l / lwz r3,0(r4) / blr /w: .long 0x11223344",x2d("11223344")
call gives " lis r4,w@ha / addi r4,r4,w@l / lha r3,0(r4) / blr /w: .word 0x8001",-32767
call gives " lis r4,w@ha / addi r4,r4,w@l / li r5,0 / lwbrx r3,r4,r5 / blr /w: .long 0x11223344",x2d("44332211")
call gives " lis r4,w@ha / addi r4,r4,w@l / lbzu r3,1(r4) / lis r5,w@ha / addi r5,r5,w@l / subf r4,r5,r4 / add r3,r3,r4 / blr /w: .byte 5,9",10
/* the carry, 64 bits wide and 32 bits wide */
call gives " li r4,-1 / li r5,1 / addc r6,r4,r5 / li r7,0 / addze r3,r7 / blr",1
call gives " li r4,-1 / clrldi r4,r4,32 / li r5,1 / addc r6,r4,r5 / mfxer r3 / blr",x2d("00040000")          /* CA32 alone */
call gives " li r4,5 / subfic r3,r4,3 / blr",-2
call gives " lis r4,0x7fff / ori r4,r4,0xffff / sldi r4,r4,32 / oris r4,r4,0xffff / ori r4,r4,0xffff / li r5,1 / addco r6,r4,r5 / mfxer r3 / srdi r3,r3,30 / blr",3        /* SO and OV */
call gives " li r4,-3 / srawi r5,r4,1 / mfxer r3 / srwi r3,r3,29 / blr",1
/* the condition register */
call gives " li r4,3 / cmpdi cr7,r4,5 / mfcr r3 / clrldi r3,r3,60 / blr",8
call no " li r4,3 / cmpdi cr7,r4,5 / mfcr r3 / blr","UNINITIALISED",0,"",1          /* the other fields have no value */
call gives " li r4,3 / cmpdi cr7,r4,5 / li r3,0 / blt cr7,y / blr /y: li r3,1 / blr",1
call gives " li r4,-1 / cmplwi r4,5 / li r3,0 / bgt y / blr /y: li r3,1 / blr",1
call gives " li r4,-1 / cmpwi r4,5 / li r3,0 / blt y / blr /y: li r3,1 / blr",1
call gives " crset 4*cr1+eq / li r3,0 / beq cr1,y / blr /y: li r3,1 / blr",1
call gives " li r4,7 / li r5,9 / cmpd r4,r5 / isel r3,r4,r5,lt / blr",7
call gives " li r4,7 / li r5,9 / cmpd cr3,r4,r5 / setb r3,cr3 / blr",-1
call gives " li r4,-5 / addic. r3,r4,5 / li r3,0 / beqlr / li r3,1 / blr",0
call gives " li r3,5 / mtctr r3 / li r3,0 /l: addi r3,r3,2 / bdnz+ l / blr",10
/* one bit moved from CR to a register and back, as compilers do it without optimisation */
call gives " li r4,9 / cmpwi r4,5 / crmove 20,1 / setb r3,cr5 / stw r3,-8(r1) / lwz r4,-8(r1) / mfocrf r3,4 / rlwimi r3,r4,12,20,20 / mtocrf 4,r3 / crset 21 / crxor 20,20,21 / li r3,7 / blt cr5,y / li r3,9 /y: blr",9
/* what the book leaves undefined */
call no " li r4,7 / li r5,3 / mulhw r3,r4,r5 / blr","UNINITIALISED",0,"",1                      /* only as a result */
call gives " li r4,7 / lis r5,0x4000 / mulhw r3,r4,r5 / clrldi r3,r3,32 / blr",1
call gives " li r4,7 / lis r5,0x4000 / mulhwu r3,r4,r5 / addi r3,r3,1 / extsw r3,r3 / blr",2
call no " li r4,7 / lis r5,0x4000 / mulhw r3,r4,r5 / cmpdi r3,1 / blr","UNINITIALISED",4,"R3"
call gives " li r4,7 / lis r5,0x4000 / mulhw r3,r4,r5 / cmpwi r3,1 / li r3,0 / bnelr / li r3,5 / blr",5
call no " li r4,7 / li r5,0 / divd r3,r4,r5 / addi r3,r3,1 / cmpdi r3,0 / blr","UNINITIALISED",5,"R3"
call gives " li r4,7 / li r5,0 / divd r3,r4,r5 / li r3,4 / blr",4,"UNDEFINED_RESULT"
call no " li r4,1 / li r5,2 / adde r3,r4,r5 / blr","UNDEFINED_FLAG",3,"ADDC"
call no " li r3,0 / beq y / blr /y: blr","UNINITIALISED",2,"EQ bit of CR0"
call no " add r3,r4,r5 / cmpdi r3,0 / blr","UNINITIALISED",2
call no " lwz r3,0(r4) / blr","UNINITIALISED",1,"R4"
/* refusals */
call no " li r3,1 / bl f / blr /f: blr","BAD_RETURN",3,"link register"
call no " li r3,0 / li r14,5 / blr","",0,"",1
call no " trap","TRAP",1
call no " li r4,5 / tdi 4,r4,5","TRAP",2
call no " li r3,1 / lis r4,0x7000 / ldu r3,8(r3) / blr","INVALID_FORM",3
call no " li r3,70000","OUT_OF_RANGE",1
call no " ld r3,6(r4)","OUT_OF_RANGE",1,"multiple of 4"
call no " addi r3,r4","NO_SUCH_FORM",1
call no " fadd f1,f2,f3","NOT_ON_THIS_CHIP",1,"floating-point arithmetic"
call no " lxvd2x 0,3,4","NOT_ON_THIS_CHIP",1
call no " adi r3,r3,1","UNKNOWN_INSTRUCTION",1,"ADDI"
call no " li r3,1 / .long 0","EXECUTE_DATA",0,"",1
call no " mfspr r3,268 / blr","NOT_MODELLED",1,"XER"
call no " lis r3,w@got@ha","NOT_MODELLED",1,"@got"
/* the TOC: R2 worked out from R12 at the global entry, data as a distance from it, a call to the local entry */
call gives "main: addis r2,r12,.TOC.-main@ha / addi r2,r2,.TOC.-main@l / mflr r0 / std r0,16(r1) / stdu r1,-32(r1) / bl f / addi r1,r1,32 / ld r0,16(r1) / mtlr r0 / blr /f: addis r2,r12,.TOC.-f@ha / addi r2,r2,.TOC.-f@l /fl: .localentry f,fl-f / addis r4,r2,w@toc@ha / ld r3,w@toc@l(r4) / blr / .p2align 3 /w: .quad 77",77
call gives "main: addis r2,r12,.TOC.-main@ha / addi r2,r2,.TOC.-main@l / ld r3,c@toc(r2) / ld r3,0(r3) / blr / .p2align 3 /w: .quad 91 /c: .tc w[TC],w",91
call no " li r3,5 / mtctr r3 / bctr","UNMAPPED_ADDRESS EXECUTE_DATA ADDRESS_ERROR",0,"",1
/* the names of the tools: numbers alone, %r3, condition names with a field, hints */
call same " addi 3,4,5"," addi r3,r4,5"
call same " addi %r3,%r4,5"," addi r3,r4,5"
call same " beq cr7,.+8"," bc 12,30,.+8"
call same " bne+ .+8"," bc 7,2,.+8"
call same " bdnz- .+8"," bc 24,0,.+8"
call same " blr"," bclr 20,0,0"
call same " bctrl"," bcctrl 20,0,0"
call same " bgelr cr1"," bclr 4,4,0"
call same " mr r3,r4"," or r3,r4,r4"
call same " sub r3,r4,r5"," subf r3,r5,r4"
call same " subi r3,r4,5"," addi r3,r4,-5"
call same " cmpldi cr1,r4,9"," cmpli 1,1,r4,9"
call same " srdi r3,r4,7"," rldicl r3,r4,57,7"
call same " clrrwi r3,r4,4"," rlwinm r3,r4,0,0,27"
call same " mflr r0"," mfspr r0,8"
call same " crclr 6"," crxor 6,6,6"
call same " nop"," ori 0,0,0"
call same " iselgt r3,r4,r5"," isel r3,r4,r5,1"
call same " li r3,x@l / x=0x18000"," li r3,-32768"
call same " lis r3,x@ha / x=0x18000"," lis r3,2"
call same " bnl .+8"," bc 4,0,.+8"
call same " bl .+8"," bl .+8"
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
  use arg t,want,note=""
  signal on syntax
  m=.AsmMachines~build("ppc64",t~makearray("/")); how=m~run(5000)
  v=how
  if how="RETURNED" then v=m~cpu~resultValue
  if how="EXITED" then v=how m~environment~exitCode
  if how="REFUSED" then v=m~fault~string "line" m~fault~line
  if v\==.nil then if v~datatype("N") & want~datatype("N") then if want>9223372036854775807 then want=want-18446744073709551616
  good=(v==want)
  if note\=="" then do
    seen=.false; do n over m~notes; if n~code=note then seen=.true; end
    good=good & seen
  end
  call ok t "->" v", not" want note, good
  return
syntax:
  f=faultFrom(condition("O")); call ok t "->" f~string "line" f~line, .false
::routine no                                /* refused with one of the codes; noteOnly: it runs, and a note is all */
  use arg t,codes,line,saying="",other=0
  signal on syntax
  m=.AsmMachines~build("ppc64",t~makearray("/")); how=m~run(1000)
  if how\="REFUSED" then do
    if codes=="UNINITIALISED" & other then do; call ok t "has no value to return:" how m~cpu~resultValue, how="RETURNED" & m~cpu~resultValue==.nil; return; end
    if codes=="" then do
      seen=.false; do n over m~notes; if n~code="ABI_REGISTER" then seen=.true; end
      call ok t "is told about the register it did not preserve", seen; return
    end
    call ok t "was not refused but" how, .false; return
  end
  f=m~fault
  signal judge
syntax:
  f=faultFrom(condition("O"))
judge:
  good=wordpos(f~code,codes)>0
  if f~line\=line & other=0 then good=.false
  if saying\=="" then if (f~message f~hint)~pos(saying)=0 then good=.false
  call ok t "->" f~string "|" f~hint "| line" f~line, good
::routine same                              /* two ways to write one instruction */
  use arg a,b
  signal on syntax
  x=.AsmMachines~newAssembler(.AsmMachines~newCpu("ppc64"))~assemble(a~makearray("/"))
  y=.AsmMachines~newAssembler(.AsmMachines~newCpu("ppc64"))~assemble(b~makearray("/"))
  call ok a "and" b "are the same bytes", code(x)==code(y) & code(x)~length=4
  return
syntax:
  f=faultFrom(condition("O")); call ok a "and" b "->" f~string, .false
::routine code
  use arg p
  do l over p~listing; if l~isCode then return l~bytes; end
  return ""
::routine state
  use arg m
  t=m~cpu~pc m~status m~cpu~at("K.CR.BITS")
  do r over m~cpu~registerNames; t=t m~cpu~at(r)":"m~cpu~at("K."r); end
  do f over m~cpu~flagNames; t=t m~cpu~at(f); end
  do x over m~memories; do r over x~regions; if r~top-r~base<5000 then t=t c2x(x~peek(r~base,r~top-r~base)); end; end
  return t
