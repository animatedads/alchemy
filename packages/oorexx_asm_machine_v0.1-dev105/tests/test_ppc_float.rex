/* test_ppc_float.rex - the ppc64 chip: floating-point registers that are loaded, stored and moved (no arithmetic),
 * the synchronizing instructions, and bit marks that travel through a save slot in memory.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The expected bits of LFS are those of IEEE 754: a single-precision number as a double, which is exact. */
numeric digits 30; passed = 0; failed = 0
call gives "0.5 as a single becomes 0.5 as a double", " lis r4,0x3f00 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "3FE0000000000000"
call gives "-2.0", " lis r4,0xc000 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "C000000000000000"
call gives "1.1 as a single (0x3F8CCCCD): the fraction is moved, not rounded", " lis r4,0x3f8c / ori r4,r4,0xcccd / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "3FF19999A0000000"
call gives "zero", " li r4,0 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "0000000000000000"
call gives "minus zero", " lis r4,0x8000 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "8000000000000000"
call gives "infinity", " lis r4,0x7f80 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "7FF0000000000000"
call gives "not a number keeps its fraction", " lis r4,0x7fc0 / ori r4,r4,1 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "7FF8000020000000"
call gives "the smallest single (a denormalized number, 2 to the power -149)", " li r4,1 / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "36A0000000000000"
call gives "the largest denormalized single (0x007FFFFF)", " lis r4,0x7f / ori r4,r4,0xffff / stw r4,-8(r1) / lfs f1,-8(r1) / stfd f1,-16(r1) / ld r3,-16(r1) / blr", "380FFFFFC0000000"
call gives "LFSX", " lis r4,0x4120 / stw r4,-8(r1) / li r5,-8 / lfsx f2,r1,r5 / stfd f2,-16(r1) / ld r3,-16(r1) / blr", "4024000000000000"
call gives "LFD, FMR and STFD move 64 bits as they are", " lis r4,0x1234 / ori r4,r4,0x5678 / sldi r4,r4,32 / ori r4,r4,0x9abc / std r4,-8(r1) / lfd f3,-8(r1) / fmr f31,f3 / stfd f31,-24(r1) / ld r3,-24(r1) / blr", "1234567800009ABC"
call gives "the indexed and the update forms", " li r4,77 / std r4,-8(r1) / li r5,-8 / lfdx f4,r1,r5 / addi r6,r1,-40 / stfdu f4,8(r6) / ld r3,0(r6) / blr", "000000000000004D"
call gives "the number alone names a register, as the tools of IBM and GNU write it", " li r4,5 / std r4,-8(r1) / lfd 9,-8(r1) / stfd 9,-16(r1) / ld r3,-16(r1) / blr", "0000000000000005"
m = .AsmMachines~build("ppc64", " stfd f14,-8(r1) / ld r3,-8(r1) / blr"~makeArray("/")); how = m~run(100)
call check "a register that was never loaded is stored as bytes without a value, and the program may do that", how == "RETURNED" & m~cpu~register("R3")[2]~pos("1") = 0, how m~cpu~register("R3")[2]
m = .AsmMachines~build("ppc64", " stfd f14,-8(r1) / ld r3,-8(r1) / cmpdi r3,0 / beq out /out: blr"~makeArray("/")); how = m~run(100)
call check "but to decide something by it is refused", why(m, how)~pos("UNINITIALISED") = 1, how
m = .AsmMachines~build("ppc64", " li r4,3 / stw r4,-8(r1) / lfs f1,-10(r1) / blr"~makeArray("/")); how = m~run(100)
call check "LFS of a word that is known in part gives a register without a value", how == "RETURNED" & m~cpu~register("F1")[2]~pos("1") = 0, how m~cpu~register("F1")[2]
m = .AsmMachines~build("ppc64", " li r3,1 / sync / lwsync / isync / addi r3,r3,1 / blr"~makeArray("/")); how = m~run(100)
call check "SYNC, LWSYNC and ISYNC have nothing to do on one processor", how == "RETURNED" & m~cpu~resultValue = 2, how
do while m~steps > 0; ignore = m~back; end; how = m~run(100); call check "and stepping back over them works", how == "RETURNED" & m~cpu~resultValue = 2, how
say "one field of CR through a save slot"
save = " li r5,7 / cmpdi cr2,r5,7 / mfocrf r12,32 / stw r12,8(r1) / cmpdi cr2,r5,9 / lwz r12,8(r1) / mtocrf 32,r12 / li r3,0 / bne cr2,out / li r3,1 /out: blr"
call gives "MFOCRF, STW, LWZ, MTOCRF: the field comes back with its value", save, "0000000000000001"
m = .AsmMachines~build("ppc64", " li r5,7 / cmpdi cr2,r5,7 / mfocrf r12,32 / stw r12,8(r1) / li r6,0 / stb r6,9(r1) / lwz r12,8(r1) / mtocrf 32,r12 / bne cr2,out /out: blr"~makeArray("/")); how = m~run(100)
call check "bytes that were written over since do not bring the marks back", how == "RETURNED" | (why(m, how)~pos("UNINITIALISED") = 1), how
m = .AsmMachines~build("ppc64", " li r5,7 / cmpdi cr2,r5,7 / mfocrf r12,32 / stw r12,8(r1) / lwz r12,8(r1) / mtocrf 16,r12 / bne cr3,out /out: blr"~makeArray("/")); how = m~run(100)
call check "the other bits of the saved word stay without a value: CR3 from it is refused", why(m, how)~pos("UNINITIALISED") = 1 & why(m, how)~pos("CR3") > 0, how
m = .AsmMachines~build("ppc64", save~makeArray("/")); ignore = m~run(100); n = m~steps; do while m~steps > 3; ignore = m~back; end; how = m~run(100)
call check "stepped back before the store and run again: the same answer", how == "RETURNED" & m~cpu~resultValue = 1 & m~steps = n, how
say passed "passed," failed "failed"
exit failed > 0
gives: procedure expose passed failed
  numeric digits 30
  use arg what, text, hex
  m = .AsmMachines~build("ppc64", text~makeArray("/")); how = m~run(1000); got = how
  if how == "RETURNED" then got = m~cpu~register("R3")[1]~d2x(16); else if how == "REFUSED" then got = how m~fault~code m~fault~message
  call check what, got == hex, got; return
why: procedure
  use arg m, how
  if how \== "REFUSED" then return ""; return m~fault~code m~fault~message
check: procedure expose passed failed
  if arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); if arg(3, "E") then say "   got:" arg(3); return
::requires "AsmMachines.cls"
