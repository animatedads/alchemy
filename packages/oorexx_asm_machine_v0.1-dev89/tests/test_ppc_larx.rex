/* test_ppc_larx.rex - byte and halfword load-and-reserve and store-conditional of the ppc64 chip.  Architecture: Tom Dyer.
 * Code: Claude (Sonnet 5.6).  Expected values are worked by hand; the encodings were compared with the assembler of LLVM 18. */
passed = 0; failed = 0
base = "li r3,0x1234 / std r3,-16(r1) / std r3,-8(r1) / addi r5,r1,-16 / addi r8,r1,-8 / li r4,0x77 /"
done = "/ mfcr r6 / rlwinm r6,r6,3,31,31"                 /* R6 = 1 when the store was made (CR0 EQ) */
call reg "LBARX loads one byte, zero-extended", base "addi r9,r1,-9 / li r10,-2 / stb r10,0(r9) / lbarx r6,0,r9", "R6", "FE"
call reg "LHARX loads two bytes (big-endian 0x1234 at offset 6)", base "addi r9,r5,6 / lharx r6,0,r9", "R6", "1234"
call reg "STBCX. after LBARX stores", base "addi r9,r5,7 / lbarx r6,0,r9 / stbcx. r4,0,r9" done, "R6", "1"
call reg "and stores exactly one byte", base "addi r9,r5,7 / lbarx r6,0,r9 / stbcx. r4,0,r9 / ld r6,-16(r1)", "R6", "1277"
call reg "STHCX. after LHARX stores two bytes", base "addi r9,r5,6 / lharx r6,0,r9 / sthcx. r4,0,r9 / ld r6,-16(r1)", "R6", "77"
call reg "STBCX. without a reservation does not store", base "stbcx. r4,0,r5" done, "R6", "0"
call reg "a second STBCX. does not store", base "lbarx r6,0,r5 / stbcx. r4,0,r5 / stbcx. r4,0,r5" done, "R6", "0"
call refused "STWCX. under a byte reservation", base "lbarx r6,0,r5 / stwcx. r4,0,r5"
call refused "STBCX. under a word reservation", base "lwarx r6,0,r5 / stbcx. r4,0,r5"
call refused "STHCX. under a byte reservation", base "lbarx r6,0,r5 / sthcx. r4,0,r5"
call refused "STBCX. to another address than reserved", base "lbarx r6,0,r5 / stbcx. r4,0,r8"
call reg "STWCX. to another address is not stored, as before", base "lwarx r6,0,r5 / stwcx. r4,0,r8" done, "R6", "0"
text = base "lbarx r6,0,r5 / stbcx. r4,0,r5 / lharx r7,0,r5 / sthcx. r4,0,r5 / nop"
a = machine(text); b = machine(text); b~cpu~shortWay = .false
ha = a~run(200); hb = b~run(200)
call check "short way and general way agree", a~steps = b~steps & a~cpu~at("R6") == b~cpu~at("R6") & a~cpu~at("R7") == b~cpu~at("R7") & a~cpu~at("RESERVED") == b~cpu~at("RESERVED"), ha hb
do while a~back; end
call check "and the run steps back to the start", a~steps = 0, a~steps
say passed "passed," failed "failed"
exit (failed > 0)
refused:
  procedure expose passed failed
  use arg name, text
  m = machine(text "/ nop"); how = m~run(200)
  if how == "REFUSED" then do; call check name "is refused by name", m~fault~code == "UNDEFINED_RESULT", m~fault~code m~fault~message; return; end
  call check name "is refused by name", .false, how
  return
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
