/* Ppc64Vsx.cls - the VSX instructions of the ppc64 chip that compiled C programs for POWER7 and POWER8 use: nothing more of VSX.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6), 31 December 2026.
 * Source: Power ISA Version 3.0 B, Book I chapter 7.  Every other VSX instruction is refused by name (isa/ppc64.isa).
 *
 * The 64 registers of VSX are not new ones.  VSR 32 to 63 are V0 to V31.  Of VSR 0 to 31 the high doubleword is F0 to F31;
 * the low doubleword is kept here: VSL.n and its marks K.VSL.n (low byte first, as for every register), and bit n of VSXLOW
 * says that they stand for something.  The book leaves that low doubleword undefined after a floating-point instruction has
 * written Fn: every write of an F register clears the bit (Ppc64~put), and the short way, while any bit is set, does not
 * write F registers itself.
 * Scalar arithmetic is the arithmetic of Ppc64Float.cls: the operands are put into XA, XB, XC, the result is taken from XT,
 * and FPSCR is written as FADD and its kin write it.  General way only. */
::options digits 45
::class Ppc64VsxOps mixinclass Object public
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
::constant VSX "LXVW4X LXVD2X STXVW4X STXVD2X LXSIWZX LXSIWAX STXSIWX MTVSRD MTVSRWA MTVSRWZ MFVSRD MFVSRWZ XXLOR XXLXOR XXSEL XXPERMDI XXSLDWI XXSPLTW XSADDDP XSSUBDP XSMULDP XSDIVDP XSMADDADP XSADDSP XSRSP XSNEGDP XSCMPUDP XSCVSXDDP XSCVUXDDP XSCVDPSXDS XSCVDPSXWS XSCVDPUXWS XVCVSXWDP"
::method isVsx
  use arg m
  return wordpos(m,self~VSX)>0
::method vsxStart                          /* clear: nothing below F stands for anything; as Linux starts a process: all of it is 0 */
  use arg zeroed=.false
  if \zeroed then do; self~set("VSXLOW",0); return; end
  do n=0 to 31; self~set("VSL."n,0); self~set("K.VSL."n,"11111111"); end
  self~set("VSXLOW",4294967295)
::method vsxForget                         /* Fn was written: the doubleword below it is undefined */
  use arg n
  m=self~at("VSXLOW"); if m==0 then return
  if m%(2**n)//2=1 then self~set("VSXLOW",m-2**n)
/* VSR n as 16 bytes, highest first, and its marks in the same order (returned side by side) */
::method vsrGet
  use arg n
  if n>=32 then do
    r="V"n-32
    return .array~of(d2c(self~at(r),16),self~at("K."r)~reverse)
  end
  hi=d2c(self~at("F"n),8); khi=self~at("K.F"n)~reverse
  if self~at("VSXLOW")%(2**n)//2=1 then return .array~of(hi||d2c(self~at("VSL."n),8),khi||self~at("K.VSL."n)~reverse)
  return .array~of(hi||copies("00"x,8),khi"00000000")
::method vsrPut
  use arg n,bytes,k
  if n>=32 then do; self~put("V"n-32,c2d(bytes),k~reverse); return; end
  self~put("F"n,c2d(bytes~left(8)),k~left(8)~reverse)      /* clears the bit of VSXLOW */
  low=k~right(8)~reverse
  if low=="00000000" then return
  self~set("VSL."n,c2d(bytes~right(8))); self~set("K.VSL."n,low)
  self~set("VSXLOW",self~at("VSXLOW")+2**n)
::method vsrHigh private                   /* a doubleword (0 the high one) into one of the registers XA XB XC */
  use arg temp,n,half=0
  v=self~vsrGet(n)
  self~set(temp,c2d(v[1]~substr(half*8+1,8))); self~set("K."temp,v[2]~substr(half*8+1,8)~reverse)
::method vsrResult private                 /* XT becomes the high doubleword of VSR n; known: which of its bytes, highest first */
  use arg n,keep="11111111"
  k=self~at("K.XT")~reverse
  do i=1 to 8; if keep~subchar(i)=="0" then k=k~overlay("0",i); end
  self~vsrPut(n,d2c(self~at("XT"),8)||copies("00"x,8),k"00000000")
