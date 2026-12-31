/* test_ppc_fpu.rex - the floating-point facility of the ppc64 chip: answers, FPSCR bit by bit, what is refused, what has no value.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The expected bits come from the Power ISA 3.0 B, Book I chapter 4, and from IEEE 754; tests/witness/float_ppc.py asks
 * QEMU and this processor about thousands of random cases.  FPSCR is written as its 32 bits, FX first:
 * FX 80000000 FEX 40000000 VX 20000000 OX 10000000 UX 08000000 ZX 04000000 XX 02000000 VXSNAN 01000000 VXISI 00800000
 * VXIDI 00400000 VXZDZ 00200000 VXIMZ 00100000 VXVC 00080000 FR 00040000 FI 00020000 FPRF 0001F000 VXSQRT 00000200
 * VXCVI 00000100 VE 80 OE 40 UE 20 ZE 10 XE 08 NI 04 RN 03. */
numeric digits 30
passed = 0; failed = 0
one = "3FF0000000000000"; two = "4000000000000000"; three = "4008000000000000"; tenth = "3FB999999999999A"; inf = "7FF0000000000000"; ninf = "FFF0000000000000"
qnan = "7FF8000000000000"; snan = "7FF4000000000000"; max = "7FEFFFFFFFFFFFFF"; tiny = "0000000000000001"; zero = "0000000000000000"; nzero = "8000000000000000"
say "arithmetic, and what FPSCR says of it"
call gives "1 + 2 = 3, exact: +normal", "fadd f1,f2,f3", one, two, , "4008000000000000", "00004000"
call gives "1 + 0.1: inexact, rounded up", "fadd f1,f2,f3", one, tenth, , "3FF199999999999A", "82064000"
call gives "the same toward zero: not incremented", "fadd f1,f2,f3", one, tenth, , "3FF1999999999999", "82024001", 1
call gives "1 / 3 to nearest", "fdiv f1,f2,f3", one, three, , "3FD5555555555555", "82024000"
call gives "1 / 3 upward", "fdiv f1,f2,f3", one, three, , "3FD5555555555556", "82064002", 2
call gives "-1 / 3 downward: the magnitude grows, FR is 1", "fdiv f1,f2,f3", "BFF0000000000000", three, , "BFD5555555555556", "82068003", 3
call gives "1 / 0: zero divide, +infinity", "fdiv f1,f2,f3", one, zero, , inf, "84005000"
call gives "0 / 0: invalid, the NaN of the book", "fdiv f1,f2,f3", zero, zero, , qnan, "A0211000"
call gives "infinity - infinity", "fsub f1,f2,f3", inf, inf, , qnan, "A0811000"
call gives "infinity * 0", "fmul f1,f2,f4", inf, , zero, qnan, "A0111000"
call gives "the square root of -2", "fsqrt f1,f3", , "C000000000000000", , qnan, "A0011200"
call gives "the square root of -0 is -0", "fsqrt f1,f3", , nzero, , nzero, "00012000"
call gives "a signalling NaN goes on, made quiet: frA before frB", "fadd f1,f2,f3", snan, "7FF8000000000123", , "7FFC000000000000", "A1011000"
call gives "a quiet NaN in frB goes on with what it carries, and nothing is raised", "fmul f1,f2,f4", one, , "FFF8000000000123", "FFF8000000000123", "00011000"
call gives "the largest number doubled: overflow to infinity", "fadd f1,f2,f3", max, max, , inf, "92025000", , "FFFBFFFF"
call gives "the same toward zero: the largest number", "fadd f1,f2,f3", max, max, , max, "92024001", 1, "FFFBFFFF"
call gives "the smallest number halved: underflow, to zero", "fmul f1,f2,f4", tiny, , "3FE0000000000000", zero, "8A022000"
call gives "the same upward: the smallest number again", "fmul f1,f2,f4", tiny, , "3FE0000000000000", tiny, "8A074002", 2
call gives "a denormalized result that is exact is no underflow", "fmul f1,f2,f4", "0010000000000000", , "3FE0000000000000", "0008000000000000", "00014000"
call gives "x - x is +0, and -0 when rounding down", "fsub f1,f2,f3", three, three, , nzero, "00012003", 3
call gives "fused: (1 + 2**-52) * (1 - 2**-52) - 1 is -2**-104, which a product rounded first would lose", "fmadd f1,f2,f4,f3", "3FF0000000000001", "BFF0000000000000", "3FEFFFFFFFFFFFFE", "B970000000000000", "00008000"
call gives "FNMSUB is FMSUB with the other sign", "fnmsub f1,f2,f4,f3", two, one, three, "C014000000000000", "00008000"
call gives "FNMADD rounds first and takes the other sign after: upward, -(0.5 + a little) is -0.5 up to ... +0.5 as the book has it", "fnmadd f1,f2,f4,f3", "3690000000000000", "BFE0000000000000", "C0D6FA1555555555", "3FE0000000000000", "82024002", 2
call gives "single precision: 1/3 is rounded to 24 bits", "fdivs f1,f2,f3", one, three, , "3FD5555560000000", "82064000"
call gives "single: 16777216 + 1 is a tie, to even", "fadds f1,f2,f3", "4170000000000000", one, , "4170000000000000", "82024000"
call gives "single: a result below 2**-126 is denormalized by the measure of a single", "fmuls f1,f2,f4", "3810000000000000", , "3FE0000000000000", "3800000000000000", "00014000"
call gives "FRSP: the least bit of a double is lost", "frsp f1,f3", , "3FF0000000000001", , one, "82024000"
call gives "FRSP of a quiet NaN keeps what a single holds", "frsp f1,f3", , "7FF8000012345678", , "7FF8000000000000", "00011000"
say "conversions"
call gives "FCTIW of 2.5 to nearest even: 2", "fctiw f1,f3", , "4004000000000000", , "????????00000002", "82020000", , "FFFE0FFF"
call gives "FCTIWZ of -2.9: -2", "fctiwz f1,f3", , "C007333333333333", , "????????FFFFFFFE", "82020000", , "FFFE0FFF"
call gives "FCTIW of 2**31: too large, 7FFF FFFF", "fctiw f1,f3", , "41E0000000000000", , "????????7FFFFFFF", "A0000100", , "FFFE0FFF"
call gives "FCTIW of a NaN: 8000 0000", "fctiwz f1,f3", , qnan, , "????????80000000", "A0000100", , "FFFE0FFF"
call gives "FCTIDZ of -2**63 is exact", "fctidz f1,f3", , "C3E0000000000000", , "8000000000000000", "00000000", , "FFFE0FFF"
call gives "FCTIDUZ of -1: nothing below 0", "fctiduz f1,f3", , "BFF0000000000000", , zero, "A0000100", , "FFFE0FFF"
call gives "FCTIWU upward of 0.5: 1", "fctiwu f1,f3", , "3FE0000000000000", , "????????00000001", "82060002", 2, "FFFE0FFF"
call gives "FCFID of 2**53 + 1: inexact, to even", "fcfid f1,f3", , "0020000000000001", , "4340000000000000", "82024000"
call gives "FCFIDU of all ones: 2**64", "fcfidu f1,f3", , "FFFFFFFFFFFFFFFF", , "43F0000000000000", "82064000"
call gives "FCFIDS of 16777217: a single cannot hold it", "fcfids f1,f3", , "0000000001000001", , "4170000000000000", "82024000"
call gives "FCFID of -1", "fcfid f1,f3", , "FFFFFFFFFFFFFFFF", , "BFF0000000000000", "00008000"
call gives "FRIN: 2.5 away from zero, and never inexact", "frin f1,f3", , "4004000000000000", , three, "00004000"
call gives "FRIM of -2.5", "frim f1,f3", , "C004000000000000", , "C008000000000000", "00008000"
call gives "FRIZ of -0.3 is -0", "friz f1,f3", , "BFD3333333333333", , nzero, "00012000"
call gives "FRIP of 2.1", "frip f1,f3", , "4000CCCCCCCCCCCD", , three, "00004000"
say "signs, select, compare"
call gives "FNEG", "fneg f1,f3", , one, , "BFF0000000000000", "00000000"
call gives "FNABS of a NaN changes its sign only", "fnabs f1,f3", , qnan, , "FFF8000000000000", "00000000"
call gives "FCPSGN: the sign of frA, the rest of frB", "fcpsgn f1,f2,f3", nzero, three, , "C008000000000000", "00000000"
call gives "FSEL: frA >= 0 chooses frC", "fsel f1,f2,f4,f3", zero, one, two, two, "00000000"
call gives "FSEL: -0 is >= 0", "fsel f1,f2,f4,f3", nzero, one, two, two, "00000000"
call gives "FSEL: a NaN chooses frB", "fsel f1,f2,f4,f3", qnan, one, two, one, "00000000"
call field "FCMPU 1 < 2: LT in CR3 and in FPCC", "fcmpu cr3,f2,f3", one, two, 8, "00008000"
call field "FCMPU equal: +0 and -0", "fcmpu cr3,f2,f3", zero, nzero, 2, "00002000"
call field "FCMPU with a quiet NaN: unordered, nothing raised", "fcmpu cr3,f2,f3", qnan, two, 1, "00001000"
call field "FCMPO with a quiet NaN: VXVC", "fcmpo cr3,f2,f3", qnan, two, 1, "A0081000"
call field "FCMPO with a signalling NaN: VXSNAN and VXVC", "fcmpo cr3,f2,f3", snan, two, 1, "A1081000"
call field "FCMPU with a signalling NaN: VXSNAN only", "fcmpu cr3,f2,f3", snan, two, 1, "A1001000"
say "FPSCR"
call text "a dot form copies FX FEX VX OX to CR1", start() " / fdiv. f1,f2,f3 / mfcr r3 / blr", zero, zero, "A000000", 1
call fpscr "the exception bits stay: a second inexact result does not set FX again", start() " / fadd f1,f2,f3 / mtfsb0 0 / fadd f1,f2,f3 / blr", one, tenth, "02064000"
call fpscr "MTFSB1 of an exception bit sets FX too, and VX is the sum of its causes", start() " / mtfsb1 9 / blr", , , "A0400000"
call fpscr "MTFSB1 of FEX or VX does nothing", start() " / mtfsb1 1 / mtfsb1 2 / blr", , , "00000000"
call fpscr "MTFSFI writes one field; FX only as given", start() " / mtfsfi 1,15 / blr", , , "2F000000"
call fpscr "MTFSF with the mask 0x0F writes the lower half only", start() " / mtfsf 0x0f,f2 / blr", "00000000FFFFFF03", , "2000F703", "FFFFF7FF"
call text "MCRFS copies a field and clears its exception bits", start() " / fdiv f1,f2,f3 / mcrfs cr3,cr1 / mfcr r3 / mffs f5 / stfd f5,-8(r1) / ld r4,-8(r1) / blr", one, zero, "80005000", 2
call text "MFFS reads what MTFSF wrote", start() " / mtfsfi 7,2 / mffs f1 / stfd f1,-8(r1) / ld r3,-8(r1) / blr", , , "2", 1
call refused "an exception that is enabled and happens is refused by name", start() " / mtfsb1 27 / fdiv f1,f2,f3 / blr", one, zero, "NOT_MODELLED", "enabled"
call refused "so is one that is enabled after it happened", start() " / fdiv f1,f2,f3 / mtfsb1 27 / blr", one, zero, "NOT_MODELLED", "enabled"
call fpscr "an enabled exception that does not happen is nothing", start() " / mtfsb1 27 / fadd f1,f2,f3 / blr", one, two, "00004010"
call refused "the non-IEEE mode is refused by name", start() " / mtfsb1 29 / blr", , , "NOT_MODELLED", "non-IEEE"
call refused "an estimate is not on this chip", " fres f1,f3", , , "NOT_ON_THIS_CHIP", "estimate"
call refused "nor a vector instruction", " lxvd2x 0,3,4", , , "NOT_ON_THIS_CHIP", "vector"
say "what has no value"
m = machine(" fadd f1,f2,f3 / blr", one, two); how = m~run(100)
call check "a called function has the modes of the ABI: it can compute at once", how == "RETURNED" & hex(m, "F1") == three, how hex(m, "F1")
call check "and status bits that nobody has set: FX is not known", m~cpu~at("K.FPSCR.BITS")~left(1) == "0" & m~cpu~at("K.FPSCR.BITS")~substr(14, 7) == "1111111", m~cpu~at("K.FPSCR.BITS")
m = machine(" fadd. f1,f2,f3 / bne cr1,out /out: blr", one, two); how = m~run(100)
call check "to branch on them is refused", how == "REFUSED" & why(m)~pos("UNINITIALISED") = 1, how why(m)
m = machine(" fadd f1,f2,f9 / stfd f1,-8(r1) / blr", one); how = m~run(100)
call check "an operand that was never loaded gives a result without a value, and the program goes on", how == "RETURNED" & m~cpu~register("F1")[2] == "00000000" & m~cpu~at("K.FPSCR.BITS")~substr(14, 7) == "0000000", how m~cpu~register("F1")[2]
m = machine(start() " / fadds f1,f2,f3 / blr", "3FF0000000000001", one); how = m~run(100)
call check "a single-precision instruction with an operand that no single holds: the book leaves it undefined, and it has no value", how == "RETURNED" & m~cpu~register("F1")[2] == "00000000", how m~cpu~register("F1")[2]
m = machine(start() " / fcmpu cr3,f2,f9 / bgt cr3,out /out: blr", one); how = m~run(100)
call check "a compare with such an operand leaves the field without a value", how == "REFUSED" & why(m)~pos("CR3") > 0, how why(m)
m = machine(start() " / fctiw f1,f3 / stfd f1,-8(r1) / lwz r3,-8(r1) / cmpwi r3,0 / blr", , two); how = m~run(100)
call check "the upper half after FCTIW is undefined: to compare it is refused", how == "REFUSED" & why(m)~pos("UNINITIALISED") = 1, how why(m)
say "memory"
call text "STFS and LFS: 0.1 as a single and back", start() " / frsp f2,f2 / stfs f2,-8(r1) / lwz r3,-8(r1) / lfs f1,-8(r1) / blr", tenth, , "3DCCCCCD", 1
call text "STFS of a denormalized single: the bits move down", start() " / stfs f2,-8(r1) / lwz r3,-8(r1) / blr", "36A0000000000000", , "1", 1
call text "the update forms move the base", start() " / addi r6,r1,-64 / stfsu f2,8(r6) / lfsux f1,r6,r7 / subf r3,r1,r6 / blr", one, , "FFFFFFFFFFFFFFD0", 1, " li r7,8 /"
call text "STFIWX stores the lower word", start() " / li r5,-8 / stfiwx f2,r1,r5 / lwz r3,-8(r1) / blr", "123456789ABCDEF0", , "9ABCDEF0", 1
call gives "LFIWAX extends the sign", " li r4,-5 / stw r4,-16(r1) / li r5,-16 / lfiwax f1,r1,r5", , , , "FFFFFFFFFFFFFFFB", "00000000"
call gives "LFIWZX does not", " li r4,-5 / stw r4,-16(r1) / li r5,-16 / lfiwzx f1,r1,r5", , , , "00000000FFFFFFFB", "00000000"
say "stepping back, and a frozen machine"
m = machine(start() " / fdiv f1,f2,f3 / fadd f5,f1,f2 / blr", one, three); how = m~run(100); n = m~steps; a = hex(m, "F5") hex(m, "FPSCR")
do while m~steps > n - 3; ignore = m~back; end; b = hex(m, "FPSCR")~right(8); how = m~run(100)
call check "FPSCR goes back with the registers, and forward again", b == "00000000" & (hex(m, "F5") hex(m, "FPSCR")) == a, b a
m = machine(start() " / mtfsfi 7,3 / fdiv f1,f2,f3 / fadd f5,f1,f2 / blr", one, three); ignore = m~run(100); want = hex(m, "F5") hex(m, "FPSCR")
m = machine(start() " / mtfsfi 7,3 / fdiv f1,f2,f3 / fadd f5,f1,f2 / blr", one, three); do while m~cpu~register("FPSCR")[1] // 4 \= 3; ignore = m~step; end
m2 = .AsmState~new~thaw(.AsmState~new~freeze(m)~encoded); how = m2~run(100)
call check "a frozen machine keeps its rounding mode", how == "RETURNED" & (hex(m2, "F5") hex(m2, "FPSCR")) == want, how hex(m2, "F5") hex(m2, "FPSCR")
say "compares and signs on the short way give what the general way gives"
vals = .array~of(zero, nzero, one, two, tenth, inf, ninf, qnan, snan, max, tiny, "BFF0000000000000", "8000000000000001", "FFF8000000000123", "C008000000000000", "3FF0000000000001")
call random 1, 2, 20261231
do t over "41DFFFFFFFC00000 41DFFFFFFFE00000 41E0000000000000 C1E0000000000000 C1E0000000200000 C1E0000000100000 43E0000000000000 C3E0000000000000 43DFFFFFFFFFFFFF 3FE0000000000000 BFE0000000000000 3FF8000000000000 4004000000000000 C004000000000000 3FDFFFFFFFFFFFFF 412E848080000000 C12E848180000000"~makeArray(" "); vals~append(t); end
do i = 1 to 12; vals~append(d2x(random(1017, 1090) + 2048 * random(0, 1), 3) || d2x(random(0, 65535), 4) || d2x(random(0, 65535), 4) || d2x(random(0, 65535), 4)~left(3) || d2x(random(0, 3) * 4, 2)); end
do i = 1 to 24; vals~append(d2x(random(0, 65535), 4) || d2x(random(0, 65535), 4) || d2x(random(0, 65535), 4) || d2x(random(0, 65535), 4)); end
bad = 0; first = ""; taken = 0; n = 0; backBad = 0
prog = start() " / fcmpu cr3,f2,f3 / fneg f5,f2 / fctiwz f8,f2 / fcmpo cr6,f3,f2 / fabs f6,f3 / fctid f9,f3 / fadd f10,f2,f3 / fnabs f7,f2 / mtfsfi 7,"i // 4" / fctiw f11,f3 / fmul f12,f2,f2 / fctidz f13,f2 / fcmpu cr0,f5,f6 / fctiw f14,f2 / fcpsgn f15,f2,f3 / fsel f16,f2,f3,f2 / fsqrt f17,f2 / frsp f20,f2 / frsp f21,f3 / fmadds f22,f20,f21,f20 / fmsubs f23,f20,f21,f21 / fnmadds f24,f21,f20,f20 / fnmsubs f25,f21,f21,f20 / fsqrts f26,f20 / frin f27,f2 / friz f28,f3 / frip f29,f2 / frim f30,f3 / fsqrt f31,f3 / blr"
do i = 1 to vals~items
  do j = i to vals~items by 3
    ma = machine(prog, vals[i], vals[j]); mb = machine(prog, vals[i], vals[j]); mb~cpu~shortWay = .false
    at0 = ma~cpu~register("CR")[1] hex(ma, "FPSCR"); n0 = ma~steps
    ha = ma~run(300); hb = mb~run(300); n += 1; taken += ma~cpu~shortTaken
    ta = ha ma~cpu~register("CR")[1] ma~cpu~register("CR")[2] hex(ma, "FPSCR") hex(ma, "F5") hex(ma, "F6") hex(ma, "F7") hex(ma, "F8") hex(ma, "F9") hex(ma, "F10") hex(ma, "F11") hex(ma, "F12") hex(ma, "F13") hex(ma, "F14") hex(ma, "F15") hex(ma, "F16") hex(ma, "F17") hex(ma, "F20") hex(ma, "F21") hex(ma, "F22") hex(ma, "F23") hex(ma, "F24") hex(ma, "F25") hex(ma, "F26") hex(ma, "F27") hex(ma, "F28") hex(ma, "F29") hex(ma, "F30") hex(ma, "F31") ma~cpu~register("FPSCR")[2] ma~cpu~register("F8")[2] ma~steps
    tb = hb mb~cpu~register("CR")[1] mb~cpu~register("CR")[2] hex(mb, "FPSCR") hex(mb, "F5") hex(mb, "F6") hex(mb, "F7") hex(mb, "F8") hex(mb, "F9") hex(mb, "F10") hex(mb, "F11") hex(mb, "F12") hex(mb, "F13") hex(mb, "F14") hex(mb, "F15") hex(mb, "F16") hex(mb, "F17") hex(mb, "F20") hex(mb, "F21") hex(mb, "F22") hex(mb, "F23") hex(mb, "F24") hex(mb, "F25") hex(mb, "F26") hex(mb, "F27") hex(mb, "F28") hex(mb, "F29") hex(mb, "F30") hex(mb, "F31") mb~cpu~register("FPSCR")[2] mb~cpu~register("F8")[2] mb~steps
    if ta \== tb then do; bad += 1; if first == "" then first = vals[i] vals[j] ":" ta "/" tb; end
    do while ma~steps > n0; ignore = ma~back; end
    if (ma~cpu~register("CR")[1] hex(ma, "FPSCR")) \== at0 then backBad += 1
  end
