/* M68000.cls - the Motorola MC68000 as a CPU module, and its assembler syntax.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Everything about encodings comes from isa/m68000.isa. */
::requires "AsmMachineCore.cls"
::requires "InstructionSet.cls"
::requires "AsmAssembler.cls"
::options digits 45

::routine m68kConditions
  return "T F HI LS CC CS NE EQ VC VS PL MI GE LT GT LE"~makearray(" ")
::routine m68kSizeBytes
  use arg s
  if s="L" then return 4
  if s="W" then return 2
  return 1
::routine m68kSizeLetter
  use arg n
  return "BW L"~subchar(n)

/* effective address classes of the Programmer's Reference Manual */
::routine m68kAllowed public
  use arg class,kind
  select
    when class="all" then return .true
    when class="data" then return kind\="AREG"
    when class="alt" then return wordpos(kind,"PCDISP PCINDEX IMM")=0
    when class="dataalt" then return wordpos(kind,"AREG PCDISP PCINDEX IMM")=0
    when class="memalt" then return wordpos(kind,"DREG AREG PCDISP PCINDEX IMM")=0
    when class="ctl" then return wordpos(kind,"IND DISP INDEX ABSW ABSL PCDISP PCINDEX")>0
    when class="ctlaltpd" then return wordpos(kind,"IND PRE DISP INDEX ABSW ABSL")>0
    when class="ctlpi" then return wordpos(kind,"IND POST DISP INDEX ABSW ABSL PCDISP PCINDEX")>0
    when class="memsrc" then return wordpos(kind,"DREG AREG IMM")=0
    when class="bitsrc" then return wordpos(kind,"DREG AREG")=0
    otherwise call fault "BAD_INSTRUCTION_SET","unknown address class" class
  end

/* What the pattern of a form means, worked out once. */
::class M68kForm public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::attribute op get
::attribute cond get
::attribute mask get
::attribute match get
::attribute words get                      /* array of operand word arrays: type, argument */
::attribute sizeField get
::method init
  expose op cond mask match words sizeField
  use arg form,op,cond
  e=form~encoding
  if e~length\=16 then call fault "BAD_INSTRUCTION_SET",form~instruction~mnemonic": the operation word is not 16 bits:" e
  m=""; v=""
  do i=1 to 16
    c=e~subchar(i)
    if c="0" | c="1" then do; m=m"1"; v=v||c; end
    else do; m=m"0"; v=v"0"; end
  end
  mask=x2c(b2x(m)); match=x2c(b2x(v))
  sizeField=""
  if e~pos("ss")>0 then sizeField="ss"
  else if e~pos("SS")>0 then sizeField="SS"
  else if e~pos("z")>0 then sizeField="z"
  words=.array~new
  do w over form~operands
    select
      when w~pos("/")>0 then parse var w t "/" a
      when w~pos("(")>0 then parse var w t "(" a ")"
      otherwise t=w; a=""
    end
    words~append(.array~of(t,a))
  end

::class M68000 public subclass AsmCpu
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose buckets names formCache
  use arg instructionSet
  self~init:super("MC68000",instructionSet,24)
  names="D0 D1 D2 D3 D4 D5 D6 D7 A0 A1 A2 A3 A4 A5 A6 A7"~makearray(" ")
  formCache=.directory~new
  buckets=.directory~new
  do i=0 to 15; buckets[d2x(i)]=.array~new; end
  conds=m68kConditions()
  do p over instructionSet~instructions
    if p~mnemonic~right(2)=="cc" then do
      stem=p~mnemonic~left(p~mnemonic~length-2)
      from=1
      if stem="B" then from=3
      do c=from to 16
        q=.PublishedInstruction~new(stem||conds[c],p~summary "("conds[c]")",p~effects)
        do f over p~forms
          g=.InstructionForm~new(q,f~sizes,f~operandText,f~encoding~changestr("cccc",x2b(d2x(c-1))))
          g~chip=.M68kForm~new(g,"OP_"stem"CC",conds[c])
          q~forms~append(g)
        end
        instructionSet~publish(q)
        self~enter(q)
      end
    end
    else do
      do f over p~forms
        f~chip=.M68kForm~new(f,"OP_"p~mnemonic,"")
      end
      self~enter(p)
    end
  end
  self~clearRegisters
::method enter private
  expose buckets
  use arg p
  do f over p~forms
    do i=0 to 15                              /* the first digit of MOVE is partly its size field */
      w=x2c(d2x(i)"000")
      if bitand(w,bitand(f~chip~mask,"F000"x))==bitand(f~chip~match,"F000"x) then buckets[d2x(i)]~append(f)
    end
  end
::method registerNames
  expose names
  return names
::method registerSize
  return 4
::method stackPointer
  return "A7"
::method preserved
  return "D2 D3 D4 D5 D6 D7 A2 A3 A4 A5 A6"~makearray(" ")
::method resultValue
  v=self~register("D0")
  if v[2]\=="1111" then return .nil
  return signed(v[1],4)
::method parseRegister
  use arg t
  t=t~upper
  if t="SP" then t="A7"
  if t~length=2 then if pos(t~left(1),"DA")>0 then if pos(t~right(1),"01234567")>0 then return .array~of(t,4,.false)
  return .nil
::method reset
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  self~set("USP",0); self~set("K.USP","0000")
  if returnAddress\=="" then do
    stackTop=stackTop-4
    self~memory~poke(stackTop,d2c(returnAddress,4))
  end
  self~setRegister("A7",stackTop)
  self~set("PC",entry)
  if returnAddress\=="" then self~pushFrame(returnAddress,stackTop)

/* ---------- decode ---------- */
::method decode
  expose at extension
  use arg address
  if address//2=1 then call fault "ADDRESS_ERROR","runs an instruction at the odd address" self~machine~where(address),"MC68000 instructions start at even addresses."
  extension=self~memory~fetchCode(address,10)
  if extension~length<2 then call fault "EXECUTE_DATA","an instruction starts at the last byte of the program"
  w=extension~left(2)
  r=self~formOf(w)
  if r==.nil then call fault "ILLEGAL_INSTRUCTION","the word $"c2x(w) "is not an instruction of the MC68000"
  f=r[1]; size=r[2]
  i=.AsmInstruction~new(address)
  i~form=f; i~mnemonic=f~instruction~mnemonic; i~op=f~chip~op; i~cond=f~chip~cond; i~size=size
  bits=x2b(c2x(w)); e=f~encoding
  at=3
  list=""
  if f~instruction~mnemonic="MOVEM" then list=self~word
  do x over f~chip~words
    i~operands~append(self~operandOf(x,bits,e,size,address,list,f))
  end
  i~length=at-1
  i~bytes=extension~left(at-1)
  t=i~mnemonic
  if f~sizes~items>0 then do
    if f~sizes~items>1 | wordpos(i~mnemonic,"LINK EXG SWAP")=0 then t=t"."m68kSizeLetter(size)
  end
  o=""
  do x over i~operands
    if o\=="" then o=o","
    o=o||x~text
  end
  i~text=(t~left(8) o)~lower~strip
  return i
/* the one form that fits an operation word, with its size; public for the exhaustive test */
::method formOf
  expose buckets formCache
  use arg w
  if formCache~hasIndex(w) then return formCache[w]
  hits=self~formsOf(w)
  if hits~items>0 then r=hits[1]
  else r=.nil
  formCache[w]=r
  return r
::method formsOf
  expose buckets
  use arg w
  hits=.array~new
  bits=x2b(c2x(w))
  do f over buckets[c2x(w)~left(1)]
    k=f~chip
    if bitand(w,k~mask)\==k~match then iterate
    e=f~encoding
    size=self~sizeOf(f,bits)
    if size=0 then iterate
    ok=.true
    do x over k~words
      if x[1]="EA" then ok=self~eaFits(bits~right(6)~left(3),bits~right(3),x[2],size)
      if x[1]="EA2" then ok=self~eaFits(bits~substr(8,3),bits~substr(5,3),x[2],size)
      if \ok then leave
    end
    if ok then hits~append(.array~of(f,size))
  end
  return hits
