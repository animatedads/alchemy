/* Mos6502.cls - the NMOS MOS 6502 as a CPU module, its assembler, and a small C64-like environment.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Opcodes and cycles come from isa/mos6502.isa. */
::requires "AsmPlain.cls"
::options digits 45

::class Mos6502 public subclass AsmPlainCpu
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  expose byOpcode
  use arg set
  self~init:super("MOS 6502",set,16)
  byOpcode=.directory~new
  do p over set~instructions; do f over p~forms
    parse value f~encoding with o cycles
    f~chip=.array~of(x2c(o),cycles~strip("T","+")~strip("T","*"),cycles~right(1))
    byOpcode[x2c(o)]=f
  end; end
  self~clearRegisters
  self~set("CYCLES",0); self~set("D",0); self~set("I",1)
::method registerNames
  return .array~of("A","X","Y","S")
::method registerSize
  return 1
::method stackPointer
  return "S"
::method resultValue
  v=self~register("A")
  if v[2]="0" then return .nil
  return v[1]
::method parseRegister
  use arg t
  t=t~upper~strip
  if t="SP" then t="S"
  if wordpos(t,"A X Y S")>0 then return .array~of(t,1,.false)
  return .nil
::method reset
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  self~set("CYCLES",0); self~set("D",0); self~set("I",1); self~put("S",255); self~set("PC",entry)
  if returnAddress\=="" then do
    self~memory~poke(510,d2c(returnAddress-1,2)~reverse)
    self~put("S",253); self~pushFrame(returnAddress,253)
  end
::method decode
  expose byOpcode
  use arg address
  s=self~service(address,"OP_SERVICE")
  if s\==.nil then return s
  b=self~memory~fetchCode(address,3); o=b~left(1); f=byOpcode[o]
  if f==.nil then call fault "ILLEGAL_INSTRUCTION","the opcode $"c2x(o) "is not in the published instruction set of the 6502","Undocumented opcodes differ between chips and are refused."
  i=.AsmInstruction~new(address); w=f~operandText~space(0); m=f~instruction~mnemonic
  n=2
  if w=="" | w="A" then n=1
  if w~pos("abs")>0 then n=3
  if b~length<n then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  v=c2d(b~substr(2,n-1)~reverse)
  if n=1 then v=0
  i~form=f; i~length=n; i~bytes=b~left(n); i~mnemonic=m; i~op="OP_"m
  if w="rel" then do; v=wrap(address+2+signed(v,1),2); t=self~nameOf(v); end
  else if w="imm" then t="#$"d2x(v,2)
  else if n=1 then t=w
  else if n=2 then t=w~changestr("zp","$"d2x(v,2))
  else t=w~changestr("abs",self~nameOf(v))
  i~operands=.array~of(w,v); i~text=m~lower t
  i~text=i~text~strip
  return i
::method execute
  expose now slow
  use arg now
  slow=0
  self~set("PC",wrap(now~address+now~length,2))
  self~sendWith(now~op,now~operands)
  if now~form\==.nil then self~set("CYCLES",self~at("CYCLES")+now~form~chip[2]+slow)
