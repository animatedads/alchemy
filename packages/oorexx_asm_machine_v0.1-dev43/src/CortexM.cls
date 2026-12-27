/* CortexM.cls - the ARM Cortex-M3 (ARMv7-M, Thumb-2) as a CPU module: instructions, IT blocks, two stacks, exceptions.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * What the maker of a chip puts around the core is in a .soc file, CortexParts.cls (interrupt controller and system timer, the same on
 * every Cortex-M) and the parts of the maker.  Clocks follow the Technical Reference Manual DDI 0337 without wait states: a taken
 * branch counts 3, a load 2.  They repeat exactly and are close to the real chip, not equal to it.
 * State: R0 to R12, SP the stack in use, LR, OTHERSP the other stack, IT the rest of an IT block, IPSR the exception being handled. */
::requires "AsmPlain.cls"
::requires "Stm32Parts.cls"
::options digits 45

::class CortexM public subclass AsmPlainCpu
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-24"
::attribute file get
::attribute soc
::attribute formTable get
::method init
  expose table file soc itCache itVersion formTable
  use arg set,file
  set~chip=file~chip; soc=.nil
  self~init:super(file~title,set,32)
  table=.array~new(256); do i=1 to 256; table[i]=.array~new; end
  all=.array~new; formTable=.directory~new
  do p over set~instructions; formTable[p~mnemonic]=p~forms; do f over p~forms
    bits=f~encoding~space(0); n=bits~length; free=0
    do i=1 to n; if pos(bits~subchar(i),"01")=0 then free=free+1; end
    f~chip=.array~of(.BitPattern~fromLetters(bits),n,f~sizes[1],f~operands)
    all~append((n-free)~right(2,"0")||all~items~right(4,"0")); formTable[all~items]=f
  end; end
  do k over all~sort~makearray
    f=formTable[k~substr(3)+1]; bits=f~encoding~space(0)~left(8); free=0
    do i=1 to 8; if pos(bits~subchar(i),"01")=0 then free=free+1; end
    do v=0 to 2**free-1                       /* the most specific pattern ends up first */
      b=x2b(d2x(v,2))~right(free,"0"); if free=0 then b=""; t=""
      do i=1 to 8; c=bits~subchar(i); if pos(c,"01")=0 then do; c=b~left(1); b=b~substr(2); end; t=t||c; end
      table[x2d(b2x(t))+1]~insert(f,.nil)
    end
  end
  itCache=.directory~new; itVersion=-1
  self~powerUp
::method registerNames
  return "R0 R1 R2 R3 R4 R5 R6 R7 R8 R9 R10 R11 R12 SP LR"~makearray(" ")
::method registerSize
  return 4
::method stackPointer
  return "SP"
::method preserved
  return "R4 R5 R6 R7 R8 R9 R10 R11"~makearray(" ")
::method resultValue
  r=self~register("R0")
  if r[2]\=="1111" then return .nil
  return signed(r[1],4)
::method parseRegister
  use arg t
  t=t~upper~strip
  if t="R13" then t="SP"; if t="R14" then t="LR"; if t="IP" then t="R12"; if t="FP" then t="R11"; if t="SL" then t="R10"; if t="SB" then t="R9"
  if self~registerNames~hasItem(t) then return .array~of(t,4,.false)
  return .nil
::method placeName
  expose file
  use arg space,a
  r=file~at(a); if r==.nil then return ""
  return r~name
::method powerUp private
  self~clearRegisters
  do f over self~flagNames; self~set(f,0); end
  self~set("CYCLES",0); self~set("IT",0); self~set("IPSR",0); self~set("PRIMASK",0); self~set("FAULTMASK",0); self~set("BASEPRI",0)
  self~set("CONTROL",0); self~set("OTHERSP",""); self~set("EXCL",""); self~set("SWITCHED",0); self~set("Q",0)
