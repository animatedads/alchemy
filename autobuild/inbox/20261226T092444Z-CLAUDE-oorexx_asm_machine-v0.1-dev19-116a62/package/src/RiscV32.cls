/* RiscV32.cls - RISC-V RV32IMAC as a CPU module, and its assembler syntax.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Everything about encodings comes from isa/riscv32.isa. */
::requires "AsmPlain.cls"
::options digits 45

::class RiscV32 public subclass AsmPlainCpu
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-24"
::method init
  expose names byMajor short
  use arg set,title="RV32IMAC",registers=32
  self~init:super(title,set,32)
  names="ZERO RA SP GP TP T0 T1 T2 S0 S1 A0 A1 A2 A3 A4 A5 A6 A7 S2 S3 S4 S5 S6 S7 S8 S9 S10 S11 T3 T4 T5 T6"~makearray(" ")~section(1,registers)
  byMajor=.directory~new; short=.directory~new
  do p over set~instructions; do f over p~forms
    cells=.array~new
    do w over f~encoding~makearray(" ")
      select
        when w~verify("01")=0 then do i=1 to w~length; cells~append(w~subchar(i)); end
        when w~pos("imm[")>0 then do
          parse var w field "[" list "]"
          do r over list~makearray("|")
            parse var r a ":" b
            if b="" then b=a
            do k=a to b by -1; cells~append(field"."k); end
          end
        end
        when w="aq" | w="rl" then cells~append(w".0")
        when w~right(1)="'" then do k=2 to 0 by -1; cells~append(w"."k); end
        otherwise
          parse var w w "!"
          do k=4 to 0 by -1; cells~append(w"."k); end
      end
    end
    if cells~items\=32 & cells~items\=16 then call fault "BAD_INSTRUCTION_SET",p~mnemonic": the pattern has" cells~items "bits"
    f~chip=.BitPattern~new(cells)
    k=f~encoding~right(7)
    if cells~items=16 then do                 /* by its first three and last two bits */
      k=f~encoding~left(3)f~encoding~right(2)
      if short[k]==.nil then short[k]=.array~new
      short[k]~append(f)
      iterate
    end
    if byMajor[k]==.nil then byMajor[k]=.array~new
    byMajor[k]~append(f)
  end; end
  self~clearRegisters
::method registerNames
  expose names
  return names
::method registerSize
  return 4
::method stackPointer
  return "SP"
::method preserved
  expose names
  if names~items=16 then return .array~of("S0","S1")
  return "S0 S1 S2 S3 S4 S5 S6 S7 S8 S9 S10 S11"~makearray(" ")
::method resultValue
  v=self~register("A0")
  if v[2]\=="1111" then return .nil
  return signed(v[1],4)
::method parseRegister
  expose names
  use arg t
  t=t~upper~strip
  if t="FP" then t="S0"
  if t~left(1)="X" then if t~substr(2)~datatype("W") then if t~substr(2)<32 then t=names[t~substr(2)+1]
  if names~hasItem(t) then return .array~of(t,4,.false)
  return .nil
::method uninitialised                     /* GP is the business of the start-up code */
  use arg what,hint=""
  if what="GP" then hint="Start-up code sets it: la gp,__global_pointer$ under .option norelax. Or link with -Wl,--no-relax."
  self~uninitialised:super(what,hint)
::method reset
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  self~set("ZERO",0); self~set("K.ZERO","1111"); self~put("SP",stackTop); self~set("PC",entry); self~set("RESERVED","")
  if returnAddress\=="" then do
    self~put("RA",returnAddress); self~enter(returnAddress)
  end