/* the effective address; the 4+ entries cost one more when an index leaves the page */
::method place private
  expose now slow
  use arg w,v
  select
    when w="zp" | w="abs" then return v
    when w="zp,X" then return (v+self~need("X"," as an index"))//256
    when w="zp,Y" then return (v+self~need("Y"," as an index"))//256
    when w="abs,X" then a=v+self~need("X"," as an index")
    when w="abs,Y" then a=v+self~need("Y"," as an index")
    when w="(zp,X)" then return self~pointer((v+self~need("X"," as an index"))//256)
    otherwise v=self~pointer(v); a=v+self~need("Y"," as an index")
  end
  if now~form~chip[3]="+" then if a%256\=v%256 then slow=1
  return wrap(a,2)
::method pointer private                   /* in page zero, and wrapping inside it */
  use arg z
  return self~loadNeeded(z)+256*self~loadNeeded((z+1)//256)
::method fetch private
  use arg w,v
  if w="imm" then return v
  return self~loadNeeded(self~place(w,v))
::method nz private
  use arg v,r=""
  self~set("N",v%128); self~set("Z",v=0)
  if r\=="" then self~put(r,v)
::method loadTo private                    /* loading only moves: the flags of an unknown value are unknown */
  use arg r,w,v
  k="1"
  if w\="imm" then do; v=self~load(self~place(w,v)); k=self~kx; end
  self~nz(v); self~put(r,v,k)
  if k="0" then do; self~set("N","?"); self~set("Z","?"); end
::method op_lda
  use arg w,v
  self~loadTo("A",w,v)
::method op_ldx
  use arg w,v
  self~loadTo("X",w,v)
::method op_ldy
  use arg w,v
  self~loadTo("Y",w,v)
::method saveFrom private
  use arg r,w,v
  a=self~place(w,v); x=self~copy(r); self~store(a,1,x,self~kx)
::method op_sta
  use arg w,v
  self~saveFrom("A",w,v)
::method op_stx
  use arg w,v
  self~saveFrom("X",w,v)
::method op_sty
  use arg w,v
  self~saveFrom("Y",w,v)
::method op_ora
  use arg w,v
  self~nz(bor(self~fetch(w,v),self~need("A"),1),"A")
::method op_and
  use arg w,v
  self~nz(band(self~fetch(w,v),self~need("A"),1),"A")
::method op_eor
  use arg w,v
  self~nz(bxor(self~fetch(w,v),self~need("A"),1),"A")
::method op_adc                            /* decimal mode as the NMOS chip does it: Z from the binary sum */
  use arg w,v
  m=self~fetch(w,v); a=self~need("A"); c=self~flag("C"); s=a+m+c; b=s//256
  if self~at("D")=0 then do
    self~set("C",s>255); self~set("V",(a%128=m%128)*(b%128\=a%128)); self~nz(b,"A")
    return
  end
  self~decimalDigits(a,m)
  l=a//16+m//16+c
  if l>9 then l=(l+6)//16+16
  s=a-a//16+m-m//16+l
  self~set("N",s//256%128); self~set("V",(a%128=m%128)*(s//256%128\=a%128)); self~set("Z",b=0)
  if s>=160 then s=s+96
  self~set("C",s>255); self~put("A",s//256)
::method decimalDigits private
  use arg a,m
  if a//16>9 | a>159 | m//16>9 | m>159 then self~machine~note("NOT_DECIMAL","decimal arithmetic on $"d2x(a,2) "and $"d2x(m,2)", which are not both two decimal digits; the published manual does not define the result")
::method op_sbc
  use arg w,v
  m=self~fetch(w,v); a=self~need("A"); c=self~flag("C"); s=a-m-1+c; b=wrap(s,1)
  self~set("C",s>=0); self~set("V",(a%128\=m%128)*(b%128\=a%128))
  if self~at("D")=0 then do; self~nz(b,"A"); return; end
  self~decimalDigits(a,m); self~nz(b)
  l=a//16-m//16-1+c
  if l<0 then l=wrap(l-6,1)//16-16
  s=a-a//16-(m-m//16)+l
  if s<0 then s=s-96
  self~put("A",wrap(s,1))
::method compareWith private
  use arg r,w,v
  m=self~fetch(w,v); a=self~need(r); self~set("C",a>=m); self~nz(wrap(a-m,1))
::method op_cmp
  use arg w,v
  self~compareWith("A",w,v)
::method op_cpx
  use arg w,v
  self~compareWith("X",w,v)
::method op_cpy
  use arg w,v
  self~compareWith("Y",w,v)
::method op_bit
  use arg w,v
  m=self~fetch(w,v); self~set("N",m%128); self~set("V",m%64//2); self~set("Z",band(m,self~need("A"),1)=0)
::method change private                    /* read, change, write back */
  use arg what,w,v
  if w="A" then x=self~need("A")
  else do; a=self~place(w,v); x=self~loadNeeded(a); end
  select
    when what="ASL" then do; self~set("C",x%128); y=x*2//256; end
    when what="LSR" then do; self~set("C",x//2); y=x%2; end
    when what="ROL" then do; c=self~flag("C"); self~set("C",x%128); y=x*2//256+c; end
    when what="ROR" then do; c=self~flag("C"); self~set("C",x//2); y=x%2+128*c; end
    when what="INC" then y=(x+1)//256
    otherwise y=wrap(x-1,1)
  end
  self~nz(y)
  if w="A" then self~put("A",y)
  else self~store(a,1,y)
::method op_asl
  use arg w,v
  self~change("ASL",w,v)
::method op_lsr
  use arg w,v
  self~change("LSR",w,v)
::method op_rol
  use arg w,v
  self~change("ROL",w,v)
::method op_ror
  use arg w,v
  self~change("ROR",w,v)
::method op_inc
  use arg w,v
  self~change("INC",w,v)
::method op_dec
  use arg w,v
  self~change("DEC",w,v)
::method op_inx
  self~nz((self~need("X")+1)//256,"X")
::method op_iny
  self~nz((self~need("Y")+1)//256,"Y")
::method op_dex
  self~nz(wrap(self~need("X")-1,1),"X")
::method op_dey
  self~nz(wrap(self~need("Y")-1,1),"Y")
::method op_tax
  self~nz(self~need("A"),"X")
::method op_tay
  self~nz(self~need("A"),"Y")
::method op_txa
  self~nz(self~need("X"),"A")
::method op_tya
  self~nz(self~need("Y"),"A")
::method op_tsx
  self~nz(self~at("S"),"X")
::method op_txs
  self~put("S",self~need("X"))
::method pushByte private
  use arg v,k="1"
  s=self~at("S"); self~store(256+s,1,v,k); self~put("S",wrap(s-1,1))
::method pullByte private
  s=(self~at("S")+1)//256; v=self~load(256+s); self~put("S",s)
  return v
::method op_pha
  v=self~copy("A"); self~pushByte(v,self~kx)
::method op_pla
  v=self~pullByte; k=self~kx; self~nz(v); self~put("A",v,k)
  if k="0" then do; self~set("N","?"); self~set("Z","?"); end
::method op_php
  self~pushByte(self~status+16)
::method status private
  return self~flag("N")*128+self~flag("V")*64+32+self~flag("D")*8+self~flag("I")*4+self~flag("Z")*2+self~flag("C")
::method op_plp
  v=self~pullByte
  if self~kx="0" then self~uninitialised("the flags on the stack")
  b=x2b(d2x(v,2)); i=0
  do f over "N V - - D I Z C"~makearray(" ")
    i=i+1
    if f\="-" then self~set(f,b~subchar(i))
  end
::method op_clc
  self~set("C",0)
::method op_sec
  self~set("C",1)
::method op_cli
  self~set("I",0)
::method op_sei
  self~set("I",1)
::method op_clv
  self~set("V",0)
::method op_cld
  self~set("D",0)
::method op_sed
  self~set("D",1)
::method op_nop
  return
::method branch private
  expose slow
  use arg yes,v
  if \yes then return
  slow=1+(v%256\=self~pc%256); self~set("PC",v)
::method op_bpl
  use arg w,v
  self~branch(self~flag("N")=0,v)
::method op_bmi
  use arg w,v
  self~branch(self~flag("N")=1,v)
::method op_bvc
  use arg w,v
  self~branch(self~flag("V")=0,v)
::method op_bvs
  use arg w,v
  self~branch(self~flag("V")=1,v)
::method op_bcc
  use arg w,v
  self~branch(self~flag("C")=0,v)
::method op_bcs
  use arg w,v
  self~branch(self~flag("C")=1,v)
::method op_bne
  use arg w,v
  self~branch(self~flag("Z")=0,v)
::method op_beq
  use arg w,v
  self~branch(self~flag("Z")=1,v)
::method op_jmp
  use arg w,v
  if w="abs" then self~set("PC",v)
  else do                                     /* the NMOS chip does not carry into the high byte */
    h=v-v//256+(v+1)//256
    if v//256=255 then self~machine~note("JMP_PAGE_WRAP","JMP ($"d2x(v,4)") reads its high byte from $"d2x(h,4)", not from the next page: a well-known fault of the NMOS 6502")
    self~set("PC",self~loadNeeded(v)+256*self~loadNeeded(h))
  end
::method op_jsr
  use arg w,v
  back=wrap(self~pc-1,2)
  self~pushByte(back%256); self~pushByte(back//256)
  self~pushFrame(self~pc,self~at("S"))
  self~set("PC",v)
::method op_rts
  sp=self~at("S"); l=self~pullByte; k=self~kx; h=self~pullByte
  if k\="1" | self~kx\="1" then self~uninitialised("the return address on the stack","The stack pointer is probably not where it was at entry.")
  a=wrap(l+256*h+1,2)
  self~popFrame(a,sp,"RTS")
  self~set("PC",a)
::method op_rti
  self~op_plp; l=self~pullByte; h=self~pullByte; self~set("PC",l+256*h)
::method op_brk
  if self~memory~regionAt(65534)==.nil then call fault "BREAKPOINT_TRAP","BRK was reached, and there is no handler at $FFFE","BRK is opcode 0: has the program run into empty memory?"
  a=wrap(self~pc+1,2)
  self~pushByte(a%256); self~pushByte(a//256); self~pushByte(self~status+16)
  self~set("I",1); self~set("PC",self~loadNeeded(65534)+256*self~loadNeeded(65535))
::method op_service
  use arg name
  self~environment~serve(name); self~op_rts

::class KernalEnvironment public subclass AsmEnvironment
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  use arg input=""
  self~init:super("CHROUT at $FFD2 and CHRIN at $FFCF, as on the C64",512,x2d("FFF0"),input)
::method exitAdvice
  return "RTS from the main program"
::method prepare
  use arg program
  self~memory~map(0,256,"rw","page zero"); self~memory~map(256,256,"rw","the stack")
  self~cpu~reset(program~entry,512,self~returnAddress)
::method serviceAt
  use arg a
  if a=65490 then return "CHROUT"
  if a=65487 then return "CHRIN"
  return ""
::method serve
  use arg name
  if name="CHROUT" then self~print(d2c(self~needed("A",1,"the character"))~translate("0A"x,"0D"x))
  else do
    c=self~take(1)
    if c=="" then call fault "END_OF_INPUT","asks for a character, and there is none left","Give input with --input or --stdin."
    self~cpu~setRegister("A",c2d(c~translate("0D"x,"0A"x)))
  end

::class Mos6502Assembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-24"
::method init
  use arg cpu
  self~init:super(cpu~instructionSet,.array~of(";"),2048,2)
::method hereToken
  return "*"
::method isRegister
  use arg w
  return wordpos(w~upper,"A X Y")>0
::method encode
  use arg l
  l~group="code/rx"
  p=self~instructionSet~published(self~instructionSet~realName(l~mnemonic))
  if p==.nil then self~unknownMnemonic(l~mnemonic)
  t=l~rest~strip; u=t~upper~space(0); e=t; short=.true
  select
    when u=="" | u=="A" then do; modes=.array~of("","A"); e=""; end
    when u~left(1)="#" then do; modes=.array~of("imm"); e=t~substr(2); end
    when u~left(1)="(" & u~right(3)=",X)" then do; modes=.array~of("(zp,X)"); e=t~substr(2,t~lastPos(",")-2); end
    when u~left(1)="(" & u~right(3)="),Y" then do; modes=.array~of("(zp),Y"); e=t~substr(2,t~lastPos(")")-2); end
    when u~left(1)="(" & u~right(1)=")" then do; modes=.array~of("(abs)"); e=t~substr(2,t~length-2); end
    when u~right(2)=",X" then do; modes=.array~of("zp,X","abs,X"); e=t~left(t~lastPos(",")-1); end
    when u~right(2)=",Y" then do; modes=.array~of("zp,Y","abs,Y"); e=t~left(t~lastPos(",")-1); end
    otherwise modes=.array~of("rel","zp","abs")
  end
  if e=="" then v=0
  else v=self~low(e)
  do m over modes; do f over p~forms
    if f~operandText~space(0)\==m then iterate
    o=f~chip[1]
    select
      when m=="" | m="A" then return o
      when m="imm" then return o||d2c(wrap(self~ranged(v,-128,255,t),1),1)
      when m="rel" then do
        if v=="?" then d=0
        else d=v-self~here-2
        return o||d2c(self~ranged(d,-128,127,"the distance to" t),1)
      end
      when m~pos("zp")>0 then do
        if modes~items>1 then if v=="?" | self~floor>2 then iterate
        if modes~items>1 then if v>255 | v<0 then iterate
        return o||d2c(self~ranged(v,0,255,"the page zero address" e),1)
      end
      otherwise return o||d2c(self~ranged(v,0,65535,"the address" e),2)~reverse
    end
  end; end
  h=""
  self~noForm(l,p~forms)
