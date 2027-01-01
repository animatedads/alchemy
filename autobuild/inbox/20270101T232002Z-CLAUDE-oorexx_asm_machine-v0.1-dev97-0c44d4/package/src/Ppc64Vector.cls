/* Ppc64Vector.cls - the vector facility of the ppc64 chip, as far as compilers use it for whole numbers and bytes.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 30 December 2026.
 * Source: Power ISA Version 3.0 B, Book I chapter 6 (the instructions that ISA 2.03 already had, without saturation, sums
 * across a register, pixels and floating point: those are refused by name in isa/ppc64.isa).
 * Asked for by the AS/400 platform (REQ-00017261): a C library built with the vector unit uses them in its start.
 *
 * A vector register V0 to V31 has 16 bytes; byte 0 is its highest, element 0 its leftmost.  The chip keeps it as one
 * number and its marks low byte first; here the bytes are taken as a string, highest first, and the marks the same way.
 * What is not known: an instruction that only moves bytes (logic, merge, splat, permute, select, shift by octets) keeps the
 * mark of each byte; an instruction that computes gives an element that is not known when a byte it was made from is not.
 * Nothing is refused for that: what a later instruction does with such bytes is its own rule, as for every register.
 * VXOR and VANDC of a register with itself give zeros that are known, as compilers write them.
 * VSCR is a register of 32 bits with two bits that mean something: NJ, and SAT, which an instruction that saturates sets and
 * which then stays (dev71).  When such an instruction works on bytes that are not known, SAT is not known afterwards. */
::options digits 45
::class Ppc64VectorOps mixinclass Object public
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
::constant VKINDS "VADDUBM:add:1 VSUBUBM:sub:1 VMAXUB:maxu:1 VMAXSB:maxs:1 VMINUB:minu:1 VMINSB:mins:1 VAVGUB:avgu:1 VAVGSB:avgs:1 VRLB:rl:1 VSLB:sl:1 VSRB:sr:1 VSRAB:sra:1 VMRGHB:mrgh:1 VMRGLB:mrgl:1 VCMPEQUB:eq:1 VCMPGTUB:gtu:1 VCMPGTSB:gts:1 VADDUHM:add:2 VSUBUHM:sub:2 VMAXUH:maxu:2 VMAXSH:maxs:2 VMINUH:minu:2 VMINSH:mins:2 VAVGUH:avgu:2 VAVGSH:avgs:2 VRLH:rl:2 VSLH:sl:2 VSRH:sr:2 VSRAH:sra:2 VMRGHH:mrgh:2 VMRGLH:mrgl:2 VCMPEQUH:eq:2 VCMPGTUH:gtu:2 VCMPGTSH:gts:2 VADDUWM:add:4 VSUBUWM:sub:4 VMAXUW:maxu:4 VMAXSW:maxs:4 VMINUW:minu:4 VMINSW:mins:4 VMULUWM:mulw:4 VAVGUW:avgu:4 VAVGSW:avgs:4 VRLW:rl:4 VSLW:sl:4 VSRW:sr:4 VSRAW:sra:4 VMRGHW:mrgh:4 VMRGLW:mrgl:4 VCMPEQUW:eq:4 VCMPGTUW:gtu:4 VCMPGTSW:gts:4 VMULOUB:mulou:1 VMULOSB:mulos:1 VMULEUB:muleu:1 VMULESB:mules:1 VMULOUH:mulou:2 VMULOSH:mulos:2 VMULEUH:muleu:2 VMULESH:mules:2 VAND:logic:1 VANDC:logic:1 VOR:logic:1 VXOR:logic:1 VNOR:logic:1 VSL:whole:1 VSR:whole:1 VSLO:whole:1 VSRO:whole:1 VPKUHUM:whole:1 VPKUWUM:whole:1 VSEL:three:1 VPERM:three:1 VMSUMUBM:three:1 VMSUMUHM:three:1 VMLADDUHM:three:1 VSLDOI:whole:1 VSPLTB:splat:1 VSPLTISB:splati:1 VSPLTH:splat:2 VSPLTISH:splati:2 VSPLTW:splat:4 VSPLTISW:splati:4 VUPKHSB:upkh:1 VUPKHSH:upkh:2 VUPKLSB:upkl:1 VUPKLSH:upkl:2 MFVSCR:vscr:1 MTVSCR:vscr:1 LVSL:lvs:1 LVSR:lvs:1 LVEBX:lve:1 LVEHX:lve:2 LVEWX:lve:4 LVXL:lvx:1 STVEBX:stve:1 STVEHX:stve:2 STVEWX:stve:4 STVXL:stvx:1 VADDUBS:addus:1 VADDSBS:addss:1 VSUBUBS:subus:1 VSUBSBS:subss:1 VADDUHS:addus:2 VADDSHS:addss:2 VSUBUHS:subus:2 VSUBSHS:subss:2 VADDUWS:addus:4 VADDSWS:addss:4 VSUBUWS:subus:4 VSUBSWS:subss:4 VADDCUW:addc:4 VSUBCUW:subc:4 VPKUHUS:pack:1 VPKUWUS:pack:1 VPKSHUS:pack:1 VPKSWUS:pack:1 VPKSHSS:pack:1 VPKSWSS:pack:1 VPKPX:pack:1 VSUM4UBS:sum:1 VSUM4SBS:sum:1 VSUM4SHS:sum:1 VSUM2SWS:sum:1 VSUMSWS:sum:1 VUPKHPX:px:1 VUPKLPX:px:1 VMHADDSHS:three:1 VMHRADDSHS:three:1 VMSUMMBM:three:1 VMSUMUHS:three:1 VMSUMSHM:three:1 VMSUMSHS:three:1"
::method isVector
  expose vtable
  use arg m
  if \var("vtable") then do
    vtable=.directory~new
    do w over self~VKINDS~makearray(" "); parse var w n ":" op ":" size; vtable[n]=.array~of(op,size); end
  end
  return vtable[m]\==.nil
