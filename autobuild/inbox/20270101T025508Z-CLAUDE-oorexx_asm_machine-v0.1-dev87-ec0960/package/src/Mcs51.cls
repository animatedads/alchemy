/* Mcs51.cls - the Intel 8051 family as a CPU module, its assembler, and a board with a serial port.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * This chip has four memories, and the same number means a different byte in each:
 *   CODE    the program and its constants          instructions, MOVC
 *   IRAM    256 bytes: registers, variables, stack direct below 80h, @R0 @R1
 *   SFR     the special function registers         direct from 80h
 *   XDATA   external memory                        MOVX
 * Each is a memory module of its own.  Reaching into the wrong one is refused by name, on paper where the
 * assembler can see it and while running where it cannot. */
::requires "AsmPlain.cls"
::options digits 45

::routine sfrTable                         /* name address value after reset */
  return .array~of("P0 80 FF","SP 81 07","DPL 82 00","DPH 83 00","PCON 87 00","TCON 88 00","TMOD 89 00","TL0 8A 00","TL1 8B 00","TH0 8C 00","TH1 8D 00","P1 90 FF","SCON 98 00","SBUF 99 ??","P2 A0 FF","IE A8 00","P3 B0 FF","IP B8 00","T2CON C8 00","RCAP2L CA 00","RCAP2H CB 00","TL2 CC 00","TH2 CD 00","PSW D0 00","ACC E0 00","B F0 00")
::routine bitTable                         /* bit names, by address */
  return "IT0 88 IE0 89 IT1 8A IE1 8B TR0 8C TF0 8D TR1 8E TF1 8F RI 98 TI 99 RB8 9A TB8 9B REN 9C SM2 9D SM1 9E SM0 9F EX0 A8 ET0 A9 EX1 AA ET1 AB ES AC ET2 AD EA AF RXD B0 TXD B1 INT0 B2 INT1 B3 T0 B4 T1 B5 WR B6 RD B7 PX0 B8 PT0 B9 PX1 BA PT1 BB PS BC PT2 BD P D0 OV D2 RS0 D3 RS1 D4 F0 D5 AC D6 CY D7"
::routine flagBits                         /* PSW, bit 7 first */
  return "CY AC F0 RS1 RS0 OV F1 P"

::class Mcs51Form public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute form get
::attribute words get
::attribute cells get
::attribute cycles get
::attribute mnemonic get
::method init
  expose form words cells cycles mnemonic
  use arg form
  mnemonic=form~instruction~mnemonic; words=form~operands
  cells=form~encoding~makearray(" "); cycles=cells[cells~items]; cells~delete(cells~items)
  if cells[1]~length=2 then cells[1]=x2b(cells[1])

::class Mcs51 public subclass AsmPlainCpu
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute owners                         /* IRAM address -> the variable reserved there */
::method init
  expose table byMnemonic sfrNames owners
  use arg set
  self~init:super("Intel 8051",set,16)
  table=.array~new(256); byMnemonic=.directory~new; sfrNames=.directory~new; owners=.directory~new
  do p over set~instructions
    all=.array~new
    do f over p~forms
      z=.Mcs51Form~new(f); all~append(z)
      c=z~cells[1]; free=c~countstr("r")+c~countstr("i")+c~countstr("a")
      do v=0 to 2**free-1
        b=x2b(d2x(v,2))~right(free,"0"); t=c
        do while t~verify("01","N")>0
          t=t~overlay(b~left(1),t~verify("01","N")); b=b~substr(2)
        end
        if free=0 then t=c
        k=x2d(b2x(t))+1
        if table[k]\==.nil then call fault "BAD_INSTRUCTION_SET",p~mnemonic "and" table[k]~mnemonic "share the byte" b2x(t)
        table[k]=z
      end
    end
    byMnemonic[p~mnemonic]=all
  end
  do s over sfrTable(); sfrNames[x2d(s~word(2))]=s~word(1); end
  self~powerUp
::method formsFor
  expose byMnemonic
  use arg m
  return byMnemonic[m]
::method spaces
  return .array~of("CODE","IRAM","SFR","XDATA")
::method connected
  expose iram sfr xdata
  iram=self~machine~memoryNamed("IRAM"); sfr=self~machine~memoryNamed("SFR"); xdata=self~machine~memoryNamed("XDATA")
::method placeName
  expose sfrNames
  use arg space,a
  if space=="SFR" then if sfrNames[a]\==.nil then return sfrNames[a]
  if space=="IRAM" then if a<32 then return "R"a//8 "of bank" a%8
  return ""
::method reachedBy
  use arg space
  select case space
    when "CODE" then return "MOVC reads program memory"
    when "XDATA" then return "MOVX reaches external memory"
    when "IRAM" then return "MOV reaches internal memory, with @R0 or @R1 above 7Fh"
    otherwise return "a direct address reaches it"
  end
::method registerNames
  return "A B DPTR SP R0 R1 R2 R3 R4 R5 R6 R7"~makearray(" ")
::method registerSize
  use arg r=""
  if r=="DPTR" then return 2
  return 1
::method stackPointer
  return "SP"
::method flagNames
  return "CY AC OV P"~makearray(" ")
::method parseRegister
  use arg t
  t=t~upper~strip
  if t="ACC" then t="A"
  if self~registerNames~hasItem(t) then return .array~of(t,self~registerSize(t),.false)
  return .nil
::method placeOf                           /* R0 to R7 are bytes of IRAM */
  expose iram
  use arg r
  if r~length=2 then if r~left(1)="R" then return .array~of(iram,self~bank+r~right(1))
  return .array~of(self,r)
::method register
  expose iram
  use arg r
  if r~length=2 then if r~left(1)="R" then do
    if \iram~isA(.AsmMemory) then return .array~of(0,"0")
    d=iram~peek(self~bank+r~right(1),1)
    return .array~of(c2d(d~left(1)),d~right(1))
  end
  return self~register:super(r)
