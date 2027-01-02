/* Ppc64.cls - Power ISA, 64-bit big-endian, as a CPU module, and its assembler syntax.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Everything about encodings comes from isa/ppc64.isa.
 *
 * What the book leaves undefined is kept unknown here, and a program that then uses it is stopped:
 * the upper half of a register after MULHW or DIVW, a quotient after a division by zero, the bits
 * of CR that no instruction has set, the carry before an instruction has produced one. */
::requires "AsmPlain.cls"
::requires "Ppc64Vector.cls"
::requires "Ppc64VectorFloat.cls"
::requires "Ppc64Float.cls"
::requires "Ppc64Vsx.cls"
::options digits 45

::class Ppc64 public subclass AsmPlainCpu inherit Ppc64FloatOps Ppc64VectorOps Ppc64VectorFloatOps Ppc64VsxOps
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
::method init
  expose names byMajor widths zeroBase shortWay shortTaken
  use arg set,title="Power ISA 64-bit"
  self~init:super(title,set,64)
  shortWay=.true; shortTaken=0
  names=.array~new
  do i=0 to 31; names~append("R"i); end
  do i=0 to 31; names~append("F"i); end      /* the floating-point registers: 64 bits each, loaded, stored and moved; no arithmetic */
  names~append("LR"); names~append("CTR"); names~append("CR"); names~append("FPSCR")
  do i=0 to 31; names~append("V"i); end
  names~append("VSCR")                       /* the status and control of the vector facility (dev70) */      /* the vector registers (dev64): 128 bits each, loaded and stored; no arithmetic */
  widths=.directory~new
  do w over "RT RS RA RB RC TO BO BI BT BA BB SH MB ME BC FRT FRS FRA FRB FRC VRT VRS VRA VRB VRC UIM SIM"~makearray(" "); widths[w]=5; end; widths["SHB"]=4
  widths["FLM"]=8; widths["U"]=4
  do w over "L AA LK Rc OE"~makearray(" "); widths[w]=1; end
  widths["BF"]=3; widths["BFA"]=3; widths["BH"]=2; widths["SI"]=16; widths["UI"]=16; widths["D"]=16
  widths["DS"]=14; widths["BD"]=14; widths["LI"]=24; widths["FXM"]=8
  /* where the book says (RA|0) */
  zeroBase="ADDI ADDIS ISEL LMW STMW LWARX LDARX STWCX. STDCX. LBARX LHARX STBCX. STHCX. LVX STVX LVXL STVXL LVSL LVSR LVEBX LVEHX LVEWX STVEBX STVEHX STVEWX LXVW4X LXVD2X STXVW4X STXVD2X LXSIWZX LXSIWAX STXSIWX"
  byMajor=.directory~new
  do p over set~instructions; do f over p~forms
    cells=.array~new
    do w over f~encoding~makearray(" ")
      select
        when w~verify("01")=0 then do i=1 to w~length; cells~append(w~subchar(i)); end
        when w~pos("[")>0 then do
          parse var w field "[" a ":" b "]"
          if b="" then do; parse var w field "[" a "]"; b=a; end
          do k=a to b by -1; cells~append(field"."k); end
        end
        when widths~hasIndex(w) then do k=widths[w]-1 to 0 by -1; cells~append(w"."k); end
        otherwise call fault "BAD_INSTRUCTION_SET",p~mnemonic": the field" w "is not known"
      end
    end
    if cells~items\=32 then call fault "BAD_INSTRUCTION_SET",p~mnemonic": the pattern has" cells~items "bits"
    f~chip=.BitPattern~new(cells)
    k=""
    do i=1 to 6; k=k||cells[i]; end
    if byMajor[k]==.nil then byMajor[k]=.array~of(.array~new,.array~new,.array~new)      /* masks, what they must give, the forms: side by side, so that decode asks no object (dev63) */
    byMajor[k][1]~append(f~chip~mask); byMajor[k][2]~append(f~chip~match); byMajor[k][3]~append(f)
  end; end
  self~clearRegisters
::method registerNames
  expose names
  return names
::method registerSize
  use arg r
  if r=="CR" | r=="FPSCR" | r=="VSCR" then return 4
  if r~left(1)=="V" then return 16
  return 8
::method stackPointer
  return "R1"
::method preserved                         /* the 64-bit ABIs of AIX and Linux agree on these */
  return "R14 R15 R16 R17 R18 R19 R20 R21 R22 R23 R24 R25 R26 R27 R28 R29 R30 R31"~makearray(" ")
::method resultValue
  v=self~register("R3")
  if v[2]\=="11111111" then return .nil
  return signed(v[1],8)
::method parseRegister
  use arg t
  t=t~upper~strip~strip("L","%")
  if t=="SP" then t="R1"
  if t=="RTOC" | t=="TOC" then t="R2"
  if t=="LR" | t=="CTR" then return .array~of(t,8,.false)
  if t~left(1)=="R" then if t~substr(2)~datatype("W") then if t~substr(2)>=0 & t~substr(2)<32 & t~substr(2)~length<3 then return .array~of("R"t~substr(2)~trunc,8,.false)
  if t~left(1)=="F" then if t~substr(2)~datatype("W") then if t~substr(2)>=0 & t~substr(2)<32 & t~substr(2)~length<3 then return .array~of("F"t~substr(2)~trunc,8,.false)
  return .nil
::method clearRegisters
  self~clearRegisters:super
  self~set("K.CR.BITS",copies("0",32))
  do i=0 to 31; self~set("K.R"i".BITS",""); end
  self~set("M.BITS","")
  self~fpscrStart
  self~vsxStart
/* What is known of a register is kept byte by byte, as on every chip here.  Compilers also move single bits
 * between a register and CR (MFOCRF, RLWIMI, MTOCRF), so a register can carry marks for its 64 bits as well:
 * K.Rn.BITS, highest bit first, or "" when the bytes say it all. */
::method put
  use arg r,v,k=""
  if k=="" then k=copies("1",self~registerSize(r))
  self~set(r,v); self~set("K."r,k)
  if r~left(1)=="R" then if self~at("K."r".BITS")\=="" then self~set("K."r".BITS","")
  if r~left(1)=="F" then if r\=="FPSCR" then self~vsxForget(r~substr(2))
::method setRegister
  use arg name,value
  self~setRegister:super(name,value)
  if name~left(1)=="R" then if self~at("K."name".BITS")\=="" then self~set("K."name".BITS","")
  if name~left(1)=="F" then if name\=="FPSCR" then self~vsxForget(name~substr(2))
::method putBits                           /* a value with a mark for each of its 64 bits */
  use arg r,v,kb
  k=self~kBytes(kb)
  self~put(r,v,k)
  if self~kBits(k)\==kb then self~set("K."r".BITS",kb)
::method kBytesOf                          /* for the checks: 64 marks as 8 */
  use arg b
  return self~kBytes(b)
::method bitsKnown                         /* 64 marks, highest bit first */
  use arg r
  b=self~at("K."r".BITS")
  if b\=="" then return b
  return self~kBits(self~at("K."r))
::method reset
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  self~set("SO",0); self~set("OV",0); self~set("OV32",0)          /* the summary bit starts clear; a carry does not exist yet */
  top=stackTop-256; top=top-top//16                               /* room above for the caller's frame: a callee stores LR and CR there */
  self~put("R1",top); self~set("PC",entry); self~set("RESERVED","")
  self~put("VSCR",65536)                                          /* NJ is 1 in every Linux process (dev70); the vector registers themselves are as nobody has set them */
  self~put("R12",entry)                                           /* ELF V2: a function entered at its global entry finds its own address here */
  if returnAddress\=="" then do
    self~put("LR",returnAddress); self~enter(returnAddress)
  end
/* A process that Linux has just started: the kernel clears the registers (arch/powerpc/kernel/process.c, start_thread: the
   general registers, CTR, LR, XER and CR are 0, and a new process has floating-point registers of 0).  The ABI promises only
   R1; but a C library saves and restores CR and the non-volatile registers as it finds them, and with registers that nobody
   ever set it could not run.  So this is what a started process gets when its stack is built as Linux builds it. */
::method linuxStart
  use arg entry,sp
  do i=0 to 31; self~put("R"i,0); self~put("F"i,0); self~put("V"i,0); end
  self~put("VSCR",65536)                     /* as Linux starts a process: NJ is 1 */
  self~vsxStart(.true)
  self~put("R1",sp); self~put("R12",entry); self~put("LR",0); self~put("CTR",0)
  self~crWrite(0,copies("1",32)); self~set("CA",0); self~set("CA32",0); self~fpscrStart(.true)
/* ---------- the condition register: 32 bits, each known or not ---------- */
::method crValue
  return self~at("CR")
::method crWrite private
  use arg value,known
  self~set("CR",value); self~set("K.CR.BITS",known)
  k=""
  do j=3 to 0 by -1; k=k||(known~substr(j*8+1,8)~pos("0")=0); end
  self~set("K.CR",k)
::method crBit                             /* a bit something depends on; bit 0 is LT of CR0 */
  use arg i
  if self~at("K.CR.BITS")~subchar(i+1)\=="1" then self~uninitialised(self~crName(i))
  return self~at("CR")%2**(31-i)//2
