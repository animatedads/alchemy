/* Ppc64VectorFloat.cls - floating point in the vector registers of the ppc64 chip: four singles in V0 to V31.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026, in the chat that wrote the floating-point facility.
 * Source: Power ISA Version 3.0 B, Book I chapter 6 (6.10, the floating-point instructions that ISA 2.03 has).
 *
 * The arithmetic is PowerFloat's (src/Ppc64Float.cls): exact, then rounded once.  What differs from the scalar facility:
 * - Always round to nearest.  No bit of FPSCR is read or written, and nothing traps: an operation that is not valid gives a
 *   quiet NaN, a division of the range gives infinity.
 * - NJ of VSCR.  With NJ 1 (as Linux starts a process) a denormalized operand is taken as a zero of its sign, and a result
 *   that would be denormalized is a zero of its sign.  With NJ 0 it is the arithmetic of IEEE with denormalized numbers.
 * - VCTSXS and VCTUXS saturate and then set SAT of VSCR.  A NaN gives 0 and does not set SAT.
 * - The estimates VREFP VRSQRTEFP VEXPTEFP VLOGEFP are refused by name in isa/ppc64.isa: the book bounds their error and
 *   leaves the bits to each processor.
 * What is not known: an element is known when every byte it was made from is known, as in Ppc64Vector.cls.  NJ must be known.
 * A register is read as Ppc64Vector.cls reads it (copy, kx) and written with its vgive; SAT is set with its vsat. */
::options digits 45
::class Ppc64VectorFloatOps mixinclass Object public
::constant module_version "0.1-dev73"
::constant module_lastChanged "2026-12-31"
::constant VFLOATS "VADDFP VSUBFP VMADDFP VNMSUBFP VMAXFP VMINFP VCMPEQFP VCMPGEFP VCMPGTFP VCMPBFP VCFSX VCFUX VCTSXS VCTUXS VRFIN VRFIZ VRFIP VRFIM"
::method isVectorFloat
  use arg m
  return wordpos(m,self~VFLOATS)>0
::method vfTake private                    /* the 16 bytes of a register, highest first, and their marks the same way: (bytes, marks) */
  use arg name
  v=self~copy(name)
  return .array~of(d2c(v,16),self~kx~reverse)
::method vfSingle private                  /* the word of a single -> PowerFloat's bits; with NJ a denormalized number is a zero */
  use arg f,w,nj
  if nj then if w%8388608//256=0 then w=w%2147483648*2147483648
  return f~fromSingleWord(w)
/* A result of PowerFloat -> the word of the single.  With NJ a result that is denormalized, or that was below the range before
   it was rounded up to the smallest normal number (PowerFloat says UX then), is a zero of its sign. */
::method vfWord private
  use arg f,r,nj
  w=f~toSingleWord(r~bits)
  if w==.nil then call fault "INTERNAL_ERROR","a vector floating-point result that no single holds:" d2x(r~bits)
  if nj then if w%8388608//256=0 | r~raised~pos("UX")>0 then w=w%2147483648*2147483648
  return w
::method vfNumber private                  /* a single that is no NaN as a number that orders as the value does; -0 equals +0 */
  use arg w
  if w>=2147483648 then return -(w-2147483648)
  return w