::method setRegister
  expose iram
  use arg r,v
  if r~length=2 then if r~left(1)="R" then do
    iram~poke(self~bank+r~right(1),d2c(wrap(v,1)))
    return
  end
  if r=="A" then self~putA(wrap(v,1))
  else self~setRegister:super(r,v)
::method resultValue
  v=self~register("A")
  if v[2]="0" then return .nil
  return v[1]
::method powerUp private
  do f over flagBits()~makearray(" "); self~set(f,0); end
  self~set("A",0); self~set("K.A","1"); self~set("B",0); self~set("K.B","1")
  self~set("DPTR",0); self~set("K.DPTR","11"); self~set("SP",7); self~set("K.SP","1"); self~set("STACKBASE",7); self~set("STACKCHOSEN",0)
  self~set("CYCLES",0); self~set("FRAMES",.nil)
::method reset
  use arg entry,stackTop,returnAddress
  self~powerUp
  self~set("PC",entry)
  if returnAddress\=="" then self~pushFrame(returnAddress,255-self~at("SP"))
::method bank
  return self~at("RS1")*16+self~at("RS0")*8

/* ---- decoding ---- */
::method decode
  expose table
  use arg address
  b=self~memory~fetchCode(address,3)
  z=table[c2d(b~left(1))+1]
  if z==.nil then call fault "ILLEGAL_INSTRUCTION","the byte" c2x(b~left(1)) "is not in the published instruction set of the 8051"
  n=z~cells~items
  if n>b~length then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  i=.AsmInstruction~new(address); i~form=z; i~length=n; i~bytes=b~left(n); i~mnemonic=z~mnemonic; i~op="OP_"z~mnemonic
  first=c2d(b~left(1)); d=.directory~new; k=0
  do c over z~cells; k=k+1; d[c]=c2d(b~subchar(k)); end
  after=wrap(address+n,2); text=""; which=0
  do w over z~words
    which=which+1
    select case w
      when "Rn" then do; o="R"first//8; t=o; end
      when "@Ri" then do; o="@"||first//2; t="@R"||first//2; end
      when "#data" then do; o="#"d["data"]; t=o; end
      when "#data16" then do; o="#"d["hi"]*256+d["lo"]; t=o; end
      when "direct" then do
        v=d["direct"]
        if d["src"]\==.nil then v=d["dst src"~word(which)]
        o="D"v; t=self~directText(v)
      end
      when "bit" then do; o="B"d["bit"]; t=self~bitText(d["bit"]); end
      when "/bit" then do; o="/"d["bit"]; t="/"self~bitText(d["bit"]); end
      when "rel" then do; o="T"wrap(after+signed(d["rel"],1),2); t=self~codeName(o~substr(2)); end
      when "addr11" then do; o="T"after-after//2048+first%32*256+d["low"]; t=self~codeName(o~substr(2)); end
      when "addr16" then do; o="T"d["hi"]*256+d["lo"]; t=self~codeName(o~substr(2)); end
      otherwise o=w; t=w
    end
    i~operands~append(o)
    if text\=="" then text=text","
    text=text||t
  end
  i~text=(i~mnemonic~lower text)~strip
  return i
::method codeName private
  use arg a
  if self~machine\==.nil then if self~machine~program\==.nil then do
    n=self~machine~program~nameOf(a,"CODE")
    if n\=="" then return n
  end
  return "0x"d2x(a)
::method directText private
  expose sfrNames
  use arg a
  n=""; space="IRAM"
  if a>127 then space="SFR"
  if self~machine\==.nil then if self~machine~program\==.nil then n=self~machine~program~nameOf(a,space)
  if n=="" then if sfrNames[a]\==.nil then n=sfrNames[a]
  if n\=="" then return n
  return "0x"d2x(a)