::method decode
  expose byMajor names
  use arg address
  if address//2\=0 then call fault "ADDRESS_ERROR","runs an instruction at the odd address" self~machine~where(address)
  b=self~memory~fetchCode(address,4)
  if b~length>1 then if c2d(b~left(1))//4<3 then return self~decodeShort(address,b~left(2))
  if b~length<4 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  w=b~reverse; bits=x2b(c2x(w)); hit=.nil
  if byMajor~hasIndex(bits~right(7)) then do f over byMajor[bits~right(7)]
    if f~chip~fits(w) then do; hit=f; leave; end
  end
  if hit==.nil then do
    call fault "ILLEGAL_INSTRUCTION","the word 0x"c2x(w) "is not an instruction this chip file publishes"
  end
  i=.AsmInstruction~new(address); d=hit~chip~all(bits)
  i~form=hit; i~length=4; i~bytes=b; i~mnemonic=hit~instruction~mnemonic
  i~op="OP_"i~mnemonic~changestr(".","")
  do n over "rd rs1 rs2"~makearray(" "); if d[n]\==.nil then d[n]=self~nameOfRegister(d[n]); end
  d["pc"]=address
  if d["imm"]\==.nil then do
    t=12
    if hit~chip~fields["imm"]~items=20 then t=32-11*(bits~right(7)="1101111")
    if bits~right(7)="1100011" then t=13
    v=d["imm"]
    if v>=2**(t-1) then v=v-2**t
    d["imm"]=v
  end
  text=""
  do o over hit~operands
    select
      when o="label" then do
        d["target"]=wrap(address+d["imm"],4); o=self~nameOf(d["target"])
      end
      when o="uimm" then o="0x"d2x(wrap(d["imm"],4)%4096)
      when o="shamt" | o="imm" then o=d[o]
      when o="imm(rs1)" then o=d["imm"]"("d["rs1"]")"
      when o="(rs1)" then o="("d["rs1"]")"
      otherwise o=d[o]
    end
    if text\=="" then text=text", "
    text=text||o
  end
  i~text=(i~mnemonic~left(7) text)~lower~strip; i~operands~append(d)
  return i
::method nameOfRegister private
  expose names
  use arg n
  if n>=names~items then call fault "ILLEGAL_INSTRUCTION","an instruction names X"n", and this chip has only X0 to X"names~items-1,"Compile for RV32E: -march=rv32ec -mabi=ilp32e."
  return names[n+1]
/* A compressed instruction is decoded into the base instruction that the manual names for it. */
::method decodeShort private
  expose short
  use arg address,b
  w=b~reverse; bits=x2b(c2x(w)); k=bits~left(3)bits~right(2); hit=.nil
  if short~hasIndex(k) then do f over short[k]
    if \f~chip~fits(w) then iterate
    d=f~chip~all(bits); ok=.true
    do x over f~encoding~makearray(" ")
      if x~pos("!")>0 then do
        parse var x n "!" not
        if not~makearray(",")~hasItem(d[n]) then ok=.false
      end
      if x~left(2)="nz" then do
        parse var x n "["
        if d[n]=0 then ok=.false
      end
    end
    if \ok then iterate
    hit=f
    leave
  end
  if hit==.nil then do
    h=""
    if w=="0000"x then h="A word of zeros is defined to be illegal, so that running into empty memory is noticed."
    call fault "ILLEGAL_INSTRUCTION","the halfword 0x"c2x(w) "is not an instruction this chip file publishes",h
  end
  i=.AsmInstruction~new(address); m=hit~instruction~mnemonic; short_=m~substr(3)
  i~form=hit; i~length=2; i~bytes=b; i~mnemonic=m
  do n over "rd rs1 rs2"~makearray(" ")
    if d[n]\==.nil then d[n]=self~nameOfRegister(d[n])
    if d[n"'"]\==.nil then d[n]=self~nameOfRegister(d[n"'"]+8)
  end
  imm=0
  do n over "imm nzimm uimm nzuimm"~makearray(" ")
    if d[n]==.nil then iterate
    imm=d[n]
    if n~pos("u")=0 then do                   /* signed: the highest bit that occurs is the sign */
      top=0
      do c over hit~chip~fields[n]; top=max(top,c[2]); end
      if imm>=2**top then imm=imm-2**(top+1)
    end
  end
  d["imm"]=imm; d["pc"]=address; op=short_
  select
    when short_="NOP" then do; op="ADDI"; d["rd"]="ZERO"; d["rs1"]="ZERO"; end
    when short_="ADDI" | short_="ADD" | short_="SUB" | short_="XOR" | short_="OR" | short_="AND" | short_="ANDI" then d["rs1"]=d["rd"]
    when short_="SLLI" | short_="SRLI" | short_="SRAI" then do; d["rs1"]=d["rd"]; d["shamt"]=imm; end
    when short_="ADDI16SP" then do; op="ADDI"; d["rd"]="SP"; d["rs1"]="SP"; end
    when short_="ADDI4SPN" then do; op="ADDI"; d["rs1"]="SP"; end
    when short_="LI" then do; op="ADDI"; d["rs1"]="ZERO"; end
    when short_="MV" then do; op="ADDI"; d["rs1"]=d["rs2"]; end
    when short_="LWSP" then do; op="LW"; d["rs1"]="SP"; end
    when short_="SWSP" then do; op="SW"; d["rs1"]="SP"; end
    when short_="J" | short_="JAL" then do; op="JAL"; d["rd"]="ZERO RA"~word(1+(short_="JAL")); end
    when short_="JR" | short_="JALR" then do; op="JALR"; d["rd"]="ZERO RA"~word(1+(short_="JALR")); end
    when short_="BEQZ" | short_="BNEZ" then do; op=short_~left(3); d["rs2"]="ZERO"; end
    otherwise nop                             /* LW SW LUI EBREAK */
  end
  if hit~operandText~pos("label")>0 then d["target"]=wrap(address+imm,4)
  text=""
  do o over hit~operands
    select
      when o="label" then o=self~nameOf(d["target"])
      when o="upper" then o="0x"d2x(wrap(imm,4)%4096)
      when o~pos("imm(")>0 then do
        parse var o "(" x ")"
        o=imm"("||d["rs1"]")"
      end
      when o~pos("imm")>0 then o=imm
      when o="sp" then nop
      otherwise o=d[o~strip("T","'")]
    end
    if text\=="" then text=text", "
    text=text||o
  end
  i~text=(m~left(10) text)~lower~strip; i~op="OP_"op; i~operands~append(d)
  return i
