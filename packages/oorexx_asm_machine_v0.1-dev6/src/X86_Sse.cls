/* X86_Sse.cls - what the SSE and SSE2 instructions do; X86_64.cls inherits it and has the encodings.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A register is 16 bytes, handled here as a string with the highest byte first; lane 0 is at the right end.
 * Next to each value goes a mask of the bits that have no value, "" when all have one.  Moves, shuffles, shifts
 * and logic treat it bit for bit; sums from the lowest missing bit up; everything else loses the whole lane. */
::requires "AsmMachineCore.cls"
::requires "AsmFloat.cls"
::options digits 45

::class SsePlans private                   /* mnemonic -> family, what, lane size in bytes; one table for all chips */
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::method init
  expose table
  table=.directory~new
  do l over .array~of("load16 a: MOVAPS MOVAPD MOVDQA MOVNTPS MOVNTPD MOVNTDQ","load16 u: MOVUPS MOVUPD MOVDQU",-
      "scalar 4: MOVSS","scalar 8: MOVSD","word: MOVD MOVQ","half L: MOVLPS MOVLPD","half H: MOVHPS MOVHPD","half HL: MOVHLPS","half LH: MOVLHPS",-
      "signs 4: MOVMSKPS","signs 8: MOVMSKPD","signs 1: PMOVMSKB",-
      "logic AND: ANDPS ANDPD PAND","logic ANDN: ANDNPS ANDNPD PANDN","logic OR: ORPS ORPD POR","logic XOR: XORPS XORPD PXOR",-
      "convert I2F: CVTSI2SS CVTSI2SD","convert F2I: CVTSS2SI CVTSD2SI CVTTSS2SI CVTTSD2SI","convert F2F: CVTSS2SD CVTSD2SS CVTPS2PD CVTPD2PS",-
      "convert PI2F: CVTDQ2PS CVTDQ2PD","convert PF2I: CVTPS2DQ CVTTPS2DQ CVTPD2DQ CVTTPD2DQ","flags: UCOMISS UCOMISD COMISS COMISD",-
      "shuffle SPS: SHUFPS","shuffle SPD: SHUFPD","shuffle D: PSHUFD","shuffle HW: PSHUFHW","shuffle LW: PSHUFLW","shuffle R: PSRLDQ","shuffle L: PSLLDQ",-
      "unpackL 4: UNPCKLPS PUNPCKLDQ","unpackH 4: UNPCKHPS PUNPCKHDQ","unpackL 8: UNPCKLPD PUNPCKLQDQ","unpackH 8: UNPCKHPD PUNPCKHQDQ",-
      "unpackL 1: PUNPCKLBW","unpackH 1: PUNPCKHBW","unpackL 2: PUNPCKLWD","unpackH 2: PUNPCKHWD",-
      "shift R 2: PSRLW","shift R 4: PSRLD","shift R 8: PSRLQ","shift A 2: PSRAW","shift A 4: PSRAD","shift L 2: PSLLW","shift L 4: PSLLD","shift L 8: PSLLQ",-
      "pack SS 2: PACKSSWB","pack US 2: PACKUSWB","pack SS 4: PACKSSDW","insert: PINSRW","extract: PEXTRW",-
      "lanes ADD 1: PADDB","lanes ADD 2: PADDW","lanes ADD 4: PADDD","lanes ADD 8: PADDQ","lanes SUB 1: PSUBB","lanes SUB 2: PSUBW","lanes SUB 4: PSUBD","lanes SUB 8: PSUBQ",-
      "lanes ADDS 1: PADDSB","lanes ADDS 2: PADDSW","lanes ADDUS 1: PADDUSB","lanes ADDUS 2: PADDUSW","lanes SUBS 1: PSUBSB","lanes SUBS 2: PSUBSW","lanes SUBUS 1: PSUBUSB","lanes SUBUS 2: PSUBUSW",-
      "lanes AVG 1: PAVGB","lanes AVG 2: PAVGW","lanes MINU 1: PMINUB","lanes MAXU 1: PMAXUB","lanes MINS 2: PMINSW","lanes MAXS 2: PMAXSW",-
      "lanes EQ 1: PCMPEQB","lanes EQ 2: PCMPEQW","lanes EQ 4: PCMPEQD","lanes GT 1: PCMPGTB","lanes GT 2: PCMPGTW","lanes GT 4: PCMPGTD",-
      "lanes MULL 2: PMULLW","lanes MULH 2: PMULHW","lanes MULHU 2: PMULHUW","lanes MULUDQ 8: PMULUDQ","lanes MADD 4: PMADDWD","lanes SAD 8: PSADBW")
    parse var l family what lane ":" names
    if family~right(1)=":" then parse var l family ":" names
    do n over names~makearray(" ")
      if n\=="" then table[n]=.array~of(family,what~strip("T",":"),lane)
    end
  end
  do o over "ADD SUB MUL DIV MIN MAX SQRT CMP"~makearray(" ")
    do t over "SS SD PS PD"~makearray(" "); table[o||t]=.array~of("float",o,8-4*(t~right(1)="S")); end
  end