::method vsxAddress private
  use arg d
  return (self~base(d)+self~need(d["RB"]," as an index"))//18446744073709551616
::method vsxBoth private                   /* marks of a result made bit by bit from two or three: known where all are */
  use arg a,b,c=""
  k=""
  do i=1 to 16
    good=(a~subchar(i)=="1" & b~subchar(i)=="1")
    if c\=="" then good=(good & c~subchar(i)=="1")
    k=k||good
  end
  return k
::method op_vsx
  use arg d
  m=d["vsx"]
  select
    /* ---- loads and stores: in a big-endian machine all four move 16 bytes as they stand ---- */
    when m=="LXVW4X" | m=="LXVD2X" then do
      a=self~vsxAddress(d); b=self~memory~read(a,16); self~vsrPut(d["XT"],b,self~memory~known)
    end
    when m=="STXVW4X" | m=="STXVD2X" then do
      a=self~vsxAddress(d); v=self~vsrGet(d["XT"]); self~memory~write(a,v[1],v[2])
    end
    /* ---- one word of the high doubleword, from and to memory; the low doubleword of a loaded register is undefined ---- */
    when m=="LXSIWZX" | m=="LXSIWAX" then do
      a=self~vsxAddress(d); w=self~memory~read(a,4); kw=self~memory~known
      if m=="LXSIWAX" & w~left(1)>="80"x then b="FFFFFFFF"x||w; else b="00000000"x||w
      if m=="LXSIWAX" then k=copies(kw~left(1),4)kw; else k="1111"kw
      self~vsrPut(d["XT"],b||copies("00"x,8),k"00000000")
    end
    when m=="STXSIWX" then do
      a=self~vsxAddress(d); v=self~vsrGet(d["XT"]); self~memory~write(a,v[1]~substr(5,4),v[2]~substr(5,4))
    end
    /* ---- moves to and from the general registers ---- */
    when m=="MTVSRD" | m=="MTVSRWA" | m=="MTVSRWZ" then do
      v=self~copy(d["RA"]); k=self~kx~reverse
      b=d2c(v,8)
      if m\=="MTVSRD" then do
        w=b~right(4); kw=k~right(4)
        if m=="MTVSRWA" & w~left(1)>="80"x then do; b="FFFFFFFF"x||w; end
        else b="00000000"x||w
        if m=="MTVSRWA" then k=copies(kw~left(1),4)kw; else k="1111"kw
      end
      self~vsrPut(d["XT"],b||copies("00"x,8),k"00000000")
    end
    when m=="MFVSRD" | m=="MFVSRWZ" then do
      v=self~vsrGet(d["XT"]); b=v[1]~left(8); k=v[2]~left(8)
      if m=="MFVSRWZ" then do; b="00000000"x||b~right(4); k="1111"k~right(4); end
      self~put(d["RA"],c2d(b),k~reverse)
    end
    /* ---- the registers as 128 bits ---- */
    when m=="XXLOR" | m=="XXLXOR" then do
      a=self~vsrGet(d["XA"]); b=self~vsrGet(d["XB"])
      if m=="XXLOR" then r=bitor(a[1],b[1]); else r=bitxor(a[1],b[1])
      k=self~vsxBoth(a[2],b[2])
      if m=="XXLXOR" & d["XA"]=d["XB"] then k=copies("1",16)      /* zeros, as compilers write them */
      self~vsrPut(d["XT"],r,k)
    end
    when m=="XXSEL" then do
      a=self~vsrGet(d["XA"]); b=self~vsrGet(d["XB"]); c=self~vsrGet(d["XC"])
      r=bitor(bitand(a[1],bitxor(c[1],copies("FF"x,16))),bitand(b[1],c[1]))
      self~vsrPut(d["XT"],r,self~vsxBoth(a[2],b[2],c[2]))
    end
    when m=="XXPERMDI" then do
      a=self~vsrGet(d["XA"]); b=self~vsrGet(d["XB"]); i=(d["DM"]%2)*8+1; j=(d["DM"]//2)*8+1
      self~vsrPut(d["XT"],a[1]~substr(i,8)||b[1]~substr(j,8),a[2]~substr(i,8)||b[2]~substr(j,8))
    end
    when m=="XXSLDWI" then do
      a=self~vsrGet(d["XA"]); b=self~vsrGet(d["XB"]); i=d["SHW"]*4+1
      self~vsrPut(d["XT"],(a[1]||b[1])~substr(i,16),(a[2]||b[2])~substr(i,16))
    end
    when m=="XXSPLTW" then do
      if d["UIM"]>3 then call fault "INVALID_FORM","XXSPLTW of word" d["UIM"]": a register has four words"
      b=self~vsrGet(d["XB"]); i=d["UIM"]*4+1
      self~vsrPut(d["XT"],copies(b[1]~substr(i,4),4),copies(b[2]~substr(i,4),4))
    end
    /* ---- scalar double and single precision: the arithmetic of the floating-point facility ---- */
    when m=="XSADDDP" then self~vsxArithmetic(d,"FADD",d["XA"],d["XB"],.nil)
    when m=="XSSUBDP" then self~vsxArithmetic(d,"FSUB",d["XA"],d["XB"],.nil)
    when m=="XSMULDP" then self~vsxArithmetic(d,"FMUL",d["XA"],.nil,d["XB"])
    when m=="XSDIVDP" then self~vsxArithmetic(d,"FDIV",d["XA"],d["XB"],.nil)
    when m=="XSMADDADP" then self~vsxArithmetic(d,"FMADD",d["XA"],d["XT"],d["XB"])
    when m=="XSADDSP" then self~vsxArithmetic(d,"FADDS",d["XA"],d["XB"],.nil)
    when m=="XSRSP" then self~vsxArithmetic(d,"FRSP",.nil,d["XB"],.nil)
    when m=="XSCVSXDDP" then self~vsxArithmetic(d,"FCFID",.nil,d["XB"],.nil)
    when m=="XSCVUXDDP" then self~vsxArithmetic(d,"FCFIDU",.nil,d["XB"],.nil)
    when m=="XSCVDPSXDS" then self~vsxArithmetic(d,"FCTIDZ",.nil,d["XB"],.nil)
    when m=="XSCVDPSXWS" then self~vsxArithmetic(d,"FCTIWZ",.nil,d["XB"],.nil,"00001111")
    when m=="XSCVDPUXWS" then self~vsxArithmetic(d,"FCTIWUZ",.nil,d["XB"],.nil,"00001111")
    when m=="XSNEGDP" then do
      b=self~vsrGet(d["XB"]); h=b[1]~left(8)
      self~vsrPut(d["XT"],bitxor(h~left(1),"80"x)||h~substr(2)||copies("00"x,8),b[2]~left(8)"00000000")
    end
    when m=="XSCMPUDP" then do
      self~vsrHigh("XA",d["XA"]); self~vsrHigh("XB",d["XB"])
      e=.directory~new; e["fop"]="FCMPU"; e["FRA"]="XA"; e["FRB"]="XB"; e["BF"]=d["BF"]; e["Rc"]=0
      self~op_float(e)
    end
    /* ---- the one vector form: the words 0 and 2, signed, each to a double, exactly ---- */
    when m=="XVCVSXWDP" then do
      b=self~vsrGet(d["XB"]); r=""; k=""
      f=self~floatUnit
      do i over .array~of(1,9)
        if b[2]~substr(i,4)=="1111" then do
          v=c2d(b[1]~substr(i,4)); if v>=2147483648 then v=v+18446744069414584320
          r=r||d2c(f~fromInteger(v,0)~bits,8); k=k"11111111"
        end
        else do; r=r||copies("00"x,8); k=k"00000000"; end
      end
      self~vsrPut(d["XT"],r,k)
    end
    otherwise call fault "NOT_MODELLED","the VSX instruction" m
  end
::method vsxArithmetic private             /* base: the floating-point instruction that computes the same; a, b, c: VSR numbers or .nil */
  use arg d,base,a,b,c,keep="11111111"
  e=.directory~new; e["fop"]=base; e["Rc"]=0; e["FRT"]="XT"
  if a\==.nil then do; self~vsrHigh("XA",a); e["FRA"]="XA"; end
  if b\==.nil then do; self~vsrHigh("XB",b); e["FRB"]="XB"; end
  if c\==.nil then do; self~vsrHigh("XC",c); e["FRC"]="XC"; end
  self~set("XT",0); self~set("K.XT","00000000")
  self~op_float(e)
  self~vsrResult(d["XT"],keep)