::method crName
  use arg i
  return "the" "LT GT EQ SO"~word(i//4+1) "bit of CR"i%4
::method crSet                             /* first bit, how many, value, known characters */
  use arg i,n,v,k=""
  if k=="" then k=copies("1",n)
  bits=x2b(d2x(self~at("CR"),8))~overlay(x2b(d2x(v,8))~right(n),i+1)
  self~crWrite(x2d(b2x(bits)),self~at("K.CR.BITS")~overlay(k,i+1))
::method record private                    /* CR0 from a 64-bit result */
  use arg v
  s=signed(v,8)
  self~crSet(0,4,(s<0)*8+(s>0)*4+(s=0)*2+self~flag("SO"))
::method recordUndefined private           /* LT GT EQ of CR0 are undefined after this instruction; SO is copied */
  self~crSet(0,4,self~flag("SO"),"0001")
::method base private                      /* (RA|0) */
  use arg d,why=" as an address"
  if d["RA"]=="R0" then return 0
  return self~need(d["RA"],why)
/* ---------- decode ---------- */
::method decode
  expose byMajor zeroBase
  use arg address
  if address//4\=0 then call fault "ADDRESS_ERROR","runs an instruction at" self~machine~where(address)", which is not a multiple of 4"
  b=self~memory~fetchCode(address,4)
  if b~length<4 then call fault "EXECUTE_DATA","an instruction runs past the end of the program code"
  bits=x2b(c2x(b)); hit=.nil
  lst=byMajor[bits~left(6)]
  if lst\==.nil then do
    mk=lst[1]; mt=lst[2]
    do j=1 to mk~items; if bitand(b,mk[j])==mt[j] then do; hit=lst[3][j]; leave; end; end
  end
  if hit==.nil then do
    h=""
    if b=="00000000"x then h="A word of zeros is never an instruction, so that running into empty memory is noticed."
    call fault "ILLEGAL_INSTRUCTION","the word 0x"c2x(b) "is not an instruction this chip file publishes",h
  end
  i=.AsmInstruction~new(address); d=hit~chip~all(bits); m=hit~instruction~mnemonic
  i~form=hit; i~length=4; i~bytes=b; d["pc"]=address; d["name"]=m
  v=d["RT"]; if v\==.nil then d["RT"]="R"v; v=d["RS"]; if v\==.nil then d["RS"]="R"v; v=d["RA"]; if v\==.nil then d["RA"]="R"v
  v=d["RB"]; if v\==.nil then d["RB"]="R"v; v=d["RC"]; if v\==.nil then d["RC"]="R"v
  v=d["FRT"]; if v\==.nil then d["FRT"]="F"v; v=d["FRS"]; if v\==.nil then d["FRS"]="F"v; v=d["FRA"]; if v\==.nil then d["FRA"]="F"v
  v=d["FRB"]; if v\==.nil then d["FRB"]="F"v; v=d["FRC"]; if v\==.nil then d["FRC"]="F"v
  v=d["VRT"]; if v\==.nil then d["VRT"]="V"v; v=d["VRS"]; if v\==.nil then d["VRS"]="V"v
  v=d["VRA"]; if v\==.nil then d["VRA"]="V"v; v=d["VRB"]; if v\==.nil then d["VRB"]="V"v; v=d["VRC"]; if v\==.nil then d["VRC"]="V"v
  v=d["SIM"]; if v\==.nil then if v>15 then d["SIM"]=v-32
  v=d["SI"]; if v\==.nil then if v>=32768 then d["SI"]=v-65536; v=d["D"]; if v\==.nil then if v>=32768 then d["D"]=v-65536
  if d["DS"]\==.nil then do; v=d["DS"]; if v>=8192 then v=v-16384; d["D"]=v*4; end
  rel=.nil
  if d["BD"]\==.nil then do; rel=d["BD"]; if rel>=8192 then rel=rel-16384; end
  if d["LI"]\==.nil then do; rel=d["LI"]; if rel>=8388608 then rel=rel-16777216; end
  if rel\==.nil then do
    if d["AA"]=1 then d["target"]=wrap(rel*4,8)
    else d["target"]=wrap(address+rel*4,8)
  end
  shown=m
  if d["OE"]==1 then shown=shown"O"
  if d["Rc"]==1 then shown=shown"."
  if d["LK"]==1 then shown=shown"L"
  if d["AA"]==1 then shown=shown"A"
  i~mnemonic=m; i~op="OP_"m~changestr(".","R")
  /* loads and stores are one operation with a description */
  r=self~memoryKind(m,d["RB"]\==.nil)
  if r\==.nil then do
    i~op="OP_MEMORY"; d["size"]=r[1]; d["store"]=r[2]; d["algebraic"]=r[3]; d["update"]=r[4]; d["reversed"]=r[5]
  end
  if self~isVector(m) then do; i~op="OP_VECTOR"; d["vop"]=m; end      /* the vector facility: Ppc64Vector.cls (dev70) */
  if self~isVectorFloat(m) then do; i~op="OP_VECTORFLOAT"; d["vop"]=m; end      /* floating point in the vector registers: Ppc64VectorFloat.cls */
  if self~isFloat(m) then do; i~op="OP_FLOAT"; d["fop"]=m; end      /* the floating-point facility: Ppc64Float.cls */
  if self~isVsx(m) then do; i~op="OP_VSX"; d["vsx"]=m; end      /* VSX: Ppc64Vsx.cls */
  zero=(r\==.nil & d["update"]==0) | wordpos(m,zeroBase)>0 | wordpos(m,"LFS LFSX STFS STFSX STFIWX LFIWAX LFIWZX")>0
  text=""
  do o over hit~operands
    select
      when o="RA" then do; if zero & d["RA"]=="R0" then o=0; else o=d["RA"]; end
      when wordpos(o,"RT RS RB RC")>0 then o=d[o]
      when o="D(RA)" | o="DS(RA)" then do
        if zero & d["RA"]=="R0" then o=d["D"]"(0)"
        else o=d["D"]"("d["RA"]")"
      end
      when o="target" then o=self~nameOf(d["target"])
      when o="BF" & m=="MTFSFI" then o=d[o]      /* a field of FPSCR, not of CR */
      when o="BF" | o="BFA" then o="cr"d[o]
      when o="SPR" then do
        k=wordpos(d["spr"],"1 8 9")
        if k>0 then o="XER LR CTR"~word(k); else o=d["spr"]
      end
      otherwise o=d[o]
    end
    if text\=="" then text=text", "
    text=text||o
  end
  if shown~length>7 then i~text=(shown text)~lower~strip; else i~text=(shown~left(7) text)~lower~strip      /* the vector mnemonics are longer than seven letters (dev70) */
  i~operands~append(d)
  return i
::method memoryKind                        /* name -> size, store, algebraic, update, byte-reversed; or .nil */
  use arg m,indexed
  n=m
  if indexed then do
    if n~right(1)\=="X" then return .nil
    n=n~left(n~length-1)
  end
  rev=0
  if n~right(2)=="BR" then do; rev=1; n=n~left(n~length-2); end
  upd=0
  if n~length>2 & n~right(1)=="U" then do; upd=1; n=n~left(n~length-1); end
  k=wordpos(n,"LBZ LHZ LHA LWZ LWA LD STB STH STW STD LH LW LFD STFD")
  if k=0 then return .nil
  if (k=11 | k=12) & \rev then return .nil
  if rev & (k<11 | k>12) & n\=="LD" & n\=="STH" & n\=="STW" & n\=="STD" then return .nil
  size="1 2 2 4 4 8 1 2 4 8 2 4 8 8"~word(k)
  return .array~of(size,n~left(2)=="ST",(n=="LHA" | n=="LWA"),upd,rev)
/* ---------- the short way (dev63) ----------
 * The instructions that a compiled program runs most are carried out here at once when their operands are whole and known:
 * no message for each register, no method for each step of the work.  Everything else, and every case that is not the plain
 * one (a byte that is not known, marks for single bits, a page that is not there, a device, code that is written, a call or
 * a return, a dot form), takes the general way below, which is unchanged and stays the reference.
 * What the short way changes it records in the event exactly as set does, in the same order; tests/test_ppc_quick.rex steps
 * two machines side by side, one on each way, and compares the events of every instruction.
 * The plan of an instruction is made once and kept with it (rep): 0, no short way; or an array whose first item says which. */
::attribute shortWay                       /* .true (the default): the short way is taken where it can be */
::attribute shortTaken                     /* how many instructions went the short way */
::method execute
  expose shortWay shortTaken
  use arg i
  p=i~rep; if p=="" then p=self~planned(i)
  if p\==0 then if shortWay then if self~quick(p)=1 then do; shortTaken=shortTaken+1; return; end
  self~set("PC",wrap(i~address+4,8))
  self~sendWith(i~op,.array~of(i~operands[1]))
/* For a sprint (dev65): this instruction and, on the short way, as many of those that follow as max allows.  How many were
   done is returned; 1 when the instruction went the general way. */
::method executeMany
  expose shortWay shortTaken known knownVersion
  use arg i,max,back
  p=i~rep; if p=="" then p=self~planned(i)
  if p\==0 then if shortWay then do
    v=self~memory~codeVersion
    if \var("knownVersion") then do; known=.directory~new; knownVersion=v; end
    if knownVersion\==v then do; known~empty; knownVersion=v; end
    if p[1]<17 | p[1]>=30 then if known[i~address]==.nil then if self~mayFollow(i,p) then known[i~address]=p
    n=self~quick(p,max,back)
    if n>0 then do; shortTaken=shortTaken+n; return n; end
  end
  self~set("PC",wrap(i~address+4,8))
  self~sendWith(i~op,.array~of(i~operands[1]))
  return 1
::method mayFollow private                 /* not a branch to itself: the machine must see that one */
  use arg i,p
  k=p[1]; if k=7 | k=8 | k=13 then return p[3]\==i~address
  return .true
::method planned private
  use arg i
  d=i~operands[1]; m=d["name"]; nx=wrap(i~address+4,8); p=0
  rc=(d["Rc"]==1); oe=(d["OE"]==1); lk=(d["LK"]==1)
  select
    when m=="ADDI" | m=="ADDIS" then do
      v=d["SI"]; if m=="ADDIS" then v=v*65536
      if d["RA"]=="R0" then p=.array~of(1,nx,d["RT"],"K."d["RT"],"K."d["RT"]".BITS",wrap(v,8))
      else p=.array~of(2,nx,d["RT"],"K."d["RT"],"K."d["RT"]".BITS",d["RA"],"K."d["RA"],v)
    end
    when wordpos(m,"ADD SUBF")>0 & \rc & \oe then p=.array~of(3,nx,d["RT"],"K."d["RT"],"K."d["RT"]".BITS",d["RA"],"K."d["RA"],d["RB"],"K."d["RB"],wordpos(m,"ADD SUBF"))
    when wordpos(m,"OR AND XOR")>0 & \rc then p=.array~of(3,nx,d["RA"],"K."d["RA"],"K."d["RA"]".BITS",d["RS"],"K."d["RS"],d["RB"],"K."d["RB"],2+wordpos(m,"OR AND XOR"))
    when wordpos(m,"ORI ORIS XORI XORIS")>0 then do
      if m=="ORI" & d["UI"]=0 & d["RA"]==d["RS"] then p=.array~of(12,nx)
      else do; v=d["UI"]; if m~right(1)=="S" then v=v*65536; p=.array~of(4,nx,d["RA"],"K."d["RA"],"K."d["RA"]".BITS",d["RS"],"K."d["RS"],d2c(v,8),(m~left(1)=="X")); end
    end
    when i~op=="OP_MEMORY" then do
      reg=d["RT"]; if d["store"] then reg=d["RS"]
      marks=.nil
      if reg==.nil then do; reg=d["FRT"]; if d["store"] then reg=d["FRS"]; end      /* LFD and STFD: 64 bits as they are */
      else marks="K."reg".BITS"
      ok=(reg\==.nil & \d["reversed"])
      if ok & d["update"] then if d["RA"]=="R0" | (\d["store"] & d["RA"]==reg) then ok=.false
      if ok then do
        ra=d["RA"]; if \d["update"] & ra=="R0" then ra=.nil
        kra=.nil; if ra\==.nil then kra="K."ra
        rb=d["RB"]; krb=.nil; if rb\==.nil then krb="K."rb
        n=d["size"]; lim=0; if d["algebraic"] then lim=2**(8*n-1)
        p=.array~of(5+d["store"],nx,n,reg,"K."reg,marks,ra,kra,d["D"],rb,krb,d["update"],lim,copies("1",n))
        if d["update"] then p[15]="K."ra".BITS"
      end
    end
    when m=="B" & \lk then p=.array~of(7,nx,d["target"])
    when m=="B" then p=.array~of(17,nx,d["target"])      /* a call (dev64) */
    when m=="BCLR" | m=="BCCTR" then do    /* a return, a jump through CTR (dev64) */
      if d["BO"]%4//2=1 then do; if \(m=="BCLR" & lk) then p=.array~of(18+(m=="BCCTR"),nx,(d["BO"]%16=0),d["BI"]+1,2**(31-d["BI"]),d["BO"]%8//2,lk); end
      else if m=="BCLR" & \lk then p=.array~of(20,nx,(d["BO"]%16=0),d["BI"]+1,2**(31-d["BI"]),d["BO"]%8//2,d["BO"]%2//2)      /* a return that counts: BDZLR and its kin (dev65) */
    end
    when i~op=="OP_ANDIR" | i~op=="OP_ANDISR" then do
      v=d["UI"]; if i~op=="OP_ANDISR" then v=v*65536
      p=.array~of(16,nx,d["RA"],"K."d["RA"],"K."d["RA"]".BITS",d["RS"],"K."d["RS"],d2c(v,8))
    end
    when m=="BC" & \lk then do
      bo=d["BO"]
      if bo%4//2=1 then do
        if bo%16=0 then p=.array~of(8,nx,d["target"],d["BI"]+1,2**(31-d["BI"]),bo%8//2)
        else p=.array~of(7,nx,d["target"])
      end
      else p=.array~of(13,nx,d["target"],d["BI"]+1,2**(31-d["BI"]),bo%8//2,(bo%16=0),bo%2//2)      /* it counts: BDNZ and its kin */
    end
    when wordpos(m,"EXTSB EXTSH EXTSW")>0 & \rc then do
      n=word("1 2 4",wordpos(m,"EXTSB EXTSH EXTSW"))
      p=.array~of(14,nx,d["RA"],"K."d["RA"],"K."d["RA"]".BITS",d["RS"],"K."d["RS"],2**(8*n),2**(8*n-1),18446744073709551616-2**(8*n))
    end
    when m=="MULLI" then p=.array~of(15,nx,d["RT"],"K."d["RT"],"K."d["RT"]".BITS",d["RA"],"K."d["RA"],d["SI"])
    when m=="FMR" & \rc then p=.array~of(11,nx,d["FRT"],"K."d["FRT"],.nil,d["FRB"],"K."d["FRB"])
    when wordpos(m,"CMP CMPL CMPI CMPLI")>0 then do
      k=wordpos(m,"CMP CMPL CMPI CMPLI"); sign=(k=1 | k=3)
      rb=.nil; krb=.nil; imm=0
      if k<3 then do; rb=d["RB"]; krb="K."rb; end
      else if k=3 then imm=d["SI"]; else imm=d["UI"]
      p=.array~of(9,nx,d["RA"],"K."d["RA"],rb,krb,imm,sign,d["L"],2**(28-4*d["BF"]),d["BF"]*4+1)
    end
    when wordpos(m,"RLWINM RLDICL RLDICR RLDIC")>0 & \rc then do
      select case m
        when "RLWINM" then do; n=d["SH"]; mk=self~mask(d["MB"]+32,d["ME"]+32); word=1; end
        when "RLDICL" then do; n=d["sh"]; mk=self~mask(d["mb"],63); word=0; end
        when "RLDICR" then do; n=d["sh"]; mk=self~mask(0,d["me"]); word=0; end
        otherwise do; n=d["sh"]; mk=self~mask(d["mb"],63-d["sh"]); word=0; end
      end
      bits=64; if word then bits=32
      n=n//bits
      p=.array~of(10,nx,d["RA"],"K."d["RA"],"K."d["RA"]".BITS",d["RS"],"K."d["RS"],2**n,2**(bits-n),d2c(mk,8),word)
    end
    when m=="MFSPR" then do
      if d["spr"]=8 | d["spr"]=9 then do; src=word("LR CTR",d["spr"]-7); p=.array~of(11,nx,d["RT"],"K."d["RT"],"K."d["RT"]".BITS",src,"K."src); end
    end
    when m=="MTSPR" then do
      if d["spr"]=8 | d["spr"]=9 then do; dst=word("LR CTR",d["spr"]-7); p=.array~of(11,nx,dst,"K."dst,.nil,d["RS"],"K."d["RS"]); end
    end
    when i~op=="OP_VECTOR" | m=="LVX" | m=="STVX" then p=self~vectorPlan(d,nx)    /* the vector facility on the short way (dev72): the plan is made in Ppc64Vector.cls */
    when i~op=="OP_VECTORFLOAT" then p=self~vfPlan(d,nx)   /* floating point in the vector registers on the short way: Ppc64VectorFloat.cls */
    when i~op=="OP_FLOAT" then p=self~floatPlan(d,nx)      /* arithmetic on doubles: the plan and its short way are in Ppc64Float.cls */
    otherwise nop
  end
  i~rep=p
  return p
/* -> .true: done.  .false: nothing was changed, and the general way does it. */
/* The short way.  It carries out the instruction of the plan p and returns 1, or returns 0 before anything has changed.
   With max above 1 (a sprint, dev65) it goes on with the instructions that follow, as long as each has a plan that is known
   here (known), and returns how many it did: the machine is not asked between them.  It stops before an instruction that
   has no plan, at the address that ends the program (back), and it never goes on into a call or a return (they keep frames
   with the line of the instruction, which the machine knows) or into a branch to itself.  The first instruction may be any. */
::method quick private
  expose st pmem ppages rgR rgW known
  use arg p,max=1,back=.nil
  if \var("st") then do; st=self~stateDirectory; pmem=.nil; rgR=.nil; rgW=.nil; end
  ev=self~event; did=0
  do label burst forever
    if did>0 then do
      if did>=max then return did
      at=st["PC"]; if at==back then return did
      p=known[at]; if p==.nil then return did
      if ev\==.nil then ev~empty
    end
    did=did+1
    select case p[1]
      when 1 then do
        v=p[6]
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 2 then do
        if st[p[7]]\=="11111111" then return did-1
        v=st[p[6]]+p[8]; if v<0 then v=v+18446744073709551616; else if v>18446744073709551615 then v=v-18446744073709551616
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 3 then do
        if st[p[7]]\=="11111111" then return did-1; if st[p[9]]\=="11111111" then return did-1
        x=st[p[6]]; y=st[p[8]]
        select case p[10]
          when 1 then do; v=x+y; if v>18446744073709551615 then v=v-18446744073709551616; end
          when 2 then do; v=y-x; if v<0 then v=v+18446744073709551616; end
          when 3 then do; if x==y then v=x; else v=c2d(bitor(d2c(x,8),d2c(y,8))); end
          when 4 then v=c2d(bitand(d2c(x,8),d2c(y,8)))
          otherwise v=c2d(bitxor(d2c(x,8),d2c(y,8)))
        end
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 4 then do
        if st[p[7]]\=="11111111" then return did-1
        if p[9] then v=c2d(bitxor(d2c(st[p[6]],8),p[8])); else v=c2d(bitor(d2c(st[p[6]],8),p[8]))
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 5, 6 then do                      /* a load, a store: in one page that is there, of plain memory */
        mem=self~memory
        if pmem\==mem then do; pmem=mem; ppages=.nil; if mem~class==.PagedMemory then ppages=mem~pages; rgR=.nil; rgW=.nil; end
        if ppages==.nil then return did-1
        a=0; if p[7]\==.nil then do; if st[p[8]]\=="11111111" then return did-1; a=st[p[7]]; end
        if p[10]\==.nil then do; if st[p[11]]\=="11111111" then return did-1; a=a+st[p[10]]; end; else a=a+p[9]
        if a<0 then a=a+18446744073709551616; else if a>18446744073709551615 then a=a-18446744073709551616
        n=p[3]; o=a//256; if o+n>256 then return did-1
        page=ppages[a%256]; if page==.nil then return did-1
        if p[1]=5 then do
          if p[6]==.nil then if st["VSXLOW"]\==0 then return did-1      /* a floating-point load (Ppc64Vsx.cls) */
          r=rgR
          if r\==.nil then if a<r~base | a+n>r~top then r=.nil
          if r==.nil then do
            r=mem~regionAt(a); if r==.nil then return did-1
            if a+n>r~top | r~device\==.nil | r~perm~pos("r")=0 then return did-1
            rgR=r
          end
          if page~substr(o+257,n)\==p[14] then return did-1
          v=c2d(page~substr(o+1,n)); if p[13]\=0 then if v>=p[13] then v=v+18446744073709551616-2*p[13]
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
          if ev\==.nil then do; ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append(v); ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append("11111111"); end; st[p[4]]=v; st[p[5]]="11111111"
          if p[6]\==.nil then if st[p[6]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[6]); ev~append(st[p[6]]); ev~append(""); end; st[p[6]]=""; end
        end
        else do
          if st[p[5]]\=="11111111" then return did-1; if p[6]\==.nil then if st[p[6]]\=="" then return did-1
          r=rgW
          if r\==.nil then if a<r~base | a+n>r~top then r=.nil
          if r==.nil then do
            r=mem~regionAt(a); if r==.nil then return did-1
            if a+n>r~top | r~device\==.nil | r~perm~pos("w")=0 | r~perm~pos("x")>0 then return did-1
            rgW=r
          end
          list=st["M.BITS"]; if list\=="" then if list~wordpos(a":"n)>0 then return did-1
          b=d2c(st[p[4]],8)~right(n)
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
          if ev\==.nil then do; ev~append(mem); ev~append(a); ev~append(page~substr(o+1,n)||page~substr(o+257,n)); ev~append(b||p[14]); end
          page~overlay(b,o+1); page~overlay(p[14],o+257)
        end
        if p[12] then do
          if ev\==.nil then do; ev~append(self); ev~append(p[7]); ev~append(st[p[7]]); ev~append(a); ev~append(self); ev~append(p[8]); ev~append(st[p[8]]); ev~append("11111111"); end; st[p[7]]=a; st[p[8]]="11111111"
          if p[15]\==.nil then if st[p[15]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[15]); ev~append(st[p[15]]); ev~append(""); end; st[p[15]]=""; end
        end
        iterate burst
      end
      when 7 then do
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(p[3]); end; st["PC"]=p[3]
        iterate burst
      end
      when 8 then do
        if st["K.CR.BITS"]~subchar(p[4])\=="1" then return did-1
        yes=(st["CR"]%p[5]//2=p[6])
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if yes then do; if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(p[3]); end; st["PC"]=p[3]; end
        iterate burst
      end
      when 9 then do
        if st[p[4]]\=="11111111" then return did-1
        so=st["SO"]; if so\==0 then if so\==1 then return did-1
        x=st[p[3]]; y=p[7]
        if p[5]\==.nil then do; if st[p[6]]\=="11111111" then return did-1; y=st[p[5]]; end
        if p[9]=0 then do
          x=x//4294967296; if p[8] then if x>2147483647 then x=x-4294967296
          if p[5]\==.nil then do; y=y//4294967296; if p[8] then if y>2147483647 then y=y-4294967296; end
        end
        else if p[8] then do
          if x>9223372036854775807 then x=x-18446744073709551616
          if p[5]\==.nil then if y>9223372036854775807 then y=y-18446744073709551616
        end
        cr=st["CR"]; f=(x<y)*8+(x>y)*4+(x=y)*2+so; v=cr-(cr%p[10]//16)*p[10]+f*p[10]
        kb=st["K.CR.BITS"]~overlay("1111",p[11])
        if kb=="11111111111111111111111111111111" then k="1111"
        else do; k=""; do j=3 to 0 by -1; k=k||(kb~substr(j*8+1,8)~pos("0")=0); end; end
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do
          ev~append(self); ev~append("CR"); ev~append(cr); ev~append(v)
          ev~append(self); ev~append("K.CR.BITS"); ev~append(st["K.CR.BITS"]); ev~append(kb)
          ev~append(self); ev~append("K.CR"); ev~append(st["K.CR"]); ev~append(k)
        end
        st["CR"]=v; st["K.CR.BITS"]=kb; st["K.CR"]=k
        iterate burst
      end
      when 10 then do
        if st[p[7]]\=="11111111" then return did-1
        v=st[p[6]]
        if p[11] then do; v=v//4294967296; v=(v*p[8])//4294967296+v%p[9]; v=v*4294967296+v; end
        else v=(v*p[8])//18446744073709551616+v%p[9]
        v=c2d(bitand(d2c(v,8),p[10]))
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 11 then do
        if st[p[7]]\=="11111111" then return did-1
        if p[5]==.nil then if st["VSXLOW"]\==0 then return did-1      /* FMR (Ppc64Vsx.cls) */
        v=st[p[6]]
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 12 then do
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        iterate burst
      end
      when 13 then do                        /* the count goes down, and the branch asks it; a bit of CR too where the form says so */
        if st["K.CTR"]\=="11111111" then return did-1
        if p[7] then if st["K.CR.BITS"]~subchar(p[4])\=="1" then return did-1
        c=st["CTR"]-1; if c<0 then c=18446744073709551615
        yes=((c\=0)\==(p[8]=1)); if p[7] then yes=yes & (st["CR"]%p[5]//2=p[6])
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append("CTR"); ev~append(st["CTR"]); ev~append(c); ev~append(self); ev~append("K.CTR"); ev~append("11111111"); ev~append("11111111"); end; st["CTR"]=c
        if yes then do; if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(p[3]); end; st["PC"]=p[3]; end
        iterate burst
      end
      when 14 then do
        if st[p[7]]\=="11111111" then return did-1
        v=st[p[6]]//p[8]; if v>=p[9] then v=v+p[10]
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 15 then do
        if st[p[7]]\=="11111111" then return did-1
        v=st[p[6]]; if v>9223372036854775807 then v=v-18446744073709551616
        v=(v*p[8])//18446744073709551616; if v<0 then v=v+18446744073709551616
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        iterate burst
      end
      when 16 then do                        /* ANDI. and ANDIS.: the result, and CR0 from it */
        if st[p[7]]\=="11111111" then return did-1
        so=st["SO"]; if so\==0 then if so\==1 then return did-1
        v=c2d(bitand(d2c(st[p[6]],8),p[8])); f=(v>0)*4+(v=0)*2+so      /* never negative: the upper half of the mask is zeros */
        cr=st["CR"]; v2=cr-(cr%268435456//16)*268435456+f*268435456
        kb=st["K.CR.BITS"]~overlay("1111",1)
        if kb=="11111111111111111111111111111111" then k="1111"
        else do; k=""; do j=3 to 0 by -1; k=k||(kb~substr(j*8+1,8)~pos("0")=0); end; end
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("11111111"); end; st[p[3]]=v; st[p[4]]="11111111"
        if p[5]\==.nil then if st[p[5]]\=="" then do; if ev\==.nil then do; ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(""); end; st[p[5]]=""; end
        if ev\==.nil then do
          ev~append(self); ev~append("CR"); ev~append(cr); ev~append(v2)
          ev~append(self); ev~append("K.CR.BITS"); ev~append(st["K.CR.BITS"]); ev~append(kb)
          ev~append(self); ev~append("K.CR"); ev~append(st["K.CR"]); ev~append(k)
        end
        st["CR"]=v2; st["K.CR.BITS"]=kb; st["K.CR"]=k
        iterate burst
      end
      when 17 then do                        /* BL: the link register, the frame of the call as the general way keeps it, the jump */
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append("LR"); ev~append(st["LR"]); ev~append(p[2]); ev~append(self); ev~append("K.LR"); ev~append(st["K.LR"]); ev~append("11111111"); end; st["LR"]=p[2]; st["K.LR"]="11111111"
        if p[3]\==p[2] then self~enter(p[2])
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(p[3]); end; st["PC"]=p[3]
        iterate burst
      end
      when 18 then do                        /* BLR, with a condition or without */
        if st["K.LR"]\=="11111111" then return did-1
        yes=.true; if p[3] then do; if st["K.CR.BITS"]~subchar(p[4])\=="1" then return did-1; yes=(st["CR"]%p[5]//2=p[6]); end
        t=st["LR"]; t=t-t//4
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if yes then do
          self~leave(t,"BLR")
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(t); end; st["PC"]=t
        end
        iterate burst
      end
      when 19 then do                        /* BCTR and BCTRL */
        yes=.true; if p[3] then do; if st["K.CR.BITS"]~subchar(p[4])\=="1" then return did-1; yes=(st["CR"]%p[5]//2=p[6]); end
        if yes then if st["K.CTR"]\=="11111111" then return did-1
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if p[7] then do
          if ev\==.nil then do; ev~append(self); ev~append("LR"); ev~append(st["LR"]); ev~append(p[2]); ev~append(self); ev~append("K.LR"); ev~append(st["K.LR"]); ev~append("11111111"); end; st["LR"]=p[2]; st["K.LR"]="11111111"
        end
        if yes then do
          t=st["CTR"]; t=t-t//4
          if p[7] then self~enter(p[2]); else self~jumpedBack(t)
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(t); end; st["PC"]=t
        end
        iterate burst
      end
      when 20 then do                        /* BDZLR, BDNZLR: the count goes down, and the return asks it */
        if st["K.LR"]\=="11111111" then return did-1
        if st["K.CTR"]\=="11111111" then return did-1
        if p[3] then if st["K.CR.BITS"]~subchar(p[4])\=="1" then return did-1
        c=st["CTR"]-1; if c<0 then c=18446744073709551615
        yes=((c\=0)\==(p[7]=1)); if p[3] then yes=yes & (st["CR"]%p[5]//2=p[6])
        t=st["LR"]; t=t-t//4
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append("CTR"); ev~append(st["CTR"]); ev~append(c); ev~append(self); ev~append("K.CTR"); ev~append("11111111"); ev~append("11111111"); end; st["CTR"]=c
        if yes then do
          self~leave(t,"BLR")
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(p[2]); ev~append(t); end; st["PC"]=t
        end
        iterate burst
      end
      when 30 then do; if self~floatQuick(p,st,ev) then iterate burst; return did-1; end      /* floating-point arithmetic: Ppc64Float.cls */
      when 31 then do                        /* a vector instruction on registers whose bytes are all known: nothing in it can be refused */
        do key over p[4]; if st[key]\=="1111111111111111" then return did-1; end
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if p[5]\=0 then do                    /* the usual ones are worked out on the whole register at once: vectorFast of Ppc64Vector.cls */
          v=self~vectorFast(p,st)
          if ev\==.nil then do; ev~append(self); ev~append(p[6]); ev~append(st[p[6]]); ev~append(v); ev~append(self); ev~append(p[7]); ev~append(st[p[7]]); ev~append("1111111111111111"); end; st[p[6]]=v; st[p[7]]="1111111111111111"
          if p[5]>13 then self~vectorSaturated      /* SAT of VSCR behind the register, as the general way writes it (dev75) */
          iterate burst
        end
        self~op_vector(p[3])
        iterate burst
      end
      when 35 then do                        /* floating point in the vector registers: vfFast of Ppc64VectorFloat.cls */
        do key over p[4]; if st[key]\=="1111111111111111" then return did-1; end
        if st["K.VSCR"]~subchar(3)\=="1" then return did-1      /* NJ is not known: the general way refuses, by name */
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        z=self~vfFast(p,st,st["VSCR"]%65536//2=1)
        if z==.nil then do; self~op_vectorFloat(p[3]); iterate burst; end
        v=c2d(z[1])
        if ev\==.nil then do; ev~append(self); ev~append(p[6]); ev~append(st[p[6]]); ev~append(v); ev~append(self); ev~append(p[7]); ev~append(st[p[7]]); ev~append("1111111111111111"); end; st[p[6]]=v; st[p[7]]="1111111111111111"
        if p[5]=13 | p[5]=14 then self~vsat(z[2],.true)
        if p[3]["Rc"]==1 then do; if p[5]=10 then self~crSet(24,4,z[3]*2); else self~crSet(24,4,z[3]*8+z[4]*2); end
        iterate burst
      end
      when 32, 33 then do                    /* LVX, STVX: 16 bytes at an address made a multiple of 16, in one page of plain memory */
        mem=self~memory
        if pmem\==mem then do; pmem=mem; ppages=.nil; if mem~class==.PagedMemory then ppages=mem~pages; rgR=.nil; rgW=.nil; end
        if ppages==.nil then return did-1
        a=0; if p[5]\==.nil then do; if st[p[6]]\=="11111111" then return did-1; a=st[p[5]]; end
        if st[p[8]]\=="11111111" then return did-1; a=a+st[p[7]]
        if a>18446744073709551615 then a=a-18446744073709551616
        a=a-a//16; o=a//256
        page=ppages[a%256]; if page==.nil then return did-1
        if p[1]=32 then do
          r=rgR
          if r\==.nil then if a<r~base | a+16>r~top then r=.nil
          if r==.nil then do
            r=mem~regionAt(a); if r==.nil then return did-1
            if a+16>r~top | r~device\==.nil | r~perm~pos("r")=0 then return did-1
            rgR=r
          end
          v=c2d(page~substr(o+1,16)); k=page~substr(o+257,16)~reverse
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
          if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append(k); end; st[p[3]]=v; st[p[4]]=k
        end
        else do
          if st["M.BITS"]\=="" then return did-1
          r=rgW
          if r\==.nil then if a<r~base | a+16>r~top then r=.nil
          if r==.nil then do
            r=mem~regionAt(a); if r==.nil then return did-1
            if a+16>r~top | r~device\==.nil | r~perm~pos("w")=0 | r~perm~pos("x")>0 then return did-1
            rgW=r
          end
          b=d2c(st[p[3]],16); k=st[p[4]]~reverse
          if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
          if ev\==.nil then do; ev~append(mem); ev~append(a); ev~append(page~substr(o+1,16)||page~substr(o+257,16)); ev~append(b||k); end
          page~overlay(b,o+1); page~overlay(k,o+257)
        end
        iterate burst
      end
      when 34 then do                        /* LVSL, LVSR: the bytes that VPERM takes for a load that is not aligned */
        a=0; if p[5]\==.nil then do; if st[p[6]]\=="11111111" then return did-1; a=st[p[5]]; end
        if st[p[8]]\=="11111111" then return did-1; a=(a+st[p[7]])//16; if p[9] then a=16-a
        v=c2d(xrange("00"x,"1F"x)~substr(a+1,16))
        if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
        if ev\==.nil then do; ev~append(self); ev~append(p[3]); ev~append(st[p[3]]); ev~append(v); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append("1111111111111111"); end; st[p[3]]=v; st[p[4]]="1111111111111111"
        iterate burst
      end
      otherwise return did-1
    end
  end
::method jump private
  use arg a
  self~set("PC",a)
/* A call and a return (dev63): what AsmCpu and AsmPlainCpu do, with the 18 preserved registers read from the state at once.
   The frame, the refusals and the notes are the same. */
::method savedRegisters private
  out=.array~new
  if \self~checkAbi then return out
  st=self~stateDirectory
  do i=14 to 31; n="R"i; out~append(.array~of(n,st[n],st["K."n])); end
  return out
::method leave
  use arg found,what
  if \self~checkAbi then return
  st=self~stateDirectory
  f=st["FRAMES"]; sp=st["R1"]
  if f==.nil then call fault "RETURN_WITHOUT_CALL",what "has nothing to return to","Leave the program through the environment instead ("self~environment~exitAdvice")."
  if found\==f~returnAddress then do
    if self~leapt(f,found,sp) then return
    call fault "BAD_RETURN",what "would jump to" self~machine~where(found)", but the caller's return address is" self~machine~where(f~returnAddress),"A call overwrites the link register. A function that calls another must save it on the stack first and restore it."
  end
  if sp\==f~sp then call fault "BAD_RETURN",what "returns with a stack pointer that is" signed(wrap(sp-f~sp,8),8) "bytes away from where it was at entry"
  do s over f~saved
    if st[s[1]]\==s[2] | st["K."s[1]]\==s[3] then self~machine~note("ABI_REGISTER",s[1] "is not what it was when this code was called (line" f~line"). The calling convention says it must be preserved.")
  end
  g=f~parent; if g\==.nil then g=g~cameBack(found)
  self~set("FRAMES",g)
/* A return that leaves several calls at once (dev64): longjmp of a C library goes back to where setjmp returned, with the stack
   pointer that the function had there.  It is taken for that when three things hold: the address is the one behind a call
   instruction; the stack pointer is the one that a call still open was made with (so the function that is returned into is still
   running); and it is not the place where the last call of this very code came back to - that is a link register which a call
   overwrote, the mistake that BAD_RETURN is for.  The calls that were left are dropped, with a note. */
::method leapt private
  use arg f,found,sp
  if f~lastBack==found then return .false
  w=self~memory~read(found-4,4); if self~memory~known~pos("0")>0 then return .false
  w=c2d(w); major=w%67108864
  if w//2=0 then return .false                                              /* LK: a call */
  if major\=18 & major\=16 then if \(major=19 & (w%2//1024=528 | w%2//1024=16)) then return .false
  g=f; n=0
  do while g\==.nil
    n=n+1; if g~sp==sp then leave
    g=g~parent
  end
  if g==.nil then return .false
  self~machine~note("LEFT_CALLS","A return to" self~machine~where(found) "left" n "open call"copies("s",n>1) "at once, as longjmp of a C library does.")
  g=g~parent; if g\==.nil then g=g~cameBack(found)
  self~set("FRAMES",g)
  return .true
/* ---------- branches ---------- */
::method op_b
  use arg d
  back=self~pc
  if d["LK"]=1 then do
    self~put("LR",back)
    if d["target"]\==back then self~enter(back)
  end
  self~jump(d["target"])
::method taken private                     /* the BO field: count, then condition */
  use arg d
  bo=d["BO"]; ok=.true
  if bo%4//2=0 then do
    c=wrap(self~need("CTR"," as the loop count")-1,8)
    self~put("CTR",c)
    ok=((c\=0)\==(bo%2//2=1))
  end
  if bo%16=0 then ok=ok & (self~crBit(d["BI"])==bo%8//2)
  return ok
::method op_bc
  use arg d
  back=self~pc; yes=self~taken(d)
  if d["LK"]=1 then self~put("LR",back)
  if \yes then return
  if d["LK"]=1 then if d["target"]\==back then self~enter(back)       /* BCL 20,31,$+4 only reads the address */
  self~jump(d["target"])
::method op_bclr
  use arg d
  back=self~pc
  if self~at("K.LR")~pos("0")>0 then self~uninitialised("LR as the return address")
  t=self~at("LR"); t=t-t//4
  yes=self~taken(d)
  if d["LK"]=1 then self~put("LR",back)
  if \yes then return
  if d["LK"]=1 then self~enter(back)
  else self~leave(t,"BLR")
  self~jump(t)
::method op_bcctr
  use arg d
  back=self~pc
  if d["BO"]%4//2=0 then call fault "INVALID_FORM","BCCTR may not count: the book calls this form invalid"
  yes=self~taken(d)
  if d["LK"]=1 then self~put("LR",back)
  if \yes then return
  t=self~need("CTR"," as an address"); t=t-t//4
  if d["LK"]=1 then self~enter(back)
  else self~jumpedBack(t)
  self~jump(t)
/* One processor runs the program, and it does each instruction in full before the next: storage is always in order.
   So the instructions that put it in order have nothing to do. */
::method op_sync
::method op_lwsync
::method op_isync
::method op_sc
  self~environment~trap
  self~crSet(3,1,self~environment~failed)     /* Linux reports an error in SO of CR0, with the error number in R3; only a call through a door for files can fail */
/* ---------- traps ---------- */
::method trapIf private
  use arg d,a,b,n
  to=d["TO"]; sa=signed(a,n); sb=signed(b,n)
  if (to%16//2 & sa<sb) | (to%8//2 & sa>sb) | (to%4//2 & a=b) | (to%2//2 & a<b) | (to//2 & a>b) then call fault "TRAP",d["name"] "found its condition true",
    "Compilers put a trap where control must never arrive, for example after a division by zero check."
::method op_tw
  use arg d
  if d["TO"]=31 & d["RA"]==d["RB"] then call fault "TRAP","TRAP was reached"
  self~trapIf(d,self~need(d["RA"])//4294967296,self~need(d["RB"])//4294967296,4)
::method op_td
  use arg d
  if d["TO"]=31 & d["RA"]==d["RB"] then call fault "TRAP","TRAP was reached"
  self~trapIf(d,self~need(d["RA"]),self~need(d["RB"]),8)
::method op_twi
  use arg d
  self~trapIf(d,self~need(d["RA"])//4294967296,wrap(d["SI"],4),4)
::method op_tdi
  use arg d
  self~trapIf(d,self~need(d["RA"]),wrap(d["SI"],8),8)
/* ---------- condition register ---------- */
::method crLogic private
  use arg d,table                           /* table: results for (a,b) = 00 01 10 11 */
  if d["BA"]==d["BB"] then do                 /* CRXOR x,y,y clears and CREQV x,y,y sets, whatever y is */
    if table~subchar(1)==table~subchar(4) then do; self~crSet(d["BT"],1,table~subchar(1)); return; end
  end
  a=self~crBit(d["BA"]); b=self~crBit(d["BB"])
  self~crSet(d["BT"],1,table~subchar(a*2+b+1))
::method op_crand
  use arg d
  self~crLogic(d,"0001")
::method op_cror
  use arg d
  self~crLogic(d,"0111")
::method op_crxor
  use arg d
  self~crLogic(d,"0110")
::method op_crnand
  use arg d
  self~crLogic(d,"1110")
::method op_crnor
  use arg d
  self~crLogic(d,"1000")
::method op_creqv
  use arg d
  self~crLogic(d,"1001")
::method op_crandc
  use arg d
  self~crLogic(d,"0010")
::method op_crorc
  use arg d
  self~crLogic(d,"1011")
::method op_mcrf
  use arg d
  s=d["BFA"]*4
  self~crSet(d["BF"]*4,4,self~at("CR")%2**(28-s)//16,self~at("K.CR.BITS")~substr(s+1,4))
::method op_mfcr
  use arg d
  self~putBits(d["RT"],self~at("CR"),copies("1",32)self~at("K.CR.BITS"))
::method oneField private                  /* the field an FXM with one bit names, or .nil */
  use arg fxm
  b=x2b(d2x(fxm,2))
  if b~countstr("1")\=1 then return .nil
  return b~pos("1")-1
::method op_mfocrf
  use arg d
  f=self~oneField(d["FXM"])
  if f==.nil then do
    self~machine~note("UNDEFINED_RESULT","MFOCRF with a mask of" d["FXM"] "names no single field: the book leaves the register undefined")
    self~put(d["RT"],0,"00000000")
    return
  end
  /* the book defines only the four bits of the field; the rest of the register is undefined */
  self~putBits(d["RT"],(self~at("CR")%2**(28-f*4)//16)*2**(28-f*4),copies("0",32+f*4)self~at("K.CR.BITS")~substr(f*4+1,4)copies("0",28-f*4))
::method op_mtcrf
  use arg d
  v=self~at(d["RS"]); kb=self~bitsKnown(d["RS"])~right(32); mask=x2b(d2x(d["FXM"],2))
  do f=0 to 7
    if mask~subchar(f+1)=="0" then iterate
    self~crSet(f*4,4,v%2**(28-f*4)//16,kb~substr(f*4+1,4))
  end
::method op_mtocrf
  use arg d
  self~op_mtcrf(d)
::method xerByte private                   /* is a flag known */
  use arg names
  do n over names~makearray(" "); if self~at(n)=="?" then return 0; end
  return 1
::method op_mfspr
  use arg d
  select
    when d["spr"]=8 then do; v=self~copy("LR"); self~put(d["RT"],v,self~kx); end
    when d["spr"]=9 then do; v=self~copy("CTR"); self~put(d["RT"],v,self~kx); end
    when d["spr"]=1 then do
      v=0
      do n over "SO OV CA OV32 CA32"~makearray(" ")
        if self~at(n)==1 then v=v+x2d("80000000 40000000 20000000 00080000 00040000"~word(wordpos(n,"SO OV CA OV32 CA32")))
      end
      self~put(d["RT"],v,"11"self~xerByte("OV32 CA32")||self~xerByte("SO OV CA")"1111")
    end
    otherwise call fault "NOT_MODELLED","the special purpose register" d["spr"] "is not modelled","Modelled: 1 XER, 8 LR, 9 CTR."
  end
::method op_mtspr
  use arg d
  v=self~copy(d["RS"]); k=self~kx
  select
    when d["spr"]=8 then self~put("LR",v,k)
    when d["spr"]=9 then self~put("CTR",v,k)
    when d["spr"]=1 then do
      do n over "SO OV CA OV32 CA32"~makearray(" ")
        i=wordpos(n,"SO OV CA OV32 CA32"); bit=x2d("80000000 40000000 20000000 00080000 00040000"~word(i))
        if k~subchar(4-(i>3))=="1" then self~set(n,v%bit//2)
        else self~set(n,"?")
      end
    end
    otherwise call fault "NOT_MODELLED","the special purpose register" d["spr"] "is not modelled","Modelled: 1 XER, 8 LR, 9 CTR."
  end
/* ---------- memory ---------- */
::method op_memory
  use arg d
  n=d["size"]; reg=d["RT"]; if reg==.nil then reg=d["FRT"]      /* LFD and STFD: the 64 bits as they are, known or not */
  if d["store"] then do; reg=d["RS"]; if reg==.nil then reg=d["FRS"]; end
  if d["update"] then do
    if d["RA"]=="R0" | (\d["store"] & d["RA"]==reg) then call fault "INVALID_FORM",d["name"] "with" d["RA"] "as the base: the book calls this form invalid"
    a=self~need(d["RA"]," as an address")
  end
  else a=self~base(d)
  if d["RB"]\==.nil then a=wrap(a+self~need(d["RB"]," as an index"),8)
  else a=wrap(a+d["D"],8)
  if d["store"] then self~toMemory(a,n,reg,d["reversed"])
  else self~fromMemory(a,n,reg,d["algebraic"],d["reversed"])
  if d["update"] then self~put(d["RA"],a)
::method fromMemory private
  use arg a,n,reg,algebraic,reversed
  b=self~memory~read(a,n); k=self~memory~known
  if reversed then do; b=b~reverse; k=k~reverse; end
  v=c2d(b); k=k~reverse
  if algebraic then do; v=wrap(signed(v,n),8); k=k||copies(k~right(1),8-n); end
  else k=k||copies("1",8-n)
  /* A register that is known bit by bit was stored here, and the bytes are still those: its bits come back as they were.
     Compilers save one field of CR with MFOCRF and STW and restore it with LWZ and MTOCRF; memory knows bytes only. */
  if \reversed & \algebraic & k~pos("0")>0 then do
    kb=self~bitsAt(a,n,b)
    if kb\=="" then do; self~putBits(reg,v,copies("1",64-n*8)kb); return; end
  end
  self~put(reg,v,k)
::method bitsAt private                    /* the marks kept for these bytes at this address, or "" */
  use arg a,n,b
  list=self~at("M.BITS"); p=list~wordpos(a":"n)
  if p=0 then return ""
  if list~word(p+2)\==c2x(b) then return ""
  return list~word(p+1)
::method toMemory private
  use arg a,n,reg,reversed
  v=self~copy(reg); k=self~kx~left(n)~reverse
  b=d2c(v//pow256(n),n)
  if reversed then do; b=b~reverse; k=k~reverse; end
  self~memory~write(a,b,k)
  /* what was known of single bits is remembered for this place: the 24 latest, which is more than the save areas of the calls that are open */
  list=self~at("M.BITS"); p=list~wordpos(a":"n)
  if p>0 then list=list~delWord(p,3)
  kb=""; if reg~left(1)=="R" then kb=self~at("K."reg".BITS")
  if kb\=="" & \reversed then do; list=a":"n kb~right(n*8) c2x(b) list; if list~words>72 then list=list~subWord(1,72); end
  if list\==self~at("M.BITS") then self~set("M.BITS",list)
::method op_lmw
  use arg d
  a=wrap(self~base(d)+d["D"],8)
  do r=d["RT"]~substr(2) to 31
    if "R"r==d["RA"] then call fault "INVALID_FORM","LMW loads its own base register" d["RA"]": the book calls this form invalid"
    self~fromMemory(a,4,"R"r,0,0); a=a+4
  end
::method op_stmw
  use arg d
  a=wrap(self~base(d)+d["D"],8)
  do r=d["RS"]~substr(2) to 31
    self~toMemory(a,4,"R"r,0); a=a+4
  end
::method reserve private
  use arg d,n
  a=wrap(self~base(d)+self~need(d["RB"]," as an index"),8); self~aligned(a,n,"reserves")
  self~fromMemory(a,n,d["RT"],0,0); self~set("RESERVED",a":"n)
::method conditional private
  use arg d,n
  a=wrap(self~base(d)+self~need(d["RB"]," as an index"),8); self~aligned(a,n,"writes")
  /* by Claude (Sonnet 5.6): the book leaves it undefined whether a conditional store of another length than the reservation, or (byte and
     halfword forms) to another address, stores, so neither is guessed.  STWCX. and STDCX. to another address: not stored, as before. */
  held=self~at("RESERVED")
  if held\=="" then do
    parse var held at ":" length
    if length\=n then call fault "UNDEFINED_RESULT","stores conditionally" n "bytes under a reservation of" length", and the book does not say what happens then"
    if n<4 & at\=a then call fault "UNDEFINED_RESULT","stores conditionally to another address than the reserved one, and the book does not say what happens then"
  end
  ok=(held==a":"n)
  if ok then self~toMemory(a,n,d["RS"],0)
  self~set("RESERVED",""); self~crSet(0,4,ok*2+self~flag("SO"))
::method op_lwarx
  use arg d
  self~reserve(d,4)
::method op_ldarx
  use arg d
  self~reserve(d,8)
::method op_lbarx
  use arg d
  self~reserve(d,1)
::method op_lharx
  use arg d
  self~reserve(d,2)
::method op_stbcxr
  use arg d
  self~conditional(d,1)
::method op_sthcxr
  use arg d
  self~conditional(d,2)
::method op_stwcxr
  use arg d
  self~conditional(d,4)
::method op_stdcxr
  use arg d
  self~conditional(d,8)
/* ---------- values that are known in part ----------
 * A register can hold bytes that no instruction has defined: the upper half after MULHW or DIVW,
 * a register loaded from memory that was written in part.  Compilers go on with such a register and
 * use only its low word.  So an instruction here asks only for the bytes it reads, and its result is
 * known only as far as its operands were.  A program is stopped where an unknown byte decides something:
 * an address, a branch, a comparison, a value handed to the system. */
::method low4 private                      /* a register of which the low word is read */
  use arg r,why=""
  if self~at("K."r)~left(4)~pos("0")>0 then self~uninitialised("the low word of" r||why)
  return self~at(r)
::method kOf private
  use arg r
  return self~at("K."r)
::method kBoth private                     /* known where both are known */
  use arg a,b
  return bitand(a,b)
::method kCarry private                    /* known up to the first unknown byte: a carry goes upward */
  use arg k
  p=k~pos("0")
  if p=0 then return k
  return copies("1",p-1)copies("0",9-p)
::method kBits private                     /* 8 characters, low byte first -> 64, highest bit first */
  use arg k
  b=""
  do i=8 to 1 by -1; b=b||copies(k~subchar(i),8); end
  return b
::method kBytes private                    /* 64 bit marks -> 8 characters: a byte is known when all its bits are */
  use arg b
  k=""
  do i=8 to 1 by -1; k=k||(b~substr(i*8-7,8)~pos("0")=0); end
  return k
::method bitsOf private
  use arg v
  return x2b(d2x(v,16))
::method flagsOf private                   /* CR0 after a result that may be known in part */
  use arg v,k
  if k~pos("0")=0 then self~record(v)
  else self~recordUndefined
::method out private                       /* a result, and CR0 if the mnemonic has a dot; k marks 8 bytes or 64 bits */
  use arg d,r,v,k="11111111"
  if k~length=64 then do; self~putBits(d[r],v,k); k=self~kBytes(k); end
  else self~put(d[r],v,k)
  if d["Rc"]==1 then self~flagsOf(v,k)
/* ---------- add and subtract ---------- */
::method sum private                       /* x + y + carry in, with the flags the form asks for */
  use arg d,x,kx,y,ky,cin,carry
  s=x+y+cin; r=s//pow256(8); k=self~kCarry(self~kBoth(kx,ky))
  whole=(k~pos("0")=0); half=(k~left(4)~pos("0")=0)
  if carry then do
    if whole then self~set("CA",s>=pow256(8)); else self~set("CA","?")
    if half then self~set("CA32",x//4294967296+y//4294967296+cin>=4294967296); else self~set("CA32","?")
  end
  if d["OE"]==1 then do
    if \whole then do; self~set("OV","?"); self~set("SO","?"); end
    else do
      t=signed(x,8)+signed(y,8)+cin; ov=(t<-9223372036854775808 | t>9223372036854775807)
      self~set("OV",ov); if ov then self~set("SO",1)
    end
    if \half then self~set("OV32","?")
    else do
      u=signed(x//4294967296,4)+signed(y//4294967296,4)+cin
      self~set("OV32",u<-2147483648 | u>2147483647)
    end
  end
  self~out(d,"RT",r,k)
::method overflow private
  use arg ov,ov32
  self~set("OV",ov); self~set("OV32",ov32)
  if ov then self~set("SO",1)
::method not64 private
  use arg v
  return 18446744073709551615-v
::method carryIn private                   /* CA, or "?" when no instruction has produced one: then the result is unknown */
  v=self~at("CA")
  if v=="?" then call fault "UNDEFINED_FLAG","depends on the carry CA, which has no defined value here","An instruction with C in its name sets it: ADDC, SUBFC, ADDIC, SRAW, SRAD."
  return v
::method op_add
  use arg d
  self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),self~at(d["RB"]),self~kOf(d["RB"]),0,0)
::method op_addc
  use arg d
  self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),self~at(d["RB"]),self~kOf(d["RB"]),0,1)
::method op_adde
  use arg d
  self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),self~at(d["RB"]),self~kOf(d["RB"]),self~carryIn,1)
::method op_addme
  use arg d
  self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),18446744073709551615,"11111111",self~carryIn,1)
::method op_addze
  use arg d
  self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),0,"11111111",self~carryIn,1)
::method op_subf
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),self~at(d["RB"]),self~kOf(d["RB"]),1,0)
::method op_subfc
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),self~at(d["RB"]),self~kOf(d["RB"]),1,1)
::method op_subfe
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),self~at(d["RB"]),self~kOf(d["RB"]),self~carryIn,1)
::method op_subfme
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),18446744073709551615,"11111111",self~carryIn,1)
::method op_subfze
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),0,"11111111",self~carryIn,1)
::method op_neg
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),0,"11111111",1,0)
::method op_addi
  use arg d
  if d["RA"]=="R0" then self~put(d["RT"],wrap(d["SI"],8))
  else if d["SI"]=0 then do                   /* only moves */
    v=self~copy(d["RA"]); self~put(d["RT"],v,self~kx)
  end
  else self~put(d["RT"],wrap(self~at(d["RA"])+d["SI"],8),self~kCarry(self~kOf(d["RA"])))
::method op_addis
  use arg d
  if d["RA"]=="R0" then self~put(d["RT"],wrap(d["SI"]*65536,8))
  else self~put(d["RT"],wrap(self~at(d["RA"])+d["SI"]*65536,8),self~kCarry(self~kOf(d["RA"])))
::method op_addic
  use arg d
  self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),wrap(d["SI"],8),"11111111",0,1)
::method op_addicr
  use arg d
  d["Rc"]=1; self~sum(d,self~at(d["RA"]),self~kOf(d["RA"]),wrap(d["SI"],8),"11111111",0,1)
::method op_subfic
  use arg d
  self~sum(d,self~not64(self~at(d["RA"])),self~kOf(d["RA"]),wrap(d["SI"],8),"11111111",1,1)
/* ---------- multiply and divide ---------- */
::method low private                       /* the low word, signed or not */
  use arg v,sign
  v=v//4294967296
  if sign then return signed(v,4)
  return v
::method floorOf private                   /* floor(a / 2**n) for any integer */
  use arg a,n
  p=2**n
  if a>=0 then return a%p
  return -((-a+p-1)%p)
::method op_mulli
  use arg d
  self~put(d["RT"],wrap(signed(self~at(d["RA"]),8)*d["SI"],8),self~kCarry(self~kOf(d["RA"])))
::method op_mullw
  use arg d
  p=self~low(self~low4(d["RA"]),1)*self~low(self~low4(d["RB"]),1)
  if d["OE"]==1 then do; o=(p<-2147483648 | p>2147483647); self~overflow(o,o); end
  self~out(d,"RT",wrap(p,8))
::method op_mulld
  use arg d
  k=self~kCarry(self~kBoth(self~kOf(d["RA"]),self~kOf(d["RB"])))
  if d["OE"]==1 then do                        /* whether it overflows depends on every byte */
    self~need(d["RA"]); self~need(d["RB"])
  end
  p=signed(self~at(d["RA"]),8)*signed(self~at(d["RB"]),8)
  if d["OE"]==1 then do; o=(p<-9223372036854775808 | p>9223372036854775807); self~overflow(o,o); end
  self~out(d,"RT",wrap(p,8),k)
::method op_mulhd
  use arg d
  p=signed(self~need(d["RA"]),8)*signed(self~need(d["RB"]),8)
  self~out(d,"RT",wrap(self~floorOf(p,64),8))
::method op_mulhdu
  use arg d
  self~out(d,"RT",(self~need(d["RA"])*self~need(d["RB"]))%pow256(8))
::method op_maddld
  use arg d
  k=self~kCarry(self~kBoth(self~kBoth(self~kOf(d["RA"]),self~kOf(d["RB"])),self~kOf(d["RC"])))
  self~put(d["RT"],wrap(signed(self~at(d["RA"]),8)*signed(self~at(d["RB"]),8)+signed(self~at(d["RC"]),8),8),k)
::method op_maddhd
  use arg d
  p=signed(self~need(d["RA"]),8)*signed(self~need(d["RB"]),8)+signed(self~need(d["RC"]),8)
  self~put(d["RT"],wrap(self~floorOf(p,64),8))
::method op_maddhdu
  use arg d
  self~put(d["RT"],(self~need(d["RA"])*self~need(d["RB"])+self~need(d["RC"]))%pow256(8))
::method half private                      /* a word result: the upper half of the register is undefined */
  use arg d,v
  self~put(d["RT"],wrap(v,4),"11110000")
  if d["Rc"]==1 then self~recordUndefined
::method undefined private                 /* the book leaves the whole register undefined */
  use arg d,why
  self~machine~note("UNDEFINED_RESULT",d["name"] why": the book leaves" d["RT"] "undefined, and this chip does not stop")
  self~put(d["RT"],0,"00000000")
  if d["Rc"]==1 then self~recordUndefined
::method op_mulhw
  use arg d
  self~half(d,self~floorOf(self~low(self~low4(d["RA"]),1)*self~low(self~low4(d["RB"]),1),32))
::method op_mulhwu
  use arg d
  self~half(d,(self~low(self~low4(d["RA"]),0)*self~low(self~low4(d["RB"]),0))%4294967296)
::method divideWord private
  use arg d,sign,rest
  a=self~low(self~low4(d["RA"]),sign); b=self~low(self~low4(d["RB"]),sign)
  bad=(b=0) | (sign & a=-2147483648 & b=-1)
  if d["OE"]==1 then self~overflow(bad,bad)
  if b=0 then self~undefined(d,"divides by zero")
  else if bad then self~undefined(d,"divides the most negative number by -1")
  else if rest then self~half(d,a//b)
  else self~half(d,a%b)
::method divideDouble private
  use arg d,sign,rest
  a=self~need(d["RA"]); b=self~need(d["RB"])
  if sign then do; a=signed(a,8); b=signed(b,8); end
  bad=(b=0) | (sign & a=-9223372036854775808 & b=-1)
  if d["OE"]==1 then self~overflow(bad,bad)
  if b=0 then self~undefined(d,"divides by zero")
  else if bad then self~undefined(d,"divides the most negative number by -1")
  else if rest then self~out(d,"RT",wrap(a//b,8))
  else self~out(d,"RT",wrap(a%b,8))
::method op_divw
  use arg d
  self~divideWord(d,1,0)
::method op_divwu
  use arg d
  self~divideWord(d,0,0)
::method op_divd
  use arg d
  self~divideDouble(d,1,0)
::method op_divdu
  use arg d
  self~divideDouble(d,0,0)
::method op_modsw
  use arg d
  self~divideWord(d,1,1)
::method op_moduw
  use arg d
  self~divideWord(d,0,1)
::method op_modsd
  use arg d
  self~divideDouble(d,1,1)
::method op_modud
  use arg d
  self~divideDouble(d,0,1)
/* ---------- compare ---------- */
::method compare private
  use arg d,a,b
  self~crSet(d["BF"]*4,4,(a<b)*8+(a>b)*4+(a=b)*2+self~flag("SO"))
::method op_cmp
  use arg d
  if d["L"]=0 then self~compare(d,self~low(self~low4(d["RA"]),1),self~low(self~low4(d["RB"]),1))
  else self~compare(d,signed(self~need(d["RA"]),8),signed(self~need(d["RB"]),8))
::method op_cmpl
  use arg d
  if d["L"]=0 then self~compare(d,self~low(self~low4(d["RA"]),0),self~low(self~low4(d["RB"]),0))
  else self~compare(d,self~need(d["RA"]),self~need(d["RB"]))
::method op_cmpi
  use arg d
  if d["L"]=0 then self~compare(d,self~low(self~low4(d["RA"]),1),d["SI"])
  else self~compare(d,signed(self~need(d["RA"]),8),d["SI"])
::method op_cmpli
  use arg d
  if d["L"]=0 then self~compare(d,self~low(self~low4(d["RA"]),0),d["UI"])
  else self~compare(d,self~need(d["RA"]),d["UI"])
::method op_setb
  use arg d
  f=d["BFA"]*4; known=self~at("K.CR.BITS")~substr(f+1,2); bits=self~at("CR")%2**(30-f)//4
  /* compilers set one bit of a field and read the sign of the result: what the other bit would add stays unknown */
  select
    when known~left(1)=="0" then self~put(d["RT"],0,"00000000")
    when bits>=2 then self~put(d["RT"],18446744073709551615)
    when known=="10" then self~put(d["RT"],0,"01111111")
    otherwise self~put(d["RT"],bits)
  end
::method op_isel
  use arg d
  if self~crBit(d["BC"]) then do
    if d["RA"]=="R0" then do; self~put(d["RT"],0); return; end
    v=self~copy(d["RA"])
  end
  else v=self~copy(d["RB"])
  self~put(d["RT"],v,self~kx)
/* ---------- logic: byte by byte, so what is known stays known ---------- */
::method logic private
  use arg d,v
  self~out(d,"RA",v,bitand(self~bitsKnown(d["RS"]),self~bitsKnown(d["RB"])))
::method op_and
  use arg d
  self~logic(d,band(self~at(d["RS"]),self~at(d["RB"]),8))
/* LVX and STVX (dev64): the 16 bytes of a vector register from and to memory, at an address that is a multiple of 16 (the low
   four bits of the sum are dropped, as the book says).  A byte that is not known stays so.  setjmp of a C library saves V20 to
   V31 this way; no arithmetic on vectors is here. */
::method op_lvx
  use arg d
  a=wrap(self~base(d)+self~need(d["RB"]," as an index"),8); a=a-a//16
  b=self~memory~read(a,16); k=self~memory~known~reverse
  self~put(d["VRT"],c2d(b),k)
::method op_stvx
  use arg d
  a=wrap(self~base(d)+self~need(d["RB"]," as an index"),8); a=a-a//16
  v=self~copy(d["VRS"]); k=self~kx~reverse
  self~memory~write(a,d2c(v,16),k)
::method op_fmr                            /* a floating-point register is moved as 64 bits; what is not known stays unknown */
  use arg d
  v=self~copy(d["FRB"]); self~put(d["FRT"],v,self~kx)
::method op_or
  use arg d
  self~logic(d,bor(self~at(d["RS"]),self~at(d["RB"]),8))
::method op_xor
  use arg d
  self~logic(d,bxor(self~at(d["RS"]),self~at(d["RB"]),8))
::method op_nand
  use arg d
  self~logic(d,self~not64(band(self~at(d["RS"]),self~at(d["RB"]),8)))
::method op_nor
  use arg d
  self~logic(d,self~not64(bor(self~at(d["RS"]),self~at(d["RB"]),8)))
::method op_eqv
  use arg d
  self~logic(d,self~not64(bxor(self~at(d["RS"]),self~at(d["RB"]),8)))
::method op_andc
  use arg d
  self~logic(d,band(self~at(d["RS"]),self~not64(self~at(d["RB"])),8))
::method op_orc
  use arg d
  self~logic(d,bor(self~at(d["RS"]),self~not64(self~at(d["RB"])),8))
::method op_ori
  use arg d
  if d["UI"]=0 & d["RA"]==d["RS"] then return       /* NOP */
  self~putBits(d["RA"],bor(self~at(d["RS"]),d["UI"],8),self~bitsKnown(d["RS"]))
::method op_oris
  use arg d
  self~putBits(d["RA"],bor(self~at(d["RS"]),d["UI"]*65536,8),self~bitsKnown(d["RS"]))
::method op_xori
  use arg d
  self~putBits(d["RA"],bxor(self~at(d["RS"]),d["UI"],8),self~bitsKnown(d["RS"]))
::method op_xoris
  use arg d
  self~putBits(d["RA"],bxor(self~at(d["RS"]),d["UI"]*65536,8),self~bitsKnown(d["RS"]))
::method masked private                    /* RS and a constant: a byte of zeros in the constant is certain */
  use arg d,m
  k=bitor(self~bitsKnown(d["RS"]),translate(self~bitsOf(m),"10","01"))
  d["Rc"]=1; self~out(d,"RA",band(self~at(d["RS"]),m,8),k)
::method op_andir
  use arg d
  self~masked(d,d["UI"])
::method op_andisr
  use arg d
  self~masked(d,d["UI"]*65536)
::method lowBytes private                  /* a register of which n low bytes are read */
  use arg r,n
  if self~at("K."r)~left(n)~pos("0")>0 then self~uninitialised("the low" n*8 "bits of" r)
  return self~at(r)//pow256(n)
::method op_extsb
  use arg d
  self~out(d,"RA",wrap(signed(self~lowBytes(d["RS"],1),1),8))
::method op_extsh
  use arg d
  self~out(d,"RA",wrap(signed(self~lowBytes(d["RS"],2),2),8))
::method op_extsw
  use arg d
  self~out(d,"RA",wrap(signed(self~lowBytes(d["RS"],4),4),8))
::method op_extswsli
  use arg d
  v=signed(self~lowBytes(d["RS"],4),4)
  self~out(d,"RA",wrap(v*2**d["sh"],8))
::method leading private
  use arg v,n
  if v=0 then return n
  return n-x2b(d2x(v))~strip("L","0")~length
::method trailing private
  use arg v,n
  if v=0 then return n
  b=x2b(d2x(v))
  return b~length-b~lastPos("1")
::method op_cntlzw
  use arg d
  self~out(d,"RA",self~leading(self~lowBytes(d["RS"],4),32))
::method op_cntlzd
  use arg d
  self~out(d,"RA",self~leading(self~need(d["RS"]),64))
::method op_cnttzw
  use arg d
  self~out(d,"RA",self~trailing(self~lowBytes(d["RS"],4),32))
::method op_cnttzd
  use arg d
  self~out(d,"RA",self~trailing(self~need(d["RS"]),64))
::method population private                /* ones counted in groups of n bytes */
  use arg d,n
  b=d2c(self~at(d["RS"]),8); r=""; k=self~kOf(d["RS"])~reverse; kr=""
  do i=1 to 8 by n
    r=r||d2c(x2b(c2x(b~substr(i,n)))~countstr("1"),n)
    kr=kr||copies(k~substr(i,n)~pos("0")=0,n)
  end
  self~put(d["RA"],c2d(r),kr~reverse)
::method op_popcntb
  use arg d
  self~population(d,1)
::method op_popcntw
  use arg d
  self~population(d,4)
::method op_popcntd
  use arg d
  self~population(d,8)
::method op_cmpb
  use arg d
  a=d2c(self~at(d["RS"]),8); b=d2c(self~at(d["RB"]),8); r=""
  do i=1 to 8
    if a~subchar(i)==b~subchar(i) then r=r"FF"; else r=r"00"
  end
  self~put(d["RA"],x2d(r),self~kBoth(self~kOf(d["RS"]),self~kOf(d["RB"])))
/* ---------- rotate and shift ---------- */
::method rotate private                    /* v, an n-bit number, left by k */
  use arg v,k,n
  k=k//n
  return (v*2**k)//2**n+v%2**(n-k)
::method mask private                      /* ones from bit mb to bit me; bit 0 is the highest of 64 */
  use arg mb,me
  if mb<=me then return x2d(b2x(copies("0",mb)copies("1",me-mb+1)copies("0",63-me)))
  return x2d(b2x(copies("1",me+1)copies("0",mb-me-1)copies("1",64-mb)))
::method turned private                    /* RS rotated and masked, with what is known of it; word: the low word in both halves */
  use arg d,n,m,word,keep=.false
  v=self~at(d["RS"]); kb=self~bitsKnown(d["RS"])
  if word then do
    v=v//4294967296; v=self~rotate(v,n,32); v=v*4294967296+v
    kb=kb~right(32); kb=kb~substr(n+1)kb~left(n); kb=kb||kb
  end
  else do
    v=self~rotate(v,n,64); kb=kb~substr(n+1)kb~left(n)
  end
  r=band(v,m,8); mb=self~bitsOf(m)
  if keep then do                             /* the bits outside the mask stay as they are in RA */
    r=bor(r,band(self~at(d["RA"]),self~not64(m),8),8)
    ka=self~bitsKnown(d["RA"]); k=""
    do i=1 to 64; if mb~subchar(i)=="1" then k=k||kb~subchar(i); else k=k||ka~subchar(i); end
  end
  else k=bitor(kb,translate(mb,"10","01"))
  self~out(d,"RA",r,k)
::method amount private                    /* a shift or rotate count from a register: its low byte */
  use arg r,modulo
  return self~lowBytes(r,1)//modulo
::method op_rlwinm
  use arg d
  self~turned(d,d["SH"],self~mask(d["MB"]+32,d["ME"]+32),1)
::method op_rlwnm
  use arg d
  self~turned(d,self~amount(d["RB"],32),self~mask(d["MB"]+32,d["ME"]+32),1)
::method op_rlwimi
  use arg d
  self~turned(d,d["SH"],self~mask(d["MB"]+32,d["ME"]+32),1,.true)
::method op_rldicl
  use arg d
  self~turned(d,d["sh"],self~mask(d["mb"],63),0)
::method op_rldicr
  use arg d
  self~turned(d,d["sh"],self~mask(0,d["me"]),0)
::method op_rldic
  use arg d
  self~turned(d,d["sh"],self~mask(d["mb"],63-d["sh"]),0)
::method op_rldimi
  use arg d
  self~turned(d,d["sh"],self~mask(d["mb"],63-d["sh"]),0,.true)
::method op_rldcl
  use arg d
  self~turned(d,self~amount(d["RB"],64),self~mask(d["mb"],63),0)
::method op_rldcr
  use arg d
  self~turned(d,self~amount(d["RB"],64),self~mask(0,d["me"]),0)
::method op_slw
  use arg d
  n=self~amount(d["RB"],64); v=0; s=self~lowBytes(d["RS"],4)
  if n<32 then v=(s*2**n)//4294967296
  self~out(d,"RA",v)
::method op_srw
  use arg d
  n=self~amount(d["RB"],64); v=0; s=self~lowBytes(d["RS"],4)
  if n<32 then v=s%2**n
  self~out(d,"RA",v)
::method op_sld
  use arg d
  n=self~amount(d["RB"],128); v=0; s=self~at(d["RS"]); kb=self~bitsKnown(d["RS"]); k="11111111"
  if n<64 then do; v=(s*2**n)//pow256(8); k=kb~substr(n+1)copies("1",n); end
  self~out(d,"RA",v,k)
::method op_srd
  use arg d
  n=self~amount(d["RB"],128); v=0; s=self~at(d["RS"]); kb=self~bitsKnown(d["RS"]); k="11111111"
  if n<64 then do; v=s%2**n; k=copies("1",n)kb~left(64-n); end
  self~out(d,"RA",v,k)
::method algebraic private                 /* s, a signed number of w bits, right by n; sets the carry */
  use arg d,s,n,w
  if n>=w then do; r=-(s<0); lost=(s<0); end
  else do
    r=self~floorOf(s,n); lost=(s<0 & s//2**n\=0)
  end
  self~set("CA",lost); self~set("CA32",lost)
  self~out(d,"RA",wrap(r,8))
::method op_sraw
  use arg d
  self~algebraic(d,signed(self~lowBytes(d["RS"],4),4),self~amount(d["RB"],64),32)
::method op_srawi
  use arg d
  self~algebraic(d,signed(self~lowBytes(d["RS"],4),4),d["SH"],32)
::method op_srad
  use arg d
  self~algebraic(d,signed(self~need(d["RS"]),8),self~amount(d["RB"],128),64)
::method op_sradi
  use arg d
  self~algebraic(d,signed(self~need(d["RS"]),8),d["sh"],64)

/* ---------- the assembler: the syntax of the GNU and LLVM tools ---------- */
::class Ppc64Assembler public subclass AsmPlainAssembler
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
::method init
  expose cpu extended conditions
  use arg cpu,base=65536
  self~init:super(cpu~instructionSet,.array~of("#","//"),base,4)
  extended="LI LIS LA MR NOT NOP SUB SUBC SUBI SUBIS SUBIC CMPWI CMPDI CMPLWI CMPLDI CMPW CMPD CMPLW CMPLD",
    "SLWI SRWI CLRLWI CLRRWI ROTLWI ROTLW EXTLWI EXTRWI SLDI SRDI CLRLDI CLRRDI ROTLDI ROTLD EXTLDI EXTRDI",
    "MFLR MTLR MFCTR MTCTR MFXER MTXER MTCR CRSET CRCLR CRMOVE CRNOT TRAP BLR BCTR ISELLT ISELGT ISELEQ"
  conditions=.directory~new
  do w over "LT.12.0 GT.12.1 EQ.12.2 SO.12.3 UN.12.3 GE.4.0 NL.4.0 LE.4.1 NG.4.1 NE.4.2 NS.4.3 NU.4.3"~makearray(" ")
    parse var w n "." bo "." bit
    conditions[n]=.array~of(bo,bit)
  end
::method characters
  use arg s
  return c2d(s)
/* The TOC of the 64-bit ABIs: one anchor, .TOC., that R2 holds; data is reached as a distance from it.
 * A function has two entries: the global one works R2 out from R12, the local one, which BL uses, comes after that. */
::method startPass
  expose localEntries
  self~startPass:super
  if \localEntries~isA(.Directory) then localEntries=.directory~new
  self~define(".TOC.",self~base+32768,.false,.true)
::method fullName
  use arg name
  if name==".TOC." then return name
  return self~fullName:super(name)
::method isRegister
  expose cpu
  use arg w
  return cpu~parseRegister(w)\==.nil | (w~upper~left(2)=="CR" & w~length=3 & w~substr(3)~datatype("W"))
::method resolve                           /* a mnemonic with its letters -> published name and the bits they set, or .nil */
  use arg m
  d=.directory~new; set=self~instructionSet
  if set~published(m)\==.nil then return .array~of(m,d)
  n=m
  if n~right(1)=="." then do
    n=n~left(n~length-1)
    if self~has(n,"Rc") then do; d["Rc"]=1; return .array~of(n,d); end
    if n~right(1)=="O" then if self~has(n~left(n~length-1),"OE") & self~has(n~left(n~length-1),"Rc") then do
      d["Rc"]=1; d["OE"]=1; return .array~of(n~left(n~length-1),d)
    end
    return .nil
  end
  if n~right(1)=="O" then if self~has(n~left(n~length-1),"OE") then do; d["OE"]=1; return .array~of(n~left(n~length-1),d); end
  if n~right(1)=="A" then if self~has(n~left(n~length-1),"AA") then do; d["AA"]=1; return .array~of(n~left(n~length-1),d); end
  if n~right(1)=="L" then if self~has(n~left(n~length-1),"LK") then do; d["LK"]=1; return .array~of(n~left(n~length-1),d); end
  if n~right(2)=="LA" then if self~has(n~left(n~length-2),"AA") then do; d["AA"]=1; d["LK"]=1; return .array~of(n~left(n~length-2),d); end
  return .nil
::method has private
  use arg m,field
  p=self~instructionSet~published(m)
  if p==.nil then return .false
  return p~forms[1]~chip~has(field)
::method branchName                        /* BEQ BNELR BDNZ BGECTRL BLT+ ... -> BO, condition bit or "", where, L, A; or .nil */
  expose conditions
  use arg m
  hint=""
  if m~right(1)=="+" | m~right(1)=="-" then do; hint=m~right(1); m=m~left(m~length-1); end
  if m~left(1)\=="B" | m~length<2 then return .nil
  found=.false
  do try over .array~of("0 0","0 1","1 0","1 1")      /* the letters L and A are tried last: BNL is "not less" */
    parse var try a l
    n=m~substr(2); where=""
    if a then do; if n~right(1)\=="A" then iterate; n=n~left(n~length-1); end
    if l then do; if n~right(1)\=="L" then iterate; n=n~left(n~length-1); end
    if n~right(2)=="LR" then do; where="LR"; n=n~left(n~length-2); end
    else if n~right(3)=="CTR" then do; where="CTR"; n=n~left(n~length-3); end
    if where\=="" & a then iterate
    bit=""; needsBit=.false; bo=""
    select
      when conditions~hasIndex(n) then do; bo=conditions[n][1]; bit=conditions[n][2]; end
      when n=="" & where\=="" then bo=20
      when n=="DNZ" then bo=16
      when n=="DZ" then bo=18
      when n=="T" then do; bo=12; needsBit=.true; end
      when n=="F" then do; bo=4; needsBit=.true; end
      when n=="DNZT" then do; bo=8; needsBit=.true; end
      when n=="DNZF" then do; bo=0; needsBit=.true; end
      when n=="DZT" then do; bo=10; needsBit=.true; end
      when n=="DZF" then do; bo=2; needsBit=.true; end
      otherwise iterate
    end
    if where=="CTR" & bo%4//2=0 then iterate
    found=.true
    leave
  end
  if \found then return .nil
  if hint\=="" then do
    if bo=16 | bo=18 then bo=bo+8+(hint=="+")
    else if bo=12 | bo=4 then bo=bo+2+(hint=="+")
    else return .nil
  end
  return .array~of(bo,bit,where,l,a,needsBit)
::method isInstruction
  expose extended
  use arg w
  if wordpos(w,extended)>0 then return .true
  if self~resolve(w)\==.nil then return .true
  if self~branchName(w)\==.nil then return .true
  if w~right(1)=="." then if wordpos(w~left(w~length-1),"MR NOT SUB SUBC SUBIC SLWI SRWI CLRLWI CLRRWI ROTLWI ROTLW EXTLWI EXTRWI SLDI SRDI CLRLDI CLRRDI ROTLDI ROTLD EXTLDI EXTRDI")>0 then return .true
  if w~right(1)=="L" then if wordpos(w~left(w~length-1),"BLR BCTR")>0 then return .true
  return self~instructionSet~isKnown(w)
::method filler
  use arg n
  return copies("00"x,n//4)||copies("60000000"x,n%4)
::method values                            /* the highest byte first */
  use arg text,n
  b=""; a=self~splitOperands(text)
  if a~items=0 then call fault "BAD_DIRECTIVE","a data directive needs at least one value"
  do x over a
    q=x~left(1)
    if (q='"' | q="'" & x~length>3) & x~right(1)==q then do
      s=x~substr(2,x~length-2)~changestr("\n","0A"x)~changestr("\r","0D"x)~changestr("\t","09"x)~changestr("\0","00"x)
      if n=1 then do; b=b||s; iterate; end
    end
    v=self~part(x)
    if v=="?" then v=0
    m=pow256(n)
    if v<-(m%2) | v>=m then call fault "OUT_OF_RANGE",x "is" v", which does not fit in" n*8 "bits"
    b=b||d2c(wrap(v,n),n)
  end
  return b
::method directive
  use arg l
  m=l~mnemonic~upper~strip("L",".")
  if wordpos(m,"QUAD LLONG 8BYTE")>0 then do; l~group="data/rw"; return self~values(l~rest,8); end
  if m=="LOCALENTRY" then do                    /* .localentry name, distance from the global entry */
    parse value l~rest with name "," distance
    v=self~expression~value(distance)
    if v\=="?" then self~localEntry(name~strip,v)
    return ""
  end
  if m=="TC" then do                            /* .tc name[TC],value: one doubleword of the TOC */
    parse value l~rest with . "," v
    l~group="data/rw"; return self~values(v,8)
  end
  if wordpos(m,"ABIVERSION MACHINE ADDRSIG ADDRSIG_SYM CFI_STARTPROC CFI_ENDPROC CFI_DEF_CFA_OFFSET CFI_OFFSET CFI_RESTORE CFI_DEF_CFA")>0 then return ""
  if m=="WORD" & l~mnemonic~left(1)=="." then do; l~group="data/rw"; return self~values(l~rest,2); end      /* 16 bits in this syntax */
  return self~directive:super(l)
::method isDirective
  use arg m
  if wordpos(m~upper,".QUAD .LLONG .8BYTE .ABIVERSION .MACHINE .LOCALENTRY .TC .ADDRSIG .ADDRSIG_SYM .CFI_STARTPROC .CFI_ENDPROC .CFI_DEF_CFA_OFFSET .CFI_OFFSET .CFI_RESTORE .CFI_DEF_CFA")>0 then return .true
  return self~isDirective:super(m)
/* @l @h @ha and their relatives: the parts of a 64-bit number, as the tools name them */
::method part
  use arg t
  t=t~strip; p=t~lastPos("@")
  if p=0 then return self~expression~value(t)
  do w over "@got @tls @tprel @dtprel @plt @notoc"~makearray(" ")
    if t~caselessPos(w)>0 then call fault "NOT_MODELLED","the operator" w "is not supported by this assembler","Supported: @l @h @ha and their relatives, and @toc with them. Link a program that needs more, and run the ELF file."
  end
  q=t~caselessPos("@toc")
  if q>0 then do                                /* a distance from the anchor of the TOC */
    rest=t~substr(q+4); v=self~expression~value(t~left(q-1)); toc=self~expression~value(".TOC.")
    if rest\=="" & rest~left(1)\=="@" then call fault "BAD_OPERAND","'"t"' is not understood"
    if v=="?" | toc=="?" then return "?"
    if rest=="" then return v-toc
    return self~part((v-toc)||rest)
  end
  w=t~substr(p+1)~lower; v=self~expression~value(t~left(p-1))
  k=wordpos(w,"l h ha high higha higher highera highest highesta")
  if k=0 then call fault "NOT_MODELLED","the operator @"w "is not supported by this assembler","Supported: @l @h @ha @high @higha @higher @highera @highest @highesta, and @toc with them."
  if v=="?" then return v
  v=wrap(v,8)
  if w~right(1)=="a" & w\=="ha" | w=="ha" then v=wrap(v+32768,8)
  shift="0 16 16 16 16 32 32 48 48"~word(k)
  r=v%2**shift//65536
  if w=="l" | w=="ha" then if r>=32768 then r=r-65536      /* these go where the chip extends the sign */
  return r
::method localEntry
  expose localEntries
  use arg name,distance=""
  if distance\=="" then do; localEntries[name]=distance; return distance; end
  d=localEntries[name]
  if d==.nil then return 0
  return d
::method gpr private
  expose cpu
  use arg t,l
  t=t~strip
  if t~datatype("W") then do
    if t<0 | t>31 then call fault "BAD_OPERAND",t "is not a register: they are numbered 0 to 31"
    return t~trunc
  end
  r=cpu~parseRegister(t)
  if r==.nil then call fault "BAD_OPERAND",t "is not a general register of this chip","Write r0 to r31, or the number alone as the IBM and GNU tools do."
  if r[1]~left(1)\=="R" then call fault "BAD_OPERAND",r[1] "is a special register: move it with MFLR, MTLR, MFCTR, MTCTR"
  return r[1]~substr(2)
::method crField private                   /* cr0 to cr7, or the number */
  use arg t
  t=t~strip~upper
  if t~left(2)=="CR" then t=t~substr(3)
  if \t~datatype("W") then call fault "BAD_OPERAND","'"t"' is not a field of the condition register","Write cr0 to cr7."
  return self~ranged(t,0,7,"the field of CR")
::method crBitOf private                   /* 4*cr7+eq, 30, lt ... */
  use arg t
  u=" "t~upper~translate(" "," +*()")" "
  out=t~upper
  do w over u~makearray(" ")
    if w~left(2)=="CR" & w~length=3 & w~substr(3)~datatype("W") then out=self~swap(out,w,w~substr(3))
    k=wordpos(w,"LT GT EQ SO UN")
    if k>0 then out=self~swap(out,w,"0 1 2 3 3"~word(k))
  end
  return self~ranged(self~expression~value(out),0,31,"the bit of CR")
::method swap private                      /* a whole word in an expression */
  use arg text,w,by
  p=1
  do forever
    p=text~pos(w,p)
    if p=0 then leave
    before=text~substr(max(p-1,1),1); after=text~substr(p+w~length,1)
    if (p=1 | before~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.$")>0) & (after=="" | after~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.$")>0) then do
      text=text~left(p-1)||by||text~substr(p+w~length); p=p+by~length
    end
    else p=p+w~length
  end
  return text
::method encode
  expose conditions
  use arg l
  if self~here//4\=0 then call fault "ADDRESS_ERROR","this instruction would start at 0x"d2x(self~here)", which is not a multiple of 4","Put .align 2 before it."
  l~group="code/rx"
  m=l~mnemonic; a=self~splitOperands(l~rest); n=a~items
  dot=""
  if m~right(1)=="." & self~resolve(m)==.nil then do; dot="."; m=m~left(m~length-1); end
  select
    when m="NOP" & n=0 then return self~one(l,"ORI",.array~of(0,0,0))
    when m="LI" & n=2 then return self~one(l,"ADDI",.array~of(a[1],0,a[2]))
    when m="LIS" & n=2 then return self~one(l,"ADDIS",.array~of(a[1],0,a[2]))
    when m="LA" & n=2 then do
      q=a[2]~lastPos("(")
      if q=0 | a[2]~right(1)\==")" then self~plain(l,"LA rt, d(ra)")
      return self~one(l,"ADDI",.array~of(a[1],a[2]~substr(q+1,a[2]~length-q-1),a[2]~left(q-1)))
    end
    when m="MR" & n=2 then return self~one(l,"OR"dot,.array~of(a[1],a[2],a[2]))
    when m="NOT" & n=2 then return self~one(l,"NOR"dot,.array~of(a[1],a[2],a[2]))
    when (m="SUB" | m="SUBC") & n=3 then return self~one(l,"SUBF"m~substr(4)dot,.array~of(a[1],a[3],a[2]))
    when wordpos(m,"SUBI SUBIS SUBIC")>0 & n=3 then return self~one(l,"ADD"m~substr(4)dot,.array~of(a[1],a[2],"-("a[3]")"))
    when wordpos(m,"CMPWI CMPDI CMPLWI CMPLDI CMPW CMPD CMPLW CMPLD")>0 & (n=2 | n=3) then do
      if n=2 then do; a=.array~of("cr0",a[1],a[2]); end
      long=(m~pos("D")>0); base="CMP"copies("L",m~substr(4,1)=="L")copies("I",m~right(1)=="I")
      return self~one(l,base,.array~of(a[1],long,a[2],a[3]))
    end
    when m="SLWI" & n=3 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],a[3],0,"31-("a[3]")"))
    when m="SRWI" & n=3 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],"(32-("a[3]"))&31",a[3],31))
    when m="CLRLWI" & n=3 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],0,a[3],31))
    when m="CLRRWI" & n=3 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],0,0,"31-("a[3]")"))
    when m="ROTLWI" & n=3 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],a[3],0,31))
    when m="ROTLW" & n=3 then return self~one(l,"RLWNM"dot,.array~of(a[1],a[2],a[3],0,31))
    when m="EXTLWI" & n=4 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],a[4],0,"("a[3]")-1"))
    when m="EXTRWI" & n=4 then return self~one(l,"RLWINM"dot,.array~of(a[1],a[2],"("a[4]")+("a[3]")",32"-("a[3]")",31))
    when m="SLDI" & n=3 then return self~one(l,"RLDICR"dot,.array~of(a[1],a[2],a[3],"63-("a[3]")"))
    when m="SRDI" & n=3 then return self~one(l,"RLDICL"dot,.array~of(a[1],a[2],"(64-("a[3]"))&63",a[3]))
    when m="CLRLDI" & n=3 then return self~one(l,"RLDICL"dot,.array~of(a[1],a[2],0,a[3]))
    when m="CLRRDI" & n=3 then return self~one(l,"RLDICR"dot,.array~of(a[1],a[2],0,"63-("a[3]")"))
    when m="ROTLDI" & n=3 then return self~one(l,"RLDICL"dot,.array~of(a[1],a[2],a[3],0))
    when m="ROTLD" & n=3 then return self~one(l,"RLDCL"dot,.array~of(a[1],a[2],a[3],0))
    when m="EXTLDI" & n=4 then return self~one(l,"RLDICR"dot,.array~of(a[1],a[2],a[4],"("a[3]")-1"))
    when m="EXTRDI" & n=4 then return self~one(l,"RLDICL"dot,.array~of(a[1],a[2],"("a[4]")+("a[3]")",64"-("a[3]")"))
    when m="MFLR" & n=1 then return self~one(l,"MFSPR",.array~of(a[1],8))
    when m="MFCTR" & n=1 then return self~one(l,"MFSPR",.array~of(a[1],9))
    when m="MFXER" & n=1 then return self~one(l,"MFSPR",.array~of(a[1],1))
    when m="MTLR" & n=1 then return self~one(l,"MTSPR",.array~of(8,a[1]))
    when m="MTCTR" & n=1 then return self~one(l,"MTSPR",.array~of(9,a[1]))
    when m="MTXER" & n=1 then return self~one(l,"MTSPR",.array~of(1,a[1]))
    when m="MTCR" & n=1 then return self~one(l,"MTCRF",.array~of(255,a[1]))
    when m="CRSET" & n=1 then return self~one(l,"CREQV",.array~of(a[1],a[1],a[1]))
    when m="CRCLR" & n=1 then return self~one(l,"CRXOR",.array~of(a[1],a[1],a[1]))
    when m="CRMOVE" & n=2 then return self~one(l,"CROR",.array~of(a[1],a[2],a[2]))
    when m="CRNOT" & n=2 then return self~one(l,"CRNOR",.array~of(a[1],a[2],a[2]))
    when wordpos(m,"ISELLT ISELGT ISELEQ")>0 & n=3 then return self~one(l,"ISEL",.array~of(a[1],a[2],a[3],wordpos(m,"ISELLT ISELGT ISELEQ")-1))
    when m="TRAP" & n=0 then return self~one(l,"TW",.array~of(31,0,0))
    when (m="BCLR" | m="BCLRL" | m="BCCTR" | m="BCCTRL") & n=2 then return self~one(l,m,.array~of(a[1],a[2],0))
    otherwise nop
  end
  if dot\=="" then m=m||dot
  if self~resolve(m)==.nil then do
    b=self~branchName(m)
    if b\==.nil then return self~conditional(l,b,a)
  end
  return self~one(l,m,a)