::method vtake private                     /* the bytes of a register, highest first; its marks the same way in vk */
  expose vk
  use arg name
  v=self~copy(name); vk=self~kx~reverse
  return d2c(v,16)
::method vgive private
  use arg name,bytes,k=""
  if k=="" then k=copies("1",16)
  self~put(name,c2d(bytes),k~reverse)
/* The short way (dev72).  -> a plan for quick of Ppc64.cls, or 0: the general way does it.
 * 31: an instruction on registers alone.  With every byte of its registers known nothing in op_vector can be refused, so quick
 *     calls it inside a burst.  Left out: VSL and VSR (refused when the counts differ), a splat that names no element, MFVSCR and MTVSCR.
 * 32, 33: LVX and STVX (LVXL, STVXL).  34: LVSL, LVSR.  The loads and stores of one element go the general way. */
::method vectorPlan
  expose vtable
  use arg d,nx
  m=d["name"]; if \self~isVector(m) then e=.array~of(m~lower,1); else e=vtable[m]       /* LVX and STVX have methods of their own in Ppc64.cls (dev64) */
  op=e[1]
  select case op
    when "lvx","stvx","lvs" then do
      ra=d["RA"]; kra="K."ra; if ra=="R0" then do; ra=.nil; kra=.nil; end
      reg=d["VRT"]; if op=="stvx" then reg=d["VRS"]
      return .array~of(32+wordpos(op,"lvx stvx lvs")-1,nx,reg,"K."reg,ra,kra,d["RB"],"K."d["RB"],(m=="LVSR"))
    end
    when "vscr","lve","stve" then return 0
    otherwise nop
  end
  if m=="VSL" | m=="VSR" | m=="VMULUWM" then return 0      /* VMULUWM: the general way only */
  if op=="splat" then if d["UIM"]>=16/e[2] then return 0
  keys=.array~new
  do f over .array~of("VRA","VRB","VRC"); if d[f]\==.nil then keys~append("K."d[f]); end
  p=.array~of(31,nx,d,keys,0,d["VRT"],"K."d["VRT"],d["VRA"],d["VRB"],d["VRC"])
  /* p[5]: how vectorFast works it out with every byte known, or 0: op_vector does.  p[11] and after: what was worked out here, once. */
  n=e[2]; all=xrange("00"x,"1F"x)
  select case op
    when "logic" then do
      p[5]=wordpos(m,"VAND VANDC VOR VXOR VNOR")
      if d["VRA"]==d["VRB"] then if m=="VXOR" | m=="VANDC" then do; p[5]=11; p[11]=0; p[4]=.array~new; end      /* zero, whatever the register holds */
    end
    when "add","sub" then do
      p[5]=8+(op=="sub"); p[11]=copies("7F"x||copies("FF"x,n-1),16/n); p[12]=copies("80"x||copies("00"x,n-1),16/n); p[13]=c2d(copies(copies("00"x,n-1)||"01"x,16/n))
    end
    when "maxu","minu","maxs","mins","gtu","gts","eq" then if d["Rc"]\==1 then do      /* dev74: elements are compared as strings of bytes; a signed one with its top bit turned */
      p[5]=12; p[11]=wordpos(op,"maxu minu gtu eq maxs mins gts"); p[12]=n; p[13]=copies("80"x||copies("00"x,n-1),16/n); p[14]=copies("FF"x,n); p[15]=copies("00"x,n)
    end
    when "avgu","avgs","sl","sr","sra","rl" then do      /* dev74: element by element, as numbers, in a loop of its own for each */
      p[5]=13; p[11]=wordpos(op,"avgu avgs sl sr sra rl"); p[12]=n
    end
    when "addus","subus","addss","subss" then do      /* dev75: the sum modulo, then the elements that left the range are set to its end */
      p[5]=14; p[11]=wordpos(op,"addus subus addss subss"); p[12]=copies("7F"x||copies("FF"x,n-1),16/n); p[13]=copies("80"x||copies("00"x,n-1),16/n); p[14]=c2d(copies(copies("00"x,n-1)||"01"x,16/n)); p[15]=n
    end
    when "pack" then if m\=="VPKPX" then do      /* dev77: a pack that saturates; the elements are judged as strings of bytes */
      w=2; if m~substr(5,1)=="W" then w=4
      p[5]=15; p[11]=wordpos(m~substr(4,1)||m~substr(6,1),"UU SU SS"); p[12]=w
    end
    when "sum" then do; p[5]=16; p[11]=wordpos(m,"VSUM4UBS VSUM4SBS VSUM4SHS VSUM2SWS VSUMSWS"); end      /* dev77: a sum across a part of the register */
    when "splati" then do; v=d["SIM"]; if v<0 then v=v+256**n; p[5]=11; p[11]=c2d(copies(d2c(v,n),16/n)); end
    when "splat" then do; p[5]=10; p[8]=d["VRB"]; p[11]=copies(all~substr(d["UIM"]*n+1,n),16/n); end
    when "mrgh","mrgl" then do
      t=""; from=1; if op=="mrgl" then from=9
      do i=from to from+7 by n; t=t||all~substr(i,n)||all~substr(16+i,n); end
      p[5]=10; p[11]=t
    end
    otherwise select case m
      when "VPERM" then p[5]=6
      when "VSEL" then p[5]=7
      when "VSLDOI" then do; p[5]=10; p[11]=all~substr(d["SHB"]+1,16); end
      when "VPKUHUM" then do; t=""; do i=2 to 32 by 2; t=t||all~substr(i,1); end; p[5]=10; p[11]=t; end
      when "VPKUWUM" then do; t=""; do i=3 to 32 by 4; t=t||all~substr(i,2); end; p[5]=10; p[11]=t; end
      otherwise nop
    end
  end
  return p