::method execute
  use arg i
  self~set("PC",wrap(i~address+i~length,4))
  self~sendWith(i~op,.array~of(i~operands[1]))
::method put                               /* X0 stays 0 */
  use arg r,v,k="1111"
  if r=="ZERO" then return
  self~set(r,v); self~set("K."r,k)
::method jump private
  use arg a
  self~aligned(a,2,"jumps to")
  self~set("PC",a)
::method op_lui
  use arg d
  self~put(d["rd"],wrap(d["imm"],4))
::method op_auipc
  use arg d
  self~put(d["rd"],wrap(d["pc"]+d["imm"],4))
::method op_jal
  use arg d
  back=self~pc
  self~put(d["rd"],back)
  if d["rd"]=="RA" then self~enter(back)
  self~jump(d["target"])
::method op_jalr
  use arg d
  back=self~pc; t=wrap(self~need(d["rs1"]," as an address")+d["imm"],4); t=t-t//2
  self~put(d["rd"],back)
  if d["rd"]=="RA" then self~enter(back)
  else if d["rd"]=="ZERO" then do
    if d["rs1"]=="RA" then self~leave(t,"RET")
    else self~jumpedBack(t)
  end
  self~jump(t)
::method branch private
  use arg d,yes
  if yes then self~jump(d["target"])
::method op_beq
  use arg d
  self~branch(d,self~need(d["rs1"])=self~need(d["rs2"]))
::method op_bne
  use arg d
  self~branch(d,self~need(d["rs1"])\=self~need(d["rs2"]))
::method op_blt
  use arg d
  self~branch(d,signed(self~need(d["rs1"]),4)<signed(self~need(d["rs2"]),4))
::method op_bge
  use arg d
  self~branch(d,signed(self~need(d["rs1"]),4)>=signed(self~need(d["rs2"]),4))
::method op_bltu
  use arg d
  self~branch(d,self~need(d["rs1"])<self~need(d["rs2"]))
::method op_bgeu
  use arg d
  self~branch(d,self~need(d["rs1"])>=self~need(d["rs2"]))
::method place private
  use arg d
  return wrap(self~need(d["rs1"]," as an address")+d["imm"],4)
::method get private
  use arg d,n,sign
  a=self~place(d); self~aligned(a,n,"reads")
  v=self~load(a,n); k=self~kx
  if sign then v=wrap(signed(v,n),4)
  if n<4 then k=k||copies(k~right(1),4-n)
  self~put(d["rd"],v,k)
::method op_lb
  use arg d
  self~get(d,1,.true)
::method op_lh
  use arg d
  self~get(d,2,.true)
::method op_lw
  use arg d
  self~get(d,4,.false)
::method op_lbu
  use arg d
  self~get(d,1,.false)
::method op_lhu
  use arg d
  self~get(d,2,.false)
