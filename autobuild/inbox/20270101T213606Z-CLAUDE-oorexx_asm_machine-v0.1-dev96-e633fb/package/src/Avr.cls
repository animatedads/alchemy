/* Avr.cls - the AVR 8-bit core as a CPU module, its assembler, and the board it stands on.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Three memories: FLASH holds the program, DATA the registers (0 to 1Fh), the peripherals and the RAM, EEPROM its own.
 * An address in FLASH counts bytes here, as in objdump; the chip counts words, and return addresses on the stack are words.
 * What stands around the core - timers, ports, converters - is not here: a .soc file names it, SocDevice.cls and
 * AvrParts.cls do it.  R0 to R31, SP and SREG belong to the core and are reached by address too. */
::requires "AsmPlain.cls"
::requires "SocDevice.cls"
::requires "AvrParts.cls"
::options digits 45

::class Avr public subclass AsmPlainCpu
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::attribute file get                       /* the .soc file: SocFile */
::attribute soc                            /* the peripherals, when they are in place */
::method init
  expose table file wide flash top soc
  use arg set,file
  set~chip=file~chip; soc=.nil
  self~init:super(file~title,set,24)
  table=.array~new(16); flash=file~value("flash"); wide=file~value("pcbytes"); parse value file~value("ram") with a n; top=a+n-1
  do i=1 to 16; table[i]=.array~new; end
  do p over set~instructions; do f over p~forms
    parse value f~encoding with bits cycles
    if f~chip==.nil then f~chip=.array~of(.BitPattern~fromLetters(bits),cycles)
    do i=0 to 15                             /* by the four highest bits */
      b=x2b(d2x(i)); fits=.true
      do j=1 to 4; if pos(bits~subchar(j),"01")>0 then if bits~subchar(j)\==b~subchar(j) then fits=.false; end
      if fits then table[i+1]~append(f)
    end
  end; end
  self~powerUp
::method spaces
  return .array~of("FLASH","DATA","EEPROM")
::method connected
  expose data
  data=self~machine~memoryNamed("DATA")
::method ramEnd
  expose top
  return top
::method placeName
  expose file
  use arg space,a
  if space\=="DATA" then return ""
  if a<32 then return "R"a
  select case a
    when 93 then return "SPL"
    when 94 then return "SPH"
    when 95 then return "SREG"
    when 91, 92 then if file~value("pcbytes")=3 then return "RAMPZ EIND"~word(a-90)
    otherwise nop
  end
  r=file~at(a)
  if r==.nil then return ""
  return r~name
::method reachedBy
  use arg space
  select case space
    when "FLASH" then return "LPM reads program memory"
    when "DATA" then return "LD, LDS, ST and STS reach data memory"
    otherwise return "EEAR, EEDR and EECR reach the EEPROM"
  end
::method registerNames
  a=.array~new
  do i=0 to 31; a~append("R"i); end
  a~append("SP")
  return a
::method registerSize
  use arg r=""
  if r=="SP" then return 2
  return 1
::method stackPointer
  return "SP"
::method parseRegister
  use arg t
  t=t~upper~strip
  if t="SP" then return .array~of("SP",2,.false)
  if t="SREG" then return .array~of("SREG",1,.false)
  if t~left(1)="R" then if t~substr(2)~datatype("W") then if t~substr(2)>=0 & t~substr(2)<32 & t~substr(2)~length<3 then return .array~of("R"t~substr(2)~trunc,1,.false)
  return .nil
::method register
  use arg r
  if r=="SREG" then return .array~of(self~sreg,"1")
  return self~register:super(r)
::method setRegister
  use arg r,v
  if r=="SREG" then self~putSreg(wrap(v,1))
  else self~setRegister:super(r,v)
::method preserved
  return "R2 R3 R4 R5 R6 R7 R8 R9 R10 R11 R12 R13 R14 R15 R16 R17 R28 R29"~makearray(" ")
::method resultValue
  a=self~register("R24"); b=self~register("R25")
  if a[2]="0" then return .nil
  if b[2]="0" then return a[1]
  return a[1]+256*b[1]
::method powerUp private
  expose top
  self~clearRegisters
  do f over self~flagNames; self~set(f,0); end
  self~put("SP",top)
  self~set("CYCLES",0); self~set("HOLD",0); self~set("RAMPZ",0); self~set("EIND",0)
::method reset
  expose top wide
  use arg entry,stackTop,returnAddress
  self~powerUp
  self~set("PC",entry)
  if returnAddress\=="" then do                /* one function: somebody has called it, and R1 is 0 by convention */
    self~put("R1",0)
    self~pushWords(returnAddress%2); self~pushFrame(returnAddress,self~at("SP"))
  end
::method sreg
  v=0
  do f over self~flagNames; v=v*2+self~at(f); end
  return v
::method putSreg
  use arg v
  b=x2b(d2x(v,2)); i=0
  if b~left(1)="1" then if self~at("I")=0 then self~set("HOLD",1)
  do f over self~flagNames
    i=i+1
    if self~at(f)\=b~subchar(i) then self~set(f,b~subchar(i))
  end

/* ---- decoding ---- */
::method decode
  expose table
  use arg address
  if address//2=1 then call fault "ADDRESS_ERROR","runs at the odd address" self~machine~where(address)
  raw=self~memory~fetchCode(address,4)
  if raw~length<2 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  w=raw~substr(2,1)raw~left(1); w2=w
  if raw~length=4 then w2=w||raw~substr(4,1)raw~substr(3,1)
  do f over table[c2d(w~left(1))%16+1]
    p=f~chip[1]; x=w
    if p~size=32 then do; x=w2; if x~length<4 then iterate; end
    if \p~fits(x) then iterate
    i=.AsmInstruction~new(address); i~form=f; i~length=p~size%8; i~bytes=raw~left(i~length); i~size=f~chip[2]
    i~mnemonic=f~instruction~mnemonic; i~op="OP_"i~mnemonic
    d=p~all(x2b(c2x(x))); i~rep=d
    self~operandsFor(i,d,address)
    return i
  end
  call fault "ILLEGAL_INSTRUCTION","the word" c2x(w) "is not in the published instruction set of this chip"
