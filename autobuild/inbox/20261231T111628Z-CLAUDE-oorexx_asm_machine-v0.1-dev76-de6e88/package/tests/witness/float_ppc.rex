/* float_ppc.rex - the chip's side of the floating-point witnesses: runs one instruction for each case that it reads, and
 * writes what the chip has afterwards.  float_ppc.py makes the cases, runs QEMU and this processor, and compares.
 * A case: number, FPSCR, F2, F3, F4 (hexadecimal), a word for memory or "-", then the instruction.
 * The registers: F1 is the target, F2 F3 F4 the sources, cr3 the field of a compare, R1 the stack, R5 is -8.
 * An answer: number, how the step ended, F1 and its marks, FPSCR and its marks, CR and its marks, 8 bytes below the stack and their marks.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
numeric digits 30
do while lines() > 0
  l = linein(); if l~strip \== "" then call one l
end
exit
one: procedure
  parse arg n fpscr f2 f3 f4 word text
  signal on syntax name broke
  m = .AsmMachines~build("ppc64", .array~of(text~strip, " blr")); c = m~cpu
  sp = c~register("R1")[1]; c~linuxStart(c~pc, sp); c~put("R5", 18446744073709551608)
  c~put("F2", x2d(f2)); c~put("F3", x2d(f3)); c~put("F4", x2d(f4)); c~put("F1", x2d("1111111111111111"))
  c~fpscrWrite(x2b(fpscr), copies("1", 32))
  m~memory~poke(sp - 8, x2c("AAAAAAAA55555555")); if word \== "-" then m~memory~poke(sp - 8, x2c(word))
  ok = m~step; how = "OK"; if m~status == "REFUSED" then how = m~fault~code
  mem = m~memory~read(sp - 8, 8); km = m~memory~known
  say n how c~register("F1")[1]~d2x(16) c~register("F1")[2] c~register("FPSCR")[1]~d2x(8) c~at("K.FPSCR.BITS") c~register("CR")[1]~d2x(8) c~at("K.CR.BITS") c2x(mem) km
  return
broke:
  o = condition("O"); t = o~message; a = o~additional; if a~isA(.Array) then if a~items > 0 then if a[1]~hasMethod("CODE") then t = a[1]~code a[1]~message
  say n "BROKE" t~space
  return
::requires "AsmMachines.cls"