::method bitText private
  use arg b
  if self~machine\==.nil then if self~machine~program\==.nil then do
    n=self~machine~program~nameOf(b,"BIT")
    if n\=="" then return n
  end
  if b<128 then return "0x"d2x(32+b%8)"."||b//8
  return self~directText(b-b//8)"."||b//8

/* ---- reaching the memories ---- */
::method putA private                      /* P always tells the parity of A */
  use arg v,k="1"
  self~set("A",v); self~set("K.A",k)
  if k then self~set("P",x2b(d2x(v,2))~countstr("1")//2)
  else self~set("P","?")
::method psw private
  v=0
  do f over flagBits()~makearray(" ")
    if self~at(f)=="?" then self~flag(f)
    v=v*2+self~at(f)
  end
  return v
::method putPsw private                    /* P cannot be written */
  use arg v
  b=x2b(d2x(v,2)); i=0
  do f over flagBits()~makearray(" ")
    i=i+1
    if f\=="P" then self~set(f,b~subchar(i))
  end
  self~bankChosen
::method bankChosen private
  b=self~bank; from=self~at("STACKBASE")+1
  if b>0 then if from<b+8 then if self~at("SP")>=b then self~machine~note("BANK_ON_STACK","register bank" b%8 "is IRAM 0x"d2x(b)" to 0x"d2x(b+7)", where the stack is (it starts at 0x"d2x(from)"). Move the stack with MOV SP first.")
::method putSp private                     /* a program's own choice of stack */
  use arg v
  self~put("SP",v); self~set("STACKBASE",v); self~set("STACKCHOSEN",1)
::method direct                            /* a direct address: IRAM below 80h, SFR from 80h */
  expose iram sfr
  use arg a
  if a<128 then do
    v=c2d(iram~read(a,1)); self~kx=iram~known
    return v
  end
  select case a
    when 224 then return self~copy("A")
    when 240 then return self~copy("B")
    when 208 then do; self~kx="1"; return self~psw; end
    when 129 then return self~copy("SP")
    when 130 then do; self~kx=self~at("K.DPTR")~left(1); return self~at("DPTR")//256; end
    when 131 then do; self~kx=self~at("K.DPTR")~right(1); return self~at("DPTR")%256; end
    otherwise nop
  end
  sfr~check(a,1,"r")
  self~environment~reading(a)
  v=c2d(sfr~read(a,1)); self~kx=sfr~known
  return v
::method putDirect
  expose iram sfr
  use arg a,v,k="1"
  if a<128 then do
    self~putIram(a,v,k)
    return
  end
  select case a
    when 224 then self~putA(v,k)
    when 240 then self~put("B",v,k)
    when 130 then do; self~set("DPTR",self~at("DPTR")%256*256+v); self~set("K.DPTR",k||self~at("K.DPTR")~right(1)); end
    when 131 then do; self~set("DPTR",v*256+self~at("DPTR")//256); self~set("K.DPTR",self~at("K.DPTR")~left(1)k); end
    otherwise
      if \k then self~uninitialised("the value written to" sfr~where(a))
      if a=208 then self~putPsw(v)
      else if a=129 then self~putSp(v)
      else do
        sfr~check(a,1,"w")
        sfr~write(a,d2c(self~environment~writing(a,v)))
      end
  end
::method putIram private
  expose iram
  use arg a,v,k="1"
  if self~at("BITS" a)\==.nil then self~set("BITS" a,.nil)
  iram~write(a,d2c(v),k)
/* A variable of 8 flags is set bit by bit, so a byte of 20h to 2Fh may be known in part. */
::method bit private
  expose iram
  use arg b
  if b>127 then do
    a=b-b//8
    if a=208 then return self~flag(flagBits()~word(8-b//8))
    v=self~direct(a)
    if self~kx="0" then self~uninitialised(self~bitText(b))
    return v%2**(b//8)//2
  end
  a=32+b%8; v=c2d(iram~read(a,1))
  if iram~known="0" then do
    m=self~at("BITS" a)
    if m==.nil then m="00000000"
    if m~subchar(8-b//8)="0" then self~uninitialised("bit" self~bitText(b))
  end
  return v%2**(b//8)//2
::method putBit private
  expose iram
  use arg b,x
  p=2**(b//8)
  if b>127 then do
    a=b-b//8
    if a=208 then do
      f=flagBits()~word(8-b//8)
      if f\=="P" then self~set(f,x)
      if f~left(2)="RS" then self~bankChosen
      return
    end
    v=self~direct(a)
    if self~kx="0" then self~uninitialised(self~bitText(b))
    self~putDirect(a,v-v%p//2*p+x*p)
    return
  end
  a=32+b%8; v=c2d(iram~read(a,1)); known=iram~known; v=v-v%p//2*p+x*p
  if known="1" then do
    iram~write(a,d2c(v))
    return
  end
  m=self~at("BITS" a)
  if m==.nil then m="00000000"
  m=m~overlay("1",8-b//8)
  if m="11111111" then do; self~putIram(a,v); return; end
  self~set("BITS" a,m)
  iram~write(a,d2c(v),"0")
::method pointer private                   /* @R0 or @R1: always IRAM, also above 7Fh */
  use arg n
  return self~needReg(n)
::method needReg private
  expose iram
  use arg n
  v=c2d(iram~read(self~bank+n,1))
  if iram~known="0" then self~uninitialised("R"n)
  return v
::method get private                       /* any operand; kx says whether it has a value */
  expose iram
  use arg w
  c=w~left(1)
  select
    when w=="A" then return self~copy("A")
    when c="#" then do; self~kx="1"; return w~substr(2); end
    when c="R" then a=self~bank+w~substr(2)
    when c="@" then a=self~pointer(w~substr(2))
    otherwise return self~direct(w~substr(2))
  end
  v=c2d(iram~read(a,1)); self~kx=iram~known
  return v
::method value private                     /* an operand something is computed from */
  use arg w
  v=self~get(w)
  if self~kx~pos("0")>0 then self~uninitialised(self~operandName(w))
  return v
::method operandName private
  expose iram sfr
  use arg w
  select
    when w=="A" then return "A"
    when w~left(1)="R" then return w
    when w~left(1)="@" then return "the byte at" iram~where(self~pointer(w~substr(2)))
    when w~substr(2)>127 then return sfr~where(w~substr(2))
    otherwise return iram~where(w~substr(2))
  end
::method give private
  use arg w,v,k="1"
  c=w~left(1)
  select
    when w=="A" then self~putA(v,k)
    when c="R" then self~putIram(self~bank+w~substr(2),v,k)
    when c="@" then self~putIram(self~pointer(w~substr(2)),v,k)
    otherwise self~putDirect(w~substr(2),v,k)
  end

/* ---- the stack grows upward in IRAM ---- */
::method push private
  expose owners iram
  use arg v,k="1"
  s=self~at("SP")+1
  if s>255 then call fault "STACK_OVERFLOW","the stack grows past the last byte of internal RAM","On the real chip it wraps round to R0."
  o=owners[s]
  if o\==.nil then if o\==owners[self~at("STACKBASE")+1] | \self~at("STACKCHOSEN") then call fault "STACK_ON_VARIABLE","the stack reaches" iram~where(s)", which is the variable" o,"The stack starts at 0x"d2x(self~at("STACKBASE")+1)" and grows upward. Start it behind the variables, for example MOV SP,#5Fh."
  self~put("SP",s)
  self~putIram(s,v,k)
::method pop private
  expose iram
  s=self~at("SP")
  v=c2d(iram~read(s,1)); self~kx=iram~known
  self~put("SP",wrap(s-1,1))
  return v
::method call private
  use arg target
  back=self~pc; s=self~at("SP")
  self~push(back//256); self~push(back%256)
  self~pushFrame(back,255-s)
  self~set("PC",target)
::method op_ret
  f=self~at("FRAMES"); s=self~at("SP")
  if f\==.nil then if f~parent==.nil then if 255-s=f~sp then do       /* the outermost level: nobody called a bare chip */
    self~set("PC",f~returnAddress); self~set("FRAMES",.nil)
    return
  end
  h=self~pop; hk=self~kx; l=self~pop; lk=self~kx
  if hk="0" | lk="0" then self~uninitialised("the return address on the stack")
  a=h*256+l
  self~popFrame(a,255-self~at("SP"),"RET")
  self~set("PC",a)
::method op_reti
  call fault "RETURN_WITHOUT_CALL","RETI ends an interrupt, and no interrupt is being served","A subroutine ends with RET. Interrupts are not modelled."

/* ---- carrying out ---- */
::method execute
  expose now
  use arg i
  now=i~address
  self~set("PC",wrap(i~address+i~length,2)); self~set("CYCLES",self~at("CYCLES")+i~form~cycles)
  self~sendWith(i~op,i~operands)
::method jump private
  expose now
  use arg t
  self~set("PC",t~substr(2))
::method op_nop
::method add private
  use arg a,b,c
  s=a+b+c
  self~set("CY",s>255); self~set("AC",a//16+b//16+c>15)
  r=signed(a,1)+signed(b,1)+c
  self~set("OV",r>127 | r<-128)
  self~putA(s//256)
::method op_add
  use arg to,from
  self~add(self~value("A"),self~value(from),0)
::method op_addc
  use arg to,from
  self~add(self~value("A"),self~value(from),self~at("CY"))
::method op_subb
  use arg to,from
  a=self~value("A"); b=self~value(from); c=self~at("CY")
  self~set("CY",a-b-c<0); self~set("AC",a//16-b//16-c<0)
  r=signed(a,1)-signed(b,1)-c
  self~set("OV",r>127 | r<-128)
  self~putA(wrap(a-b-c,1))
::method op_inc
  use arg w
  if w="DPTR" then do; self~put("DPTR",(self~need("DPTR")+1)//65536); return; end
  self~give(w,(self~value(w)+1)//256)
::method op_dec
  use arg w
  self~give(w,(self~value(w)+255)//256)
::method op_mul
  p=self~need("A")*self~need("B")
  self~putA(p//256); self~put("B",p%256); self~set("CY",0); self~set("OV",p>255)
::method op_div
  a=self~need("A"); b=self~need("B")
  self~set("CY",0)
  if b=0 then do                            /* published: A and B undefined, OV set */
    self~set("OV",1); self~putA(0,"0"); self~put("B",0,"0")
    self~machine~note("DIVIDE_BY_ZERO","DIV by zero sets OV and leaves A and B undefined.")
    return
  end
  self~set("OV",0); self~putA(a%b); self~put("B",a//b)
::method op_da
  a=self~need("A"); c=self~at("CY")
  if a//16>9 | self~at("AC") then a=a+6
  if a>255 then c=1
  a=a//256+256*c
  if a//256%16>9 | c then a=a+96
  if a>255 then c=1
  self~set("CY",c); self~putA(a//256)
::method logic private
  use arg o,to,from
  if to=="C" then do
    x=self~bit(from~substr(2))
    if from~left(1)="/" then x=1-x
    c=self~at("CY")
    if o="AND" then self~set("CY",c*x)
    else self~set("CY",max(c,x))
    return
  end
  a=d2c(self~value(to)); b=d2c(self~value(from))
  select case o
    when "AND" then r=bitand(a,b)
    when "OR" then r=bitor(a,b)
    otherwise r=bitxor(a,b)
  end
  self~give(to,c2d(r))
::method op_anl
  use arg to,from
  self~logic("AND",to,from)
::method op_orl
  use arg to,from
  self~logic("OR",to,from)
::method op_xrl
  use arg to,from
  self~logic("XOR",to,from)
::method op_clr
  use arg w
  select
    when w=="A" then self~putA(0)
    when w=="C" then self~set("CY",0)
    otherwise self~putBit(w~substr(2),0)
  end
::method op_setb
  use arg w
  if w=="C" then self~set("CY",1)
  else self~putBit(w~substr(2),1)
::method op_cpl
  use arg w
  select
    when w=="A" then self~putA(255-self~need("A"))
    when w=="C" then self~set("CY",1-self~at("CY"))
    otherwise self~putBit(w~substr(2),1-self~bit(w~substr(2)))
  end
::method op_rl
  a=self~need("A"); self~putA(a*2//256+a%128)
::method op_rr
  a=self~need("A"); self~putA(a%2+a//2*128)
::method op_rlc
  a=self~need("A"); c=self~at("CY"); self~set("CY",a%128); self~putA(a*2//256+c)
::method op_rrc
  a=self~need("A"); c=self~at("CY"); self~set("CY",a//2); self~putA(a%2+c*128)
::method op_swap
  a=self~need("A"); self~putA(a//16*16+a%16)
::method op_mov
  use arg to,from
  select
    when to=="C" then self~set("CY",self~bit(from~substr(2)))
    when from=="C" then self~putBit(to~substr(2),self~at("CY"))
    when to=="DPTR" then self~put("DPTR",from~substr(2))
    otherwise v=self~get(from); self~give(to,v,self~kx)
  end
::method op_movc
  use arg to,from
  if from="@A+DPTR" then a=self~need("DPTR")
  else a=self~pc
  a=(a+self~need("A"))//65536
  v=c2d(self~memory~read(a,1)); self~putA(v,self~memory~known)
::method op_movx
  expose xdata
  use arg to,from
  w=to
  if to=="A" then w=from
  if w="@DPTR" then a=self~need("DPTR")
  else do                                   /* @Ri: P2 holds the upper half of the address */
    a=self~direct(160)*256+self~pointer(w~substr(2))
  end
  if to=="A" then do
    v=c2d(xdata~read(a,1))
    if xdata~known="0" then self~uninitialised("the byte at" xdata~where(a),xdata~elsewhere(a))
    self~putA(v)
  end
  else do; v=self~copy("A"); xdata~write(a,d2c(v),self~kx); end
::method op_push
  use arg w
  v=self~get(w)
  if w="D129" then v=v+1                    /* PUSH SP stores the pointer after counting */
  self~push(v,self~kx)
::method op_pop
  use arg w
  v=self~pop; self~give(w,v,self~kx)
::method op_xch
  use arg a,w
  v=self~get(w); k=self~kx; x=self~copy("A"); xk=self~kx
  self~give(w,x,xk); self~putA(v,k)
::method op_xchd
  use arg a,w
  v=self~value(w); x=self~need("A")
  self~give(w,v-v//16+x//16); self~putA(x-x//16+v//16)
::method op_acall
  use arg t
  self~call(t~substr(2))
::method op_lcall
  use arg t
  self~call(t~substr(2))
::method op_ajmp
  use arg t
  self~op_sjmp(t)
::method op_ljmp
  use arg t
  self~op_sjmp(t)
::method op_sjmp                           /* a jump to itself is how firmware stops */
  expose now
  use arg t
  if t~substr(2)=now then self~environment~set("EXIT",0)
  self~jump(t)
::method op_jmp
  self~set("PC",(self~need("A")+self~need("DPTR"))//65536)
::method op_jz
  use arg t
  if self~need("A")=0 then self~jump(t)
::method op_jnz
  use arg t
  if self~need("A")\=0 then self~jump(t)
::method op_jc
  use arg t
  if self~at("CY") then self~jump(t)
::method op_jnc
  use arg t
  if \self~at("CY") then self~jump(t)
::method op_jb
  use arg b,t
  if self~bit(b~substr(2)) then self~waitOrJump(b,t)
::method op_jnb
  use arg b,t
  if \self~bit(b~substr(2)) then self~waitOrJump(b,t)
::method waitOrJump private                /* waiting for a bit that nothing here will ever change */
  expose now
  use arg b,t
  if t~substr(2)=now then do
    if b="B152" then call fault "END_OF_INPUT","waits for RI, and there is nothing more to receive","Give input with --input or --stdin, and set REN in SCON."
    call fault "ENDLESS_LOOP","waits for" self~bitText(b~substr(2))", and nothing on this board will change it"
  end
  self~jump(t)
::method op_jbc
  use arg b,t
  if self~bit(b~substr(2)) then do
    self~putBit(b~substr(2),0)
    self~jump(t)
  end
::method op_cjne
  use arg x,y,t
  a=self~value(x); b=self~value(y)
  self~set("CY",a<b)
  if a\=b then self~jump(t)
::method op_djnz
  use arg w,t
  v=(self~value(w)+255)//256
  self~give(w,v)
  if v\=0 then self~jump(t)

/* The bare chip on a board: serial port, ports that read back what was written, no interrupts. */
::class Mcs51Board public subclass AsmEnvironment
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("8051 board with a serial port",0,x2d("FFF0"),input)
::method exitAdvice
  return "SJMP $"
::method prepare
  use arg program
  self~chipMemory
  m=self~machine~memoryNamed("XDATA")
  do n over program~spaces~allIndexes          /* NAME XDATA 8000h: a device or a memory of the board */
    if program~spaces[n]\=="XDATA" then iterate
    a=program~symbols[n]
    if m~regionAt(a)==.nil then do
      page=a-a//256
      do b=page to page+255                      /* what is free of its 256-byte page */
        if m~regionAt(b)\==.nil then iterate
        do e=b+1 to page+256 while m~regionAt(e)==.nil; end
        m~map(b,min(e,page+256)-b,"rw","external memory"); b=e
      end
    end
  end
  self~adopted(program)
  self~cpu~reset(program~entry,0,self~returnAddress)
::method adopted                           /* whose variable is where */
  use arg program
  own=.directory~new
  do l over program~listing
    if l~space=="IRAM" then do a=l~address for l~length
      n=l~label
      if n=="" then n="on line" l~number
      own[a]=n~upper
    end
  end
  self~cpu~owners=own
::method chipMemory                        /* what every chip of the family has */
  self~machine~memoryNamed("IRAM")~map(0,256,"rw","internal RAM")
  s=self~machine~memoryNamed("SFR")
  do t over sfrTable()
    parse var t n a v
    s~map(x2d(a),1,"rw",n)
    if v\="??" then s~poke(x2d(a),x2c(v))
  end
::method reading                           /* a device register is about to be read */
  use arg a
  s=self~machine~memoryNamed("SFR")
  select case a
    when 152 then do                          /* SCON: has a byte come in? */
      v=c2d(s~peek(152,1)~left(1))
      if v//2=0 then if v%16//2=1 then do       /* RI clear, REN set */
        c=self~take(1)
        if c\=="" then do
          s~change(152,d2c(v+1)"1"); s~change(153,c"1")
        end
      end
    end
    when 153 then if s~peek(153,1)~right(1)="0" then call fault "END_OF_INPUT","reads SBUF, and nothing was received","Set REN in SCON, wait for RI, and give input with --input or --stdin."
    when 139 then if c2d(s~peek(136,1)~left(1))%64//2 then call fault "NOT_MODELLED","reads TL1 while timer 1 runs","Timer 1 is only modelled as the clock of the serial port."
    otherwise nop
  end
::method writing                           /* -> the value the register keeps */
  use arg a,v
  s=self~machine~memoryNamed("SFR")
  select
    when a=153 then do                          /* SBUF: sent at once, TI set */
      self~print(d2c(v))
      c=c2d(s~peek(152,1)~left(1))
      if c%2//2=0 then s~change(152,d2c(c+2)"1")
      old=s~peek(153,1)                         /* what was received stays readable */
      if old~right(1)="1" then return c2d(old~left(1))
      return v
    end
    when a=168 then if v>127 then if v//64>0 then call fault "NOT_MODELLED","enables interrupts (IE)","Interrupts are not modelled. Poll TI and RI instead."
    when a=136 then if v%16//2 then call fault "NOT_MODELLED","starts timer 0 (TR0)","Timers are not modelled, except timer 1 as the clock of the serial port."
    when a=200 then if v%4//2 then call fault "NOT_MODELLED","starts timer 2 (TR2)","Timers are not modelled."
    when a=135 then if v//4>0 then self~set("EXIT",0)       /* IDL or PD: the chip sleeps, and nothing wakes it */
    otherwise nop
  end
  return v


/* ---- the assembler: Intel's ASM51 syntax ---- */
::class Mcs51Assembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev44"
::constant module_lastChanged "2026-12-28"
::method init
  expose cpu predefined counters now names aliases bank
  use arg cpu
  self~init:super(cpu~instructionSet,.array~of(";"),0,2)
  predefined=.directory~new; names=.directory~new; aliases=.directory~new; now="CODE"; bank=0
  do s over sfrTable(); predefined[s~word(1)]=.array~of(x2d(s~word(2)),"SFR"); end
  b=bitTable()
  do i=1 to b~words by 2; predefined[b~word(i)]=.array~of(x2d(b~word(i+1)),"BIT"); end
::method hereToken
  return "$"
::method characters
  use arg s
  return c2d(s)
::method fullName                          /* names have no case in ASM51 */
  use arg name
  return self~fullName:super(name)~upper
::method isRegister
  use arg w
  return wordpos(w~upper,"A AB C DPTR R0 R1 R2 R3 R4 R5 R6 R7")>0
::method number
  use arg w
  u=w~upper; n=u~left(max(1,u~length-1)); e=u~right(1)
  if u~length>1 & u~left(2)\="0X" & u~left(2)\="0B" & u~left(1)~datatype("W") then do
    if e="H" & n~datatype("X") then return x2d(n)
    if e="B" & n~datatype("B") then return x2d(b2x(n))
    if e="D" & n~datatype("W") then return n~trunc
    if (e="O" | e="Q") & n~verify("01234567")=0 then do
      v=0
      do i=1 to n~length; v=v*8+n~subchar(i); end
      return v
    end
  end
  if u~left(1)="." | u~left(1)="$" then return ""
  return self~number:super(w)
/* sections and the names they give */
::method sectionWord private
  use arg m
  return wordpos(m~upper,"CSEG DSEG ISEG XSEG BSEG DATA IDATA XDATA CODE BIT DBIT USING NAME PUBLIC EXTRN")>0
::method isDirective
  use arg m
  if self~sectionWord(m) then return .true
  if m~upper="SET" then return .true
  return self~isDirective:super(m)
::method parseLine                         /* NAME EQU 5, NAME DATA 30h, also when indented */
  use arg l
  t=l~text
  if t~pos(";")=0 then x=t
  else x=t~left(t~pos(";")-1)
  parse upper var x a b .
  if a~right(1)\=":" then if wordpos(b,"EQU SET DATA IDATA XDATA CODE BIT")>0 then if \self~known(a) then do
    parse var x a b c
    l~label=a; l~mnemonic=b~upper; l~rest=c~strip
    if self~isRegister(a) then call fault "BAD_LABEL",a "is a register and cannot be a name"
    return
  end
  self~parseLine:super(l)
::method definesLabel
  use arg l
  if wordpos(l~mnemonic~upper,"DATA IDATA XDATA CODE BIT")>0 then return .false
  return self~definesLabel:super(l)
::method startPass
  expose counters now bank
  counters=.directory~new; now="CODE"; bank=0
  counters["CODE"]=0; counters["DSEG"]=48; counters["ISEG"]=128; counters["XDATA"]=0; counters["BIT"]=0
  self~startPass:super
::method spaceOf
  expose names
  use arg n
  s=names[n]
  if s==.nil then return ""
  return s
::method spaceNow private
  expose now
  if now="DSEG" | now="ISEG" then return "IRAM"
  return now
::method define
  expose names
  use arg name,value,isLabel=.true,again=.false,space=(self~spaceNow)
  self~define:super(name,value,isLabel | space\=="",again)
  names[self~fullName(name)]=space
::method symbol                            /* remembers which memory the names of an operand are in */
  expose predefined names used bank
  use arg name
  u=name~upper
  if \self~hasSymbol(name) then do
    if predefined[u]\==.nil then do
      used=used predefined[u][2]
      return predefined[u][1]
    end
    if u~length=3 & u~left(2)="AR" & pos(u~right(1),"01234567")>0 then do
      used=used "IRAM"
      return bank*8+u~right(1)
    end
  end
  v=self~symbol:super(name)
  s=names[self~fullName(name)]
  if s\==.nil then if s\=="" then used=used s
  return v
::method low
  use arg t
  return self~evaluate(t)
::method evaluate private                  /* ASM51's operators in words, HIGH and LOW */
  expose used
  use arg t
  used=""; t=t~strip; u=t~upper; f=0
  if u~word(1)="HIGH" | u~left(5)="HIGH(" then do; f=256; t=t~substr(5); end
  else if u~word(1)="LOW" | u~left(4)="LOW(" then do; f=1; t=t~substr(4); end
  if t~pos("'")=0 then if t~pos('"')=0 then do
    x=t~changestr("(","( ")~changestr(")"," )"); t=""
    do w over x~makearray(" ")
      p=wordpos(w~upper,"AND OR XOR MOD SHL SHR NOT")
      if p>0 then w="& | ^ % << >> ~"~word(p)
      t=t w
    end
  end
  v=self~expression~value(t)
  if v=="?" | f=0 then return v
  return wrap(v,2)%f//256
::method directive
  expose counters now bank aliases used
  use arg l
  m=l~mnemonic~upper; r=l~rest
  if m~left(1)="." then m=m~substr(2)
  l~space=self~spaceNow
  select
    when wordpos(m,"CSEG DSEG ISEG XSEG BSEG")>0 then do
      counters[now]=self~here
      now=m
      if m="CSEG" then now="CODE"
      if m="XSEG" then now="XDATA"
      if m="BSEG" then now="BIT"
      parse var r at e
      if at~upper="AT" then do
        v=self~evaluate(e)
        if v=="?" then call fault "BAD_DIRECTIVE",m "AT needs an address that is known here"
        counters[now]=v
      end
      else if r\="" then call fault "BAD_DIRECTIVE",m "is followed by nothing or by AT address"
      self~moveTo(counters[now])
      return ""
    end
    when wordpos(m,"DATA IDATA XDATA CODE BIT")>0 & l~label\=="" then do
      if m="BIT" then do; v=self~bitAddress(r); s="BIT"; end
      else do
        v=self~evaluate(r); s="IRAM IRAM XDATA CODE"~word(wordpos(m,"DATA IDATA XDATA CODE"))
        if v\=="?" then if m="DATA" then if v>127 then s="SFR"
        top=255
        if m="XDATA" | m="CODE" then top=65535
        self~ranged(v,0,top,l~label)
      end
      self~define(l~label,v,.true,.false,s)
      return ""
    end
    when (m="EQU" | m="SET" | m="=") & l~label\=="" then do
      if self~isRegister(r) then do                  /* COUNT EQU R7 */
        aliases[l~label~upper]=r~upper
        return ""
      end
      v=self~evaluate(r); s=""
      if used~words=1 then s=used~strip
      self~define(l~label,v,.false,m="SET",s)
      return ""
    end
    when m="DBIT" then do
      if now\="BIT" then call fault "BAD_DIRECTIVE","DBIT reserves bits, so it belongs in BSEG"
      n=self~evaluate(r)
      l~space="BIT"
      return .AsmReserve~new(n)
    end
    when m="USING" then do
      bank=self~ranged(self~evaluate(r),0,3,"the register bank")
      return ""
    end
    when wordpos(m,"NAME PUBLIC EXTRN DATA CODE")>0 then return ""
    otherwise nop
  end
  b=self~directive:super(l)
  if now="CODE" then do
    if l~group="data/rw" then l~group="constants/r"
    return b
  end
  l~group="variables/"
  if now="XDATA" then l~group="external variables/rw"
  if m="ORG" then return b
  if now="BIT" then if \b~isA(.AsmReserve) then b=.AsmReserve~new(0)
  if \b~isA(.AsmReserve) then if b~length>0 then call fault "WRONG_SPACE","puts values into" self~spaceNow", which nothing loads when the chip starts","Reserve with DS here, and store the values with instructions."
  if now="BIT" & m="DS" then call fault "BAD_DIRECTIVE","BSEG counts bits: reserve them with DBIT"
  return b
::method values                            /* DW is high byte first here, and '' is a quote */
  use arg text,n
  if n=1 then return self~values:super(text,1)
  b=""
  do x over self~splitOperands(text)
    v=self~evaluate(x)
    if v=="?" then v=0
    if v<-(256**n%2) | v>=256**n then call fault "OUT_OF_RANGE",x "is" v", which does not fit in" n*8 "bits"
    b=b||d2c(wrap(v,n),n)
  end
  return b
::method build
  use arg program
  bits=.array~new; all=program~listing
  do i=all~items to 1 by -1
    if all[i]~space=="BIT" then all~delete(i)
  end
  self~layoutSegments(program)
  do n over self~predefinedNames               /* so that the debugger knows SCON */
    if program~symbols[n]\==.nil | wordpos(n,"ACC B PSW SP DPL DPH")>0 | self~predefinedAt(n)[2]\=="SFR" then iterate
    program~symbols[n]=self~predefinedAt(n)[1]; program~spaces[n]="SFR"
  end
  do s over program~segments
    if s~space=="IRAM" then do; s~perm=""; if s~base+s~size>256 then call fault "DOES_NOT_FIT","the variables end at IRAM 0x"d2x(s~base+s~size)", and internal RAM has 256 bytes"; end
  end
  first=.nil
  do l over all
    if \l~isCode then iterate
    if l~address=0 then first=0
  end
  if first==.nil then do n over .array~of("MAIN","START","_START")
    if program~symbols[n]\==.nil then do; first=program~symbols[n]; program~entryName=n; leave; end
  end
  if first==.nil then do l over all
    if l~isCode then do; first=l~address; leave; end
  end
  if first==.nil then call fault "NO_CODE","there is no instruction in this program"
  program~entry=first
/* operands */
::method wrongSpace private                /* exactly one name, and it is in another memory */
  expose used
  use arg t,allowed,what
  if used~words\=1 then return
  s=used~strip
  if wordpos(s,allowed)>0 then return
  how="That is a constant: write #"t
  if s="XDATA" then how="Use MOV DPTR,#"t "and MOVX."
  if s="CODE" & what~pos("jump")=0 then how="Use MOV DPTR,#"t "and MOVC A,@A+DPTR, or #"t "for the address itself."
  if s="IRAM" & what~pos("bit")>0 then how="Only the bytes 20h to 2Fh and some SFRs have bits: name one with NAME BIT 20h.0 or in BSEG."
  if s="BIT" then how="Move a bit through the carry: MOV C,"t"."
  call fault "WRONG_SPACE",t "is in" s", and" what,how
::method directAddress private
  expose used
  use arg t
  v=self~evaluate(t)
  self~wrongSpace(t,"IRAM SFR","a direct operand reaches IRAM below 80h and the SFRs")
  if v\=="?" then if used~strip=="IRAM" then if v>127 then call fault "WRONG_SPACE",t "is at IRAM 0x"d2x(v)", and a direct address above 7Fh reaches the SFRs","Use MOV R0,#"t "and @R0."
  v=self~ranged(v,0,255,t)
  if v>127 then if self~final then if cpuHas(self~cpuOf,v)=0 then call fault "WRONG_SPACE",t "is direct address 0x"d2x(v)", where this chip has no special function register","Internal RAM above 7Fh is reached with @R0 or @R1."
  return v
::method predefinedNames private
  expose predefined
  return predefined~allIndexes
::method predefinedAt private
  expose predefined
  use arg n
  return predefined[n]
::method cpuOf
  expose cpu
  return cpu
::method bitAddress private                /* 20h.3, P1.0, FLAG, 0D7h */
  expose used
  use arg t
  p=t~lastPos(".")
  if p>1 then do
    b=self~evaluate(t~left(p-1)); k=self~evaluate(t~substr(p+1))
    used=""
    if b=="?" | k=="?" then return 0
    self~ranged(k,0,7,"the bit number in" t)
    if b>=32 & b<48 then return (b-32)*8+k
    if b>127 then if b//8=0 then return b+k
    call fault "WRONG_SPACE",t~left(p-1) "(0x"d2x(b)") is not bit-addressable","Bytes 20h to 2Fh and the SFRs whose address ends in 0 or 8 are."
  end
  v=self~evaluate(t)
  self~wrongSpace(t,"BIT","this instruction needs a bit")
  return self~ranged(v,0,255,t)
::method codeTarget private
  use arg t
  v=self~evaluate(t)
  self~wrongSpace(t,"CODE","a jump goes to CODE")
  return self~ranged(v,0,65535,t)
::method encode
  expose cpu aliases now
  use arg l
  if now\="CODE" then call fault "WRONG_SPACE","an instruction belongs in CODE, and this is" self~spaceNow,"Put CSEG before the program."
  l~group="code/rx"; l~space="CODE"
  m=l~mnemonic; a=.array~new
  do x over self~splitOperands(l~rest)
    x=x~strip; u=x~upper
    if aliases[u]\==.nil then x=aliases[u]
    if u~left(1)="@" then if aliases[u~substr(2)~strip]\==.nil then x="@"aliases[u~substr(2)~strip]
    a~append(x)
  end
  if m="CALL" & a~items=1 then m=self~reachable(a[1],"ACALL LCALL",l)
  if m="JMP" & a~items=1 then if a[1]~left(1)\="@" then m=self~reachable(a[1],"SJMP AJMP LJMP",l)
  forms=cpu~formsFor(m)
  if forms==.nil then self~unknownMnemonic(m)
  do z over forms
    if z~words~items\=a~items then iterate
    if self~fits(z,a) then return self~bytesFor(z,a)
  end
  self~noForm(l,self~instructionSet~published(m)~forms)
::method reachable private                 /* the shortest that reaches; never shorter than the pass before */
  use arg t,choice,l
  v=self~evaluate(t); n=l~length
  if v=="?" then return choice~word(choice~words)
  far=v-self~here-2
  if choice~word(1)="SJMP" then if n<3 | n=0 then if far>=-128 & far<=127 then return "SJMP"
  if n<3 then if (self~here+2)%2048=v%2048 then return choice~word(choice~words-1)
  return choice~word(choice~words)
::method fits private                      /* by the look of the operands; values are checked afterwards */
  use arg z,a
  i=0
  do w over z~words
    i=i+1; t=a[i]; u=t~upper~space(0)
    register=self~isRegister(u); c=u~left(1)
    select
      when w="Rn" then if \(u~length=2 & c="R" & register) then return .false
      when w="@Ri" then if u\="@R0" & u\="@R1" then return .false
      when w~left(5)="#data" then if c\="#" then return .false
      when w="/bit" then if c\="/" then return .false
      when w="direct" | w="bit" | w="rel" | w~left(4)="addr" then if register | c="#" | c="@" | c="/" then return .false
      when w~left(1)="@" then if u\==w~upper then return .false
      otherwise if u\==w then return .false
    end
  end
  return .true
::method bytesFor private
  use arg z,a
  d=.directory~new; i=0; n=z~cells~items
  do w over z~words
    i=i+1; t=a[i]
    select case w
      when "Rn" then d["r"]=t~right(1)
      when "@Ri" then d["i"]=t~right(1)
      when "#data" then do
        t=t~substr(t~pos("#")+1); v=self~evaluate(t)
        if v\=="?" then if v<-128 | v>255 then call fault "OUT_OF_RANGE",t "is" v", which does not fit in 8 bits","LOW("t") and HIGH("t") are its halves."
        d["data"]=wrap(self~ranged(v,-128,255,t),1)
      end
      when "#data16" then do
        t=t~substr(t~pos("#")+1)
        v=wrap(self~ranged(self~evaluate(t),-32768,65535,t),2); d["hi"]=v%256; d["lo"]=v//256
      end
      when "direct" then do
        v=self~directAddress(t)
        if i=1 & z~words[2]=="direct" then d["dst"]=v
        else do; d["direct"]=v; d["src"]=v; end
      end
      when "bit" then d["bit"]=self~bitAddress(t)
      when "/bit" then d["bit"]=self~bitAddress(t~substr(t~pos("/")+1))
      when "rel" then do
        v=self~codeTarget(t); far=v-self~here-n
        if self~final then if far<-128 | far>127 then call fault "OUT_OF_RANGE","the target" t "is" far "bytes away; a relative jump reaches -128 to 127","Jump round an LJMP."
        d["rel"]=wrap(far,1)
      end
      when "addr11" then do
        v=self~codeTarget(t)
        if self~final then if v%2048\=(self~here+2)%2048 then call fault "OUT_OF_RANGE",t "is in another 2 KB block than this instruction","Use LCALL or LJMP."
        d["a"]=v//2048%256; d["low"]=v//256
      end
      when "addr16" then do; v=self~codeTarget(t); d["hi"]=v%256; d["lo"]=v//256; end
      otherwise nop
    end
  end
  b=""; first=.true
  do c over z~cells
    if first then do
      do k over "r i a"~makearray(" ")
        if c~pos(k)>0 then c=c~overlay(x2b(d2x(d[k]))~right(c~countstr(k),"0"),c~pos(k))
      end
      b=x2c(b2x(c)); first=.false
    end
    else b=b||d2c(d[c])
  end
  return b
::routine cpuHas
  use arg cpu,a
  return cpu~placeName("SFR",a)\==""
