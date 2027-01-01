/* test_ppc_vsx.rex - the VSX instructions of the ppc64 chip (src/Ppc64Vsx.cls).  Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * The expected values are worked by hand or are IEEE double facts; the encodings were compared with the assembler of LLVM 18.
 * There is no emulator witness: the 64-bit Power models of Unicorn do not switch floating point on. */
passed = 0; failed = 0
/* 16 bytes at -32(r1), built from two doubles */
two = "lis r3,0x3FF0 / sldi r3,r3,32 / std r3,-32(r1) / lis r4,0x4000 / sldi r4,r4,32 / std r4,-24(r1) / addi r5,r1,-32 /"   /* 1.0 then 2.0 */
call reg "LXVD2X and MFVSRD give the high doubleword", two "lxvd2x 1,0,r5 / mfvsrd r6,1", "R6", "3FF0000000000000"
call reg "XXPERMDI swaps the doublewords", two "lxvd2x 1,0,r5 / xxpermdi 2,1,1,2 / mfvsrd r6,2", "R6", "4000000000000000"
call reg "STXVD2X stores what LXVD2X loaded", two "lxvd2x 40,0,r5 / addi r7,r1,-64 / stxvd2x 40,0,r7 / ld r6,-56(r1)", "R6", "4000000000000000"
call reg "LXVW4X and STXVW4X move 16 bytes", two "lxvw4x 40,0,r5 / addi r7,r1,-64 / stxvw4x 40,0,r7 / ld r6,-64(r1)", "R6", "3FF0000000000000"
call reg "VSR 32 is V0: VSPLTISW seen by MFVSRD", "vspltisw v0,-1 / mfvsrd r6,32", "R6", "FFFFFFFFFFFFFFFF"
call reg "MTVSRD then MFVSRD", "li r3,1234 / mtvsrd 5,r3 / mfvsrd r6,5", "R6", "4D2"
call reg "MTVSRWA carries the sign", "li r3,-5 / mtvsrwa 5,r3 / mfvsrd r6,5", "R6", "FFFFFFFFFFFFFFFB"
call reg "MTVSRWZ clears the upper half", "li r3,-5 / mtvsrwz 5,r3 / mfvsrd r6,5", "R6", "FFFFFFFB"
call reg "MFVSRWZ takes the low word of the high doubleword", "li r3,-5 / mtvsrd 5,r3 / mfvsrwz r6,5", "R6", "FFFFFFFB"
call reg "XXLOR", "li r3,5 / li r4,10 / mtvsrd 1,r3 / mtvsrd 2,r4 / xxlor 3,1,2 / mfvsrd r6,3", "R6", "F"
call reg "XXLXOR of a register with itself is a known zero", "xxlxor 34,34,34 / mfvsrd r6,34", "R6", "0"
call reg "XXSEL chooses bit by bit", "li r3,12 / li r4,10 / li r7,5 / mtvsrd 33,r3 / mtvsrd 34,r4 / mtvsrd 35,r7 / xxsel 36,33,34,35 / mfvsrd r6,36", "R6", "8"
call reg "XXSPLTW of word 1", two "lxvd2x 33,0,r5 / xxspltw 34,33,0 / mfvsrd r6,34", "R6", "3FF000003FF00000"
call reg "XXSLDWI shifts the pair left by words", two "lxvd2x 33,0,r5 / xxsldwi 34,33,33,2 / mfvsrd r6,34", "R6", "4000000000000000"
call reg "VMULUWM: the low 32 bits of each product of words (3 times -2)", "vspltisw v1,3 / vspltisw v2,-2 / vmuluwm v3,v1,v2 / mfvsrd r6,35", "R6", "FFFFFFFAFFFFFFFA"
/* one word of the high doubleword, from and to memory: at -32(r1) stand 8000 0001 and 1234 5678 */
w = "lis r3,0x8000 / ori r3,r3,1 / sldi r3,r3,32 / oris r3,r3,0x1234 / ori r3,r3,0x5678 / std r3,-32(r1) / addi r5,r1,-32 / addi r7,r1,-64 /"
call reg "LXSIWZX loads a word with zeros above", w "lxsiwzx 1,0,r5 / mfvsrd r6,1", "R6", "80000001"
call reg "LXSIWAX carries the sign", w "lxsiwax 40,0,r5 / mfvsrd r6,40", "R6", "FFFFFFFF80000001"
call reg "LXSIWAX of a word above zero", w "addi r5,r5,4 / lxsiwax 1,0,r5 / mfvsrd r6,1", "R6", "12345678"
call reg "STXSIWX stores the low word of the high doubleword, four bytes", w "li r4,-1 / std r4,0(r7) / ld r8,-32(r1) / mtvsrd 33,r8 / stxsiwx 33,0,r7 / ld r6,0(r7)", "R6", "12345678FFFFFFFF"
call undefined "the low doubleword after LXSIWZX", w "lxsiwzx 1,0,r5 / stxvd2x 1,0,r7 / ld r6,8(r7) / cmpdi r6,0 / bne out /out: nop"
/* arithmetic: 1.0 and 2.0 in VSR 1 and 2 */
n = two "lfd f1,-32(r1) / lfd f2,-24(r1) /"
call reg "XSADDDP 1+2", n "xsadddp 3,1,2 / mfvsrd r6,3", "R6", "4008000000000000"
call reg "XSSUBDP 1-2", n "xssubdp 3,1,2 / mfvsrd r6,3", "R6", "BFF0000000000000"
call reg "XSMULDP into VSR 35", n "xsmuldp 35,2,2 / mfvsrd r6,35", "R6", "4010000000000000"
call reg "XSDIVDP 1/2", n "xsdivdp 3,1,2 / mfvsrd r6,3", "R6", "3FE0000000000000"
call reg "XSMADDADP adds to the target: 1*2+2", n "xsmaddadp 2,1,2 / mfvsrd r6,2", "R6", "4010000000000000"
call reg "XSNEGDP", n "xsnegdp 3,2 / mfvsrd r6,3", "R6", "C000000000000000"
call reg "XSCVSXDDP of -3", "li r3,-3 / mtvsrd 1,r3 / xscvsxddp 2,1 / mfvsrd r6,2", "R6", "C008000000000000"
call reg "XSCVUXDDP of 7", "li r3,7 / mtvsrd 1,r3 / xscvuxddp 2,1 / mfvsrd r6,2", "R6", "401C000000000000"
call reg "XSCVDPSXDS of -2.0", n "xsnegdp 3,2 / xscvdpsxds 4,3 / mfvsrd r6,4", "R6", "FFFFFFFFFFFFFFFE"
call reg "XSCVDPSXWS leaves its word where MFVSRWZ reads", n "xscvdpsxws 4,2 / mfvsrwz r6,4", "R6", "2"
call reg "XSCVDPUXWS", n "xscvdpuxws 4,2 / mfvsrwz r6,4", "R6", "2"
call reg "XSCMPUDP sets the field of CR", n "xscmpudp cr0,1,2 / li r6,0 / bge out / li r6,1 /out: nop", "R6", "1"
call reg "XSRSP and XSADDSP", n "xsrsp 3,1 / xsaddsp 4,3,3 / mfvsrd r6,4", "R6", "4000000000000000"
call reg "XVCVSXWDP: words 0 and 2", "li r3,3 / sldi r3,r3,32 / std r3,-32(r1) / li r4,-4 / sldi r4,r4,32 / std r4,-24(r1) / addi r5,r1,-32 / lxvw4x 33,0,r5 / xvcvsxwdp 34,33 / xxpermdi 35,34,34,2 / mfvsrd r6,35", "R6", "C010000000000000"
/* the low doubleword of VSR 0 to 31 is undefined once Fn is written: it has no value here, on either way */
low = two "lxvd2x 1,0,r5 / addi r7,r1,-64 /"
use = "stxvd2x 1,0,r7 / ld r6,-56(r1) / cmpdi r6,0 / bne out /out: nop"
call reg "the low doubleword stays while F is not written", low use, "R6", "4000000000000000"
call undefined "after FMR", low "fmr f1,f2 /" use
call undefined "after LFD", low "lfd f1,-32(r1) /" use
call undefined "after LFDX", low "lfdx f1,0,r5 /" use
call undefined "after FNEG", low "fneg f1,f1 /" use
call undefined "after FADD", low "lfd f2,-24(r1) / fadd f1,f2,f2 /" use
call undefined "after XSADDDP", low "xsadddp 1,1,1 /" use
call reg "a write of another F register leaves it", low "fmr f3,f1 /" use, "R6", "4000000000000000"
/* the two ways give the same, step by step, and every step goes back */
text = low "lfd f2,-24(r1) / fmr f4,f2 / fadd f5,f2,f2 / fmr f1,f2 / lfd f1,-32(r1) / fneg f6,f1 / fmul f7,f6,f2"
a = machine(text); b = machine(text); b~cpu~shortWay = .false
ha = a~run(200); hb = b~run(200)
call check "short way and general way agree", state(a) == state(b) & a~steps = b~steps, ha hb state(a) "|" state(b)
do while a~back; end
call check "and the run steps back to the start", a~cpu~at("VSXLOW") = 0 & a~steps = 0, a~cpu~at("VSXLOW") a~steps
/* a frozen machine keeps the low doublewords */
a = machine(low "nop"); ignore = a~run(200)
b = .AsmState~new~thaw(.AsmState~new~freeze(a)~encoded)
call check "freeze and thaw keep the low doubleword", b~cpu~at("VSL.1") = a~cpu~at("VSL.1") & b~cpu~at("VSXLOW") = a~cpu~at("VSXLOW") & a~cpu~at("VSXLOW") = 2, a~cpu~at("VSXLOW") b~cpu~at("VSXLOW")
/* what is not named stays refused by the assembler, by name */
signal on syntax name notOn
ignore = .AsmMachines~build("ppc64", .array~of(" lxsdx 1,0,r5", " blr")); t = "assembled"; signal judged      /* built here: a trap inside a routine would run with its variables */
notOn: o = condition("O"); a = o~additional; t = a[1]~code a[1]~message
judged: call check "LXSDX is not modelled", t~pos("NOT_ON_THIS_CHIP") = 1 & t~pos("LXSDX") > 0, t
say passed "passed," failed "failed"
exit (failed > 0)
machine: procedure
  use arg text
  return .AsmMachines~build("ppc64", (" "text "/ blr")~makeArray("/"))
state: procedure
  use arg m
  t = ""
  do i = 1 to 7; t = t m~cpu~at("F"i); end
  return t m~cpu~at("VSXLOW") m~cpu~at("R6")
reg: procedure expose passed failed
  use arg what, text, r, want
  m = machine(text); how = m~run(200); got = ""
  if how == "RETURNED" then do; got = strip(m~cpu~at(r)~d2x(16), "L", "0"); if got == "" then got = "0"; end
  why = ""; if how \== "RETURNED" then if m~fault \== .nil then why = m~fault~code m~fault~message
  call check what, got == want, how got why; return
undefined: procedure expose passed failed
  use arg what, text
  m = machine(text); how = m~run(200); t = ""; if m~fault \== .nil then t = m~fault~code
  call check "undefined" what, how \== "RETURNED" & t~pos("UNINITIALI") > 0, how t
  return
check: procedure expose passed failed
  if arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); if arg(3, "E") then say "   got:" arg(3); return
::requires "AsmMachines.cls"
::requires "AsmState.cls"
::options digits 30
