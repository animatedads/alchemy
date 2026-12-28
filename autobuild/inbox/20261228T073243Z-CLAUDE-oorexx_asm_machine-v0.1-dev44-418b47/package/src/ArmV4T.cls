/* ArmV4T.cls - ARMv4T (ARM7TDMI) in ARM and Thumb state as a CPU module, and its assembler.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Encodings come from isa/armv4t.isa.  A Thumb instruction is decoded into the ARM operation
 * that the manual names as its equivalent, so each operation exists once. */
::requires "AsmPlain.cls"
::options digits 45

::routine armConditions public
  return "EQ NE CS CC MI PL VS VC HI LS GE LT GT LE AL"~makearray(" ")

::class ArmV4T public subclass AsmPlainCpu
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose names arm thumb
  use arg set
  self~init:super("ARM7TDMI",set,32)
  names="R0 R1 R2 R3 R4 R5 R6 R7 R8 R9 R10 R11 R12 SP LR"~makearray(" ")
  arm=.array~new; thumb=.directory~new
  do p over set~instructions; do f over p~forms
    e=f~encoding~space(0)
    f~chip=.BitPattern~fromLetters(e)
    if f~sizes[1]="ARM" then arm~append(f)
    else do                                   /* by the first four bits; a two-halfword BL by its first half */
      k=e~left(4)
      if thumb[k]==.nil then thumb[k]=.array~new
      thumb[k]~append(f)
    end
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
  return "R4 R5 R6 R7 R8 R9 R10 R11"~makearray(" ")
::method resultValue
  v=self~register("R0")
  if v[2]\=="1111" then return .nil
  return signed(v[1],4)
::method parseRegister
  expose names
  use arg t
  t=t~upper~strip
  select
    when t="R13" then t="SP"
    when t="R14" then t="LR"
    when t="FP" then t="R11"
    when t="IP" then t="R12"
    when t="SL" then t="R10"
    when t="SB" then t="R9"
    otherwise nop
  end
  if t~length=2 then if t~left(1)="A" then if pos(t~right(1),"1234")>0 then t="R"||(t~right(1)-1)
  if t~length=2 then if t~left(1)="V" then if pos(t~right(1),"12345678")>0 then t="R"||(t~right(1)+3)
  if names~hasItem(t) then return .array~of(t,4,.false)
  return .nil