::method plain private
  use arg l,shape
  call fault "NO_SUCH_FORM","the" self~instructionSet~title~word(1) "chip has no" (l~mnemonic l~rest)~strip,"Written as:" shape
::method conditional private               /* BEQ cr1,there   BNELR   BDNZ loop   BT 4*cr1+eq,there */
  use arg l,b,a
  bo=b[1]; bit=b[2]; where=b[3]; n=a~items; bi=0
  targets=(where=="")
  if b[6] then do                               /* the condition bit is written */
    if n\=1+targets then self~plain(l,l~mnemonic "bit"copies(", target",targets))
    bi=self~crBitOf(a[1])
    if targets then t=a[2]
  end
  else if bit=="" then do                       /* BDNZ, BDZ, BLR, BCTR */
    if n\=targets then self~plain(l,l~mnemonic copies("target",targets))
    if targets then t=a[1]
  end
  else do
    if n=targets+1 then do; bi=self~crField(a[1])*4+bit; if targets then t=a[2]; end
    else if n=targets then do; bi=bit; if targets then t=a[1]; end
    else self~plain(l,l~mnemonic "[cr,]" copies("target",targets))
  end
  tail=copies("L",b[4])copies("A",b[5])
  if where=="LR" then return self~one(l,"BCLR"tail,.array~of(bo,bi,0))
  if where=="CTR" then return self~one(l,"BCCTR"tail,.array~of(bo,bi,0))
  return self~one(l,"BC"tail,.array~of(bo,bi,t))
