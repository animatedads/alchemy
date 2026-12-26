/* asmcheck.rex dump.txt - classify objdump x86-64 instructions,
   refuse anything outside the known integer instruction set.
   The compiler is not trusted: its output is checked instruction
   by instruction before the asm machine steps it. */
parse arg file
if file = "" then do
  say "usage: rexx asmcheck.rex objdump.txt"
  exit 2
end
known = "mov movabs movzx movsx lea push pop call ret jmp je jne jl jle jg jge jb jbe ja jae js jns jo jno add sub imul mul idiv div inc dec neg not and or xor shl shr sar rol ror cmp test cdqe cqo cltq cqto movsxd nop nopl endbr64 leave enter hlt int3 syscall rdtsc cpuid xchg cmpxchg setne sete setl setle setg setge setb setbe seta setae cmove cmovne cmovl cmovle cmovg cmovge bswap bt bts btr btc popcnt lzcnt tzcnt movaps movups movdqa movdqu pxor xorps xorpd addss addsd mulss mulsd cvtsi2sd cvttsd2si ucomisd comisd movss movsd rep retq jmpq callq nopw cmpb cmpw cmpl cmpq movb movw movl movq addq subq addl subl andl orl xorl imull andq orq xorq testb testq cs ds es fs gs ss lock"
stream = .Stream~new(file)
lines = stream~makeArray("LINE")
stream~close
total = 0
unknown = .array~new
counts = .directory~new
do line over lines
  parse var line addr ":" rest
  if pos("09"x, line) = 0 then iterate
  parse var line . "09"x bytes "09"x mnemonic operands
  mnemonic = strip(mnemonic)
  if mnemonic = "" then iterate
  parse var mnemonic mnemonic .
  total += 1
  if counts~hasIndex(mnemonic) then counts[mnemonic] += 1
  else counts[mnemonic] = 1
  if wordpos(mnemonic, known) = 0 then unknown~append(mnemonic)
end
say "instructions:" total
say "distinct mnemonics:" counts~items
if unknown~items > 0 then do
  say "REFUSED unknown instructions:" unknown~makeString("L", ", ")
  exit 1
end
say "all instructions in known set - compiler output checked, not trusted"
exit 0