end
call check "FCMPU FCMPO FNEG FABS FNABS FCTIW FCTIWZ FCTID FCTIDZ FCPSGN FSEL FSQRT(S) FMADDS FMSUBS FNMADDS FNMSUBS FRIN FRIZ FRIP FRIM, in each rounding mode:" n "pairs of numbers, with zeros, infinities and NaNs; the state is the same", bad = 0, bad first
call check "the short way was taken for them", taken > 3 * n, taken n
call check "a step back over them gives CR and FPSCR again", backBad = 0, backBad
say "the short way for normal doubles gives what the long way gives"
quick = .PowerFloat~new; long = .PowerFloat~new; long~short = 0; n = 0; bad = 0; first = ""; call random 1, 2, 20261229
do i = 1 to 600
  e1 = pick(i); e2 = e1; e3 = e1
  select case i // 6                         /* exponents: the same, near, far, at both ends of the range */
    when 0 then nop
    when 1 then e2 = e1 + random(0, 4) - 2
    when 2 then do; e2 = e1 - random(40, 70); e3 = e1 + random(0, 110) - 55; end
    when 3 then do; e2 = random(1, 2046); e3 = random(1, 2046); end
    when 4 then do; e1 = random(1, 60); e2 = random(1, 60) + 1000; e3 = random(1, 30); end
    otherwise do; e1 = 2046 - random(0, 3); e2 = 1023 + random(0, 3); e3 = 2046 - random(0, 60); end
  end
  e1 = min(2046, max(1, e1)); e2 = min(2046, max(1, e2)); e3 = min(2046, max(1, e3))
  a = double(e1, i); b = double(e2, i + 1); c = double(e3, i + 2)
  if i // 11 = 0 then b = a                  /* a difference of zero, a quotient of one */
  if i // 13 = 0 then b = (a + 9223372036854775808) // 18446744073709551616
  as = single(e1, i); bs = single(e2, i + 1)        /* the same exponents, cut to what a single holds */
  do rn = 0 to 3
    do op = 1 to 14
      select case op
        when 1 then do; x = quick~add(a, b, rn); y = long~add(a, b, rn); end
        when 2 then do; x = quick~add(a, b, rn, .false, .true); y = long~add(a, b, rn, .false, .true); end
        when 3 then do; x = quick~multiply(a, b, rn); y = long~multiply(a, b, rn); end
        when 4 then do; x = quick~divide(a, b, rn); y = long~divide(a, b, rn); end
        when 5 then do; x = quick~multiplyAdd(a, c, b, rn); y = long~multiplyAdd(a, c, b, rn); end
        when 7 then do; x = quick~add(as, bs, rn, .true); y = long~add(as, bs, rn, .true); end
        when 8 then do; x = quick~add(as, bs, rn, .true, .true); y = long~add(as, bs, rn, .true, .true); end
        when 9 then do; x = quick~multiply(as, bs, rn, .true); y = long~multiply(as, bs, rn, .true); end
        when 10 then do; x = quick~divide(as, bs, rn, .true); y = long~divide(as, bs, rn, .true); end
        when 11 then do; x = quick~toSingle(a, rn); y = long~toSingle(a, rn); end
        when 12 then do; x = quick~fromInteger(a, rn); y = long~fromInteger(a, rn); end
        when 13 then do; x = quick~fromInteger(b // 16777216 * 1024 + i, rn, .true); y = long~fromInteger(b // 16777216 * 1024 + i, rn, .true); end
        when 14 then do; x = quick~fromInteger(i * 7 - 2000 + 18446744073709551616 * (i < 286), rn); y = long~fromInteger(i * 7 - 2000 + 18446744073709551616 * (i < 286), rn); end
        otherwise do; x = quick~multiplyAdd(a, c, b, rn, .false, .true, .true); y = long~multiplyAdd(a, c, b, rn, .false, .true, .true); end
      end
      sgl = (op >= 7 & op <= 11) | op = 13
      n += 1; cx = x~fprf; if cx == .nil then cx = quick~classOf(x~bits, sgl)
      same = x~bits = y~bits & x~raised == y~raised & x~fr == y~fr & x~fi == y~fi & x~classed == y~classed & cx = long~classOf(y~bits, sgl)
      if \same then do; bad += 1; if first == "" then first = "operation" op "rn" rn a~d2x(16) b~d2x(16) c~d2x(16) "short" x~bits~d2x(16) x~raised x~fr x~fi "long" y~bits~d2x(16) y~raised y~fr y~fi; end
    end
  end
end
call check n "results of add, subtract, multiply, divide (double and single), the fused forms, a double to a single and a whole number to both, in the four rounding modes", bad = 0, bad "differ; the first:" first
say "square root, the fused forms in single and the round to a whole number: the short way against the long way"
n = 0; bad = 0; first = ""; took = 0; call random 1, 2, 20261231
do i = 1 to 500
  e1 = pick(i); if i // 3 = 0 then e1 = 1020 + random(0, 60)
  e1 = min(2046, max(1, e1))
  a = double(e1, i); if i // 5 = 0 then a = double(1023 + random(0, 53), i)
  es = 1023 + random(0, 40) - 20; if i // 4 = 0 then es = random(897, 1150)
  as = single(es, i); cs = single(min(1150, max(897, es + random(0, 6) - 3)), i + 1); bs = single(min(1150, max(897, es + random(0, 50) - 25)), i + 2)
  if i // 7 = 0 then as = as // 9223372036854775808
  sq = i * i; if i // 9 = 0 then a = quick~fromInteger(sq, 0)~bits            /* an exact root */
  do rn = 0 to 3
    do kind over .array~of(26, 27, 28, 29, 30, 31, 32, 33, 34, 35)
      v = a; if kind = 27 then v = as
      select case kind
        when 26, 27 then x = quick~shortly(kind, v, v, rn)
        when 28, 29, 30, 31 then x = quick~shortly(kind, as, bs, rn, cs)
        otherwise x = quick~shortly(kind, v, v, rn)
      end
      if x == .nil then iterate
      took += 1
      select case kind
        when 26 then y = long~squareRoot(v, rn)
        when 27 then y = long~squareRoot(v, rn, .true)
        when 28 then y = long~multiplyAdd(as, cs, bs, rn, .true)
        when 29 then y = long~multiplyAdd(as, cs, bs, rn, .true, .true)
        when 30 then y = long~multiplyAdd(as, cs, bs, rn, .true, .false, .true)
        when 31 then y = long~multiplyAdd(as, cs, bs, rn, .true, .true, .true)
        otherwise y = long~toWhole(v, word("4 1 2 3", kind - 31))
      end
      sgl = kind >= 27 & kind <= 31
      n += 1; cx = x~fprf; if cx == .nil then cx = quick~classOf(x~bits, sgl)
      same = x~bits = y~bits & x~raised == y~raised & x~fr == y~fr & x~fi == y~fi & x~classed == y~classed & cx = long~classOf(y~bits, sgl)
      if \same then do; bad += 1; if first == "" then first = "kind" kind "rn" rn v~d2x(16) as~d2x(16) cs~d2x(16) bs~d2x(16) "short" x~bits~d2x(16) x~raised x~fr x~fi "long" y~bits~d2x(16) y~raised y~fr y~fi; end
    end
  end
end
call check n "results, the same both ways", bad = 0, bad "differ; the first:" first
call check "the short way took most of them", took > 12000, took
say passed "passed," failed "failed"
exit failed > 0
pick: procedure
  return random(1, 2046)
single: procedure                            /* a double that a single holds: the exponent brought into its range, 23 bits of fraction */
  use arg e, i
  e = 897 + (e + i) // 254
  if i // 9 = 0 then e = 897 + i // 4; if i // 10 = 0 then e = 1150 - i // 3
  f = random(0, 8388607); if i // 5 = 0 then f = random(0, 15) * 524288
  return random(0, 1) * 9223372036854775808 + e * 4503599627370496 + f * 536870912
double: procedure                            /* a normal double with this exponent field; fractions with few bits set now and then, so that results are exact */
  use arg e, i
  f = random(0, 67108863) * 67108864 + random(0, 67108863)
  if i // 5 = 0 then f = random(0, 255) * 17592186044416
  return random(0, 1) * 9223372036854775808 + e * 4503599627370496 + f
/* the instructions that put a double into a register: through R4 and the stack */
load: procedure
  use arg r, h
  return " lis r4,0x"h~left(4) "/ ori r4,r4,0x"h~substr(5, 4) "/ sldi r4,r4,32 / oris r4,r4,0x"h~substr(9, 4) "/ ori r4,r4,0x"h~right(4) "/ std r4,-8(r1) / lfd" r",-8(r1) /"
start: return " li r4,0 / std r4,-8(r1) / lfd f0,-8(r1) / mtfsf 255,f0"       /* FPSCR is 0 and known */
machine: procedure
  use arg text, f2 = "", f3 = "", f4 = "", before = ""
  t = before; if f2 \== "" then t = t load("f2", f2); if f3 \== "" then t = t load("f3", f3); if f4 \== "" then t = t load("f4", f4)
  return .AsmMachines~build("ppc64", (t text)~makeArray("/"))
hex: procedure
  use arg m, r
  v = m~cpu~register(r); n = 16; if r == "FPSCR" then n = 8; return v[1]~d2x(n)
why: procedure
  use arg m
  if m~status \== "REFUSED" then return ""; return m~fault~code m~fault~message
/* one instruction after FPSCR was set to the rounding mode: F1, with ? for what has no value, and FPSCR under a mask */
gives: procedure expose passed failed
  use arg what, text, f2 = "", f3 = "", f4 = "", want, fpscr, rn = 0, mask = "FFFFFFFF"
  m = machine(start() "/ mtfsfi 7,"rn "/" text "/ blr", f2, f3, f4); how = m~run(200)
  if how \== "RETURNED" then do; call check what, .false, how why(m); return; end
  v = m~cpu~register("F1"); got = v[1]~d2x(16); k = v[2]
  do i = 1 to 8; if k~subchar(i) == "0" then got = got~overlay("??", 17 - 2 * i); end
  f = c2x(bitand(x2c(hex(m, "FPSCR")), x2c(mask))); w = c2x(bitand(x2c(fpscr), x2c(mask)))
  call check what, got == want & f == w, "F1" got "FPSCR" f "; expected" want w; return
field: procedure expose passed failed
  use arg what, text, f2, f3, code, fpscr
  m = machine(start() "/" text "/ blr", f2, f3); how = m~run(200)
  call check what, how == "RETURNED" & m~cpu~register("CR")[1] % 65536 // 16 = code & hex(m, "FPSCR") == fpscr, how m~cpu~register("CR")[1]~d2x(8) hex(m, "FPSCR") why(m); return
fpscr: procedure expose passed failed
  use arg what, text, f2 = "", f3 = "", want, mask = "FFFFFFFF"
  m = machine(text, f2, f3); how = m~run(200); f = c2x(bitand(x2c(hex(m, "FPSCR")), x2c(mask)))
  call check what, how == "RETURNED" & f == want, how f why(m); return
text: procedure expose passed failed
  use arg what, text, f2 = "", f3 = "", want, reg, before = ""
  m = machine(text, f2, f3, , before); how = m~run(200); got = ""
  if how == "RETURNED" then got = strip(m~cpu~register("R" || (reg + 2))[1]~d2x(16), "L", "0")
  call check what, got == want, how got why(m); return
refused: procedure expose passed failed
  use arg what, text, f2 = "", f3 = "", code, word
  signal on syntax name atOnce
  if f2 == "" & f3 == "" then m = .AsmMachines~build("ppc64", text~makeArray("/")); else m = machine(text, f2, f3)      /* a refusal of the assembler comes back here, not into a routine below */
  how = m~run(200); t = why(m); signal done
atOnce: o = condition("O"); a = o~additional; t = o~message; if a~isA(.Array) then if a~items > 0 then if a[1]~hasMethod("CODE") then t = a[1]~code a[1]~message
done: call check what, t~pos(code) = 1 & t~pos(word) > 0, t; return
check: procedure expose passed failed
  if arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); if arg(3, "E") then say "   got:" arg(3); return
::requires "AsmMachines.cls"
::requires "AsmState.cls"