::method op_vectorFloat
  use arg d
  m=d["vop"]; t=d["VRT"]; f=self~floatUnit
  vscr=self~at("VSCR"); if self~at("K.VSCR")~subchar(3)\=="1" then self~uninitialised("NJ of VSCR, which says how" m "takes denormalized numbers")      /* SAT, in the lowest byte, may be not known (dev71) */
  nj=(vscr%65536//2=1)
  x=self~vfTake(d["VRB"]); b=x[1]; kb=x[2]; a=b; ka=kb; c=b; kc=kb
  if d["VRA"]\==.nil then do; x=self~vfTake(d["VRA"]); a=x[1]; ka=x[2]; end
  if d["VRC"]\==.nil then do; x=self~vfTake(d["VRC"]); c=x[1]; kc=x[2]; end
  r=""; k=""; all=1; none=1; sat=0; uim=d["UIM"]
  do i=1 to 16 by 4
    wa=c2d(a~substr(i,4)); wb=c2d(b~substr(i,4)); wc=c2d(c~substr(i,4))
    known=((ka~substr(i,4)||kb~substr(i,4)||kc~substr(i,4))~pos("0")=0)
    if nj & m\=="VCFSX" & m\=="VCFUX" then do      /* a denormalized operand is a zero of its sign (the operand of VCFSX and VCFUX is a whole number) */
      if wa%8388608//256=0 then wa=wa%2147483648*2147483648
      if wb%8388608//256=0 then wb=wb%2147483648*2147483648
      if wc%8388608//256=0 then wc=wc%2147483648*2147483648
    end
    nanA=(wa//2147483648>2139095040); nanB=(wb//2147483648>2139095040)
    select
      when m=="VADDFP" then z=self~vfWord(f,f~add(f~fromSingleWord(wa),f~fromSingleWord(wb),0,.true),nj)
      when m=="VSUBFP" then z=self~vfWord(f,f~add(f~fromSingleWord(wa),f~fromSingleWord(wb),0,.true,.true),nj)
      when m=="VMADDFP" then z=self~vfWord(f,f~multiplyAdd(f~fromSingleWord(wa),f~fromSingleWord(wc),f~fromSingleWord(wb),0,.true),nj)
      when m=="VNMSUBFP" then z=self~vfWord(f,f~multiplyAdd(f~fromSingleWord(wa),f~fromSingleWord(wc),f~fromSingleWord(wb),0,.true,.true,.true),nj)
      when m=="VMAXFP" | m=="VMINFP" then do
        select
          when nanA then z=wa
          when nanB then z=wb
          otherwise do
            va=self~vfNumber(wa); vb=self~vfNumber(wb); first=(va>vb)
            if va=vb then first=(wa<2147483648)            /* +0 is above -0 */
            if m=="VMINFP" then first=\first
            if va=vb then if wa=wb then first=1
            if first then z=wa; else z=wb
          end
        end
        if nanA | nanB then if z%4194304//2=0 then z=z+4194304      /* the NaN that goes on is quiet */
      end
      when m~left(4)=="VCMP" then do
        if nanA | nanB then do; yes=0; z=0; if m=="VCMPBFP" then z=3221225472; end
        else do
          va=self~vfNumber(wa); vb=self~vfNumber(wb)
          select case m
            when "VCMPEQFP" then yes=(va=vb)
            when "VCMPGEFP" then yes=(va>=vb)
            when "VCMPGTFP" then yes=(va>vb)
            otherwise do; z=(va>vb)*2147483648+(va<-vb)*1073741824; yes=(z=0); end      /* bounds: bit 0 above b, bit 1 below -b */
          end
          if m\=="VCMPBFP" then z=yes*4294967295
        end
        if m=="VCMPBFP" then do; if \yes then all=0; end
        else do; if yes then none=0; else all=0; end
      end
      when m=="VCFSX" | m=="VCFUX" then do     /* the whole number, rounded to a single, then its exponent less UIM: no bit is lost by that */
        v=wb; if m=="VCFSX" then if wb>=2147483648 then v=18446744073709551616-(4294967296-wb)
        z=f~toSingleWord(f~fromInteger(v,0,.true,(m=="VCFUX"))~bits)
        if z//2147483648\=0 then z=z-uim*8388608
      end
      when m=="VCTSXS" | m=="VCTUXS" then do   /* times 2**UIM, cut toward zero, kept in the range */
        s=(wb>=2147483648); e=wb%8388608//256; fr=wb//8388608; v=0; huge=0
        select
          when e=255 then do; if fr=0 then huge=1; end      /* infinite: out of range; a NaN: 0, and no SAT */
          when e=0 then nop                                 /* zero, or denormalized: less than one */
          otherwise do
            sh=e-150+uim
            if sh>=0 then v=(fr+8388608)*2**sh; else if sh>-25 then v=(fr+8388608)%2**(-sh)
          end
        end
        if m=="VCTSXS" then do
          top=2147483647+s
          if huge | v>top then do; v=top; sat=1; end
          if s then z=(4294967296-v)//4294967296; else z=v
        end
        else do
          if s then do; if huge | v>0 then sat=1; z=0; end
          else do; z=v; if huge | v>4294967295 then do; z=4294967295; sat=1; end; end
        end
      end
      otherwise do                             /* VRFIN VRFIZ VRFIP VRFIM: to a whole number that stays a single */
        mode=wordpos(m,"VRFIN VRFIZ VRFIP VRFIM")-1
        z=self~vfWord(f,f~toWhole(f~fromSingleWord(wb),mode),nj)
      end
    end
    r=r||d2c(z,4); k=k||copies(known,4)
  end
  self~vgive(t,r,k)
  if m=="VCTSXS" | m=="VCTUXS" then self~vsat(sat,(k~pos("0")=0))      /* SAT as Ppc64Vector.cls keeps it: not known when an element is not */
  if d["Rc"]==1 then do                      /* CR6.  A compare: every element true, -, no element true, -.  Bounds: -, -, every element in bounds, - */
    select
      when k~pos("0")>0 then self~crSet(24,4,0,"0000")
      when m=="VCMPBFP" then self~crSet(24,4,all*2)
      otherwise self~crSet(24,4,all*8+none*2)
    end
  end
::requires "AsmMachineCore.cls"
::requires "Ppc64Float.cls"