::method reset                             /* an odd entry address means Thumb state, as with BX */
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  self~put("SP",stackTop); self~set("T",entry//2); self~set("PC",entry-entry//2)
  if returnAddress\=="" then do
    self~put("LR",returnAddress); self~enter(returnAddress)
  end

/* ---------- decode ---------- */
::method instructionAt                     /* one cache for each state: the same bytes mean different things */
  expose caches cachedVersion
  use arg address
  if symbol("caches")="LIT" then do; caches=.array~of(.directory~new,.directory~new); cachedVersion=-1; end
  v=self~memory~codeVersion
  if v\==cachedVersion then do
    do c over caches; c~empty; end
    cachedVersion=v
  end
  c=caches[self~at("T")+1]
  i=c[address]
  if i==.nil then do
    i=self~decode(address); c[address]=i
  end
  return i
::method decode
  use arg address
  if self~at("T")=1 then return self~decodeThumb(address)
  if address//4\=0 then call fault "ADDRESS_ERROR","runs an ARM instruction at" self~machine~where(address)", which is not a multiple of 4"
  return self~decodeArm(address)
::method decodeArm private
  expose arm
  use arg address
  b=self~memory~fetchCode(address,4)
  if b~length<4 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  w=b~reverse; bits=x2b(c2x(w)); hit=.nil
  c=x2d(c2x(w)~left(1))
  extra=(bits~substr(25,1)=1 & bits~substr(28,1)=1)
  do f over arm
    if \f~chip~fits(w) then iterate
    if extra then do
      if bits~substr(5,3)="000" & f~operandText~pos("op2")>0 then iterate      /* multiply and halfword space */
    end
    if bits~substr(5,3)="011" & bits~substr(28,1)=1 then iterate
    hit=f
    leave
  end
  if hit==.nil | c=15 then call fault "ILLEGAL_INSTRUCTION","the word 0x"c2x(w) "is not an ARM instruction of ARMv4T"
  i=.AsmInstruction~new(address); d=hit~chip~all(bits)
  i~form=hit; i~length=4; i~bytes=b; m=hit~instruction~mnemonic; i~mnemonic=m
  i~cond=armConditions()[c+1]
  if i~cond="AL" then i~cond=""
  d["pc"]=wrap(address+8,4)
  o=hit~operandText; sf=""
  if d["S"]==1 then sf="S"
  select
    when o~pos("op2")>0 then do
      op="DP"; d["fn"]=m
      if wordpos(m,"TST TEQ CMP CMN")>0 then do; d["S"]=1; sf=""; end
      t=self~secondOperand(d,bits)
      if d["n"]\==.nil then t=self~rn(d["n"])","t
      if d["d"]\==.nil then t=self~rn(d["d"])","t
    end
    when m="MUL" | m="MLA" | m~right(3)="ULL" | m~right(3)="LAL" then do
      op=m
      t=""
      do x over hit~operands; t=t || "," || self~rn(d[x~right(1)~lower]); end
      t=t~strip("L",",")
    end
    when m="LDR" | m="STR" then do
      op="MEM"; d["size"]=4-3*d["B"]; d["load"]=(m="LDR"); d["sign"]=0
      if d["B"] then sf="B"
      if d["P"]=0 & d["W"]=1 then sf=sf"T"
      if d["I"] then t=self~shifter(d,bits)
      else do; d["kind"]="imm"; d["value"]=d["o"]; t="#"||self~sgn(d)d["o"]; end
      if d["I"] then t=self~sgn(d)t
      t=self~rn(d["d"])","self~addressText(d,t)
    end
    when wordpos(m,"LDRH STRH LDRSB LDRSH")>0 then do
      op="MEM"; d["size"]=2-(m="LDRSB"); d["load"]=(m\="STRH"); d["sign"]=(m~length=5)
      v=x2d(b2x(bits~substr(21,4)||bits~right(4)))
      if d["I"] then do; d["kind"]="imm"; d["value"]=v; t="#"||self~sgn(d)v; end
      else do; d["kind"]="reg"; d["m"]=v//16; d["type"]="LSL"; d["amount"]=0; t=self~sgn(d)self~rn(v//16); end
      t=self~rn(d["d"])","self~addressText(d,t)
    end
    when m="LDM" | m="STM" then do
      op="BLOCK"; d["load"]=(m="LDM"); d["list"]=bits~right(16)~reverse
      sf="DAIADBIB"~substr(d["P"]*4+d["U"]*2+1,2)
      t=self~rn(d["n"])"!"~left(d["W"])","self~listText(d["list"])
    end
    when m="SWP" then do
      op="SWP"; sf="B"~left(d["B"]); t=self~rn(d["d"])","self~rn(d["m"])",["self~rn(d["n"])"]"
    end
    when m="B" | m="BL" then do
      op=m; v=d["i"]
      if v>=8388608 then v=v-16777216
      d["target"]=wrap(address+8+4*v,4); t=self~nameOf(d["target"])
    end
    when m="BX" then do; op="BX"; t=self~rn(d["m"]); end
    when m="MRS" then do; op="MRS"; t=self~rn(d["d"])",CPSR"; end
    when m="MSR" then do; op="MSR"; t="CPSR_f,"self~rn(d["m"]); end
    otherwise op="SWI"; t="#"d["i"]
  end
  i~op="OP_"op; i~operands~append(d)
  i~text=((m||i~cond||sf)~left(7) t)~lower~strip
  return i
::method sgn private
  use arg d
  if d["U"]=1 then return ""
  return "-"
::method rn private
  expose names
  use arg n
  if n=15 then return "PC"
  return names[n+1]
::method addressText private
  use arg d,t
  base=self~rn(d["n"])
  if d["P"]=0 then return "["base"],"t
  if t=="#0" then t="["base"]"
  else t="["base","t"]"
  return t || "!"~left(d["W"])
::method listText private                  /* first character is R0 */
  use arg l
  t=""; i=1
  do while i<=16
    if l~subchar(i)=1 then do
      j=i
      do while j<13; if l~subchar(j+1)=0 then leave; j=j+1; end
      if t\=="" then t=t","
      t=t||self~rn(i-1)
      if j>i then t=t"-"self~rn(j-1)
      i=j
    end
    i=i+1
  end
  return "{"t"}"
::method secondOperand private
  use arg d,bits
  if d["I"]=1 then do
    r=2*x2d(b2x(bits~substr(21,4))); v=x2d(b2x(bits~right(8)))
    d["kind"]="imm"; d["carry"]=""
    if r>0 then do
      v=v%2**r+v*2**(32-r)//4294967296; d["carry"]=v%2147483648
    end
    d["value"]=v
    return "#"v
  end
  return self~shifter(d,bits)
::method shifter private                   /* a register, shifted by a constant or a register */
  use arg d,bits
  d["kind"]="reg"; d["m"]=x2d(b2x(bits~right(4))); ty="LSL LSR ASR ROR"~word(x2d(b2x(bits~substr(26,2)))+1)
  if bits~substr(28,1)=1 then do
    d["s"]=x2d(b2x(bits~substr(21,4))); d["type"]=ty; d["amount"]=""
    return self~rn(d["m"])","ty self~rn(d["s"])
  end
  n=x2d(b2x(bits~substr(21,5)))
  if n=0 then select
    when ty="LSR" | ty="ASR" then n=32
    when ty="ROR" then ty="RRX"
    otherwise nop
  end
  d["type"]=ty; d["amount"]=n
  if ty="RRX" then return self~rn(d["m"])",RRX"
  if n=0 then return self~rn(d["m"])
  return self~rn(d["m"])","ty "#"n
::method decodeThumb private
  expose thumb
  use arg address
  if address//2\=0 then call fault "ADDRESS_ERROR","runs a Thumb instruction at the odd address" self~machine~where(address)
  b=self~memory~fetchCode(address,4)
  if b~length<2 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  w=b~left(2)~reverse; bits=x2b(c2x(w)); hit=.nil
  if thumb~hasIndex(bits~left(4)) then do f over thumb[bits~left(4)]
    if f~chip~size=32 then do
      if b~length<4 then iterate
      two=w||b~right(2)~reverse
      if \f~chip~fits(two) then iterate
      bits=x2b(c2x(two))
    end
    else if \f~chip~fits(w) then iterate
    if f~operandText="cond" then if x2d(b2x(bits~substr(5,4)))>13 then iterate
    hit=f
    leave
  end
  if hit==.nil then call fault "ILLEGAL_INSTRUCTION","the halfword 0x"c2x(w) "is not a Thumb instruction of ARMv4T"
  i=.AsmInstruction~new(address); d=hit~chip~all(bits); m=hit~instruction~mnemonic; o=hit~operandText
  i~form=hit; i~length=hit~chip~size%8; i~bytes=b~left(i~length); i~mnemonic=m; i~cond=""
  pc=wrap(address+4,4); d["pc"]=pc
  g=.directory~new; g["pc"]=pc; g["P"]=1; g["U"]=1; g["W"]=0; g["kind"]="imm"; g["carry"]=""; g["S"]=1
  op="DP"; g["fn"]=m; sf="S"
  high=(o~pos("Hd")>0)
  select
    when high then do
      g["d"]=d["H"]*8+d["d"]; g["n"]=g["d"]; self~asReg(g,d["s"]); g["S"]=(m="CMP"); sf=""
      t=self~rn(g["d"])","self~rn(d["s"])
    end
    when m="LSL" | m="LSR" | m="ASR" | m="ROR" then do
      g["fn"]="MOV"; g["d"]=d["d"]
      if d["i"]\==.nil then do
        self~asReg(g,d["s"]); g["type"]=m; g["amount"]=d["i"]
        if m\="LSL" & d["i"]=0 then g["amount"]=32
        t=self~rn(d["d"])","self~rn(d["s"])",#"g["amount"]
      end
      else do; self~asReg(g,d["d"]); g["type"]=m; g["amount"]=""; g["s"]=d["s"]; t=self~rn(d["d"])","self~rn(d["s"]); end
    end
    when m="NEG" then do; g["fn"]="RSB"; g["d"]=d["d"]; g["n"]=d["s"]; g["value"]=0; t=self~rn(d["d"])","self~rn(d["s"]); end
    when m="MUL" then do; op="MUL"; g["d"]=d["d"]; g["m"]=d["s"]; g["s"]=d["d"]; g["thumb"]=1; t=self~rn(d["d"])","self~rn(d["s"]); end
    when o="SP, imm" then do; g["d"]=13; g["n"]=13; g["value"]=d["i"]*4; g["S"]=0; sf=""; t="SP,#"d["i"]*4; end
    when o="Rd, PC, imm" | o="Rd, SP, imm" then do
      g["d"]=d["d"]; g["n"]=13; g["value"]=d["i"]*4; g["S"]=0; sf=""
      if o~pos("PC")>0 then do; g["fn"]="MOV"; g["value"]=wrap(pc-pc//4+d["i"]*4,4); end
      t=self~rn(d["d"])","o~word(2)"#"d["i"]*4
    end
    when o="Rd, imm" then do; g["d"]=d["d"]; g["n"]=d["d"]; g["value"]=d["i"]; t=self~rn(d["d"])",#"d["i"]; end
    when o="Rd, Rs, imm" then do; g["d"]=d["d"]; g["n"]=d["s"]; g["value"]=d["i"]; t=self~rn(d["d"])","self~rn(d["s"])",#"d["i"]; end
    when o="Rd, Rs, Rn" then do; g["d"]=d["d"]; g["n"]=d["s"]; self~asReg(g,d["n"]); t=self~rn(d["d"])","self~rn(d["s"])","self~rn(d["n"]); end
    when o="Rd, Rs" then do; g["d"]=d["d"]; g["n"]=d["d"]; self~asReg(g,d["s"]); t=self~rn(d["d"])","self~rn(d["s"]); end
    when m~left(3)="LDR" | m~left(3)="STR" then do
      op="MEM"; sf=""; g["d"]=d["d"]; g["load"]=(m~left(1)="L"); g["sign"]=(m~pos("RS")>0); z=m~right(1)
      g["size"]=4-3*(z="B")-2*(z="H")
      select
        when o~pos("pcrel")>0 then do; g["n"]=""; g["value"]=wrap(pc-pc//4+d["i"]*4,4); t=self~nameOf(g["value"]); end
        when o~pos("Ro")>0 then do; g["n"]=d["b"]; self~asReg(g,d["o"]); t="["self~rn(d["b"])","self~rn(d["o"])"]"; end
        when o~pos("SP")>0 then do; g["n"]=13; g["value"]=d["i"]*4; t="[SP,#"d["i"]*4"]"; end
        otherwise g["n"]=d["b"]; g["value"]=d["i"]*g["size"]; t="["self~rn(d["b"])",#"g["value"]"]"
      end
      t=self~rn(d["d"])","t
    end
    when m="PUSH" | m="POP" | m="LDM" | m="STM" then do
      op="BLOCK"; sf=""; l=bits~right(8)~reverse"00000000"; g["load"]=(m="POP" | m="LDM"); g["W"]=1; g["P"]=0; g["n"]=13
      if m="PUSH" then do; g["P"]=1; g["U"]=0; l=l~overlay(d["R"],15); end
      if m="POP" then l=l~overlay(d["R"],16)
      if m~length=3 & m\="POP" then do; g["n"]=d["b"]; if m="LDM" then g["W"]=1-l~subchar(d["b"]+1); end
      g["list"]=l; t=self~listText(l)
      if m="LDM" | m="STM" then do; t=self~rn(d["b"])"!,"t; sf="IA"; end
    end
    when m="B" then do
      op="B"; sf=""
      if o="cond" then do
        i~cond=armConditions()[d["c"]+1]; v=signed(d["i"],1)
      end
      else v=d["i"]-2048*(d["i"]>=1024)
      g["target"]=wrap(pc+2*v,4); t=self~nameOf(g["target"])
    end
    when m="BL" then do
      op="BL"; sf=""; v=d["i"]*2048+d["j"]
      if v>=2097152 then v=v-4194304
      g["target"]=wrap(pc+2*v,4); t=self~nameOf(g["target"])
    end
    when m="BX" then do; op="BX"; sf=""; g["m"]=d["s"]; t=self~rn(d["s"]); if g["m"]=15 then g["pc"]=pc-pc//4; end
    otherwise op="SWI"; sf=""; t="#"d["i"]
  end
  if wordpos(m,"TST CMP CMN")>0 then sf=""
  i~op="OP_"op; i~operands~append(g)
  i~text=((m||i~cond||sf)~left(7) t)~lower~strip
  return i
::method asReg private
  use arg g,m
  g["kind"]="reg"; g["m"]=m; g["type"]="LSL"; g["amount"]=0

/* ---------- execute ---------- */
::method execute
  use arg i
  self~set("PC",wrap(i~address+i~length,4))
  if i~cond\=="" then if \self~condition(i~cond) then return
  self~sendWith(i~op,.array~of(i~operands[1]))
::method condition private
  use arg c
  select
    when c="EQ" then return self~flag("Z")
    when c="NE" then return 1-self~flag("Z")
    when c="CS" then return self~flag("C")
    when c="CC" then return 1-self~flag("C")
    when c="MI" then return self~flag("N")
    when c="PL" then return 1-self~flag("N")
    when c="VS" then return self~flag("V")
    when c="VC" then return 1-self~flag("V")
    when c="HI" then return self~flag("C")*(1-self~flag("Z"))
    when c="LS" then return max(1-self~flag("C"),self~flag("Z"))
    when c="GE" then return self~flag("N")=self~flag("V")
    when c="LT" then return self~flag("N")\=self~flag("V")
    when c="GT" then return (1-self~flag("Z"))*(self~flag("N")=self~flag("V"))
    otherwise return max(self~flag("Z"),self~flag("N")\=self~flag("V"))
  end
::method value private                     /* register by number; PC reads ahead */
  use arg d,n
  if n=15 then return d["pc"]
  return self~need(self~rn(n))
::method go private                        /* a write to PC */
  use arg a,returning=.false
  if self~at("T")=1 then a=a-a//2
  else a=a-a//4
  if returning then self~leave(a,"the return")
  else if \self~calledByHand then self~jumpedBack(a)
  self~set("PC",a)
::method calledByHand private              /* MOV LR,PC then a jump is how ARMv4 calls through a register */
  if self~at("K.LR")\=="1111" then return .false
  back=self~pc
  if self~at("LR")-self~at("LR")//2\=back then return .false
  self~enter(back)
  return .true
::method operand private                   /* second operand: value, and the carry it leaves in sc */
  expose sc
  use arg d
  sc=""
  if d["kind"]="imm" then do
    sc=d["carry"]
    if sc==.nil then sc=""
    return d["value"]
  end
  n=d["amount"]; ty=d["type"]
  if n==0 & ty="LSL" then return self~value(d,d["m"])
  if n=="" then do
    if d["m"]=15 | d["s"]=15 then call fault "UNDEFINED_RESULT","PC with a shift by a register: the manual leaves the result undefined"
    n=self~value(d,d["s"])//256
    v=self~value(d,d["m"])
    if n=0 then return v
  end
  else v=self~value(d,d["m"])
  m=4294967296
  select
    when ty="LSL" then do
      if n<=32 then sc=v%2**(32-n)//2
      else sc=0
      if n>31 then return 0
      return v*2**n//m
    end
    when ty="LSR" then do
      if n<=32 then sc=v%2**(n-1)//2
      else sc=0
      if n>31 then return 0
      return v%2**n
    end
    when ty="ASR" then do
      h=v%2147483648
      if n>31 then do; sc=h; return h*(m-1); end
      sc=v%2**(n-1)//2
      return v%2**n+h*(m-2**(32-n))
    end
    when ty="RRX" then do
      sc=v//2
      return v%2+self~flag("C")*2147483648
    end
    otherwise
      k=n//32; r=v%2**k+v*2**(32-k)//m; sc=r%2147483648
      return r
  end
::method op_dp
  expose sc
  use arg d
  fn=d["fn"]; s=(d["S"]=1); m=4294967296; to=d["d"]
  if fn="MOV" then if \s then if d["kind"]="reg" then if d["amount"]==0 then if d["type"]="LSL" then if d["m"]\=15 then do
    v=self~copy(self~rn(d["m"]))              /* a plain move also moves a value that was never set */
    if to=15 then self~go(self~value(d,d["m"]),d["m"]=14)
    else self~put(self~rn(to),v,self~kx)
    return
  end
  if fn="EOR" then if d["kind"]="reg" then if d["amount"]==0 then if d["type"]="LSL" then if d["m"]=d["n"] then if d["n"]\=15 then do
    self~put(self~rn(to),0)
    if s then do; self~set("N",0); self~set("Z",1); end
    return
  end
  b=self~operand(d); c=sc; a=0
  if fn\="MOV" & fn\="MVN" then a=self~value(d,d["n"])
  arith=.true; v=""
  select
    when fn="ADD" | fn="CMN" then do; x=a; y=b; k=0; end
    when fn="ADC" then do; x=a; y=b; k=self~flag("C"); end
    when fn="SUB" | fn="CMP" then do; x=a; y=m-1-b; k=1; end
    when fn="SBC" then do; x=a; y=m-1-b; k=self~flag("C"); end
    when fn="RSB" then do; x=b; y=m-1-a; k=1; end
    when fn="RSC" then do; x=b; y=m-1-a; k=self~flag("C"); end
    otherwise
      arith=.false
      select
        when fn="AND" | fn="TST" then r=band(a,b,4)
        when fn="EOR" | fn="TEQ" then r=bxor(a,b,4)
        when fn="ORR" then r=bor(a,b,4)
        when fn="BIC" then r=band(a,m-1-b,4)
        when fn="MVN" then r=m-1-b
        otherwise r=b
      end
  end
  if arith then do
    r=x+y+k; c=(r>=m); r=r//m; h=2147483648
    v=(x%h=y%h)*(r%h\=x%h)
  end
  store=(wordpos(fn,"TST TEQ CMP CMN")=0)
  if s & store & to=15 then call fault "PRIVILEGED","an instruction with S that writes PC also restores the saved flags; user programs have none"
  if s then do
    self~set("N",r%2147483648); self~set("Z",r=0)
    if c\=="" then self~set("C",c)
    if arith then self~set("V",v)
  end
  if store then do
    if to=15 then self~go(r)
    else self~put(self~rn(to),r)
  end
::method longFlags private
  use arg d,n,z
  if d["S"]\=1 then return
  self~set("N",n); self~set("Z",z); self~set("C","?")
::method op_mul
  use arg d
  if d["d"]=d["m"] & d["thumb"]==.nil then call fault "UNDEFINED_RESULT","MUL with the first two registers equal is not allowed before ARMv6","Exchange the two factors."
  r=self~value(d,d["m"])*self~value(d,d["s"])//4294967296
  self~put(self~rn(d["d"]),r); self~longFlags(d,r%2147483648,r=0)
::method op_mla
  use arg d
  if d["d"]=d["m"] then call fault "UNDEFINED_RESULT","MLA with the first two registers equal is not allowed before ARMv6","Exchange the two factors."
  r=(self~value(d,d["m"])*self~value(d,d["s"])+self~value(d,d["n"]))//4294967296
  self~put(self~rn(d["d"]),r); self~longFlags(d,r%2147483648,r=0)
::method wide private                      /* n is the low half, d the high half */
  use arg d,sign,add
  if d["n"]=d["d"] | d["n"]=d["m"] | d["d"]=d["m"] then call fault "UNDEFINED_RESULT","a long multiply needs three different registers for the two halves and the first factor"
  a=self~value(d,d["m"]); b=self~value(d,d["s"])
  if sign then do; a=signed(a,4); b=signed(b,4); end
  r=a*b
  if add then r=r+self~value(d,d["d"])*4294967296+self~value(d,d["n"])
  r=wrap(r,8)
  self~put(self~rn(d["n"]),r//4294967296); self~put(self~rn(d["d"]),r%4294967296)
  self~longFlags(d,r%9223372036854775808,r=0)
  if d["S"]=1 then self~set("V","?")
::method op_umull
  use arg d
  self~wide(d,0,0)
::method op_umlal
  use arg d
  self~wide(d,0,1)
::method op_smull
  use arg d
  self~wide(d,1,0)
::method op_smlal
  use arg d
  self~wide(d,1,1)
::method op_mem
  use arg d
  n=d["n"]; size=d["size"]; to=d["d"]; back=(d["P"]=0 | d["W"]=1)
  if n=="" then a=d["value"]                  /* Thumb, relative to PC: already an address */
  else do
    b=self~value(d,n); o=self~operand(d)
    if d["U"]=0 then o=-o
    moved=wrap(b+o,4); a=b
    if d["P"]=1 then a=moved
    if back & (n=15 | n=to) then call fault "UNDEFINED_RESULT","the base register is written back and also loaded, stored or PC: the manual leaves the result undefined"
  end
  if size=2 & a//2=1 then call fault "ADDRESS_ERROR","a halfword at the odd address" self~machine~where(a)": the manual leaves the result undefined"
  turn=0
  if size=4 & a//4\=0 then do
    turn=a//4
    self~machine~note("UNALIGNED","a word at" self~machine~where(a)", which is not a multiple of 4: ARMv4 reads the aligned word and rotates it, and writes to the aligned address")
    a=a-turn
  end
  if n\=="" then if back then self~put(self~rn(n),moved)
  if d["load"] then do
    v=self~load(a,size); k=self~kx
    if turn>0 then do
      v=v%2**(8*turn)+v*2**(32-8*turn)//4294967296; k=k~substr(turn+1)k~left(turn)
    end
    if d["sign"]=1 then do; v=wrap(signed(v,size),4); k=k||copies(k~right(1),4-size); end
    else k=k||copies("1",4-size)
    if to=15 then do
      if k~pos("0")>0 then self~uninitialised("the address at" self~machine~where(a))
      self~go(v,n==13)
    end
    else self~put(self~rn(to),v,k)
  end
  else do
    if to=15 then call fault "UNDEFINED_RESULT","storing PC gives a value that differs between ARM chips"
    v=self~copy(self~rn(to)); self~store(a,size,v//pow256(size),self~kx)
  end
::method op_block
  use arg d
  l=d["list"]; c=l~countstr("1"); n=d["n"]
  if c=0 then call fault "UNDEFINED_RESULT","an empty register list: the manual leaves the result undefined"
  if n=15 then call fault "UNDEFINED_RESULT","PC as the base of a block transfer: the manual leaves the result undefined"
  b=self~value(d,n); inList=(l~subchar(n+1)=1)
  if inList & d["W"]=1 then if d["load"] | l~pos("1")\=n+1 then call fault "UNDEFINED_RESULT","the base register is written back and is also in the list: the manual leaves the result undefined"
  if b//4\=0 then call fault "ADDRESS_ERROR","a block transfer at" self~machine~where(b)", which is not a multiple of 4"
  if d["U"]=1 then do; a=b+4*d["P"]; end_=b+4*c; end
  else do; a=b-4*c+4*(1-d["P"]); end_=b-4*c; end
  if \d["load"] then do i=0 to 15
    if l~subchar(i+1)=0 then iterate
    if i=15 then call fault "UNDEFINED_RESULT","storing PC gives a value that differs between ARM chips"
    v=self~copy(self~rn(i)); self~store(wrap(a,4),4,v,self~kx); a=a+4
  end
  if d["W"]=1 then self~put(self~rn(n),wrap(end_,4))
  if d["load"] then do i=0 to 15
    if l~subchar(i+1)=0 then iterate
    v=self~load(wrap(a,4),4); a=a+4
    if i=15 then do
      if self~kx~pos("0")>0 then self~uninitialised("the return address at" self~machine~where(a-4))
      self~go(v,n=13)
    end
    else self~put(self~rn(i),v,self~kx)
  end
::method op_swp
  use arg d
  if d["n"]=d["m"] | d["n"]=d["d"] then call fault "UNDEFINED_RESULT","SWP with the address register used twice: the manual leaves the result undefined"
  a=self~value(d,d["n"]); size=4-3*d["B"]; self~aligned(a,size,"swaps")
  v=self~load(a,size); k=self~kx||copies("1",4-size)
  w=self~copy(self~rn(d["m"])); self~store(a,size,w//pow256(size),self~kx)
  self~put(self~rn(d["d"]),v,k)
::method op_b
  use arg d
  self~set("PC",d["target"])
::method op_bl                             /* in Thumb state LR has bit 0 set, for BX */
  use arg d
  back=self~pc
  self~put("LR",back+self~at("T")); self~enter(back)
  self~set("PC",d["target"])
::method op_bx
  use arg d
  a=self~value(d,d["m"]); t=a//2
  if t=0 & a//4\=0 then call fault "ADDRESS_ERROR","BX to" self~machine~where(a)": bit 0 selects ARM state, which needs a multiple of 4"
  a=a-t
  if d["m"]=14 then self~leave(a,"BX LR")
  else if \self~calledByHand then self~jumpedBack(a)
  if t\=self~at("T") then self~set("T",t)
  self~set("PC",a)
::method op_mrs
  use arg d
  v=16+self~at("T")*32+self~flag("N")*2147483648+self~flag("Z")*1073741824+self~flag("C")*536870912+self~flag("V")*268435456
  self~put(self~rn(d["d"]),v)
::method op_msr
  use arg d
  v=self~value(d,d["m"])%268435456
  self~set("N",v%8); self~set("Z",v%4//2); self~set("C",v%2//2); self~set("V",v//2)
::method op_swi
  self~environment~trap

/* ---------- GNU syntax, divided and unified ---------- */
::class ArmV4TAssembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose cpu thumb pool literals bases
  use arg cpu
  self~init:super(cpu~instructionSet,.array~of("@",";","//"),65536,4)
  literals=.directory~new; thumb=.false; pool=.array~new
  bases=.array~new
  do p over cpu~instructionSet~instructions; bases~append(p~mnemonic); end
  bases~append("SVC"); bases~append("ADR"); bases~append("NOP")
::method assemble                          /* constants of LDR r,=x go behind the program */
  use arg text
  if text~isA(.array) then text=text~copy
  else text=text~changestr("0D"x,"")~makearray
  text~append(" .pool")
  return self~assemble:super(text)
::method isRegister
  expose cpu
  use arg w
  return cpu~parseRegister(w)\==.nil | w~upper="PC" | w~upper="R15"
::method isDirective
  use arg m
  if wordpos(m~upper~strip("L","."),"POOL LTORG THUMB ARM CODE THUMB_FUNC FORCE_THUMB REQ")>0 & m~left(1)="." then return .true
  return self~isDirective:super(m)
::method isInstruction
  use arg w
  return self~split(w)\==.nil | self~instructionSet~refusal(w)\==.nil
::method startPass
  expose thumb pool
  self~startPass:super; thumb=.false; pool=.array~new
::method directive
  expose thumb pool literals
  use arg l
  m=l~mnemonic~strip("L",".")
  select
    when m="THUMB" | m="THUMB_FUNC" | m="FORCE_THUMB" then thumb=.true
    when m="ARM" then thumb=.false
    when m="CODE" then thumb=(l~rest=16)
    when m="POOL" | m="LTORG" then do
      l~group="data/rw"
      if pool~items=0 then return ""
      b=copies("00"x,(4-self~here//4)//4)
      do x over pool
        literals[x]=self~here+b~length
        parse var x . "=" e
        v=self~expression~value(e)
        if v=="?" then v=0
        b=b||d2c(wrap(self~ranged(v,-2147483648,4294967295,e),4),4)~reverse
      end
      pool=.array~new
      return b
    end
    otherwise return self~directive:super(l)
  end
  return ""
::method split private                     /* mnemonic -> array(base, condition, suffix) or .nil */
  expose bases
  use arg m
  m=m~upper
  if m~right(2)=".N" then m=m~left(m~length-2)
  best=.nil
  do b over bases
    if m~left(b~length)\==b then iterate
    r=m~substr(b~length+1)
    block=(b="LDM" | b="STM")
    ok="S"
    if wordpos(b,"LDR STR")>0 then ok="B H SB SH T BT"
    if block then ok="IA IB DA DB FD FA ED EA"
    if b="SWP" then ok="B"
    if wordpos(b,"B BL BX SWI SVC MRS MSR ADR NOP PUSH POP LDRB STRB LDRH STRH LDRSB LDRSH TST TEQ CMP CMN")>0 then ok=""
    c=""; s=""
    if r\=="" then do
      hit=.false
      do k over "EQ NE CS CC MI PL VS VC HI LS GE LT GT LE AL HS LO"~makearray(" ")
        if r~left(2)==k then if r~length=2 | wordpos(r~substr(3),ok)>0 then do; c=k; s=r~substr(3); hit=.true; end
        else nop
        if \hit then if r~length>2 then if r~right(2)==k then if wordpos(r~left(r~length-2),ok)>0 then do; c=k; s=r~left(r~length-2); hit=.true; end
        if hit then leave
      end
      if \hit then do
        if wordpos(r,ok)=0 then iterate
        s=r
      end
    end
    if best==.nil then best=.array~of(b,c,s)
    else if b~length>best[1]~length then best=.array~of(b,c,s)
  end
  if best\==.nil then do
    if best[2]="HS" then best[2]="CS"
    if best[2]="LO" then best[2]="CC"
    if best[2]="AL" then best[2]=""
    if best[1]="SVC" then best[1]="SWI"
    if best[1]~length>3 & (best[1]~left(3)="LDR" | best[1]~left(3)="STR") then do
      best[3]=best[1]~substr(4); best[1]=best[1]~left(3)
    end
  end
  return best
::method encode
  expose thumb
  use arg l
  l~group="code/rx"
  s=self~split(l~mnemonic)
  if s==.nil then self~unknownMnemonic(l~mnemonic)
  align=4-2*thumb
  if self~here//align\=0 then call fault "ADDRESS_ERROR","this instruction would start at 0x"d2x(self~here)", which is not a multiple of" align,"Put .align 2 before it."
  r=l~rest; t=""; depth=0
  do i=1 to r~length                          /* commas inside { } are not separators */
    c=r~subchar(i)
    if c="{" then depth=1
    if c="}" then depth=0
    if depth & c="," then c="/"
    t=t||c
  end
  a=self~splitOperands(t)
  if thumb then b=self~encodeThumb(l,s[1],s[2],s[3],a)
  else b=self~encodeArm(l,s[1],s[2],s[3],a)
  return b
::method r private                         /* register number, or -1 */
  expose cpu
  use arg t
  if t==.nil then return -1
  t=t~strip~upper
  if t="PC" | t="R15" then return 15
  p=cpu~parseRegister(t)
  if p==.nil then return -1
  return cpu~registerNames~index(p[1])-1
::method mustR private
  use arg t
  n=self~r(t)
  if n<0 then call fault "BAD_OPERAND","'"t"' should be a register"
  return n
::method const private                     /* #x -> value, "?" or .nil */
  use arg t
  if t==.nil then return .nil
  t=t~strip
  if t~left(1)\="#" then return .nil
  return self~expression~value(t~substr(2))
::method regList private                   /* {r0-r3/lr} -> 16 characters, R0 last */
  use arg t
  t=t~strip
  if t~left(1)\="{" | t~right(1)\="}" then call fault "BAD_OPERAND","'"t"' should be a register list like {r0-r3,lr}"
  t=t~substr(2,t~length-2); m=copies("0",16)
  do while t\==""
    parse var t x "/" t
    parse var x x "-" y
    x=self~mustR(x)
    if y="" then y=x
    else y=self~mustR(y)
    do i=x to y; m=m~overlay("1",16-i); end
  end
  return m
::method form private
  use arg m,state,operands=""
  do f over self~instructionSet~published(m)~forms
    if f~sizes[1]==state then if operands=="" | f~operandText==operands then return f~chip
  end
  return .nil
::method put32 private
  use arg pattern,d,cond
  if cond="" then d["c"]=14
  else d["c"]=armConditions()~index(cond)-1
  return pattern~put(d)~reverse
::method rotated private                   /* 12-bit form of a constant, or "" */
  use arg v
  v=wrap(v,4)
  do i=0 to 15
    x=v*2**(2*i)//4294967296+v%2**(32-2*i)
    if x<256 then return i*256+x
  end
  return ""
::method shiftBits private                 /* rm and an optional shift, as 12 bits */
  use arg a,at
  m=self~mustR(a[at])
  if a~items=at then return m
  if a~items>at+1 then call fault "BAD_OPERAND","too many operands"
  parse upper value a[at+1]~strip with ty n
  if ty="RRX" then return 96+m
  if ty~pos("#")>1 then parse value a[at+1]~strip with ty "#" n
  if a[at+1]~pos("#")>0 then n="#"||a[at+1]~substr(a[at+1]~pos("#")+1)
  ty=ty~upper~strip
  k=wordpos(ty,"LSL LSR ASR ROR ASL")-1
  if k<0 then call fault "BAD_OPERAND","'"a[at+1]"' is not a shift"
  if k=4 then k=0
  v=self~const(n)
  if v==.nil then return self~mustR(n)*256+k*32+16+m
  if v=="?" then v=0
  if v=0 then return m
  v=self~ranged(v,1,32-(k=0 | k=3),"the shift")
  return v//32*128+k*32+m
::method encodeArm private
  use arg l,m,c,s,a
  d=.directory~new; n=a~items
  if m="NOP" then return self~put32(self~form("MOV","ARM"),d,c)
  if m="PUSH" | m="POP" then do
    s="DB"
    if m="POP" then s="IA"
    m="LDM STM"~word(1+(m="PUSH")); a=.array~of("sp!",a[1]); n=2
  end
  if wordpos(m,"LSL LSR ASR ROR")>0 then do    /* LSL r0,r1,#2 is MOV r0,r1,LSL #2 */
    if n=2 then a=.array~of(a[1],a[1],a[2])
    a=.array~of(a[1],a[2],m a[3]); m="MOV"; n=3
  end
  if m="NEG" then do; a~append("#0"); m="RSB"; n=3; end
  if m="ADR" then do
    v=self~expression~value(a[2]); d["d"]=self~mustR(a[1]); d["n"]=15; d["I"]=1; m="ADD"
    if v=="?" then v=0
    else v=v-self~here-8
    if v<0 then do; m="SUB"; v=-v; end
    o=self~rotated(v)
    if o=="" then call fault "OUT_OF_RANGE","ADR cannot reach" a[2] "with one instruction","Use LDR" a[1]",="a[2]
    d["o"]=o
    return self~put32(self~form(m,"ARM"),d,c)
  end
  p=self~form(m,"ARM")
  if p==.nil then call fault "NO_SUCH_FORM",m "is a Thumb instruction and has no ARM form","Put .thumb before it, or write the ARM instruction it stands for."
  select
    when p~has("o") & \p~has("P") then do          /* data processing */
      d["S"]=(s="S"); at=1
      if wordpos(m,"TST TEQ CMP CMN")=0 then do; d["d"]=self~mustR(a[1]); at=2; end
      if m\="MOV" & m\="MVN" then do
        shifted=.false                             /* ADD r0,r1,LSL #2 leaves the first operand out too */
        if at=2 then if n=3 then shifted=wordpos(a[3]~word(1)~upper~left(3),"LSL LSR ASR ROR RRX")>0
        if n=at | shifted then d["n"]=d["d"]       /* ADD r0,#1 */
        else do; d["n"]=self~mustR(a[at]); at=at+1; end
      end
      if n<at then self~noForm(l,self~instructionSet~published(m)~forms)
      v=self~const(a[at])
      if v==.nil then do; d["I"]=0; d["o"]=self~shiftBits(a,at); end
      else do
        if v=="?" then v=0
        self~ranged(v,-2147483648,4294967295,a[at])
        d["I"]=1; o=self~rotated(v)
        if o=="" then do                           /* the complementary instruction, as GNU as does */
          i=wordpos(m,"MOV MVN AND BIC ADD SUB CMP CMN ADC SBC"); w=-1-v
          if i>4 & i<9 then w=-v
          if i>0 then o=self~rotated(w)
          if o=="" then call fault "OUT_OF_RANGE","the constant" a[at] "is not an 8-bit value turned by an even number of bits, which is all an ARM instruction can hold","Write LDR rX,="a[at]~substr(2) "to load it from memory."
          p=self~form("MVN MOV BIC AND SUB ADD CMN CMP SBC ADC"~word(i),"ARM")
        end
        d["o"]=o
      end
    end
    when wordpos(m,"MUL MLA UMULL UMLAL SMULL SMLAL")>0 then do
      d["S"]=(s="S"); w="d m s n"
      if m="MUL" then do; w="d m s"; if n=2 then do; a=.array~of(a[1],a[2],a[1]); n=3; end; end
      if m~length=5 then w="n d m s"
      if n\=w~words then self~noForm(l,self~instructionSet~published(m)~forms)
      do i=1 to n; d[w~word(i)]=self~mustR(a[i]); end
    end
    when m="LDR" | m="STR" then return self~encodeMemory(l,m,c,s,a)
    when m="LDM" | m="STM" then do
      if n\=2 then self~noForm(l,self~instructionSet~published(m)~forms)
      b=a[1]~strip; d["W"]=(b~right(1)="!"); d["n"]=self~mustR(b~strip("T","!"))
      if s="" then s="IA"
      if wordpos(s,"FD FA ED EA")>0 then do
        if m="LDM" then s="IA DA IB DB"~word(wordpos(s,"FD FA ED EA"))
        else s="DB IB DA IA"~word(wordpos(s,"FD FA ED EA"))
      end
      d["U"]=(s~left(1)="I"); d["P"]=(s~right(1)="B"); d["l"]=x2d(b2x(self~regList(a[2])))
      if d["l"]=0 then call fault "BAD_OPERAND","the register list is empty"
    end
    when m="SWP" then do; d["B"]=(s="B"); d["d"]=self~mustR(a[1]); d["m"]=self~mustR(a[2]); d["n"]=self~mustR(a[3]~strip("B","[")~strip("T","]")); end
    when m="B" | m="BL" then do
      v=self~expression~value(a[1])
      if v=="?" then v=0
      else v=v-self~here-8
      if v//4\=0 then call fault "ADDRESS_ERROR","the target" a[1] "is not a whole number of ARM instructions away","Thumb code is reached with BX."
      d["i"]=self~ranged(v,-33554432,33554428,"the distance to" a[1])%4
    end
    when m="BX" then d["m"]=self~mustR(a[1])
    when m="MRS" then d["d"]=self~mustR(a[1])
    when m="MSR" then do
      if a[1]~upper~left(4)\="CPSR" then call fault "PRIVILEGED",a[1] "is not available to a user program"
      d["m"]=self~mustR(a[2])
    end
    otherwise do                                   /* SWI */
      v=self~expression~value(a[1]~strip~strip("L","#"))
      d["i"]=self~ranged(v,0,16777215,"the number")
    end
  end
  return self~put32(p,d,c)
::method literal private                   /* =x: its address, as known from the pass before */
  expose pool literals
  use arg e
  key="P"self~sectionBase"="e~strip
  if \pool~hasItem(key) then pool~append(key)
  if literals[key]==.nil then return "?"
  return literals[key]
::method encodeMemory private
  use arg l,m,c,s,a
  d=.directory~new; d["d"]=self~mustR(a[1]); n=a~items
  small=(wordpos(s,"H SB SH")>0)
  p=self~form(m||s~copies(small),"ARM")
  if p==.nil then call fault "NO_SUCH_FORM",m||s "does not exist: a store has no sign","Use STRB or STRH."
  if n<2 then self~noForm(l,self~instructionSet~published(m)~forms)
  if \small then d["B"]=(s~left(1)="B")
  d["P"]=1; d["U"]=1; d["W"]=0
  t=a[2]~strip; o=.nil; at=0
  if t~left(1)="=" then target=self~literal(t~substr(2))
  else if t~left(1)\="[" then target=self~expression~value(t)
  else target=""
  if target\=="" then do
    d["n"]=15
    if target=="?" then v=0
    else v=target-self~here-8
  end
  else do
    if t~right(1)="!" then do; d["W"]=1; t=t~left(t~length-1)~strip; end
    if t~right(1)\="]" then call fault "BAD_OPERAND","a ] is missing in" a[2]
    in=self~splitOperands(t~substr(2,t~length-2)); d["n"]=self~mustR(in[1]); v=0
    if n>2 then do; d["P"]=0; in=a; k=3; end
    else k=2
    if in~items>=k then do
      v=self~const(in[k])
      if v==.nil then do
        x=in[k]~strip
        if x~left(1)="-" then do; d["U"]=0; in[k]=x~substr(2); end
        if x~left(1)="+" then in[k]=x~substr(2)
        o=self~shiftBits(in,k)
        if o//32>=16 then call fault "NO_SUCH_FORM","an address cannot be shifted by a register"
        if small & o>15 then call fault "NO_SUCH_FORM","a halfword or signed byte address cannot have a shift"
      end
    end
    if s="T" | s="BT" then d["W"]=1
  end
  if o==.nil then do
    if v=="?" then v=0
    if v<0 then do; d["U"]=0; v=-v; end
    if small then do; self~ranged(v,0,255,"the offset"); d["I"]=1; o=v%16*16+v//16; end
    else do; self~ranged(v,0,4095,"the offset"); d["I"]=0; o=v; end
  end
  else d["I"]=\small
  if small then do; w=o; end
  d["o"]=o
  return self~put32(p,d,c)
::method encodeThumb private
  use arg l,m,c,s,a
  if c\=="" & m\="B" then call fault "NO_SUCH_FORM","in Thumb state only a branch can have a condition"
  if m="NOP" then return "C046"x
  if wordpos(m,"LDR STR")>0 then m=m||s
  if m="ADR" then do; m="ADD"; adr=.true; end
  else adr=.false
  if m="RSB" & a~items=3 then if self~const(a[3])==0 then do; m="NEG"; a=.array~of(a[1],a[2]); end
  if (m="LDM" | m="STM") & s\="" & s\="IA" & s\="FD" & s\="EA" then call fault "NO_SUCH_FORM","Thumb has only LDMIA and STMIA"
  if m="LDM" | m="STM" then if a~items>0 then if self~r(a[1]~strip("T","!"))=13 then call fault "NO_SUCH_FORM","use PUSH and POP for the stack in Thumb state"
  pub=self~instructionSet~published(m); any=.false
  if pub\==.nil then do f over pub~forms; if f~sizes[1]="Thumb" then any=.true; end
  if \any then call fault "NO_SUCH_FORM",m "has no Thumb form"
  tries=.array~of(a); n=a~items
  if adr then tries=.array~of(.array~of(a[1],"PC","@"a[2]))
  if m="MOV" & n=2 then if self~r(a[1])>=0 & self~r(a[1])<8 & self~r(a[2])>=0 & self~r(a[2])<8 then do    /* between low registers it is a shift or an add */
    m="LSL"; tries=.array~of(.array~of(a[1],a[2],"#0"))
    if s\="S" then do; m="ADD"; end
    pub=self~instructionSet~published(m)
  end
  if n=3 then do                              /* ADD r0,r0,r1 is ADD r0,r1 */
    if self~r(a[1])=self~r(a[2]) & self~r(a[1])>=0 then tries~append(.array~of(a[1],a[3]))
    if self~r(a[1])=self~r(a[3]) & wordpos(m,"ADD AND ORR EOR MUL ADC")>0 then tries~append(.array~of(a[1],a[2]))
  end
  if n=2 & (m="ADD" | m="SUB") then if self~r(a[2])>=0 then tries~insert(.array~of(a[1],a[1],a[2]),.nil)
  range=.nil
  do x over tries; do f over pub~forms
    if f~sizes[1]\="Thumb" then iterate
    b=self~thumbForm(f,x,c,s)
    if b==.nil then iterate
    if b~isA(.AsmFault) then do; if range==.nil then range=b; iterate; end
    return b
  end; end
  if range\==.nil then raise syntax 93.900 array(range)
  t=.array~new
  do f over pub~forms; if f~sizes[1]="Thumb" then t~append(f); end
  self~noForm(l,t)
::method thumbForm private                 /* bytes, .nil when the shape is wrong, a fault when the value is */
  use arg f,a,c,s
  d=.directory~new; p=f~chip; o=f~operandText; m=f~instruction~mnemonic
  w=f~operands; at=0; scale=1
  if m~left(3)="LDR" | m~left(3)="STR" then do; scale=4; if m~right(1)="H" then scale=2; if m~right(1)="B" then scale=1; end
  if o~pos("SP")>0 | o~pos("PC")>0 | o~pos("pcrel")>0 then scale=4
  if o~pos("[")>0 then w=.array~of("Rd","[")
  if w~items\=a~items then return .nil
  if (o="cond")\=(c\=="") then return .nil
  hi=.false
  do x over w
    at=at+1; t=a[at]~strip
    select
      when x~length=2 & x~left(1)="R" & x\="Rm" then do
        n=self~r(t)
        if n<0 | n>7 then return .nil
        d[x~right(1)~lower]=n
      end
      when x="Hd" | x="Hs" then do
        n=self~r(t)
        if n<0 then return .nil
        if n>7 then hi=.true
        if x="Hd" then do; d["d"]=n//8; d["H"]=n%8; end
        else d["s"]=n
      end
      when x="SP" | x="PC" then if self~r(t)\=13+2*(x="PC") then return .nil
      when x="Rb!" then do
        n=self~r(t~strip("T","!"))
        if n<0 | n>7 then return .nil
        if t~right(1)\="!" & m="STM" then return .AsmFault~new("NO_SUCH_FORM","Thumb STM always writes the base back: write" t"!")
        d["b"]=n
      end
      when x="list" then do
        if t~left(1)\="{" then return .nil
        r=self~regList(t); d["l"]=x2d(b2x(r~right(8))); rest=r~left(8)
        if m="PUSH" then do; d["R"]=rest~subchar(2); rest=rest~overlay("0",2); end
        if m="POP" then do; d["R"]=rest~subchar(1); rest=rest~overlay("0",1); end
        if rest\="00000000" then return .AsmFault~new("NO_SUCH_FORM","Thumb" m "takes only R0 to R7 here, and LR with PUSH or PC with POP")
      end
      when x="imm" then do
        if t~left(1)="@" then do
          v=self~expression~value(t~substr(2)); pc=self~here+4
          if v\=="?" then v=v-(pc-pc//4)
        end
        else if m="SWI" then v=self~expression~value(t~strip("L","#"))
        else v=self~const(t)
        if v==.nil then return .nil
        n=p~fields["i"]~items
        if v=="?" then v=0
        if m="LSR" | m="ASR" then do; if v=32 then v=0; else if v=0 then return .AsmFault~new("OUT_OF_RANGE","a shift by 0 does not exist for" m); end
        e=self~scaled(v,scale,n,t)
        if e~isA(.AsmFault) then return e
        d["i"]=e
      end
      when x="[" then do
        if t~left(1)\="[" | t~right(1)\="]" then return .nil
        in=self~splitOperands(t~substr(2,t~length-2)); b=self~r(in[1])
        if (b=13)\=(o~pos("SP")>0) | b>7 & b\=13 | b<0 then return .nil
        if b\=13 then d["b"]=b
        if o~pos("Ro")>0 then do
          if in~items\=2 then return .nil
          n=self~r(in[2])
          if n<0 | n>7 then return .nil
          d["o"]=n
        end
        else do
          v=0
          if in~items=2 then v=self~const(in[2])
          if v==.nil then return .nil
          if v=="?" then v=0
          e=self~scaled(v,scale,p~fields["i"]~items,t)
          if e~isA(.AsmFault) then return e
          d["i"]=e
        end
      end
      when x="pcrel" then do
        if t~left(1)="[" then return .nil
        if t~left(1)="=" then v=self~literal(t~substr(2))
        else v=self~expression~value(t)
        pc=self~here+4
        if v=="?" then v=0
        else v=v-(pc-pc//4)
        e=self~scaled(v,4,8,t)
        if e~isA(.AsmFault) then return e
        d["i"]=e
      end
      otherwise do                                 /* label, cond */
        v=self~expression~value(t)
        if v=="?" then v=0
        else v=v-self~here-4
        if m="BL" then n=22
        else n=11-3*(c\=="")
        if v<-(2**n) | v>=2**n then return .AsmFault~new("OUT_OF_RANGE","the target" t "is" v "bytes away; this branch reaches" (-(2**n)) "to" (2**n-2))
        v=wrap(v%2,4)
        if m="BL" then do; d["i"]=v%2048//2048; d["j"]=v//2048; end
        else d["i"]=v//2**(n)
        if c\=="" then d["c"]=armConditions()~index(c)-1
      end
    end
  end
  if o="Hd, Hs" then if \hi then return .nil
  b=p~put(d)
  if b~length=4 then return b~left(2)~reverse||b~right(2)~reverse
  return b~reverse
::method scaled private
  use arg v,scale,bits,t
  if v//scale\=0 then return .AsmFault~new("OUT_OF_RANGE",t": the offset" v "is not a multiple of" scale)
  if v<0 | v%scale>=2**bits then return .AsmFault~new("OUT_OF_RANGE",t "gives" v"; this Thumb instruction holds 0 to" (2**bits-1)*scale)
  return v%scale
::method build
  use arg program
  self~build:super(program)
  self~markThumb(program)
::method markThumb private                 /* an odd entry address starts in Thumb state */
  expose starts
  use arg program
  t=.false
  do l over program~source
    u=l~upper~strip
    if u~left(6)=".THUMB" | u~space(1)=".CODE 16" | u~left(12)=".FORCE_THUMB" then t=.true
    if u=".ARM" | u~space(1)=".CODE 32" then t=.false
    if u~left(program~entryName~length+1)==program~entryName~upper":" then do
      if t then program~entry=program~entry+1
      return
    end
  end
  if program~entryName=="" then do l over program~source
    u=l~upper~strip
    if u~left(6)=".THUMB" then do; program~entry=program~entry+1; return; end
    if u=="" | u~left(1)="." | u~left(1)="@" then iterate
    return
  end