::method "[]"
  expose table
  use arg m
  return table[m]

::class SseInstructions public mixinclass Object
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
/* ---- reading and writing ---- */
::method sseStart                          /* at power-up; the C calling convention expects this MXCSR */
  expose plans float
  if .local~asmSsePlans==.nil then .local~asmSsePlans=.SsePlans~new
  plans=.local~asmSsePlans; float=.AsmFloat~new
  do i=0 to 15
    self~set("XMM"i,0); self~set("K.XMM"i,copies("0",16))
  end
  self~set("MXCSR",8064); self~set("K.MXCSR","1111")
::method full private                      /* a whole register; mask is left behind */
  expose mask origin
  use arg r
  k=self~at("K."r); mask=""
  if k~pos("0")>0 then do
    mask=d2c(self~unknownOf(r),16); origin=self~at("O."r)
    if origin==.nil then origin=r
  end
  return d2c(self~at(r),16)
::method source private                    /* the low n bytes of a register, or n bytes of memory */
  expose mask origin now
  use arg o,n,aligned=.false
  if o~kind="MEM" then do
    a=self~addressOf(o)
    if aligned then if a//16\=0 then do
      h="MOVUPS and MOVDQU take any address."
      if o~base="RSP" | o~base="RBP" then h="RSP must be a multiple of 16 before every CALL; is it here?"
      call fault "ADDRESS_ERROR",now~mnemonic "needs a multiple of 16, and the address is" self~machine~where(a),h
    end
    v=self~memory~read(a,n)~reverse; k=self~memory~known; mask=""
    if k~pos("0")>0 then do
      mask=k~reverse~translate("00FF"x,"10"); origin=self~machine~where(a)
    end
    return v
  end
  if o~size\=16 then do                       /* a general register */
    k=self~at("K."o~reg); mask=""
    if k~left(n)~pos("0")>0 then do
      mask=d2c(self~unknownOf(o~reg),8)~right(n); origin=self~at("O."o~reg)
      if origin==.nil then origin=x86Name(o~reg,n)
      if mask==copies("00"x,n) then mask=""
    end
    return d2c(self~at(o~reg),8)~right(n)
  end
  v=self~full(o~reg)
  if n=16 then return v
  if mask\=="" then do; mask=mask~right(n); if mask==copies("00"x,n) then mask=""; end
  return v~right(n)
::method keep private                      /* a whole register, with its missing bits */
  expose origin
  use arg r,v,u=""
  if u\=="" then if u~verify("00"x)=0 then u=""
  self~set(r,c2d(v))
  if u=="" then do
    if self~at("K."r)~pos("0")>0 then self~set("K."r,copies("1",16))
    if self~at("U."r)\==.nil then self~set("U."r,.nil)
    if self~at("O."r)\==.nil then self~set("O."r,.nil)
    return
  end
  k=u~reverse~translate(copies("0",255),xrange("01"x,"FF"x))~translate("1","00"x)
  self~set("K."r,k); self~set("U."r,c2d(u))
  if self~at("O."r)\==origin then self~set("O."r,origin)
