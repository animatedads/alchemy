/* X86_64.cls - Intel 64 / AMD64 in 64-bit mode as a CPU module, and its assembler syntax.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Everything about encodings comes from isa/x86-64.isa. */
::requires "AsmMachineCore.cls"
::requires "InstructionSet.cls"
::requires "AsmAssembler.cls"
::requires "X86_Sse.cls"
::options digits 45

::routine x86Registers
  return "RAX RCX RDX RBX RSP RBP RSI RDI R8 R9 R10 R11 R12 R13 R14 R15"~makearray(" ")
::routine x86RegisterText public                 /* name as programmers write it, by size */
  use arg r,n,high=.false
  if high then return r~substr(2,1)"H"
  if r~right(1)~datatype("W") then return r||"BW D   "~subchar(n)~strip
  s=r~substr(2)
  select
    when n=8 then return r
    when n=4 then return "E"s
    when n=2 then return s
    when s~right(1)="X" then return s~left(1)"L"
    otherwise return s"L"
  end
::routine x86SizeName
  use arg n
  return "byte word . dword . . . qword . . . . . . . oword"~word(n)

/* One form of the published set for one operand size, worked out once. */
::class X86Form public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute form get
::attribute op get
::attribute cond get
::attribute osz                            /* 2 4 8, or 0 when the operand size does not matter */
::attribute d64 get
::attribute need get                       /* mandatory prefix 66 F2 F3, or "" */
::attribute vector get                     /* an instruction on XMM registers */
::attribute opcode get                     /* characters */
::attribute digit get                      /* "" none, r, or 0-7 */
::attribute plusReg get
::attribute imm get                        /* bytes */
::attribute rel get
::attribute words get
::attribute text get
::attribute strSize get
::attribute mnemonic get
::method init
  expose form op cond osz d64 need opcode digit plusReg imm rel words text strSize mnemonic vector
  use arg form,mnemonic,op,cond,v
  vector=(form~operandText~pos("xmm")>0)
  if vector then op="OP_SSE"
  self~form=form
  osz=v; d64=.false; need=""; digit=""; plusReg=.false; imm=0; rel=0; strSize=0
  op_=""; words=.array~new; cc=wordpos(cond,"O NO B AE E NE BE A S NS P NP L GE LE G")-1
  t=""
  do w over form~encoding~makearray(" ")
    t=t w
    select
      when w="REX.W" then osz=8
      when w="NP" then nop
      when op_=="" & (w="F3" | w="F2" | w="66" & vector) then need=x2c(w)
      when w="66" & op_=="" then osz=2
      when w="d64" then d64=.true
      when w~left(1)="/" then digit=w~substr(2)
      when w="ib" | w="iw" | w="id" then imm="1 2 4"~word(pos(w~right(1),"bwd"))
      when w="iz" then imm=min(v,4)
      when w="iv" then imm=v
      when w="cb" then rel=1
      when w="cd" then rel=4
      when w~left(3)="str" then strSize=w~substr(4)%8
      when w~right(2)="+r" then do; op_=op_||x2c(w~left(2)); plusReg=.true; end
      when w~right(3)="+cc" then op_=op_||d2c(x2d(w~left(2))+cc)
      when w~datatype("X") & w~length=2 then op_=op_||x2c(w)
      otherwise call fault "BAD_INSTRUCTION_SET",mnemonic": unknown encoding word" w
    end
  end
  opcode=op_
  o_=""
  do w over form~operands
    if v>0 then do
      if w="immZ" then w="imm"min(v,4)*8||"s"~left(v=8)
      else w=w~changestr("V",v*8)
    end
    words~append(w)
    if o_\=="" then o_=o_", "
    o_=o_||w
  end
  if v=2 then t=" 66"t
  if v=8 then if \d64 then t=" REX.W"t
  text=(o_~left(24) t~strip)~strip
::attribute form set

::class X86_64 public subclass AsmCpu inherit SseInstructions
::constant module_version "0.1-dev83"
::constant module_lastChanged "2026-12-31"
::method init
  expose byOpcode byMnemonic names inLoop deadLoops loopPlans loopVersion
  use arg instructionSet
  inLoop=.false; deadLoops=.directory~new; loopPlans=.directory~new; loopVersion=""
  self~init:super("x86-64",instructionSet,64)
  names=x86Registers(); byOpcode=.directory~new; byMnemonic=.directory~new
  do p over instructionSet~instructions
    if p~mnemonic~right(2)=="cc" then do
      stem=p~mnemonic~left(p~mnemonic~length-2)
      do c over "O NO B AE E NE BE A S NS P NP L GE LE G"~makearray(" ")
        q=.PublishedInstruction~new(stem||c,p~summary "("c")",p~effects)
        do f over p~forms
          q~forms~append(f)
        end
        instructionSet~publish(q)
        self~enter(q,"OP_"stem"CC",c)
      end
      do a over "C=B NAE=B NB=AE NC=AE Z=E NZ=NE NA=BE NBE=A PE=P PO=NP NGE=L NL=GE NG=LE NLE=G"~makearray(" ")
        parse var a x "=" y
        instructionSet~addAlias(stem||x,stem||y)
      end
    end
    else self~enter(p,"OP_"p~mnemonic,"")
  end
  /* a form without a stated operand size means 32 bits when a sister with the same opcode states one */
  do list over byOpcode~allItems
    stated=.directory~new
    do f over list; if f~osz\=0 then stated[c2x(f~need)f~vector]=1; end
    do f over list; if f~osz=0 then if stated~hasIndex(c2x(f~need)f~vector) then f~osz=4; end
  end
  self~clearRegisters
::method enter private
  expose byOpcode byMnemonic
  use arg p,op,cond
  list=.array~new
  do f over p~forms
    sizes=.array~of(0)
    if f~operandText~pos("V")>0 then sizes=.array~of(2,4,8)
    do v over sizes
      x=.X86Form~new(f,p~mnemonic,op,cond,v)
      list~append(x)
      if f~asmOnly then iterate
      codes=.array~of(x~opcode)
      if x~plusReg then do
        codes=.array~new; n=x~opcode~length
        do i=0 to 7
          codes~append(x~opcode~left(n-1)||d2c(c2d(x~opcode~right(1))+i))
        end
      end
      do c over codes
        if byOpcode[c]==.nil then byOpcode[c]=.array~new
        byOpcode[c]~append(x)
      end
    end
  end
  byMnemonic[p~mnemonic]=list
::method formsFor
  expose byMnemonic
  use arg m
  return byMnemonic[m]
::method mnemonics
  expose byMnemonic
  return byMnemonic~allIndexes~sort
::method registerNames
  expose names
  return names
::method vectorNames                        /* kept apart: registerNames are the general registers */
  return "XMM0 XMM1 XMM2 XMM3 XMM4 XMM5 XMM6 XMM7 XMM8 XMM9 XMM10 XMM11 XMM12 XMM13 XMM14 XMM15"~makearray(" ")
::method registerSize
  use arg r=""
  if r~left(3)=="XMM" then return 16
  if r=="MXCSR" then return 4
  return 8
::method clearRegisters
  self~clearRegisters:super
  self~sseStart
::method stackPointer
  return "RSP"
::method preserved
  return "RBX RBP R12 R13 R14 R15"~makearray(" ")