/* The result of a usual instruction as a number, from registers whose bytes are all known.  A fixed order of bytes (merge, splat,
 * VSLDOI, a pack modulo) and VPERM are one TRANSLATE; an addition modulo is one addition of the registers without their top
 * bits, which are put back after it, so no carry goes from one element to the next.
 * dev74: minimum, maximum and a compare without a dot take the elements as strings of bytes (code 12); the averages are one
 * subtraction, and a shift or rotate of every element by the same count is done on the whole register (code 13).
 * dev75: an addition or subtraction that saturates is the sum modulo with the elements that left the range set to its end
 * (code 14); quick calls vectorSaturated behind the register, so SAT is written where op_vector writes it.
 * dev77: the packs that saturate (code 15) and the sums across a register (code 16), with SAT in the same way.
 * The multiplies, the multiply-sums, the pixel forms and a compare with a dot still call op_vector. */
::method wordKept private                  /* a signed sum as the four bytes of a word, kept in its range; satNow says when it was not */
  expose satNow
  use arg t
  if t>2147483647 then do; satNow=.true; return "7FFFFFFF"x; end
  if t<-2147483648 then do; satNow=.true; return "80000000"x; end
  if t<0 then t=t+4294967296
  return d2c(t,4)
::method vectorSaturated                   /* after a saturating instruction of vectorFast: SAT, as op_vector gives it to vsat behind the register */
  expose satNow
  self~vsat(satNow,.true)