::method sizeOf private
  use arg f,bits
  s=f~chip~sizeField
  if s=="" then do
    if f~sizes~items=0 then return 4
    if f~encoding~pos("d")>0 & f~sizes~items=2 then do      /* branches: displacement 0 means a word follows */
      if bits~right(8)="00000000" then return 2
      return 1
    end
    return m68kSizeBytes(f~sizes[1]~right(1))
  end
  v=bits~substr(f~encoding~pos(s),s~length)
  if s=="z" then do
    if v="1" then return 4
    return 2
  end
  if s=="ss" then n=wordpos(v,"00 01 10")
  else n=wordpos(v,"01 11 10")
  if n=0 then return 0
  n="1 2 4"~word(n)
  if wordpos("."m68kSizeLetter(n),f~sizes~toString("L"," "))=0 then return 0
  return n
::method kindOf private
  use arg mode,reg
  if mode\="111" then return "DREG AREG IND POST PRE DISP INDEX"~word(x2d(b2x(mode))+1)
  r=x2d(b2x(reg))
  if r>4 then return ""
  return "ABSW ABSL PCDISP PCINDEX IMM"~word(r+1)
::method eaFits private
  use arg mode,reg,class,size
  k=self~kindOf(mode,reg)
  if k="" then return .false
  if k="AREG" & size=1 then return .false
  return m68kAllowed(class,k)
::method word private                      /* next extension word, signed */
  expose at extension
  if at+1>extension~length then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  v=c2d(extension~substr(at,2),2)
  at=at+2
  return v
::method operandOf private
  expose at
  use arg x,bits,e,size,address,list,f
  t=x[1]; a=x[2]
  if a\=="" then if a~length=1 then n=x2d(b2x(bits~substr(e~pos(a),e~countstr(a))))
  select
    when t="D" then return self~regOperand("DREG","D"n,size)
    when t="A" then return self~regOperand("AREG","A"n,size)
    when t="PD" then return self~memOperand("PRE","A"n,size,"-(A"n")")
    when t="PI" then return self~memOperand("POST","A"n,size,"(A"n")+")
    when t="DISP" then do
      d=self~word
      o=self~memOperand("DISP","A"n,size,d"(A"n")"); o~disp=d
      return o
    end
    when t="EA" then return self~eaOperand(bits~substr(11,3),bits~right(3),size,address)
    when t="EA2" then return self~eaOperand(bits~substr(8,3),bits~substr(5,3),size,address)
    when t="IMM" then return self~immOperand(size)
    when t="IMM8" then do
      v=self~word//256
      if v<0 then v=v+256
      return self~valueOperand("IMM",v,"#"v,1)
    end
    when t="IMM16" then do
      v=self~word
      return self~valueOperand("IMM",v,"#"v,2)
    end
    when t="Q" then do
      if n=0 then n=8
      return self~valueOperand("IMM",n,"#"n,size)
    end
    when t="Q8" then do
      v=signed(n,1)
      return self~valueOperand("IMM",wrap(v,4),"#"v,4)
    end
    when t="V" then return self~valueOperand("IMM",n,"#"n,1)
    when t="REL" | t="REL16" then do
      if t="REL" & n\=0 then v=signed(n,1)
      else v=self~word
      v=(address+2+v)//16777216
      return self~valueOperand("REL",v,self~name(v),4)
    end
    when t="LIST" then do
      /* bit 0 is D0, except with -(An), where bit 0 is A7 */
      m=x2b(d2x(list,4))~right(16,"0")
      if bits~substr(11,3)\="100" then m=m~reverse
      o=self~valueOperand("LIST",m,self~listText(m),size)
      return o
    end
    otherwise return self~regOperand(t,t,size)       /* CCR SR USP */
  end
::method regOperand private
  use arg kind,reg,size
  o=.AsmOperand~new(kind,size); o~reg=reg; o~text=reg
  return o
::method memOperand private
  use arg kind,base,size,text
  o=.AsmOperand~new(kind,size); o~base=base; o~text=text
  return o
::method valueOperand private
  use arg kind,value,text,size
  o=.AsmOperand~new(kind,size); o~value=value; o~text=text
  return o
::method immOperand private
  use arg size
  v=self~word
  if size=1 then v=wrap(v,2)//256
  else if size=2 then v=wrap(v,2)
  else v=wrap(v,2)*65536+wrap(self~word,2)
  return self~valueOperand("IMM",v,"#$"d2x(v),size)
::method name private
  use arg a
  if self~machine==.nil then return "$"d2x(a)
  if self~machine~program==.nil then return "$"d2x(a)
  n=self~machine~program~nameOf(a)
  if n=="" then return "$"d2x(a)
  return "$"d2x(a)"<"n">"
::method listText private
  use arg m
  t=""
  do g=0 to 1
    i=1
    do while i<=8
      if m~subchar(g*8+i)="1" then do
        j=i
        do while j<8
          if m~subchar(g*8+j+1)\="1" then leave
          j=j+1
        end
        r="DA"~subchar(g+1)
        if t\=="" then t=t"/"
        t=t||r||(i-1)
        if j>i then t=t"-"r||(j-1)
        i=j
      end
      i=i+1
    end
  end
  return t
