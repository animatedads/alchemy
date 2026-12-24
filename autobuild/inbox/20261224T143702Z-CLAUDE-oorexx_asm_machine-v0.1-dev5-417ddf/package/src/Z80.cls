/* Z80.cls - the Zilog Z80 as a CPU module, its assembler, and a small CP/M environment.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Byte patterns and T states come from isa/z80.isa. */
::requires "AsmPlain.cls"
::options digits 45

::routine z80Reg
  use arg n
  return "B C D E H L (HL) A"~word(n+1)
::routine z80Cond
  use arg n
  return "NZ Z NC C PO PE P M"~word(n+1)

::class Z80Form public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::attribute op get
::attribute words get                      /* operands with IX or IY filled in */
::attribute cells get                      /* bytes: 8 bits as text, or n nn d e */
::attribute long get                       /* T states taken or repeated */
::attribute quick get
::attribute index get                      /* "", IX or IY */
::attribute mnemonic get
::method init
  expose op words cells long quick index mnemonic
  use arg f,index
  mnemonic=f~instruction~mnemonic; op="OP_"mnemonic
  a=f~encoding~makearray(" "); t=a[a~items]; a~delete(a~items)
  parse var t long "/" quick
  if quick="" then quick=long
  cells=.array~new
  do c over a
    if c="I" then cells~append(x2b("DD FD"~word(1+(index="IY"))))
    else if c~length=2 & c~datatype("X") then cells~append(x2b(c))
    else cells~append(c)
  end
  words=.array~new
  do w over f~operands
    if index\=="" then w=w~changestr("IX",index)~changestr("(I+","("index"+")
    words~append(w)
  end
::method value                             /* a field of the byte that holds it, or "" */
  expose cells
  use arg bytes,letter
  i=0
  do c over cells
    i=i+1
    if c~length=8 then if c~pos(letter)>0 then return x2d(b2x(x2b(c2x(bytes~subchar(i)))~substr(c~pos(letter),c~countstr(letter))))
  end
  return ""

::class Z80 public subclass AsmPlainCpu
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose lists byMnemonic
  use arg set
  self~init:super("Zilog Z80",set,16)
  lists=.directory~new; byMnemonic=.directory~new
  do p over set~instructions
    all=.array~new
    do f over p~forms
      kinds=.array~of("")
      if f~encoding~word(1)="I" then kinds=.array~of("IX","IY")
      do x over kinds
        z=.Z80Form~new(f,x); all~append(z); f~chip=z
        k=self~listKey(z~cells)
        if lists[k]==.nil then lists[k]=.array~new
        lists[k]~append(z)
      end
    end
    byMnemonic[p~mnemonic]=all
  end
  self~clearRegisters
  self~set("CYCLES",0); self~set("IFF",0); self~set("IM",0); self~set("F'","??????")
::method listKey private                   /* prefix bytes choose the list */
  use arg cells
  k=""
  do c over cells
    if c="11001011" | c="11101101" | c="11011101" | c="11111101" then k=k||b2x(c)
    else leave
  end
  return k
::method formsFor
  expose byMnemonic
  use arg m
  return byMnemonic[m]
::method registerNames
  return "A B C D E H L IX IY SP I R A' BC' DE' HL'"~makearray(" ")
::method registerSize
  use arg r=""
  if wordpos(r,"A B C D E H L I R A'")>0 then return 1
  return 2
::method stackPointer
  return "SP"
::method resultValue
  v=self~register("A")
  if v[2]="0" then return .nil
  return v[1]
::method parseRegister
  use arg t
  t=t~upper~strip
  if self~registerNames~hasItem(t) then return .array~of(t,self~registerSize(t),.false)
  return .nil
::method reset
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  self~set("CYCLES",0); self~set("IFF",0); self~set("IM",0); self~set("F'","??????"); self~put("I",0); self~put("R",0)
  self~set("PC",entry)
  if returnAddress\=="" then do
    stackTop=stackTop-2
    self~memory~poke(stackTop,d2c(returnAddress,2)~reverse)
  end
  self~put("SP",stackTop)
  if returnAddress\=="" then self~pushFrame(returnAddress,stackTop)
