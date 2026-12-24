/* machine.rex FILE -- a C program, compiled by gcc or clang, its machine code
 *  run by oorexx_asm_machine (Claude (Opus 5.6), lane rexxmas-asm) as it is:
 *  nothing is translated or assembled again.
 *  RW_COMPILER says how to compile; without it, gcc -O0.
 *  Architecture: Tom Dyer.  Adapter: Claude (Opus 5.6), 2026-12-24. */
parse arg file
if file == "--which" then do; say .AsmMachine~package~name; exit 0; end
parse source . . me
here = me~left(me~lastPos("/"))"../machine/"; t = "09"x
how = value("RW_COMPILER", , "ENVIRONMENT"); if how == "" then how = "gcc -O0"
elf = SysTempFileName("/tmp/rw-elf-?????")
flags = "-std=c17 -w -mno-sse -mno-mmx -mno-80387 -mno-avx -fno-stack-protector -fcf-protection=none -fno-asynchronous-unwind-tables -fno-pic -fno-pie -no-pie -ffreestanding -fno-builtin -nostdlib -static -Wl,--build-id=none -Wl,-e,entry"
address system how flags "-I'"here"' -T '"here"link.ld' -o" elf "'"file"' '"here"runtime.c' 1>&2"
if rc \= 0 then do; say "ERROR" || t || "did not compile"; exit 2; end
s = .stream~new(elf); s~open("READ"); b = s~charIn(1, s~chars); s~close; call SysFileDelete elf
signal on syntax name refused
p = .AsmProgram~new; at = le(33, 8); n = le(57, 2)
do i = 0 to n - 1                          /* the ELF program headers */
  h = at + i * 56 + 1
  if le(h, 4) \= 1 then iterate
  f = le(h + 4, 4); off = le(h + 8, 8); base = le(h + 16, 8); have = le(h + 32, 8); size = le(h + 40, 8)
  if size = 0 then iterate
  perm = ""; if f % 4 // 2 then perm = "r"; if f % 2 // 2 then perm = perm"w"; if f // 2 then perm = perm"x"
  p~segments~append(.AsmSegment~new(base, size, perm, "segment" i, b~substr(off + 1, have)~left(size, "00"x), copies("1", size)))
end
p~entry = le(25, 8); p~entryName = "entry"; p~symbols["entry"] = p~entry
m = .AsmMachine~new(.AsmMachines~newCpu("x86-64"), .PagedMemory~new, .LinuxEnvironment~new, 200)~load(p)
end = m~run(3000000)
if end == "REFUSED" then do
  c = m~fault~code                          /* what is missing is no fault of the program */
  if wordpos(c, "NOT_MODELLED NOT_ON_THIS_CHIP ILLEGAL_INSTRUCTION BAD_PREFIX") = 0 then c = "UB_"c
  say "REFUSE" || t || c || t || m~fault~address || t || m~environment~output~c2x || t || m~fault~string~c2x; exit 1
end
if end \== "RETURNED" then do; say "ERROR" || t || end "after" m~steps "instructions"; exit 2; end
.error~say(m~steps "instructions")
v = m~cpu~resultValue
say "RETURN" || t || v || t || m~environment~output~c2x
exit 0
refused:
o = condition("O"); x = o~message; if \x~isA(.string) then x = o~errorText
say "REFUSE" || t || "HOST" || t || 0 || t || t || (x "line" o~position)~c2x
exit 1
le: return b~substr(arg(1), arg(2))~reverse~c2x~x2d
::options digits 40
::requires "AsmMachines.cls"