::method eaOperand private
  expose at
  use arg mode,reg,size,address
  k=self~kindOf(mode,reg); r=x2d(b2x(reg))
  select
    when k="DREG" then return self~regOperand(k,"D"r,size)
    when k="AREG" then return self~regOperand(k,"A"r,size)
    when k="IND" then return self~memOperand(k,"A"r,size,"(A"r")")
    when k="POST" then return self~memOperand(k,"A"r,size,"(A"r")+")
    when k="PRE" then return self~memOperand(k,"A"r,size,"-(A"r")")
    when k="DISP" then do
      d=self~word
      o=self~memOperand(k,"A"r,size,d"(A"r")"); o~disp=d
      return o
    end
    when k="INDEX" | k="PCINDEX" then do
      pc=address+at-1
      b=x2b(d2x(self~word,4))
      if b~substr(6,3)\="000" then call fault "NOT_ON_THIS_CHIP","an address with a scale or an outer displacement was added with the MC68020 and does not exist on the MC68000"
      xr="DA"~subchar(b~left(1)+1)||x2d(b2x(b~substr(2,3)))
      xs="W L"~word(b~subchar(5)+1)
      d=c2d(x2c(b2x(b~right(8))),1)
      if k="INDEX" then o=self~memOperand(k,"A"r,size,d"(A"r","xr"."xs")")
      else o=self~memOperand(k,"PC",size,self~name((pc+d)//16777216)"(PC,"xr"."xs")")
      o~disp=d; o~index=xr; o~scale=m68kSizeBytes(xs)
      if k="PCINDEX" then o~disp=pc+d
      return o
    end
    when k="ABSW" then do
      v=wrap(self~word,4)
      o=self~memOperand(k,"",size,"$"d2x(v)".W"); o~disp=v
      return o
    end
    when k="ABSL" then do
      v=wrap(self~word,2)*65536+wrap(self~word,2)
      o=self~memOperand(k,"",size,self~name(v)); o~disp=v
      return o
    end
    when k="PCDISP" then do
      pc=address+at-1
      v=(pc+self~word)//16777216
      o=self~memOperand(k,"PC",size,self~name(v)"(PC)"); o~disp=v
      return o
    end
    otherwise return self~immOperand(size)
  end

/* ---------- registers and memory while executing ---------- */
::method address private                   /* the whole of an address register, for addressing */
  use arg r
  if self~at("K."r)\=="1111" then self~uninitialised(r "as an address","Load it first, for example with LEA.")
  return self~at(r)
::method resolve private                   /* where an operand is: "" for registers and immediates */
  use arg o,n
  select
    when o~kind="IND" then return self~address(o~base)
    when o~kind="POST" then do
      a=self~address(o~base)
      if n=1 & o~base="A7" then n=2
      self~set(o~base,wrap(a+n,4))
      return a
    end
    when o~kind="PRE" then do
      if n=1 & o~base="A7" then n=2
      a=wrap(self~address(o~base)-n,4)
      self~set(o~base,a)
      return a
    end
    when o~kind="DISP" then return wrap(self~address(o~base)+o~disp,4)
    when o~kind="INDEX" | o~kind="PCINDEX" then do
      if self~at("K."o~index)~left(o~scale)~pos("0")>0 then self~uninitialised(o~index "as an index")
      x=signed(self~at(o~index)//pow256(o~scale),o~scale)
      if o~kind="PCINDEX" then return wrap(o~disp+x,4)
      return wrap(self~address(o~base)+x+o~disp,4)
    end
    when wordpos(o~kind,"ABSW ABSL PCDISP")>0 then return o~disp
    otherwise return ""
  end
::method align private
  use arg a,n,what
  if n>1 then if a//2=1 then call fault "ADDRESS_ERROR",what "a word or long at the odd address" self~machine~where(a//16777216),"The MC68000 reads and writes words and longs only at even addresses."
  return a//16777216                       /* 24 address lines */
::method loadMemory private
  expose kx
  use arg a,n
  a=self~align(a,n,"reads")
  v=c2d(self~memory~read(a,n))
  kx=self~memory~known~reverse
  return v
::method storeMemory private
  use arg a,n,v,k="1111"
  a=self~align(a,n,"writes")
  self~memory~write(a,d2c(v,n),k~left(n)~reverse)
::method copyOf private                    /* a value that is only moved: unknown bytes stay unknown */
  expose kx
  use arg o,loc,n
  if loc\=="" then return self~loadMemory(loc,n)
  if o~kind="IMM" then do
    kx="1111"
    return o~value
  end
  kx=self~at("K."o~reg)~left(n)
  return self~at(o~reg)//pow256(n)
::method use private                       /* a value something is computed from */
  expose kx
  use arg o,loc,n
  v=self~copyOf(o,loc,n)
  if kx~pos("0")>0 then do
    if loc=="" then self~uninitialised(o~reg"."m68kSizeLetter(n))
    self~uninitialised("the" n "byte(s) at" self~machine~where(loc//16777216))
  end
  return v
::method store private
  use arg o,loc,n,v,k="1111"
  if loc\=="" then do
    self~storeMemory(loc,n,v,k)
    return
  end
  self~toRegister(o~reg,n,v,k)
::method toRegister private
  use arg r,n,v,k="1111"
  if n<4 then do
    m=pow256(n); old=self~at(r)
    v=old-old//m+v
    k=k~left(n)||self~at("K."r)~substr(n+1)
  end
  self~set(r,v); self~set("K."r,k)
::method push private
  use arg v,k="1111"
  a=wrap(self~address("A7")-4,4)
  self~storeMemory(a,4,v,k)
  self~set("A7",a)
::method jump private
  use arg a,what="jumps"
  a=a//16777216
  if a//2=1 then call fault "ADDRESS_ERROR",what "to the odd address" self~machine~where(a),"MC68000 instructions start at even addresses."
  self~set("PC",a)
::method logicFlags private
  use arg v,n
  self~set("N",v%(pow256(n)%2)); self~set("Z",v=0); self~set("V",0); self~set("C",0)
::method condition private
  use arg c
  select
    when c="T" then return 1
    when c="F" then return 0
    when c="CC" then return 1-self~flag("C")
    when c="CS" then return self~flag("C")
    when c="NE" then return 1-self~flag("Z")
    when c="EQ" then return self~flag("Z")
    when c="VC" then return 1-self~flag("V")
    when c="VS" then return self~flag("V")
    when c="PL" then return 1-self~flag("N")
    when c="MI" then return self~flag("N")
    when c="LS" then return max(self~flag("C"),self~flag("Z"))
    when c="HI" then return 1-max(self~flag("C"),self~flag("Z"))
    when c="GE" then return self~flag("N")=self~flag("V")
    when c="LT" then return self~flag("N")\=self~flag("V")
    when c="GT" then return (self~flag("N")=self~flag("V"))*(1-self~flag("Z"))
    otherwise return max(self~flag("N")\=self~flag("V"),self~flag("Z"))
  end
::method execute
  expose now
  use arg now
  self~set("PC",(now~address+now~length)//16777216)
  self~sendWith(now~op,.array~of(now~operands[1],now~operands[2],now~size))
/* sum and difference with all their flags */
::method plus private
  use arg d,s,x,n,sticky=.false
  m=pow256(n); h=m%2
  r=d+s+x; c=r>=m; r=r//m
  self~set("X",c); self~set("C",c); self~set("N",r%h)
  if sticky then do
    if r\=0 then self~set("Z",0)
  end
  else self~set("Z",r=0)
  self~set("V",(d%h=s%h)*(r%h\=d%h))
  return r
::method minus private
  use arg d,s,x,n,sticky=.false,keepX=.false
  m=pow256(n); h=m%2
  r=d-s-x; c=r<0
  if c then r=r+m
  if \keepX then self~set("X",c)
  self~set("C",c); self~set("N",r%h)
  if sticky then do
    if r\=0 then self~set("Z",0)
  end
  else self~set("Z",r=0)
  self~set("V",(d%h\=s%h)*(r%h\=d%h))
  return r

/* ---------- the instructions ---------- */
::method op_add
  use arg a,b,n
  x=self~resolve(a,n); s=self~use(a,x,n)
  y=self~resolve(b,n); d=self~use(b,y,n)
  self~store(b,y,n,self~plus(d,s,0,n))
::method op_addi
  forward message("OP_ADD")
::method op_sub
  use arg a,b,n
  if a~kind="DREG" then if b~kind="DREG" then if a~reg=b~reg then do      /* always 0, whatever was there */
    self~toRegister(b~reg,n,self~minus(0,0,0,n))
    return
  end
  x=self~resolve(a,n); s=self~use(a,x,n)
  y=self~resolve(b,n); d=self~use(b,y,n)
  self~store(b,y,n,self~minus(d,s,0,n))
::method op_subi
  forward message("OP_SUB")
::method op_adda
  use arg a,b,n
  x=self~resolve(a,n); s=signed(self~use(a,x,n),n)
  d=self~use(b,"",4)
  self~toRegister(b~reg,4,wrap(d+s,4))
::method op_suba
  use arg a,b,n
  x=self~resolve(a,n); s=signed(self~use(a,x,n),n)
  d=self~use(b,"",4)
  self~toRegister(b~reg,4,wrap(d-s,4))
::method op_addq
  use arg a,b,n
  if b~kind="AREG" then self~toRegister(b~reg,4,wrap(self~use(b,"",4)+a~value,4))
  else self~op_add(a,b,n)
::method op_subq
  use arg a,b,n
  if b~kind="AREG" then self~toRegister(b~reg,4,wrap(self~use(b,"",4)-a~value,4))
  else self~op_sub(a,b,n)
::method op_addx
  use arg a,b,n
  x=self~resolve(a,n); s=self~use(a,x,n)
  y=self~resolve(b,n); d=self~use(b,y,n)
  self~store(b,y,n,self~plus(d,s,self~flag("X"),n,.true))
::method op_subx
  use arg a,b,n
  c=self~flag("X")
  if a~kind="DREG" then if a~reg=b~reg then do
    self~toRegister(b~reg,n,self~minus(0,0,c,n,.true))
    return
  end
  x=self~resolve(a,n); s=self~use(a,x,n)
  y=self~resolve(b,n); d=self~use(b,y,n)
  self~store(b,y,n,self~minus(d,s,c,n,.true))
::method op_cmp
  use arg a,b,n
  x=self~resolve(a,n); s=self~use(a,x,n)
  y=self~resolve(b,n); d=self~use(b,y,n)
  self~minus(d,s,0,n,.false,.true)
::method op_cmpi
  forward message("OP_CMP")
::method op_cmpm
  forward message("OP_CMP")
::method op_cmpa
  use arg a,b,n
  x=self~resolve(a,n); s=wrap(signed(self~use(a,x,n),n),4)
  self~minus(self~use(b,"",4),s,0,4,.false,.true)
::method op_neg
  use arg b,,n
  y=self~resolve(b,n)
  self~store(b,y,n,self~minus(0,self~use(b,y,n),0,n))
::method op_negx
  use arg b,,n
  c=self~flag("X")
  y=self~resolve(b,n)
  self~store(b,y,n,self~minus(0,self~use(b,y,n),c,n,.true))
::method op_not
  use arg b,,n
  y=self~resolve(b,n)
  r=pow256(n)-1-self~use(b,y,n)
  self~store(b,y,n,r); self~logicFlags(r,n)
::method logic private
  use arg o,a,b,n
  if b~kind="CCR" then do
    v=x2b(d2x(a~value//256,2))~right(5)
    do f over self~flagNames                  /* only a flag that is really used must have a value */
      parse var v x 2 v
      select
        when o="AND" then if x=0 then self~set(f,0)
        when o="OR" then if x=1 then self~set(f,1)
        otherwise if x=1 then self~set(f,1-self~flag(f))
      end
    end
    return
  end
  if b~kind="SR" then self~privileged
  if o="EOR" then if a~kind="DREG" then if b~kind="DREG" then if a~reg=b~reg then do
    self~toRegister(b~reg,n,0); self~logicFlags(0,n)
    return
  end
  x=self~resolve(a,n); s=self~use(a,x,n); y=self~resolve(b,n)
  settled=.false                              /* OR with all ones, AND with 0: the old value does not matter */
  if o="OR" then settled=(s=pow256(n)-1)
  if o="AND" then settled=(s=0)
  if settled then d=self~copyOf(b,y,n)
  else d=self~use(b,y,n)
  r=self~combine(o,d,s,n)
  self~store(b,y,n,r); self~logicFlags(r,n)
::method combine private
  use arg o,d,s,n
  if o="AND" then return band(d,s,n)
  if o="OR" then return bor(d,s,n)
  return bxor(d,s,n)
::method op_and
  use arg a,b,n
  self~logic("AND",a,b,n)
::method op_andi
  use arg a,b,n
  self~logic("AND",a,b,n)
::method op_or
  use arg a,b,n
  self~logic("OR",a,b,n)
::method op_ori
  use arg a,b,n
  self~logic("OR",a,b,n)
::method op_eor
  use arg a,b,n
  self~logic("EOR",a,b,n)
::method op_eori
  use arg a,b,n
  self~logic("EOR",a,b,n)
::method ccr private
  return self~flag("X")*16+self~flag("N")*8+self~flag("Z")*4+self~flag("V")*2+self~flag("C")
::method setCcr private
  use arg v
  b=x2b(d2x(v//256,2))~right(5)
  do f over self~flagNames
    parse var b x 2 b
    self~set(f,x)
  end
::method privileged private
  expose now
  call fault "PRIVILEGED",now~mnemonic "may only be used in supervisor state; this program runs in user state"
::method op_move
  expose kx
  use arg a,b,n
  select
    when b~kind="CCR" then self~setCcr(self~use(a,self~resolve(a,2),2)//256)
    when b~kind="SR" | a~kind="USP" | b~kind="USP" then self~privileged
    when a~kind="SR" then do                  /* allowed in user state on this chip only */
      v=self~ccr
      self~store(b,self~resolve(b,2),2,v)
    end
    otherwise
      x=self~resolve(a,n); v=self~copyOf(a,x,n); k=kx
      self~store(b,self~resolve(b,n),n,v,k)
      self~moveFlags(v,n,k)
  end
::method moveFlags private                 /* flags of an unknown value are unknown */
  use arg v,n,k
  self~logicFlags(v,n)
  if k~left(n)~pos("0")>0 then do
    self~set("N","?"); self~set("Z","?")
  end
::method op_movea
  expose kx
  use arg a,b,n
  x=self~resolve(a,n); v=self~copyOf(a,x,n)
  if n=2 then do
    v=wrap(signed(v,2),4)
    if kx~left(2)="11" then kx="1111"
    else kx="0000"
  end
  self~toRegister(b~reg,4,v,kx)
::method op_moveq
  use arg a,b,n
  self~toRegister(b~reg,4,a~value); self~logicFlags(a~value,4)
::method op_movem
  expose kx
  use arg a,b,n
  names=self~registerNames
  if a~kind="LIST" then do
    m=a~value
    if b~kind="PRE" then do
      p=self~address(b~base)
      do i=16 to 1 by -1
        if m~subchar(i)\="1" then iterate
        p=wrap(p-n,4)
        self~storeMemory(p,n,self~at(names[i])//pow256(n),self~at("K."names[i]))
      end
      self~set(b~base,p)
      return
    end
    p=self~resolve(b,n)
    do i=1 to 16
      if m~subchar(i)\="1" then iterate
      self~storeMemory(p,n,self~at(names[i])//pow256(n),self~at("K."names[i]))
      p=wrap(p+n,4)
    end
    return
  end
  m=b~value
  if a~kind="POST" then p=self~address(a~base)
  else p=self~resolve(a,n)
  do i=1 to 16
    if m~subchar(i)\="1" then iterate
    v=self~loadMemory(p,n)
    if n=2 then do                            /* words are sign-extended, into data registers too */
      v=wrap(signed(v,2),4)
      if kx="11" then kx="1111"
      else kx="0000"
    end
    self~toRegister(names[i],4,v,kx)
    p=wrap(p+n,4)
  end
  if a~kind="POST" then self~toRegister(a~base,4,p)
::method op_movep
  expose kx
  use arg a,b,n
  if a~kind="DREG" then do
    p=self~resolve(b,n); v=d2c(self~at(a~reg)//pow256(n),n); k=self~at("K."a~reg)~left(n)~reverse
    do i=1 to n
      self~memory~write((p+2*i-2)//16777216,v~subchar(i),k~subchar(i))
    end
    return
  end
  p=self~resolve(a,n); v=""; k=""
  do i=1 to n
    v=v||self~memory~read((p+2*i-2)//16777216,1); k=k||self~memory~known
  end
  self~toRegister(b~reg,n,c2d(v),k~reverse)
::method op_clr
  use arg b,,n
  self~store(b,self~resolve(b,n),n,0); self~logicFlags(0,n)
::method op_tst
  use arg a,,n
  self~logicFlags(self~use(a,self~resolve(a,n),n),n)
::method op_tas
  use arg a,,n
  y=self~resolve(a,1); v=self~use(a,y,1)
  self~logicFlags(v,1)
  self~store(a,y,1,bor(v,128,1))
::method op_ext
  use arg a,,n
  v=wrap(signed(self~use(a,"",n%2),n%2),n)
  self~toRegister(a~reg,n,v); self~logicFlags(v,n)
::method op_swap
  use arg a
  v=self~at(a~reg); k=self~at("K."a~reg)
  v=v//65536*65536+v%65536; k=k~right(2)||k~left(2)
  self~toRegister(a~reg,4,v,k); self~moveFlags(v,4,k)
::method op_exg
  use arg a,b
  v=self~register(a~reg); w=self~register(b~reg)
  self~toRegister(a~reg,4,w[1],w[2]); self~toRegister(b~reg,4,v[1],v[2])
::method op_lea
  use arg a,b
  self~toRegister(b~reg,4,self~resolve(a,4))
::method op_pea
  use arg a
  self~push(self~resolve(a,4))
::method op_mulu
  use arg a,b
  r=self~use(a,self~resolve(a,2),2)*self~use(b,"",2)
  self~toRegister(b~reg,4,r); self~logicFlags(r,4)
::method op_muls
  use arg a,b
  r=wrap(signed(self~use(a,self~resolve(a,2),2),2)*signed(self~use(b,"",2),2),4)
  self~toRegister(b~reg,4,r); self~logicFlags(r,4)
::method op_divu
  use arg a,b
  s=self~use(a,self~resolve(a,2),2); d=self~use(b,"",4)
  self~divide(b,d,s,65535,0)
::method op_divs
  use arg a,b
  s=signed(self~use(a,self~resolve(a,2),2),2); d=signed(self~use(b,"",4),4)
  self~divide(b,d,s,32767,-32768)
::method divide private
  expose now
  use arg b,d,s,high,low
  if s=0 then call fault "DIVIDE_BY_ZERO",now~mnemonic "divides by zero"
  q=d%s; r=d//s
  self~set("C",0)
  if q>high | q<low then do                   /* the register keeps its value */
    self~set("V",1); self~set("N","?"); self~set("Z","?")
    self~machine~note("DIVIDE_OVERFLOW","the quotient" q "does not fit in 16 bits, so" now~mnemonic "left" b~reg "unchanged and set V")
    return
  end
  self~toRegister(b~reg,4,wrap(r,2)*65536+wrap(q,2))
  self~set("V",0); self~set("N",wrap(q,2)%32768); self~set("Z",q=0)
::method op_chk
  use arg a,b
  s=signed(self~use(a,self~resolve(a,2),2),2); d=signed(self~use(b,"",2),2)
  if d<0 | d>s then call fault "CHK_TRAP","CHK finds" d "in" b~reg", outside 0 to" s
  do f over "N Z V C"~makearray(" "); self~set(f,"?"); end
::method bit private
  use arg a,b,n,what
  if n=4 then m=32
  else m=8
  i=self~use(a,"",1)//m
  y=self~resolve(b,n); v=self~use(b,y,n)
  p=2**i; on=v%p//2
  self~set("Z",1-on)
  select
    when what="T" then return
    when what="S" then if on then r=v
      else r=v+p
    when what="C" then if on then r=v-p
      else r=v
    otherwise if on then r=v-p
      else r=v+p
  end
  self~store(b,y,n,r)
::method op_btst
  use arg a,b,n
  self~bit(a,b,n,"T")
::method op_bset
  use arg a,b,n
  self~bit(a,b,n,"S")
::method op_bclr
  use arg a,b,n
  self~bit(a,b,n,"C")
::method op_bchg
  use arg a,b,n
  self~bit(a,b,n,"X")
::method shift private
  use arg a,b,n,what
  if b==.nil then do                          /* memory by one bit */
    b=a; c=1
  end
  else if a~kind="IMM" then c=a~value
  else c=self~use(a,"",1)//64
  y=self~resolve(b,n); v=self~use(b,y,n)
  bits=8*n; m=pow256(n); h=m%2
  self~set("V",0)
  if c=0 then do
    if what~left(3)="ROX" then self~set("C",self~flag("X"))
    else self~set("C",0)
    self~set("N",v%h); self~set("Z",v=0)
    return
  end
  select
    when what="LSL" | what="ASL" then do
      if c<=bits then last=v%2**(bits-c)//2
      else last=0
      if c>=bits then r=0
      else r=v*2**c//m
      if what="ASL" then do                   /* V: did the sign ever change on the way? */
        if c>=bits then o=(v\=0)
        else do
          t=v%2**(bits-c-1)
          o=(t\=0)*(t\=2**(c+1)-1)
        end
        self~set("V",o)
      end
    end
    when what="LSR" then do
      if c<=bits then last=v%2**(c-1)//2
      else last=0
      if c>=bits then r=0
      else r=v%2**c
    end
    when what="ASR" then do
      if c>=bits then do
        last=v%h
        r=last*(m-1)
      end
      else do
        last=v%2**(c-1)//2
        r=v%2**c+(v%h)*(m-2**(bits-c))
      end
    end
    when what="ROL" then do
      k=c//bits
      r=v*2**k//m+v%2**(bits-k)
      last=r//2
    end
    when what="ROR" then do
      k=c//bits
      r=v%2**k+v*2**(bits-k)//m
      last=r%h
    end
    otherwise                                 /* through X: one bit more */
      w=self~flag("X")*m+v; k=c//(bits+1); big=2*m
      if what="ROXL" then w=w*2**k//big+w%2**(bits+1-k)
      else w=w%2**k+w*2**(bits+1-k)//big
      last=w%m; r=w//m
  end
  if what\="ROL" then if what\="ROR" then self~set("X",last)
  self~set("C",last); self~set("N",r%h); self~set("Z",r=0)
  self~store(b,y,n,r)
::method op_asl
  use arg a,b,n
  self~shift(a,b,n,"ASL")
::method op_asr
  use arg a,b,n
  self~shift(a,b,n,"ASR")
::method op_lsl
  use arg a,b,n
  self~shift(a,b,n,"LSL")
::method op_lsr
  use arg a,b,n
  self~shift(a,b,n,"LSR")
::method op_rol
  use arg a,b,n
  self~shift(a,b,n,"ROL")
::method op_ror
  use arg a,b,n
  self~shift(a,b,n,"ROR")
::method op_roxl
  use arg a,b,n
  self~shift(a,b,n,"ROXL")
::method op_roxr
  use arg a,b,n
  self~shift(a,b,n,"ROXR")
::method digits private                    /* two decimal digits, or a refusal */
  expose now
  use arg v
  h=d2x(v,2)
  if \h~datatype("W") then call fault "NOT_DECIMAL",now~mnemonic "works on two decimal digits, but finds $"h,"The manual does not define the result for digits above 9."
  return h
::method decimal private                   /* r is the true decimal result, c whether it wrapped */
  use arg r,c
  self~set("X",c); self~set("C",c)
  if r\=0 then self~set("Z",0)
  self~set("N","?"); self~set("V","?")
  return x2d(r)
::method op_abcd
  use arg a,b
  x=self~resolve(a,1); s=self~digits(self~use(a,x,1))
  y=self~resolve(b,1); d=self~digits(self~use(b,y,1))
  r=s+d+self~flag("X")
  self~store(b,y,1,self~decimal(r//100,r>99))
::method op_sbcd
  use arg a,b
  x=self~resolve(a,1); s=self~digits(self~use(a,x,1))
  y=self~resolve(b,1); d=self~digits(self~use(b,y,1))
  r=d-s-self~flag("X"); c=r<0
  self~store(b,y,1,self~decimal(r+100*c,c))
::method op_nbcd
  use arg b
  y=self~resolve(b,1); d=self~digits(self~use(b,y,1))
  r=0-d-self~flag("X"); c=r<0
  self~store(b,y,1,self~decimal(r+100*c,c))
::method op_scc
  expose now
  use arg b
  self~store(b,self~resolve(b,1),1,255*self~condition(now~cond))
::method op_bra
  use arg a
  self~jump(a~value)
::method op_bcc
  expose now
  use arg a
  if self~condition(now~cond) then self~jump(a~value)
::method op_dbcc
  expose now
  use arg a,b
  if self~condition(now~cond) then return
  v=wrap(self~use(a,"",2)-1,2)
  self~toRegister(a~reg,2,v)
  if v\=65535 then self~jump(b~value)
::method call private
  use arg target,what
  back=self~pc
  self~push(back)
  self~pushFrame(back,self~at("A7"))
  self~jump(target,what)
::method op_bsr
  use arg a
  self~call(a~value,"calls")
::method op_jsr
  use arg a
  self~call(self~resolve(a,4),"calls")
::method op_jmp
  use arg a
  self~jump(self~resolve(a,4))
::method return private
  expose kx now
  sp=self~address("A7")
  a=self~loadMemory(sp,4)
  if kx\=="1111" then self~uninitialised("the return address at" self~machine~where(sp))
  self~popFrame(a,sp,now~mnemonic)
  self~set("A7",wrap(sp+4,4))
  self~jump(a,"returns")
::method op_rts
  self~return
::method op_rtr
  expose kx
  sp=self~address("A7")
  v=self~loadMemory(sp,2)
  if kx\=="11" then self~uninitialised("the condition codes at" self~machine~where(sp))
  self~set("A7",wrap(sp+2,4)); self~setCcr(v//256)
  self~return
::method op_link
  use arg a,b
  if a~reg="A7" then call fault "NOT_MODELLED","LINK with A7 itself as the frame register is not modelled"
  v=self~register(a~reg)
  self~push(v[1],v[2])
  sp=self~at("A7")
  self~toRegister(a~reg,4,sp)
  self~set("A7",wrap(sp+b~value,4))
::method op_unlk
  expose kx
  use arg a
  sp=self~address(a~reg)
  v=self~loadMemory(sp,4)
  self~set("A7",wrap(sp+4,4))
  self~toRegister(a~reg,4,v,kx)
::method op_nop
  return
::method op_trap
  use arg a
  self~environment~trap(a~value)
::method op_trapv
  if self~flag("V") then call fault "OVERFLOW_TRAP","TRAPV finds the overflow flag set"
::method op_illegal
  call fault "ILLEGAL_INSTRUCTION","ILLEGAL was reached: the program says this must never happen"
::method op_reset
  self~privileged
::method op_stop
  self~privileged
::method op_rte
  self~privileged

/* ---------- Motorola syntax ---------- */
::class M68000Assembler public subclass AsmAssembler
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method hereToken
  return "*"
::method characters
  use arg s
  return c2d(s)
::method isRegister
  use arg w
  w=w~upper
  if wordpos(w,"SP PC SR CCR USP")>0 then return .true
  return w~length=2 & pos(w~left(1),"DA")>0 & pos(w~right(1),"01234567")>0
::method number
  use arg w
  if w~datatype("W") then return w
  c=w~left(1); r=w~substr(2)
  if r=="" then return ""
  if c="$" then if r~datatype("X") then return x2d(r)
  if c="%" then if r~datatype("B") then return x2d(b2x(r))
  if c="@" then if r~verify("01234567")=0 then do
    v=0
    do i=1 to r~length; v=v*8+r~subchar(i); end
    return v
  end
  if w~left(2)~upper="0X" then if w~length>2 then if w~substr(3)~datatype("X") then return x2d(w~substr(3))
  if pos(c,"$%@0123456789")>0 then call fault "BAD_NUMBER","'"w"' is not a number","Hexadecimal is $1F, binary is %1010, octal is @17."
  return ""
::method directives private
  return "ORG DC DS DCB EQU SET = END EVEN SECTION SIMHALT XDEF GLOBAL INCLUDE MACRO ENDM OPT CNOP ALIGN"
::method isDirective
  use arg m
  parse var m m "."
  return wordpos(m,self~directives)>0
::method known private
  use arg w
  w=w~upper
  if self~isDirective(w) then return .true
  parse var w w "."
  return self~instructionSet~isKnown(w)
::method parseLine
  use arg l
  t=l~text; q=""
  if t~strip="" then return
  if pos(t~strip~left(1),"*;")>0 then return
  do i=1 to t~length
    c=t~subchar(i)
    if q\=="" then do
      if c==q then q=""
      iterate
    end
    if c="'" | c='"' then q=c
    else if c=";" then do
      t=t~left(i-1)
      leave
    end
  end
  if t~strip="" then return
  parse var t w rest
  if w~pos(":")>1 then do
    parse var w name ":" more
    l~label=name
    rest=(more rest)~strip
  end
  else if rest~word(1)~upper="EQU" | rest~word(1)="=" | rest~word(1)~upper="SET" then l~label=w
  else if t~left(1)\=" " then if \self~known(w) | self~known(rest~word(1)) then do   /* SWAP CMP.L A1,A0 */
    l~label=w
    parse upper var w bare "."
    if rest~strip="" then if self~instructionSet~suggest(bare)\=="" then self~doubtful(l~number,w)
  end
  if l~label\=="" & w~pos(":")=0 then nop
  else if l~label=="" then rest=t~strip
  parse var rest m rest
  l~mnemonic=m~upper
  if l~mnemonic="" then return
  l~rest=self~operandField(rest~strip)
::method doubtful private                  /* NOPP alone in column 1 is a label to every assembler */
  use arg n,w
  f=.AsmFault~new("LABEL_OR_TYPO",w "alone at the start of a line is a label. If an instruction was meant:" self~instructionSet~suggest(w~upper))
  f~line=n
  self~program~notes~append(f)
::method operandField private              /* the operands end at the first blank that joins nothing */
  use arg t
  q=""; depth=0
  do i=1 to t~length
    c=t~subchar(i)
    if q\=="" then do
      if c==q then q=""
      iterate
    end
    if c="'" | c='"' then do; q=c; iterate; end
    if c="(" then depth=depth+1
    if c=")" then depth=depth-1
    if c\=" " | depth>0 then iterate
    before=t~left(i)~strip~right(1); after=t~substr(i)~strip~left(1)
    if before="," | after="," | pos(before,"+-*/&|^<>~")>0 | pos(after,"*/&|^<>")>0 then iterate
    return t~left(i-1)
  end
  return t
::method startPass
  self~section(0,4096)
::method definesLabel
  use arg l
  return wordpos(l~mnemonic,"EQU SET =")=0
::method directive
  use arg l
  m=l~mnemonic
  parse var m m "." s
  l~group="data/rw"
  select
    when m="EQU" | m="=" | m="SET" then do
      if l~label=="" then call fault "BAD_DIRECTIVE",m "needs a name in front of it"
      self~define(l~label,self~expression~value(l~rest),.false,m="SET")
      return ""
    end
    when m="ORG" then do
      v=self~expression~value(l~rest)
      if v=="?" then call fault "BAD_DIRECTIVE","ORG needs an address that is known here"
      self~moveTo(v)
      if l~label\=="" then self~define(l~label,v,.true,.true)
      return ""
    end
    when m="END" then do
      if l~rest\=="" then self~program~entryName=l~rest
      return ""
    end
    when m="EVEN" | m="ALIGN" | m="CNOP" then do
      if m\="EVEN" then call fault "NOT_MODELLED",m "is not supported; EVEN is"
      if self~here//2=1 then return "00"x
      return ""
    end
    when m="XDEF" | m="GLOBAL" | m="OPT" then return ""
    when m="SIMHALT" then do                  /* EASy68K: the same as task 9 of TRAP #15 */
      l~isCode=.true
      l~group="code/rx"
      if self~here//2=1 then self~oddCode
      return "103C00094E4F"x
    end
    when m="DS" then do
      n=self~expression~value(l~rest)
      if n=="?" then call fault "BAD_DIRECTIVE","DS needs a count that is known here"
      if n<0 then call fault "BAD_DIRECTIVE","DS cannot reserve" n
      return .AsmReserve~new(n*self~dataSize(m,s))
    end
    when m="DC" then return self~constants(l~rest,self~dataSize(m,s))
    when m="DCB" then do
      a=self~splitOperands(l~rest)
      if a~items\=2 then call fault "BAD_DIRECTIVE","DCB needs a count and a value"
      n=self~expression~value(a[1])
      if n=="?" then call fault "BAD_DIRECTIVE","DCB needs a count that is known here"
      return copies(self~constants(a[2],self~dataSize(m,s)),n)
    end
    otherwise call fault "NOT_MODELLED",m "is not supported by this assembler"
  end
::method dataSize private
  use arg m,s
  if s="" then s="W"
  if pos(s,"BWL")=0 | s~length\=1 then call fault "BAD_SIZE",m"."s": the size is .B, .W or .L"
  n=m68kSizeBytes(s)
  if n>1 & self~here//2=1 then self~note("ODD_DATA",m"."s "at an odd address: the MC68000 cannot read it as a word or long. Put EVEN before it.")
  return n
::method constants private
  use arg text,n
  b=""
  a=self~splitOperands(text)
  if a~items=0 then call fault "BAD_DIRECTIVE","DC needs at least one value"
  do x over a
    q=x~left(1)
    if q="'" | q='"' then if x~length>2 then if x~right(1)==q then if x~substr(2,x~length-2)~pos(q)=0 then do
      s=x~substr(2,x~length-2)
      b=b||s||copies("00"x,(-s~length)//n+n*((-s~length)//n<0))
      iterate
    end
    b=b||self~bytesOf(self~expression~value(x),n,x)
  end
  return b
::method bytesOf private
  use arg v,n,what
  if v=="?" then return copies("00"x,n)
  self~inRange(v,n,what)
  return d2c(wrap(v,n),n)
::method inRange private
  use arg v,n,what
  m=pow256(n)
  if v<-(m%2) | v>=m then call fault "OUT_OF_RANGE",what~strip "is" v", which does not fit in" n*8 "bits:" (-(m%2)) "to" (m-1)
::method oddCode private
  call fault "ADDRESS_ERROR","this instruction would start at the odd address $"d2x(self~here),"Put EVEN after the bytes before it."

::method operand private                   /* text -> AsmOperand, not yet tied to a form */
  use arg t
  u=t~upper~space(0)
  o=.AsmOperand~new("",0); o~text=t
  if u=="" then call fault "BAD_OPERAND","an operand is missing"
  if u~left(1)="#" then do
    o~kind="IMM"; o~value=self~expression~value(t~strip~substr(2))
    return o
  end
  if self~isRegister(u) then do
    if u="SP" then u="A7"
    if u="PC" then call fault "BAD_OPERAND","PC is only used inside brackets, as in label(PC)"
    o~reg=u
    select
      when u~length>2 | u="SR" then o~kind=u
      when u~left(1)="D" then o~kind="DREG"
      otherwise o~kind="AREG"
    end
    return o
  end
  if u~verify("DASP01234567-/")=0 then if self~isRegister(u~left(2)) then do
    o~kind="LIST"; o~value=self~registerList(u)
    return o
  end
  if u~left(1)="[" | u~pos("([")>0 then call fault "NOT_ON_THIS_CHIP","memory indirect addressing was added with the MC68020 and does not exist on the MC68000"
  if u~left(2)="-(" then if u~right(1)=")" then if self~isRegister(u~substr(3,u~length-3)) then do
    o~kind="PRE"; o~base=self~addressRegister(u~substr(3,u~length-3))
    return o
  end
  if u~right(2)=")+" then do
    if u~left(1)\="(" then call fault "BAD_OPERAND",t "is not an address of the MC68000: postincrement has no displacement"
    o~kind="POST"; o~base=self~addressRegister(u~substr(2,u~length-3))
    return o
  end
  size=""
  if u~right(2)=".W" | u~right(2)=".L" then do
    size=u~right(1); t=t~strip; t=t~left(t~length-2)
  end
  else if u~right(1)=")" then do
    s=t~strip; p=self~openBracket(s)
    inside=self~splitOperands(s~substr(p+1,s~length-p-1)); outside=s~left(p-1)
    regs=.array~new; disp=outside
    do x over inside
      if self~looksRegister(x) then regs~append(x~upper~space(0))
      else if disp~strip=="" & regs~items=0 then disp=x
      else do; regs=.array~new; leave; end
    end
    if regs~items>2 then call fault "BAD_OPERAND",o~text "has too many registers"
    if regs~items>0 then do
      if disp~strip=="" then d=0
      else d=self~expression~value(disp)
      isLabel=(disp~strip\=="" & self~expression~usesLabel)
      b=regs[1]
      if b="PC" then do
        o~base="PC"; o~disp=d; o~scale=isLabel
        if regs~items=1 then o~kind="PCDISP"
        else do; o~kind="PCINDEX"; o~index=self~indexRegister(regs[2]); end
        return o
      end
      o~base=self~addressRegister(b); o~disp=d
      if regs~items=2 then do; o~kind="INDEX"; o~index=self~indexRegister(regs[2]); end
      else if disp~strip=="" then o~kind="IND"
      else o~kind="DISP"
      return o
    end
  end
  v=self~expression~value(t)
  o~disp=v
  if size="W" then o~kind="ABSW"
  else if size="L" | v=="?" | self~expression~usesLabel then o~kind="ABSL"
  else if v<32768 & v>=-32768 | v>=4294934528 then o~kind="ABSW"
  else o~kind="ABSL"
  if v\=="?" then if v>=4294967296 | v<-32768 then call fault "OUT_OF_RANGE","the address" v "does not exist"
  return o
::method openBracket private               /* where the bracket closed by the last character opens */
  use arg s
  depth=0
  do i=s~length to 1 by -1
    c=s~subchar(i)
    if c=")" then depth=depth+1
    if c="(" then do
      depth=depth-1
      if depth=0 then return i
    end
  end
  call fault "BAD_OPERAND","brackets do not match in" s
::method looksRegister private
  use arg x
  x=x~upper~space(0)
  parse var x x "*" .
  parse var x x "." .
  return self~isRegister(x)
::method addressRegister private
  use arg r
  if r="SP" then r="A7"
  if r~left(1)\="A" | \self~isRegister(r) then call fault "BAD_OPERAND",r "cannot hold an address in brackets: only A0 to A7 can","Copy it to an address register first (MOVEA.L" r",A0)."
  return r
::method indexRegister private
  use arg r
  parse var r r "*" scale
  if scale\=="" & scale\=="1" then call fault "NOT_ON_THIS_CHIP","an index with a scale (*"scale") was added with the MC68020 and does not exist on the MC68000","Shift the index register instead."
  parse var r r "." s
  if r="SP" then r="A7"
  if s="" then s="W"
  if pos(s,"WL")=0 then call fault "BAD_SIZE","an index register is .W or .L"
  return r"."s
::method registerList private
  use arg u
  m=copies("0",16)
  do while u\==""
    parse var u one "/" u
    parse var one a "-" b
    if b="" then b=a
    x=self~registerNumber(a); y=self~registerNumber(b)
    if y<x then call fault "BAD_OPERAND","the register range" one "runs backwards"
    if x<8 & y>7 then call fault "BAD_OPERAND","the register range" one "crosses from D to A"
    m=m~overlay(copies("1",y-x+1),x+1)
  end
  return m
::method registerNumber private
  use arg r
  if r="SP" then r="A7"
  if \self~isRegister(r) | r~length\=2 then call fault "BAD_OPERAND",r "is not a register"
  return pos(r~left(1),"DA")*8-8+r~right(1)

::method encode
  expose range
  use arg l
  if self~here//2=1 then self~oddCode
  l~group="code/rx"
  m=l~mnemonic
  parse var m m "." s
  set=self~instructionSet
  c=set~candidates(m)
  if c~items=0 then self~unknownMnemonic(m)
  if s="S" & m~left(1)="B" then s="B"
  if s\=="" then if wordpos(s,"B W L")=0 then call fault "BAD_SIZE","."s "is not a size: use .B, .W or .L"
  ops=.array~new
  do t over self~splitOperands(l~rest)
    ops~append(self~operand(t))
  end
  if c[1]="MOVEM" then do o over ops             /* one register is a list too */
    if o~kind="DREG" | o~kind="AREG" then do; o~kind="LIST"; o~value=self~registerList(o~reg); end
  end
  range=.nil; sizeSeen=.false; allSizes=""
  do name over c
    p=set~published(name)
    do f over p~forms
      if f~operands~items\=ops~items then iterate
      legal=f~sizes~toString("L"," ")
      n=self~chooseSize(f,s)
      if n<0 then do
        if self~shapeFits(f,ops,2) then do; sizeSeen=.true; allSizes=(allSizes legal); end
        iterate
      end
      if \self~shapeFits(f,ops,n) then iterate
      b=self~bytesFor(f,ops,n,s)
      if b\==.nil then do
        if s="" & f~sizes~items>1 & f~encoding~pos("d")=0 then self~note("SIZE_ASSUMED",m "has no size; .W was taken, as Motorola assemblers do")
        return b
      end
    end
  end
  if range\==.nil then raise syntax 93.900 array(range)
  if sizeSeen then do
    if s="" then call fault "BAD_SIZE",m "needs a size here:" allSizes~strip
    call fault "BAD_SIZE",m"."s "does not exist with these operands:" allSizes~strip "only"
  end
  forms=.array~new
  do name over c
    do f over set~published(name)~forms
      forms~append((name f~operandText)~strip)
    end
  end
  h="Published forms:" forms~toString("L","; ")
  do o over ops
    if o~kind="AREG" & s="B" then h="An address register has no .B form." h
  end
  if ops~items>0 then if ops[ops~items]~kind="IMM" then h="The destination comes last on the MC68000, and it cannot be a constant." h
  call fault "NO_SUCH_FORM","the MC68000 has no" (l~mnemonic l~rest)~strip,h
::method chooseSize private                /* bytes, or -1 */
  use arg f,s
  z=f~sizes
  if f~encoding~pos("d")>0 & z~items=2 then do   /* branches settle this themselves */
    if s="L" then return -1
    return 2
  end
  if z~items=0 then do
    if s="" then return 4
    return -1
  end
  if s="" then do
    if z~items=1 then return m68kSizeBytes(z[1]~right(1))
    return 2
  end
  do x over z
    if x="."s then return m68kSizeBytes(s)
  end
  return -1
::method shapeFits private
  use arg f,ops,n
  i=0
  do x over f~chip~words
    i=i+1; o=ops[i]; t=x[1]; k=o~kind
    select
      when t="D" then ok=(k="DREG")
      when t="A" then ok=(k="AREG")
      when t="PD" then ok=(k="PRE")
      when t="PI" then ok=(k="POST")
      when t="DISP" then ok=(k="DISP" | k="IND")
      when t="EA" | t="EA2" then ok=wordpos(k,"LIST CCR SR USP")=0 & \(k="AREG" & n=1) & m68kAllowed(x[2],k)
      when wordpos(t,"IMM IMM8 IMM16 Q Q8 V")>0 then ok=(k="IMM")
      when t="REL" | t="REL16" then ok=(k="ABSW" | k="ABSL")
      otherwise ok=(k=t)                        /* LIST CCR SR USP */
    end
    if \ok then return .false
  end
  return .true
::method outOfRange private                /* remembered; another form may still fit */
  expose range
  use arg text,hint=""
  if range==.nil then range=.AsmFault~new("OUT_OF_RANGE",text,hint)
  return .nil
::method bytesFor private
  use arg f,ops,n,s
  e=f~encoding
  z=f~chip~sizeField
  if z="z" then e=self~field(e,"z",n=4)
  else if z=="ss" then e=self~field(e,"s",n%2)
  else if z=="SS" then e=self~field(e,"S",2-(n=1)+(n=2))
  ext=""; list=""
  i=0
  do x over f~chip~words
    i=i+1; o=ops[i]; t=x[1]; a=x[2]
    select
      when t="D" | t="A" then e=self~field(e,a,o~reg~right(1))
      when t="PD" | t="PI" then e=self~field(e,a,o~base~right(1))
      when t="DISP" then do
        e=self~field(e,a,o~base~right(1))
        w=self~displacement(o~disp,2,o~text)
        if w==.nil then return .nil
        ext=ext||w
      end
      when t="EA" | t="EA2" then do
        r=self~eaBytes(o,n,self~here+2+ext~length+(f~instruction~mnemonic="MOVEM")*2)
        if r==.nil then return .nil
        if t="EA" then do; e=self~field(e,"m",r[1]); e=self~field(e,"n",r[2]); end
        else do; e=self~field(e,"M",r[1]); e=self~field(e,"N",r[2]); end
        ext=ext||r[3]
      end
      when t="IMM" then do
        w=self~immediate(o,n)
        if w==.nil then return .nil
        ext=ext||w
      end
      when t="IMM8" then do
        v=o~value
        if v\=="?" then if v<0 | v>31 then return self~outOfRange("the bit number" v "is not between 0 and 31")
        if v\=="?" then if n=1 & v>7 then return self~outOfRange("the bit number" v "is not between 0 and 7: in memory a bit instruction works on one byte")
        if v=="?" then v=0
        ext=ext||d2c(v,2)
      end
      when t="IMM16" then do
        w=self~immediate(o,2)
        if w==.nil then return .nil
        ext=ext||w
      end
      when t="Q" then do
        v=o~value
        if v=="?" then v=1
        if v<1 | v>8 then do
          if f~instruction~mnemonic~right(1)="Q" then h="Without the Q the instruction takes any value."
          else h="Put a larger count in a data register."
          return self~outOfRange("the value" v "is not between 1 and 8",h)
        end
        e=self~field(e,a,v//8)
      end
      when t="Q8" then do
        v=o~value
        if v=="?" then v=0
        if v<-128 | v>127 then return self~outOfRange("MOVEQ takes -128 to 127, not" v,"MOVE.L #"v" takes any value.")
        e=self~field(e,a,wrap(v,1))
      end
      when t="V" then do
        v=o~value
        if v=="?" then v=0
        if v<0 | v>15 then return self~outOfRange("the trap number" v "is not between 0 and 15")
        e=self~field(e,a,v)
      end
      when t="REL" then do
        d=self~branch(o,s)
        if d==.nil then return .nil
        e=self~field(e,a,d[1]); ext=ext||d[2]
      end
      when t="REL16" then do
        w=self~relative(o~disp,self~here+2,2)
        if w==.nil then return .nil
        ext=ext||w
      end
      when t="LIST" then do
        m=o~value
        other=ops[3-i]
        if other~kind\="PRE" then m=m~reverse
        list=x2c(b2x(m))
      end
      otherwise nop
    end
  end
  return x2c(b2x(e))||list||ext
::method field private                     /* put a number into the letters of a pattern */
  use arg e,letter,v
  n=e~countstr(letter)
  return e~overlay(x2b(d2x(v))~right(n,"0"),e~pos(letter))
::method immediate private
  use arg o,n
  v=o~value
  if v=="?" then v=0
  m=pow256(n)
  if v<-(m%2) | v>=m then return self~outOfRange(o~text "is" v", which does not fit in" n*8 "bits")
  if n=1 then return "00"x||d2c(wrap(v,1),1)
  return d2c(wrap(v,n),n)
::method displacement private
  use arg v,n,text
  if v=="?" then v=0
  if v<-(pow256(n)%2) | v>=pow256(n)%2 then return self~outOfRange("the displacement" v "in" text "does not fit in" n*8 "bits")
  return d2c(v,n)
::method relative private
  use arg target,from,n
  if target=="?" then return copies("00"x,n)
  d=target-from
  if d<-(pow256(n)%2) | d>=pow256(n)%2 then return self~outOfRange("the target is" d "bytes away, too far for" n*8 "bits")
  return d2c(d,n)
::method branch private                    /* array(displacement field, extension) */
  use arg o,s
  if o~disp=="?" then d=2
  else d=o~disp-self~here-2
  short=(d>=-128 & d<=127 & d\=0)
  if s="B" then do
    if short then return .array~of(wrap(d,1),"")
    if d=0 then return self~outOfRange("a short branch cannot go to the very next instruction","Use .W, or leave the branch out.")
    return self~outOfRange("the target is" d "bytes away; a short branch reaches -128 to 127","Leave the size out and the assembler chooses.")
  end
  if s="" then if short then if self~floor<=2 then return .array~of(wrap(d,1),"")
  w=self~relative(o~disp,self~here+2,2)
  if w==.nil then return .nil
  return .array~of(0,w)
::method eaBytes private                   /* array(mode, register, extension bytes) */
  use arg o,n,at
  k=o~kind
  select
    when k="DREG" then return .array~of(0,o~reg~right(1),"")
    when k="AREG" then return .array~of(1,o~reg~right(1),"")
    when k="IND" then return .array~of(2,o~base~right(1),"")
    when k="POST" then return .array~of(3,o~base~right(1),"")
    when k="PRE" then return .array~of(4,o~base~right(1),"")
    when k="DISP" then do
      w=self~displacement(o~disp,2,o~text)
      if w==.nil then return .nil
      return .array~of(5,o~base~right(1),w)
    end
    when k="INDEX" | k="PCINDEX" then do
      if k="INDEX" then d=self~displacement(o~disp,1,o~text)
      else if o~scale then d=self~relative(o~disp,at,1)
      else d=self~displacement(o~disp,1,o~text)
      if d==.nil then return .nil
      r=o~index
      parse var r r "." z
      b=(r~left(1)="A")||x2b(r~right(1))~right(3)||(z="L")||"000"
      if k="INDEX" then return .array~of(6,o~base~right(1),x2c(b2x(b))||d)
      return .array~of(7,3,x2c(b2x(b))||d)
    end
    when k="ABSW" then do
      v=o~disp
      if v=="?" then v=0
      v=wrap(v,4)
      if v>=32768 & v<4294934528 then return self~outOfRange("the address $"d2x(v) "cannot be reached with .W")
      return .array~of(7,0,d2c(v//65536,2))
    end
    when k="ABSL" then do
      v=o~disp
      if v=="?" then v=0
      return .array~of(7,1,d2c(wrap(v,4),4))
    end
    when k="PCDISP" then do
      if o~scale then w=self~relative(o~disp,at,2)
      else w=self~displacement(o~disp,2,o~text)
      if w==.nil then return .nil
      return .array~of(7,2,w)
    end
    otherwise
      w=self~immediate(o,n)
      if w==.nil then return .nil
      return .array~of(7,4,w)
  end
::method build
  use arg program
  self~layoutSegments(program)
  sym=program~symbols
  if program~entryName\=="" then do
    if sym[program~entryName]==.nil then call fault "UNDEFINED_LABEL","END names the label" program~entryName", which is not defined"
    program~entry=sym[program~entryName]
    return
  end
  do n over .array~of("START","start","Start","MAIN","main")
    if sym[n]\==.nil then do
      program~entry=sym[n]; program~entryName=n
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