::method one private
  expose cpu
  use arg l,m,a
  r=self~resolve(m)
  if r==.nil then self~unknownMnemonic(m)
  p=self~instructionSet~published(r[1]); d=r[2]; f=p~forms[1]
  if f~operands~items\=a~items then self~noForm(l,p~forms)
  i=0
  do o over f~operands
    i=i+1; t=a[i]~string~strip
    select
      when wordpos(o,"RT RS RA RB RC")>0 then d[o]=self~gpr(t,l)
      when o="UIM" then d[o]=self~ranged(self~expression~value(t),0,31,"the element" t)
      when wordpos(o,"XT XA XB XC")>0 then do                  /* a VSX register: vs0 to vs63, or the number alone (Ppc64Vsx.cls) */
        u=t~upper~strip("L","%"); if u~left(2)=="VS" then u=u~substr(3)
        if \u~datatype("W") then call fault "BAD_OPERAND",t "is not a VSX register of this chip","Write vs0 to vs63, or the number alone."
        if u<0 | u>63 then call fault "BAD_OPERAND",t "is not a VSX register: they are numbered 0 to 63"
        d[o]=u~trunc
      end
      when o="DM" | o="SHW" then d[o]=self~ranged(self~expression~value(t),0,3,"the immediate" t)
      when o="SHB" then d[o]=self~ranged(self~expression~value(t),0,15,"the octets" t)
      when o="SIM" then do; v=self~ranged(self~expression~value(t),-16,15,"the constant" t); if v<0 then v=v+32; d[o]=v; end
      when wordpos(o,"VRT VRS VRA VRB VRC")>0 then do          /* v0 to v31, or the number alone */
        u=t~upper~strip("L","%"); if u~left(1)=="V" then u=u~substr(2)
        if \u~datatype("W") then call fault "BAD_OPERAND",t "is not a vector register of this chip","Write v0 to v31, or the number alone as the IBM and GNU tools do."
        if u<0 | u>31 then call fault "BAD_OPERAND",t "is not a vector register: they are numbered 0 to 31"
        d[o]=u~trunc
      end
      when wordpos(o,"FRT FRS FRA FRB FRC")>0 then do      /* f0 to f31, or the number alone */
        u=t~upper~strip("L","%"); if u~left(1)=="F" then u=u~substr(2)
        if \u~datatype("W") then call fault "BAD_OPERAND",t "is not a floating-point register of this chip","Write f0 to f31, or the number alone as the IBM and GNU tools do."
        if u<0 | u>31 then call fault "BAD_OPERAND",t "is not a floating-point register: they are numbered 0 to 31"
        d[o]=u~trunc
      end
      when o="D(RA)" | o="DS(RA)" then do
        q=t~lastPos("(")
        if q=0 | t~right(1)\==")" then self~noForm(l,p~forms)
        d["RA"]=self~gpr(t~substr(q+1,t~length-q-1),l)
        v=0
        if q>1 then v=self~part(t~left(q-1))
        v=self~ranged(v,-32768,32767,"the offset")
        if o="DS(RA)" then do
          if v//4\=0 then call fault "OUT_OF_RANGE","the offset" v "is not a multiple of 4, and" p~mnemonic "can only hold such","Use the indexed form, or keep doublewords at multiples of 4."
          d["DS"]=v/4
        end
        else d["D"]=v
      end
      when o="SI" then do
        v=self~part(t)
        if v\=="?" & t~pos("@")=0 then if v>32767 & v<65536 & p~mnemonic=="ADDIS" then v=v-65536      /* LIS r,0x8000 is written so */
        d["SI"]=self~ranged(v,-32768,32767,"the constant" t)
      end
      when o="UI" then do
        v=self~part(t)
        if v\=="?" then if v<0 & v>=-32768 & t~pos("@")>0 then v=v+65536
        d["UI"]=self~ranged(v,0,65535,"the constant" t)
      end
      when o="SH" | o="MB" | o="ME" then d[o]=self~ranged(self~expression~value(t),0,31,"the number" t)
      when o="sh" | o="mb" | o="me" then d[o]=self~ranged(self~expression~value(t),0,63,"the number" t)
      when o="BF" | o="BFA" then d[o]=self~crField(t)
      when o="L" then d[o]=self~ranged(self~expression~value(t),0,1,"L")
      when o="BI" | o="BT" | o="BA" | o="BB" | o="BC" then d[o]=self~crBitOf(t)
      when o="BO" | o="TO" then d[o]=self~ranged(self~expression~value(t),0,31,o)
      when o="BH" then d[o]=self~ranged(self~expression~value(t),0,3,o)
      when o="FXM" | o="FLM" then d[o]=self~ranged(self~expression~value(t),0,255,"the mask")
      when o="U" then d[o]=self~ranged(self~expression~value(t),0,15,"the four bits" t)
      when o="SPR" then do
        k=wordpos(t~upper,"XER LR CTR")
        if k>0 then d["spr"]="1 8 9"~word(k)
        else d["spr"]=self~ranged(self~expression~value(t),0,1023,"the register number")
      end
      when o="target" then do
        v=self~expression~value(t)
        if v=="?" then v=0
        else if d["AA"]\==1 then v=v-self~here
        if v//4\=0 then call fault "ADDRESS_ERROR","the target" t "is not at a multiple of 4"
        if f~chip~has("LI") then do
          if d["AA"]\==1 then v=v+self~localEntry(t)      /* a call inside the file goes to the local entry */
          d["LI"]=self~ranged(v,-33554432,33554428,"the distance to" t)/4
        end
        else d["BD"]=self~ranged(v,-32768,32764,"the distance to" t)/4
      end
      otherwise self~noForm(l,p~forms)
    end
  end
  return f~chip~put(d)