::method save private
  use arg d,n
  a=self~place(d); self~aligned(a,n,"writes")
  v=self~copy(d["rs2"])
  self~store(a,n,v//pow256(n),self~kx)
::method op_sb
  use arg d
  self~save(d,1)
::method op_sh
  use arg d
  self~save(d,2)
::method op_sw
  use arg d
  self~save(d,4)
::method op_addi
  use arg d
  if d["imm"]=0 then do                       /* MV only moves */
    v=self~copy(d["rs1"])
    self~put(d["rd"],v,self~kx)
  end
  else self~put(d["rd"],wrap(self~need(d["rs1"])+d["imm"],4))
::method op_slti
  use arg d
  self~put(d["rd"],signed(self~need(d["rs1"]),4)<d["imm"])
::method op_sltiu
  use arg d
  self~put(d["rd"],self~need(d["rs1"])<wrap(d["imm"],4))
::method op_xori
  use arg d
  self~put(d["rd"],bxor(self~need(d["rs1"]),wrap(d["imm"],4),4))
::method op_ori
  use arg d
  self~put(d["rd"],bor(self~need(d["rs1"]),wrap(d["imm"],4),4))
::method op_andi
  use arg d
  self~put(d["rd"],band(self~need(d["rs1"]),wrap(d["imm"],4),4))
::method right private                     /* arithmetic shift right */
  use arg v,n
  v=signed(v,4)
  if v>=0 then return v%2**n
  return wrap(-((-v+2**n-1)%2**n),4)
::method op_slli
  use arg d
  self~put(d["rd"],wrap(self~need(d["rs1"])*2**d["shamt"],4))
::method op_srli
  use arg d
  self~put(d["rd"],self~need(d["rs1"])%2**d["shamt"])
::method op_srai
  use arg d
  self~put(d["rd"],self~right(self~need(d["rs1"]),d["shamt"]))
::method op_add
  use arg d
  self~put(d["rd"],wrap(self~need(d["rs1"])+self~need(d["rs2"]),4))
::method op_sub
  use arg d
  self~put(d["rd"],wrap(self~need(d["rs1"])-self~need(d["rs2"]),4))
::method op_sll
  use arg d
  self~put(d["rd"],wrap(self~need(d["rs1"])*2**(self~need(d["rs2"])//32),4))
::method op_srl
  use arg d
  self~put(d["rd"],self~need(d["rs1"])%2**(self~need(d["rs2"])//32))
::method op_sra
  use arg d
  self~put(d["rd"],self~right(self~need(d["rs1"]),self~need(d["rs2"])//32))
::method op_slt
  use arg d
  self~put(d["rd"],signed(self~need(d["rs1"]),4)<signed(self~need(d["rs2"]),4))
::method op_sltu
  use arg d
  self~put(d["rd"],self~need(d["rs1"])<self~need(d["rs2"]))
::method op_xor
  use arg d
  self~put(d["rd"],bxor(self~need(d["rs1"]),self~need(d["rs2"]),4))
::method op_or
  use arg d
  self~put(d["rd"],bor(self~need(d["rs1"]),self~need(d["rs2"]),4))
::method op_and
  use arg d
  self~put(d["rd"],band(self~need(d["rs1"]),self~need(d["rs2"]),4))
::method product private
  use arg d,s1,s2,high
  a=self~need(d["rs1"]); b=self~need(d["rs2"])
  if s1 then a=signed(a,4)
  if s2 then b=signed(b,4)
  p=wrap(a*b,8)
  if high then p=p%pow256(4)
  self~put(d["rd"],p//pow256(4))
::method op_mul
  use arg d
  self~product(d,0,0,0)
::method op_mulh
  use arg d
  self~product(d,1,1,1)
::method op_mulhsu
  use arg d
  self~product(d,1,0,1)
::method op_mulhu
  use arg d
  self~product(d,0,0,1)
::method quotient private                  /* RISC-V defines division by zero; it does not trap */
  use arg d,sign,rest
  a=self~need(d["rs1"]); b=self~need(d["rs2"])
  if sign then do; a=signed(a,4); b=signed(b,4); end
  if b=0 then do
    self~machine~note("DIVIDE_BY_ZERO","divides by zero. RISC-V does not stop here: the quotient is all ones and the remainder is the dividend")
    q=-1; r=a
  end
  else do; q=a%b; r=a//b; end
  if rest then q=r
  self~put(d["rd"],wrap(q,4))
::method op_div
  use arg d
  self~quotient(d,1,0)
::method op_divu
  use arg d
  self~quotient(d,0,0)
::method op_rem
  use arg d
  self~quotient(d,1,1)
::method op_remu
  use arg d
  self~quotient(d,0,1)
::method op_fence
  return
::method op_ecall
  self~environment~trap
::method op_ebreak
  call fault "BREAKPOINT_TRAP","EBREAK was reached"
::method op_lrw
  use arg d
  a=self~need(d["rs1"]," as an address"); self~aligned(a,4,"reads")
  v=self~load(a,4); self~put(d["rd"],v,self~kx); self~set("RESERVED",a)
::method op_scw
  use arg d
  a=self~need(d["rs1"]," as an address"); self~aligned(a,4,"writes")
  ok=(self~at("RESERVED")==a)
  if ok then do
    v=self~copy(d["rs2"]); self~store(a,4,v,self~kx)
  end
  self~set("RESERVED",""); self~put(d["rd"],1-ok)
::method atomic private
  use arg d,what
  a=self~need(d["rs1"]," as an address"); self~aligned(a,4,"changes")
  b=self~need(d["rs2"]); v=self~loadNeeded(a,4)
  select
    when what="SWAP" then n=b
    when what="ADD" then n=wrap(v+b,4)
    when what="XOR" then n=bxor(v,b,4)
    when what="AND" then n=band(v,b,4)
    when what="OR" then n=bor(v,b,4)
    when what="MIN" then n=wrap(min(signed(v,4),signed(b,4)),4)
    when what="MAX" then n=wrap(max(signed(v,4),signed(b,4)),4)
    when what="MINU" then n=min(v,b)
    otherwise n=max(v,b)
  end
  self~store(a,4,n); self~put(d["rd"],v)
::method unknown
  use arg name,args
  if name~left(6)="OP_AMO" then do
    self~atomic(args[1],name~substr(7,name~length-7))
    return
  end
  raise syntax 97.1 array(self,name)

::class RiscV32Assembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-24"
::method init
  expose cpu pseudo
  use arg cpu,base=65536
  self~init:super(cpu~instructionSet,.array~of("#",";","//"),base,4)
  pseudo="LI LA MV NOT NEG J JR RET CALL TAIL NOP BEQZ BNEZ BLTZ BGEZ BLEZ BGTZ SEQZ SNEZ SLTZ SGTZ BGT BLE BGTU BLEU"
::method isRegister
  expose cpu
  use arg w
  return cpu~parseRegister(w)\==.nil
::method isInstruction
  expose pseudo
  use arg w
  if w~right(3)=".AQ" | w~right(3)=".RL" then w=w~left(w~length-3)
  if w~right(5)=".AQRL" then w=w~left(w~length-5)
  return wordpos(w,pseudo)>0 | self~instructionSet~isKnown(w)
::method filler
  use arg n
  return copies("00"x,n//2)||copies("0100"x,n%2//2)||copies("13000000"x,n%4)
::method encode
  use arg l
  if self~here//2\=0 then call fault "ADDRESS_ERROR","this instruction would start at the odd address 0x"d2x(self~here),"Put .align 1 before it."
  l~group="code/rx"
  m=l~mnemonic; a=self~splitOperands(l~rest); n=a~items
  select
    when m="NOP" then return self~one(l,"ADDI",.array~of("x0","x0","0"))
    when m="RET" then return self~one(l,"JALR",.array~of("x0","0(ra)"))
    when m="LI" & n=2 then do
      v=self~expression~value(a[2])
      if v\=="?" then do
        if v<-2147483648 | v>4294967295 then call fault "OUT_OF_RANGE",a[2] "is" v", which does not fit in 32 bits"
        v=signed(wrap(v,4),4)
        if v>=-2048 & v<2048 then if self~floor<=4 then return self~one(l,"ADDI",.array~of(a[1],"x0",v))
      end
      return self~pair(l,"LUI",a[1],a[1],v)
    end
    when m="LA" & n=2 then do
      v=self~expression~value(a[2])
      if v\=="?" then v=v-self~here
      return self~pair(l,"AUIPC",a[1],a[1],v)
    end
    when m="MV" & n=2 then return self~one(l,"ADDI",.array~of(a[1],a[2],"0"))
    when m="NOT" & n=2 then return self~one(l,"XORI",.array~of(a[1],a[2],"-1"))
    when m="NEG" & n=2 then return self~one(l,"SUB",.array~of(a[1],"x0",a[2]))
    when m="J" & n=1 then return self~one(l,"JAL",.array~of("x0",a[1]))
    when (m="CALL" | m="JAL") & n=1 then return self~one(l,"JAL",.array~of("ra",a[1]))
    when m="TAIL" & n=1 then return self~one(l,"JAL",.array~of("x0",a[1]))
    when m="JR" & n=1 then return self~one(l,"JALR",.array~of("x0","0("a[1]")"))
    when m="JALR" & n=1 then return self~one(l,"JALR",.array~of("ra","0("a[1]")"))
    when m="JALR" & n=3 then return self~one(l,"JALR",.array~of(a[1],a[3]"("a[2]")"))
    when wordpos(m,"BEQZ BNEZ BLTZ BGEZ")>0 & n=2 then return self~one(l,m~left(3),.array~of(a[1],"x0",a[2]))
    when m="BLEZ" & n=2 then return self~one(l,"BGE",.array~of("x0",a[1],a[2]))
    when m="BGTZ" & n=2 then return self~one(l,"BLT",.array~of("x0",a[1],a[2]))
    when m="SEQZ" & n=2 then return self~one(l,"SLTIU",.array~of(a[1],a[2],"1"))
    when m="SNEZ" & n=2 then return self~one(l,"SLTU",.array~of(a[1],"x0",a[2]))
    when m="SLTZ" & n=2 then return self~one(l,"SLT",.array~of(a[1],a[2],"x0"))
    when m="SGTZ" & n=2 then return self~one(l,"SLT",.array~of(a[1],"x0",a[2]))
    when wordpos(m,"BGT BLE BGTU BLEU")>0 & n=3 then return self~one(l,"BLT BGE BLTU BGEU"~word(wordpos(m,"BGT BLE BGTU BLEU")),.array~of(a[2],a[1],a[3]))
    when m="FENCE" then return "0F00F00F"x
    when wordpos(m,"ADD SLT SLTU AND OR XOR SLL SRL SRA")>0 & n=3 then do       /* GNU accepts ADD a0,a0,4 */
      if \self~isRegister(a[3]) then m=m~changestr("SLTU","SLTI!")~changestr("!","U")||copies("I",m\="SLTU")
    end
    otherwise nop
  end
  return self~one(l,m,a)
::method pair private                      /* an upper part and an ADDI for a 32-bit value */
  use arg l,upper,rd,rs,v
  if v=="?" then v=0
  v=wrap(v,4); low=v//4096
  if low>=2048 then low=low-4096
  high=wrap(v-low,4)%4096
  return self~one(l,upper,.array~of(rd,high))||self~one(l,"ADDI",.array~of(rd,rs,low))
::method one private
  expose cpu
  use arg l,m,a
  d=.directory~new
  if m~right(5)=".AQRL" then do; d["aq"]=1; d["rl"]=1; m=m~left(m~length-5); end
  if m~right(3)=".AQ" then do; d["aq"]=1; m=m~left(m~length-3); end
  if m~right(3)=".RL" then do; d["rl"]=1; m=m~left(m~length-3); end
  p=self~instructionSet~published(m)
  if p==.nil then self~unknownMnemonic(m)
  if m~left(2)="C." then return self~oneShort(l,p,a)
  f=p~forms[1]
  if f~operands~items\=a~items then self~noForm(l,p~forms)
  i=0
  do o over f~operands
    i=i+1; t=a[i]~strip
    select
      when wordpos(o,"rd rs1 rs2")>0 then d[o]=self~registerNumber(t,l,p)
      when o="(rs1)" then do
        if t~left(1)\="(" then self~noForm(l,p~forms)
        d["rs1"]=self~registerNumber(t~strip("B","(")~strip("T",")"),l,p)
      end
      when o="imm(rs1)" then do
        q=t~lastPos("(")
        if q=0 | t~right(1)\=")" then self~noForm(l,p~forms)
        d["rs1"]=self~registerNumber(t~substr(q+1,t~length-q-1),l,p)
        v=0
        if q>1 then v=self~part(t~left(q-1))
        d["imm"]=self~ranged(v,-2048,2047,"the offset")
      end
      when o="imm" then d["imm"]=self~ranged(self~part(t),-2048,2047,"the constant" t)
      when o="shamt" then d["shamt"]=self~ranged(self~part(t),0,31,"the shift")
      when o="uimm" then d["imm"]=self~ranged(self~part(t),0,1048575,"the upper part" t)*4096
      when o="label" then do
        v=self~expression~value(t)
        if v=="?" then v=0
        else v=v-self~here
        if v//2\=0 then call fault "ADDRESS_ERROR","the target" t "is at an odd distance"
        if m="JAL" then d["imm"]=self~ranged(v,-1048576,1048574,"the distance to" t)
        else d["imm"]=self~ranged(v,-4096,4094,"the distance to" t)
      end
      otherwise self~noForm(l,p~forms)
    end
  end
  return f~chip~put(d)~reverse
::method oneShort private                  /* C.xxx: every limit comes from the published pattern */
  use arg l,p,a
  f=p~forms[1]; d=.directory~new
  if f~operands~items\=a~items then self~noForm(l,p~forms)
  field=""; sign=.true; zero=.true; low=99; high=0
  do n over f~chip~fields~allIndexes
    if n~pos("imm")=0 then iterate
    field=n; sign=(n~pos("u")=0); zero=(n~left(2)\="nz")
    do c over f~chip~fields[n]; low=min(low,c[2]); high=max(high,c[2]); end
  end
  i=0
  do o over f~operands
    i=i+1; t=a[i]~strip; v=""
    if o~pos("(")>0 then do
      parse var o o "(" b ")"
      q=t~lastPos("(")
      if q=0 | t~right(1)\=")" then self~noForm(l,p~forms)
      if b="sp" then do; if self~registerNumber(t~substr(q+1,t~length-q-1),l,p)\=2 then self~noForm(l,p~forms); end
      else self~shortRegister(d,b,t~substr(q+1,t~length-q-1),l,p)
      v=0
      if q>1 then v=self~part(t~left(q-1))
    end
    select
      when o="sp" then if self~registerNumber(t,l,p)\=2 then self~noForm(l,p~forms)
      when o="label" then do
        v=self~expression~value(t)
        if v\=="?" then v=v-self~here
      end
      when o="upper" then do
        v=self~part(t)
        if v\=="?" then do
          if v>=1048544 & v<1048576 then v=v-1048576
          v=v*4096
        end
      end
      when o~pos("imm")>0 then if v=="" then v=self~part(t)
      otherwise self~shortRegister(d,o,t,l,p)
    end
    if v=="" then iterate
    if v=="?" then v=2**low
    what="the value" t
    if o="label" then what="the distance to" t
    if v//2**low\=0 then call fault "OUT_OF_RANGE",what "is" v", not a multiple of" 2**low
    if v=0 then if \zero then call fault "OUT_OF_RANGE",what "is 0, which" p~mnemonic "cannot hold"
    if sign then self~ranged(v,-(2**high),2**high-2**low,what)
    else self~ranged(v,0,2**(high+1)-2**low,what)
    d[field]=v
  end
  return f~chip~put(d)~reverse
::method shortRegister private
  use arg d,o,t,l,p
  n=self~registerNumber(t,l,p)
  if o~right(1)="'" then do
    if n<8 | n>15 then call fault "NO_SUCH_FORM",p~mnemonic "reaches only S0, S1 and A0 to A5, not" t
    n=n-8
  end
  else do x over p~forms[1]~encoding~makearray(" ")
    parse var x w "!" not
    if w==o then if not\=="" then if not~makearray(",")~hasItem(n) then call fault "NO_SUCH_FORM",p~mnemonic "cannot be used with" t
  end
  d[o]=n
::method part private                      /* %hi(x) and %lo(x) as the GNU tools write them */
  use arg t
  t=t~strip
  h=t~left(4)~lower
  if h="%hi(" | h="%lo(" then do
    v=self~expression~value(t~substr(4))
    if v=="?" then return v
    low=v//4096
    if low>=2048 then low=low-4096
    if h="%lo(" then return low
    return wrap(v-low,4)%4096
  end
  return self~expression~value(t)
::method registerNumber private
  expose cpu
  use arg t,l,p
  r=cpu~parseRegister(t)
  if r==.nil then do
    if t~strip~datatype("W") then call fault "NO_SUCH_FORM",p~mnemonic "takes a register here, not" t,"RISC-V has separate instructions with a constant:" p~mnemonic"I. Load others with LI."
    h=""
    if t~strip~left(1)~upper="X" | wordpos(t~strip~upper,"A6 A7 S2 S3 S4 S5 S6 S7 S8 S9 S10 S11 T3 T4 T5 T6")>0 then h="The E variant has only X0 to X15."
    call fault "BAD_OPERAND",t "is not a register of this chip",h
  end
  return cpu~registerNames~index(r[1])-1