::method reset
  use arg entry,stackTop,returnAddress
  self~powerUp
  self~put("SP",stackTop-stackTop//4)
  self~set("PC",entry-entry//2)
  if returnAddress\=="" then do; self~put("LR",returnAddress+1); self~enter(returnAddress); end
  else self~put("LR",x2d("FFFFFFFF"))

/* ---- decoding ---- */
::method instructionAt                     /* inside an IT block the same bytes read differently */
  expose itCache itVersion
  use arg address
  it=self~at("IT")
  if it=0 then return self~instructionAt:super(address)
  if self~memory~codeVersion\==itVersion then do; itCache~empty; itVersion=self~memory~codeVersion; end
  k=address it
  if itCache[k]==.nil then itCache[k]=self~decode(address)
  return itCache[k]
::method decode
  expose table
  use arg address
  raw=self~memory~fetchCode(address,4)
  if raw~length<2 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  w=raw~substr(2,1)raw~left(1); long=(c2d(w~left(1))>=232)          /* 11101, 11110 and 11111 begin a long one */
  if long then do
    if raw~length<4 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
    w=w||raw~substr(4,1)raw~substr(3,1)
  end
  do f over table[c2d(w~left(1))+1]
    p=f~chip[1]
    if p~size\=8*w~length then iterate
    if \p~fits(w) then iterate
    d=p~all(x2b(c2x(w)))
    if d["q"]\==.nil then if d["q"]\=d["m"] then iterate
    m=f~instruction~mnemonic
    if m="B" & d["c"]\==.nil then if d["c"]>13 then iterate
    if d["n"]==15 then if wordpos(m,"LDR LDRB LDRH LDRSB LDRSH STR STRB STRH STRD")>0 then if f~operandText~pos("[PC")=0 then iterate
    if m="SSAT" | m="USAT" then if d["y"]=1 & d["i"]=0 then iterate         /* that is SSAT16 of the Cortex-M4 */
    if m="MOV" & f~chip[3]=="o" & self~at("IT")>0 then iterate       /* LSL by 0 there; it moves without flags */
    odd=undefined(m,d); if odd\=="" then call fault "UNDEFINED_RESULT",m odd
    i=.AsmInstruction~new(address); i~form=f; i~length=w~length; i~bytes=raw~left(i~length); i~mnemonic=m
    i~size=f~chip[3]; i~op="OP_"m
    self~operandsFor(i,d,address)
    return i
  end
  call fault "ILLEGAL_INSTRUCTION","the code" c2x(w) "is not in the published instruction set of the Cortex-M3",self~otherChip(w)
::method otherChip private
  use arg w
  if w~length=4 then if wordpos(c2x(w~left(1)),"EE EC ED FE FC FD")>0 then return "It is a floating-point or coprocessor instruction. Compile with -mcpu=cortex-m3 -mfloat-abi=soft."
  if w~length=4 then if c2x(w~left(1))="FA" | c2x(w~left(1))="FB" then return "It may be a DSP instruction of a Cortex-M4. Compile with -mcpu=cortex-m3."
  return ""
::method regName private
  use arg n
  if n<13 then return "r"n
  return "sp lr pc"~word(n-12)
::method operandsFor private               /* i~operands: arrays that say what each operand is; i~rep: the fields */
  use arg i,d,address
  t=""; o_=.array~new; pc=address+4
  do o over i~form~operands
    if o~left(1)=="[" then do
      parse var o "[" b "]"
      select
        when b=="Rn;PUW" | b=="Rn;PUW*4" then do
          v=d["i"]; if b=="Rn;PUW*4" then v=4*v
          if d["U"]=0 then v=-v
          x=.array~of("A",d["n"],v,d["P"],d["W"])
          if d["P"]=0 then t_="["self~regName(d["n"])"], #"v
          else if v=0 & \d["W"] then t_="["self~regName(d["n"])"]"
          else t_="["self~regName(d["n"])", #"v"]"copies("!",d["W"])
        end
        when b=="PC;U" then do; v=d["i"]; if d["U"]=0 then v=-v; x=.array~of("L",pc-pc//4+v); t_=self~nameOf(x[2]); end
        when b~left(2)=="PC" then do; v=d["i"]*(1+3*(b~pos("*4")>0)); if b~pos("-")>0 then v=-v; x=.array~of("L",pc-pc//4+v); t_=self~nameOf(x[2]); end
        when b~pos("Rm")>0 then do
          u=0; if d["u"]\==.nil then u=d["u"]; if b=="Rn+Rm<1" then u=1
          x=.array~of("X",d["n"],d["m"],u); t_="["self~regName(d["n"])", "self~regName(d["m"])copies(", lsl #"u,u>0)"]"
        end
        otherwise do
          n=d["n"]; if b~left(2)=="SP" then n=13
          v=0; if d["i"]\==.nil then v=d["i"]*word("1 2 4",1+(b~pos("*2")>0)+2*(b~pos("*4")>0))
          x=.array~of("A",n,v,1,0); t_="["self~regName(n)copies(", #"v,v>0)"]"
        end
      end
    end
    else select case o
      when "Rd","Rn","Rm","Rt","Ra","Rx" then do; x=.array~of("R",d[o~right(1)]); t_=self~regName(x[2]); end
      when "Rl","Rh" then do; x=.array~of("R",d[o~right(1)]); t_=self~regName(x[2]); end
      when "=d" then do; x=.array~of("R",d["d"]); t_=""; if i~mnemonic="MUL" then t_=self~regName(d["d"]); end
      when "SP" then do; x=.array~of("R",13); t_="sp"; end
      when "Rm<>" then do
        a=d["i"]; y=d["y"]; if a=0 & (y=1 | y=2) then a=32
        if y=3 & a=0 then do; y=4; a=1; end
        x=.array~of("S",d["m"],y,a); t_=self~regName(d["m"])
        if y=4 then t_=t_", rrx"; else if a>0 then t_=t_"," word("lsl lsr asr ror",y+1) "#"a
      end
      when "Rm>r" then do; x=.array~of("T",d["m"],8*d["r"]); t_=self~regName(d["m"])copies(", ror #"8*d["r"],d["r"]>0); end
      when "Rn<y" then do
        a=d["i"]; y=2*d["y"]
        x=.array~of("S",d["n"],y,a); t_=self~regName(d["n"]); if a>0 then t_=t_"," word("lsl lsr asr",y+1) "#"a
      end
      when "#M" then do; x=modified(d["i"]); t_="#"||x[2]; end
      when "#W" then do; x=.array~of("C",d["f"]*4096+d["e"]*2048+d["i"],""); t_="#"||x[2]; end
      when "#i" then do; x=.array~of("C",d["i"],""); t_="#"||x[2]; end
      when "#i*4" then do; x=.array~of("C",4*d["i"],""); t_="#"||x[2]; end
      when "#i0" then do; v=d["i"]; if v=0 then v=32; x=.array~of("C",v,""); t_="#"v; end
      when "#0" then do; x=.array~of("C",0,""); t_="#0"; end
      when "#w" then do; x=.array~of("C",d["w"],""); t_="#"d["w"]; end
      when "#w+1" then do; x=.array~of("C",d["w"]+1,""); t_="#"d["w"]+1; end
      when "#w-i" then do; x=.array~of("C",d["w"]-d["i"]+1,""); t_="#"||x[2]; end
      when "@c8","@11","@c20","@24","@6" then do
        select case o
          when "@c8" then v=signed(d["K"]*256,2)%256*2
          when "@11" then do; v=d["K"]; if v>1023 then v=v-2048; v=2*v; end
          when "@6" then v=2*d["K"]
          when "@c20" then v=2*(d["K"]+131072*d["u"]+262144*d["v"]-524288*d["z"])
          otherwise do; a=1-(d["u"]\=d["z"]); b=1-(d["v"]\=d["z"]); v=2*(d["K"]+2097152*b+4194304*a-8388608*d["z"]); end
        end
        x=.array~of("L",wrap(pc+v,4)); t_=self~nameOf(x[2])
      end
      when "Rn!","Rn!W" then do
        w=1; if o=="Rn!W" then w=d["W"]; else if i~mnemonic="LDM" then if d["L"]%2**d["n"]//2=1 then w=0
        x=.array~of("R",d["n"],w); t_=self~regName(d["n"])copies("!",w)
      end
      when "{L}","{L;LR}","{L;PC}" then do
        v=d["L"]; if d["R"]=1 then v=v+16384*(1+(o=="{L;PC}"))
        x=.array~of("G",v); t_="{"self~listText(v)"}"
      end
      when "c:M" then do; x=.array~of("I",d["c"],d["M"]); t_=condName(d["c"]); end
      when "special" then do; x=.array~of("Z",d["i"]); t_=specialName(d["i"]); end
      when "barrier" then do; x=.array~of("Z",d["i"]); t_="sy"; end
      when "IF" then do; x=.array~of("Z",d["i"],d["f"]); t_=copies("i",d["i"])copies("f",d["f"]); end
      otherwise call fault "BAD_INSTRUCTION_SET","the operand" o "is unknown"
    end
    o_~append(x)
    if t_\=="" then do; if t\=="" then t=t","; t=t t_; end
  end
  i~operands=o_; i~rep=d; m=i~mnemonic~lower; it=self~at("IT")
  s=""; if i~size=="s" then s=copies("s",d["S"]); else if i~size=="i" | i~size=="o" then if it=0 then s="s"
  if i~mnemonic="IT" then do; c=d["c"]; k=d["M"]; do n=3 to 0 by -1; if k//2**n=0 then leave; m=m||word("e t",1+(k%2**n//2=c//2)); end; end
  if it>0 then s=s||condName(it%16)
  if i~mnemonic="B" & d["c"]\==.nil then s=condName(d["c"])
  i~text=(m||s t~strip)~strip
::method listText private
  use arg v
  t=""; n=0
  do while n<16
    if v%2**n//2=0 then do; n=n+1; iterate; end
    e=n; do while e<12; if v%2**(e+1)//2=0 then leave; e=e+1; end
    if t\=="" then t=t", "
    if e>n+1 then t=t||self~regName(n)"-"self~regName(e); else do; e=n; t=t||self~regName(n); end
    n=e+1
  end
  return t

/* ---- running ---- */
::method execute
  use arg i
  self~set("PC",i~address+i~length); self~set("CYCLES",self~at("CYCLES")+1)
  it=self~at("IT")
  if it>0 & i~op\=="OP_INTERRUPT" then do
    if it//8=0 then self~set("IT",0); else self~set("IT",it%32*32+it*2//32)
    if \self~condition(it%16) then return
    self~kept_it=.true
  end
  else self~kept_it=.false
  .message~new(self,i~op,"A",.array~of(i~operands,i~rep,i))~send
::attribute kept_it                        /* this instruction stands in an IT block */
::method slower private
  use arg n
  self~set("CYCLES",self~at("CYCLES")+n)
::method condition private
  use arg c
  n=self~at("N"); z=self~at("Z"); k=self~at("C"); v=self~at("V")
  select case c%2
    when 0 then r=z
    when 1 then r=k
    when 2 then r=n
    when 3 then r=v
    when 4 then r=(k=1 & z=0)
    when 5 then r=(n=v)
    when 6 then r=(n=v & z=0)
    otherwise return .true
  end
  if c//2 then r=1-r
  return r=1
::method setsFlags private
  use arg d,i
  select case i~size
    when "s" then return d["S"]=1
    when "i" then return \self~kept_it
    when "-" then return .false
    otherwise return .true
  end
::method nameR private
  use arg n
  if n<13 then return "R"n
  return "SP LR"~word(n-12)
::method r                                 /* a register something is computed from */
  use arg n
  if n=15 then call fault "UNDEFINED_RESULT","uses PC where the manual leaves the result undefined"
  return self~need(self~nameR(n))
::method valueAhead private                /* PC as an operand: this instruction + 4 */
  use arg i
  return i~address+4
::method w private                         /* write a register */
  use arg n,v,k="1111"
  if n=13 then v=v-v//4
  self~put(self~nameR(n),v,k)
::method copied private                    /* moved, not computed: a value may be missing */
  use arg n
  return self~copy(self~nameR(n))
::method logicFlags private
  use arg r,c
  self~set("N",r>=2147483648); self~set("Z",r=0); if c\=="" then self~set("C",c)
::method second private                    /* value of the last operand; the carry it leaves is in self~sc */
  use arg x,i
  self~sc=""
  select case x[1]
    when "C" then do; self~sc=x[3]; return x[2]; end
    when "R" then do; if x[2]=15 then return self~valueAhead(i); return self~r(x[2]); end
    when "S" then return self~shift(self~r(x[2]),x[3],x[4])
    otherwise return turned(self~r(x[2]),x[3])
  end
::attribute sc
::method shift private                     /* kind 0 LSL 1 LSR 2 ASR 3 ROR 4 RRX */
  use arg v,y,a
  if y=4 then do; c=self~at("C"); self~sc=v//2; return v%2+2147483648*c; end
  if a=0 then do; self~sc=""; return v; end
  select case y
    when 0 then do
      if a>32 then do; self~sc=0; return 0; end
      self~sc=v%2**(32-a)//2; return v*2**a//4294967296
    end
    when 1 then do; if a>32 then do; self~sc=0; return 0; end; self~sc=v%2**(a-1)//2; return v%2**a; end
    when 2 then do
      top=v%2147483648
      if a>31 then do; self~sc=top; return top*4294967295; end
      self~sc=v%2**(a-1)//2; r=v%2**a; if top then r=r+4294967296-2**(32-a)
      return r
    end
    otherwise do; r=turned(v,a//32); self~sc=r%2147483648; return r; end
  end
::method adds private                      /* a + b + carry in, with flags when asked */
  use arg a,b,c,flags
  t=a+b+c; r=t//4294967296
  if flags then do
    self~set("N",r>=2147483648); self~set("Z",r=0); self~set("C",t>4294967295)
    x=a>=2147483648; self~set("V",x=(b>=2147483648) & x\=(r>=2147483648))
  end
  return r
::method first private                     /* the register before the second operand; PC reads aligned there */
  use arg x,i
  if x[2]=15 then do; a=i~address+4; return a-a//4; end
  return self~r(x[2])
::method result private                    /* into a register; into PC it is a jump */
  use arg n,v
  if n=15 then do; self~slower(2); self~set("PC",v-v//2); return; end
  self~w(n,v)
::method op_add; use arg o,d,i; f=self~setsFlags(d,i); a=o[2]; if a[2]=15 & i~length=2 then x=self~valueAhead(i); else x=self~first(a,i); self~result(o[1][2],self~adds(x,self~second(o[3],i),0,f))
::method op_adc; use arg o,d,i; f=self~setsFlags(d,i); self~result(o[1][2],self~adds(self~r(o[2][2]),self~second(o[3],i),self~at("C"),f))
::method op_sub
  use arg o,d,i
  f=self~setsFlags(d,i)
  if o[3][1]=="R" then if o[3][2]=o[2][2] then do; self~result(o[1][2],self~adds(0,4294967295,1,f)); return; end
  self~result(o[1][2],self~adds(self~first(o[2],i),4294967295-self~second(o[3],i),1,f))
::method op_sbc; use arg o,d,i; f=self~setsFlags(d,i); self~result(o[1][2],self~adds(self~r(o[2][2]),4294967295-self~second(o[3],i),self~at("C"),f))
::method op_rsb; use arg o,d,i; f=self~setsFlags(d,i); a=self~r(o[2][2]); self~result(o[1][2],self~adds(4294967295-a,self~second(o[3],i),1,f))
::method op_cmp; use arg o,d,i; self~adds(self~r(o[1][2]),4294967295-self~second(o[2],i),1,.true)
::method op_cmn; use arg o,d,i; self~adds(self~r(o[1][2]),self~second(o[2],i),0,.true)
::method bitwise private
  use arg o,d,i,kind
  b=self~second(o[3],i); c=self~sc
  if kind=="bic" & b=4294967295 | kind=="and" & b=0 then r=0
  else if kind=="orr" & b=4294967295 then r=b
  else if kind=="eor" & o[3][1]=="R" & o[3][2]=o[2][2] then r=0
  else do
    a=self~r(o[2][2])
    select case kind
      when "and" then r=band(a,b,4)
      when "orr" then r=bor(a,b,4)
      when "eor" then r=bxor(a,b,4)
      when "bic" then r=band(a,4294967295-b,4)
      otherwise r=bor(a,4294967295-b,4)
    end
  end
  if self~setsFlags(d,i) then self~logicFlags(r,c)
  self~w(o[1][2],r)
::method op_and; use arg o,d,i; self~bitwise(o,d,i,"and")
::method op_orr; use arg o,d,i; self~bitwise(o,d,i,"orr")
::method op_eor
  use arg o,d,i
  if o[3][1]=="R" then if o[3][2]=o[2][2] then do; if self~setsFlags(d,i) then self~logicFlags(0,""); self~w(o[1][2],0); return; end
  self~bitwise(o,d,i,"eor")
::method op_bic; use arg o,d,i; self~bitwise(o,d,i,"bic")
::method op_orn; use arg o,d,i; self~bitwise(o,d,i,"orn")
::method op_tst; use arg o,d,i; b=self~second(o[2],i); c=self~sc; self~logicFlags(band(self~r(o[1][2]),b,4),c)
::method op_teq; use arg o,d,i; b=self~second(o[2],i); c=self~sc; self~logicFlags(bxor(self~r(o[1][2]),b,4),c)
::method op_mov
  use arg o,d,i
  if o[2][1]=="R" then do
    n=o[2][2]; to=o[1][2]
    if to=15 then do; v=self~r(n); self~slower(2); self~jumpedBack(v-v//2); self~set("PC",v-v//2); return; end
    if n=15 then do; self~w(to,self~valueAhead(i)); return; end
    v=self~copied(n); k=self~kx
    if self~setsFlags(d,i) then do; if k\=="1111" then self~uninitialised(self~nameR(n)); self~logicFlags(v,""); end
    self~w(to,v,k)
    return
  end
  v=self~second(o[2],i); if self~setsFlags(d,i) then self~logicFlags(v,self~sc)
  self~w(o[1][2],v)
::method op_movw; use arg o; self~w(o[1][2],o[2][2])
::method op_movt
  use arg o
  v=self~copied(o[1][2]); k=self~kx
  self~w(o[1][2],v//65536+65536*o[2][2],k~left(2)"11")
::method op_mvn; use arg o,d,i; v=4294967295-self~second(o[2],i); if self~setsFlags(d,i) then self~logicFlags(v,self~sc); self~w(o[1][2],v)
::method shifts private
  use arg o,d,i,y
  v=self~r(o[2][2])
  if o[3][1]=="C" then a=o[3][2]; else a=self~r(o[3][2])//256
  self~sc=""; r=self~shift(v,y,a)
  if self~setsFlags(d,i) then self~logicFlags(r,self~sc)
  self~w(o[1][2],r)
::method op_lsl; use arg o,d,i; self~shifts(o,d,i,0)
::method op_lsr; use arg o,d,i; self~shifts(o,d,i,1)
::method op_asr; use arg o,d,i; self~shifts(o,d,i,2)
::method op_ror; use arg o,d,i; self~shifts(o,d,i,3)
::method op_rrx; use arg o,d,i; r=self~shift(self~r(o[2][2]),4,1); if self~setsFlags(d,i) then self~logicFlags(r,self~sc); self~w(o[1][2],r)
::method op_adr; use arg o; self~w(o[1][2],o[2][2])
::method op_mul; use arg o,d,i; r=self~r(o[2][2])*self~r(o[3][2])//4294967296; if self~setsFlags(d,i) then self~logicFlags(r,""); self~w(o[1][2],r)
::method op_mla; use arg o; self~slower(1); self~w(o[1][2],(self~r(o[4][2])+self~r(o[2][2])*self~r(o[3][2]))//4294967296)
::method op_mls; use arg o; self~slower(1); self~w(o[1][2],wrap(self~r(o[4][2])-self~r(o[2][2])*self~r(o[3][2]),4))
::method long private
  use arg o,v
  if o[1][2]=o[2][2] then call fault "UNDEFINED_RESULT","writes both halves into" self~nameR(o[1][2])
  v=wrap(v,8); self~w(o[1][2],v//4294967296); self~w(o[2][2],v%4294967296)
::method op_umull; use arg o; self~slower(3); self~long(o,self~r(o[3][2])*self~r(o[4][2]))
::method op_smull; use arg o; self~slower(3); self~long(o,signed(self~r(o[3][2]),4)*signed(self~r(o[4][2]),4))
::method op_umlal; use arg o; self~slower(4); self~long(o,self~r(o[1][2])+4294967296*self~r(o[2][2])+self~r(o[3][2])*self~r(o[4][2]))
::method op_smlal; use arg o; self~slower(4); self~long(o,self~r(o[1][2])+4294967296*self~r(o[2][2])+signed(self~r(o[3][2]),4)*signed(self~r(o[4][2]),4))
::method divided private
  use arg o,a,b
  if b=0 then do
    if self~trapsDivision then call fault "DIVIDE_BY_ZERO","divides by zero, and the program asked to be stopped then (DIV_0_TRP)"
    self~machine~note("DIVIDE_BY_ZERO","divides by zero. This chip gives 0 and goes on."); self~w(o[1][2],0); return
  end
  q=a%b; self~slower(1+min(11,(1+d2x(abs(q))~length)))
  self~w(o[1][2],wrap(q,4))
::method trapsDivision private
  expose soc
  if soc==.nil then return .false
  v=soc~at("SCB_CCR"); if v==.nil then return .false
  return v%16//2=1
::method op_sdiv; use arg o; self~divided(o,signed(self~r(o[2][2]),4),signed(self~r(o[3][2]),4))
::method op_udiv; use arg o; self~divided(o,self~r(o[2][2]),self~r(o[3][2]))
::method op_clz; use arg o; b=x2b(d2x(self~r(o[2][2]),8)); p=b~pos("1"); if p=0 then p=33; self~w(o[1][2],p-1)
::method op_rbit; use arg o; self~w(o[1][2],x2d(b2x(x2b(d2x(self~r(o[2][2]),8))~reverse)))
::method op_rev; use arg o; self~w(o[1][2],c2d(d2c(self~r(o[2][2]),4)~reverse))
::method op_rev16; use arg o; v=d2c(self~r(o[2][2]),4); self~w(o[1][2],c2d(v~left(2)~reverse||v~right(2)~reverse))
::method op_revsh; use arg o; v=d2c(self~r(o[2][2]),4); self~w(o[1][2],wrap(signed(c2d(v~right(2)~reverse),2),4))
::method extend private
  use arg o,n,signs
  if o[2][1]=="R" then a=0; else a=o[2][3]
  if a=0 then do                             /* only the low bytes need a value */
    v=self~copied(o[2][2]); if self~kx~left(n)~pos("0")>0 then self~uninitialised(self~nameR(o[2][2]))
  end
  else v=turned(self~r(o[2][2]),a)
  v=v//256**n; if signs then v=wrap(signed(v,n),4)
  self~w(o[1][2],v)
::method op_sxth; use arg o; self~extend(o,2,.true)
::method op_sxtb; use arg o; self~extend(o,1,.true)
::method op_uxth; use arg o; self~extend(o,2,.false)
::method op_uxtb; use arg o; self~extend(o,1,.false)
::method op_ssat
  use arg o,d,i
  v=signed(self~second(o[3],i),4); m=2**(o[2][2]-1); r=max(-m,min(m-1,v)); if r\=v then self~set("Q",1)
  self~w(o[1][2],wrap(r,4))
::method op_usat; use arg o,d,i; v=signed(self~second(o[3],i),4); r=max(0,min(2**o[2][2]-1,v)); if r\=v then self~set("Q",1); self~w(o[1][2],r)
::method op_ubfx; use arg o; self~w(o[1][2],self~r(o[2][2])%2**o[3][2]//2**o[4][2])
::method op_sbfx; use arg o; m=2**o[4][2]; v=self~r(o[2][2])%2**o[3][2]//m; if v>=m/2 then v=v-m; self~w(o[1][2],wrap(v,4))
::method op_bfi
  use arg o
  if o[4][2]<1 then call fault "UNDEFINED_RESULT","puts in a field whose end lies before its start"
  a=self~r(o[1][2]); p=2**o[3][2]; m=2**o[4][2]
  self~w(o[1][2],a-a%p//m*p+self~r(o[2][2])//m*p)
::method op_bfc; use arg o; if o[3][2]<1 then call fault "UNDEFINED_RESULT","clears a field whose end lies before its start"; a=self~r(o[1][2]); p=2**o[2][2]; self~w(o[1][2],a-a%p//2**o[3][2]*p)

/* ---- memory ---- */
::method fetch                             /* n bytes; kx tells which have a value.  Single bits have addresses of their own. */
  expose soc
  use arg a,n
  a=self~real(a)
  if a//n\=0 then self~crooked(a,n)
  b=self~bitBand(a)
  if b\==.nil then do; v=self~load(b[1],1)%2**b[2]//2; self~kx=copies(self~kx,n); return v; end
  return self~load(a,n)
::method keep
  use arg a,n,v,k
  a=self~real(a)
  if a//n\=0 then self~crooked(a,n)
  b=self~bitBand(a)
  if b\==.nil then do
    if k~left(1)=="0" then self~uninitialised("the bit written at" self~machine~where(a))
    w=b[1]-b[1]//4; at=8*(b[1]//4)+b[2]        /* the bus reads and writes the whole word */
    old=self~loadNeeded(w,4); p=2**at
    self~store(w,4,old-old%p//2*p+v//2*p); return
  end
  self~store(a,n,v,k~left(n))
::method real private                      /* address 0 shows the flash */
  expose file
  use arg a
  f=file~value("flashbase")
  if f==.nil then return a
  if a<f then if a<file~value("flash") then return a+f
  return a
::method bitBand private
  use arg a
  if a>=570425344 then if a<603979776 then return .array~of(536870912+(a-570425344)%32,(a-570425344)%4//8)          /* 22000000: RAM */
  if a>=1107296256 then if a<1140850688 then return .array~of(1073741824+(a-1107296256)%32,(a-1107296256)%4//8)     /* 42000000: peripherals */
  return .nil
::method crooked private
  expose soc
  use arg a,n
  if a>=1073741824 then call fault "ADDRESS_ERROR","reaches" n "bytes at" self~machine~where(a)", which is not a multiple of" n", in the peripherals"
  if soc\==.nil then if soc~at("SCB_CCR")\==.nil then if soc~at("SCB_CCR")%8//2=1 then call fault "ADDRESS_ERROR","reaches" n "bytes at" self~machine~where(a)", which is not a multiple of" n", and the program asked to be stopped then (UNALIGN_TRP)"
  self~slower(1)
::method addressOf private                 /* of an operand; writes the base back */
  use arg x,i,later=.false
  select case x[1]
    when "L" then return x[2]
    when "X" then return wrap(self~r(x[2])+self~r(x[3])*2**x[4],4)
    otherwise do
      if x[2]=15 then b=i~address+4-(i~address+4)//4; else b=self~r(x[2])
      a=wrap(b+x[3],4)
      if x[5] then self~back_=.array~of(x[2],a); else self~back_=.nil
      if x[4]=0 then do; self~back_=.array~of(x[2],a); return b; end
      return a
    end
  end
::attribute back_
::method writeBack private
  b=self~back_; if b==.nil then return
  if b[1]=13 then self~stackAt(b[2])
  self~w(b[1],b[2]); self~back_=.nil
::method stackAt private                   /* would the stack grow into the variables? */
  expose soc
  use arg sp
  if soc==.nil then return
  if sp>=soc~variablesEnd+1 | sp<soc~ramStart then return
  if self~at("IPSR")=0 then if self~at("CONTROL")>1 then return      /* a task's own stack lies among the variables */
  if self~at("SWITCHED") then return
  call fault "STACK_OVERFLOW","the stack reaches 0x"d2x(sp)", where the variables of the program are","On the real chip it now silently overwrites them. They end at 0x"d2x(soc~variablesEnd)"."
::method loads private
  use arg o,i,n,signs
  self~back_=.nil; a=self~addressOf(o[2],i); self~slower(1)
  v=self~fetch(a,n); k=self~kx
  if n<4 then do
    if signs then do; if k~right(1)=="0" then self~uninitialised("the" n "byte(s) at" self~machine~where(a)); v=wrap(signed(v,n),4); end
    k=k||copies("1",4-n)
  end
  self~writeBack
  if o[1][2]=15 then do
    if n<4 then call fault "NOT_MODELLED","loads" n "byte(s) into PC"
    if k\=="1111" then self~uninitialised("the address at" self~machine~where(a))
    self~slower(2); self~goes(v,"LDR"); return
  end
  self~w(o[1][2],v,k)
::method op_ldr; use arg o,d,i; self~loads(o,i,4,.false)
::method op_ldrb; use arg o,d,i; self~loads(o,i,1,.false)
::method op_ldrh; use arg o,d,i; self~loads(o,i,2,.false)
::method op_ldrsb; use arg o,d,i; self~loads(o,i,1,.true)
::method op_ldrsh; use arg o,d,i; self~loads(o,i,2,.true)
::method stores private
  use arg o,i,n
  v=self~copied(o[1][2]); k=self~kx; self~back_=.nil
  a=self~addressOf(o[2],i); self~slower(1)
  if o[2][1]=="A" then if o[2][2]=13 then if o[2][5] then self~stackAt(a)
  self~keep(a,n,v//256**n,k); self~writeBack
::method op_str; use arg o,d,i; self~stores(o,i,4)
::method op_strb; use arg o,d,i; self~stores(o,i,1)
::method op_strh; use arg o,d,i; self~stores(o,i,2)
::method pairs private
  use arg a
  a=self~real(a)
  if a//4\=0 then call fault "ADDRESS_ERROR","reaches two words at" self~machine~where(a)", which is not a multiple of 4"
::method op_ldrd
  use arg o,d,i
  self~back_=.nil; a=self~addressOf(o[3],i); self~pairs(a); self~slower(2)
  v=self~fetch(a,4); k=self~kx; u=self~fetch(a+4,4); q=self~kx; self~writeBack; self~w(o[1][2],v,k); self~w(o[2][2],u,q)
::method op_strd
  use arg o,d,i
  self~back_=.nil; a=self~addressOf(o[3],i); self~pairs(a); self~slower(2)
  if o[3][2]=13 & o[3][5] then self~stackAt(a)
  v=self~copied(o[1][2]); self~keep(a,4,v,self~kx); v=self~copied(o[2][2]); self~keep(a+4,4,v,self~kx); self~writeBack
::method exclusive private
  use arg o,i,n
  a=self~addressOf(o[2],i); if a//n\=0 then call fault "ADDRESS_ERROR","watches" self~machine~where(a)", which is not a multiple of" n
  self~slower(1); v=self~fetch(a,n); self~w(o[1][2],v,self~kx||copies("1",4-n)); self~set("EXCL",a)
::method op_ldrex; use arg o,d,i; self~exclusive(o,i,4)
::method op_ldrexb; use arg o,d,i; self~exclusive(o,i,1)
::method op_ldrexh; use arg o,d,i; self~exclusive(o,i,2)
::method conditionally private
  use arg o,i,n
  a=self~addressOf(o[3],i); self~slower(1)
  if a//n\=0 then call fault "ADDRESS_ERROR","writes to" self~machine~where(a)", which is not a multiple of" n
  if self~at("EXCL")\==a then r=1
  else do; v=self~copied(o[2][2]); self~keep(a,n,v//256**n,self~kx); r=0; end
  self~set("EXCL",""); self~w(o[1][2],r)
::method op_strex; use arg o,d,i; self~conditionally(o,i,4)
::method op_strexb; use arg o,d,i; self~conditionally(o,i,1)
::method op_strexh; use arg o,d,i; self~conditionally(o,i,2)
::method op_clrex; self~set("EXCL","")
::method many private                      /* from address a upwards; list has R0 lowest */
  use arg base,down,write,back,list,loading,what
  n=x2b(d2x(list,4))~countstr("1")
  if n=0 then call fault "UNDEFINED_RESULT","names no register"
  b=self~r(base); a=b; if down then a=wrap(b-4*n,4)
  self~pairs(a); self~slower(n)
  to=.nil
  if \loading then do
    if base=13 & back then self~stackAt(a)
    do k=0 to 15; if list%2**k//2=0 then iterate
      if k=base & back then if list//2**k>0 then call fault "UNDEFINED_RESULT","stores" self~nameR(k)", which is also the base that is written back, and not first"
      v=self~copied(k); self~keep(a,4,v,self~kx); a=a+4
    end
  end
  else do k=0 to 15; if list%2**k//2=0 then iterate
    v=self~fetch(a,4); m=self~kx
    if k=15 then do; if m\=="1111" then self~uninitialised("the address at" self~machine~where(a)); to=v; end
    else self~w(k,v,m)
    a=a+4
  end
  if back then do; e=b+4*n; if down then e=b-4*n; self~w(base,wrap(e,4)); end
  if to\==.nil then do; self~slower(2); self~goes(to,what); end
::method op_ldm; use arg o; self~many(o[1][2],.false,.false,o[1][3],o[2][2],.true,"LDM")
::method op_ldmdb; use arg o; self~many(o[1][2],.true,.false,o[1][3],o[2][2],.true,"LDMDB")
::method op_stm; use arg o; self~many(o[1][2],.false,.true,o[1][3],o[2][2],.false)
::method op_stmdb; use arg o; self~many(o[1][2],.true,.true,o[1][3],o[2][2],.false)
::method op_push; use arg o; self~many(13,.true,.true,.true,o[1][2],.false)
::method op_pop; use arg o; self~many(13,.false,.false,.true,o[1][2],.true,"POP")

/* ---- going elsewhere ---- */
::method goes private                      /* a jump through a register or memory; bit 0 must be 1 */
  expose soc
  use arg a,what
  if a>=4026531840 then if self~at("IPSR")>0 then do; self~exceptionReturn(a); return; end
  if a//2=0 then call fault "BAD_STATE_BIT",what "goes to" self~machine~where(a)", an even address: that means ARM code, and this chip has only Thumb","Function addresses are odd. In assembly put .thumb_func before the label."
  if what=="POP" | what=="LDM" | what=="BX" then if self~checkAbi then if self~at("SWITCHED")=0 then self~leave(a-1,what)
  else self~jumpedBack(a-1)
  self~set("PC",a-1)
::method leave                             /* a program that began at the reset has nobody to return to */
  use arg found,what
  f=self~at("FRAMES")
  if f==.nil then return
  if f~line=-1 then return                    /* the call belongs to another stack */
  self~leave:super(found,what)
::method op_b
  use arg o,d,i
  if d["c"]\==.nil then if \self~condition(d["c"]) then return
  self~slower(2); self~set("PC",o[1][2])
  if o[1][2]=i~address then self~waits(i~address)
::method waits private                     /* a jump to itself: only an interrupt can end this */
  expose soc
  use arg at
  if soc==.nil then return
  t=.nil; if soc~couldInterrupt then t=soc~untilWake(0)
  if t==.nil then do; self~environment~set("EXIT",0); return; end
  if t>0 then self~slower((t+2)%3*3)
::method op_bl
  use arg o,d,i
  self~slower(2); back=self~pc; self~w(14,back+1); self~enter(back); self~set("PC",o[1][2])
::method op_bx
  use arg o
  self~slower(2); n=o[1][2]; v=self~r(n)
  if n=14 then self~goes(v,"BX"); else self~goes(v,"BX r"n)
::method op_blx
  use arg o
  self~slower(2); v=self~r(o[1][2]); back=self~pc
  if v//2=0 then call fault "BAD_STATE_BIT","BLX goes to" self~machine~where(v)", an even address: that means ARM code, and this chip has only Thumb","Is that a function pointer that was never set?"
  self~w(14,back+1); self~enter(back); self~set("PC",v-1)
::method op_cbz; use arg o; if self~r(o[1][2])=0 then do; self~slower(2); self~set("PC",o[2][2]); end
::method op_cbnz; use arg o; if self~r(o[1][2])\=0 then do; self~slower(2); self~set("PC",o[2][2]); end
::method table private
  use arg o,i,n
  if o[1][2]=15 then b=i~address+4; else b=self~r(o[1][2])
  v=self~fetch(b+self~r(o[1][3])*n,n); if self~kx~pos("0")>0 then self~uninitialised("the entry of the branch table")
  self~slower(3); self~set("PC",i~address+4+2*v)
::method op_tbb; use arg o,d,i; self~table(o,i,1)
::method op_tbh; use arg o,d,i; self~table(o,i,2)
::method op_it; use arg o; self~set("IT",o[1][2]*16+o[1][3])
::method op_nop; return
::method op_yield; return
::method op_dmb; return
::method op_dsb; return
::method op_isb; return
::method op_sev; self~set("EVENT",1)
::method op_wfe
  expose soc
  if self~at("EVENT")\==1 then do
    if soc==.nil then call fault "NOT_MODELLED","waits for an event, and there are no peripherals here"
    t=soc~untilWake(soc~depth,"WFE")
    if t==.nil then do; self~environment~set("EXIT",0); return; end
    if t>0 then self~slower(t)
  end
  self~set("EVENT",0)
::method op_wfi
  expose soc
  if soc==.nil then call fault "NOT_MODELLED","waits for an interrupt, and there are no peripherals here"
  t=soc~untilWake(soc~depth,"WFI")
  if t==.nil then do; self~environment~set("EXIT",0); return; end        /* nothing can wake it any more */
  if t>0 then self~slower(t)
::method op_cpsie; use arg o; self~masks(o[1],0)
::method op_cpsid; use arg o; self~masks(o[1],1)
::method masks private
  expose soc
  use arg x,v
  if self~at("IPSR")=0 & self~at("CONTROL")//2=1 then return           /* an unprivileged program is ignored */
  if x[2] then self~set("PRIMASK",v)
  if x[3] then self~set("FAULTMASK",v)
  if soc\==.nil then soc~prioritiesMoved
::method apsr
  return 2147483648*self~at("N")+1073741824*self~at("Z")+536870912*self~at("C")+268435456*self~at("V")+134217728*self~at("Q")
::method op_mrs
  use arg o
  self~slower(1)
  select case specialName(o[2][2])
    when "apsr" then v=self~apsr
    when "ipsr" then v=self~at("IPSR")
    when "epsr" then v=0
    when "iapsr","xpsr" then v=self~apsr+self~at("IPSR")
    when "msp" then do; if self~onProcess then v=self~other("the main stack pointer"); else v=self~r(13); end
    when "psp" then do; if self~onProcess then v=self~r(13); else v=self~other("the process stack pointer"); end
    when "primask" then v=self~at("PRIMASK")
    when "basepri","basepri_max" then v=self~at("BASEPRI")
    when "faultmask" then v=self~at("FAULTMASK")
    when "control" then v=self~at("CONTROL")
    otherwise call fault "NOT_ON_THIS_CHIP","reads the special register" o[2][2]
  end
  self~w(o[1][2],v)
::method other private
  use arg what
  if self~at("OTHERSP")=="" then self~uninitialised(what)
  return self~at("OTHERSP")
::method onProcess private                 /* which stack is SP now? */
  return self~at("IPSR")=0 & self~at("CONTROL")%2=1
::method op_msr
  expose soc
  use arg o
  v=self~r(o[2][2]); n=specialName(o[1][2]); self~slower(1)
  if n=="apsr" | n=="iapsr" | n=="xpsr" then do
    self~set("N",v%2147483648); self~set("Z",v%1073741824//2); self~set("C",v%536870912//2); self~set("V",v%268435456//2); self~set("Q",v%134217728//2); return
  end
  if self~at("IPSR")=0 & self~at("CONTROL")//2=1 then return
  select case n
    when "msp" then do; if self~onProcess then self~set("OTHERSP",v-v//4); else self~w(13,v); end
    when "psp" then do; if self~onProcess then self~w(13,v); else self~set("OTHERSP",v-v//4); end
    when "primask" then self~set("PRIMASK",v//2)
    when "faultmask" then self~set("FAULTMASK",v//2)
    when "basepri" then self~set("BASEPRI",v//256%16*16)
    when "basepri_max" then do; v=v//256%16*16; b=self~at("BASEPRI"); if v>0 then if b=0 | v<b then self~set("BASEPRI",v); end
    when "control" then do
      was=self~onProcess; self~set("CONTROL",v//4)
      if self~at("IPSR")>0 then self~set("CONTROL",self~at("CONTROL")//2+2*was)
      if self~onProcess\=was then self~exchange
    end
    otherwise call fault "NOT_ON_THIS_CHIP","writes the special register" n
  end
  if soc\==.nil then soc~prioritiesMoved
::method exchange private                  /* the other stack becomes SP */
  a=self~at("OTHERSP"); b=self~at("SP")
  if a=="" then do; self~set("SP",0); self~set("K.SP","0000"); end
  else self~put("SP",a)
  self~set("OTHERSP",b)

/* ---- exceptions ---- */
::method pendingInterrupt
  expose soc
  if soc==.nil then return .nil
  v=soc~pending
  if v=0 then return .nil
  i=.AsmInstruction~new(self~pc)
  i~op="OP_INTERRUPT"; i~mnemonic="INTERRUPT"; i~text="<"soc~file~vectorName(v)">"; i~operands=v; i~length=0
  return i
::method op_interrupt                      /* eight words on the stack in use, then the handler on the main stack */
  expose soc
  use arg v,d_,i
  back=self~pc; psr=self~apsr+16777216+self~at("IPSR")+self~itBits
  process=self~onProcess; sp=self~r(13); extra=0
  if sp//8\=0 then if soc~at("SCB_CCR")%512//2=1 then do; extra=4; psr=psr+512; end
  a=sp-32-extra; self~stackAt(a)
  do k over .array~of(0,1,2,3,12,14); x=self~copied(k); self~keep(a,4,x,self~kx); a=a+4; end
  self~keep(a,4,back,"1111"); self~keep(a+4,4,psr,"1111")
  a=sp-32-extra; self~put("SP",a)
  link=x2d("FFFFFFF1"); if self~at("IPSR")=0 then link=x2d("FFFFFFF9")+4*process
  saved=.array~new
  if self~checkAbi then do n over self~preserved; x=self~register(n); saved~append(.array~of(n,x[1],x[2])); end
  line=0; if self~machine~program\==.nil then line=self~machine~program~lineAt(back)
  if process then saved~append(.array~of("PSP",a,"1111"))
  self~set("IPSR",v); if process then self~exchange
  self~set("FRAMES",.AsmFrame~new(self~at("FRAMES"),link,self~at("SP"),saved,-1))
  self~set("IT",0); self~set("EXCL",""); self~put("LR",link); self~slower(11)
  soc~taken(v)
  t=soc~vectorTable+4*v; name=soc~file~vectorName(v)
  if self~memory~regionAt(self~real(t))==.nil then call fault "NO_HANDLER","the exception" name "has come, and there is no vector table at 0x"d2x(soc~vectorTable),"In assembly: .vector" name", label."
  to=self~loadNeeded(self~real(t),4)
  if to=0 then call fault "NO_HANDLER","the exception" name "has come, and the vector table at 0x"d2x(soc~vectorTable) "holds 0 for it"
  if to//2=0 then call fault "BAD_STATE_BIT","the vector of" name "is 0x"d2x(to)", an even address: that means ARM code, and this chip has only Thumb"
  self~set("PC",to-1)
::method itBits private                    /* the rest of an IT block as xPSR keeps it */
  t=self~at("IT")
  return t//4*33554432+t%4*1024
::method exceptionReturn private
  expose soc
  use arg code
  v=self~at("IPSR"); f=self~at("FRAMES")
  if wordpos(d2x(code),"FFFFFFF1 FFFFFFF9 FFFFFFFD")=0 then call fault "BAD_RETURN","returns from a handler with 0x"d2x(code)", which is no EXC_RETURN","A handler ends with BX LR while LR is as it was at the start."
  do while f\==.nil                         /* calls inside the handler that were left some other way */
    if f~line=-1 then leave
    f=f~parent
  end
  if f\==.nil then if self~at("SWITCHED")=0 then do
    if f~returnAddress=code & f~sp\=self~at("SP") then call fault "BAD_RETURN","the handler of" soc~file~vectorName(v) "ends with the stack pointer" signed(wrap(self~at("SP")-f~sp,4),4) "bytes away from where it began"
    other=.false                               /* an operating system goes on with another task: these are its registers */
    if code=x2d("FFFFFFFD") then if self~at("OTHERSP")\==self~pspAt(f) then other=.true
    if f~returnAddress=code & \other then do s over f~saved
      if s[1]=="PSP" then iterate
      now=self~register(s[1])
      if now[1]\==s[2] | now[2]\==s[3] then self~machine~note("HANDLER_CHANGED",s[1] "is not what it was when" soc~file~vectorName(v) "came. The chip saves R0 to R3, R12, LR and PC; the handler saves the others.")
    end
  end
  if f\==.nil then self~set("FRAMES",f~parent)
  soc~leaving(v)
  if code=x2d("FFFFFFF1") then if soc~nested=0 then call fault "BAD_RETURN","returns to another handler, and none was interrupted"
  if code\=x2d("FFFFFFF1") then if soc~nested>0 then call fault "BAD_RETURN","returns to the program, and another handler is still unfinished"
  self~set("IPSR",soc~nested)
  if code=x2d("FFFFFFFD") then do
    psp=self~other("the process stack pointer")
    if f\==.nil then if f~returnAddress\=code | psp\=self~pspAt(f) then do      /* an operating system goes on with another task */
      self~set("SWITCHED",1); self~set("FRAMES",.nil)
    end
    self~set("CONTROL",self~at("CONTROL")//2+2); self~exchange
  end
  else if self~at("CONTROL")>1 then if soc~nested=0 then self~set("CONTROL",self~at("CONTROL")//2)
  sp=self~r(13); a=sp; k_=.array~new
  do k over .array~of(0,1,2,3,12,14); x=self~fetch(a,4); self~w(k,x,self~kx); a=a+4; end
  back=self~loadNeeded(self~real(a),4); psr=self~loadNeeded(self~real(a+4),4)
  sp=sp+32; if psr%512//2=1 then sp=sp+4
  self~put("SP",sp)
  self~set("N",psr%2147483648); self~set("Z",psr%1073741824//2); self~set("C",psr%536870912//2); self~set("V",psr%268435456//2); self~set("Q",psr%134217728//2)
  self~set("IT",psr%33554432//4+psr%1024//64*4); self~set("EXCL",""); self~slower(9)
  if psr%16777216//2=0 then call fault "BAD_STATE_BIT","the saved state of the interrupted program has no Thumb bit","A task's first stack frame needs 0x01000000 in the place of xPSR."
  self~set("PC",back-back//2)
::method pspAt private                     /* where the process stack stood when this frame was made */
  use arg f
  do s over f~saved; if s[1]=="PSP" then return s[2]; end
  return self~at("OTHERSP")
::method op_svc
  expose soc
  use arg o
  if soc==.nil then call fault "NO_HANDLER","calls the system, and there is none here"
  soc~pend(11)
  if soc~pending=0 then call fault "HARD_FAULT","SVC #"o[1][2] "while interrupts are held back, or from a handler as urgent as SVCall: the chip goes to HardFault"
::method op_bkpt                           /* 0xAB: semihosting, a service of the debugger */
  use arg o
  if o[1][2]\=171 then call fault "BREAKPOINT","BKPT #"o[1][2]": the program stops itself for a debugger"
  op=self~r(0)
  select case op
    when 3 then do; self~environment~print(d2c(self~loadNeeded(self~r(1),1))); end
    when 4 then do
      a=self~r(1); t=""
      do 65536; c=self~loadNeeded(a,1); if c=0 then leave; t=t||d2c(c); a=a+1; end
      self~environment~print(t)
    end
    when 5 then do
      a=self~r(1); h=self~loadNeeded(a,4); p=self~loadNeeded(a+4,4); n=self~loadNeeded(a+8,4)
      if n>1048576 then call fault "UNMAPPED_ADDRESS","writes" n "bytes; that is probably not the count that was meant"
      t=self~memory~read(p,n); if self~memory~known~pos("0")>0 then self~uninitialised("a byte in output")
      self~environment~print(t); self~w(0,0)
    end
    when 1 then self~w(0,1)
    when 24 then self~environment~set("EXIT",(self~r(1)\=131110))
    when 32 then self~environment~set("EXIT",self~loadNeeded(self~r(1)+4,4)//256)
    otherwise call fault "NOT_MODELLED","asks the debugger for the service" op,"Modelled: 1 open, 3 4 5 write, 0x18 and 0x20 exit."
  end

::class CortexBoard public subclass AsmEnvironment
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("the chip on a board",0,x2d("1FFFFFE0"),input)
::method exitAdvice
  return "BKPT 0xAB with R0=0x18, or CPSID I and a jump to itself"
::method prepare
  use arg program
  m=self~machine; cpu=m~cpu; file=cpu~file; f=file~value("flashbase"); parse value file~value("ram") with ram n
  last=ram-1; have=.false; base=f
  do s over program~segments
    if s~perm=="" then do; last=max(last,s~base+s~size-1); iterate; end
    if s~base<f | s~base+s~size>f+file~value("flash") then call fault "DOES_NOT_FIT","a part of the program lies at 0x"d2x(s~base) "to 0x"d2x(s~base+s~size-1)", and the" file~title "has" file~value("flash") "bytes of flash at 0x"d2x(f)
    if s~base=f then have=.true
  end
  if last>=ram+n then call fault "DOES_NOT_FIT","the variables end at 0x"d2x(last)", and the RAM of the" file~title "at 0x"d2x(ram+n-1)
  m~memory~map(ram,n,"rw","the RAM")
  parse value file~value("signature") with a hex
  if a\=="" then do; m~memory~map(a,hex~length%2,"r","the maker's data"); m~memory~poke(a,x2c(hex)); end
  o=.directory~new; o["variablesEnd"]=last
  m~attach(self~device(file,o),file~registers[1]~address)
  if \program~startsProcess then do; cpu~reset(program~entry,ram+n,self~returnAddress); return; end
  if \have then call fault "NO_VECTORS","the program has nothing at 0x"d2x(f)", where the chip looks for its stack and its first instruction"
  v=m~memory~peek(f,8); sp=c2d(v~left(4)~reverse); pc=c2d(v~substr(5,4)~reverse)
  if pc//2=0 then call fault "BAD_STATE_BIT","the reset vector is 0x"d2x(pc)", an even address: that means ARM code, and this chip has only Thumb"
  if sp//4\=0 | sp<=ram | sp>ram+n then call fault "BAD_STACK","the first word of the program, the stack pointer, is 0x"d2x(sp)", and the RAM is 0x"d2x(ram) "to 0x"d2x(ram+n-1)
  cpu~reset(pc,sp,"")
::method device                            /* what the maker put around the core */
  use arg file,options
  return .Stm32Soc~new(file,options)

/* ---- the assembler: GNU's unified syntax; conditions need an IT block; .vector NAME, label fills the table ---- */
::class CortexMAssembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev8"
::constant module_lastChanged "2026-12-24"
::method init
  expose cpu file names literals pool functions now counters vectors expected thumbNext
  use arg cpu
  self~init:super(cpu~instructionSet,.array~of("@",";","//"),cpu~file~value("flashbase")+256,4)
  file=cpu~file; literals=.directory~new; pool=.array~new; functions=.set~new; names=.directory~new; expected=.array~new
  vectors=.directory~new; now="FLASH"; thumbNext=.false
  conditions="EQ NE CS CC MI PL VS VC HI LS GE LT GT LE AL HS LO"~makearray(" ")
  bases=.array~new
  do p over cpu~instructionSet~instructions; bases~append(.array~of(p~mnemonic,p~mnemonic)); end
  do w over "LDMIA=LDM LDMFD=LDM LDMEA=LDMDB STMIA=STM STMEA=STM STMFD=STMDB NEG=RSB CPY=MOV ADDW=ADD SUBW=SUB"~makearray(" "); parse var w a "=" b; bases~append(.array~of(a,b)); end
  do pair over bases
    parse value pair[1] pair[2] with a b; can=.false
    do f over cpu~formTable[b]; if wordpos(f~sizes[1],"i o s")>0 then can=.true; end
    names[a]=.array~of(b,"","")
    pair~append(can)
  end
  do pair over bases                          /* ADDS, ADDEQ, ADDSEQ; a mnemonic of its own goes first: TEQ, MLS, SMLAL */
    a=pair[1]
    do c over conditions
      n=c; if c="HS" then n="CS"; if c="LO" then n="CC"; if c="AL" then n=""
      if names[a||c]==.nil then names[a||c]=.array~of(pair[2],"",n)
      if pair[3] then if names[a"S"c]==.nil then names[a"S"c]=.array~of(pair[2],"S",n)
    end
    if pair[3] then names[a"S"]=.array~of(pair[2],"S","")
  end
::method assemble                          /* the constants of LDR r,=x go behind the program */
  use arg text
  if text~isA(.array) then text=text~copy
  else text=text~changestr("0D"x,"")~makearray
  text~append(" .text"); text~append(" .pool")
  return self~assemble:super(text)
::method isRegister
  use arg w
  return self~r(w)>=0
::method r private
  expose cpu
  use arg t
  if t==.nil then return -1
  t=t~strip~upper
  if t="PC" | t="R15" then return 15
  p=cpu~parseRegister(t)
  if p==.nil then return -1
  return cpu~registerNames~index(p[1])-1
::method short private                     /* mnemonic -> array of base, "S", condition; .N and .W are taken off before */
  expose names
  use arg m
  m=m~upper; if m~right(2)=".N" | m~right(2)=".W" then m=m~left(m~length-2)
  if m~left(2)="IT" then if m~substr(3)~verify("TE")=0 & m~length<6 then return .array~of("IT",m~substr(3),"")
  return names[m]
::method isInstruction
  use arg w
  return self~short(w)\==.nil | self~instructionSet~refusal(w)\==.nil
::method isDirective
  use arg m
  if m~left(1)="." then if wordpos(m~upper~substr(2),"POOL LTORG THUMB CODE THUMB_FUNC FORCE_THUMB VECTOR INST")>0 then return .true
  return self~isDirective:super(m)
::method startPass
  expose now counters pool vectors expected thumbNext functions file
  counters=.directory~new; counters["FLASH"]=self~base; counters["RAM"]=file~value("ram")~word(1); now="FLASH"
  pool=.array~new; vectors=.directory~new; expected=.array~new; thumbNext=.false
  self~startPass:super
::method define                            /* .thumb_func: the next label is a function, its address is odd in data */
  expose thumbNext functions
  use arg name,value,isLabel=.true,again=.false
  self~define:super(name,value,isLabel,again)
  if thumbNext then do; functions~put(self~fullName(name)); thumbNext=.false; end
::method symbol                            /* registers of the chip: TIM2_CR1; their bits as masks: TIM2_CR1_CEN */
  expose file
  use arg name
  if \self~hasSymbol(name) then do
    u=name~upper
    if u="RAMEND" | u="_ESTACK" then do; parse value file~value("ram") with a n; return a+n; end
    r=file~named(u); if r\==.nil then return r~address
    p=u~lastPos("_")
    do while p>1
      r=file~named(u~left(p-1))
      if r\==.nil then do; f=r~fields[u~substr(p+1)]; if f==.nil then do k over r~order; if k~upper==u~substr(p+1) then f=r~fields[k]; end; if f\==.nil then return f[3]*(f[4]-1); end
      p=u~lastPos("_",p-1)
    end
  end
  return self~symbol:super(name)
::method address private                   /* a value for data: a function has bit 0 */
  expose functions
  use arg e
  v=self~expression~value(e); if v=="?" then return 0
  if functions~hasIndex(self~fullName(e~strip)) then v=v+(v//2=0)
  return v
::method values
  use arg text,n
  if n=4 then do
    b=""; a=self~splitOperands(text); plain=.true
    do x over a; if x~left(1)="'" | x~left(1)='"' then plain=.false; end
    if plain & a~items>0 then do
      do x over a; v=self~address(x); if v<-2147483648 | v>4294967295 then call fault "OUT_OF_RANGE",x "is" v", which does not fit in 32 bits"; b=b||d2c(wrap(v,4),4)~reverse; end
      return b
    end
  end
  return self~values:super(text,n)
::method directive
  expose now counters pool literals vectors thumbNext functions file
  use arg l
  m=l~mnemonic~upper; r=l~rest; if m~left(1)="." then m=m~substr(2)
  select
    when m="THUMB_FUNC" then do; thumbNext=.true; return ""; end
    when m="THUMB" | m="FORCE_THUMB" | m="CODE" then return ""
    when m="ARM" then call fault "NOT_ON_THIS_CHIP","there is no ARM state on a Cortex-M"
    when m="TYPE" then do
      parse var r n "," t; if t~upper~pos("FUNC")>0 then functions~put(self~fullName(n~strip)); return ""
    end
    when m="VECTOR" then do
      parse var r n "," e; v=file~vectorOf(n~strip); k=n~strip
      if v=0 then do x=1 to 90; if file~vectorName(x)~upper==k~upper then do; v=x; leave; end; end
      if v=0 then call fault "BAD_DIRECTIVE","the" file~title "has no vector" k,"Names are as in the header of the maker: SysTick, TIM2, EXTI0, USART1."
      if e="" then call fault "BAD_DIRECTIVE",".vector needs a name and a label: .vector SysTick, tick"
      a=self~expression~value(e); if a=="?" then a=0
      vectors[v]=a-a//2+1; return ""
    end
    when wordpos(m,"TEXT RODATA DATA BSS SECTION")>0 then do
      counters[now]=self~here
      if m="SECTION" then m=r~translate(" ",",.")~word(1)~upper
      if wordpos(m,"DATA BSS NOINIT")>0 then now="RAM"; else now="FLASH"
      self~moveTo(counters[now]); return ""
    end
    when m="POOL" | m="LTORG" then do
      l~group="code/rx"
      if pool~items=0 then return ""
      b=copies("00"x,(4-self~here//4)//4)
      do x over pool
        literals[x]=self~here+b~length; parse var x . "=" e; v=self~address(e)
        if v<-2147483648 | v>4294967295 then call fault "OUT_OF_RANGE",e "is" v", which does not fit in 32 bits"
        b=b||d2c(wrap(v,4),4)~reverse
      end
      pool=.array~new; return b
    end
    when m="INST" then do; l~group="code/rx"; v=self~expression~value(r); if v<65536 then return d2c(v,2)~reverse; t=d2c(v,4); return t~left(2)~reverse||t~right(2)~reverse; end
    otherwise nop
  end
  b=self~directive:super(l)
  if now=="RAM" then do
    if b~isA(.AsmReserve) then n=b~count; else n=b~length
    if n>0 then do
      if \b~isA(.AsmReserve) then if b~verify("00"x)>0 then call fault "NOT_MODELLED","gives a variable in the RAM a first value","After power-on the RAM holds nothing. Keep the value in the flash and copy it, as the start of a C program does."
      l~group="variables/"; return .AsmReserve~new(n)
    end
    return b
  end
  l~group="code/rx"
  if b~isA(.AsmReserve) then return copies("00"x,b~count)
  return b
::method filler                            /* .align in code is filled with NOP */
  use arg n
  return copies("00"x,n//2)copies("00BF"x,n%2)
::method build
  expose vectors file
  use arg program
  self~build:super(program)
  if vectors~items=0 then return
  f=file~value("flashbase"); parse value file~value("ram") with a n; t=d2c(a+n,4)~reverse||d2c(program~entry+1,4)~reverse; last=0
  do v over vectors; last=max(last,v); end
  do v=2 to last; x=vectors[v]; if x==.nil then x=0; t=t||d2c(x,4)~reverse; end
  if vectors[1]\==.nil then t=t~overlay(d2c(vectors[1],4)~reverse,5)
  do s over program~segments; if s~base<f+t~length then call fault "OVERLAP","there is something at 0x"d2x(s~base)", where .vector puts the table"; end
  program~segments~append(.AsmSegment~new(f,t~length,"r","the vector table",t,copies("1",t~length)))

/* ---- one instruction ---- */
::method encode
  expose expected pool literals now
  use arg l
  if now=="RAM" then call fault "NOT_MODELLED","puts an instruction into the RAM"
  l~group="code/rx"; m=l~mnemonic~upper; s=self~short(m)
  if s==.nil then self~unknownMnemonic(l~mnemonic~makearray(".")[1])
  if self~here//2=1 then call fault "ADDRESS_ERROR","this instruction would start at 0x"d2x(self~here)", an odd address","Put .align 1 before it."
  size=0; if m~right(2)=".N" then size=2; if m~right(2)=".W" then size=4
  base=s[1]; flags=(s[2]=="S"); c=s[3]
  if base=="IT" then return self~block(l,s[2])
  inside=(expected~items>0); want=""
  if inside then do; want=expected[1]; expected~delete(1); end
  if base\=="B" | inside then if c\==want then do
    if \inside then call fault "NEEDS_IT",l~mnemonic "has a condition, and no IT block stands before it","Write: it" c~lower
    call fault "NEEDS_IT",l~mnemonic "stands in an IT block where the condition" want~lower "is expected"
  end
  if inside & expected~items>0 then if wordpos(base,"B BL BX BLX CBZ CBNZ TBB TBH")>0 then call fault "UNDEFINED_RESULT",l~mnemonic "jumps out of an IT block before its last instruction"
  a=self~arguments(l~rest)
  if base=="RSB" & m~left(3)=="NEG" then a~append(.array~of("C",0))
  if base=="LDR" & a~items=2 then if a[2][1]=="=" then do             /* a constant, wherever the pool will be */
    k=l~number"="a[2][2]; pool~append(k); at=literals[k]; if at==.nil then at="?"
    a[2]=.array~of("E",at)
  end
  if base=="SVC" | base=="BKPT" then if a~items=1 then if a[1][1]=="E" then a[1]=.array~of("C",self~expression~value(a[1][3]))
  /* the same thing under another name */
  if base=="LDRD" | base=="STRD" then if a~items=2 then if a[1][1]=="R" then a~insert(.array~of("R",a[1][2]+1),1)
  if base=="MOV" & a~items=2 then if a[2][1]=="S" then do
    y=a[2][3]; k=a[2][4]; base=word("LSL LSR ASR ROR RRX",y+1); a[2]=.array~of("R",a[2][2]); if y<4 then a~append(.array~of("C",k))
  end
  if base=="PUSH" & a~items=1 then if a[1][1]=="G" then if x2b(d2x(a[1][2],4))~countstr("1")=1 then if a[1][2]>255 & a[1][2]\=16384 then do
    base="STR"; a=.array~of(.array~of("R",self~log2(a[1][2])),.array~of("M",13,-4,1,1))
  end
  if base=="POP" & a~items=1 then if a[1][1]=="G" then if x2b(d2x(a[1][2],4))~countstr("1")=1 then if a[1][2]>255 & a[1][2]\=32768 then do
    base="LDR"; a=.array~of(.array~of("R",self~log2(a[1][2])),.array~of("M",13,4,0,1))
  end
  b=self~tryForms(base,a,flags,inside,c,size); if b\==.nil then return b
  other=self~mirrored(base,a)
  if other\==.nil then do; b=self~tryForms(other[1],other[2],flags,inside,c,size); if b\==.nil then return b; end
  self~explain(l,base,a,flags,inside)
::method log2 private
  use arg v
  do i=0 to 15; if v=2**i then return i; end
::method block private                     /* it, itt, ite and so on */
  expose expected
  use arg l,letters
  if expected~items>0 then call fault "UNDEFINED_RESULT","an IT block begins inside another one"
  c=l~rest~strip~upper; if c="HS" then c="CS"; if c="LO" then c="CC"
  n=wordpos(c,"EQ NE CS CC MI PL VS VC HI LS GE LT GT LE AL")-1
  if n<0 then call fault "BAD_OPERAND","'"l~rest"' is no condition"
  if n=14 & letters~pos("E")>0 then call fault "UNDEFINED_RESULT","there is no opposite of AL"
  not=n+1-2*(n//2); mask=""; w=c; if n=14 then w=""
  expected~append(w)
  do i=1 to letters~length
    if letters~subchar(i)="T" then do; expected~append(w); mask=mask||n//2; end
    else do; expected~append(condName(not)~upper); mask=mask||not//2; end
  end
  mask=(mask"1")~left(4,"0")
  return d2c(n*16+x2d(b2x(mask)))"BF"x
::method arguments private                 /* text -> arrays that say what each operand is */
  use arg r
  parts=.array~new; depth=0; q=""; from=1
  do i=1 to r~length
    c=r~subchar(i)
    if q\=="" then do; if c==q then q=""; iterate; end
    if c="'" | c='"' then q=c
    if pos(c,"([{")>0 then depth=depth+1; if pos(c,")]}")>0 then depth=depth-1
    if c="," & depth=0 then do; parts~append(r~substr(from,i-from)~strip); from=i+1; end
  end
  if depth\=0 then call fault "BAD_OPERAND","brackets do not match in '"r~strip"'"
  if r~strip\=="" then parts~append(r~substr(from)~strip)
  a=.array~new
  do t over parts
    if t=="" then call fault "BAD_OPERAND","there is an empty operand in '"r~strip"'"
    u=t~upper; n=self~r(t)
    if n>=0 then do; a~append(.array~of("R",n)); iterate; end
    if u~right(1)="!" then do; n=self~r(t~left(t~length-1)); if n>=0 then do; a~append(.array~of("R",n,1)); iterate; end; end
    if wordpos(u~word(1),"LSL LSR ASR ROR RRX ASL")>0 & a~items>0 then do
      y=wordpos(u~word(1),"LSL LSR ASR ROR RRX")-1; if y<0 then y=0
      last=a[a~items]; if last[1]\=="R" then call fault "BAD_OPERAND","'"t"' does not stand behind a register"
      k=0; if y<4 then do
        w=t~subword(2)~strip; if w~left(1)\="#" then call fault "NOT_ON_THIS_CHIP","shifts by a register inside another instruction","Shift first, then compute."
        k=self~expression~value(w~substr(2)); if k=="?" then k=1
        if y=0 & (k<0 | k>31) | y>0 & (k<1 | k>32-(y=3)) then call fault "OUT_OF_RANGE","the shift" t "is not possible"
      end
      if y=0 & k=0 then iterate
      a[a~items]=.array~of("S",last[2],y,k); iterate
    end
    select case t~left(1)
      when "#" then do
        v=self~expression~value(t~substr(2))
        if a~items>0 then if a[a~items][1]=="M" & a[a~items]~items=5 & a[a~items][4]=1 & a[a~items][5]=0 & v\=="?" then if a[a~items][3]=0 then do      /* [r1], #4 */
          a[a~items]=.array~of("M",a[a~items][2],v,0,1); iterate
        end
        a~append(.array~of("C",v))
      end
      when "=" then a~append(.array~of("=",t~substr(2)~strip))
      when "{" then a~append(.array~of("G",self~regList(t)))
      when "[" then a~append(self~place(t))
      otherwise a~append(.array~of("E","",t))
    end
  end
  return a
::method place private                     /* [r1], [r1, #4], [r1, #4]!, [r1, r2], [r1, r2, lsl #2] */
  use arg t
  back=(t~right(1)="!"); if back then t=t~left(t~length-1)~strip
  if t~right(1)\="]" then call fault "BAD_OPERAND","'"t"' is not an address"
  p=self~splitOperands(t~substr(2,t~length-2)); n=self~r(p[1])
  if n<0 then call fault "BAD_OPERAND","'"p[1]"' should be a register"
  if p~items=1 then return .array~of("M",n,0,1,back+0)
  if p[2]~left(1)="#" then do; v=self~expression~value(p[2]~substr(2)); if v=="?" then v=0; return .array~of("M",n,v,1,back+0); end
  x=self~r(p[2]); if x<0 | back then call fault "BAD_OPERAND","'"t"' is not an address of this chip"
  k=0
  if p~items=3 then do
    w3=p[3]~upper; parse var w3 w "#" k; w=w~strip; if w\="LSL" then call fault "BAD_OPERAND","an index can only be shifted left: '"p[3]"'"
    k=self~expression~value(k); if k<0 | k>3 then call fault "OUT_OF_RANGE","the index can be shifted by 0 to 3, not" k
  end
  return .array~of("X",n,x,k)
::method regList private
  use arg t
  v=0
  if t~right(1)\="}" then call fault "BAD_OPERAND","'"t"' should be a list of registers in { }"
  do w over t~substr(2,t~length-2)~makearray(",")
    parse var w x "-" y; if y="" then y=x
    x=self~r(x); y=self~r(y); if x<0 | y<x then call fault "BAD_OPERAND","'"w~strip"' is not a register or a range of them"
    do i=x to y; if v%2**i//2=0 then v=v+2**i; end
  end
  return v
::method mirrored private                  /* add r0,#-4 is sub r0,#4: the same with the complement or the negative */
  use arg base,a
  if a~items=0 then return .nil
  x=a[a~items]; if x[1]\=="C" then return .nil
  if x[2]=="?" then return .nil
  p=wordpos(base,"ADD SUB CMP CMN MOV MVN AND BIC ORR ORN ADC SBC")
  if p=0 then return .nil
  b=word("SUB ADD CMN CMP MVN MOV BIC AND ORN ORR SBC ADC",p)
  if p<5 then v=wrap(-x[2],4); else v=4294967295-wrap(x[2],4)
  n=a~copy; n[n~items]=.array~of("C",v)
  return .array~of(b,n)
::method tryForms private
  expose cpu
  use arg base,a,flags,inside,c,size
  floor=max(size,self~floor)
  do f over cpu~formTable[base]
    k=f~sizes[1]; n=f~chip[1]~size%8
    if size\=0 then if n\=size then iterate
    if n<floor then iterate
    if flags then do; if k=="-" | k=="f" then iterate; if inside then if k\=="s" then iterate; end
    else do; if k=="o" then iterate; if k=="i" then if \inside then iterate; end
    b=self~fit(f,a,flags,c); if b\==.nil then return b
  end
  return .nil
::method fit private                       /* does this form take these operands?  bytes or .nil */
  use arg f,a,flags,c
  ops=f~operands; bits=f~chip[1]
  if ops~items=a~items+1 & a~items>0 then if ops[1]=="Rd" | ops[1]=="SP" then do        /* add r0,#1 is add r0,r0,#1 */
    if wordpos(ops[2],"=d Rn SP")=0 then if ops[2]\=="Rm" | wordpos(f~instruction~mnemonic,"LSL LSR ASR ROR")=0 then return .nil
    a=a~copy; a~insert(a[1],.nil)
  end
  if ops~items\=a~items then return .nil
  if ops~items=3 then if ops[2]=="=d" & ops[3]=="Rm" | ops[3]=="=d" then if a[1][1]=="R" & a[3][1]=="R" & a[2][1]=="R" then do    /* and r0,r1,r0 */
    x=3; if ops[3]=="=d" then x=2
    if a[1][2]=a[x][2] then if a[1][2]\=a[5-x][2] then if wordpos(f~instruction~mnemonic,"AND ORR EOR ADC MUL ADD")>0 then do; a=a~copy; t=a[2]; a[2]=a[3]; a[3]=t; end
  end
  d=.directory~new; if bits~has("S") then d["S"]=flags+0
  if bits~has("c") & ops[1]\=="c:M" then do; k=wordpos(c,"EQ NE CS CC MI PL VS VC HI LS GE LT GT LE")-1; if k<0 then return .nil; d["c"]=k; end
  else if f~instruction~mnemonic="B" then if c\=="" then return .nil
  do i=1 to ops~items; if \self~takes(ops[i],a[i],d,f) then return .nil; end
  if d["q"]==.nil then if bits~has("q") then d["q"]=d["m"]
  do k over bits~fields
    v=d[k]; if v==.nil then iterate
    if v<0 | v>=2**bits~fields[k]~items then return .nil
  end
  odd=undefined(f~instruction~mnemonic,d); if odd\=="" then call fault "UNDEFINED_RESULT",f~instruction~mnemonic odd
  w=bits~put(d); r=w~substr(2,1)w~left(1); if w~length=4 then r=r||w~substr(4,1)w~substr(3,1)
  return r
::method takes private
  use arg o,x,d,f
  k=x[1]; v=x[2]
  if k=="E" then if pos(o~left(1),"@[")>0 then do; if x~items>2 then v=self~expression~value(x[3]); if v=="?" then v=self~here+4-(self~here//4)*(o~left(1)=="["); end
  if k=="C" then if v=="?" then v=0
  select case o
    when "Rd","Rn","Rm","Rt","Ra","Rx","Rl","Rh" then do; if k\=="R" | x~items>2 then return .false; d[o~right(1)]=v; return .true; end
    when "=d" then return k=="R" & v=d["d"]
    when "SP" then return k=="R" & v=13
    when "Rm<>" then do
      d["m"]=v; d["y"]=0; d["i"]=0
      if k=="R" then return x~items=2
      if k\=="S" then return .false
      if x[3]=4 then d["y"]=3; else do; d["y"]=x[3]; d["i"]=x[4]//32; end
      return .true
    end
    when "Rm>r" then do
      d["m"]=v; d["r"]=0; if k=="R" then return .true
      if k\=="S" then return .false
      d["r"]=x[4]%8; return x[3]=3 & x[4]//8=0
    end
    when "Rn<y" then do
      d["n"]=v; d["y"]=0; d["i"]=0; if k=="R" then return .true
      if k\=="S" then return .false
      d["y"]=x[3]%2; d["i"]=x[4]; return x[3]=0 | x[3]=2 & x[4]<32
    end
    when "#M" then do; if k\=="C" then return .false; v=wrap(v,4); d["i"]=modifiedFor(v); return d["i"]>=0; end
    when "#W" then do; if k\=="C" then return .false; if v<0 | v>65535 then return .false; d["f"]=v%4096; d["e"]=v%2048//2; d["i"]=v//2048; return .true; end
    when "#i","#0","#i*4","#i0","#w","#w+1","#w-i" then do
      if k\=="C" then return .false
      select case o
        when "#0" then return v=0
        when "#i" then d["i"]=v
        when "#i*4" then do; d["i"]=v%4; return v//4=0 & v>=0; end
        when "#i0" then do; d["i"]=v//32; return v>0 & v<33; end
        when "#w" then d["w"]=v
        when "#w+1" then do; d["w"]=v-1; return v>0; end
        otherwise do; d["w"]=v+d["i"]-1; return v>0; end
      end
      return .true
    end
    when "@c8","@11","@c20","@24","@6" then do
      if k\=="E" then return .false
      n=v-self~here-4; if n//2\=0 then return .false
      n=n%2
      select case o
        when "@c8" then do; d["K"]=n+256*(n<0); return n>=-128 & n<128; end
        when "@11" then do; d["K"]=n+2048*(n<0); return n>=-1024 & n<1024; end
        when "@6" then do; d["K"]=n; return n>=0 & n<64; end
        when "@c20" then do
          if n<-524288 | n>524287 then return .false
          u=n+1048576*(n<0); d["K"]=u//131072; d["u"]=u%131072//2; d["v"]=u%262144//2; d["z"]=u%524288; return .true
        end
        otherwise do
          if n<-8388608 | n>8388607 then return .false
          u=n+16777216*(n<0); z=u%8388608; d["K"]=u//2097152; d["z"]=z; d["v"]=(u%2097152//2=z); d["u"]=(u%4194304//2=z); return .true
        end
      end
    end
    when "Rn!" then do
      if k\=="R" then return .false
      d["n"]=v; d["bang"]=(x~items>2); return .true
    end
    when "Rn!W" then do; if k\=="R" then return .false; d["n"]=v; d["W"]=(x~items>2)+0; return .true; end
    when "{L}" then do
      if k\=="G" then return .false
      if f~operands[1]=="Rn!" then do           /* LDM without ! when the base is in the list, STM and LDM with it otherwise */
        inList=(v%2**d["n"]//2=1); bang=d["bang"]
        if f~instruction~mnemonic="LDM" then do; if bang=inList then return .false; end
        else if \bang then return .false
      end
      else if x2b(d2x(v,4))~countstr("1")<2 then return .false
      else if d["W"]==1 then if v%2**d["n"]//2=1 then return .false
      if v%8192//2=1 then return .false
      d["L"]=v; return .true
    end
    when "{L;LR}","{L;PC}" then do
      if k\=="G" then return .false
      p=16384; if o=="{L;PC}" then p=32768
      d["R"]=v%p//2; d["L"]=v-d["R"]*p; return .true
    end
    when "special" then do
      if k\=="E" then return .false
      n=x[3]~upper; if n~left(4)="APSR" then n="APSR"
      do i=0 to 20; if specialName(i)~upper==n then do; d["i"]=i; return .true; end; end
      return .false
    end
    when "barrier" then do; d["i"]=15; return k=="E" & x[3]~upper="SY"; end
    when "IF" then do; if k\=="E" then return .false; w=x[3]~upper; d["i"]=(w~pos("I")>0); d["f"]=(w~pos("F")>0); return w~verify("IF")=0; end
    otherwise nop
  end
  if o~left(1)\=="[" then return .false
  parse var o "[" b "]"
  if b~left(2)=="PC" then do
    if k=="M" then if x[2]=15 & x[4]=1 & x[5]=0 then do; k="E"; v=self~here+4-(self~here+4)//4+x[3]; end
    if k\=="E" then return .false
    n=v-(self~here+4-(self~here+4)//4)
    if b=="PC;U" then do; d["U"]=(n>=0)+0; d["i"]=abs(n); return .true; end
    if b=="PC-i" then n=-n
    if b=="PC+i*4" then do; if n//4\=0 then return .false; n=n%4; end
    d["i"]=n; return n>=0
  end
  if b~pos("Rm")>0 then do
    if k\=="X" then return .false
    d["n"]=v; d["m"]=x[3]
    if b=="Rn+Rm<u" then do; d["u"]=x[4]; return .true; end
    return x[4]=(b=="Rn+Rm<1")
  end
  if k\=="M" then return .false
  if v=15 then return .false
  d["n"]=v; n=x[3]
  if b~pos("PUW")>0 then do
    d["P"]=x[4]; d["W"]=x[5]; d["U"]=(n>=0)+0; n=abs(n)
    if b~pos("*4")>0 then do; d["i"]=n%4; return n//4=0; end
    if x[4]=1 & x[5]=0 & d["U"]=1 then return .false
    d["i"]=n; return .true
  end
  if x[4]=0 | x[5]=1 | n<0 then return .false
  if b~left(2)=="SP" then do; if v\=13 then return .false; d["n"]=.nil; d~remove("n"); end
  if b=="Rn" then return n=0
  by=1+(b~pos("*2")>0)+3*(b~pos("*4")>0)
  d["i"]=n%by; return n//by=0
::method explain private                   /* no form takes it: say why */
  use arg l,base,a,flags,inside
  low=.true; big=""
  do x over a
    if x[1]=="R" then if x[2]>7 then low=.false
    if x[1]=="C" then big=x[2]
    if x[1]=="M" then big=x[3]
  end
  forms=self~instructionSet~published(base)~forms
  if big\=="" & big\=="?" then if a~items>0 then do
    if wordpos(base,"MOV MVN ADD SUB AND ORR EOR BIC CMP CMN RSB ADC SBC TST TEQ ORN")>0 & a[a~items][1]=="C" then call fault "OUT_OF_RANGE","the constant" big "(0x"d2x(wrap(big,4))") cannot stand in" base,"A constant is 8 bits, turned to any place, or repeated like 0x00FF00FF. Load others with ldr r0, =value."
    if wordpos(base~left(3),"LDR STR")>0 & a[a~items][1]=="M" then call fault "OUT_OF_RANGE","the distance" big "is out of reach of" base,"With a plain address 0 to 4095, with write-back or downward 255, LDRD and STRD 1020 in steps of 4."
  end
  if a~items>0 then if a[a~items][1]=="E" & base~left(1)=="B" | base~left(2)=="CB" then call fault "OUT_OF_RANGE","the target is out of reach of" base,"CBZ and CBNZ reach 126 bytes forward; B with a condition 1 MB."
  self~noForm(l,forms)

::routine undefined private                /* registers that the manual forbids together */
  use arg m,d
  if d["h"]\==.nil then if d["h"]=d["l"] then return "puts both halves of its result into one register"
  if m~left(5)="STREX" then if d["d"]=d["n"] | d["d"]=d["t"] then return "puts its answer into a register it also uses"
  if d["P"]\==.nil then if d["W"]=1 | d["P"]=0 then if d["n"]=d["t"] | d["n"]==d["x"] then return "writes the base back into a register it also moves"
  if m="LDRD" then if d["t"]=d["x"] then return "loads one register twice"
  if d["L"]\==.nil & d["W"]==1 then if d["L"]%2**d["n"]//2=1 then return "writes the base back, and the base is in the list"
  return ""
::routine turned public                    /* rotate 32 bits right */
  use arg v,a
  if a=0 then return v
  return v%2**a+v//2**a*2**(32-a)
::routine modified public                  /* a constant of 12 bits -> kind, value, carry */
  use arg i
  b=i//256
  select case i%256
    when 0 then return .array~of("C",b,"")
    when 1 then return .array~of("C",b*65537,"")
    when 2 then return .array~of("C",b*16777472,"")
    when 3 then return .array~of("C",b*16843009,"")
    otherwise v=turned(128+i//128,i%128); return .array~of("C",v,v%2147483648)
  end
::routine modifiedFor public               /* the 12 bits for a value, or -1 */
  use arg v
  if v<256 then return v
  h=d2x(v,8)
  if h~left(4)==h~right(4) then do
    if h~left(2)=="00" then return 256+x2d(h~right(2))
    if h~right(2)=="00" then return 512+x2d(h~left(2))
    if h~left(2)==h~right(2) then return 768+x2d(h~left(2))
  end
  do a=8 to 31
    u=turned(v,32-a)                          /* v = u rotated right by a */
    if u<256 then if u>127 then return a*128+u-128
  end
  return -1
::routine condName public
  use arg c
  return "eq ne cs cc mi pl vs vc hi ls ge lt gt le al"~word(c+1)
::routine specialName public
  use arg n
  select case n
    when 0 then return "apsr"
    when 1 then return "iapsr"
    when 2 then return "eapsr"
    when 3 then return "xpsr"
    when 5 then return "ipsr"
    when 6 then return "epsr"
    when 7 then return "iepsr"
    when 8 then return "msp"
    when 9 then return "psp"
    when 16 then return "primask"
    when 17 then return "basepri"
    when 18 then return "basepri_max"
    when 19 then return "faultmask"
    when 20 then return "control"
    otherwise return "special" n
  end