::method vectorFast
  expose satNow
  use arg p,st
  select case p[5]
    when 11 then return p[11]
    when 10 then return c2d(translate(p[11],d2c(st[p[8]],16)||d2c(st[p[9]],16),xrange("00"x,"1F"x)))
    when 6 then return c2d(translate(bitand(d2c(st[p[10]],16),"1F1F1F1F1F1F1F1F1F1F1F1F1F1F1F1F"x),d2c(st[p[8]],16)||d2c(st[p[9]],16),xrange("00"x,"1F"x)))
    when 8 then do
      a=d2c(st[p[8]],16); b=d2c(st[p[9]],16)
      return c2d(bitxor(d2c(c2d(bitand(a,p[11]))+c2d(bitand(b,p[11])),16),bitand(bitxor(a,b),p[12])))
    end
    when 9 then do                           /* a - b is a + not b + 1 in every element */
      a=d2c(st[p[8]],16); b=bitxor(d2c(st[p[9]],16),"FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"x)
      return c2d(bitxor(d2c(c2d(bitand(a,p[11]))+c2d(bitand(b,p[11]))+p[13],16),bitand(bitxor(a,b),p[12])))
    end
    when 12 then do                          /* minimum, maximum and the compares without a dot */
      a=d2c(st[p[8]],16); b=d2c(st[p[9]],16); n=p[12]; k=p[11]; r=""
      x=a; y=b; if k>4 then do; x=bitxor(a,p[13]); y=bitxor(b,p[13]); k=k-4; end      /* signed: with the top bits turned the order of the bytes is the order of the numbers */
      select case k
        when 1 then do i=1 to 16 by n; if x~substr(i,n)>>y~substr(i,n) then r=r||a~substr(i,n); else r=r||b~substr(i,n); end
        when 2 then do i=1 to 16 by n; if x~substr(i,n)<<y~substr(i,n) then r=r||a~substr(i,n); else r=r||b~substr(i,n); end
        when 3 then do i=1 to 16 by n; if x~substr(i,n)>>y~substr(i,n) then r=r||p[14]; else r=r||p[15]; end
        otherwise do i=1 to 16 by n; if x~substr(i,n)==y~substr(i,n) then r=r||p[14]; else r=r||p[15]; end
      end
      return c2d(r)
    end
    when 13 then do                          /* averages, shifts and rotates */
      a=d2c(st[p[8]],16); b=d2c(st[p[9]],16); n=p[12]; r=""; top=256**n; bits=8*n; k=p[11]
      if k<3 then do                         /* the average rounded up is (a or b) less half of (a xor b), in each element: no borrow leaves an element */
        h=""; if k=2 then do; h=copies("80"x||copies("00"x,n-1),16/n); a=bitxor(a,h); b=bitxor(b,h); end      /* signed: with the top bits turned, and turned back */
        r=d2c(c2d(bitor(a,b))-c2d(bitand(bitxor(a,b),copies(copies("FF"x,n-1)||"FE"x,16/n)))%2,16)
        if k=2 then r=bitxor(r,h)
        return c2d(r)
      end
      if b==copies(b~left(n),16/n) then do   /* every element by the same count, as a compiler shifts: the whole register at once */
        s=c2d(b~left(n))//bits; if s=0 then return st[p[8]]
        select case k
          when 3 then return c2d(bitand(a,copies(d2c(2**(bits-s)-1,n),16/n)))*2**s
          when 4 then return c2d(bitand(d2c(c2d(a)%2**s,16),copies(d2c(2**(bits-s)-1,n),16/n)))
          when 5 then do                     /* the sign fills the bits that the shift left empty */
            low=copies(d2c(2**(bits-s)-1,n),16/n)
            signs=d2c((c2d(bitand(a,copies("80"x||copies("00"x,n-1),16/n)))%2**(bits-1))*(top-1),16)
            return c2d(bitor(bitand(d2c(c2d(a)%2**s,16),low),bitand(signs,bitxor(low,"FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"x))))
          end
          otherwise do
            up=c2d(bitand(a,copies(d2c(2**(bits-s)-1,n),16/n)))*2**s
            return c2d(bitor(d2c(up,16),bitand(d2c(c2d(a)%2**(bits-s),16),copies(d2c(2**s-1,n),16/n))))
          end
        end
      end
      select case k
        when 3 then do i=1 to 16 by n; r=r||d2c((c2d(a~substr(i,n))*2**(c2d(b~substr(i,n))//bits))//top,n); end
        when 4 then do i=1 to 16 by n; r=r||d2c(c2d(a~substr(i,n))%2**(c2d(b~substr(i,n))//bits),n); end
        when 5 then do i=1 to 16 by n
          x=c2d(a~substr(i,n)); s=c2d(b~substr(i,n))//bits
          if x<top/2 then r=r||d2c(x%2**s,n); else r=r||d2c(top-1-(top-1-x)%2**s,n)
        end
        otherwise do i=1 to 16 by n
          x=c2d(a~substr(i,n)); s=c2d(b~substr(i,n))//bits
          r=r||d2c((x*2**s)//top+x%2**(bits-s),n)
        end
      end
      return c2d(r)
    end
    when 14 then do                          /* an addition or subtraction that saturates */
      a=d2c(st[p[8]],16); b=d2c(st[p[9]],16); h=p[13]; ff="FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"x; k=p[11]
      /* the result modulo, as codes 8 and 9 make it */
      if k//2=1 then s=bitxor(d2c(c2d(bitand(a,p[12]))+c2d(bitand(b,p[12])),16),bitand(bitxor(a,b),h))
      else do; y=bitxor(b,ff); s=bitxor(d2c(c2d(bitand(a,p[12]))+c2d(bitand(y,p[12]))+p[14],16),bitand(bitxor(a,y),h)); end
      /* the top bit of an element is 1 in o where that element left the range: a carry, a borrow, or a sign that cannot be */
      select case k
        when 1 then o=bitor(bitand(a,b),bitand(bitor(a,b),bitxor(s,ff)))
        when 2 then o=bitor(bitand(bitxor(a,ff),b),bitand(bitxor(bitxor(a,b),ff),s))
        when 3 then o=bitand(bitxor(bitxor(a,b),ff),bitxor(a,s))
        otherwise o=bitand(bitxor(a,b),bitxor(a,s))
      end
      o=bitand(o,h)
      if o=="00000000000000000000000000000000"x then do; satNow=.false; return c2d(s); end
      satNow=.true
      top=256**p[15]; m=d2c((c2d(o)%(top/2))*(top-1),16)      /* every bit of such an element */
      if k=1 then return c2d(bitor(s,m))                       /* the largest number */
      if k=2 then return c2d(bitand(s,bitxor(m,ff)))           /* zero */
      v=d2c(c2d(p[12])+c2d(bitand(a,h))%(top/2),16)            /* signed: the largest number where a is positive, the smallest where it is negative */
      return c2d(bitor(bitand(s,bitxor(m,ff)),bitand(v,m)))
    end
    when 15 then do                          /* a pack that saturates: every element of VRA then of VRB to half its width */
      x=d2c(st[p[8]],16)||d2c(st[p[9]],16); n=p[12]; h=n/2; z=copies("00"x,h); f=copies("FF"x,h); r=""; satNow=.false
      select case p[11]
        when 1 then do i=1 to 32 by n        /* unsigned to unsigned: the upper half must be zero */
          if x~substr(i,h)==z then r=r||x~substr(i+h,h); else do; r=r||f; satNow=.true; end
        end
        when 2 then do i=1 to 32 by n        /* signed to unsigned: a negative one is zero */
          if x~substr(i,1)>>="80"x then do; r=r||z; satNow=.true; end
          else if x~substr(i,h)==z then r=r||x~substr(i+h,h); else do; r=r||f; satNow=.true; end
        end
        otherwise do i=1 to 32 by n          /* signed to signed: the upper half and the top bit of the lower half must all be the sign */
          u=x~substr(i,h); l=x~substr(i+h,h)
          if u==z & l<<"80"x then r=r||l
          else if u==f & l>>="80"x then r=r||l
          else do; satNow=.true; if u<<"80"x then r=r||"7F"x||copies("FF"x,h-1); else r=r||"80"x||copies("00"x,h-1); end
        end
      end
      return c2d(r)
    end
    when 16 then do                          /* a sum across a part of the register, with a word of VRB, kept in the range */
      a=d2c(st[p[8]],16); b=d2c(st[p[9]],16); r=""; satNow=.false; k=p[11]
      select case k
        when 1 then do i=1 to 16 by 4
          t=c2d(b~substr(i,4))+c2d(a~substr(i,1))+c2d(a~substr(i+1,1))+c2d(a~substr(i+2,1))+c2d(a~substr(i+3,1))
          if t>4294967295 then do; t=4294967295; satNow=.true; end
          r=r||d2c(t,4)
        end
        when 2 then do i=1 to 16 by 4
          t=self~signedOf(b~substr(i,4))+self~signedOf(a~substr(i,1))+self~signedOf(a~substr(i+1,1))+self~signedOf(a~substr(i+2,1))+self~signedOf(a~substr(i+3,1))
          r=r||self~wordKept(t)
        end
        when 3 then do i=1 to 16 by 4
          r=r||self~wordKept(self~signedOf(b~substr(i,4))+self~signedOf(a~substr(i,2))+self~signedOf(a~substr(i+2,2)))
        end
        when 4 then do i=1 to 16 by 8
          r=r||"00000000"x||self~wordKept(self~signedOf(a~substr(i,4))+self~signedOf(a~substr(i+4,4))+self~signedOf(b~substr(i+4,4)))
        end
        otherwise r=copies("00"x,12)||self~wordKept(self~signedOf(b~substr(13,4))+self~signedOf(a~substr(1,4))+self~signedOf(a~substr(5,4))+self~signedOf(a~substr(9,4))+self~signedOf(a~substr(13,4)))
      end
      return c2d(r)
    end
    when 1 then return c2d(bitand(d2c(st[p[8]],16),d2c(st[p[9]],16)))
    when 2 then return c2d(bitand(d2c(st[p[8]],16),bitxor(d2c(st[p[9]],16),"FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"x)))
    when 3 then return c2d(bitor(d2c(st[p[8]],16),d2c(st[p[9]],16)))
    when 4 then return c2d(bitxor(d2c(st[p[8]],16),d2c(st[p[9]],16)))
    when 5 then return c2d(bitxor(bitor(d2c(st[p[8]],16),d2c(st[p[9]],16)),"FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"x))
    otherwise do                             /* 7, VSEL: a bit of VRB where VRC has 1, else of VRA */
      a=d2c(st[p[8]],16); b=d2c(st[p[9]],16); c=d2c(st[p[10]],16)
      return c2d(bitor(bitand(a,bitxor(c,"FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF"x)),bitand(b,c)))
    end
  end
::method op_vector
  expose vtable vk
  use arg d
  m=d["vop"]; t=d["VRT"]; e=vtable[m]; op=e[1]; n=e[2]
  select case op
    when "logic" then do
      if d["VRA"]==d["VRB"] then if m=="VXOR" | m=="VANDC" then do; self~vgive(t,copies("00"x,16)); return; end
      a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; ff=copies("FF"x,16)
      select case m
        when "VAND" then r=bitand(a,b)
        when "VANDC" then r=bitand(a,bitxor(b,ff))
        when "VOR" then r=bitor(a,b)
        when "VXOR" then r=bitxor(a,b)
        otherwise r=bitxor(bitor(a,b),ff)
      end
      self~vgive(t,r,bitand(ka,kb))
    end
    when "mrgh","mrgl" then do
      a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; r=""; k=""; from=1; if op=="mrgl" then from=9
      do i=from to from+7 by n; r=r||a~substr(i,n)||b~substr(i,n); k=k||ka~substr(i,n)||kb~substr(i,n); end
      self~vgive(t,r,k)
    end
    when "mulw" then do                      /* VMULUWM (ISA 2.07): word by word, the low 32 bits of each product */
      a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; r=""; k=""
      do i=1 to 13 by 4
        r=r||d2c((c2d(a~substr(i,4))*c2d(b~substr(i,4)))//4294967296,4)
        k=k||copies(((ka~substr(i,4)||kb~substr(i,4))~pos("0")=0),4)
      end
      self~vgive(t,r,k)
    end
    when "splat" then do
      if d["UIM"]>=16/n then call fault "INVALID_FORM",m "names element" d["UIM"]", and a register has" 16/n "of them","The upper bits of the field must be 0."
      b=self~vtake(d["VRB"]); i=d["UIM"]*n+1
      self~vgive(t,copies(b~substr(i,n),16/n),copies(vk~substr(i,n),16/n))
    end
    when "splati" then do
      v=d["SIM"]; if v<0 then v=v+256**n
      self~vgive(t,copies(d2c(v,n),16/n))
    end
    when "upkh","upkl" then do
      b=self~vtake(d["VRB"]); r=""; k=""; from=1; if op=="upkl" then from=9
      do i=from to from+7 by n
        x=b~substr(i,n); fill="00"x; if x~left(1)>="80"x then fill="FF"x
        r=r||copies(fill,n)||x; k=k||copies((vk~substr(i,n)~pos("0")=0),2*n)
      end
      self~vgive(t,r,k)
    end
    when "whole" then self~vectorWhole(d,m)
    when "pack" then self~vectorPack(d,m)
    when "sum" then self~vectorSum(d,m)
    when "px" then do                      /* a pixel of 16 bits (1, 5, 5, 5) to one of 32: the first bit fills a byte, each five get three zeros before them */
      b=self~vtake(d["VRB"]); r=""; k=""; from=1; if m=="VUPKLPX" then from=9
      do i=from to from+7 by 2
        x=c2d(b~substr(i,2)); r=r||d2c((x%32768)*255,1)||d2c(x%1024//32,1)||d2c(x%32//32,1)||d2c(x//32,1)
        k=k||copies((vk~substr(i,2)~pos("0")=0),4)
      end
      self~vgive(t,r,k)
    end
    when "three" then self~vectorThree(d,m)
    when "vscr" then do
      if m=="MFVSCR" then do; v=self~copy("VSCR"); self~vgive(t,d2c(v,16),copies("1",12)||self~kx~reverse); return; end      /* SAT may be a bit that is not known */
      b=self~vtake(d["VRB"]); if vk~right(4)~pos("0")>0 then call fault "UNINITIALISED_READ",d["VRB"] "is moved to VSCR, and its last four bytes were never written"
      self~put("VSCR",c2d(b~right(4))//131072%65536*65536+c2d(b~right(1))//2)      /* NJ and SAT are the bits it has */
    end
    when "lvx" then self~op_lvx(d)
    when "stvx" then self~op_stvx(d)
    when "lvs" then do
      sh=wrap(self~base(d)+self~need(d["RB"]," as an index"),8)//16; if m=="LVSR" then sh=16-sh
      self~vgive(t,xrange("00"x,"1F"x)~substr(sh+1,16))
    end
    when "lve" then do                     /* one element from memory to its place; the other bytes of the register are undefined */
      a=wrap(self~base(d)+self~need(d["RB"]," as an index"),8); a=a-a//n; at=a//16
      x=self~memory~read(a,n); k=self~memory~known
      self~vgive(t,copies("00"x,16)~overlay(x,at+1),copies("0",16)~overlay(k,at+1))
    end
    when "stve" then do
      a=wrap(self~base(d)+self~need(d["RB"]," as an index"),8); a=a-a//n; at=a//16
      b=self~vtake(d["VRS"])
      self~memory~write(a,b~substr(at+1,n),vk~substr(at+1,n))
    end
    otherwise do                           /* one element with one element */
      a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk
      if op~left(3)=="mul" then do; self~vgive(t,self~vectorMultiply(op,n,a,b),self~pairMarks(n,ka,kb)); return; end
      r=""; k=""; top=256**n; half=top/2; bits=8*n; all=1; none=1; sat=.false
      do i=1 to 16 by n
        x=c2d(a~substr(i,n)); y=c2d(b~substr(i,n))
        select case op
          when "add" then z=(x+y)//top
          when "addus" then do; z=x+y; if z>=top then do; z=top-1; sat=.true; end; end
          when "subus" then do; z=x-y; if z<0 then do; z=0; sat=.true; end; end
          when "addss","subss" then do
            sx=x; if sx>=half then sx=sx-top; sy=y; if sy>=half then sy=sy-top
            if op=="addss" then z=sx+sy; else z=sx-sy
            if z>=half then do; z=half-1; sat=.true; end; else if z<-half then do; z=-half; sat=.true; end
            if z<0 then z=z+top
          end
          when "addc" then z=(x+y>=top)
          when "subc" then z=(x>=y)
          when "sub" then z=(x-y+top)//top
          when "maxu" then z=max(x,y)
          when "minu" then z=min(x,y)
          when "maxs","mins","gts","avgs" then do
            sx=x; if sx>=half then sx=sx-top; sy=y; if sy>=half then sy=sy-top
            select case op
              when "maxs" then z=max(sx,sy)
              when "mins" then z=min(sx,sy)
              when "gts" then z=(sx>sy)*(top-1)
              otherwise do; z=sx+sy+1; if z<0 then z=-((1-z)%2); else z=z%2; end      /* the average, rounded up: a shift right of the sum */
            end
            if z<0 then z=z+top
          end
          when "avgu" then z=(x+y+1)%2
          when "rl" then do; s=y//bits; z=(x*2**s)//top+x%2**(bits-s); end
          when "sl" then z=(x*2**(y//bits))//top
          when "sr" then z=x%2**(y//bits)
          when "sra" then do
            s=y//bits
            if x<half then z=x%2**s; else z=top-1-(top-1-x)%2**s
          end
          when "eq" then z=(x=y)*(top-1)
          when "gtu" then z=(x>y)*(top-1)
          otherwise call fault "NOT_MODELLED","the vector operation" m
        end
        if z=0 then all=0; else none=0
        r=r||d2c(z,n); k=k||copies(((ka~substr(i,n)||kb~substr(i,n))~pos("0")=0),n)
      end
      self~vgive(t,r,k)
      if op~right(2)=="us" | op~right(2)=="ss" then self~vsat(sat,(k~pos("0")=0))
      if d["Rc"]==1 then do                  /* CR6: every element true, -, no element true, - */
        if k~pos("0")>0 then self~crSet(24,4,0,"0000"); else self~crSet(24,4,all*8+none*2)
      end
    end
  end
/* SAT of VSCR after an instruction that saturates: it is set and stays; when a byte of the result is not known, SAT is not known
 * (also when another element did saturate: the rule is kept simple).  A SAT that is 1 and known stays so. */
::method vsat private
  use arg did,known
  v=self~copy("VSCR"); k=self~kx
  if v//2=1 then if k~left(1)=="1" then return
  if \known then self~put("VSCR",v,k~overlay("0",1))        /* whether it saturated hangs on bytes that are not known */
  else if did then self~put("VSCR",v-v//256+1,k~overlay("1",1))      /* the other seven bits of that byte are reserved and read as 0 */
::method clamped private                   /* a whole number brought into low to high; satNow is set when it had to be */
  expose satNow
  use arg z,low,high
  if z>high then do; satNow=.true; return high; end
  if z<low then do; satNow=.true; return low; end
  return z
::method vectorPack private                /* elements to elements half as wide, saturating; and the pixel pack */
  expose vk satNow
  use arg d,m
  t=d["VRT"]; a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; x=a||b; kx=ka||kb; r=""; k=""; satNow=.false
  if m=="VPKPX" then do                    /* 32 bits to 16: bit 7, and the upper five bits of each of the three bytes behind it */
    do i=1 to 32 by 4
      w=c2d(x~substr(i,4)); r=r||d2c((w%16777216//2)*32768+(w%524288//32)*1024+(w%2048//32)*32+w%8//32,2)
      k=k||copies((kx~substr(i,4)~pos("0")=0),2)
    end
    self~vgive(t,r,k); return
  end
  n=2; if m~substr(5,1)=="W" then n=4; from=m~substr(4,1); to=m~substr(6,1); top=256**n; half=top/2; small=256**(n/2)
  do i=1 to 32 by n
    z=c2d(x~substr(i,n)); if from=="S" then if z>=half then z=z-top
    if to=="U" then z=self~clamped(z,0,small-1); else do; z=self~clamped(z,-small/2,small/2-1); if z<0 then z=z+small; end
    r=r||d2c(z,n/2); k=k||copies((kx~substr(i,n)~pos("0")=0),n/2)
  end
  self~vgive(t,r,k); self~vsat(satNow,(k~pos("0")=0))
::method vectorSum private                 /* sums across a part of the register, with a word of VRB, saturating */
  expose vk satNow
  use arg d,m
  t=d["VRT"]; a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; r=""; k=""; satNow=.false
  select case m
    when "VSUM4UBS" then do i=1 to 16 by 4
      z=c2d(b~substr(i,4)); do j=i to i+3; z=z+c2d(a~substr(j,1)); end
      r=r||d2c(self~clamped(z,0,4294967295),4); k=k||copies(((ka~substr(i,4)||kb~substr(i,4))~pos("0")=0),4)
    end
    when "VSUM4SBS","VSUM4SHS" then do
      n=1; if m=="VSUM4SHS" then n=2
      do i=1 to 16 by 4
        z=self~signedOf(b~substr(i,4)); do j=i to i+3 by n; z=z+self~signedOf(a~substr(j,n)); end
        z=self~clamped(z,-2147483648,2147483647); if z<0 then z=z+4294967296
        r=r||d2c(z,4); k=k||copies(((ka~substr(i,4)||kb~substr(i,4))~pos("0")=0),4)
      end
    end
    when "VSUM2SWS" then do i=1 to 16 by 8   /* two words of VRA and the second word of VRB, to the second word; the first is 0 */
      z=self~signedOf(a~substr(i,4))+self~signedOf(a~substr(i+4,4))+self~signedOf(b~substr(i+4,4))
      z=self~clamped(z,-2147483648,2147483647); if z<0 then z=z+4294967296
      r=r||"00000000"x||d2c(z,4); k=k||"1111"||copies(((ka~substr(i,8)||kb~substr(i+4,4))~pos("0")=0),4)
    end
    otherwise do                           /* VSUMSWS: the four words of VRA and the last word of VRB, to the last word */
      z=self~signedOf(b~substr(13,4)); do i=1 to 16 by 4; z=z+self~signedOf(a~substr(i,4)); end
      z=self~clamped(z,-2147483648,2147483647); if z<0 then z=z+4294967296
      r=copies("00"x,12)||d2c(z,4); k=copies("1",12)||copies(((ka||kb~substr(13,4))~pos("0")=0),4)
    end
  end
  self~vgive(t,r,k); self~vsat(satNow,(k~pos("0")=0))
::method signedOf private                  /* bytes as a signed whole number */
  use arg s
  v=c2d(s); if s~left(1)>="80"x then v=v-256**s~length
  return v
::method pairMarks private                 /* of a result whose elements are twice as wide: from the pair of elements above it */
  use arg n,ka,kb
  k=""; do i=1 to 16 by 2*n; k=k||copies(((ka~substr(i,2*n)||kb~substr(i,2*n))~pos("0")=0),2*n); end
  return k
::method vectorMultiply private            /* even (the left of each pair) or odd elements, unsigned or signed, to elements twice as wide */
  use arg op,n,a,b
  r=""; top=256**n; half=top/2; skip=0; if op~substr(4,1)=="o" then skip=n; signed=(op~right(1)=="s")
  do i=1 to 16 by 2*n
    x=c2d(a~substr(i+skip,n)); y=c2d(b~substr(i+skip,n))
    if signed then do; if x>=half then x=x-top; if y>=half then y=y-top; end
    z=x*y; if z<0 then z=z+top*top
    r=r||d2c(z,2*n)
  end
  return r
::method vectorWhole private               /* the register as a whole: shifts, the double shift, packs */
  expose vk
  use arg d,m
  t=d["VRT"]; a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk
  select case m
    when "VSLDOI" then do; s=d["SHB"]; self~vgive(t,(a||b)~substr(s+1,16),(ka||kb)~substr(s+1,16)); end
    when "VSLO","VSRO" then do
      if kb~right(1)=="0" then do; self~vgive(t,a,copies("0",16)); return; end
      s=c2d(b~right(1))%8//16
      if m=="VSLO" then self~vgive(t,(a||copies("00"x,16))~substr(s+1,16),(ka||copies("1",16))~substr(s+1,16))
      else self~vgive(t,(copies("00"x,16)||a)~substr(17-s,16),(copies("1",16)||ka)~substr(17-s,16))
    end
    when "VSL","VSR" then do                /* by bits: the count stands in the last three bits of every byte of VRB, the same in each */
      if kb~pos("0")>0 then do; self~vgive(t,a,copies("0",16)); return; end
      s=c2d(b~right(1))//8
      do i=1 to 16; if c2d(b~substr(i,1))//8\=s then call fault "NOT_MODELLED",m "with shift counts that differ between the bytes of" d["VRB"]": the book of ISA 2.03 calls the result undefined, and later books changed it","Fill the register with one count: VSPLTB or VSPLTISB."; end
      v=c2d(a); if m=="VSL" then v=(v*2**s)//340282366920938463463374607431768211456; else v=v%2**s
      k=ka; if s>0 then if ka~pos("0")>0 then k=copies("0",16)
      self~vgive(t,d2c(v,16),k)
    end
    when "VPKUHUM" then do; r=""; k=""; x=a||b; kx=ka||kb; do i=2 to 32 by 2; r=r||x~substr(i,1); k=k||kx~substr(i,1); end; self~vgive(t,r,k); end
    otherwise do; r=""; k=""; x=a||b; kx=ka||kb; do i=3 to 32 by 4; r=r||x~substr(i,2); k=k||kx~substr(i,2); end; self~vgive(t,r,k); end      /* VPKUWUM */
  end
::method vectorThree private               /* three registers: select, permute, multiply and add */
  expose vk satNow
  use arg d,m
  t=d["VRT"]; a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; c=self~vtake(d["VRC"]); kc=vk; satNow=.false
  select case m
    when "VMHADDSHS","VMHRADDSHS" then do     /* the upper 17 bits of the product (rounded, in the second) and VRC, saturating */
      r=""; k=""; round=0; if m=="VMHRADDSHS" then round=16384
      do i=1 to 16 by 2
        p=self~signedOf(a~substr(i,2))*self~signedOf(b~substr(i,2))+round
        if p>=0 then p=p%32768; else p=-((32767-p)%32768)
        z=self~clamped(p+self~signedOf(c~substr(i,2)),-32768,32767); if z<0 then z=z+65536
        r=r||d2c(z,2); k=k||copies(((ka~substr(i,2)||kb~substr(i,2)||kc~substr(i,2))~pos("0")=0),2)
      end
      self~vgive(t,r,k); self~vsat(satNow,(k~pos("0")=0))
    end
    when "VMSUMMBM","VMSUMSHM","VMSUMSHS","VMSUMUHS" then do      /* signed bytes with unsigned ones; signed halfwords; with or without saturation */
      r=""; k=""; n=2; if m=="VMSUMMBM" then n=1
      do i=1 to 16 by 4
        if m=="VMSUMUHS" then z=c2d(c~substr(i,4)); else z=self~signedOf(c~substr(i,4))
        do j=i to i+3 by n
          select case m
            when "VMSUMMBM" then z=z+self~signedOf(a~substr(j,1))*c2d(b~substr(j,1))
            when "VMSUMUHS" then z=z+c2d(a~substr(j,2))*c2d(b~substr(j,2))
            otherwise z=z+self~signedOf(a~substr(j,2))*self~signedOf(b~substr(j,2))
          end
        end
        select case m
          when "VMSUMUHS" then z=self~clamped(z,0,4294967295)
          when "VMSUMSHS" then z=self~clamped(z,-2147483648,2147483647)
          otherwise z=z//4294967296
        end
        if z<0 then z=z+4294967296
        r=r||d2c(z,4); k=k||copies(((ka~substr(i,4)||kb~substr(i,4)||kc~substr(i,4))~pos("0")=0),4)
      end
      self~vgive(t,r,k); if m~right(1)=="S" then self~vsat(satNow,(k~pos("0")=0))
    end
    when "VSEL" then self~vgive(t,bitor(bitand(a,bitxor(c,copies("FF"x,16))),bitand(b,c)),bitand(bitand(ka,kb),kc))
    when "VPERM" then do
      x=a||b; kx=ka||kb; r=""; k=""
      do i=1 to 16
        if kc~substr(i,1)=="0" then do; r=r||"00"x; k=k"0"; iterate; end
        j=c2d(c~substr(i,1))//32+1; r=r||x~substr(j,1); k=k||kx~substr(j,1)
      end
      self~vgive(t,r,k)
    end
    when "VMLADDUHM" then do
      r=""; k=""
      do i=1 to 16 by 2
        r=r||d2c((c2d(a~substr(i,2))*c2d(b~substr(i,2))+c2d(c~substr(i,2)))//65536,2)
        k=k||copies(((ka~substr(i,2)||kb~substr(i,2)||kc~substr(i,2))~pos("0")=0),2)
      end
      self~vgive(t,r,k)
    end
    otherwise do                           /* VMSUMUBM, VMSUMUHM: the products of a word, and the word of VRC, summed modulo 2**32 */
      n=1; if m=="VMSUMUHM" then n=2; r=""; k=""
      do i=1 to 16 by 4
        z=c2d(c~substr(i,4)); do j=i to i+3 by n; z=z+c2d(a~substr(j,n))*c2d(b~substr(j,n)); end
        r=r||d2c(z//4294967296,4); k=k||copies(((ka~substr(i,4)||kb~substr(i,4)||kc~substr(i,4))~pos("0")=0),4)
      end
      self~vgive(t,r,k)
    end
  end
::requires "AsmMachineCore.cls"