::method resultValue
  v=self~register("RAX")
  if v[2]~left(4)\=="1111" then return .nil
  return signed(v[1]//4294967296,4)          /* int main: EAX */
::method parseRegister
  expose regTable
  use arg t
  if symbol("regTable")="LIT" then do
    regTable=.directory~new
    do r over self~registerNames
      do n over .array~of(8,4,2,1)
        regTable[x86RegisterText(r,n)]=.array~of(r,n,.false)
      end
    end
    do r over self~vectorNames; regTable[r]=.array~of(r,16,.false); end
    regTable["MXCSR"]=.array~of("MXCSR",4,.false)
    do r over "RAX RCX RDX RBX"~makearray(" ")
      regTable[x86RegisterText(r,1,.true)]=.array~of(r,1,.true)
    end
  end
  return regTable[t~upper~strip]
::method reset
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  if returnAddress\=="" then do
    stackTop=stackTop-8                     /* as after CALL: RSP+8 is a multiple of 16 */
    self~memory~poke(stackTop,d2c(returnAddress,8)~reverse)
  end
  self~setRegister("RSP",stackTop)
  self~set("PC",entry); self~set("DF",0)
  if returnAddress\=="" then self~pushFrame(returnAddress,stackTop)

/* ---------- decode ---------- */
::method decode
  expose byOpcode b at
  use arg address
  b=self~memory~fetchCode(address,15); at=1
  small=.false; rep=""; rex=0; hasRex=.false
  do forever
    c=b~subchar(at)
    if c=="66"x then small=.true
    else if c=="F3"x | c=="F2"x then rep=c
    else if pos(c,"2E363E26"x)>0 & c\=="" then nop     /* CS SS DS ES: ignored in 64-bit mode, compilers pad with them */
    else if pos(c,"F0646567"x)>0 & c\=="" then call fault "NOT_MODELLED","the prefix" c2x(c) "is not modelled"
    else leave
    at=at+1
  end
  if c\=="" then if c>>="40"x then if c<<="4F"x then do
    rex=c2d(c)-64; hasRex=.true; at=at+1
  end
  w=rex%8; rr=rex%4//2; rx=rex%2//2; rb=rex//2
  n=1
  if b~subchar(at)=="0F"x then n=2
  code=b~substr(at,n); at=at+n
  osz=4
  if small then osz=2
  if w then osz=8
  if at-1>b~length then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  modrm=b~subchar(at); reg=-1; must=rep
  if must=="" then if small then must="66"x
  if modrm\=="" then reg=c2d(modrm)%8//8
  hit=.nil
  if byOpcode~hasIndex(code) then do f over byOpcode[code]
    if f~vector then do
      if f~need\==must | (f~osz=8 & \w) | (f~osz=4 & w) then iterate
      if f~digit~datatype("W") then if f~digit\=reg then iterate
      if \self~placeFits(f,modrm) then iterate
      hit=f
      leave
    end
    if code=="90"x then if (f~mnemonic="NOP" | f~mnemonic="PAUSE")\=(rb=0) then iterate      /* 90 is NOP, not XCHG EAX,EAX */
    if f~need\=="" then if f~need\==rep then iterate
    if f~need=="" then if rep\=="" then if f~strSize=0 then iterate
    if f~osz\=0 then if f~osz\=osz then if f~mnemonic\="NOP" | code\=="90"x then iterate
    if f~d64 then if small then iterate
    if f~digit~datatype("W") then if f~digit\=reg then iterate
    if f~words~items>0 then if wordpos(f~words[1],"m m8 m32 m64")>0 | f~words[f~words~items]="m" then if modrm>>="C0"x then iterate
    hit=f
    leave
  end
  if code=="0F1E"x then if rep=="F3"x then if modrm=="FA"x then do
    hit=byOpcode["0F1EFA"x][1]; at=at+1
  end
  if code=="0FAE"x then if modrm>>="E8"x then if byOpcode~hasIndex(code||modrm) then do
    hit=byOpcode[code||modrm][1]; at=at+1      /* the fences */
  end
  if hit==.nil then call fault "ILLEGAL_INSTRUCTION","the bytes" c2x(b~left(min(8,b~length))) "do not start an instruction this chip file publishes"
  i=.AsmInstruction~new(address)
  i~form=hit; i~mnemonic=hit~mnemonic; i~op=hit~op; i~cond=hit~cond
  if hit~d64 then osz=8
  if code=="90"x then if hit~mnemonic="NOP" then osz=4
  i~size=osz
  if hit~strSize>0 then do; i~size=hit~strSize; i~rep=rep; end
  rm=.nil
  if hit~digit\=="" then rm=self~modRm(rx,rb,address)
  ops=i~operands
  do t over hit~words
    select
      when t~left(3)="r/m" then do
        o=rm; o~size=t~substr(4)%8
        if o~kind="REG" then self~fixRegister(o,hasRex)
      end
      when t="m" then do; o=rm; o~size=0; end
      when t="xmm1" & \hit~digit~datatype("W") then do
        o=.AsmOperand~new("REG",16); o~reg="XMM"||(reg+8*rr); o~text=o~reg
      end
      when t~left(3)="xmm" then do
        o=rm
        if o~kind="REG" then do; o~size=16; o~reg="XMM"o~reg; o~text=o~reg; end
        else o~size=t~substr(t~pos("/m")+2)%8
      end
      when t="r32/m16" then do
        o=rm; o~size=4-2*(o~kind="MEM")
        self~fixRegister(o,hasRex)
      end
      when t~left(1)="m" then do; o=rm; o~size=t~substr(2)%8; end
      when wordpos(t,"r8 r16 r32 r64")>0 then do
        if hit~plusReg then r=c2d(code~right(1))//8+8*rb
        else r=reg+8*rr
        o=self~registerOperand(r,t~substr(2)%8,hasRex)
      end
      when t~left(3)="acc" then o=self~registerOperand(0,t~substr(4)%8,.true)
      when t="CL" then o=self~registerOperand(1,1,.true)
      when t="1" then do; o=.AsmOperand~new("IMM",1); o~value=1; o~text="1"; end
      when t~left(3)="imm" then do
        raw=self~take(hit~imm)
        o=.AsmOperand~new("IMM",hit~imm)
        v=c2d(raw~reverse)
        if t~right(1)="s" then do
          s=signed(v,hit~imm); o~text=s; o~value=wrap(s,osz)
        end
        else do
          o~value=v; o~text=v
          if v>=pow256(hit~imm)%2 then if hit~imm>1 then o~text="0x"d2x(v)
        end
      end
      when t~left(3)="rel" then do
        v=signed(c2d(self~take(hit~rel)~reverse),hit~rel)
        o=.AsmOperand~new("REL",8); o~value=v
      end
      otherwise call fault "BAD_INSTRUCTION_SET",hit~mnemonic": unknown operand" t
    end
    ops~append(o)
  end
  i~length=at-1; i~bytes=b~left(at-1)
  text=""
  do o over ops
    if o~kind="REL" then do
      o~value=wrap(address+i~length+o~value,8); o~text=self~name(o~value)
    end
    if o~kind="MEM" then do
      if o~base="RIP" then o~disp=wrap(address+i~length+o~disp,8)
      o~text=self~memoryText(o)
    end
    if text\=="" then text=text", "
    text=text||o~text
  end
  m=i~mnemonic
  if i~rep\=="" then do
    if m~left(4)="CMPS" | m~left(4)="SCAS" then m="REP"word("NE E",(rep=="F3"x)+1) m
    else m="REP" m
  end
  i~text=(m~left(max(7,m~length)) text)~lower~strip
  return i
::method placeFits private                 /* does the form take a register, or memory, in the r/m place? */
  use arg f,modrm
  register=(modrm>>="C0"x)
  do w over f~words
    if w="xmm2" | (w="xmm1" & f~digit~datatype("W")) then return register
    if w~left(1)="m" then return \register
  end
  return .true
::method take private
  expose b at
  use arg n
  if at+n-1>b~length then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  v=b~substr(at,n); at=at+n
  return v
::method registerOperand private
  use arg r,n,hasRex
  o=.AsmOperand~new("REG",n); o~reg=r
  self~fixRegister(o,hasRex)
  return o
::method fixRegister private               /* number to name; without REX, bytes 4-7 are AH CH DH BH */
  expose names
  use arg o,hasRex
  r=o~reg
  if \r~datatype("W") then return
  if o~size=1 then if \hasRex then if r>=4 then if r<=7 then do
    o~high=.true; r=r-4
  end
  o~reg=names[r+1]; o~text=x86RegisterText(o~reg,o~size,o~high)
::method modRm private
  expose names
  use arg rx,rb
  m=c2d(self~take(1)); mod=m%64; r=m//8
  if mod=3 then do
    o=.AsmOperand~new("REG",0); o~reg=r+8*rb
    return o
  end
  o=.AsmOperand~new("MEM",0)
  if r=4 then do
    s=c2d(self~take(1)); x=s%8//8+8*rx; r=s//8
    o~scale=2**(s%64)
    if x\=4 then o~index=names[x+1]
    if r=5 & mod=0 then do
      o~disp=signed(c2d(self~take(4)~reverse),4)
      return o
    end
  end
  else if r=5 & mod=0 then do
    o~base="RIP"; o~disp=signed(c2d(self~take(4)~reverse),4)
    return o
  end
  o~base=names[r+8*rb+1]
  if mod=1 then o~disp=signed(c2d(self~take(1)),1)
  if mod=2 then o~disp=signed(c2d(self~take(4)~reverse),4)
  return o
::method name private
  use arg a
  if self~machine\==.nil then if self~machine~program\==.nil then do
    n=self~machine~program~nameOf(a)
    if n\=="" then return n
  end
  return "0x"d2x(a)
::method memoryText private
  use arg o
  t=""
  if o~base="RIP" then t=self~name(o~disp)
  else do
    t=o~base
    if o~index\=="" then do
      if t\=="" then t=t"+"
      t=t||o~index
      if o~scale>1 then t=t"*"o~scale
    end
    if t=="" then t=self~name(wrap(o~disp,8))
    else if o~disp<0 then t=t||o~disp
    else if o~disp>0 then do
      if o~base=="" then t=t"+"self~name(o~disp)
      else t=t"+"o~disp
    end
  end
  if o~size=0 then return "["t"]"
  return x86SizeName(o~size) "["t"]"

/* ---------- operands while executing ---------- */
::method addressOf                         /* for X86_Sse.cls */
  use arg o
  return self~where(o)
::method setOrigin
  expose from
  use arg from
::method op_sse
  expose now
  self~sse(now)
::method op_ldmxcsr
  use arg a
  v=self~loadUsed(self~where(a),4)
  if v>65535 then call fault "PROTECTED","LDMXCSR loads 0x"d2x(v)", and the bits above 15 are reserved"
  self~set("MXCSR",v)
::method op_stmxcsr
  use arg a
  self~memory~write(self~where(a),d2c(self~at("MXCSR"),4)~reverse)
::method op_movnti
  use arg a,b
  self~op_mov(a,b,b~size)
::method op_lfence
::method op_mfence
::method op_sfence
::method op_pause
::method op_prefetchnta                    /* a hint: any address will do */
::method op_prefetcht0
::method op_prefetcht1
::method op_prefetcht2
::method where private                     /* the address of a memory operand */
  use arg o
  if o~base="RIP" then return o~disp
  a=o~disp
  if o~base\=="" then do
    if self~at("K."o~base)\=="11111111" then self~uninitialised(o~base "as an address",self~loadFirst(o~base))
    a=a+self~at(o~base)
  end
  if o~index\=="" then do
    if self~at("K."o~index)\=="11111111" then self~uninitialised(o~index "as an index",self~loadFirst(o~index))
    a=a+self~at(o~index)*o~scale
  end
  return wrap(a,8)
::method loadFirst private
  use arg r
  if self~at("O."r)==.nil then return "Load it first, for example with LEA."
  return "Its value was computed from" self~at("O."r)", which never had one."
::method locate private
  use arg o
  if o~kind="MEM" then return self~where(o)
  return ""
::method load private
  expose kx
  use arg a,n
  v=c2d(self~memory~read(a,n)~reverse); kx=self~memory~known
  return v
/* Bits without a value.  K.reg says it for whole bytes ("0" also when only a part is missing), U.reg
 * bit for bit, O.reg where the missing value began.  They travel with every result, as in Valgrind's
 * memcheck, and are refused where they decide something: a condition, an address, a divisor, output. */
::method unknownOf                         /* the bits of a register that have no value, as a number */
  use arg reg
  k=self~at("K."reg)
  if k~pos("0")=0 then return 0
  u=self~at("U."reg)
  if u\==.nil then return u
  return self~bitsOf(k)
::method bitsOf private                    /* "1100": 0xFFFF0000 */
  use arg k
  return c2d(k~reverse~translate("00FF"x,"10"))
::method bytesOf private
  use arg u,n
  if u=0 then return copies("1",n)
  k=""
  do c over d2c(u,n)~reverse~makearray(""); k=k||(c=="00"x); end
  return k
::method copyOf private                    /* a value that is only moved: unknown bits stay unknown */
  expose kx ux from
  use arg o,loc,n
  ux=0
  select
    when loc\=="" then do
      v=self~load(loc,n)
      if kx~pos("0")>0 then do; ux=self~bitsOf(kx); from=self~machine~where(loc); end
      return v
    end
    when o~kind="REG" then do
      v=self~at(o~reg); kx=self~at("K."o~reg)
      if kx~pos("0")>0 then do
        ux=self~unknownOf(o~reg); from=self~at("O."o~reg)
        if from==.nil then from=x86RegisterText(o~reg,8)
        if o~high then ux=ux%256//256
        else ux=ux//pow256(n)
      end
      if n=8 then return v
      if o~high then do
        kx=kx~substr(2,1)
        return v%256//256
      end
      kx=kx~left(n)
      return v//pow256(n)
    end
    otherwise
      kx=copies("1",n)
      return o~value
  end
::method use private                       /* a value something is computed from */
  expose kx
  use arg o,loc,n
  v=self~copyOf(o,loc,n)
  if kx~pos("0")>0 then do
    if loc\=="" then self~uninitialised("the" n "byte(s) at" self~machine~where(loc))
    if self~at("O."o~reg)\==.nil then self~uninitialised(o~text,"Its value was computed from" self~at("O."o~reg)", which never had one.")
    if kx~pos("1")>0 then self~uninitialised(o~text,"Only its low byte(s) were set. MOVZX or a 32-bit write sets the whole register.")
    self~uninitialised(o~text)
  end
  return v
::method implicit private                  /* a register an instruction uses without naming it */
  use arg r,n
  if self~at("K."r)~left(n)~pos("0")>0 then self~uninitialised(x86RegisterText(r,n) "(used by the instruction without being named)")
  return self~at(r)//pow256(n)
::method store private
  use arg o,loc,n,v,k="",u=""
  if u\=="" then k=self~bytesOf(u,n)
  if k=="" then k=copies("1",n)
  if loc\=="" then self~memory~write(loc,d2c(v,n)~reverse,k)
  else self~toRegister(o~reg,n,v,k,o~high,u)
::method toRegister private
  expose from
  use arg r,n,v,k="11111111",high=.false,u=""
  if u\=="" | self~at("U."r)\==.nil then do     /* bit for bit, merged with what the register keeps */
    if u=="" then u=self~bitsOf(k~left(n))
    if n<4 then do
      w=self~unknownOf(r)
      if high then u=w-(w%256//256)*256+u*256
      else u=w-w//pow256(n)+u
    end
    if u=0 then u=.nil
    self~set("U."r,u)
  end
  if k~left(n)~pos("0")>0 then do
    if u\=="" & symbol("from")="VAR" then if self~at("O."r)\==from then self~set("O."r,from)
  end
  else if n>=4 then if self~at("O."r)\==.nil then self~set("O."r,.nil)
  select
    when n=8 then nop
    when n=4 then k=k~left(4)"1111"         /* a 32-bit write clears the upper half */
    otherwise
      old=self~at(r); ko=self~at("K."r)
      if high then do
        v=old-(old%256//256)*256+v*256; k=ko~left(1)k~left(1)ko~substr(3)
      end
      else do
        m=pow256(n); v=old-old//m+v; k=k~left(n)||ko~substr(n+1)
      end
  end
  self~set(r,v); self~set("K."r,k)
::method pushValue private
  use arg v,k="11111111"
  a=wrap(self~at("RSP")-8,8)
  self~memory~write(a,d2c(v,8)~reverse,k)
  self~set("RSP",a)
::method same private
  use arg a,b
  if b==.nil then return .false
  if a~kind="REG" then if b~kind="REG" then if a~reg=b~reg then return a~high=b~high
  return .false
::method flag                              /* a flag computed from a value that was never set says so */
  use arg name
  if self~at(name)="?" then if self~at("TAINT")\==.nil then self~uninitialised(self~at("TAINT")||", through the" name "flag","The program takes a decision that depends on it.")
  return self~flag:super(name)
::method taint private                     /* flags of a result of which the bits ur have no value */
  expose from
  use arg r,ur,n,arithmetic
  if arithmetic then self~undefined("CF OF AF")
  h=pow256(n)%2
  if ur%h=1 then self~set("SF","?")
  if ur//256>0 then self~set("PF","?")
  if r=band(r,ur,n) then self~set("ZF","?")     /* no known bit is 1 */
  else self~set("ZF",0)
  self~set("TAINT",from)
::method lowest private                    /* all bits from the lowest unknown one upward */
  use arg u,n
  if u=0 then return 0
  return pow256(n)-2**(x2b(d2x(u))~reverse~pos("1")-1)
::method resultFlags private               /* SF ZF PF */
  use arg r,n
  if self~at("TAINT")\==.nil then self~set("TAINT",.nil)
  self~set("SF",r%(pow256(n)%2)); self~set("ZF",r=0)
  self~set("PF",x2b(d2x(r//256,2))~countstr("1")//2=0)
::method undefined private
  use arg list
  if self~at("TAINT")\==.nil then self~set("TAINT",.nil)
  do f over list~makearray(" "); self~set(f,"?"); end
::method plus private
  use arg d,s,c,n,keepC=.false
  m=pow256(n); h=m%2; r=d+s+c
  if \keepC then self~set("CF",r>=m)
  self~set("AF",d//16+s//16+c>15)
  r=r//m
  self~set("OF",(d%h=s%h)*(r%h\=d%h))
  self~resultFlags(r,n)
  return r
::method minus private
  use arg d,s,c,n,keepC=.false
  m=pow256(n); h=m%2; r=d-s-c
  if \keepC then self~set("CF",r<0)
  if r<0 then r=r+m
  self~set("AF",d//16<s//16+c)
  self~set("OF",(d%h\=s%h)*(r%h\=d%h))
  self~resultFlags(r,n)
  return r
::method condition private
  use arg c
  select
    when c="O" then return self~flag("OF")
    when c="NO" then return 1-self~flag("OF")
    when c="B" then return self~flag("CF")
    when c="AE" then return 1-self~flag("CF")
    when c="E" then return self~flag("ZF")
    when c="NE" then return 1-self~flag("ZF")
    when c="BE" then return max(self~flag("CF"),self~flag("ZF"))
    when c="A" then return 1-max(self~flag("CF"),self~flag("ZF"))
    when c="S" then return self~flag("SF")
    when c="NS" then return 1-self~flag("SF")
    when c="P" then return self~flag("PF")
    when c="NP" then return 1-self~flag("PF")
    when c="L" then return self~flag("SF")\=self~flag("OF")
    when c="GE" then return self~flag("SF")=self~flag("OF")
    when c="LE" then return max(self~flag("SF")\=self~flag("OF"),self~flag("ZF"))
    otherwise return (self~flag("SF")=self~flag("OF"))*(1-self~flag("ZF"))
  end
::method execute
  expose now
  use arg now
  self~set("PC",now~address+now~length)
  self~sendWith(now~op,.array~of(now~operands[1],now~operands[2],now~size))
/* 8-bit forms carry their size in the operand, all others in the instruction */
::method width private
  use arg a,n
  if a~kind\="IMM" then if a~size=1 then return 1
  return n

/* ---------- the instructions ---------- */
::method arithmetic private
  expose ux
  use arg o,a,b,n
  n=self~width(a,n)
  if self~same(a,b) then do                   /* the answer does not depend on the register */
    r=""
    if o="SUB" | o="CMP" then r=self~minus(0,0,0,n)
    if o="SBB" then r=self~minus(0,0,self~flag("CF"),n)
    if o="XOR" then r=self~logicResult(0,n)
    if r\=="" then do
      if o\="CMP" then self~store(a,"",n,r)
      else if self~at("K."a~reg)~left(n)~pos("1")=0 then self~uninitialised(a~text)
      return
    end
  end
  x=self~locate(a); y=self~locate(b)
  s=self~copyOf(b,y,n)//pow256(n); us=ux; d=self~copyOf(a,x,n); ud=ux
  select
    when o="ADD" then r=self~plus(d,s,0,n)
    when o="ADC" then r=self~plus(d,s,self~flag("CF"),n)
    when o="SUB" | o="CMP" then r=self~minus(d,s,0,n)
    when o="SBB" then r=self~minus(d,s,self~flag("CF"),n)
    when o="AND" | o="TEST" then r=self~logicResult(band(d,s,n),n)
    when o="OR" then r=self~logicResult(bor(d,s,n),n)
    otherwise r=self~logicResult(bxor(d,s,n),n)
  end
  ur=0
  if us+ud>0 then do
    w=bor(us,ud,n); m=pow256(n)-1
    select
      when o="XOR" then ur=w
      when o="AND" | o="TEST" then ur=band(w,band(bor(d,ud,n),bor(s,us,n),n),n)     /* a known 0 settles it */
      when o="OR" then ur=band(w,band(m-band(d,m-ud,n),m-band(s,m-us,n),n),n)      /* a known 1 settles it */
      otherwise ur=self~lowest(w,n)
    end
    arith=wordpos(o,"ADD ADC SUB SBB CMP")>0
    if ur>0 | arith then self~taint(r,ur,n,arith)
  end
  if o\="CMP" then if o\="TEST" then self~store(a,x,n,r,,ur)
::method logicResult private
  use arg r,n
  self~set("OF",0); self~set("CF",0); self~set("AF","?")
  self~resultFlags(r,n)
  return r
::method op_add
  use arg a,b,n
  self~arithmetic("ADD",a,b,n)
::method op_adc
  use arg a,b,n
  self~arithmetic("ADC",a,b,n)
::method op_sub
  use arg a,b,n
  self~arithmetic("SUB",a,b,n)
::method op_sbb
  use arg a,b,n
  self~arithmetic("SBB",a,b,n)
::method op_cmp
  use arg a,b,n
  self~arithmetic("CMP",a,b,n)
::method op_and
  use arg a,b,n
  self~arithmetic("AND",a,b,n)
::method op_or
  use arg a,b,n
  self~arithmetic("OR",a,b,n)
::method op_xor
  use arg a,b,n
  self~arithmetic("XOR",a,b,n)
::method op_test
  use arg a,b,n
  self~arithmetic("TEST",a,b,n)
::method op_mov
  expose ux
  use arg a,b,n
  n=self~width(a,n)
  y=self~locate(b); v=self~copyOf(b,y,n)//pow256(n); u=ux
  self~store(a,self~locate(a),n,v,,u)
::method op_movzx
  expose ux
  use arg a,b,n
  v=self~copyOf(b,self~locate(b),b~size)
  self~store(a,"",n,v,,ux)
::method op_movsx
  expose ux
  use arg a,b,n
  v=self~copyOf(b,self~locate(b),b~size)
  self~store(a,"",n,wrap(signed(v,b~size),n),,wrap(signed(ux,b~size),n))      /* an unknown sign spreads too */
::method op_movsxd
  forward message("OP_MOVSX")
::method op_lea
  expose from
  use arg a,b,n
  if b~base="RIP" then do; self~store(a,"",n,b~disp//pow256(n)); return; end
  v=b~disp; u=0                               /* arithmetic, not an access: unknown bits travel */
  if b~base\=="" then do; v=v+self~at(b~base); u=self~began(b~base); end
  if b~index\=="" then do; v=v+self~at(b~index)*b~scale; u=bor(u,wrap(self~began(b~index)*b~scale,8),8); end
  self~store(a,"",n,wrap(v,8)//pow256(n),,self~lowest(u,8)//pow256(n))
::method began private                     /* unknown bits of a register, and where they come from */
  expose from
  use arg r
  u=self~unknownOf(r)
  if u>0 then do
    from=self~at("O."r)
    if from==.nil then from=r
  end
  return u
::method op_push
  expose kx
  use arg a
  v=self~copyOf(a,self~locate(a),8)
  self~pushValue(v,kx)
::method op_pop
  expose kx
  use arg a
  sp=self~at("RSP"); v=self~load(sp,8); k=kx
  self~set("RSP",wrap(sp+8,8))
  self~store(a,self~locate(a),8,v,k)          /* POP [RSP+n] uses the new RSP */
::method op_leave
  expose kx
  v=self~register("RBP")
  if v[2]\=="11111111" then self~uninitialised("RBP as the frame address")
  w=self~load(v[1],8)
  self~set("RSP",wrap(v[1]+8,8)); self~toRegister("RBP",8,w,kx)
::method op_xchg
  expose kx
  use arg a,b,n
  n=self~width(a,n); x=self~locate(a)
  v=self~copyOf(a,x,n); kv=kx; w=self~copyOf(b,"",n); kw=kx
  self~store(a,x,n,w,kw); self~store(b,"",n,v,kv)
::method op_xadd
  use arg a,b,n
  n=self~width(a,n); x=self~locate(a)
  d=self~use(a,x,n); s=self~use(b,"",n); r=self~plus(d,s,0,n)
  self~store(b,"",n,d); self~store(a,x,n,r)
::method op_cmpxchg
  use arg a,b,n
  n=self~width(a,n); x=self~locate(a)
  d=self~use(a,x,n); acc=self~implicit("RAX",n)
  self~minus(acc,d,0,n)
  if acc=d then self~store(a,x,n,self~use(b,"",n))
  else self~toRegister("RAX",n,d)
::method op_inc
  expose ux
  use arg a,,n
  n=self~width(a,n); x=self~locate(a)
  d=self~copyOf(a,x,n); u=self~lowest(ux,n); r=self~plus(d,1,0,n,.true)
  if u>0 then self~step1(r,u,n)
  self~store(a,x,n,r,,u)
::method step1 private                     /* INC and DEC leave the carry alone */
  use arg r,u,n
  c=self~at("CF"); self~taint(r,u,n,.true); self~set("CF",c)
::method op_dec
  expose ux
  use arg a,,n
  n=self~width(a,n); x=self~locate(a)
  d=self~copyOf(a,x,n); u=self~lowest(ux,n); r=self~minus(d,1,0,n,.true)
  if u>0 then self~step1(r,u,n)
  self~store(a,x,n,r,,u)
::method op_neg
  expose ux
  use arg a,,n
  n=self~width(a,n); x=self~locate(a)
  d=self~copyOf(a,x,n); u=self~lowest(ux,n); r=self~minus(0,d,0,n)
  if u>0 then self~taint(r,u,n,.true)
  self~store(a,x,n,r,,u)
::method op_not
  expose ux
  use arg a,,n
  n=self~width(a,n); x=self~locate(a)
  d=self~copyOf(a,x,n)
  self~store(a,x,n,pow256(n)-1-d,,ux)
::method multiplyFlags private
  use arg big
  self~set("CF",big); self~set("OF",big)
  self~undefined("SF ZF AF PF")
::method op_mul
  use arg a,,n
  n=self~width(a,n)
  p=self~use(a,self~locate(a),n)*self~implicit("RAX",n)
  self~wide(p,n); self~multiplyFlags(p>=pow256(n))
::method wide private                      /* a double-width result to AX, or DX:AX and up */
  use arg p,n
  if n=1 then self~toRegister("RAX",2,p)
  else do
    self~toRegister("RAX",n,p//pow256(n)); self~toRegister("RDX",n,p%pow256(n))
  end
::method op_imul
  expose now ux from
  use arg a,b,n
  if b==.nil then do
    n=self~width(a,n)
    p=signed(self~use(a,self~locate(a),n),n)*signed(self~implicit("RAX",n),n)
    self~wide(wrap(p,2*n),n)
    self~multiplyFlags(signed(wrap(p,n),n)\=p)
    return
  end
  s=signed(self~copyOf(b,self~locate(b),n),n); u=ux
  if now~operands~items=3 then p=s*signed(now~operands[3]~value,n)
  else do; p=s*signed(self~copyOf(a,"",n),n); u=bor(u,ux,n); end
  self~store(a,"",n,wrap(p,n),,self~lowest(u,n)); self~multiplyFlags(signed(wrap(p,n),n)\=p)
  if u>0 then do; self~undefined("CF OF"); self~set("TAINT",from); end
::method dividend private
  use arg n
  if n=1 then return self~implicit("RAX",2)
  low=self~implicit("RAX",n)
  if self~at("K.RDX")~left(n)~pos("0")>0 then self~uninitialised(x86RegisterText("RDX",n)", the upper half of the dividend","Set it first: XOR EDX,EDX before DIV, CDQ or CQO before IDIV.")
  return self~at("RDX")//pow256(n)*pow256(n)+low
::method op_div
  use arg a,,n
  n=self~width(a,n); s=self~use(a,self~locate(a),n); d=self~dividend(n)
  self~divide(d,s,n,0,pow256(n)-1)
::method op_idiv
  use arg a,,n
  n=self~width(a,n); s=signed(self~use(a,self~locate(a),n),n); d=signed(self~dividend(n),2*n)
  self~divide(d,s,n,-(pow256(n)%2),pow256(n)%2-1)
::method divide private
  expose now
  use arg d,s,n,low,high
  if s=0 then call fault "DIVIDE_BY_ZERO",now~mnemonic "divides by zero"
  q=d%s; r=d//s
  if q<low | q>high then do
    if n=1 then h=""
    else h="The upper half" x86RegisterText("RDX",n) "is" signed(self~at("RDX")//pow256(n),n)". Before DIV it is usually zeroed, before IDIV it is filled by CDQ or CQO."
    call fault "DIVIDE_OVERFLOW","the quotient" q "does not fit in" n*8 "bits; the processor raises the same exception as for division by zero",h
  end
  if n=1 then self~toRegister("RAX",2,wrap(r,1)*256+wrap(q,1))
  else do; self~toRegister("RAX",n,wrap(q,n)); self~toRegister("RDX",n,wrap(r,n)); end
  self~undefined("OF SF ZF AF PF CF")
::method op_cbw
  self~toRegister("RAX",2,wrap(signed(self~implicit("RAX",1),1),2))
::method op_cwde
  self~toRegister("RAX",4,wrap(signed(self~implicit("RAX",2),2),4))
::method op_cdqe
  self~toRegister("RAX",8,wrap(signed(self~implicit("RAX",4),4),8))
::method op_cwd
  self~toRegister("RDX",2,65535*(self~implicit("RAX",2)%32768))
::method op_cdq
  self~toRegister("RDX",4,(pow256(4)-1)*(self~implicit("RAX",4)%(pow256(4)%2)))
::method op_cqo
  self~toRegister("RDX",8,(pow256(8)-1)*(self~implicit("RAX",8)%(pow256(8)%2)))
::method count private                     /* shift counts are taken modulo 32, or 64 for quadwords */
  use arg b,n
  if n=8 then return self~use(b,"",1)//64
  return self~use(b,"",1)//32
::method shift private
  expose ux from
  use arg a,b,n,what
  n=self~width(a,n); x=self~locate(a); c=self~count(b,n); v=self~copyOf(a,x,n); u=ux
  if c=0 then do                              /* no flag changes; a 32-bit register is still written */
    if a~kind="REG" then self~store(a,x,n,v,,u)
    return
  end
  if u>0 then if what~left(2)="RC" then self~use(a,x,n)       /* through the carry: refused, not followed */
  bits=8*n; m=pow256(n); h=m%2
  select
    when what="SHL" then do
      if c>bits then cf="?"
      else cf=v%2**(bits-c)//2
      r=v*2**c//m; self~set("CF",cf)
      if c=1 then self~set("OF",(r%h)\=cf)
    end
    when what="SHR" then do
      if c>bits then cf="?"
      else cf=v%2**(c-1)//2
      r=v%2**c; self~set("CF",cf)
      if c=1 then self~set("OF",v%h)
    end
    when what="SAR" then do
      s=signed(v,n); k=min(c,bits)
      r=wrap(self~floorDivide(s,2**k),n)
      self~set("CF",wrap(self~floorDivide(s,2**(k-1)),n)//2)
      if c=1 then self~set("OF",0)
    end
    when what="ROL" then do
      k=c//bits; r=v*2**k//m+v%2**(bits-k); self~set("CF",r//2)
      if c=1 then self~set("OF",(r%h)\=(r//2))
    end
    when what="ROR" then do
      k=c//bits; r=v%2**k+v*2**(bits-k)//m; self~set("CF",r%h)
      if c=1 then self~set("OF",(r%h)\=(r%(h%2)//2))
    end
    otherwise
      k=c//(bits+1); w=self~flag("CF")*m+v; big=2*m
      if what="RCL" then w=w*2**k//big+w%2**(bits+1-k)
      else do
        if c=1 then self~set("OF",(v%h)\=self~at("CF"))
        w=w%2**k+w*2**(bits+1-k)//big
      end
      r=w//m; self~set("CF",w%m)
      if what="RCL" then if c=1 then self~set("OF",(r%h)\=(w%m))
  end
  if c\=1 then self~set("OF","?")
  if what~left(1)="S" then do
    self~resultFlags(r,n); self~set("AF","?")
  end
  ur=0
  if u>0 then do
    select
      when what="SHL" then do; ur=u*2**c//m; cu=(c>bits); if \cu then cu=u%2**(bits-c)//2; end
      when what="SHR" then do; ur=u%2**c; cu=(c>bits); if \cu then cu=u%2**(c-1)//2; end
      when what="SAR" then do; ur=wrap(self~floorDivide(signed(u,n),2**k),n); cu=wrap(self~floorDivide(signed(u,n),2**(k-1)),n)//2; end
      when what="ROL" then do; ur=u*2**k//m+u%2**(bits-k); cu=ur//2; end
      otherwise ur=u%2**k+u*2**(bits-k)//m; cu=ur%h
    end
    cf=self~at("CF")
    if what~left(1)="S" & ur>0 then self~taint(r,ur,n,.false)
    self~set("OF","?"); self~set("TAINT",from)
    if cu then self~set("CF","?")
    else self~set("CF",cf)
  end
  self~store(a,x,n,r,,ur)
::method floorDivide private
  use arg a,b
  if a>=0 then return a%b
  return -((-a+b-1)%b)
::method op_shl
  use arg a,b,n
  self~shift(a,b,n,"SHL")
::method op_shr
  use arg a,b,n
  self~shift(a,b,n,"SHR")
::method op_sar
  use arg a,b,n
  self~shift(a,b,n,"SAR")
::method op_rol
  use arg a,b,n
  self~shift(a,b,n,"ROL")
::method op_ror
  use arg a,b,n
  self~shift(a,b,n,"ROR")
::method op_rcl
  use arg a,b,n
  self~shift(a,b,n,"RCL")
::method op_rcr
  use arg a,b,n
  self~shift(a,b,n,"RCR")
::method double private
  expose now
  use arg a,b,n,left
  x=self~locate(a); c=self~count(now~operands[3],n); v=self~use(a,x,n); w=self~use(b,"",n)
  if c=0 then do
    if a~kind="REG" then self~store(a,x,n,v)
    return
  end
  bits=8*n; m=pow256(n); h=m%2
  if c>bits then call fault "UNDEFINED_RESULT",now~mnemonic "by" c "with" bits"-bit operands: the manual leaves the result undefined"
  if left then do
    r=v*2**c//m+w%2**(bits-c); self~set("CF",v%2**(bits-c)//2)
  end
  else do
    r=v%2**c+w*2**(bits-c)//m; self~set("CF",v%2**(c-1)//2)
  end
  self~resultFlags(r,n); self~set("AF","?")
  if c=1 then self~set("OF",(r%h)\=(v%h))
  else self~set("OF","?")
  self~store(a,x,n,r)
::method op_shld
  use arg a,b,n
  self~double(a,b,n,.true)
::method op_shrd
  use arg a,b,n
  self~double(a,b,n,.false)
::method bitTest private
  use arg a,b,n,what
  i=self~use(b,"",min(n,b~size)); x=self~locate(a)
  if b~kind="REG" then if x\=="" then do      /* with a register, memory is one long row of bits */
    i=signed(i,n); x=wrap(x+self~floorDivide(i,8*n)*n,8)
    i=wrap(i,8)
  end
  i=i//(8*n); v=self~use(a,x,n); p=2**i; on=v%p//2
  self~undefined("OF SF AF PF"); self~set("CF",on)
  select
    when what="BT" then return
    when what="BTS" then r=v+p*(1-on)
    when what="BTR" then r=v-p*on
    otherwise r=v+p-2*p*on
  end
  self~store(a,x,n,r)
::method op_bt
  use arg a,b,n
  self~bitTest(a,b,n,"BT")
::method op_bts
  use arg a,b,n
  self~bitTest(a,b,n,"BTS")
::method op_btr
  use arg a,b,n
  self~bitTest(a,b,n,"BTR")
::method op_btc
  use arg a,b,n
  self~bitTest(a,b,n,"BTC")
::method scan private
  expose now
  use arg a,b,n,what
  v=self~use(b,self~locate(b),n)
  z=x2b(d2x(v,2*n))                           /* highest bit first */
  if v=0 then do
    if what~left(1)="B" then do
      self~undefined("OF SF AF PF CF"); self~set("ZF",1)
      self~store(a,"",n,0,copies("0",n))
      if n=4 then do; self~set("K."a~reg,"00000000"); self~set("U."a~reg,.nil); end
      return
    end
    r=8*n
  end
  else select
    when what="BSF" | what="TZCNT" then r=z~reverse~pos("1")-1
    when what="BSR" then r=8*n-z~pos("1")
    otherwise r=z~pos("1")-1
  end
  self~undefined("OF SF AF PF CF")
  if what~left(1)="B" then self~set("ZF",0)
  else do; self~set("CF",v=0); self~set("ZF",r=0); end
  self~store(a,"",n,r)
::method op_bsf
  use arg a,b,n
  self~scan(a,b,n,"BSF")
::method op_bsr
  use arg a,b,n
  self~scan(a,b,n,"BSR")
::method op_tzcnt
  use arg a,b,n
  self~scan(a,b,n,"TZCNT")
::method op_lzcnt
  use arg a,b,n
  self~scan(a,b,n,"LZCNT")
::method op_popcnt
  use arg a,b,n
  v=self~use(b,self~locate(b),n)
  do f over self~flagNames; self~set(f,0); end
  self~set("ZF",v=0)
  self~store(a,"",n,x2b(d2x(v))~countstr("1"))
::method op_bswap
  use arg a,,n
  self~store(a,"",n,c2d(d2c(self~use(a,"",n),n)~reverse))
::method op_setcc
  expose now
  use arg a
  self~store(a,self~locate(a),1,self~condition(now~cond))
::method op_cmovcc
  expose now ux
  use arg a,b,n
  v=self~copyOf(b,self~locate(b),n)
  if \self~condition(now~cond) then v=self~copyOf(a,"",n)
  self~store(a,"",n,v,,ux)
::method op_jmp
  use arg a
  if a~kind="REL" then self~set("PC",a~value)
  else self~set("PC",self~use(a,self~locate(a),8))
::method op_jcc
  expose now
  use arg a
  if self~condition(now~cond) then do
    self~set("PC",a~value)
    if a~value<now~address then if self~machine~virtcomm then self~loopSnap(a~value,now~address)   /* the end of a turn of a loop */
  end
::method op_call
  use arg a
  if a~kind="REL" then t=a~value
  else t=self~use(a,self~locate(a),8)
  back=self~pc
  self~pushValue(back); self~pushFrame(back,self~at("RSP"))
  self~set("PC",t)
::method op_ret
  expose now kx
  use arg a
  sp=self~at("RSP"); t=self~load(sp,8)
  if kx~pos("0")>0 then self~uninitialised("the return address at" self~machine~where(sp),"The stack pointer is probably not where it was at entry.")
  self~popFrame(t,sp,"RET")
  sp=sp+8
  if a\==.nil then sp=sp+a~value
  self~set("RSP",wrap(sp,8)); self~set("PC",t)
::method loopWhile private
  use arg target,also
  c=wrap(self~implicit("RCX",8)-1,8)
  self~set("RCX",c)
  if c\=0 then if also then self~set("PC",target)
::method op_loop
  expose now
  use arg a
  at=now~address
  self~loopWhile(a~value,1)
  if a~value<at then if self~pc=a~value then if self~machine~virtcomm then self~loopSnap(a~value,at)
::method op_loope
  use arg a
  self~loopWhile(a~value,self~flag("ZF"))
::method op_loopne
  use arg a
  self~loopWhile(a~value,1-self~flag("ZF"))
::method op_jrcxz
  use arg a
  if self~implicit("RCX",8)=0 then self~set("PC",a~value)
::method op_clc
  self~set("CF",0)
::method op_stc
  self~set("CF",1)
::method op_cmc
  self~set("CF",1-self~flag("CF"))
::method op_cld
  self~set("DF",0)
::method op_std
  self~set("DF",1)
::method op_lahf                            /* AH <- SF ZF 0 AF 0 PF 1 CF; unknown if one of the five is (dev83) */
  v=2; k="11111111"
  do p over .array~of(.array~of("SF",128),.array~of("ZF",64),.array~of("AF",16),.array~of("PF",4),.array~of("CF",1))
    f=self~at(p[1]); if f=="?" then k="00000000"; else v=v+p[2]*f
  end
  self~toRegister("RAX",1,v,k,.true)
::method op_sahf                            /* SF ZF AF PF CF <- AH; OF stays; an unknown AH leaves the five unknown */
  v=self~at("RAX")%256//256; known=(self~at("K.RAX")~substr(2,1)=="1")
  if self~at("TAINT")\==.nil then self~set("TAINT",.nil)
  do p over .array~of(.array~of("SF",128),.array~of("ZF",64),.array~of("AF",16),.array~of("PF",4),.array~of("CF",1))
    if known then self~set(p[1],v%p[2]//2); else self~set(p[1],"?")
  end
::method op_pushfq                          /* RFLAGS as a user program sees it: IF and bit 1 set, the six flags and DF */
  v=514; low="1"; high="1"                   /* 514 = IF (512) + the bit that is always 1 (2) */
  do p over .array~of(.array~of("CF",1),.array~of("PF",4),.array~of("AF",16),.array~of("ZF",64),.array~of("SF",128),.array~of("OF",2048))
    f=self~at(p[1])
    if f=="?" then do; if p[2]<256 then low="0"; else high="0"; end; else v=v+p[2]*f
  end
  if self~at("DF")=1 then v=v+1024
  self~pushValue(v,low||high||"111111")
  if high=="0" then self~set("PUSHF.AT",self~at("RSP") v); else self~set("PUSHF.AT",.nil)
::method op_popfq
  expose kx
  sp=self~at("RSP"); v=self~load(sp,8); k=kx
  /* The byte with DF and OF can be unknown only as PUSHFQ left it (OF unknown, DF known); from anything else it could be junk */
  if k~substr(2,1)=="0" then if self~at("PUSHF.AT")\==sp v then self~uninitialised("RFLAGS popped from the stack")
  if k~substr(3,1)=="0" then self~uninitialised("RFLAGS popped from the stack")
  /* TF, NT, AC and ID change what the processor does or says, and are not modelled; IF and IOPL a user program cannot change */
  do p over .array~of(.array~of("TF",256),.array~of("NT",16384),.array~of("AC",262144),.array~of("ID",2097152))
    if v%p[2]//2=1 then call fault "NOT_MODELLED","POPFQ sets the flag" p[1]
  end
  self~set("RSP",wrap(sp+8,8))
  if self~at("TAINT")\==.nil then self~set("TAINT",.nil)
  do p over .array~of(.array~of("CF",1),.array~of("PF",4),.array~of("AF",16),.array~of("ZF",64),.array~of("SF",128),.array~of("OF",2048))
    if k~substr(1+(p[2]>=256),1)=="1" then self~set(p[1],v%p[2]//2); else self~set(p[1],"?")
  end
  self~set("DF",v%1024//2)
::method op_nop
  return
::method op_endbr64
  return
::method op_syscall
  expose now
  self~environment~trap
  self~toRegister("RCX",8,self~pc); self~toRegister("R11",8,0,"00000000")
::method op_int3
  call fault "BREAKPOINT_TRAP","INT3 was reached"
::method op_ud2
  call fault "ILLEGAL_INSTRUCTION","UD2 was reached: the program says this must never happen"
::method op_hlt
  call fault "PRIVILEGED","HLT may only be used by the operating system"
/* ---------- string instructions: one step is the whole repeat ---------- */
::method pointer private
  use arg r
  if self~at("K."r)\=="11111111" then self~uninitialised(r "as an address","Load it first, for example with LEA.")
  return self~at(r)
::method string private
  expose now kx
  use arg what
  n=now~size; rep=now~rep; d=n
  if self~at("DF")=1 then d=-n
  c=1
  if rep\=="" then c=self~implicit("RCX",8)
  /* A repeated instruction is a virtual command.  With virtcomm on, the machine does a repeated move or fill in one snap, however long;
   * with virtcomm off, a step is one element, and the instruction stays where it is until the count is used up, as the chip itself does it. */
  snap=(rep\=="" & self~machine~virtcomm); single=(rep\=="" & \self~machine~virtcomm); lim=c; if single then lim=min(c,1)
  if snap & c>0 & (what="MOVS" | what="STOS") then if self~block(what,c,n,d) then return
  if c>200000 & \single & what\="MOVS" & what\="STOS" then call fault "STEP_LIMIT","a repeat count of" c "is probably not what was meant"
  src=0; dst=0
  if c>0 then do
    if wordpos(what,"MOVS LODS CMPS")>0 then src=self~pointer("RSI")
    if what\="LODS" then dst=self~pointer("RDI")
    if what="STOS" then do
      v=self~at("RAX")//pow256(n); kv=self~at("K.RAX")~left(n); data=d2c(v,n)~reverse
    end
    if what="SCAS" then acc=self~implicit("RAX",n)
  end
  did=0; goesOn=.true
  do while did<lim
    select
      when what="MOVS" then do
        t=self~memory~read(src,n); self~memory~write(dst,t,self~memory~known)
      end
      when what="STOS" then self~memory~write(dst,data,kv)
      when what="LODS" then do; v=self~load(src,n); self~toRegister("RAX",n,v,kx); end
      when what="SCAS" then do; x=acc; y=self~loadUsed(dst,n); end
      otherwise x=self~loadUsed(src,n); y=self~loadUsed(dst,n)
    end
    src=wrap(src+d,8); dst=wrap(dst+d,8); did=did+1
    if what="SCAS" | what="CMPS" then if rep\=="" then if (x=y)\=(rep=="F3"x) then do; goesOn=.false; leave; end
  end
  if single & did=1 & c>1 & goesOn then self~set("PC",now~address)            /* the same instruction again, for the next element */
  if did>0 then do
    if what="SCAS" | what="CMPS" then self~minus(x,y,0,n)
    if wordpos(what,"MOVS LODS CMPS")>0 then self~set("RSI",src)
    if what\="LODS" then self~set("RDI",dst)
  end
  if rep\=="" then self~toRegister("RCX",8,c-did)
::method block private                     /* a repeated MOVS or STOS in one snap -> done, or .false: the elements one by one say what is wrong */
  use arg what,c,n,d
  total=c*n; if total>pow256(6) then return .false
  dst=self~pointer("RDI"); dlo=dst; if d<0 then dlo=dst-(c-1)*n
  if dlo<0 | dlo+total>pow256(8) | \self~plain(dlo,total,"w") then return .false
  if what="STOS" then do
    v=self~at("RAX")//pow256(n); kv=self~at("K.RAX")~left(n); self~memory~write(dlo,copies(d2c(v,n)~reverse,c),copies(kv,c))
  end
  else do
    src=self~pointer("RSI"); slo=src; if d<0 then slo=src-(c-1)*n
    if slo<0 | slo+total>pow256(8) | \self~plain(slo,total,"r") then return .false
    /* the elements one by one give the same as one move when no element is read after it was written */
    apart=(dlo+total<=slo | slo+total<=dlo); if \apart then do; if d>0 & dlo>slo then return .false; if d<0 & dlo<slo then return .false; end
    t=self~memory~read(slo,total); self~memory~write(dlo,t,self~memory~known)
    self~set("RSI",wrap(src+c*d,8))
  end
  self~set("RDI",wrap(dst+c*d,8)); self~toRegister("RCX",8,0); return .true
::method plain private                     /* is all of this range ordinary memory that may be read or written? */
  use arg at,count,how
  r=self~memory~regionAt(at); if r==.nil then return .false
  if r~device\==.nil | at+count>r~top | pos(how,r~perm)=0 then return .false
  return .true
/* ---------- virtual commands, stage 2: a loop that the program writes out itself ----------
 * A backward branch that is taken closes a loop.  The chip reads the instructions between the target and the branch one time and proves
 * what a turn of the loop does: registers that move in equal steps, registers that are set anew in every turn, moves and fills whose
 * addresses move in equal steps, and how the branch at the end decides.  Then it knows for how many turns the branch is sure to be taken,
 * does all of them but the last in one snap, and carries out the last one instruction by instruction, so that the flags and the registers
 * a turn sets are the ones the chip itself gives.  Whatever it can not prove, it steps: a loop with a second branch, a sum, a value that
 * one turn hands to the next.  With virtcomm off nothing of this happens. */
::method loopSnap private                  /* at the taken branch at the end of a turn; PC is at the head of the loop */
  expose inLoop deadLoops
  use arg head,last
  if inLoop==.true then return
  if deadLoops~hasIndex(last) then return
  p=self~loopPlan(head,last); if p==.false then return
  if p~sleep>0 then do; p~sleep=p~sleep-1; return; end
  m=self~machine; if \m~maySnap(head,last) then return
  do r over p~needs
    if self~at("K."r)\=="11111111" then return     /* a register without a value: the steps say what is wrong */
    if self~at("U."r)\==.nil then return
  end
  d=.directory~new
  do r over p~ind~allIndexes; d[r]=self~linValue(p~ind[r][2],p~ind[r][1]); end
  turns=min(self~loopTurns(p,d),pow256(5)); if turns<4 then return
  mark=self~event~items
  signal on syntax name withdrawn
  do while turns>=4
    if self~loopBulk(p,d,turns) then leave
    turns=turns%2                                /* a part of the turns may still be sure */
  end
  if turns<4 then do; p~sleep=p~wait; p~wait=min(p~wait*2,4096); return; end
  p~wait=16
  inLoop=.true                                   /* the last of these turns, as the chip does it */
  do forever
    i=self~instructionAt(self~pc); self~execute(i)
    if i~address=last then leave
  end
  inLoop=.false
  if self~pc\=head then raise syntax 93.900 array("the branch that closes the loop was not taken")
  m~snapped=turns
  return
withdrawn:                                       /* never expected: everything of the snap is taken back, and this loop is stepped from now on */
  inLoop=.false
  e=self~event
  do i=e~items-3 to mark+1 by -4; e[i]~putBack(e[i+1],e[i+2]); end
  do i=e~items to mark+1 by -1; e~remove(i); end
  deadLoops[last]=1
  self~machine~note("SNAP_WITHDRAWN","the loop that ends at" self~machine~where(last) "could not be done in one snap and is stepped")
::method loopPlan private                  /* what a turn of this loop does -> an X86Loop, or .false: it has to be stepped */
  expose loopPlans loopVersion
  use arg head,last
  if self~memory~codeVersion\==loopVersion then do; loopPlans=.directory~new; loopVersion=self~memory~codeVersion; end
  p=loopPlans[last]
  if p\==.nil then return p
  signal on syntax name unreadable
  p=self~loopAnalyse(head,last)
  loopPlans[last]=p; return p
unreadable:
  loopPlans[last]=.false; return .false
::method linValue private                  /* a sum of a constant and registers that do not change in the loop, as a number */
  use arg lin,w
  v=lin[1]
  do t over lin[2]~makearray(" ")
    parse var t s 2 r "*" k; if k=="" then k=1
    x=signed(self~at(r)//pow256(w),w)*k
    if s=="-" then v=v-x; else v=v+x
  end
  return v
::method loopMove private                  /* a register moves by a constant or by a register: -> what it was before, or .nil when that can not be said */
  use arg st,r,n,c,term
  cur=st[r]
  if cur==.nil then cur=.array~of("IND",n,.array~of(0,""),.array~of(.array~of(0,"")))
  else if cur[1]\=="IND" | cur[2]\=n then return .nil
  pre=cur[3]; post=.array~of(pre[1]+c,(pre[2] term)~strip)
  all=cur[4]~copy; all~append(post)
  st[r]=.array~of("IND",n,post,all)
  return pre
::method loopPlace private                 /* a memory operand of the loop: size, base and what it has moved so far, index and the same, scale, displacement */
  use arg st,o,size,kind
  t=.array~of(kind,size,"",.nil,"",.nil,o~scale,o~disp,.nil)
  if o~base\=="" & o~base\=="RIP" then do
    c=st[o~base]; if c\==.nil then if c[1]\=="IND" then return .nil
    t[3]=o~base; if c==.nil then t[4]=.array~of(0,""); else t[4]=c[3]
  end
  if o~index\=="" then do
    c=st[o~index]; if c\==.nil then if c[1]\=="IND" then return .nil
    t[5]=o~index; if c==.nil then t[6]=.array~of(0,""); else t[6]=c[3]
  end
  return t
::method loopAnalyse private
  use arg head,last
  st=.directory~new; streams=.array~new; fixed=.directory~new; fs=.nil; a=head; count=0
  do while a<last
    i=self~instructionAt(a); count=count+1
    if count>32 | i~rep\=="" then return .false
    x=i~operands[1]; y=i~operands[2]; op=i~op
    select
      when op=="OP_NOP" | op=="OP_ENDBR64" then nop
      when op=="OP_INC" | op=="OP_DEC" then do
        if x~kind\=="REG" then return .false
        if x~high then return .false
        n=self~width(x,i~size); c=1; if op=="OP_DEC" then c=-1
        pre=self~loopMove(st,x~reg,n,c,""); if pre==.nil then return .false
        if c<0 then fs=.array~of("CMP",n,x~reg,pre,st[x~reg][3],"IMM",1,"NE - - - - L GE G LE S NS")
        else fs=.array~of("ADD",n,x~reg,pre,st[x~reg][3],"",0,"NE - - - - - - - - S NS")
      end
      when op=="OP_ADD" | op=="OP_SUB" then do
        if x~kind\=="REG" then return .false
        if x~high then return .false
        n=self~width(x,i~size); c=0; term=""; kk="IMM"; kv=0; sign="+"; if op=="OP_SUB" then sign="-"
        select
          when y~kind=="IMM" then do
            kv=wrap(y~value,n); c=signed(kv,n); if sign=="-" then c=-c
          end
          when y~kind=="REG" then do
            if y~high | y~reg==x~reg | self~width(y,i~size)\=n | st~hasIndex(y~reg) then return .false
            term=sign||y~reg; fixed[y~reg]=1; kk="REG"; kv=y~reg
          end
          otherwise return .false
        end
        pre=self~loopMove(st,x~reg,n,c,term); if pre==.nil then return .false
        if sign=="-" then fs=.array~of("CMP",n,x~reg,pre,st[x~reg][3],kk,kv,"NE B AE A BE L GE G LE S NS")
        else fs=.array~of("ADD",n,x~reg,pre,st[x~reg][3],"",0,"NE - - - - - - - - S NS")
      end
      when op=="OP_LEA" then do                   /* only a register that moves itself: lea rsi, [rsi+rbx*2+1] */
        n=i~size
        if x~kind\=="REG" | n<4 | y~base\==x~reg then return .false
        term=""
        if y~index\=="" then do
          if y~index==x~reg | st~hasIndex(y~index) then return .false
          term="+"y~index"*"y~scale; fixed[y~index]=1
        end
        if self~loopMove(st,x~reg,n,y~disp,term)==.nil then return .false
      end
      when op=="OP_CMP" | op=="OP_TEST" then do
        if x~kind\=="REG" then return .false
        if x~high then return .false
        n=self~width(x,i~size); conds="NE B AE A BE L GE G LE"; r=x~reg; kk="IMM"; kv=0
        select
          when op=="OP_TEST" then if \self~same(x,y) then return .false
          when y~kind=="IMM" then kv=wrap(y~value,n)
          when y~kind=="REG" then do
            if y~high | y~reg==x~reg | self~width(y,i~size)\=n then return .false
            if \st~hasIndex(y~reg) then do; kk="REG"; kv=y~reg; fixed[y~reg]=1; end
            else do                                /* cmp limit, counter: the same question, asked from the other side */
              if st~hasIndex(x~reg) then return .false
              kk="REG"; kv=x~reg; fixed[x~reg]=1; r=y~reg; conds="NE A BE B AE G LE L GE"
            end
          end
          otherwise return .false
        end
        c=st[r]
        if c==.nil then pre=.array~of(0,"")
        else do; if c[1]\=="IND" then return .false; pre=c[3]; end
        fs=.array~of("CMP",n,r,pre,.nil,kk,kv,conds)
      end
      when op=="OP_XOR" then do                   /* xor eax, eax: a register set to 0 */
        if x~kind\=="REG" | \self~same(x,y) then return .false
        if x~high | i~size<4 | self~width(x,i~size)<4 then return .false
        st[x~reg]=.array~of("TMP",i~size,.array~of("IMM",0)); fs=.nil
      end
      when op=="OP_MOV" then do
        n=self~width(x,i~size)
        if x~kind=="REG" then do
          if x~high then return .false
          select
            when y~kind=="IMM" then src=.array~of("IMM",wrap(y~value,n))
            when y~kind=="REG" then do
              if y~high then return .false
              c=st[y~reg]
              select
                when c==.nil then do; src=.array~of("R",y~reg,.array~of(0,"")); fixed[y~reg]=1; end
                when c[1]=="TMP" & c[2]=n then src=c[3]
                otherwise return .false
              end
            end
            when y~kind=="MEM" then do
              t=self~loopPlace(st,y,n,"L"); if t==.nil then return .false
              streams~append(t); src=.array~of("LOAD",streams~items,n)
            end
            otherwise return .false
          end
          st[x~reg]=.array~of("TMP",n,src)
        end
        else do
          if x~kind\=="MEM" then return .false
          select
            when y~kind=="IMM" then src=.array~of("IMM",wrap(y~value,n))
            when y~kind=="REG" then do
              if y~high then return .false
              c=st[y~reg]
              select
                when c==.nil then src=.array~of("R",y~reg,.array~of(0,""))
                when c[1]=="IND" then do; if c[2]<n then return .false; src=.array~of("R",y~reg,c[3]); end
                when c[2]\=n then return .false
                when c[3][1]=="LOAD" then do; if c[3][3]\=n then return .false; src=c[3]; end
                otherwise src=c[3]
              end
            end
            otherwise return .false
          end
          t=self~loopPlace(st,x,n,"S"); if t==.nil then return .false
          t[9]=src; streams~append(t)
        end
      end
      when op=="OP_MOVZX" | op=="OP_MOVSX" | op=="OP_MOVSXD" then do   /* the register is set anew; what it holds may be stored again in the size it was loaded in */
        if x~kind\=="REG" | y~kind\=="MEM" then return .false
        t=self~loopPlace(st,y,y~size,"L"); if t==.nil then return .false
        streams~append(t)
        st[x~reg]=.array~of("TMP",i~size,.array~of("LOAD",streams~items,y~size))
        if y~size<4 then st[x~reg][2]=y~size
      end
      otherwise return .false
    end
    a=a+i~length
  end
  if a\=last then return .false
  i=self~instructionAt(last)
  if i~op=="OP_LOOP" then do
    pre=self~loopMove(st,"RCX",8,-1,""); if pre==.nil then return .false
    fs=.array~of("ADD",8,"RCX",pre,st["RCX"][3],"",0,"NE"); cond="NE"
  end
  else do
    cond=i~cond
    if fs==.nil then return .false
    at=wordpos(cond,"NE B AE A BE L GE G LE S NS"); if at=0 then return .false
    cond=word(fs[8],at)                          /* the same question as this instruction answers it; "-": it does not, in a way that is proved */
    if cond=="" | cond=="-" then return .false
  end
  /* what the loop needs to stay as it is, stays; and every register a turn reads is one it moves in equal steps or leaves alone */
  ind=.directory~new; needs=.directory~new; narrow=.directory~new
  do r over st~allIndexes; if st[r][1]=="IND" then do; ind[r]=.array~of(st[r][2],st[r][3],st[r][4]); needs[r]=1; end; end
  do r over fixed~allIndexes; if st~hasIndex(r) then return .false; needs[r]=1; end
  c=st[fs[3]]
  if c\==.nil then do; if c[1]\=="IND" | c[2]\=fs[2] then return .false; end
  needs[fs[3]]=1
  do t over streams
    do r over .array~of(t[3],t[5])
      if r=="" then iterate
      c=st[r]
      if c\==.nil then do; if c[1]\=="IND" | c[2]<4 then return .false; if c[2]=4 then narrow[r]=1; end
      needs[r]=1
    end
    src=t[9]
    if src\==.nil then if src[1]=="R" then do
      c=st[src[2]]
      if c\==.nil then do; if c[1]\=="IND" | c[2]<t[2] then return .false; end
      needs[src[2]]=1
    end
  end
  return .X86Loop~new(head,last,ind,needs~allIndexes,narrow~allIndexes,streams,.array~of(fs[1],fs[2],fs[3],fs[4],fs[5],fs[6],fs[7],cond))
::method loopTurns private                 /* for how many turns from here is the branch at the end sure to be taken? */
  use arg p,d
  e=p~exit; n=e[2]; r=e[3]; cond=e[8]; m=pow256(n); h=m%2
  base=self~at(r)//m; dr=0; if p~ind~hasIndex(r) then dr=d[r]
  k=0; if e[6]=="IMM" then k=e[7]; else if e[6]=="REG" then k=self~at(e[7])//m
  if cond=="S" | cond=="NS" then do            /* the sign of what the instruction leaves in the register */
    x=signed(wrap(base+self~linValue(e[5],n),n),n)
    if cond=="S" then return self~loopCount(x,dr,-h,-1)
    return self~loopCount(x,dr,0,h-1)
  end
  if e[1]=="ADD" then do; x=wrap(base+self~linValue(e[5],n),n); k=0; end
  else x=wrap(base+self~linValue(e[4],n),n)
  select
    when cond=="NE" then do
      dm=signed(wrap(dr,n),n); if dm=0 then return 0
      if dm>0 then gap=wrap(k-x,n); else gap=wrap(x-k,n)
      if gap//abs(dm)=0 then return gap%abs(dm)
      return gap%abs(dm)+1                       /* it steps over the value: sure up to there */
    end
    when cond=="B" then return self~loopCount(x,dr,0,k-1)
    when cond=="BE" then return self~loopCount(x,dr,0,k)
    when cond=="A" then return self~loopCount(x,dr,k+1,m-1)
    when cond=="AE" then return self~loopCount(x,dr,k,m-1)
    when cond=="L" then return self~loopCount(signed(x,n),dr,-h,signed(k,n)-1)
    when cond=="LE" then return self~loopCount(signed(x,n),dr,-h,signed(k,n))
    when cond=="G" then return self~loopCount(signed(x,n),dr,signed(k,n)+1,h-1)
    when cond=="GE" then return self~loopCount(signed(x,n),dr,signed(k,n),h-1)
    otherwise return 0
  end
::method loopCount private                 /* x moves by dr a turn: how many turns does it stay between a and b? */
  use arg x,dr,a,b
  if x<a | x>b | dr=0 then return 0
  if dr>0 then return (b-x)%dr+1
  return (x-a)%(-dr)+1
::method loopBulk private                  /* all of these turns but the last, in one snap -> done; .false: nothing was changed */
  use arg p,d,turns
  n=turns-1; ext=.array~new; streams=p~streams
  do r over p~narrow                            /* a 32-bit register in an address must not wrap in these turns */
    v=self~at(r); if v>=pow256(4) then return .false
    do l over p~ind[r][3]
      o=v+self~linValue(l,4); if o<0 | o>=pow256(4) then return .false
      o=o+(turns-1)*d[r]; if o<0 | o>=pow256(4) then return .false
    end
  end
  do k=1 to streams~items
    s=streams[k]; size=s[2]; a=s[8]; stride=0
    do part over .array~of(.array~of(s[3],s[4],1),.array~of(s[5],s[6],s[7]))
      r=part[1]; if r=="" then iterate
      v=self~at(r)
      if p~ind~hasIndex(r) then do
        v=v+self~linValue(part[2],p~ind[r][1]); stride=stride+d[r]*part[3]
      end
      a=a+v*part[3]
    end
    a=wrap(a,8); lo=a; hi=a+size
    if stride<0 then lo=a+(turns-1)*stride; else hi=hi+(turns-1)*stride
    if lo<0 | hi>pow256(8) | hi-lo>pow256(6) then return .false
    if s[1]=="S" then do
      if stride\=0 & abs(stride)\=size then return .false       /* places with gaps between them, or over each other */
      if \self~plain(lo,hi-lo,"w") then return .false
      if pos("x",self~memory~regionAt(lo)~perm)>0 then return .false   /* a program that writes into its own instructions is stepped */
    end
    else if \self~plain(lo,hi-lo,"r") then return .false
    ext[k]=.array~of(lo,hi,a,stride)
  end
  do k=1 to streams~items                       /* nothing is read after it was written, and nothing is written two times */
    do j=k+1 to streams~items
      if streams[k][1]=="L" & streams[j][1]=="L" then iterate
      if ext[k][1]<ext[j][2] & ext[j][1]<ext[k][2] then return .false
    end
  end
  do k=1 to streams~items                       /* what is stored is what was loaded: element for element, in one size */
    src=streams[k][9]; if src==.nil then iterate
    if src[1]\=="LOAD" then iterate
    l=src[2]; if ext[l][4]\=0 then if abs(ext[l][4])\=streams[k][2] | streams[l][2]\=streams[k][2] then return .false
  end
  data=.array~new
  do k=1 to streams~items
    if streams[k][1]\=="L" then iterate
    data[k]=self~memory~read(ext[k][1],ext[k][2]-ext[k][1])
    if self~memory~known~pos("0")>0 then return .false          /* bytes that were never set: the steps say where */
  end
  do k=1 to streams~items                       /* from here on the snap is sure */
    s=streams[k]; if s[1]\=="S" then iterate
    size=s[2]; src=s[9]; a=ext[k][3]; stride=ext[k][4]; el=""; out=""
    select
      when src[1]=="IMM" then el=d2c(src[2],size)~reverse
      when src[1]=="R" then do
        r=src[2]; v=self~at(r)
        if \p~ind~hasIndex(r) then el=d2c(v//pow256(size),size)~reverse
        else do                                  /* a counter that is stored: every element is another one */
          w=p~ind[r][1]; x=v//pow256(w)+self~linValue(src[3],w); dr=d[r]
          if stride=0 then out=d2c(wrap(x+(n-1)*dr,size),size)~reverse
          else do
            b=.mutablebuffer~new(,n*size)
            if stride>0 then do j=0 to n-1; b~append(d2c(wrap(x+j*dr,size),size)~reverse); end
            else do j=n-1 to 0 by -1; b~append(d2c(wrap(x+j*dr,size),size)~reverse); end
            out=b~string
          end
        end
      end
      otherwise                                  /* what was loaded in the same turn */
        l=src[2]; ls=ext[l][4]; t=data[l]
        select
          when ls=0 then el=t
          when streams[l][2]\=size | abs(ls)\=size then return self~loopNever
          otherwise
            if ls>0 then t=t~left(n*size); else t=t~substr(size+1)
            select
              when stride=0 then do; if ls>0 then out=t~right(size); else out=t~left(size); end
              when (ls>0)=(stride>0) then out=t
              when size=1 then out=t~reverse
              otherwise
                b=.mutablebuffer~new(,n*size)
                do j=n-1 to 0 by -1; b~append(t~substr(j*size+1,size)); end
                out=b~string
            end
        end
    end
    if out=="" then do; if stride=0 then out=el; else out=copies(el,n); end
    if stride<0 then a=a+(n-1)*stride
    self~memory~write(a,out)
  end
  do r over p~ind~allIndexes
    w=p~ind[r][1]; self~toRegister(r,w,wrap(self~at(r)//pow256(w)+n*d[r],w))
  end
  return .true
::method loopNever private
  raise syntax 93.900 array("a move of the loop has no single size")
::method loadUsed private
  expose kx
  use arg a,n
  v=self~load(a,n)
  if kx~pos("0")>0 then self~uninitialised("the" n "byte(s) at" self~machine~where(a))
  return v
::method unknown                           /* MOVSB ... SCASQ all arrive here */
  use arg name,args
  if wordpos(name,"OP_MOVSB OP_MOVSW OP_MOVSD OP_MOVSQ OP_STOSB OP_STOSW OP_STOSD OP_STOSQ OP_LODSB OP_LODSW OP_LODSD OP_LODSQ OP_SCASB OP_SCASW OP_SCASD OP_SCASQ OP_CMPSB OP_CMPSW OP_CMPSD OP_CMPSQ")>0 then do
    self~string(name~substr(4,4))
    return
  end
  raise syntax 97.1 array(self,name)

/* What the chip has proved about one loop: see loopSnap. */
::class X86Loop
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-27"
::attribute head get
::attribute last get
::attribute ind get                        /* registers that move in equal steps: name -> width, what a turn adds, what they have added at each place in the turn */
::attribute needs get                      /* registers that must have a value */
::attribute narrow get                     /* 32-bit registers in an address */
::attribute streams get                    /* moves: L or S, size, base, moved so far, index, moved so far, scale, displacement, what is stored */
::attribute exit get                       /* how the branch decides */
::attribute sleep                          /* turns to wait before the next try */
::attribute wait
::method init
  expose head last ind needs narrow streams exit sleep wait
  use arg head,last,ind,needs,narrow,streams,exit
  sleep=0; wait=16

/* ---------- Intel syntax, as NASM writes it ---------- */
::class X86_64Assembler public subclass AsmAssembler
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init
  expose cpu sections
  use arg cpu
  self~init:super(cpu~instructionSet)
  sections=.directory~new
  do s over ".text .rodata .data .bss"~makearray(" "); sections[s]=0; end
::method hereToken
  return "$"
::method characters                        /* first character in the lowest byte */
  use arg s
  return c2d(s~reverse)
::method isRegister
  expose cpu
  use arg w
  return cpu~parseRegister(w)\==.nil
::method number
  use arg w
  if w~datatype("W") then return w
  w=w~upper
  if pos(w~left(1),"0123456789$")=0 then return ""
  body=w~substr(3)~changestr("_","")
  if w~left(2)="0X" | w~left(2)="0H" then if body~datatype("X") & body\=="" then return x2d(body)
  if w~left(2)="0B" & w~right(1)\="H" then if body~datatype("B") & body\=="" then return x2d(b2x(body))
  if w~right(1)="H" then if w~left(w~length-1)~datatype("X") then return x2d(w~left(w~length-1))
  if w~right(1)="B" then if w~left(w~length-1)~datatype("B") then return x2d(b2x(w~left(w~length-1)))
  if w~left(1)="$" then return ""
  call fault "BAD_NUMBER","'"w"' is not a number","Hexadecimal is 0x1F or 1Fh, binary is 0b1010 or 1010b."
::method directives private
  return "SECTION SEGMENT GLOBAL EXTERN BITS DEFAULT DB DW DD DQ RESB RESW RESD RESQ EQU ALIGN TIMES CPU ORG INCBIN STRUC %MACRO %DEFINE %INCLUDE .INTEL_SYNTAX .TEXT .DATA .GLOBL .GLOBAL .ASCIZ .BYTE .LONG .QUAD .SECTION"
::method isDirective
  use arg m
  return wordpos(m,self~directives)>0
::method comparison private                /* CMPLTSD a,b is CMPSD a,b,1 -> array(mnemonic,number) or .nil */
  use arg m
  if m~left(3)\="CMP" | m~length<7 then return .nil
  if wordpos(m~right(2),"SS SD PS PD")=0 then return .nil
  n=wordpos(m~substr(4,m~length-5),"EQ LT LE UNORD NEQ NLT NLE ORD")-1
  if n<0 then return .nil
  return .array~of("CMP"m~right(2),n)
::method known private
  use arg w
  w=w~upper
  if self~comparison(w)\==.nil then return .true
  return wordpos(w,"REP REPE REPZ REPNE REPNZ LOCK")>0 | self~isDirective(w) | self~instructionSet~isKnown(w)
::method parseLine
  use arg l
  t=l~text; q=""
  do i=1 to t~length
    c=t~subchar(i)
    if q\=="" then do
      if c==q then q=""
      iterate
    end
    if pos(c,"'""`")>0 then q=c
    else if c=";" then do; t=t~left(i-1); leave; end
  end
  t=t~strip
  if t=="" then return
  if t~left(1)="#" then return
  parse var t w rest
  if w~pos(":")>1 then do
    parse var t name ":" rest
    l~label=name~strip
    parse var rest w rest
  end
  else if \self~known(w) & rest~strip\=="" then do      /* name db 5, name equ 5: no colon needed */
    parse upper value rest~word(1) with next
    if self~known(next) then do
      l~label=w
      parse var rest w rest
    end
  end
  if l~label\=="" then if self~isRegister(l~label) then call fault "BAD_LABEL",l~label "is a register and cannot be a label"
  l~mnemonic=w~upper; l~rest=rest~strip
::method startPass                         /* sections follow each other, each on its own page, */
  expose sections current bases            /* laid out with the sizes of the pass before */
  bases=.directory~new; next=x2d("401000")
  do s over ".text .rodata .data .bss"~makearray(" ")
    bases[s]=next
    next=next+max(1,(sections[s]+4095)%4096)*4096
    sections[s]=0
  end
  current=".text"
  self~section(bases[current],bases[current])
::method leaveSection private
  expose sections current bases
  sections[current]=max(sections[current],self~here-bases[current])
::method definesLabel
  use arg l
  return l~mnemonic\="EQU"
::method directive
  expose sections current bases
  use arg l
  m=l~mnemonic; r=l~rest
  perm="rw"
  if current=".text" then perm="rx"
  if current=".rodata" then perm="r"
  l~group=current"/"perm
  select
    when m="SECTION" | m="SEGMENT" then do
      s=r~word(1)~lower
      if bases[s]==.nil then call fault "NOT_MODELLED","the section" r~word(1) "is not known","Known: .text .rodata .data .bss"
      self~leaveSection
      current=s
      self~section(bases[s],bases[s]+sections[s])
      return ""
    end
    when m="GLOBAL" | m="CPU" then return ""
    when m="DEFAULT" then do
      if r~upper\="REL" then call fault "NOT_MODELLED","DEFAULT" r "is not supported; addresses are relative to RIP"
      return ""
    end
    when m="BITS" then do
      if r\=64 then call fault "NOT_ON_THIS_CHIP","BITS" r": this CPU module runs 64-bit mode only"
      return ""
    end
    when m="EXTERN" then call fault "NOT_MODELLED","EXTERN" r": there is no linker and no C library here","Use SYSCALL for input and output."
    when m="EQU" then do
      if l~label=="" then call fault "BAD_DIRECTIVE","EQU needs a name in front of it"
      self~define(l~label,self~expression~value(r),.false)
      return ""
    end
    when m="ALIGN" then do
      n=self~expression~value(r)
      if n=="?" then call fault "BAD_DIRECTIVE","ALIGN needs a number that is known here"
      if n<1 then call fault "BAD_DIRECTIVE","ALIGN" n "makes no sense"
      gap=(n-self~here//n)//n
      if current=".text" then return copies("90"x,gap)
      if current=".bss" then return .AsmReserve~new(gap)
      return copies("00"x,gap)
    end
    when m="TIMES" then do
      parse var r c rest
      n=self~expression~value(c)
      if n=="?" then call fault "BAD_DIRECTIVE","TIMES needs a count that is known here"
      if n<0 then call fault "BAD_DIRECTIVE","TIMES" n "is negative"
      parse var rest m rest
      l~mnemonic=m~upper; l~rest=rest~strip
      if self~isDirective(l~mnemonic) then b=self~directive(l)
      else do; l~isCode=.true; b=self~encode(l); end
      l~mnemonic="TIMES"; l~rest=r
      if b~isA(.AsmReserve) then return .AsmReserve~new(n*b~count)
      return copies(b,n)
    end
    when m~left(3)="RES" then do
      n=self~expression~value(r)
      if n=="?" then call fault "BAD_DIRECTIVE",m "needs a count that is known here"
      if n<0 then call fault "BAD_DIRECTIVE",m "cannot reserve" n
      if current=".text" | current=".rodata" then call fault "BAD_DIRECTIVE",m "reserves writable bytes; put it in section .bss or .data"
      return .AsmReserve~new(n*self~unit(m~right(1)))
    end
    when m~length=2 & m~left(1)="D" then do
      if current=".bss" then call fault "BAD_DIRECTIVE",".bss holds no values, only RESB and its family","Move this line to section .data."
      return self~constants(r,self~unit(m~right(1)))
    end
    when m~left(1)="." | m="#" then call fault "WRONG_DIALECT",m "is GNU assembler syntax; this assembler reads NASM syntax","Write section .data, db, dd, dq and Intel operand order."
    otherwise call fault "NOT_MODELLED",m "is not supported by this assembler"
  end
::method unit private
  use arg c
  return "1 2 4 8"~word(pos(c,"BWDQ"))
::method constants private
  use arg text,n
  b=""
  a=self~splitOperands(text)
  if a~items=0 then call fault "BAD_DIRECTIVE","a data directive needs at least one value"
  do x over a
    q=x~left(1)
    if pos(q,"'""`")>0 then if x~length>2 then if x~right(1)==q then if x~substr(2,x~length-2)~pos(q)=0 then do
      s=x~substr(2,x~length-2)
      if q="`" then s=s~changestr("\n","0A"x)~changestr("\t","09"x)~changestr("\0","00"x)~changestr("\\","\")
      s=s||copies("00"x,(n-s~length//n)//n)
      b=b||s
      iterate
    end
    if x="?" then call fault "WRONG_DIALECT","a ? as a value is MASM syntax","Use RESB in section .bss."
    v=self~expression~value(x)
    if v=="?" then v=0
    m=pow256(n)
    if v<-(m%2) | v>=m then call fault "OUT_OF_RANGE",x "is" v", which does not fit in" n*8 "bits"
    b=b||d2c(wrap(v,n),n)~reverse
  end
  return b

::method operand private
  expose cpu
  use arg t
  o=.AsmOperand~new("",0); o~text=t
  if t~left(1)="%" | t~left(1)="$" & self~number(t)=="" & t\=="$" & t\=="$$" & t~length>1 & \t~substr(2,1)~datatype("X") & pos(t~substr(2,1)," +-$")=0 then call fault "WRONG_DIALECT",t "is AT&T syntax; this assembler reads Intel syntax","Write MOV RAX,5 - no % and no $, and the destination comes first."
  if t~left(1)="$" then if t~substr(2)~datatype("W") then call fault "WRONG_DIALECT",t "is a constant in AT&T syntax; this assembler reads Intel syntax","Write" t~substr(2)"."
  u=t~upper
  o~size=0
  do forever                                 /* size words */
    parse var u w rest
    parse var w w "[" .
    p=wordpos(w,"BYTE WORD DWORD QWORD PTR SHORT NEAR REL OWORD XMMWORD DQWORD")
    if p=0 | rest=="" & u~pos("[")=0 then leave
    if p<=4 then o~size="1 2 4 8"~word(p)
    if p>8 then o~size=16
    if w="SHORT" then o~high=.true
    t=t~strip~substr(w~length+1)~strip; u=t~upper
  end
  r=cpu~parseRegister(t)
  if r\==.nil then do
    o~kind="REG"; o~reg=r[1]
    if o~size\=0 & o~size\=r[2] then call fault "SIZE_MISMATCH",t "is" r[2]*8 "bits, not" o~size*8
    o~size=r[2]; o~high=r[3]
    return o
  end
  if wordpos(u,"CS DS ES FS GS SS")>0 then call fault "NOT_MODELLED","segment registers are not modelled"
  if u~left(3)="XMM" & u~substr(4)~datatype("W") then call fault "BAD_OPERAND",t "does not exist; there are XMM0 to XMM15"
  if u~left(3)="YMM" | u~left(3)="ZMM" then call fault "NOT_ON_THIS_CHIP",t "belongs to AVX; this version models SSE and SSE2"
  if u~pos("[")>0 then do
    if u~left(1)\="[" | u~right(1)\="]" then call fault "BAD_OPERAND","an address is written wholly inside brackets:" o~text,"Write [array+rcx*4], not array[rcx*4]."
    self~addressIn(o,t~substr(2,t~length-2))
    return o
  end
  if u~pos("(")>0 & u~right(1)=")" & u~pos("R")>0 then if cpu~parseRegister(u~substr(u~lastPos("(")+1)~strip("T",")"))\==.nil then call fault "WRONG_DIALECT",t "is AT&T syntax; this assembler reads Intel syntax","Write [rax+8] for 8(%rax)."
  o~kind="IMM"; o~value=self~expression~value(t); o~scale=self~expression~usesLabel
  return o
::method addressIn private                 /* base + index*scale + displacement, in any order */
  expose cpu
  use arg o,t
  o~kind="MEM"
  if t~strip~upper~left(4)="REL " then t=t~strip~substr(5)
  if t~strip~upper~left(4)="ABS " then call fault "NOT_MODELLED","[abs ...] is not supported"
  if t~pos(":")>0 then call fault "NOT_MODELLED","segment overrides are not modelled"
  rest=""; sign="+"; from=1; depth=0; q=""
  t=t"+"
  do i=1 to t~length
    c=t~subchar(i)
    if c="(" then depth=depth+1
    if c=")" then depth=depth-1
    if depth>0 | (c\="+" & c\="-") then iterate
    x=t~substr(from,i-from)~strip
    if x=="" then do
      if c="-" then sign=translate(sign,"-+","+-")
      from=i+1
      iterate
    end
    scale=1; r=cpu~parseRegister(x)
    if r==.nil then if x~pos("*")>0 then do
      parse var x a "*" b
      a=a~strip; b=b~strip
      if cpu~parseRegister(b)\==.nil then do; h=a; a=b; b=h; end
      r=cpu~parseRegister(a)
      if r\==.nil then do
        scale=self~expression~value(b)
        if wordpos(scale,"1 2 4 8")=0 then call fault "BAD_OPERAND","an index can be scaled by 1, 2, 4 or 8, not" scale
      end
    end
    if r==.nil then rest=rest||sign||x
    else do
      if sign="-" then call fault "BAD_OPERAND","a register cannot be subtracted in an address"
      if r[2]\=8 then call fault "NOT_MODELLED","addresses use 64-bit registers here;" x "is" r[2]*8 "bits","Zero-extend it first: MOV" x86RegisterText(r[1],4)","x86RegisterText(r[1],4) "clears the upper half."
      if scale=1 & o~base=="" then o~base=r[1]
      else if o~index=="" then do; o~index=r[1]; o~scale=scale; end
      else if scale=1 & o~scale=1 then call fault "BAD_OPERAND","an address has at most two registers"
      else call fault "BAD_OPERAND","an address has one base and one scaled index at most"
    end
    sign=c; from=i+1
  end
  if o~index="RSP" then do
    if o~scale\=1 | o~base="RSP" then call fault "BAD_OPERAND","RSP cannot be an index"
    o~index=o~base; o~base="RSP"
  end
  if rest\=="" then do
    o~disp=self~expression~value(rest)
    if o~base=="" & o~index=="" then if self~expression~usesLabel | o~disp=="?" then o~base="RIP"
  end

::method encode
  expose cpu why current
  use arg l
  if current\=".text" then call fault "EXECUTE_DATA","an instruction in section" current,"Put SECTION .text before it."
  l~group=".text/rx"
  m=l~mnemonic; r=l~rest; prefix=""
  if m="LOCK" then self~unknownMnemonic(m)
  p=wordpos(m,"REP REPE REPZ REPNE REPNZ")
  if p>0 then do
    prefix="F3"x
    if p>3 then prefix="F2"x
    parse upper var r m r
  end
  m=self~instructionSet~realName(m)
  c=self~comparison(m)
  if c\==.nil then do; m=c[1]; r=r"," c[2]; end
  forms=cpu~formsFor(m)
  if forms==.nil then self~unknownMnemonic(m)
  if prefix\=="" then if forms[1]~strSize=0 then call fault "BAD_PREFIX",l~mnemonic "only goes in front of string instructions, not" m
  if prefix=="F2"x then if wordpos(m~left(4),"CMPS SCAS")=0 then call fault "BAD_PREFIX","REPNE only goes with CMPS and SCAS"
  ops=.array~new
  do t over self~splitOperands(r)
    ops~append(self~operand(t))
  end
  if m="IMUL" then if ops~items=2 then if ops[2]~kind="IMM" then ops=.array~of(ops[1],ops[1],ops[2])
  best=.nil; why=.nil; memSizes=""; fallback=.nil
  do f over forms
    if f~words~items\=ops~items then iterate
    if \self~fits(f,ops) then iterate
    do i=1 to ops~items
      if ops[i]~kind="MEM" then if ops[i]~size=0 then if f~words[i]\="m" then do
        z=f~words[i]~substr(f~words[i]~pos("m",4-3*(f~words[i]~left(1)="m"))+1)
        if wordpos(z,memSizes)=0 then memSizes=memSizes z
      end
    end
    b=self~bytesFor(f,ops,prefix)
    if b==.nil then iterate
    if fallback==.nil then fallback=b
    else if b~length>fallback~length then fallback=b
    if b~length<self~floor then iterate       /* never shrink between passes */
    if best==.nil then best=b
    else if b~length<best~length then best=b
  end
  if memSizes~words>1 then call fault "SIZE_UNKNOWN","nothing says how many bytes" m "works on here:" l~rest,"Write BYTE, WORD, DWORD or QWORD in front of the bracket."
  if best==.nil then best=fallback
  if best\==.nil then return best
  if why\==.nil then raise syntax 93.900 array(why)
  self~noForm(l,m,ops,forms)
::method noForm private                    /* say what is wrong as exactly as possible */
  use arg l,m,ops,forms
  regs=.array~new; mems=0
  do o over ops
    if o~kind="REG" then regs~append(o)
    if o~kind="MEM" then mems=mems+1
  end
  h="Published forms:"
  seen=.directory~new
  do f over forms
    t=f~form~operandText
    if t=="" then t="(no operands)"
    if seen~hasIndex(t) | f~form~asmOnly then iterate
    seen[t]=1; h=h t";"
  end
  h=h~strip("T",";")
  if mems>1 then call fault "NO_SUCH_FORM","the" m "instruction cannot have two memory operands","Load one of them into a register first."
  if ops~items>1 then if ops[1]~kind="IMM" then call fault "NO_SUCH_FORM","the destination" ops[1]~text "is a constant","The destination comes first in Intel syntax."
  if regs~items=2 then if regs[1]~size\=regs[2]~size then call fault "SIZE_MISMATCH",regs[1]~text "is" regs[1]~size*8 "bits and" regs[2]~text "is" regs[2]~size*8,"MOVZX or MOVSX widens a value. "h
  if regs~items=1 & mems=1 then do o over ops
    if o~kind="MEM" then if o~size\=0 then if o~size\=regs[1]~size then call fault "SIZE_MISMATCH",regs[1]~text "is" regs[1]~size*8 "bits and the memory operand is" o~size*8,h
  end
  call fault "NO_SUCH_FORM","x86-64 has no" (l~mnemonic l~rest)~strip,h
::method range private
  expose why
  use arg text,hint=""
  if why==.nil then why=.AsmFault~new("OUT_OF_RANGE",text,hint)
  return .false
::method fits private                      /* kinds and sizes, then values */
  use arg f,ops
  i=0
  do w over f~words
    i=i+1; o=ops[i]; k=o~kind
    select
      when w~left(3)="r/m" then do
        n=w~substr(4)%8
        if k="IMM" then return .false
        if k="REG" then if o~size\=n then return .false
        if k="MEM" then if o~size\=0 then if o~size\=n then return .false
      end
      when w="m" then if k\="MEM" then return .false
      when w~left(4)="xmm1" | w="xmm2" then if k\="REG" | o~size\=16 then return .false
      when w~left(5)="xmm2/" | w="r32/m16" then do
        if k="IMM" then return .false
        if k="REG" then if o~size\=16-12*(w="r32/m16") then return .false
        if k="MEM" then if o~size\=0 then if o~size\=w~substr(w~pos("/m")+2)%8 then return .false
      end
      when w~left(1)="m" then do
        if k\="MEM" then return .false
        if o~size\=0 then if o~size\=w~substr(2)%8 then return .false
      end
      when w="CL" then if k\="REG" | o~reg\="RCX" | o~size\=1 | o~high then return .false
      when w="1" then if k\="IMM" then return .false
        else if o~value\==1 then return .false
      when w~left(3)="acc" then if k\="REG" | o~reg\="RAX" | o~high | o~size\=w~substr(4)%8 then return .false
      when w~left(3)="imm" | w~left(3)="rel" then if k\="IMM" then return .false
      otherwise if k\="REG" | o~size\=w~substr(2)%8 then return .false
    end
  end
  if f~plusReg then if f~mnemonic="XCHG" then if ops[1]~reg="RAX" then if ops[2]~reg="RAX" then return .false     /* that byte is NOP */
  i=0
  do w over f~words
    i=i+1; o=ops[i]
    if w~left(3)\="imm" then iterate
    v=o~value; n=f~imm
    osz=max(f~osz,1)
    if f~d64 then osz=8
    if v=="?" then do
      if w="imm8s" then return .false
      iterate
    end
    if w~right(1)="s" then do                 /* sign-extended to the operand size */
      m=pow256(osz)
      if v<-(m%2) | v>=m then return self~range(o~text "is" v", which does not fit in" osz*8 "bits")
      s=signed(wrap(v,osz),osz)
      if s<-(pow256(n)%2) | s>=pow256(n)%2 then do
        if n>1 then return self~range(o~text "is" v"; this instruction takes at most a signed" n*8"-bit constant","Load it into a register with MOV first.")
        return .false
      end
    end
    else if v<-(pow256(n)%2) | v>=pow256(n) then return self~range(o~text "is" v", which does not fit in" n*8 "bits")
  end
  return .true
::method bytesFor private
  use arg f,ops,prefix
  rex=0; needRex=.false; high=.false; modrm=""; tail=""; imm=""; code=f~opcode
  if f~osz=8 then if \f~d64 then rex=8
  relTo=""; ripTo=""
  regField=0; rm=.nil
  if f~digit~datatype("W") then regField=f~digit
  i=0
  do w over f~words
    i=i+1; o=ops[i]
    if o~kind="REG" then do
      if o~high then high=.true
      if o~size=1 then if \o~high then if wordpos(o~reg,"RSP RBP RSI RDI")>0 then needRex=.true
    end
    select
      when w~left(3)="r/m" | w~left(1)="m" | w~left(4)="xmm2" | w="r32/m16" | (w="xmm1" & f~digit~datatype("W")) then rm=o
      when w="xmm1" then do; n=self~registerNumber(o); regField=n//8; rex=rex+4*(n%8); end
      when wordpos(w,"r8 r16 r32 r64")>0 then do
        n=self~registerNumber(o)
        if f~plusReg then do
          code=code~left(code~length-1)||d2c(c2d(code~right(1))+n//8)
          rex=rex+n%8
        end
        else do
          regField=n//8; rex=rex+4*(n%8)
        end
      end
      when w~left(3)="imm" then do
        v=o~value
        if v=="?" then v=0
        imm=d2c(wrap(v,f~imm),f~imm)~reverse
      end
      when w~left(3)="rel" then relTo=o
      otherwise nop
    end
  end
  if rm\==.nil then do
    if rm~kind="REG" then do
      n=self~registerNumber(rm); modrm=d2c(192+regField*8+n//8); rex=rex+n%8
    end
    else do
      a=self~addressBytes(rm,regField)
      if a==.nil then return .nil
      modrm=a[1]; rex=rex+a[2]
      if rm~base="RIP" then ripTo=rm~disp
    end
  end
  p=prefix||f~need
  if f~osz=2 then p="66"x||p
  if rex>0 | needRex then do
    if high then do
      self~range("AH, BH, CH and DH cannot be used in an instruction that also needs a REX prefix (64-bit size, R8-R15, SIL, DIL, SPL or BPL)")
      return .nil
    end
    p=p||d2c(64+rex)
  end
  b=p||code||modrm
  if ripTo\=="" then do
    if ripTo=="?" then d=0
    else d=ripTo-(self~here+b~length+f~imm)
    if abs(d)>2147483647 then do
      self~range("the address is" d "bytes away, too far for 32 bits")
      return .nil
    end
    b=b~left(b~length-4)||d2c(d,4)~reverse
  end
  if relTo\=="" then do
    n=f~rel
    if relTo~high & n\=1 then return .nil      /* SHORT was written */
    if relTo~value=="?" then d=0
    else d=relTo~value-(self~here+b~length+n)
    if d<-(pow256(n)%2) | d>=pow256(n)%2 then do
      self~range("the target is" d "bytes away, too far for" n*8 "bits")
      return .nil
    end
    return b||d2c(d,n)~reverse
  end
  return b||imm
::method registerNumber private
  use arg o
  if o~size=16 then return o~reg~substr(4)
  if o~high then return pos(o~reg~substr(2,1),"ACDB")+3
  return x86Registers()~index(o~reg)-1
::method addressBytes private              /* array(ModRM SIB displacement, REX bits) */
  use arg o,regField
  names=x86Registers()
  d=o~disp
  if o~base="RIP" then return .array~of(d2c(regField*8+5)"00000000"x,0)
  unknown=(d=="?")
  if unknown then d=0
  if d<-2147483648 | d>2147483647 then do
    self~range("the displacement" d "does not fit in 32 bits","Load the address into a register with MOV first.")
    return .nil
  end
  b=-1; x=-1
  if o~base\=="" then b=names~index(o~base)-1
  if o~index\=="" then x=names~index(o~index)-1
  rex=(b>7)+2*(x>7)
  scale=wordpos(o~scale,"1 2 4 8")-1
  if b<0 then do
    if x<0 then x=4
    return .array~of(d2c(regField*8+4)||d2c(scale*64+x//8*8+5)||d2c(d,4)~reverse,rex)
  end
  select
    when unknown then mod=2
    when d=0 & b//8\=5 then mod=0
    when d>=-128 & d<=127 then mod=1
    otherwise mod=2
  end
  t=""
  if mod=1 then t=d2c(d,1)
  if mod=2 then t=d2c(d,4)~reverse
  if x<0 & b//8\=4 then return .array~of(d2c(mod*64+regField*8+b//8)||t,rex)
  if x<0 then x=4
  return .array~of(d2c(mod*64+regField*8+4)||d2c(scale*64+x//8*8+b//8)||t,rex)
::method build
  use arg program
  self~layoutSegments(program,.true)
  do n over .array~of("_start","main","start")
    if program~symbols[n]\==.nil then do
      program~entry=program~symbols[n]; program~entryName=n
      return
    end
  end
  do l over program~listing
    if l~isCode then do
      program~entry=l~address
      return
    end
  end
  call fault "NO_CODE","there is no instruction in this program"