::method operandsFor private               /* registers and addresses as numbers, and the text */
  expose flash file
  use arg i,d,address
  t=""
  do o over i~form~operands
    select case o
      when "Rd", "Rr" then do; n=d["dr"~substr(1+(o=="Rr"),1)]; x="r"n; end
      when "Rh" then do; d["d"]=d["d"]+16; x="r"d["d"]; end
      when "Rs" then do; d["r"]=d["r"]+16; x="r"d["r"]; end
      when "Rm" then do; d["d"]=d["d"]+16; x="r"d["d"]; end
      when "Rn" then do; d["r"]=d["r"]+16; x="r"d["r"]; end
      when "Rp" then do; d["d"]=24+2*d["d"]; x="r"d["d"]; end
      when "Re" then do; d["d"]=2*d["d"]; x="r"d["d"]; end
      when "Rf" then do; d["r"]=2*d["r"]; x="r"d["r"]; end
      when "K" then x="0x"d2x(d["K"],2)
      when "b", "s" then x=d[o]
      when "A" then do; x=self~placeName("DATA",d["A"]+32); if x=="" then x="0x"d2x(d["A"],2); end
      when "k" then do
        if i~form~operands~items>1 & i~form~operands[1]\=="s" then x=self~dataName(d["k"])          /* LDS and STS */
        else if i~length=4 then do; d["k"]=2*d["k"]; x=self~codeName(d["k"]); end
        else do
          bits=12; if i~mnemonic~left(3)="BRB" then bits=7
          k=d["k"]; if k>=2**(bits-1) then k=k-2**bits
          d["near"]=(k=0); d["k"]=(address+2+2*k+flash)//flash; x=self~codeName(d["k"])
        end
      end
      when "Y+q", "Z+q" then x=o~left(2)||d["q"]
      otherwise x=o
    end
    if t\=="" then t=t","
    t=t x
  end
  m=i~mnemonic~lower
  if i~mnemonic="BRBS" then do; m="brcs breq brmi brvs brlt brhs brts brie"~word(d["s"]+1); t=" "t~word(2); end
  if i~mnemonic="BRBC" then do; m="brcc brne brpl brvc brge brhc brtc brid"~word(d["s"]+1); t=" "t~word(2); end
  if i~mnemonic="BSET" then do; m="se"||"c z n v s h t i"~word(d["s"]+1); t=""; end
  if i~mnemonic="BCLR" then do; m="cl"||"c z n v s h t i"~word(d["s"]+1); t=""; end
  i~text=(m t~strip)~strip
::method codeName private
  use arg a
  if self~machine\==.nil then if self~machine~program\==.nil then do
    n=self~machine~program~nameOf(a,"FLASH")
    if n\=="" then return n
  end
  return "0x"d2x(a)
::method dataName private
  use arg a
  n=""
  if self~machine\==.nil then if self~machine~program\==.nil then n=self~machine~program~nameOf(a,"DATA")
  if n=="" then n=self~placeName("DATA",a)
  if n=="" then n="0x"d2x(a)
  return n

/* ---- data memory: registers, the core's own I/O registers, peripherals, RAM ---- */
::method fetch                             /* one byte; kx says whether it has a value */
  expose data wide
  use arg a
  if a<32 then return self~copy("R"a)
  if a<=95 then if a>=91 then do
    self~kx="1"
    select case a
      when 95 then return self~sreg
      when 94 then return self~at("SP")%256
      when 93 then return self~at("SP")//256
      when 92 then if wide=3 then return self~at("EIND")
      otherwise if wide=3 then return self~at("RAMPZ")
    end
  end
  v=c2d(data~read(a,1)); self~kx=data~known
  return v