::method put16 private                     /* n bytes to an XMM register (upper part given), a register or memory */
  expose origin now
  use arg o,v,u="",aligned=.false
  n=v~length
  if u\=="" then if u~verify("00"x)=0 then u=""
  if o~kind="MEM" then do
    a=self~addressOf(o)
    if aligned then if a//16\=0 then call fault "ADDRESS_ERROR",now~mnemonic "needs a multiple of 16, and the address is" self~machine~where(a),"MOVUPS and MOVDQU take any address. On the stack: RSP must be a multiple of 16 before every CALL."
    k=copies("1",n)
    if u\=="" then k=u~reverse~translate(copies("0",255),xrange("01"x,"FF"x))~translate("1","00"x)
    self~memory~write(a,v~reverse,k)
    return
  end
  m=0
  if u\=="" then do; m=c2d(u); self~setOrigin(origin); end
  self~toRegister(o~reg,n,c2d(v),self~bytesOf(m,n),.false,m)
::method lanesOf private                   /* every lane of which a bit is missing is missing whole */
  use arg u,s
  if u=="" then return ""
  z=copies("00"x,s); x=""
  do i=1 to u~length by s
    if u~substr(i,s)==z then x=x||z
    else x=x||copies("FF"x,s)
  end
  return x
::method both private                      /* missing bits of either */
  use arg u,w
  if u=="" then return w
  if w=="" then return u
  return bitor(u,w)

/* ---- carrying out ---- */
::method sse
  expose plans now mask origin
  use arg now
  p=plans[now~mnemonic]; ops=now~operands
  self~send("SSE_"p[1],ops[1],ops[2],p[2],p[3],ops[3])
::method sse_load16 private
  expose mask now
  use arg a,b,how
  strict=(how="a")
  v=self~source(b,16,strict)
  if a~kind="MEM" then self~put16(a,v,mask,strict)
  else self~keep(a~reg,v,mask)
::method sse_scalar private
  expose mask
  use arg a,b,n
  v=self~source(b,n); u=mask
  if a~kind="MEM" then do; self~put16(a,v,u); return; end
  if b~kind="MEM" then d=copies("00"x,16)       /* from memory the rest is cleared, from a register it stays */
  else d=self~full(a~reg)
  self~low(a~reg,d,v,u,b~kind="MEM")
::method low private                       /* v into the low lane of d */
  expose mask
  use arg r,d,v,u,cleared=.false
  n=v~length; m=""
  if \cleared then m=mask
  if m\=="" | u\=="" then do
    if m=="" then m=copies("00"x,16)
    if u=="" then u=copies("00"x,n)
    m=m~left(16-n)u
  end
  self~keep(r,d~left(16-n)v,m)
::method sse_word private                  /* MOVD MOVQ */
  expose mask now
  use arg a,b
  n=8
  if now~mnemonic="MOVD" then n=4
  v=self~source(b,n); u=mask
  if a~size\=16 then do; self~put16(a,v,u); return; end
  if u\=="" then u=copies("00"x,16-n)u
  self~keep(a~reg,copies("00"x,16-n)v,u)
::method sse_half private
  expose mask
  use arg a,b,how
  if a~kind="MEM" then do
    v=self~full(b~reg); u=mask
    if how="L" then do; v=v~right(8); if u\=="" then u=u~right(8); end
    else do; v=v~left(8); if u\=="" then u=u~left(8); end
    self~put16(a,v,u)
    return
  end
  if b~kind="MEM" then do; v=self~source(b,8); u=mask; end
  else do
    v=self~full(b~reg); u=mask
    if how="HL" then do; v=v~left(8); if u\=="" then u=u~left(8); end
    else do; v=v~right(8); if u\=="" then u=u~right(8); end
  end
  if u=="" then u=copies("00"x,8)
  d=self~full(a~reg); m=mask
  if m=="" then m=copies("00"x,16)
  if how="L" | how="HL" then self~keep(a~reg,d~left(8)v,m~left(8)u)
  else self~keep(a~reg,v||d~right(8),u||m~right(8))
::method sse_signs private
  expose mask origin
  use arg a,b,s
  v=self~full(b~reg); t=""; w=""
  do i=1 to 16 by s
    t=t||(v~subchar(i)>>="80"x)
    if mask\=="" then w=w||(mask~subchar(i)>>="80"x)
  end
  u=""
  if w\=="" then u=d2c(x2d(b2x(w)),4)
  self~put16(a,d2c(x2d(b2x(t)),4),u)
