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
::constant module_version "0.1-dev84"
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
/* The short way (by Claude (Sonnet 5.6), the PATCH chat).  The exact arithmetic of PowerFloat costs far more than the dispatch, so
   the usual operands are worked out here on whole numbers, and the answer is the one of op_vectorFloat (test_ppc_vfloat_quick.rex
   compares).  35: a plan for quick of Ppc64.cls; p[3] the decoded instruction, p[4] the marks of its sources, p[5] which of VFLOATS. */
::method vfPlan
  use arg d,nx
  code=wordpos(d["vop"],self~VFLOATS); if code=0 then return 0
  keys=.array~new
  do f over .array~of("VRA","VRB","VRC"); if d[f]\==.nil then keys~append("K."d[f]); end
  return .array~of(35,nx,d,keys,code,d["VRT"],"K."d["VRT"],d["VRA"],d["VRB"],d["VRC"])
::method vfRound private                   /* sign, a whole number above 0, the exponent of its last bit -> the word of the single, or -1: below or above the normal range */
  use arg s,v,x
  h=d2x(v); n=length(h)*4-4+word("1 2 2 3 3 3 3 4 4 4 4 4 4 4 4",x2d(left(h,1)))
  if x+n-1<-126 then return -1             /* below the range before rounding: op_vectorFloat says what is left of it */
  if n>24 then do
    unit=2**(n-24); q=v%unit; r=v//unit; half=unit%2
    if r>half | (r=half & q//2=1) then q=q+1
    x=x+n-24; if q=16777216 then do; q=8388608; x=x+1; end
  end
  else do; q=v*2**(24-n); x=x-(24-n); end
  e=x+150; if e>=255 then return -1
  return s*2147483648+e*8388608+q-8388608
/* -> the result as 16 bytes, or .nil: an operand or a result is not of the usual kind (a NaN, an infinity, a denormalized number
   that counts, a result outside the normal numbers, exponents more than 100 apart), and op_vectorFloat does the whole instruction.
   satNow is left in the second element, "every element" and "no element" of a compare in the third and fourth. */
::method vfFast
  use arg p,st,nj
  code=p[5]; d=p[3]
  b=d2c(st[p[9]],16); a=b; c=b
  if p[8]\==.nil then a=d2c(st[p[8]],16)
  if p[10]\==.nil then c=d2c(st[p[10]],16)
  r=""; sat=0; all=1; none=1; uim=d["UIM"]
  flush=(nj & code\=11 & code\=12)
  do i=1 to 16 by 4
    wa=c2d(substr(a,i,4)); wb=c2d(substr(b,i,4)); wc=c2d(substr(c,i,4))
    ea=wa%8388608//256; eb=wb%8388608//256; ec=wc%8388608//256
    if flush then do
      if ea=0 then wa=wa%2147483648*2147483648
      if eb=0 then wb=wb%2147483648*2147483648
      if ec=0 then wc=wc%2147483648*2147483648
    end
    select
      when code<=4 then do                 /* 1 VADDFP, 2 VSUBFP: a and b.  3 VMADDFP: a*c+b.  4 VNMSUBFP: -(a*c-b) */
        if ea=255 | eb=255 then return .nil
        if ea=0 then if wa//8388608\=0 then return .nil
        if eb=0 then if wb//8388608\=0 then return .nil
        sa=wa%2147483648; sb=wb%2147483648
        ma=0; if ea>0 then ma=wa//8388608+8388608
        mb=0; if eb>0 then mb=wb//8388608+8388608
        xa=ea-150; xb=eb-150
        if code>2 then do
          if ec=255 then return .nil
          if ec=0 then if wc//8388608\=0 then return .nil
          mc=0; if ec>0 then mc=wc//8388608+8388608
          sa=(sa+wc%2147483648)//2; ma=ma*mc; xa=xa+ec-150
        end
        if code=2 | code=4 then sb=1-sb
        if ma=0 & mb=0 then do; s=(sa=1 & sb=1); v=0; x=0; end
        else do
          if ma=0 then xa=xb; if mb=0 then xb=xa
          if xa-xb>100 | xb-xa>100 then return .nil
          x=min(xa,xb); if sa then va=-ma*2**(xa-x); else va=ma*2**(xa-x); if sb then v=va-mb*2**(xb-x); else v=va+mb*2**(xb-x)
          s=(v<0); v=abs(v)
        end
        if v=0 then z=s*2147483648
        else do; z=self~vfRound(s,v,x); if z<0 then return .nil; end
        if code=4 then if z>=2147483648 then z=z-2147483648; else z=z+2147483648
      end
      when code<=10 then do                /* 5 VMAXFP, 6 VMINFP, 7 to 10 the compares */
        na=(wa//2147483648>2139095040); nb=(wb//2147483648>2139095040)
        if wa>=2147483648 then va=2147483648-wa; else va=wa
        if wb>=2147483648 then vb=2147483648-wb; else vb=wb
        if code<=6 then do
          if na | nb then return .nil
          first=(va>vb); if va=vb then first=(wa<2147483648)
          if code=6 then first=\first
          if va=vb & wa=wb then first=1
          if first then z=wa; else z=wb
        end
        else if code=10 then do            /* VCMPBFP */
          if na | nb then z=3221225472; else z=(va>vb)*2147483648+(va<-vb)*1073741824
          if z\=0 then all=0
        end
        else do
          if na | nb then yes=0
          else if code=7 then yes=(va=vb); else if code=8 then yes=(va>=vb); else yes=(va>vb)
          z=yes*4294967295; if yes then none=0; else all=0
        end
      end
      when code<=12 then do                /* 11 VCFSX, 12 VCFUX */
        s=(code=11 & wb>=2147483648); v=wb; if s then v=4294967296-wb
        z=0; if v>0 then z=self~vfRound(s,v,0)-uim*8388608
      end
      when code<=14 then do                /* 13 VCTSXS, 14 VCTUXS */
        s=(wb>=2147483648); v=0; huge=0
        if eb=255 then do; if wb//8388608=0 then huge=1; end
        else if eb>0 then do
          sh=eb-150+uim
          if sh>=0 then v=(wb//8388608+8388608)*2**sh; else if sh>-25 then v=(wb//8388608+8388608)%2**(-sh)
        end
        if code=13 then do
          top=2147483647+s
          if huge | v>top then do; v=top; sat=1; end
          if s then z=(4294967296-v)//4294967296; else z=v
        end
        else if s then do; if huge | v>0 then sat=1; z=0; end
        else do; z=v; if huge | v>4294967295 then do; z=4294967295; sat=1; end; end
      end
      otherwise do                         /* 15 VRFIN, 16 VRFIZ, 17 VRFIP, 18 VRFIM */
        if eb=255 then return .nil
        z=wb
        if eb=0 then do; if wb//8388608\=0 then return .nil; end
        else if eb<150 then do
          s=wb%2147483648; m=wb//8388608+8388608; sh=150-eb
          if sh>25 then do; q=0; rest=m; half=m+1; end
          else do; unit=2**sh; q=m%unit; rest=m//unit; half=unit%2; end
          select case code
            when 15 then if rest>half | (rest=half & q//2=1) then q=q+1
            when 16 then nop
            when 17 then if rest>0 & s=0 then q=q+1
            otherwise if rest>0 & s=1 then q=q+1
          end
          if q=0 then z=s*2147483648; else z=self~vfRound(s,q,0)
        end
      end
    end
    r=r||d2c(z,4)
  end
  return .array~of(r,sat,all,none)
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