::method keep
  expose data wide top
  use arg a,v,k="1"
  if a<32 then do; self~put("R"a,v,k); return; end
  if a<=95 then if a>=91 then do
    if k="0" then self~uninitialised("the value written to" self~placeName("DATA",a))
    select case a
      when 95 then do; self~putSreg(v); return; end
      when 94 then do; self~moveStack(v*256+self~at("SP")//256); return; end
      when 93 then do; self~moveStack(self~at("SP")%256*256+v); return; end
      when 92 then if wide=3 then do; self~set("EIND",v//2); return; end
      otherwise if wide=3 then do; self~set("RAMPZ",v//2); return; end
    end
  end
  data~write(a,d2c(v),k)
::method moveStack private
  use arg v
  self~put("SP",v)
::method pushByte private
  expose data soc
  use arg v,k="1"
  sp=self~at("SP")
  if soc\==.nil then if sp<=soc~variablesEnd then if sp>0 then call fault "STACK_OVERFLOW","the stack reaches" self~machine~where(sp,"DATA")", where the variables of the program are","On the real chip it now silently overwrites them. They end at 0x"d2x(soc~variablesEnd)", the RAM at 0x"d2x(self~ramEnd)"."
  self~keep(sp,v,k)
  self~put("SP",wrap(sp-1,2))
::method popByte private
  sp=wrap(self~at("SP")+1,2)
  v=self~fetch(sp)
  self~put("SP",sp)
  return v
::method pushWords private                 /* a return address: low byte first */
  expose wide
  use arg w
  do wide; self~pushByte(w//256); w=w%256; end
::method popWords private
  expose wide
  w=0
  do wide
    v=self~popByte
    if self~kx="0" then self~uninitialised("the return address on the stack")
    w=w*256+v
  end
  return w

/* ---- running ---- */
::method execute
  use arg i
  held=self~at("HOLD")
  self~set("PC",i~address+i~length)
  self~set("CYCLES",self~at("CYCLES")+i~size)
  .message~new(self,i~op,"A",.array~of(i~rep,i))~send
  if held then self~set("HOLD",0)            /* the instruction after SEI or RETI has now run */
::method slower private
  use arg n=1
  self~set("CYCLES",self~at("CYCLES")+n)
::method pendingInterrupt                  /* asked by the machine between two instructions */
  expose soc
  if soc==.nil then return .nil
  if self~at("I")=0 then return .nil
  if self~at("HOLD") then return .nil
  v=soc~pending
  if v=0 then return .nil
  i=.AsmInstruction~new(self~pc)
  i~op="OP_INTERRUPT"; i~mnemonic="INTERRUPT"; i~text="<"soc~file~vectorName(v)">"; i~rep=v; i~size=4; i~length=0
  return i
::method op_interrupt                      /* the chip calls the handler: address on the stack, I off, jump to the vector */
  expose soc wide
  use arg v,i
  back=self~pc
  self~slower(wide-2)
  self~pushWords(back%2)
  saved=.array~new
  if self~checkAbi then do; do k=0 to 31; x=self~register("R"k); saved~append(.array~of("R"k,x[1],x[2])); end; saved~append(.array~of("SREG",self~sreg,"1")); end
  self~set("FRAMES",.AsmFrame~new(self~at("FRAMES"),back,self~at("SP"),saved,self~machine~program~lineAt(back)))
  self~set("I",0)
  soc~taken(v)
  at=v*soc~file~value("vectorbytes")
  self~set("PC",at)
  if self~memory~regionAt(at)==.nil then call fault "NO_HANDLER","the interrupt" soc~file~vectorName(v) "is enabled and has come, and there is no program at its vector," self~machine~where(at,"FLASH"),"Write a handler at that address, or leave the interrupt off."
::method nz private
  use arg r
  self~set("N",r>127); self~set("Z",r=0)
::method signs private                     /* S from N and V */
  self~set("S",self~at("N")\=self~at("V"))
::method number private                    /* a register something is computed from */
  use arg n
  return self~need("R"n)
::method sum private
  use arg d,b,c
  a=self~number(d); r=a+b+c
  self~set("H",a//16+b//16+c>15); self~set("C",r>255); r=r//256
  self~set("V",(a>127)=(b>127) & (r>127)\=(a>127)); self~nz(r); self~signs
  self~put("R"d,r)
::method difference private                /* -> the result; keepZ: Z can only stay */
  use arg a,b,c,keepZ
  r=a-b-c
  self~set("H",a//16-b//16-c<0); self~set("C",r<0); if r<0 then r=r+256
  self~set("V",(a>127)\=(b>127) & (r>127)\=(a>127))
  z=self~at("Z"); self~nz(r); self~signs
  if keepZ then if r=0 then self~set("Z",z)
  return r
::method op_add; use arg o; self~sum(o["d"],self~number(o["r"]),0)
::method op_adc; use arg o; self~sum(o["d"],self~number(o["r"]),self~at("C"))
::method op_sub
  use arg o
  if o["d"]=o["r"] then do; self~put("R"o["d"],self~difference(0,0,0,.false)); return; end      /* 0, whatever it was */
  self~put("R"o["d"],self~difference(self~number(o["d"]),self~number(o["r"]),0,.false))
::method op_subi; use arg o; self~put("R"o["d"],self~difference(self~number(o["d"]),o["K"],0,.false))
::method op_sbc
  use arg o
  if o["d"]=o["r"] then do; self~put("R"o["d"],self~difference(0,0,self~at("C"),.true)); return; end
  self~put("R"o["d"],self~difference(self~number(o["d"]),self~number(o["r"]),self~at("C"),.true))
::method op_sbci; use arg o; self~put("R"o["d"],self~difference(self~number(o["d"]),o["K"],self~at("C"),.true))
::method op_cp; use arg o; self~difference(self~number(o["d"]),self~number(o["r"]),0,.false)
::method op_cpc; use arg o; self~difference(self~number(o["d"]),self~number(o["r"]),self~at("C"),.true)
::method op_cpi; use arg o; self~difference(self~number(o["d"]),o["K"],0,.false)
::method pair private
  use arg n
  return self~number(n)+256*self~number(n+1)
::method putPair private
  use arg n,v
  self~put("R"n,v//256); self~put("R"n+1,v%256)
::method op_adiw
  use arg o
  a=self~pair(o["d"]); r=(a+o["K"])//65536
  self~set("V",a<32768 & r>32767); self~set("C",a>32767 & r<32768); self~set("N",r>32767); self~set("Z",r=0); self~signs
  self~putPair(o["d"],r)
::method op_sbiw
  use arg o
  a=self~pair(o["d"]); r=wrap(a-o["K"],2)
  self~set("V",a>32767 & r<32768); self~set("C",r>32767 & a<32768); self~set("N",r>32767); self~set("Z",r=0); self~signs
  self~putPair(o["d"],r)
::method logic private
  use arg d,r
  self~set("V",0); self~nz(r); self~signs; self~put("R"d,r)
::method op_and
  use arg o
  if o["d"]=o["r"] then r=self~number(o["d"]); else r=band(self~number(o["d"]),self~number(o["r"]),1)
  self~logic(o["d"],r)
::method op_andi
  use arg o
  if o["K"]=0 then self~logic(o["d"],0)
  else self~logic(o["d"],band(self~number(o["d"]),o["K"],1))
::method op_or; use arg o; self~logic(o["d"],bor(self~number(o["d"]),self~number(o["r"]),1))
::method op_ori
  use arg o
  if o["K"]=255 then self~logic(o["d"],255)
  else self~logic(o["d"],bor(self~number(o["d"]),o["K"],1))
::method op_eor
  use arg o
  if o["d"]=o["r"] then self~logic(o["d"],0)                 /* CLR */
  else self~logic(o["d"],bxor(self~number(o["d"]),self~number(o["r"]),1))
::method op_com; use arg o; self~set("C",1); self~logic(o["d"],255-self~number(o["d"]))
::method op_neg; use arg o; self~put("R"o["d"],self~difference(0,self~number(o["d"]),0,.false))
::method op_inc; use arg o; r=(self~number(o["d"])+1)//256; self~set("V",r=128); self~nz(r); self~signs; self~put("R"o["d"],r)
::method op_dec; use arg o; r=(self~number(o["d"])+255)//256; self~set("V",r=127); self~nz(r); self~signs; self~put("R"o["d"],r)
::method product private
  use arg p,shift
  p=wrap(p,2); self~set("C",p>32767)
  if shift then p=p*2//65536
  self~set("Z",p=0); self~putPair(0,p)
::method op_mul; use arg o; self~product(self~number(o["d"])*self~number(o["r"]),.false)
::method op_muls; use arg o; self~product(signed(self~number(o["d"]),1)*signed(self~number(o["r"]),1),.false)
::method op_mulsu; use arg o; self~product(signed(self~number(o["d"]),1)*self~number(o["r"]),.false)
::method op_fmul; use arg o; self~product(self~number(o["d"])*self~number(o["r"]),.true)
::method op_fmuls; use arg o; self~product(signed(self~number(o["d"]),1)*signed(self~number(o["r"]),1),.true)
::method op_fmulsu; use arg o; self~product(signed(self~number(o["d"]),1)*self~number(o["r"]),.true)
::method shifted private                   /* right by one; top comes in */
  use arg d,top
  a=self~number(d); r=a%2+128*top
  self~set("C",a//2); self~nz(r); self~set("V",self~at("N")\=self~at("C")); self~signs
  self~put("R"d,r)
::method op_lsr; use arg o; self~shifted(o["d"],0)
::method op_ror; use arg o; self~shifted(o["d"],self~at("C"))
::method op_asr; use arg o; self~shifted(o["d"],self~number(o["d"])%128)
::method op_swap; use arg o; a=self~number(o["d"]); self~put("R"o["d"],a//16*16+a%16)
::method op_bset; use arg o; self~setFlag(o["s"],1)
::method op_bclr; use arg o; self~setFlag(o["s"],0)
::method setFlag private
  use arg s,v
  f="C Z N V S H T I"~word(s+1)
  if f="I" & v=1 then if self~at("I")=0 then self~set("HOLD",1)
  self~set(f,v)
::method op_bst; use arg o; self~set("T",self~number(o["r"])%2**o["b"]//2)
::method op_bld
  use arg o
  a=self~number(o["d"]); p=2**o["b"]
  self~put("R"o["d"],a-a%p//2*p+self~at("T")*p)
::method op_nop; return
/* ---- moving ---- */
::method op_mov; use arg o; v=self~copy("R"o["r"]); self~put("R"o["d"],v,self~kx)
::method op_movw; use arg o; do i=0 to 1; v=self~copy("R"o["r"]+i); self~put("R"o["d"]+i,v,self~kx); end
::method op_ldi; use arg o; self~put("R"o["d"],o["K"])
::method op_lds; use arg o; v=self~fetch(o["k"]); self~put("R"o["d"],v,self~kx)
::method op_sts; use arg o; v=self~copy("R"o["r"]); self~keep(o["k"],v,self~kx)
::method pointer private                   /* X, Y or Z with + or -, or a displacement */
  use arg what,q
  n=26+2*(pos(what~translate(" ","+-")~strip~left(1),"XYZ")-1)
  a=self~pair(n)
  if q\==.nil then return wrap(a+q,2)
  if what~left(1)="-" then do; a=wrap(a-1,2); self~putPair(n,a); end
  else if what~right(1)="+" then self~putPair(n,wrap(a+1,2))
  return a
::method clash private                     /* the manual leaves these undefined */
  use arg what,r
  n=26+2*(pos(what~translate(" ","+-")~strip~left(1),"XYZ")-1)
  if what~length=2 then if r=n | r=n+1 then call fault "UNDEFINED_RESULT","uses r"r "together with" what", which is made of r"n "and r"n+1,"The manual leaves the result undefined."
::method op_ld
  use arg o,i
  w=i~form~operands[2]; self~clash(w,o["d"])
  v=self~fetch(self~pointer(w,.nil)); self~put("R"o["d"],v,self~kx)
::method op_ldd; use arg o,i; v=self~fetch(self~pointer(i~form~operands[2]~left(1),o["q"])); self~put("R"o["d"],v,self~kx)
::method op_st
  use arg o,i
  w=i~form~operands[1]; self~clash(w,o["r"])
  v=self~copy("R"o["r"]); k=self~kx; self~keep(self~pointer(w,.nil),v,k)
::method op_std; use arg o,i; v=self~copy("R"o["r"]); k=self~kx; self~keep(self~pointer(i~form~operands[1]~left(1),o["q"]),v,k)
::method op_lpm; use arg o,i; self~fromFlash(o,i,0)
::method op_elpm; use arg o,i; self~fromFlash(o,i,self~at("RAMPZ")*65536)
::method fromFlash private
  use arg o,i,high
  z=self~pair(30); a=high+z; d=0
  if i~form~operands~items>0 then d=o["d"]
  if i~form~operands~items>0 then self~clash(i~form~operands[2],d)
  v=c2d(self~memory~read(a,1)); self~put("R"d,v,self~memory~known)
  if i~form~operands~items>0 then if i~form~operands[2]=="Z+" then do
    a=a+1; self~putPair(30,a//65536)
    if i~mnemonic="ELPM" then self~set("RAMPZ",a%65536//2)
  end
::method op_in; use arg o; v=self~fetch(o["A"]+32); self~put("R"o["d"],v,self~kx)
::method op_out; use arg o; v=self~copy("R"o["r"]); self~keep(o["A"]+32,v,self~kx)
::method op_push; use arg o; v=self~copy("R"o["r"]); self~pushByte(v,self~kx)
::method op_pop; use arg o; v=self~popByte; self~put("R"o["d"],v,self~kx)
::method op_sbi; expose soc; use arg o; soc~putBit(o["A"]+32,o["b"],1)
::method op_cbi; expose soc; use arg o; soc~putBit(o["A"]+32,o["b"],0)
/* ---- going elsewhere ---- */
::method goes private
  use arg a
  self~set("PC",a)
::method waits private                     /* a jump to itself: only an interrupt can end this */
  expose soc
  use arg at,n
  if self~pc\=at then return
  if soc==.nil then return
  t=.nil
  if self~at("I") then t=soc~untilWake(0)
  if t==.nil then do; self~environment~set("EXIT",0); return; end
  if t>0 then self~slower((t+n-1)%n*n)
::method op_rjmp
  use arg o,i
  self~goes(o["k"])
  if o["k"]=i~address then self~waits(i~address,2)
::method op_jmp
  use arg o,i
  self~goes(o["k"])
  if o["k"]=i~address then self~waits(i~address,3)
::method indirect private
  expose flash
  use arg high
  a=2*(high*65536+self~pair(30))
  return a//flash
::method op_ijmp
  a=self~indirect(0)
  if \self~jumpedBack(a) then nop
  self~goes(a)
::method op_eijmp; self~goes(self~indirect(self~at("EIND")))
::method calls private
  expose wide
  use arg a
  back=self~pc
  self~slower(wide-2)
  self~pushWords(back%2)
  if a\=back then self~pushFrame(back,self~at("SP"))         /* RCALL to the next instruction only makes room on the stack */
  self~goes(a)
::method op_rcall; use arg o; self~calls(o["k"])
::method op_call; use arg o; self~calls(o["k"])
::method op_icall; self~calls(self~indirect(0))
::method op_eicall; self~calls(self~indirect(self~at("EIND")))
::method op_ret
  expose wide
  self~slower(wide-2)
  sp=self~at("SP"); a=2*self~popWords
  self~popFrame(a,sp,"RET")
  self~goes(a)
::method op_reti
  expose wide
  self~slower(wide-2)
  f=self~at("FRAMES"); sp=self~at("SP"); a=2*self~popWords
  if f\==.nil then if f~saved~items=33 then do            /* a handler leaves everything as it was, SREG too */
    if a=f~returnAddress & sp=f~sp then do s over f~saved
      now=self~register(s[1]); if s[1]=="SREG" then now[1]=now[1]//128+128          /* the chip itself has cleared I */
      if now[1]\==s[2] | now[2]\==s[3] then self~machine~note("HANDLER_CHANGED",s[1] "is not what it was when the interrupt came. The program that was interrupted knows nothing of it: save and restore" s[1] "in the handler"||copies(", or keep that register for handlers alone",s[1]\=="SREG")".")
    end
    f=.AsmFrame~new(f~parent,f~returnAddress,f~sp,.array~new,f~line); self~set("FRAMES",f)
  end
  self~popFrame(a,sp,"RETI")
  if self~at("I")=0 then self~set("HOLD",1)
  self~set("I",1); self~goes(a)
::method branch private
  use arg o,yes
  if yes then do; self~slower; self~goes(o["k"]); end
::method op_brbs; use arg o; self~branch(o,self~at("C Z N V S H T I"~word(o["s"]+1))=1)
::method op_brbc; use arg o; self~branch(o,self~at("C Z N V S H T I"~word(o["s"]+1))=0)
::method skip private
  use arg yes
  if \yes then return
  a=self~pc; w=self~memory~fetchCode(a,2); w=c2d(w~reverse); n=1
  long=(band(w,x2d("FC0F"),2)=x2d("9000")) | (band(w,x2d("FE0C"),2)=x2d("940C"))
  self~slower(1+long); self~goes(a+2+2*long)
::method op_cpse; use arg o; self~skip(self~number(o["d"])=self~number(o["r"]))
::method op_sbrc; use arg o; self~skip(self~number(o["r"])%2**o["b"]//2=0)
::method op_sbrs; use arg o; self~skip(self~number(o["r"])%2**o["b"]//2=1)
::method op_sbic; expose soc; use arg o; self~skip(soc~bit(o["A"]+32,o["b"])=0)
::method op_sbis; expose soc; use arg o; self~skip(soc~bit(o["A"]+32,o["b"])=1)
::method op_wdr; expose soc; if soc\==.nil then soc~kick
::method op_sleep
  expose soc
  if soc==.nil then return
  v=soc~get("SMCR")
  if v//2=0 then return                     /* SE is 0: nothing happens */
  t=.nil
  if self~at("I") then t=soc~untilWake(v%2//8)
  if t==.nil then do; self~environment~set("EXIT",0); return; end        /* nothing can wake it any more */
  if t>0 then self~slower(t)
  self~slower(4)                            /* the manual: four clocks to wake up */

/* ---- the board: memories as the chip has them, the peripherals in place ---- */
::class AvrBoard public subclass AsmEnvironment
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("the chip on a board",0,x2d("1FFFE"),input)
::method exitAdvice
  return "CLI and a jump to itself, or SLEEP with interrupts off"
::method prepare
  use arg program
  m=self~machine; cpu=m~cpu; file=cpu~file; data=m~memoryNamed("DATA"); e=m~memoryNamed("EEPROM")
  parse value file~value("ram") with a n
  end_=0; flash=0
  do s over program~segments
    if s~space=="DATA" then end_=max(end_,s~base+s~size-1)
    if s~space=="FLASH" then flash=max(flash,s~base+s~size)
    if s~space=="EEPROM" then if s~base+s~size>file~value("eeprom") then call fault "DOES_NOT_FIT","the EEPROM has" file~value("eeprom") "bytes"
  end
  if flash>file~value("flash") then call fault "DOES_NOT_FIT","the program ends at 0x"d2x(flash)", and the" file~title "has" file~value("flash") "bytes of flash"
  if end_>=a+n then call fault "DOES_NOT_FIT","the variables end at 0x"d2x(end_)", and the RAM of the" file~title "at 0x"d2x(a+n-1)
  data~map(a,n,"rw","the RAM")
  size=file~value("eeprom")
  used=e~regions
  if used~items=0 then do; e~map(0,size,"rw","the EEPROM"); e~poke(0,copies("FF"x,size)); end
  else do
    last=used[1]~top; keep=e~peek(0,last)
    if used[1]~base>0 | used~items>1 then call fault "NOT_MODELLED","starts its EEPROM at an address other than 0"
    e~map(last,size-last,"rw","the rest of the EEPROM"); e~poke(last,copies("FF"x,size-last))
  end
  o=.directory~new; o["variablesEnd"]=end_
  m~attach(.AvrSoc~new(file,o),file~registers[1]~address,"DATA")
  back=""; if \program~startsProcess then back=self~returnAddress
  cpu~reset(program~entry,0,back)

/* ---- the assembler: as avr-as, with the names of the chip file; .VECTOR NAME starts a handler's place ---- */
::class AvrAssembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::method init
  expose cpu file aliases now counters names io
  use arg cpu
  self~init:super(cpu~instructionSet,.array~of(";","//"),0,2)
  file=cpu~file; aliases=.directory~new; names=.directory~new; now="FLASH"; io=.false
  do p over "XL=26 XH=27 YL=28 YH=29 ZL=30 ZH=31"~makearray(" "); parse var p a "=" b; aliases[a]=b; end
::method startPass
  expose now counters
  now="FLASH"; counters=.directory~new; counters["FLASH"]=0; counters["EEPROM"]=0
  parse value self~ramStart with a; counters["DATA"]=a
  self~startPass:super
::method ramStart private
  expose file
  return file~value("ram")~word(1)
::method registerNumber private            /* r5, XL, or a name given with .DEF; -1 when it is none */
  expose aliases
  use arg t
  u=t~strip~upper
  if aliases[u]\==.nil then return aliases[u]
  if u~left(1)="R" then if u~length<4 then if u~substr(2)~datatype("W") then if u~substr(2)>=0 & u~substr(2)<32 then return u~substr(2)~trunc
  return -1
::method isRegister
  use arg w
  if wordpos(w~upper,"X Y Z")>0 then return .true
  return self~registerNumber(w)>=0
::method known
  use arg w
  return self~known:super(w) | self~short(w~upper)\==.nil
::method isInstruction
  use arg w
  return self~instructionSet~isKnown(w) | self~short(w~upper)\==.nil
::method short private                     /* mnemonics that stand for another instruction */
  use arg m
  p=wordpos(m,"BRCS BREQ BRMI BRVS BRLT BRHS BRTS BRIE BRLO")
  if p>0 then return "BRBS" (p-1)//8
  p=wordpos(m,"BRCC BRNE BRPL BRVC BRGE BRHC BRTC BRID BRSH")
  if p>0 then return "BRBC" (p-1)//8
  p=wordpos(m,"SEC SEZ SEN SEV SES SEH SET SEI"); if p>0 then return "BSET" p-1
  p=wordpos(m,"CLC CLZ CLN CLV CLS CLH CLT CLI"); if p>0 then return "BCLR" p-1
  p=wordpos(m,"LSL ROL TST CLR SER SBR CBR"); if p>0 then return "ADD ADC AND EOR LDI ORI ANDI"~word(p) "="
  return .nil
::method isDirective
  use arg m
  u=m~upper; if u~left(1)="." then u=u~substr(2)
  if wordpos(u,"SET")>0 & m~left(1)\="." then return .false         /* the instruction */
  if m~left(1)="." then if wordpos(u,"VECTOR DEF CSEG DSEG ESEG DEVICE INCLUDE NOLIST LIST")>0 then return .true
  return self~isDirective:super(m)
::method definesLabel
  use arg l
  if wordpos(l~mnemonic~upper,".VECTOR .DEF .EQU .SET .ORG")>0 then return .false
  return self~definesLabel:super(l)
::method spaceOf
  expose names
  use arg n
  if names[n]==.nil then return ""
  return names[n]
::method define
  expose names now
  use arg name,value,isLabel=.true,again=.false
  self~define:super(name,value,isLabel,again)
  names[self~fullName(name)]=now
::method symbol                            /* a register of the chip or one of its bits, unless the program has the name */
  expose file io
  use arg name
  if \self~hasSymbol(name) then do
    u=name~upper
    if u="RAMEND" then do; parse value file~value("ram") with a n; return a+n-1; end
    if u="FLASHEND" then return file~value("flash")-1
    if u="SREG" then return 95-32*io
    if u="SPL" then return 93-32*io
    if u="SPH" then return 94-32*io
    r=file~named(u)
    if r==.nil then if file~named(u"L")\==.nil then r=file~named(u"L")
    if r\==.nil then do
      if io then do
        if r~address>95 then call fault "NOT_ON_THIS_CHIP",name "is at 0x"d2x(r~address)", out of reach of IN, OUT and the bit instructions","Use LDS and STS."
        return r~address-32
      end
      return r~address
    end
    b=file~bitNamed(u); if b\==.nil then return b[2]
  end
  return self~symbol:super(name)
::method low                               /* lo8( hi8( hh8( pm_lo8( pm_hi8( low( high( _BV( _SFR_IO_ADDR( around an expression */
  expose io
  use arg t
  t=t~strip; u=t~upper
  if u~right(1)=")" then do f over "LO8 LOW HI8 HIGH HH8 PM_LO8 PM_HI8 PM_HH8 PM _BV _SFR_IO_ADDR _SFR_MEM_ADDR"~makearray(" ")
    if u~left(f~length+1)\==(f"(") then iterate
    d=0
    do i=f~length+1 to t~length            /* does this bracket close at the very end? */
      if t~subchar(i)="(" then d=d+1
      if t~subchar(i)=")" then do; d=d-1; if d=0 then leave; end
    end
    if i<t~length then iterate
    was=io; if f~left(4)="_SFR" then io=.false
    v=self~low(t~substr(f~length+2,t~length-f~length-2)); io=was
    if v=="?" then return v
    select case f
      when "LO8", "LOW" then return wrap(v,4)//256
      when "HI8", "HIGH" then return wrap(v,4)%256//256
      when "HH8" then return wrap(v,4)%65536//256
      when "PM" then return v%2
      when "PM_LO8" then return v%2//256
      when "PM_HI8" then return v%512//256
      when "PM_HH8" then return v%131072//256
      when "_BV" then return 2**v
      when "_SFR_IO_ADDR" then return v-32
      otherwise return v
    end
  end
  x=self~inside(t)
  return self~expression~value(x)
::method inside private                    /* _BV(TOIE1) and (1<<TOIE1) inside a longer expression */
  use arg t
  do while t~upper~pos("_BV(")>0
    p=t~upper~pos("_BV("); t=t~left(p-1)"(1<<"t~substr(p+4)
    d=1
    do i=p+4 to t~length
      if t~subchar(i)="(" then d=d+1
      if t~subchar(i)=")" then do; d=d-1; if d=0 then leave; end
    end
  end
  return t
::method directive
  expose now counters aliases file cpu
  use arg l
  m=l~mnemonic~upper; r=l~rest; if m~left(1)="." then m=m~substr(2)
  l~space=now
  select
    when wordpos(m,"CSEG TEXT DSEG DATA BSS ESEG SECTION")>0 then do
      counters[now]=self~here
      if m="SECTION" then m=r~translate(" ",",.")~word(1)~upper
      if wordpos(m,"DSEG DATA BSS NOINIT")>0 then now="DATA"
      else if m="ESEG" | m="EEPROM" then now="EEPROM"
      else now="FLASH"
      self~moveTo(counters[now])
      return ""
    end
    when m="VECTOR" then do
      if now\=="FLASH" then call fault "BAD_DIRECTIVE",".VECTOR belongs to program memory"
      n=r~strip~upper; if n~right(5)="_VECT" then n=n~left(n~length-5)
      if n="RESET" then v=0
      else do
        v=file~vectorOf(n)
        if v=0 then call fault "BAD_DIRECTIVE","there is no interrupt" r~strip "on the" file~title
      end
      if self~here>v*file~value("vectorbytes") then call fault "OVERLAP","the vector" n "is at 0x"d2x(v*file~value("vectorbytes"))", and the program is already past that"
      self~moveTo(v*file~value("vectorbytes"))
      return ""
    end
    when m="DEF" then do
      parse var r a "=" b
      n=self~registerNumber(b); if n<0 then call fault "BAD_DIRECTIVE",b "is not a register"
      aliases[a~strip~upper]=n
      return ""
    end
    when wordpos(m,"DEVICE INCLUDE NOLIST LIST")>0 then return ""
    when m="BYTE" & now=="DATA" then return .AsmReserve~new(self~expression~value(r))
    otherwise nop
  end
  b=self~directive:super(l)
  l~space=now
  if now="FLASH" then do; if l~group="data/rw" then l~group="constants/r"; end
  else l~group="variables/"
  if now="EEPROM" then l~group="EEPROM/rw"
  if now="DATA" then if \b~isA(.AsmReserve) then if b~length>0 then call fault "WRONG_SPACE","puts values into RAM, which nothing loads when the chip starts","Reserve with .byte or .space N here, keep the values in program memory, and copy them."
  return b
::method encode
  expose io now
  use arg l
  if now\=="FLASH" then call fault "WRONG_SPACE","an instruction in" now"; instructions live in program memory","Go back with .text or .cseg."
  l~group="code/rx"; l~space="FLASH"; m=l~mnemonic; ops=self~splitOperands(l~rest); io=.false
  s=self~short(m)
  if s\==.nil then do
    parse var s m x
    select
      when x\=="=" then ops~insert(x,.nil)
      when m="LDI" then ops~append("255")
      when l~mnemonic="CBR" then ops[2]="255-(("ops[2]")&255)"
      when m="ORI" | l~mnemonic="CBR" then nop
      otherwise ops~append(ops[1])
    end
  end
  p=self~instructionSet~published(m)
  if p==.nil then self~unknownMnemonic(m)
  io=(wordpos(m,"IN OUT SBI CBI SBIC SBIS")>0)
  forms=p~forms; other="LD LDD LDD LD ST STD STD ST"
  if wordpos(m,"LD LDD ST STD")>0 then forms=self~instructionSet~published(m~left(2))~forms~union(self~instructionSet~published(m~left(2)"D")~forms)
  do f over forms
    v=self~fields(f,ops,l)
    if v==.nil then iterate
    b=f~chip[1]~put(v); out=""
    do i=1 to b~length by 2; out=out||b~substr(i,2)~reverse; end
    return out
  end
  self~noForm(l,p~forms)
::method fields private                    /* the values for a form, or .nil when the operands do not look like it */
  expose cpu file
  use arg f,ops,l
  w=f~operands
  if w~items\=ops~items then return .nil
  d=.directory~new
  do i=1 to w~items                         /* first the look */
    t=ops[i]~strip; o=w[i]; r=self~registerNumber(t~strip); u=t~upper~space(0)
    if o~left(1)=="R" then do
      if o=="Rp" | o=="Re" | o=="Rf" then if t~pos(":")>0 then r=self~registerNumber(t~substr(t~pos(":")+1))
      if r<0 then return .nil
    end
    else if o=="Y+q" | o=="Z+q" then do; if u~left(1)\==o~left(1) then return .nil; if u~length>1 & u~left(2)\==o~left(2) | u==o~left(2) then return .nil; end
    else if pos(o~left(1),"XYZ-")>0 then do; if u\==o then return .nil; end
    else if r>=0 | wordpos(u,"X Y Z X+ Y+ Z+ -X -Y -Z")>0 then return .nil
  end
  do i=1 to w~items
    t=ops[i]~strip; o=w[i]; r=self~registerNumber(t)
    if t~pos(":")>0 then r=self~registerNumber(t~substr(t~pos(":")+1))
    select case o
      when "Rd", "Rr" then d[o~right(1)~lower]=r
      when "Rh" then d["d"]=self~upperHalf(r,16,31,t,l)-16
      when "Rs" then d["r"]=self~upperHalf(r,16,31,t,l)-16
      when "Rm" then d["d"]=self~upperHalf(r,16,23,t,l)-16
      when "Rn" then d["r"]=self~upperHalf(r,16,23,t,l)-16
      when "Rp" then do; if r<24 | r//2=1 then call fault "BAD_OPERAND",l~mnemonic "works on r24, r26, r28 or r30, not on" t; d["d"]=(r-24)/2; end
      when "Re", "Rf" then do; if r//2=1 then call fault "BAD_OPERAND","MOVW works on pairs that begin with an even register, not on" t; d["dr"~substr(1+(o=="Rf"),1)]=r/2; end
      when "K" then do
        top=255; low=-128; if f~instruction~mnemonic="ADIW" | f~instruction~mnemonic="SBIW" then do; top=63; low=0; end
        d["K"]=self~ranged(self~low(t),low,top,t)
      end
      when "b", "s" then d[o]=self~ranged(self~low(t),0,7,"the bit" t)
      when "A" then d["A"]=self~ranged(self~low(t),0,31+32*(f~chip[1]~fields["A"]~items=6),"the I/O address" t)
      when "q" then nop
      when "Y+q", "Z+q" then do
        q=t~substr(2)~strip; if q=="" then q=0; else q=self~low(q~substr(2))
        d["q"]=self~ranged(q,0,63,"the displacement")
      end
      when "k" then do
        v=self~low(t)
        if f~chip[1]~size=32 then do
          if w~items=1 then do; if v\=="?" then if v//2=1 then call fault "BAD_OPERAND","jumps to the odd address" t; if v\=="?" then v=v%2; d["k"]=self~ranged(v,0,4194303,"the address"); end
          else d["k"]=self~ranged(v,0,65535,"the address" t)
        end
        else do
          span=2048; if w~items>1 then span=64
          if v=="?" then d["k"]=0
          else do
            z=v-self~here-2
            if z//2\=0 then call fault "BAD_OPERAND","jumps to the odd address" t
            h=""; if span=64 then h="Branch over a RJMP with the opposite condition."; else h="Use JMP or CALL."
            if z%2<-span | z%2>=span then call fault "OUT_OF_RANGE",t "is" z%2 "words away;" l~mnemonic "reaches" (-span) "to" span-1,h
            d["k"]=z%2
          end
        end
      end
      otherwise nop
    end
  end
  return d
::method upperHalf private
  use arg r,a,b,t,l
  if r<a | r>b then call fault "BAD_OPERAND",l~mnemonic "takes registers r"||a "to r"||b "only, not" t,"Copy it with MOV first."
  return r
::method build
  expose file
  use arg program
  self~layoutSegments(program)
  do s over program~segments; if s~space=="DATA" then s~perm=""; end
  do r over file~registers
    if program~symbols[r~name]==.nil then do; program~symbols[r~name]=r~address; program~spaces[r~name]="DATA"; end
  end
  code=.false; do l over program~listing; if l~isCode then code=.true; end
  if \code then call fault "NO_CODE","there is no instruction in this program"
  first=.false
  do l over program~listing; if l~isCode then if l~address=0 then first=.true; end
  main=.nil
  do n over .array~of("main","MAIN","Main"); if program~symbols[n]\==.nil then if program~spaces[n]=="FLASH" then main=n; end
  called=.false; if main\==.nil then if program~symbols[main]=0 then called=.true          /* main at 0: call it like a function */
  if first & \called then do; program~entry=0; program~entryName="reset"; program~startsProcess=.true; return; end
  if main==.nil then call fault "NO_CODE","there is no instruction at the reset address 0, and no label main"
  program~entry=program~symbols[main]; program~entryName=main