/* 16-bit names are pairs of 8-bit registers, or registers of their own */
::method pair private
  use arg p
  if p~length=2 then if wordpos(p,"BC DE HL")>0 then return self~need(p~left(1))*256+self~need(p~right(1))
  return self~need(p)
::method putPair private
  use arg p,v,k="11"
  if wordpos(p,"BC DE HL")>0 then do
    self~put(p~left(1),v%256,k~right(1)); self~put(p~right(1),v//256,k~left(1))
  end
  else self~put(p,v,k)
::method copyPair private
  expose pk
  use arg p
  if wordpos(p,"BC DE HL")>0 then do
    pk=self~at("K."p~right(1))self~at("K."p~left(1))
    return self~at(p~left(1))*256+self~at(p~right(1))
  end
  pk=self~at("K."p)
  return self~at(p)

::method decode
  expose lists
  use arg address
  s=self~service(address,"OP_SERVICE")
  if s\==.nil then return s
  b=self~memory~fetchCode(address,4); k=""; n=1
  if pos(b~left(1),"CBEDDDFD"x)>0 then do
    k=c2x(b~left(1)); n=2
    if (k="DD" | k="FD") & b~substr(2,1)=="CB"x then do; k=k"CB"; n=4; end
  end
  hit=.nil
  if n<=b~length then do z over lists[k]
    c=z~cells[n]; w=x2b(c2x(b~subchar(n)))
    ok=.true
    do j=1 to 8
      x=c~subchar(j)
      if x="0" | x="1" then if x\=w~subchar(j) then do; ok=.false; leave; end
    end
    if \ok then iterate
    if z~value(b,"r")==6 | z~value(b,"s")==6 then iterate
    hit=z
    leave
  end
  if hit==.nil then call fault "ILLEGAL_INSTRUCTION","the bytes" c2x(b~left(max(n,1))) "are not in the published instruction set of the Z80","Undocumented instructions are refused."
  i=.AsmInstruction~new(address); d=.directory~new; at=0
  do c over hit~cells
    at=at+1
    select
      when c="nn" then do; d["nn"]=c2d(b~substr(at,2)~reverse); at=at+1; end
      when c="n" then d["n"]=c2d(b~substr(at,1))
      when c="d" then d["d"]=signed(c2d(b~substr(at,1)),1)
      when c="e" then d["e"]=signed(c2d(b~substr(at,1)),1)
      otherwise nop
    end
  end
  if at>b~length then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  i~form=hit; i~length=at; i~bytes=b~left(at); i~mnemonic=hit~mnemonic; i~op=hit~op
  text=""
  do w over hit~words
    select
      when w="r" then w=z80Reg(hit~value(b,"r"))
      when w="s" then w=z80Reg(hit~value(b,"s"))
      when w="dd" then w="BC DE HL SP"~word(hit~value(b,"d")+1)
      when w="qq" then w="BC DE HL AF"~word(hit~value(b,"q")+1)
      when w="pp" then do
        w="BC DE . SP"~word(hit~value(b,"p")+1)
        if w="." then w=hit~index
      end
      when w="cc" then w=z80Cond(hit~value(b,"c"))
      when w="b" then w="#"hit~value(b,"b")
      when w="t" then w="@"hit~value(b,"t")*8
      when w="n" then w="#"d["n"]
      when w="nn" then w="@"d["nn"]
      when w="e" then w="@"wrap(address+at+d["e"],2)
      when w="(nn)" then w="["d["nn"]
      when w="(n)" then w="P"d["n"]
      when w="(C)" then w="PC"
      when w="(HL)" | w="(BC)" | w="(DE)" | w="(SP)" then w="["w~substr(2,2)
      when w="(IX)" | w="(IY)" then w="["w~substr(2,2)
      when w~right(3)="+d)" then w="["w~substr(2,2) d["d"]
      when w~datatype("W") then w="#"w
      otherwise nop
    end
    i~operands~append(w)
    if text\=="" then text=text","
    c=w~left(1)
    select
      when c="#" then text=text||w~substr(2)
      when c="@" then text=text||self~nameOf(w~substr(2))
      when c="[" then do
        parse var w "[" x y
        if y\=="" then do
          if y>=0 then x=x"+"y
          else x=x||y
        end
        if x~datatype("W") then x=self~nameOf(x)
        text=text || "(" || x || ")"
      end
      when c="P" & w\="PO" & w\="PE" & w\="P" then text=text"("w~substr(2)")"
      otherwise text=text||w
    end
  end
  i~text=(i~mnemonic~lower text)~strip
  return i
::method execute
  expose now slow
  use arg now
  self~set("PC",wrap(now~address+now~length,2)); slow=.true
  self~sendWith(now~op,.array~of(now~operands[1],now~operands[2]))
  if now~form==.nil then return
  if slow then t=now~form~long
  else t=now~form~quick
  self~set("CYCLES",self~at("CYCLES")+t)
  if now~op\="OP_LD" | now~operands[1]\="R" then do      /* R counts opcode fetches in its low 7 bits */
    r=self~at("R"); n=1+(now~form~cells[1]="11001011" | now~form~cells[1]="11101101" | now~form~index\=="")
    self~set("R",r-r//128+(r//128+n)//128)
  end
/* 8-bit operands */
::method address private
  use arg w
  parse var w "[" p d
  if p~datatype("W") then return p
  a=self~pair(p)
  if d\=="" then a=wrap(a+d,2)
  return a
::method byte private
  use arg w
  c=w~left(1)
  if c="#" then return w~substr(2)
  if c="[" then return self~loadNeeded(self~address(w))
  return self~need(w)
::method putByte private
  use arg w,v
  if w~left(1)="[" then self~store(self~address(w),1,v)
  else self~put(w,v)
::method signs private                     /* S and Z, and parity when asked */
  use arg v,parity=.false
  self~set("SF",v%128); self~set("ZF",v=0)
  if parity then self~set("PV",x2b(d2x(v,2))~countstr("1")//2=0)
::method several private
  use arg names,values
  i=0
  do f over names~makearray(" "); i=i+1; self~set(f,values~subchar(i)); end

::method op_ld
  expose pk
  use arg to,from
  if wordpos(to,"BC DE HL SP IX IY")>0 | wordpos(from,"BC DE HL SP IX IY")>0 then do
    select
      when from~left(1)="@" then do; v=from~substr(2); pk="11"; end
      when from~left(1)="[" then do; v=self~load(self~address(from),2); pk=self~kx; end
      otherwise v=self~copyPair(from)
    end
    k=pk
    if to~left(1)="[" then self~store(self~address(to),2,v,k)
    else self~putPair(to,v,k)
    return
  end
  select
    when from~left(1)="#" then do; v=from~substr(2); k="1"; end
    when from~left(1)="[" then do; v=self~load(self~address(from)); k=self~kx; end
    otherwise v=self~copy(from); k=self~kx
  end
  if from="R" then v=v-v//128+(v//128+2)//128
  if to~left(1)="[" then self~store(self~address(to),1,v,k)
  else self~put(to,v,k)
  if from="I" | from="R" then do
    self~signs(v); self~several("HF NF","00"); self~set("PV",self~at("IFF")>0)
  end
::method pushWord private
  use arg v,k="11"
  s=wrap(self~at("SP")-2,2); self~store(s,2,v,k); self~put("SP",s)
::method popWord private
  s=self~at("SP"); v=self~load(s,2); self~put("SP",wrap(s+2,2))
  return v
::method flags private                     /* F as a byte; bits 5 and 3 have no published meaning and read 0 */
  return self~flag("SF")*128+self~flag("ZF")*64+self~flag("HF")*16+self~flag("PV")*4+self~flag("NF")*2+self~flag("CF")
::method putFlags private
  use arg v
  b=x2b(d2x(v,2)); self~several("SF ZF HF PV NF CF",b~left(2)b~substr(4,1)b~right(3))
::method op_push
  expose pk
  use arg p
  if p="AF" then do
    a=self~copy("A"); k=self~kx; f=0; kf="1"
    do x over self~flagNames; if self~at(x)="?" then kf="0"; end
    if kf then f=self~flags
    self~pushWord(a*256+f,kf||k)
  end
  else do; v=self~copyPair(p); self~pushWord(v,pk); end
::method op_pop
  use arg p
  v=self~popWord; k=self~kx
  if p="AF" then do
    self~put("A",v%256,k~right(1))
    if k~left(1)="1" then self~putFlags(v//256)
    else self~several("SF ZF HF PV NF CF","??????")
  end
  else self~putPair(p,v,k)
::method op_ex
  expose pk
  use arg a,b
  select
    when a="DE" then do; v=self~copyPair("DE"); k=pk; w=self~copyPair("HL"); self~putPair("DE",w,pk); self~putPair("HL",v,k); end
    when a="AF" then do
      v=self~register("A"); w=self~register("A'"); self~put("A",w[1],w[2]); self~put("A'",v[1],v[2])
      f=""; do x over self~flagNames; f=f||self~at(x); end
      self~several("SF ZF HF PV NF CF",self~at("F'")); self~set("F'",f)
    end
    otherwise
      s=self~at("SP"); v=self~load(s,2); k=self~kx; w=self~copyPair(b); self~store(s,2,w,pk); self~putPair(b,v,k)
  end
::method op_exx
  expose pk
  do p over "BC DE HL"~makearray(" ")
    v=self~copyPair(p); k=pk; w=self~register(p"'")
    self~putPair(p,w[1],w[2]); self~put(p"'",v,k)
  end
::method moveBlock private
  use arg d,again
  h=self~pair("HL"); e=self~pair("DE"); c=wrap(self~pair("BC")-1,2)
  v=self~load(h); self~store(e,1,v,self~kx)
  self~putPair("HL",wrap(h+d,2)); self~putPair("DE",wrap(e+d,2)); self~putPair("BC",c)
  self~several("HF NF","00"); self~set("PV",c\=0)
  self~repeat(again & c\=0,again)
::method repeat private                    /* a repeated instruction is one step for each element */
  expose now slow
  use arg yes,can
  slow=yes
  if yes then self~set("PC",now~address)
::method op_ldi
  self~moveBlock(1,.false)
::method op_ldd
  self~moveBlock(-1,.false)
::method op_ldir
  self~moveBlock(1,.true)
::method op_lddr
  self~moveBlock(-1,.true)
::method compareBlock private
  use arg d,again
  h=self~pair("HL"); c=wrap(self~pair("BC")-1,2); a=self~need("A"); m=self~loadNeeded(h); r=wrap(a-m,1)
  self~signs(r); self~set("HF",a//16<m//16); self~set("NF",1); self~set("PV",c\=0)
  self~putPair("HL",wrap(h+d,2)); self~putPair("BC",c)
  self~repeat(again & c\=0 & r\=0,again)
::method op_cpi
  self~compareBlock(1,.false)
::method op_cpd
  self~compareBlock(-1,.false)
::method op_cpir
  self~compareBlock(1,.true)
::method op_cpdr
  self~compareBlock(-1,.true)
::method sum private
  use arg a,m,c
  r=a+m+c; v=r//256
  self~set("HF",a//16+m//16+c>15); self~set("PV",(a%128=m%128)*(v%128\=a%128)); self~set("NF",0); self~set("CF",r>255); self~signs(v)
  return v
::method difference private
  use arg a,m,c
  r=a-m-c; v=wrap(r,1)
  self~set("HF",a//16<m//16+c); self~set("PV",(a%128\=m%128)*(v%128\=a%128)); self~set("NF",1); self~set("CF",r<0); self~signs(v)
  return v
::method op_add
  use arg a,b
  if a="A" then do; m=self~byte(b); self~put("A",self~sum(self~need("A"),m,0)); return; end
  x=self~pair(a); y=self~pair(b)
  self~set("HF",x//4096+y//4096>4095); self~set("NF",0); self~set("CF",x+y>65535)
  self~putPair(a,(x+y)//65536)
::method op_adc
  use arg a,b
  c=self~flag("CF")
  if a="A" then do; m=self~byte(b); self~put("A",self~sum(self~need("A"),m,c)); return; end
  x=self~pair(a); y=self~pair(b); r=x+y+c; v=r//65536
  self~set("HF",x//4096+y//4096+c>4095); self~set("NF",0); self~set("CF",r>65535)
  self~set("PV",(x%32768=y%32768)*(v%32768\=x%32768)); self~set("SF",v%32768); self~set("ZF",v=0); self~putPair(a,v)
::method op_sbc
  use arg a,b
  c=self~flag("CF")
  if a="A" then do
    if b="A" then self~put("A",self~difference(0,0,c))
    else do; m=self~byte(b); self~put("A",self~difference(self~need("A"),m,c)); end
    return
  end
  if b="HL" then do; x=0; y=0; end            /* SBC HL,HL depends on the carry alone */
  else do; x=self~pair(a); y=self~pair(b); end
  r=x-y-c; v=wrap(r,2)
  self~set("HF",x//4096<y//4096+c); self~set("NF",1); self~set("CF",r<0)
  self~set("PV",(x%32768\=y%32768)*(v%32768\=x%32768)); self~set("SF",v%32768); self~set("ZF",v=0); self~putPair(a,v)
::method op_sub
  use arg b
  if b="A" then self~put("A",self~difference(0,0,0))
  else do; m=self~byte(b); self~put("A",self~difference(self~need("A"),m,0)); end
::method op_cp
  use arg b
  m=self~byte(b); self~difference(self~need("A"),m,0)
::method op_and
  use arg b
  v=band(self~byte(b),self~need("A"),1); self~put("A",v); self~signs(v,.true); self~several("HF NF CF","100")
::method op_or
  use arg b
  v=bor(self~byte(b),self~need("A"),1); self~put("A",v); self~signs(v,.true); self~several("HF NF CF","000")
::method op_xor
  use arg b
  if b="A" then v=0
  else v=bxor(self~byte(b),self~need("A"),1)
  self~put("A",v); self~signs(v,.true); self~several("HF NF CF","000")
::method op_inc
  use arg w
  if w~length=2 then do; self~putPair(w,wrap(self~pair(w)+1,2)); return; end
  x=self~byte(w); v=(x+1)//256; self~putByte(w,v)
  self~signs(v); self~set("HF",x//16=15); self~set("PV",x=127); self~set("NF",0)
::method op_dec
  use arg w
  if w~length=2 then do; self~putPair(w,wrap(self~pair(w)-1,2)); return; end
  x=self~byte(w); v=wrap(x-1,1); self~putByte(w,v)
  self~signs(v); self~set("HF",x//16=0); self~set("PV",x=128); self~set("NF",1)
::method op_daa
  a=self~need("A"); c=self~flag("CF"); h=self~flag("HF"); n=self~flag("NF"); f=0
  if h | a//16>9 then f=6
  if c | a>153 then do; f=f+96; c=1; end
  if n then do; v=wrap(a-f,1); h=h*(a//16<6); end
  else do; v=(a+f)//256; h=a//16>9; end
  self~put("A",v); self~signs(v,.true); self~set("HF",h); self~set("CF",c)
::method op_cpl
  self~put("A",255-self~need("A")); self~several("HF NF","11")
::method op_neg
  self~put("A",self~difference(0,self~need("A"),0))
::method op_ccf
  c=self~flag("CF"); self~set("HF",c); self~set("NF",0); self~set("CF",1-c)
::method op_scf
  self~several("HF NF CF","001")
::method op_nop
  return
::method op_halt
  call fault "HALTED","HALT waits for an interrupt, and there are none here","Leave the program with RET, or JP 0 under CP/M."
::method op_di
  self~set("IFF",0)
::method op_ei
  self~set("IFF",1)
::method op_im
  use arg w
  self~set("IM",w~substr(2))
::method turned private                    /* all rotates and shifts: result, sets C */
  use arg what,x
  select
    when what="RLC" then do; c=x%128; v=x*2//256+c; end
    when what="RRC" then do; c=x//2; v=x%2+128*c; end
    when what="RL" then do; c=x%128; v=x*2//256+self~flag("CF"); end
    when what="RR" then do; c=x//2; v=x%2+128*self~flag("CF"); end
    when what="SLA" then do; c=x%128; v=x*2//256; end
    when what="SRA" then do; c=x//2; v=x%2+x%128*128; end
    otherwise c=x//2; v=x%2
  end
  self~set("CF",c); self~several("HF NF","00")
  return v
::method shift private
  use arg what,w
  v=self~turned(what,self~byte(w)); self~signs(v,.true); self~putByte(w,v)
::method op_rlc
  use arg w
  self~shift("RLC",w)
::method op_rrc
  use arg w
  self~shift("RRC",w)
::method op_rl
  use arg w
  self~shift("RL",w)
::method op_rr
  use arg w
  self~shift("RR",w)
::method op_sla
  use arg w
  self~shift("SLA",w)
::method op_sra
  use arg w
  self~shift("SRA",w)
::method op_srl
  use arg w
  self~shift("SRL",w)
::method op_rlca
  self~put("A",self~turned("RLC",self~need("A")))
::method op_rrca
  self~put("A",self~turned("RRC",self~need("A")))
::method op_rla
  self~put("A",self~turned("RL",self~need("A")))
::method op_rra
  self~put("A",self~turned("RR",self~need("A")))
::method op_rld
  h=self~pair("HL"); m=self~loadNeeded(h); a=self~need("A")
  self~store(h,1,m//16*16+a//16); v=a-a//16+m%16; self~put("A",v); self~signs(v,.true); self~several("HF NF","00")
::method op_rrd
  h=self~pair("HL"); m=self~loadNeeded(h); a=self~need("A")
  self~store(h,1,a//16*16+m%16); v=a-a//16+m//16; self~put("A",v); self~signs(v,.true); self~several("HF NF","00")
::method op_bit
  use arg n,w
  b=self~byte(w)%2**n~substr(2)//2
  self~set("ZF",1-b); self~several("SF HF PV NF","?1?0")
::method op_set
  use arg n,w
  x=self~byte(w); p=2**n~substr(2)
  self~putByte(w,x+p*(1-x%p//2))
::method op_res
  use arg n,w
  x=self~byte(w); p=2**n~substr(2)
  self~putByte(w,x-p*(x%p//2))
::method condition private
  use arg c
  n=wordpos(c,"NZ Z NC C PO PE P M")
  v=self~flag("ZF CF PV SF"~word((n+1)%2))
  if n//2=1 then return 1-v
  return v
::method op_jp
  use arg a,b
  if a~left(1)="[" then do
    t=self~pair(a~substr(2)); self~jumpedBack(t); self~set("PC",t)
  end
  else if b==.nil then self~set("PC",a~substr(2))
  else if self~condition(a) then self~set("PC",b~substr(2))
::method op_jr
  expose slow
  use arg a,b
  if b==.nil then self~set("PC",a~substr(2))
  else do
    slow=self~condition(a)
    if slow then self~set("PC",b~substr(2))
  end
::method op_djnz
  expose slow
  use arg a
  b=wrap(self~need("B")-1,1); self~put("B",b); slow=(b\=0)
  if slow then self~set("PC",a~substr(2))
::method op_call
  expose slow
  use arg a,b
  if b\==.nil then do
    slow=self~condition(a)
    if \slow then return
    a=b
  end
  back=self~pc; self~pushWord(back); self~pushFrame(back,self~at("SP")); self~set("PC",a~substr(2))
::method op_rst
  use arg a
  back=self~pc; self~pushWord(back); self~pushFrame(back,self~at("SP")); self~set("PC",a~substr(2))
::method op_ret
  expose slow
  use arg a
  if a\==.nil then do
    slow=self~condition(a)
    if \slow then return
  end
  sp=self~at("SP"); v=self~popWord
  if self~kx~pos("0")>0 then self~uninitialised("the return address at" self~machine~where(sp),"The stack pointer is probably not where it was at entry.")
  self~popFrame(v,sp,"RET"); self~set("PC",v)
::method op_reti
  self~op_ret(.nil)
::method op_retn
  self~op_ret(.nil)
::method op_in
  use arg r,p
  if p="PC" then port=self~pair("BC")
  else port=self~need("A")*256+p~substr(2)
  v=self~environment~portIn(port); self~put(r,v)
  if p="PC" then do; self~signs(v,.true); self~several("HF NF","00"); end
::method op_out
  use arg p,r
  if p="PC" then port=self~pair("BC")
  else port=self~need("A")*256+p~substr(2)
  self~environment~portOut(port,self~need(r))
::method op_service
  use arg name
  self~environment~serve(name)
  if self~environment~at("EXIT")==.nil then self~op_ret(.nil)

::class CpmEnvironment public subclass AsmEnvironment
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("CP/M: BDOS calls at 5",x2d("FE00"),0,input)
  self~stackSize=4096
::method exitAdvice
  return "RET from the main program, JP 0, or BDOS function 0"
::method serviceAt
  use arg a
  if a=5 then return "BDOS"
  return ""
::method portIn
  use arg p
  call fault "NOT_MODELLED","reads port $"d2x(p//256,2)", and no device is connected there"
::method portOut
  use arg p,v
  call fault "NOT_MODELLED","writes port $"d2x(p//256,2)", and no device is connected there"
::method serve
  n=self~needed("C",1,"the BDOS function number")
  select
    when n=0 then self~set("EXIT",0)
    when n=1 then do
      c=self~take(1)
      if c=="" then call fault "END_OF_INPUT","asks for a character, and there is none left","Give input with --input or --stdin."
      self~cpu~setRegister("A",c2d(c)); self~cpu~setRegister("L",c2d(c))
    end
    when n=2 then self~print(d2c(self~needed("E",1,"the character")))
    when n=9 then do
      a=self~needed("D",1,"the text address")*256+self~needed("E",1,"the text address"); t=""
      do forever
        c=self~memory~read(a+t~length,1)
        if self~memory~known="0" then self~cpu~uninitialised("the byte at" self~machine~where(a+t~length) "in output","Does the text end with a $?")
        if c="$" then leave
        t=t||c
      end
      self~print(t)
    end
    otherwise call fault "NOT_MODELLED","BDOS function" n "is not modelled","Modelled: 0 end, 1 read a character, 2 print a character, 9 print a text that ends with $."
  end

::class Z80Assembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose cpu
  use arg cpu
  self~init:super(cpu~instructionSet,.array~of(";"),256,2)
::method hereToken
  return "$"
::method isRegister
  use arg w
  return wordpos(w~upper,"A B C D E H L AF BC DE HL SP IX IY I R IXH IXL IYH IYL")>0
::method known
  use arg w
  if wordpos(w~upper,"SET ORG")>0 then return .true
  return self~known:super(w)
::method isDirective
  use arg m
  if m~upper="SET" then return .false          /* SET is an instruction here */
  return self~isDirective:super(m)
::method encode
  expose cpu
  use arg l
  l~group="code/rx"
  m=l~mnemonic; forms=cpu~formsFor(m)
  if forms==.nil then self~unknownMnemonic(m)
  a=.array~new
  t=l~rest
  if t~upper~pos("AF'")>0 then t=t~upper~changestr("AF'","AF_")
  do x over self~splitOperands(t); a~append(x~strip); end
  if wordpos(m,"ADD ADC SBC")>0 & a~items=1 then a=.array~of("A",a[1])
  if wordpos(m,"SUB AND OR XOR CP")>0 & a~items=2 then if a[1]~upper="A" then a=.array~of(a[2])
  range=.nil
  do z over forms
    if z~words~items\=a~items then iterate
    b=self~try(z,a)
    if b==.nil then iterate
    if b~isA(.AsmFault) then do; if range==.nil then range=b; iterate; end
    return b
  end
  if range\==.nil then raise syntax 93.900 array(range)
  self~noForm(l,self~instructionSet~published(m)~forms)
::method try private
  use arg z,a
  d=.directory~new; n=0; nn=0; disp=0; e=0; i=0
  do w over z~words
    i=i+1; t=a[i]; u=t~upper~space(0); inside=(u~left(1)="(" & self~closes(u)); reserved=self~isRegister(u)
    select
      when w="r" | w="s" then do
        k=wordpos(u,"B C D E H L . A")-1
        if k<0 then return .nil
        d[w]=k
      end
      when w="dd" then do; k=wordpos(u,"BC DE HL SP")-1; if k<0 then return .nil; d["d"]=k; end
      when w="qq" then do; k=wordpos(u,"BC DE HL AF")-1; if k<0 then return .nil; d["q"]=k; end
      when w="pp" then do; k=wordpos(u,"BC DE" z~index "SP")-1; if k<0 then return .nil; d["p"]=k; end
      when w="cc" then do; k=wordpos(u,"NZ Z NC C PO PE P M")-1; if k<0 then return .nil; d["c"]=k; end
      when w~right(3)="+d)" then do
        if u~left(3)\="("z~index | \inside then return .nil
        x=t~substr(t~upper~pos(z~index)+2)~strip~strip("T",")")
        if x=="" then v=0
        else if pos(x~left(1),"+-")=0 then return .nil
        else v=self~expression~value(x)
        if v=="?" then v=0
        if v<-128 | v>127 then return .AsmFault~new("OUT_OF_RANGE","the displacement" v "is outside -128 to 127")
        disp=v
      end
      when w="(nn)" | w="(n)" then do
        if \inside then return .nil
        if self~isRegister(u~strip("B","()")) | u~left(3)="(IX" | u~left(3)="(IY" then return .nil
        v=self~expression~value(t)
        if v=="?" then v=0
        hi=65535
        if w="(n)" then hi=255
        if v<0 | v>hi then return .AsmFault~new("OUT_OF_RANGE",t "is" v", outside 0 to" hi)
        if w="(n)" then n=v
        else nn=v
      end
      when wordpos(w,"n nn e b t")>0 then do
        if reserved | inside | u=="AF_" then return .nil
        if u~left(1)="(" & w\="n" then if inside then return .nil
        v=self~low(t)
        if v=="?" then do; v=0; if w="e" then v=self~here+2; end
        select
          when w="n" then do; if v<-128 | v>255 then return .AsmFault~new("OUT_OF_RANGE",t "is" v", which does not fit in 8 bits"); n=wrap(v,1); end
          when w="nn" then do; if v<-32768 | v>65535 then return .AsmFault~new("OUT_OF_RANGE",t "is" v", which does not fit in 16 bits"); nn=wrap(v,2); end
          when w="b" then do; if v<0 | v>7 then return .AsmFault~new("OUT_OF_RANGE","the bit number" v "is not 0 to 7"); d["b"]=v; end
          when w="t" then do; if v//8\=0 | v<0 | v>56 then return .AsmFault~new("OUT_OF_RANGE","RST goes to 0, 8, 16 ... 56, not" v); d["t"]=v%8; end
          otherwise e=v-self~here-2; if e<-128 | e>127 then return .AsmFault~new("OUT_OF_RANGE","the target" t "is" e "bytes away; a relative jump reaches -128 to 127","Use JP.")
        end
      end
      otherwise
        if u~changestr("AF_","AF'")\==w then do
          if \(w~datatype("W") & t~datatype("W")) then return .nil
          if w\=t then return .nil
        end
    end
  end
  b=""
  do c over z~cells
    select
      when c="n" then b=b||d2c(n)
      when c="nn" then b=b||d2c(nn,2)~reverse
      when c="d" then b=b||d2c(disp,1)
      when c="e" then b=b||d2c(e,1)
      otherwise
        do k over d~allIndexes
          if c~pos(k)>0 then c=c~overlay(x2b(d2x(d[k]))~right(c~countstr(k),"0"),c~pos(k))
        end
        b=b||x2c(b2x(c))
    end
  end
  return b
::method closes private                    /* does the first bracket close at the end? */
  use arg u
  depth=0
  do i=1 to u~length
    if u~subchar(i)="(" then depth=depth+1
    if u~subchar(i)=")" then do; depth=depth-1; if depth=0 then return i=u~length; end
  end
  return .false