::method same private
  use arg a,b
  return b~kind\="MEM" & a~reg==b~reg
::method sse_logic private
  expose mask
  use arg a,b,o
  s=self~source(b,16,.true); us=mask; d=self~full(a~reg); ud=mask
  if o="XOR" | o="ANDN" then if self~same(a,b) then do; self~keep(a~reg,copies("00"x,16)); return; end
  select case o
    when "AND" then r=bitand(d,s)
    when "OR" then r=bitor(d,s)
    when "XOR" then r=bitxor(d,s)
    otherwise do; d=bitxor(d,copies("FF"x,16)); r=bitand(d,s); end
  end
  u=self~both(us,ud)
  if u\=="" then if o\="XOR" then do
    if us=="" then us=copies("00"x,16)
    if ud=="" then ud=copies("00"x,16)
    if o="OR" then do; all=copies("FF"x,16); d=bitxor(d,all); s=bitxor(s,all); end
    u=bitand(u,bitand(bitor(d,ud),bitor(s,us)))      /* a known 0 settles AND, a known 1 OR */
  end
  self~keep(a~reg,r,u)
/* ---- packed integers ---- */
::method sse_lanes private
  expose mask
  use arg a,b,o,s
  y=self~source(b,16,.true); us=mask; x=self~full(a~reg); u=self~both(us,mask)
  if u\=="" then if self~same(a,b) then if wordpos(o,"SUB SUBS SUBUS EQ GT SAD")>0 then do
    u=""; x=copies("00"x,16); y=x               /* the answer does not depend on the register */
  end
  r=""; m=256**s; h=m%2; ones=copies("FF"x,s); zeros=copies("00"x,s)
  do i=1 to 16 by s
    p=x~substr(i,s); q=y~substr(i,s)
    select case o
      when "EQ" then do
        if p==q then r=r||ones
        else r=r||zeros
        iterate
      end
      when "ADD" then v=c2d(p)+c2d(q)
      when "SUB" then v=c2d(p)-c2d(q)+m
      when "GT" then do
        if c2d(p,s)>c2d(q,s) then r=r||ones
        else r=r||zeros
        iterate
      end
      when "ADDS" then v=max(-h,min(h-1,c2d(p,s)+c2d(q,s)))+m
      when "SUBS" then v=max(-h,min(h-1,c2d(p,s)-c2d(q,s)))+m
      when "ADDUS" then v=min(m-1,c2d(p)+c2d(q))
      when "SUBUS" then v=max(0,c2d(p)-c2d(q))
      when "AVG" then v=(c2d(p)+c2d(q)+1)%2
      when "MINU" then v=min(c2d(p),c2d(q))
      when "MAXU" then v=max(c2d(p),c2d(q))
      when "MINS" then v=min(c2d(p,s),c2d(q,s))+m
      when "MAXS" then v=max(c2d(p,s),c2d(q,s))+m
      when "MULL" then v=c2d(p)*c2d(q)
      when "MULHU" then v=c2d(p)*c2d(q)%65536
      when "MULH" then v=(c2d(p,2)*c2d(q,2)+65536*65536)%65536
      when "MULUDQ" then v=c2d(p~right(4))*c2d(q~right(4))
      when "MADD" then v=c2d(p~left(2),2)*c2d(q~left(2),2)+c2d(p~right(2),2)*c2d(q~right(2),2)+m
      otherwise do; v=0; do j=1 to 8; v=v+abs(c2d(p~subchar(j))-c2d(q~subchar(j))); end; end
    end
    r=r||d2c(v//m,s)
  end
  if u\=="" then do
    if o="ADD" | o="SUB" then do
      w=""
      do i=1 to 16 by s; w=w||d2c(self~lowestBit(c2d(u~substr(i,s)),s),s); end
      u=w
    end
    else do
      if o="MULUDQ" then u=bitand(u,"00000000FFFFFFFF00000000FFFFFFFF"x)
      u=self~lanesOf(u,s)
    end
  end
  self~keep(a~reg,r,u)
::method lowestBit private                 /* all bits from the lowest missing one upward */
  use arg u,n
  if u=0 then return 0
  return 256**n-2**(x2b(d2x(u))~reverse~pos("1")-1)
::method sse_shift private
  expose mask
  use arg a,b,how,s
  if b~kind="IMM" then do; c=b~value; uc=""; end
  else do; v=self~source(b,16,.true); c=c2d(v~right(8)); uc=mask; if uc\=="" then uc=uc~right(8); end
  x=self~full(a~reg); u=mask
  if uc\=="" then if uc~verify("00"x)>0 then do
    self~keep(a~reg,x,copies("FF"x,16))
    return
  end
  self~keep(a~reg,shifted(x,how,s,c),shifted(u,how,s,c))
::routine shifted private
  use arg x,how,s,c
  if x=="" then return ""
  w=8*s
  if c>=w then do
    if how\="A" then return copies("00"x,16)
    c=w-1
  end
  r=""; f=2**c; m=256**s
  do i=1 to 16 by s
    p=x~substr(i,s)
    select case how
      when "L" then r=r||d2c(c2d(p)*f//m,s)
      when "R" then r=r||d2c(c2d(p)%f,s)
      otherwise do
        v=c2d(p,s)
        if v<0 then v=-((-v+f-1)%f)
        else v=v%f
        r=r||d2c(v,s)
      end
    end
  end
  return r
::method sse_pack private                  /* the destination gives the low half */
  expose mask
  use arg a,b,how,s
  y=self~source(b,16,.true); us=self~lanesOf(mask,s); x=self~full(a~reg); ud=self~lanesOf(mask,s)
  t=y||x; r=""; h=s%2; top=256**h%2-1; bottom=-top-1
  if how="US" then do; top=255; bottom=0; end
  do i=1 to 32 by s
    r=r||d2c(max(bottom,min(top,c2d(t~substr(i,s),s))),h+(how="US"))~right(h)
  end
  u=""
  if us\=="" | ud\=="" then do
    if us=="" then us=copies("00"x,16)
    if ud=="" then ud=copies("00"x,16)
    t=us||ud
    do i=1 to 32 by s; u=u||t~substr(i,h); end
  end
  self~keep(a~reg,r,u)
::method meaning                           /* a changed register as numbers, for a person: " (0.5)" */
  use arg i,r,v
  if r~left(3)\=="XMM" then return ""
  m=i~mnemonic; s=0
  if m~left(3)="CVT" & (m~right(2)="DQ") then return ""
  if m~left(3)="CMP" | m~left(1)="P" then return ""
  if m~right(1)="D" then s=8
  if m~right(1)="S" then s=4
  if s=0 | m="MOVD" then return ""
  if m~substr(m~length-1,1)="S" then return " ("floatText(v//256**s,s)")"
  if m~substr(m~length-1,1)\="P" then return ""
  t=""
  do j=16%s-1 to 0 by -1; t=t","floatText(v%256**(s*j)//256**s,s); end
  return " ("t~substr(2)")"
/* ---- the order of bytes ---- */
::method sse_shuffle private
  expose mask
  use arg a,b,how,,imm
  if b~kind="IMM" then do                     /* PSLLDQ PSRLDQ */
    x=self~full(a~reg); n=min(16,b~value); u=mask
    if u=="" then u=copies("00"x,16)
    z=copies("00"x,n)
    if how="L" then self~keep(a~reg,x~substr(n+1)z,u~substr(n+1)z)
    else self~keep(a~reg,z||x~left(16-n),z||u~left(16-n))
    return
  end
  y=self~source(b,16,.true); us=mask; x=""; ud=""
  if how~left(1)="S" then do; x=self~full(a~reg); ud=mask; end
  u=""
  if us\=="" | ud\=="" then do
    if us=="" then us=copies("00"x,16)
    if ud=="" then ud=copies("00"x,16)
    u=chosen(ud,us,how,imm~value)
  end
  self~keep(a~reg,chosen(x,y,how,imm~value),u)
::routine chosen private
  use arg x,y,how,c
  q=.array~of(c//4,c%4//4,c%16//4,c%64)
  select case how
    when "SPS" then return y~substr(13-4*q[4],4)y~substr(13-4*q[3],4)x~substr(13-4*q[2],4)x~substr(13-4*q[1],4)
    when "SPD" then return y~substr(9-8*(c%2//2),8)x~substr(9-8*(c//2),8)
    when "D" then return y~substr(13-4*q[4],4)y~substr(13-4*q[3],4)y~substr(13-4*q[2],4)y~substr(13-4*q[1],4)
    when "LW" then return y~left(8)y~substr(15-2*q[4],2)y~substr(15-2*q[3],2)y~substr(15-2*q[2],2)y~substr(15-2*q[1],2)
    otherwise return y~substr(7-2*q[4],2)y~substr(7-2*q[3],2)y~substr(7-2*q[2],2)y~substr(7-2*q[1],2)y~right(8)
  end
::method sse_unpackL private
  use arg a,b,s
  self~unpack(a,b,s,9)
::method sse_unpackH private
  use arg a,b,s
  self~unpack(a,b,s,1)
::method unpack private
  expose mask
  use arg a,b,s,from
  y=self~source(b,16,.true); us=mask; x=self~full(a~reg); ud=mask; u=""
  if us\=="" | ud\=="" then do
    if us=="" then us=copies("00"x,16)
    if ud=="" then ud=copies("00"x,16)
    do i=from to from+7 by s; u=u||us~substr(i,s)ud~substr(i,s); end
  end
  r=""
  do i=from to from+7 by s; r=r||y~substr(i,s)x~substr(i,s); end
  self~keep(a~reg,r,u)
::method sse_insert private
  expose mask
  use arg a,b,,,imm
  v=self~source(b,2); u=mask; at=15-2*(imm~value//8); d=self~full(a~reg); m=mask
  if u\=="" | m\=="" then do
    if m=="" then m=copies("00"x,16)
    if u=="" then u="0000"x
    m=m~overlay(u,at)
  end
  self~keep(a~reg,d~overlay(v,at),m)
::method sse_extract private
  expose mask
  use arg a,b,,,imm
  at=15-2*(imm~value//8); v=self~full(b~reg)~substr(at,2); u=""
  if mask\=="" then u="0000"x||mask~substr(at,2)
  self~put16(a,"0000"x||v,u)
/* ---- floating point ---- */
::method floating private                  /* ready to calculate */
  expose float
  float~begin(self~at("MXCSR"))
::method raised private                    /* the flags stay in MXCSR; an unmasked one stops the program */
  expose float now
  f=float~flags
  if f=0 then return
  c=self~at("MXCSR"); names="invalid operation,denormal operand,division by zero,overflow,underflow,inexact result"~makearray(",")
  do i=1 to 6
    if f%2**(i-1)//2 then if c%2**(i+6)//2=0 then call fault "FLOATING_POINT",now~mnemonic "raises" names[i]", and the program has unmasked that in MXCSR"
  end
  new=bor(c,f,4)
  if new\=c then self~set("MXCSR",new)
::method sse_float private
  expose float mask now
  use arg a,b,o,s,imm
  scalar=(now~mnemonic~pos("SS",3)>0 | now~mnemonic~right(2)="SD"); n=16
  if scalar then n=s
  y=self~source(b,n,\scalar); us=mask; x=self~full(a~reg); u=mask
  self~floating
  r=""; w=""
  do i=1 to n by s
    p=x~substr(16-n+i,s); q=y~substr(i,s); lost=.false
    if us\=="" then if us~substr(i,s)~verify("00"x)>0 then lost=.true
    if o\="SQRT" then if u\=="" then if u~substr(16-n+i,s)~verify("00"x)>0 then lost=.true
    if lost then do; r=r||copies("00"x,s); w=w||copies("FF"x,s); iterate; end
    p=c2d(p); q=c2d(q); w=w||copies("00"x,s)
    select case o
      when "ADD" then v=float~add(p,q,s)
      when "SUB" then v=float~subtract(p,q,s)
      when "MUL" then v=float~multiply(p,q,s)
      when "DIV" then v=float~divide(p,q,s)
      when "SQRT" then v=float~squareRoot(q,s)
      when "MIN" then v=float~minimum(p,q,s)
      when "MAX" then v=float~maximum(p,q,s)
      otherwise do
        k=imm~value
        if k>7 then call fault "ILLEGAL_INSTRUCTION",now~mnemonic "has comparisons 0 to 7, not" k
        c=float~compare(p,q,s,wordpos(k//4,"1 2")>0)
        select case k//4
          when 0 then t=(c=0)
          when 1 then t=(c=-1)
          when 2 then t=(c=-1 | c=0)
          otherwise t=(c=2)
        end
        if k>3 then t=1-t
        v=t*(256**s-1)
      end
    end
    r=r||d2c(v,s)
  end
  self~raised
  if n=16 then do; self~keep(a~reg,r,w); return; end
  mask=u
  self~low(a~reg,x,r,w)
::method sse_flags private
  expose float mask origin now
  use arg a,b
  s=8-4*(now~mnemonic~right(1)="S")
  y=self~source(b,s); us=mask; x=self~source(a,s)
  do f over .array~of("OF","SF","AF"); self~set(f,0); end
  if us\=="" | mask\=="" then do
    do f over .array~of("ZF","PF","CF"); self~set(f,"?"); end
    self~set("TAINT",origin)
    return
  end
  if self~at("TAINT")\==.nil then self~set("TAINT",.nil)
  self~floating
  c=float~compare(c2d(x),c2d(y),s,now~mnemonic~left(1)="C")
  self~raised
  self~set("ZF",c=0 | c=2); self~set("PF",c=2); self~set("CF",c=-1 | c=2)
::method sse_convert private
  expose float mask now
  use arg a,b,how
  m=now~mnemonic; truncate=(m~left(4)="CVTT")
  self~floating
  select case how
    when "I2F" then do
      s=8-4*(m~right(1)="S"); v=self~source(b,b~size); u=mask
      x=self~full(a~reg); keepMask=mask
      if u\=="" then do; r=copies("00"x,s); u=copies("FF"x,s); end
      else r=d2c(float~fromInteger(c2d(v,b~size),s),s)
      self~raised
      mask=keepMask; self~low(a~reg,x,r,u)
    end
    when "F2I" then do
      s=8-4*(m~pos("SS2")>0); v=self~source(b,s)
      if mask\=="" then do; self~put16(a,copies("00"x,a~size),copies("FF"x,a~size)); return; end
      r=float~toInteger(c2d(v),s,a~size,truncate)
      self~raised
      self~put16(a,d2c(r,a~size))
    end
    when "F2F" then do
      s=4+4*(m~substr(5,1)="D"); t=12-s
      if m~substr(4,1)="S" then do                /* scalar */
        v=self~source(b,s); u=mask; x=self~full(a~reg); keepMask=mask
        if u\=="" then do; r=copies("00"x,t); u=copies("FF"x,t); end
        else r=d2c(float~convert(c2d(v),s,t),t)
        self~raised
        mask=keepMask; self~low(a~reg,x,r,u)
        return
      end
      v=self~source(b,2*s,s=8); self~pairs(a,v,mask,s,t,"F")
    end
    when "PI2F" then do
      if m="CVTDQ2PD" then do; v=self~source(b,8); self~pairs(a,v,mask,4,8,"I"); end
      else do; v=self~source(b,16,.true); self~pairs(a,v,mask,4,4,"I"); end
    end
    otherwise
      s=4+4*(m~pos("PD2")>0); v=self~source(b,16,.true)
      if truncate then self~pairs(a,v,mask,s,4,"T")
      else self~pairs(a,v,mask,s,4,"R")
  end
::method pairs private                     /* lane by lane, the rest of the register is cleared */
  expose float
  use arg a,v,u,s,t,how
  r=""; w=""
  do i=1 to v~length by s
    if u\=="" then if u~substr(i,s)~verify("00"x)>0 then do; r=r||copies("00"x,t); w=w||copies("FF"x,t); iterate; end
    p=v~substr(i,s); w=w||copies("00"x,t)
    select case how
      when "F" then x=float~convert(c2d(p),s,t)
      when "I" then x=float~fromInteger(c2d(p,s),t)
      otherwise x=float~toInteger(c2d(p),s,t,how="T")
    end
    r=r||d2c(x,t)
  end
  self~raised
  z=copies("00"x,16-r~length)
  self~keep(a~reg,z||r,z||w)
::routine x86Name private
  use arg r,n
  if r~right(1)~datatype("W") then return r||"D"~left(n=4)
  return "ER"~substr(1+(n=8),1)r~substr(2)
