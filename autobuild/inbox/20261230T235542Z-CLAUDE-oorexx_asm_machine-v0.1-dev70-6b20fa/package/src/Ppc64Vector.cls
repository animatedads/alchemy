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
 * VSCR is a register of 32 bits.  Of its bits only NJ has a meaning here, and no instruction of this file sets SAT. */
::options digits 45
::class Ppc64VectorOps mixinclass Object public
::constant module_version "0.1-dev70"
::constant module_lastChanged "2026-12-29"
::constant VKINDS "VADDUBM:add:1 VSUBUBM:sub:1 VMAXUB:maxu:1 VMAXSB:maxs:1 VMINUB:minu:1 VMINSB:mins:1 VAVGUB:avgu:1 VAVGSB:avgs:1 VRLB:rl:1 VSLB:sl:1 VSRB:sr:1 VSRAB:sra:1 VMRGHB:mrgh:1 VMRGLB:mrgl:1 VCMPEQUB:eq:1 VCMPGTUB:gtu:1 VCMPGTSB:gts:1 VADDUHM:add:2 VSUBUHM:sub:2 VMAXUH:maxu:2 VMAXSH:maxs:2 VMINUH:minu:2 VMINSH:mins:2 VAVGUH:avgu:2 VAVGSH:avgs:2 VRLH:rl:2 VSLH:sl:2 VSRH:sr:2 VSRAH:sra:2 VMRGHH:mrgh:2 VMRGLH:mrgl:2 VCMPEQUH:eq:2 VCMPGTUH:gtu:2 VCMPGTSH:gts:2 VADDUWM:add:4 VSUBUWM:sub:4 VMAXUW:maxu:4 VMAXSW:maxs:4 VMINUW:minu:4 VMINSW:mins:4 VAVGUW:avgu:4 VAVGSW:avgs:4 VRLW:rl:4 VSLW:sl:4 VSRW:sr:4 VSRAW:sra:4 VMRGHW:mrgh:4 VMRGLW:mrgl:4 VCMPEQUW:eq:4 VCMPGTUW:gtu:4 VCMPGTSW:gts:4 VMULOUB:mulou:1 VMULOSB:mulos:1 VMULEUB:muleu:1 VMULESB:mules:1 VMULOUH:mulou:2 VMULOSH:mulos:2 VMULEUH:muleu:2 VMULESH:mules:2 VAND:logic:1 VANDC:logic:1 VOR:logic:1 VXOR:logic:1 VNOR:logic:1 VSL:whole:1 VSR:whole:1 VSLO:whole:1 VSRO:whole:1 VPKUHUM:whole:1 VPKUWUM:whole:1 VSEL:three:1 VPERM:three:1 VMSUMUBM:three:1 VMSUMUHM:three:1 VMLADDUHM:three:1 VSLDOI:whole:1 VSPLTB:splat:1 VSPLTISB:splati:1 VSPLTH:splat:2 VSPLTISH:splati:2 VSPLTW:splat:4 VSPLTISW:splati:4 VUPKHSB:upkh:1 VUPKHSH:upkh:2 VUPKLSB:upkl:1 VUPKLSH:upkl:2 MFVSCR:vscr:1 MTVSCR:vscr:1 LVSL:lvs:1 LVSR:lvs:1 LVEBX:lve:1 LVEHX:lve:2 LVEWX:lve:4 LVXL:lvx:1 STVEBX:stve:1 STVEHX:stve:2 STVEWX:stve:4 STVXL:stvx:1"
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
    when "three" then self~vectorThree(d,m)
    when "vscr" then do
      if m=="MFVSCR" then do; self~vgive(t,d2c(self~need("VSCR"),16)); return; end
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
      r=""; k=""; top=256**n; half=top/2; bits=8*n; all=1; none=1
      do i=1 to 16 by n
        x=c2d(a~substr(i,n)); y=c2d(b~substr(i,n))
        select case op
          when "add" then z=(x+y)//top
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
      if d["Rc"]==1 then do                  /* CR6: every element true, -, no element true, - */
        if k~pos("0")>0 then self~crSet(24,4,0,"0000"); else self~crSet(24,4,all*8+none*2)
      end
    end
  end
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
  expose vk
  use arg d,m
  t=d["VRT"]; a=self~vtake(d["VRA"]); ka=vk; b=self~vtake(d["VRB"]); kb=vk; c=self~vtake(d["VRC"]); kc=vk
  select case m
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
