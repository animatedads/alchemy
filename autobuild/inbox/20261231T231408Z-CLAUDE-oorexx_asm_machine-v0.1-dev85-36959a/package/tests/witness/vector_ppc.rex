/* vector_ppc.rex - the chip's side of the witness for the vector facility: runs one instruction for each case that it reads,
 * and writes what the chip has afterwards.  vector_ppc.py makes the cases, runs QEMU, and compares.
 * A case: number, V2, V3, V4 (32 hexadecimal digits each), R5 (the index, hexadecimal), then the instruction.
 * The registers: V1 is the target, V2 V3 V4 the sources, R1 the stack; 32 bytes below the stack are memory with a pattern.
 * An answer: number, how the step ended, V1 and its marks (highest byte first), CR, its marks, VSCR, the 32 bytes and their marks.
 * With GENERAL=1 in the environment the chip takes its general way for every instruction; without it the short way where it has one.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
numeric digits 45
do while lines() > 0
  l = linein(); if l~strip \== "" then call one l
end
exit
one: procedure
  parse arg n v2 v3 v4 r5 text
  signal on syntax name broke
  m = .AsmMachines~build("ppc64", .array~of(text~strip, " blr")); c = m~cpu
  sp = c~register("R1")[1]; c~linuxStart(c~pc, sp); c~put("R5", x2d(r5))
  c~put("V2", x2d(v2)); c~put("V3", x2d(v3)); c~put("V4", x2d(v4)); c~put("V1", x2d("A1A2A3A4A5A6A7A8A9AAABACADAEAFA0"))
  m~memory~poke(sp - 32, xrange("40"x, "5F"x))
  if value("GENERAL", , "ENVIRONMENT") == "1" then c~shortWay = .false       /* GENERAL=1: the general way of the chip (dev72) */
  ok = m~step; how = "OK"; if m~status == "REFUSED" then how = m~fault~code
  mem = m~memory~read(sp - 32, 32); km = m~memory~known
  say n how c2x(d2c(c~register("V1")[1], 16)) c~register("V1")[2]~reverse c~register("CR")[1]~d2x(8) c~at("K.CR.BITS") c~register("VSCR")[1]~d2x(8) c2x(mem) km
  return
broke:
  o = condition("O"); t = o~message; a = o~additional; if a~isA(.Array) then if a~items > 0 then if a[1]~hasMethod("CODE") then t = a[1]~code a[1]~message
  say n "BROKE" t~space
  return
::requires "AsmMachines.cls"
