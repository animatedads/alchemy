/* random_avr.rex N SEED FILE CHIP - every published form with random operands: run, taken back, and written down for simavr_one.c.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg n seed file chip .
if n="" then n=5
if seed="" then seed=1
if chip="" then chip="atmega328p"
call random 0,1,seed
out=.nil; if file\="" & file\="-" then do; out=.stream~new(file); out~open("write replace"); end
m=.AsmMachines~build(chip,"main: nop"||"0A"x||" ret"||"0A"x||" .org 0x400"||"0A"x||" .space 64,0"||"0A"x); c=m~cpu; data=m~memoryNamed("DATA"); flash=m~memory
c~checkAbi=.false
parse value c~file~value("ram") with ram .
flash~map(512,64,"rx","one instruction"); at=1024           /* a window of 64 bytes, the same number in RAM and in the flash */
done=0; wrong=0; refused=0
do i=0 to 63; flash~poke(at+i,d2c((53*i+7)//256)); end
do p over c~instructionSet~instructions; do f over p~forms
  if wordpos(p~mnemonic,"SLEEP")>0 then iterate
  if chip="atmega328p" & wordpos(p~mnemonic,"EIJMP EICALL ELPM")>0 then iterate
  do n; call one; end
end; end
if out\==.nil then out~close
say done chip "instructions run and taken back;" wrong "did not come back exactly;" refused "refused"
exit wrong>0

one:
  v=.directory~new; fields=f~chip[1]~fields
  do k over fields; v[k]=random(0,2**min(16,fields[k]~items)-1); end
  words=f~operands
  /* pointers into the window; addresses that are RAM or registers; jumps that stay inside */
  a=at+16+random(0,20)
  do i=0 to 31; x=random(255); if random(5)=0 then x=word("0 127 128 255 1",random(1,5)); c~put("R"i,x); end
  if p~mnemonic="IJMP" | p~mnemonic="ICALL" | p~mnemonic~left(2)="EI" then a=random(0,2000)
  do k over .array~of(26,28,30); c~put("R"k,a//256); c~put("R"k+1,a%256); end
  if wordpos(p~mnemonic,"LDS STS")>0 then v["k"]=at+random(0,63)
  if wordpos(p~mnemonic,"JMP CALL")>0 then v["k"]=random(0,2000)
  if v["q"]\==.nil then v["q"]=random(0,24)
  if v["A"]\==.nil then v["A"]=word("30 62 10 11",random(1,1+(fields["A"]~items=6)))            /* GPIOR0, SPH is left alone */
  if v["A"]\==.nil then if v["A"]>30 then v["A"]=42
  if words~items=2 then if (words[1]~pos("+")+words[1]~pos("-")+words[2]~pos("+")+words[2]~pos("-")>0) & words~toString~pos("q")=0 then do
    z=26+2*(pos((words[1]words[2])~translate(" ","Rdr+-")~space(0),"XYZ")-1); r="d"; if v[r]==.nil then r="r"
    if v[r]=z | v[r]=z+1 then v[r]=random(0,25)
  end
  do k over c~flagNames; c~set(k,random(1)); end
  c~set("I",0); c~set("HOLD",0); rz=0; ei=0
  c~set("RAMPZ",0); c~set("EIND",0); c~set("FRAMES",.nil)
  sp=at+40+random(0,10); c~put("SP",sp)
  do i=0 to 63; data~poke(at+i,d2c(random(255))); end
  if p~mnemonic="RET" | p~mnemonic="RETI" then do i=1 to c~file~value("pcbytes"); x=random(3); if i=c~file~value("pcbytes") then x=random(255); if i=1 & c~file~value("pcbytes")=3 then x=0; data~poke(sp+i,d2c(x)); end
  b=f~chip[1]~put(v); w=""; do i=1 to b~length by 2; w=w||b~substr(i,2)~reverse; end
  pc=512; flash~poke(pc,w); next=pc+w~length; tail=copies("00"x,2)
  if random(1)=1 then tail="00920005"x                                       /* STS: two words to skip */
  flash~poke(next,tail);
  c~set("PC",pc); c~set("CYCLES",0); m~devices[1]~set("SEEN",0)
  before=state()
  head=p~mnemonic d2x(pc) c2x(w||tail) regs() d2x(c~sreg,2) d2x(sp) rz ei d2x(at) c2x(data~peek(at,64)~left(64))
  was=m~steps
  if \m~step then do
    refused=refused+1; if refused<5 then say p~mnemonic m~fault~code m~fault~message
    m~back; return
  end
  done=done+1; after=state()
  if out\==.nil then out~lineout(head d2x(c~pc) regs() d2x(c~sreg,2) d2x(c~at("SP")) c~at("RAMPZ") d2x(c~at("CYCLES")) c2x(data~peek(at,64)~left(64)))
  m~back; if state()\==before then do; wrong=wrong+1; say p~mnemonic "did not come back"; end
  m~forward; if state()\==after then do; wrong=wrong+1; say p~mnemonic "did not go again"; end
  m~back; if m~environment~at("EXIT")\==.nil then nop
  return
regs: t=""; do i=0 to 31; t=t||d2x(c~at("R"i),2); end; return t
state: t=regs() c~sreg c~at("SP") c~pc c~at("CYCLES") c~at("HOLD") c~at("RAMPZ") c~at("EIND") c2x(data~peek(at,64)~left(64)); return t
::requires "AsmMachines.cls"
::options digits 45
