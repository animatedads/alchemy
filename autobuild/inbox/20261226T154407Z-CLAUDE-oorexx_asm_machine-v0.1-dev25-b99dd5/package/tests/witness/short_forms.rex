/* short_forms.rex CHIP FILE - every 16-bit RISC-V code there is: which are instructions, and does the text
 * of each assemble to the same two bytes?  FILE gets "code TAB text" for comparison with a disassembler.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg chip file .
cpu=.AsmMachines~newCpu(chip); asm=.AsmMachines~newAssembler(cpu); set=cpu~instructionSet
out=.stream~new(file); out~open("write replace"); good=0; bad=0; base=8192
memory=.PagedMemory~new; memory~map(0,65536,"rx","code"); cpu~memory=memory
do hi=0 to 255; do lo=0 to 255
  if lo//4=3 then iterate
  memory~poke(base,d2c(lo)d2c(hi)); t=text(cpu,base)
  code=d2x(hi*256+lo,4)
  out~lineout(code"09"x||t)
  if t="-" then iterate
  good=good+1; b=back(asm,base,t)
  if b\==d2c(lo)d2c(hi) then do; bad=bad+1; if bad<20 then say code t "->" b; end
end; end
out~close
say good "of 49152 codes are instructions of" chip";" bad "do not assemble back to themselves"
exit bad>0
text: procedure
  use arg cpu,a
  signal on syntax
  return cpu~decode(a)~text
syntax: return "-"
back: procedure
  use arg asm,a,t
  signal on syntax
  do l over asm~assemble(.array~of(" .org" a," "t))~listing; if l~isCode then return l~bytes; end
syntax: f=faultFrom(condition("O")); return f~string
::requires "AsmMachines.cls"
::options digits 45
