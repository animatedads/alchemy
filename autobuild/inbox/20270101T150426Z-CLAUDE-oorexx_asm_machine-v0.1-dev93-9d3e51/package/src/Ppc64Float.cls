/* Ppc64Float.cls - the floating-point facility of the ppc64 chip: arithmetic that is exact to the last bit, with whole numbers only,
 * by the rules of the Power ISA (Version 3.0 B, Book I, chapter 4), and the instructions that use it.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 2026-12-29.
 *
 * PowerFloat: the arithmetic.  A value goes in and comes out as the 64 bits of a double, written as a whole number.  Each
 * operation answers a PowerResult: the bits, and what happened (the exception bits of FPSCR by name, FR, FI).  It keeps no
 * state: the rounding mode is an argument.  AsmFloat.cls does the same work by the rules of SSE; where the two differ
 * (which NaN goes on, when a tiny result is an underflow, fused multiply-add, FR and FI) the rules here are those of Power.
 * Ppc64FloatOps: the instructions, as a class that the chip inherits. */
::requires "AsmPlain.cls"
::options digits 160

::class PowerResult public
::constant module_version "0.1-dev59"
::constant module_lastChanged "2026-12-29"
::attribute bits                           /* the 64 bits of the result */
::attribute raised                         /* names of the exception bits, with blanks between: OX UX ZX XX VXSNAN VXISI VXIDI VXZDZ VXIMZ VXVC VXSQRT VXCVI */
::attribute fr                             /* the fraction was incremented in rounding: 0, 1, or "?" where the book leaves it undefined */
::attribute fi                             /* the result is inexact */
::attribute classed                        /* does FPRF describe the result? */
::attribute fprf                           /* the class of the result, where the arithmetic knows it already; else .nil */
::method init
  expose bits raised fr fi classed fprf
  use arg bits,raised="",fr=0,fi=0,classed=.true,fprf=.nil

::class PowerFloat public
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
::constant SIGN 9223372036854775808
::constant INF 9218868437227405312
::constant QUIET 2251799813685248
::constant NAN 9221120237041090560
::constant HIDDEN 4503599627370496
::attribute short                          /* the short way for normal doubles is taken (the default); a test sets 0 and compares the two ways */
::method init
  expose short
  short=.true
/* bits -> array(kind, sign, whole number, exponent of its last bit); kind: Z zero, F finite, I infinite, Q quiet NaN, S signalling NaN */
::method open
  use arg v
  s=v%self~SIGN; v=v//self~SIGN; e=v%self~HIDDEN; m=v//self~HIDDEN
  if e=2047 then do
    if m=0 then return .array~of("I",s,0,0)
    if m>=self~QUIET then return .array~of("Q",s,m,0)
    return .array~of("S",s,m,0)
  end
  if e>0 then return .array~of("F",s,m+self~HIDDEN,e-1075)
  if m=0 then return .array~of("Z",s,0,0)
  return .array~of("F",s,m,-1074)
::method long private                      /* how many bits a whole number has */
  use arg v
  if v=0 then return 0
  h=d2x(v)
  return h~length*4-4+"122333344444444"~subchar(x2d(h~left(1)))
/* The short way, for speed: both operands are normal numbers of double precision, and so is the result.  It gives
   the bits and the status that the long way gives, or .nil, and then the long way is taken: zero, denormalized, infinite, NaN,
   a result outside the normal numbers, single precision.
   s sign, m whole number of n bits, x the exponent of its last bit, more: a rest stands below. */
/* For the short way of the chip: the result of one arithmetic instruction on normal doubles, or .nil.
   kind 1 add, 2 subtract, 3 multiply, 4 divide (a, b); 5 to 8 the fused forms FMADD FMSUB FNMADD FNMSUB (a, c, b);
   9 FCFID and 10 FRSP (a alone); 11 to 14 add, subtract, multiply, divide in single precision;
   38 FCFIDS, 39 FCFIDU, 42 FCFIDUS (a alone). */
::method shortly
  use arg kind,a,b,rn,c
  select case kind
    when 1 then return self~quickSum(a,b,rn,.false)
    when 2 then return self~quickSum(a,b,rn,.true)
    when 3 then return self~quickProduct(a,b,rn)
    when 4 then return self~quickQuotient(a,b,rn)
    when 9 then do; if a>=9223372036854775808 then return self~quickWhole(1,18446744073709551616-a,rn,.false); return self~quickWhole(0,a,rn,.false); end
    when 10 then return self~quickSingle(a,rn)
    when 38 then do; if a>=9223372036854775808 then return self~quickWhole(1,18446744073709551616-a,rn,.true); return self~quickWhole(0,a,rn,.true); end      /* FCFIDS */
    when 39 then return self~quickWhole(0,a,rn,.false)      /* FCFIDU: every 64 bits are a number from 0 up */
    when 42 then return self~quickWhole(0,a,rn,.true)       /* FCFIDUS */
    when 11 then return self~quickSum(a,b,rn,.false,.true)
    when 12 then return self~quickSum(a,b,rn,.true,.true)
    when 13 then return self~quickProduct(a,b,rn,.true)
    when 14 then return self~quickQuotient(a,b,rn,.true)
    when 26 then return self~quickRoot(a,rn)
    when 27 then return self~quickRoot(a,rn,.true)
    when 32 then return self~quickIntegral(a,4)
    when 33 then return self~quickIntegral(a,1)
    when 34 then return self~quickIntegral(a,2)
    when 35 then return self~quickIntegral(a,3)
    when 28,29,30,31 then do                /* FMADDS FMSUBS FNMADDS FNMSUBS: rounded once, to single */
      r=self~quickFused(a,c,b,rn,(kind=29 | kind=31),.true); if r==.nil then return .nil
      return self~signed(r,kind>29)
    end
    otherwise do
      r=self~quickFused(a,c,b,rn,(kind=6 | kind=8)); if r==.nil then return .nil
      return self~signed(r,kind>6)
    end
  end
::method quickRoot private                 /* the square root of a normal number above zero */
  numeric digits 40
  use arg b,rn,single=.false
  if \self~short then return .nil
  if b>=9223372036854775808 then return .nil
  eb=b%4503599627370496; if eb=0 | eb=2047 then return .nil
  prec=53; if single then do; if eb<897 | eb>1150 | b//536870912\=0 then return .nil; prec=24; end
  x=eb-1075; k=57; if (x-k)//2\=0 then k=58
  m=(b//4503599627370496+4503599627370496)*2**k                  /* 110 or 111 bits: a root of 55 or 56 */
  g=72057594037927936
  do forever; h=(g+m%g)%2; if h>=g then leave; g=h; end
  return self~quickRound(0,g,(x-k)%2,self~long(g),(g*g\=m),rn,prec)
::method quickIntegral private             /* FRIN 4, FRIZ 1, FRIP 2, FRIM 3 of zero or a normal number: never inexact */
  numeric digits 25
  use arg b,mode
  if \self~short then return .nil
  s=(b>=9223372036854775808); a=b; if s then a=a-9223372036854775808
  eb=a%4503599627370496
  if a=0 then return .PowerResult~new(b,"",0,0,.true,2+16*s)
  if eb=0 | eb=2047 then return .nil
  if eb>=1075 then return .PowerResult~new(b,"",0,0,.true,4+4*s)
  m=a//4503599627370496+4503599627370496; d=1075-eb
  if d>54 then do; w=0; up=((mode=2 & \s) | (mode=3 & s)); end
  else do
    unit=2**d; w=m%unit; rest=m//unit; up=.false
    if rest\=0 then select
      when mode=4 then up=(rest>=unit%2)
      when mode=2 then up=(\s)
      when mode=3 then up=s
      otherwise nop
    end
  end
  w=w+up
  if w=0 then return .PowerResult~new(s*9223372036854775808,"",0,0,.true,2+16*s)
  n=self~long(w)
  return .PowerResult~new(s*9223372036854775808+(1022+n)*4503599627370496+w*2**(53-n)-4503599627370496,"",0,0,.true,4+4*s)
::method quickRound private                /* prec: 53 for a double, 24 for a single (which is kept in the format of a double) */
  use arg s,m,x,n,more,rn,prec=53,room=40
  numeric digits room                      /* 40 is enough but for the fused forms; in a machine that keeps much alive, 160 costs time */
  q=n-prec; e=x+q+prec+1022                /* the exponent field, before rounding */
  if prec=53 then do; if e<1 then return .nil; top=9007199254740992; end
  else do; if e<897 then return .nil; top=16777216; end
  inexact=more; up=0
  if q<=0 then do
    if more then return .nil
    r=m; if q<0 then r=m*2**(-q)
  end
  else do
    unit=2**q; r=m%unit; rest=m//unit
    if rest\=0 then inexact=1
    if inexact then select
      when rn=0 then do; half=unit%2; up=(rest>half | (rest=half & (more | r//2=1))); end
      when rn=2 then up=(s=0)
      when rn=3 then up=(s=1)
      otherwise nop
    end
    if up then do; r=r+1; if r=top then do; r=top%2; e=e+1; end; end
  end
  if prec=53 then do; if e>2046 then return .nil; f=r-4503599627370496; end
  else do; if e>1150 then return .nil; f=(r-8388608)*536870912; end
  if inexact then return .PowerResult~new(s*9223372036854775808+e*4503599627370496+f,"XX",up,1,.true,4+4*s)
  return .PowerResult~new(s*9223372036854775808+e*4503599627370496+f,"",0,0,.true,4+4*s)
::method quickSum private
  numeric digits 40
  use arg a,b,rn,minus,single=.false
  if \self~short then return .nil
  ea=a%4503599627370496//2048; eb=b%4503599627370496//2048
  if ea=0 | ea=2047 | eb=0 | eb=2047 then return .nil
  prec=53; if single then do; if ea<897 | ea>1150 | eb<897 | eb>1150 | a//536870912\=0 | b//536870912\=0 then return .nil; prec=24; end      /* two normal singles */
  sa=(a>=9223372036854775808); sb=(b>=9223372036854775808); if minus then sb=1-sb
  ma=a//4503599627370496+4503599627370496; mb=b//4503599627370496+4503599627370496
  if ea<eb then do; t=ea; ea=eb; eb=t; t=ma; ma=mb; mb=t; t=sa; sa=sb; sb=t; end
  gap=ea-eb; if gap>64 then return .nil
  if gap>0 then ma=ma*2**gap
  if sa=sb then do; m=ma+mb; n=53+gap; if m>=2**n then n=n+1; s=sa; end
  else do
    if ma=mb then return .nil
    if ma>mb then do; m=ma-mb; s=sa; end; else do; m=mb-ma; s=sb; end
    n=self~long(m)
  end
  return self~quickRound(s,m,eb-1075,n,0,rn,prec)
::method quickProduct private
  numeric digits 40
  use arg a,b,rn,single=.false
  if \self~short then return .nil
  ea=a%4503599627370496//2048; eb=b%4503599627370496//2048
  if ea=0 | ea=2047 | eb=0 | eb=2047 then return .nil
  prec=53; if single then do; if ea<897 | ea>1150 | eb<897 | eb>1150 | a//536870912\=0 | b//536870912\=0 then return .nil; prec=24; end
  m=(a//4503599627370496+4503599627370496)*(b//4503599627370496+4503599627370496)
  n=105; if m>=40564819207303340847894502572032 then n=106
  return self~quickRound(((a>=9223372036854775808)\=(b>=9223372036854775808)),m,ea+eb-2150,n,0,rn,prec)
::method quickQuotient private
  numeric digits 40
  use arg a,b,rn,single=.false
  if \self~short then return .nil
  ea=a%4503599627370496//2048; eb=b%4503599627370496//2048
  if ea=0 | ea=2047 | eb=0 | eb=2047 then return .nil
  prec=53; if single then do; if ea<897 | ea>1150 | eb<897 | eb>1150 | a//536870912\=0 | b//536870912\=0 then return .nil; prec=24; end
  m=(a//4503599627370496+4503599627370496)*18446744073709551616; y=b//4503599627370496+4503599627370496
  g=m%y; n=64; if g>=18446744073709551616 then n=65
  return self~quickRound(((a>=9223372036854775808)\=(b>=9223372036854775808)),g,ea-eb-64,n,(m//y\=0),rn,prec)
::method quickSingle private               /* FRSP: a normal double to the nearest single */
  numeric digits 40
  use arg b,rn
  if \self~short then return .nil
  eb=b%4503599627370496//2048; if eb=0 | eb=2047 then return .nil
  return self~quickRound((b>=9223372036854775808),b//4503599627370496+4503599627370496,eb-1075,53,0,rn,24)
::method quickWhole private                /* FCFID and its kin: a whole number that is not zero, as sign and size */
  numeric digits 40
  use arg s,v,rn,single
  if \self~short | v=0 then return .nil
  if single then return self~quickRound(s,v,0,self~long(v),0,rn,24)
  return self~quickRound(s,v,0,self~long(v),0,rn)
::method quickFused private                /* (a * c) + b, or less b */
  numeric digits 80
  use arg a,c,b,rn,minus,single=.false
  if \self~short then return .nil
  ea=a%4503599627370496//2048; ec=c%4503599627370496//2048; eb=b%4503599627370496//2048
  if ea=0 | ea=2047 | ec=0 | ec=2047 | eb=0 | eb=2047 then return .nil
  prec=53
  if single then do                              /* three normal singles */
    if ea<897 | ea>1150 | ec<897 | ec>1150 | eb<897 | eb>1150 then return .nil
    if a//536870912\=0 | c//536870912\=0 | b//536870912\=0 then return .nil
    prec=24
  end
  p=(a//4503599627370496+4503599627370496)*(c//4503599627370496+4503599627370496); y=b//4503599627370496+4503599627370496
  sp=((a>=9223372036854775808)\=(c>=9223372036854775808)); sy=(b>=9223372036854775808); if minus then sy=1-sy
  x=eb-1075; gap=ea+ec-2150-x
  if gap>120 | gap<-120 then return .nil
  if gap>0 then p=p*2**gap
  else if gap<0 then do; y=y*2**(-gap); x=x+gap; end
  if sp=sy then do; m=p+y; s=sp; end
  else do
    if p=y then return .nil
    if p>y then do; m=p-y; s=sp; end; else do; m=y-p; s=sy; end
  end
  return self~quickRound(s,m,x,self~long(m),0,rn,prec,80)
/* An exact value s, m * 2**e (more: a rest that is not zero stands below the last bit of m) rounded once to a format
   with p bits, the least exponent low for its last bit and the greatest exponent top for its first.
   rn: 0 nearest even, 1 toward zero, 2 up, 3 down. */
::method round
  use arg s,m,e,more,p,low,top,rn
  if m=0 & \more then return .PowerResult~new(s*self~SIGN)
  n=self~long(m); q=e+n-p
  tiny=(e+n-1<low+p-1)                     /* below the least normal number, before any rounding: the Power definition */
  if tiny then q=low
  d=q-e; inexact=more; up=.false
  if d>0 then do
    if d>n+2 then do; r=0; rest=1; half=2; end       /* far below half of the last bit */
    else do; unit=2**d; r=m%unit; rest=m//unit; half=unit%2; end
    if rest\=0 then inexact=.true
    if inexact then select
      when rn=0 then up=(rest>half | (rest=half & (more | r//2=1)))
      when rn=2 then up=(s=0)
      when rn=3 then up=(s=1)
      otherwise nop
    end
    if up then r=r+1
  end
  else do                                  /* nothing to cut: callers give enough bits whenever a rest stands below */
    r=m*2**(-d)
    if more then select
      when rn=2 then up=(s=0)
      when rn=3 then up=(s=1)
      otherwise nop
    end
    if up then r=r+1
  end
  if r=2**p then do; r=r%2; q=q+1; end
  how=""; fr=up; fi=inexact
  if inexact then how="XX"
  if tiny & inexact then how="UX" how
  if r>=2**(p-1) & q+p-1>top then do       /* too large for the format */
    how="OX XX"
    if rn=1 | (rn=2 & s=1) | (rn=3 & s=0) then return .PowerResult~new(s*self~SIGN+self~exact(0,2**p-1,top-p+1),how,"?",1)
    return .PowerResult~new(s*self~SIGN+self~INF,how,"?",1)
  end
  return .PowerResult~new(self~exact(s,r,q),how,fr,fi)
/* a value that a double holds exactly -> its bits */
::method exact
  use arg s,m,e
  if m=0 then return s*self~SIGN
  n=self~long(m)
  if n>53 then do; m=m%2**(n-53); e=e+n-53; n=53; end       /* never cuts a bit that is set: callers give at most 53 */
  x=e+n-1                                  /* the exponent of the first bit */
  if x>=-1022 then return s*self~SIGN+(x+1023)*self~HIDDEN+m*2**(53-n)-self~HIDDEN
  return s*self~SIGN+m*2**(e+1074)
/* the formats: double, single */
::method shape private
  use arg single
  if single then return .array~of(24,-149,127)
  return .array~of(53,-1074,1023)
::method finish private
  use arg s,m,e,more,single,rn
  f=self~shape(single)
  return self~round(s,m,e,more,f[1],f[2],f[3],rn)
/* The NaN that goes on: the first operand that is one, in the order given (frA, frB, frC), made quiet.  A signalling one raises VXSNAN. */
::method carried private
  use arg how,...
  hit=.nil; vx=""
  do i=2 to arg()
    x=arg(i)
    if x[1]=="S" then vx="VXSNAN"
    if hit==.nil then if x[1]=="S" | x[1]=="Q" then hit=x
  end
  if hit==.nil then return .nil
  v=hit[2]*self~SIGN+self~INF+hit[3]; if hit[1]=="S" then v=v+self~QUIET
  return .PowerResult~new(v,(vx how)~strip)
::method invalid private
  use arg which
  return .PowerResult~new(self~NAN,which)
/* a + b, or a - b */
::method add
  use arg a,b,rn,single=.false,minus=.false
  r=self~quickSum(a,b,rn,minus,single); if r\==.nil then return r
  x=self~open(a); y=self~open(b)
  r=self~carried("",x,y); if r\==.nil then return r
  sy=y[2]; if minus then sy=1-sy
  if x[1]=="I" | y[1]=="I" then do
    if x[1]=="I" & y[1]=="I" & x[2]\=sy then return self~invalid("VXISI")
    if x[1]=="I" then return .PowerResult~new(a)
    return .PowerResult~new(sy*self~SIGN+self~INF)
  end
  t=self~sum(x[2],x[3],x[4],sy,y[3],y[4],rn)
  return self~finish(t[1],t[2],t[3],t[4],single,rn)
/* two exact values -> sign, whole number, exponent, rest below */
::method sum private
  use arg s1,m1,e1,s2,m2,e2,rn
  if m1=0 & m2=0 then do                   /* a zero keeps a sign that both have; else it is +0, and -0 when rounding down */
    if s1=s2 then return .array~of(s1,0,0,.false)
    return .array~of((rn=3),0,0,.false)
  end
  if m1=0 then return .array~of(s2,m2,e2,.false)
  if m2=0 then return .array~of(s1,m1,e1,.false)
  if e1<e2 then do; t=s1; s1=s2; s2=t; t=m1; m1=m2; m2=t; t=e1; e1=e2; e2=t; end
  gap=e1-e2; more=.false
  if gap>220 then do                       /* the second is far below the last bit of the first: it only says on which side the truth lies */
    m1=m1*2**60; e1=e1-60; more=.true
    if s1\=s2 then m1=m1-1
    return .array~of(s1,m1,e1,more)
  end
  m1=m1*2**gap
  if s1=s2 then return .array~of(s1,m1+m2,e2,.false)
  if m1=m2 then return .array~of((rn=3),0,0,.false)
  if m1>m2 then return .array~of(s1,m1-m2,e2,.false)
  return .array~of(s2,m2-m1,e2,.false)
::method multiply
  use arg a,b,rn,single=.false
  r=self~quickProduct(a,b,rn,single); if r\==.nil then return r
  x=self~open(a); y=self~open(b)
  r=self~carried("",x,y); if r\==.nil then return r
  s=(x[2]\=y[2])
  if x[1]=="I" | y[1]=="I" then do
    if x[1]=="Z" | y[1]=="Z" then return self~invalid("VXIMZ")
    return .PowerResult~new(s*self~SIGN+self~INF)
  end
  return self~finish(s,x[3]*y[3],x[4]+y[4],.false,single,rn)
::method divide
  use arg a,b,rn,single=.false
  r=self~quickQuotient(a,b,rn,single); if r\==.nil then return r
  x=self~open(a); y=self~open(b)
  r=self~carried("",x,y); if r\==.nil then return r
  s=(x[2]\=y[2])
  if x[1]=="I" then do
    if y[1]=="I" then return self~invalid("VXIDI")
    return .PowerResult~new(s*self~SIGN+self~INF)
  end
  if y[1]=="I" then return .PowerResult~new(s*self~SIGN)
  if y[1]=="Z" then do
    if x[1]=="Z" then return self~invalid("VXZDZ")
    return .PowerResult~new(s*self~SIGN+self~INF,"ZX")
  end
  if x[1]=="Z" then return .PowerResult~new(s*self~SIGN)
  k=64+max(0,self~long(y[3])-self~long(x[3])); m=x[3]*2**k
  return self~finish(s,m%y[3],x[4]-y[4]-k,(m//y[3]\=0),single,rn)
::method squareRoot
  use arg b,rn,single=.false
  y=self~open(b)
  r=self~carried("",y); if r\==.nil then return r
  if y[1]=="Z" then return .PowerResult~new(b)
  if y[2]=1 then return self~invalid("VXSQRT")
  if y[1]=="I" then return .PowerResult~new(b)
  m=y[3]; e=y[4]; k=120; if (e-k)//2\=0 then k=k+1
  m=m*2**k; e=e-k
  g=2**((self~long(m)+1)%2)                /* Newton, with whole numbers, from above */
  do forever; h=(g+m%g)%2; if h>=g then leave; g=h; end
  return self~finish(0,g,e/2,(g*g\=m),single,rn)
/* (a * c) + b with one rounding; minus: the product less b; negate: the result with the other sign, unless it is a NaN */
::method multiplyAdd
  use arg a,c,b,rn,single=.false,minus=.false,negate=.false
  if \single then do; r=self~quickFused(a,c,b,rn,minus); if r\==.nil then return self~signed(r,negate); end
  x=self~open(a); z=self~open(c); y=self~open(b)
  zeroTimesInfinity=(x[1]=="I" & z[1]=="Z") | (x[1]=="Z" & z[1]=="I")
  r=self~carried(copies("VXIMZ",zeroTimesInfinity),x,y,z); if r\==.nil then return r
  if zeroTimesInfinity then return self~invalid("VXIMZ")
  s=(x[2]\=z[2]); sy=y[2]; if minus then sy=1-sy
  if x[1]=="I" | z[1]=="I" then do
    if y[1]=="I" & sy\=s then return self~invalid("VXISI")
    return self~signed(.PowerResult~new(s*self~SIGN+self~INF),negate)
  end
  if y[1]=="I" then return self~signed(.PowerResult~new(sy*self~SIGN+self~INF),negate)
  t=self~sum(s,x[3]*z[3],x[4]+z[4],sy,y[3],y[4],rn)
  return self~signed(self~finish(t[1],t[2],t[3],t[4],single,rn),negate)
::method signed private
  use arg r,negate
  if negate then do
    r~bits=(r~bits+self~SIGN)//(2*self~SIGN)
    if r~fprf\==.nil then r~fprf=4+4*(r~bits>=self~SIGN)      /* the class that the short way gave has the old sign */
  end
  return r
/* a double rounded to single precision (FRSP) */
::method toSingle
  use arg b,rn
  r=self~quickSingle(b,rn); if r\==.nil then return r
  y=self~open(b)
  if y[1]=="S" | y[1]=="Q" then do         /* the NaN keeps what a single can hold of it */
    v=y[2]*self~SIGN+self~INF+self~QUIET+(y[3]//self~QUIET)%536870912*536870912
    return .PowerResult~new(v,copies("VXSNAN",y[1]=="S"))
  end
  if y[1]\=="F" then return .PowerResult~new(b)
  return self~finish(y[2],y[3],y[4],.false,.true,rn)
/* a whole number of 64 bits -> a double or a single (FCFID, FCFIDU, FCFIDS, FCFIDUS) */
::method fromInteger
  use arg v,rn,single=.false,unsigned=.false
  s=0
  if \unsigned then if v>=self~SIGN then do; s=1; v=2*self~SIGN-v; end
  r=self~quickWhole(s,v,rn,single); if r\==.nil then return r
  return self~finish(s,v,0,.false,single,rn)
/* a double -> a whole number of n bits (32 or 64), signed or not; mode: 0 to 3 as rn.  The result is the number as bits of that width. */
::method toInteger
  use arg b,mode,n,unsigned=.false
  y=self~open(b); top=2**(n-1)
  if unsigned then do; least=0; most=2*top-1; nanIs=0; end
  else do; least=-top; most=top-1; nanIs=top; end
  if y[1]=="S" then return .PowerResult~new(nanIs,"VXSNAN VXCVI",0,0,.false)
  if y[1]=="Q" then return .PowerResult~new(nanIs,"VXCVI",0,0,.false)
  if y[1]=="I" then do
    if y[2]=1 then return .PowerResult~new(self~wrapped(least,n),"VXCVI",0,0,.false)
    return .PowerResult~new(most,"VXCVI",0,0,.false)
  end
  if y[1]=="F" then if y[4]+self~long(y[3])>n+1 then do      /* far outside: the number is not even written out */
    if y[2]=1 then return .PowerResult~new(self~wrapped(least,n),"VXCVI",0,0,.false)
    return .PowerResult~new(most,"VXCVI",0,0,.false)
  end
  w=self~whole(y[2],y[3],y[4],mode); v=w[1]; if y[2]=1 then v=-v
  if v<least then return .PowerResult~new(self~wrapped(least,n),"VXCVI",0,0,.false)
  if v>most then return .PowerResult~new(most,"VXCVI",0,0,.false)
  return .PowerResult~new(self~wrapped(v,n),copies("XX",w[2]),w[3],w[2],.false)
::method wrapped private
  use arg v,n
  if v<0 then return v+2**n
  return v
/* the magnitude m * 2**e as a whole number -> array(number, inexact, incremented); mode 4: to nearest, a half away from zero */
::method whole private
  use arg s,m,e,mode
  if e>=0 then return .array~of(m*2**e,.false,.false)
  if -e>self~long(m)+2 then do; r=0; rest=1; half=2; end
  else do; unit=2**(-e); r=m%unit; rest=m//unit; half=unit%2; end
  if rest=0 then return .array~of(r,.false,.false)
  select
    when mode=0 then up=(rest>half | (rest=half & r//2=1))
    when mode=2 then up=(s=0)
    when mode=3 then up=(s=1)
    when mode=4 then up=(rest>=half)
    otherwise up=.false
  end
  return .array~of(r+up,.true,up)
/* a double rounded to a whole number that stays a double (FRIN 4, FRIZ 1, FRIP 2, FRIM 3): never inexact */
::method toWhole
  use arg b,mode
  y=self~open(b)
  if y[1]=="S" then return .PowerResult~new(b+self~QUIET,"VXSNAN")
  if y[1]\=="F" then return .PowerResult~new(b)
  if y[4]>=0 then return .PowerResult~new(b)       /* a whole number already */
  w=self~whole(y[2],y[3],y[4],mode)
  return .PowerResult~new(self~exact(y[2],w[1],0))
/* a < b: "LT", a > b: "GT", equal: "EQ", unordered: "UN"; with the exception bits that a compare raises */
::method compare
  use arg a,b,ordered
  if self~short then do                    /* two normal numbers: the sign, then the bits as a whole number */
    ea=a%4503599627370496//2048; eb=b%4503599627370496//2048
    if ea\=0 then if ea\=2047 then if eb\=0 then if eb\=2047 then do
      sa=(a>=9223372036854775808); sb=(b>=9223372036854775808)
      if sa\=sb then do; if sa then return .array~of("LT",""); return .array~of("GT",""); end
      if a=b then return .array~of("EQ","")
      if (a<b)\=sa then return .array~of("LT","")
      return .array~of("GT","")
    end
  end
  x=self~open(a); y=self~open(b)
  if pos(x[1],"SQ")>0 | pos(y[1],"SQ")>0 then do
    how=""
    if x[1]=="S" | y[1]=="S" then do; how="VXSNAN"; if ordered then how=how "VXVC?"; end       /* VXVC with VXSNAN only when the invalid operation is not enabled */
    else if ordered then how="VXVC"
    return .array~of("UN",how)
  end
  if x[1]=="Z" & y[1]=="Z" then return .array~of("EQ","")
  v=self~ranked(x); w=self~ranked(y)
  if v[1]<w[1] then return .array~of("LT","")
  if v[1]>w[1] then return .array~of("GT","")
  if v[1]\=0 & v[1]\=2 & v[1]\=-2 then return .array~of("EQ","")   /* both infinite with one sign, or both zero */
  t=self~sum(x[2],x[3],x[4],1-y[2],y[3],y[4],0)
  if t[2]=0 then return .array~of("EQ","")
  if t[1]=1 then return .array~of("LT","")
  return .array~of("GT","")
::method ranked private                    /* -3 -inf, -2 negative, 0 zero, 2 positive, 3 +inf: enough to tell most pairs apart */
  use arg x
  if x[1]=="Z" then return .array~of(0)
  r=2; if x[1]=="I" then r=3
  if x[2]=1 then r=-r
  return .array~of(r)
/* can a single hold this value?  The single-precision instructions ask for such operands; with others the book leaves everything undefined */
::method isSingle
  use arg v
  y=self~open(v)
  if y[1]\=="F" then return .true
  m=y[3]; e=y[4]
  do while m//2=0; m=m%2; e=e+1; end
  n=self~long(m)
  return n<=24 & e>=-149 & e+n-1<=127
/* the five bits of FPRF for a result; single: a result of a single-precision instruction is denormalized by the measure of a single */
::method classOf
  use arg v,single=.false
  y=self~open(v); s=y[2]
  select
    when y[1]=="Q" | y[1]=="S" then return 17
    when y[1]=="I" then return 5+4*s
    when y[1]=="Z" then return 2+16*s
    otherwise
      least=-1022; if single then least=-126
      d=(y[4]+self~long(y[3])-1<least)
      return 4+4*s+16*d
  end
/* the double that a single-precision word means (LFS), and the word for a double (STFS); the word, or .nil where the book leaves it undefined */
::method fromSingleWord
  use arg w
  s=w%2147483648; e=w%8388608//256; f=w//8388608
  if e=255 then return s*self~SIGN+self~INF+f*536870912
  if e=0 then do; if f=0 then return s*self~SIGN; return self~exact(s,f,-149); end
  return self~exact(s,f+8388608,e-150)
::method toSingleWord
  use arg v
  s=v%self~SIGN; x=v//self~SIGN; e=x%self~HIDDEN; f=x//self~HIDDEN
  if e>896 | x=0 then return s*2147483648+(e%1024)*1073741824+(x%536870912)//1073741824
  if e>=874 then do                         /* a single that is denormalized: the bits move down, none is rounded */
    m=(f+self~HIDDEN)%2**(896-e+30)
    return s*2147483648+m
  end
  return .nil

/* ------------------------------------------------------------------ the instructions */
/* FPSCR is kept as its 32 bits, FX first (the book numbers them 32 to 63), with a mark for each bit that has a value.
   Position in the text: FX 1 FEX 2 VX 3 OX 4 UX 5 ZX 6 XX 7 VXSNAN 8 VXISI 9 VXIDI 10 VXZDZ 11 VXIMZ 12 VXVC 13 FR 14 FI 15
   FPRF 16-20 (C FL FG FE FU) 21 reserved VXSOFT 22 VXSQRT 23 VXCVI 24 VE 25 OE 26 UE 27 ZE 28 XE 29 NI 30 RN 31-32. */
::class Ppc64FloatOps mixinclass Object public
::constant module_version "0.1-dev84"
::constant module_lastChanged "2026-12-31"
::constant FPBITS "FX FEX VX OX UX ZX XX VXSNAN VXISI VXIDI VXZDZ VXIMZ VXVC FR FI C FL FG FE FU - VXSOFT VXSQRT VXCVI VE OE UE ZE XE NI RN0 RN1"
::constant FLOATS "FADD FSUB FMUL FDIV FSQRT FMADD FMSUB FNMADD FNMSUB FADDS FSUBS FMULS FDIVS FSQRTS FMADDS FMSUBS FNMADDS FNMSUBS FRSP FCTIW FCTIWZ FCTID FCTIDZ FCTIWU FCTIWUZ FCTIDU FCTIDUZ FCFID FCFIDU FCFIDS FCFIDUS FRIN FRIZ FRIP FRIM FCMPU FCMPO FSEL FNEG FABS FNABS FCPSGN MFFS MTFSF MTFSFI MTFSB0 MTFSB1 MCRFS LFS LFSU LFSX LFSUX STFS STFSU STFSX STFSUX STFIWX LFIWAX LFIWZX"
::method isFloat
  use arg m
  return wordpos(m,self~FLOATS)>0
/* The short way of the chip (Ppc64~execute, dev63) for floating-point arithmetic, by Claude (Fable 5.2), 29 December 2026.
   floatPlan is asked once for an instruction and answers 0 or a plan; floatQuick does a plan, or answers .false and has changed
   nothing, and then the general way runs.  It writes the state directly and records each change in the event in the order in
   which the general way records it (PC, FPSCR if it changes, the register, its marks): tests/test_ppc_quick.rex compares them.
   Taken when: add, subtract, multiply, divide in double or single precision, the fused forms in double, FCFID or FRSP, without Rc,
   and also FCMPU and FCMPO of two numbers that are no NaN, FNEG FABS FNABS of a register that is known, and FCTIW FCTIWZ FCTID
   FCTIDZ of a number whose whole number is in range (FPRF is then without a value, as on the general way; the next instruction here goes on); every operand known, every bit of FPSCR known, NI 0, FEX 0, operands and result
   normal numbers, and XE 0 if the result is inexact. */
::method floatPlan
  use arg d,nx
  m=d["fop"]; if d["Rc"]==1 then return 0
  kind=wordpos(m,"FADD FSUB FMUL FDIV FMADD FMSUB FNMADD FNMSUB FCFID FRSP FADDS FSUBS FMULS FDIVS FCMPU FCMPO FNEG FABS FNABS FCTIW FCTIWZ FCTID FCTIDZ FCPSGN FSEL FSQRT FSQRTS FMADDS FMSUBS FNMADDS FNMSUBS FRIN FRIZ FRIP FRIM FCTIWU FCTIDU FCFIDS FCFIDU FCTIWUZ FCTIDUZ FCFIDUS"); if kind=0 then return 0
  rt=d["FRT"]; ra=d["FRA"]; rb=d["FRB"]; rc=d["FRC"]
  if kind=15 | kind=16 then return .array~of(30,nx,kind,2**(28-4*d["BF"]),4*d["BF"]+1,ra,"K."ra,rb,"K."rb)      /* a compare: where its field of CR is */
  if kind=24 then return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rb,"K."rb)
  if kind=25 | (kind>27 & kind<32) then return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rb,"K."rb,rc,"K."rc)      /* FSEL; the fused forms in single */
  if kind>16 then return .array~of(30,nx,kind,rt,"K."rt,rb,"K."rb,rb,"K."rb)      /* one operand: a sign, or a conversion to a whole number */
  if kind=9 | kind=10 then return .array~of(30,nx,kind,rt,"K."rt,rb,"K."rb,rb,"K."rb)
  if kind=13 then return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rc,"K."rc)
  if kind>10 then return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rb,"K."rb)
  if kind=3 then return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rc,"K."rc)
  if kind<5 then return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rb,"K."rb)
  return .array~of(30,nx,kind,rt,"K."rt,ra,"K."ra,rb,"K."rb,rc,"K."rc)
::method floatQuick
  numeric digits 25
  use arg p,st,ev
  if st["VSXLOW"]\==0 then return .false      /* a low doubleword of VSX stands: the general way forgets it (Ppc64Vsx.cls) */
  if st[p[7]]\=="11111111" then return .false; if st[p[9]]\=="11111111" then return .false
  if p[3]>16 & p[3]<20 then do                /* FNEG FABS FNABS: the sign alone; FPSCR is not read */
    b=st[p[6]]; s=(b>=9223372036854775808); m=b-s*9223372036854775808
    if p[3]=17 then s=1-s; else s=(p[3]=19)
    b=s*9223372036854775808+m
    if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append(b); ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append("11111111"); end
    st["PC"]=p[2]; st[p[4]]=b; st[p[5]]="11111111"
    return .true
  end
  if p[3]=24 | p[3]=25 then do               /* FCPSGN FSEL: a register is put together or chosen; FPSCR is not read */
    a=st[p[6]]
    if p[3]=24 then do
      b=st[p[8]]; if b>=9223372036854775808 then b=b-9223372036854775808
      if a>=9223372036854775808 then b=b+9223372036854775808
    end
    else do
      if st[p[11]]\=="11111111" then return .false
      s=(a>=9223372036854775808); if s then a=a-9223372036854775808
      if a>9218868437227405312 then b=st[p[8]]                        /* a NaN chooses FRB */
      else if a=0 | \s then b=st[p[10]]                              /* zero of either sign, or above it: FRC */
      else b=st[p[8]]
    end
    if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append(b); ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append("11111111"); end
    st["PC"]=p[2]; st[p[4]]=b; st[p[5]]="11111111"
    return .true
  end
  kf=st["K.FPSCR.BITS"]                      /* FPRF may be without a value (a conversion to a whole number leaves it so): every instruction here writes it or leaves it */
  if kf\=="11111111111111111111111111111111" then do; if kf~left(15)\=="111111111111111" then return .false; if kf~right(12)\=="111111111111" then return .false; end
  old=st["FPSCR"]; if old//8>3 then return .false; if old%1073741824//2=1 then return .false
  if (p[3]>19 & p[3]<24) | p[3]=36 | p[3]=37 | p[3]=40 | p[3]=41 then do      /* 36 FCTIWU, 37 FCTIDU, 40 FCTIWUZ, 41 FCTIDUZ: unsigned; a number below zero that does not round to zero goes the general way */
                                             /* FCTIW FCTIWZ FCTID FCTIDZ of a number whose whole number is in range: only XX can be raised */
    b=st[p[6]]; s=(b>=9223372036854775808); if s then b=b-9223372036854775808
    e=b%4503599627370496; m=b//4503599627370496; if e=2047 then return .false
    if e=0 then x=-1074; else do; m=m+4503599627370496; x=e-1075; end
    rest=0; up=0
    if x>=0 then do; if x>11 then return .false; w=m*2**x; end
    else if x<-54 then do; w=0; rest=(m>0); if rest then do; mode=old//4; if p[3]=21 | p[3]=23 | p[3]>39 then mode=1; up=((mode=2 & s=0) | (mode=3 & s=1)); w=up; end; end
    else do
      unit=2**(-x); w=m%unit; rest=m//unit
      if rest>0 then do
        mode=old//4; if p[3]=21 | p[3]=23 | p[3]>39 then mode=1
        if mode=0 then do; half=unit%2; up=(rest>half | (rest=half & w//2=1)); end
        else if mode=2 then up=(s=0); else if mode=3 then up=(s=1)
        w=w+up
      end
    end
    if p[3]>35 then do
      if s & w>0 then return .false
      if p[3]=36 | p[3]=40 then do; if w>4294967295 then return .false; mark="11110000"; end
      else do; if w>18446744073709551615 then return .false; mark="11111111"; end
    end
    else if p[3]<22 then do; if w>2147483647+s then return .false; if s then if w>0 then w=4294967296-w; mark="11110000"; end
    else do; if w>9223372036854775807+s then return .false; if s then if w>0 then w=18446744073709551616-w; mark="11111111"; end
    v=old
    if rest>0 then do
      if old%8//2=1 then return .false
      if v%33554432//2=0 then do; v=v+33554432; if v<2147483648 then v=v+2147483648; end
    end
    v=v-(v%131072//4)*131072+(up*2+(rest>0))*131072
    nk=kf~overlay("00000",16)
    if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
    if v\==old then do; if ev\==.nil then do; ev~append(self); ev~append("FPSCR"); ev~append(old); ev~append(v); end; st["FPSCR"]=v; end
    if nk\==kf then do
      if ev\==.nil then do; ev~append(self); ev~append("K.FPSCR.BITS"); ev~append(kf); ev~append(nk); ev~append(self); ev~append("K.FPSCR"); ev~append(st["K.FPSCR"]); ev~append("1001"); end
      st["K.FPSCR.BITS"]=nk; st["K.FPSCR"]="1001"
    end
    if ev\==.nil then do; ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append(w); ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append(mark); end
    st[p[4]]=w; st[p[5]]=mark
    return .true
  end
  if p[3]=15 | p[3]=16 then do               /* FCMPU FCMPO of two numbers that are no NaN: FPCC and a field of CR; nothing is raised */
    a=st[p[6]]; b=st[p[8]]; ma=a; if a>=9223372036854775808 then ma=a-9223372036854775808; mb=b; if b>=9223372036854775808 then mb=b-9223372036854775808
    if ma>9218868437227405312 then return .false; if mb>9218868437227405312 then return .false
    if ma\==a then ma=-ma; if mb\==b then mb=-mb
    code=(ma<mb)*8+(ma>mb)*4+(ma=mb)*2
    v=old-(old%4096//16)*4096+code*4096
    cr=st["CR"]; nv=cr-(cr%p[4]//16)*p[4]+code*p[4]
    kb=st["K.CR.BITS"]~overlay("1111",p[5])
    if kb=="11111111111111111111111111111111" then k="1111"
    else do; k=""; do j=3 to 0 by -1; k=k||(kb~substr(j*8+1,8)~pos("0")=0); end; end
    if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
    if v\==old then do; if ev\==.nil then do; ev~append(self); ev~append("FPSCR"); ev~append(old); ev~append(v); end; st["FPSCR"]=v; end
    if kf\=="11111111111111111111111111111111" then do      /* FPCC has a value now; C (the first bit of FPRF) keeps its mark */
      nk=kf~overlay("1111",17)
      if nk\==kf then do; if ev\==.nil then do; ev~append(self); ev~append("K.FPSCR.BITS"); ev~append(kf); ev~append(nk); end; st["K.FPSCR.BITS"]=nk; end
      if nk=="11111111111111111111111111111111" then do; if ev\==.nil then do; ev~append(self); ev~append("K.FPSCR"); ev~append(st["K.FPSCR"]); ev~append("1111"); end; st["K.FPSCR"]="1111"; end
    end
    if ev\==.nil then do
      ev~append(self); ev~append("CR"); ev~append(cr); ev~append(nv)
      ev~append(self); ev~append("K.CR.BITS"); ev~append(st["K.CR.BITS"]); ev~append(kb)
      ev~append(self); ev~append("K.CR"); ev~append(st["K.CR"]); ev~append(k)
    end
    st["CR"]=nv; st["K.CR.BITS"]=kb; st["K.CR"]=k
    return .true
  end
  if (p[3]<5 | p[3]>8) & (p[3]<28 | p[3]>31) then r=self~floatUnit~shortly(p[3],st[p[6]],st[p[8]],old//4)
  else do; if st[p[11]]\=="11111111" then return .false; r=self~floatUnit~shortly(p[3],st[p[6]],st[p[8]],old//4,st[p[10]]); end
  if r==.nil then return .false
  v=old-(old//524288%4096)*4096+(r~fr*64+r~fi*32+r~fprf)*4096
  if r~raised=="XX" then do
    if old%8//2=1 then return .false
    if v%33554432//2=0 then do; v=v+33554432; if v<2147483648 then v=v+2147483648; end
  end
  if ev\==.nil then do; ev~append(self); ev~append("PC"); ev~append(st["PC"]); ev~append(p[2]); end; st["PC"]=p[2]
  if v\==old then do; if ev\==.nil then do; ev~append(self); ev~append("FPSCR"); ev~append(old); ev~append(v); end; st["FPSCR"]=v; end
  if kf\=="11111111111111111111111111111111" then do      /* FPRF is written whole: every bit of FPSCR has a value again */
    if ev\==.nil then do; ev~append(self); ev~append("K.FPSCR.BITS"); ev~append(kf); ev~append("11111111111111111111111111111111"); ev~append(self); ev~append("K.FPSCR"); ev~append(st["K.FPSCR"]); ev~append("1111"); end
    st["K.FPSCR.BITS"]="11111111111111111111111111111111"; st["K.FPSCR"]="1111"
  end
  b=r~bits
  if ev\==.nil then do; ev~append(self); ev~append(p[4]); ev~append(st[p[4]]); ev~append(b); ev~append(self); ev~append(p[5]); ev~append(st[p[5]]); ev~append("11111111"); end
  st[p[4]]=b; st[p[5]]="11111111"
  return .true
/* Speed (the same answers, fewer steps): the arithmetic object and the plan of each arithmetic instruction are made once for a chip. */
::method floatUnit private
  expose unit
  if \var("unit") then unit=.PowerFloat~new
  return unit
::method planOf private                    /* base name, single?, how many operands decide; .nil for an instruction that is not arithmetic or conversion */
  expose plans
  use arg m
  if \var("plans") then do
    plans=.directory~new
    do b over "FADD FSUB FMUL FDIV FSQRT FMADD FMSUB FNMADD FNMSUB FCFID FCFIDU"~makearray(" "); plans[b]=.array~of(b,.false); plans[b"S"]=.array~of(b,.true); end
    do b over "FRSP FCTIW FCTIWZ FCTIWU FCTIWUZ FCTID FCTIDZ FCTIDU FCTIDUZ FRIN FRIZ FRIP FRIM"~makearray(" "); plans[b]=.array~of(b,.false); end
  end
  return plans[m]
/* a program that is called starts with the modes of the ABI (round to nearest, no exception enabled) and status bits that nobody has set */
::method fpscrStart
  use arg known=.false
  if known then self~fpscrWrite(copies("0",32),copies("1",32))
  else self~fpscrWrite(copies("0",32),copies("0",24)copies("1",8))
::method fpscrWrite
  use arg bits,known
  v=x2d(b2x(bits))
  if self~at("FPSCR")\==v then self~set("FPSCR",v)
  if self~at("K.FPSCR.BITS")\==known then self~set("K.FPSCR.BITS",known)
  if known~pos("0")=0 then k="1111"
  else do; k=""; do j=3 to 0 by -1; k=k||(known~substr(j*8+1,8)~pos("0")=0); end; end
  if self~at("K.FPSCR")\==k then self~set("K.FPSCR",k)
::method fpscrBits
  return x2b(d2x(self~at("FPSCR"),8))
::method fpAt private                      /* a bit of FPSCR that decides something */
  use arg name
  p=wordpos(name,self~FPBITS)
  if self~at("K.FPSCR.BITS")~subchar(p)\=="1" then self~uninitialised("the bit" name "of FPSCR")
  return self~fpscrBits~subchar(p)
::method rounding private
  return self~fpAt("RN0")*2+self~fpAt("RN1")
::method fknown private                    /* is the whole register known? */
  use arg r
  return self~at("K."r)~pos("0")=0
/* VX and FEX are sums of other bits; a sum is known when a 1 is known in it, or all of it is */
::method summed private
  use arg bits,known
  if known~pos("0")=0 then do              /* every bit is known: the sums are plain */
    bits=bits~overlay((bits~substr(8,6)~pos("1")>0 | bits~substr(22,3)~pos("1")>0),3)
    return .array~of(bits~overlay((bitand(bits~substr(3,5),bits~substr(25,5))~pos("1")>0),2),known)
  end
  vx=self~anyOf(bits,known,"8 9 10 11 12 13 22 23 24")
  bits=bits~overlay(vx[1],3); known=known~overlay(vx[2],3)
  b=""; k=""
  do pair over .array~of("3 25","4 26","5 27","6 28","7 29")
    parse var pair x e
    bx=bits~subchar(x); be=bits~subchar(e); kx=known~subchar(x); ke=known~subchar(e)
    select
      when kx & ke then do; b=b||(bx & be); k=k"1"; end
      when (kx & \bx) | (ke & \be) then do; b=b"0"; k=k"1"; end       /* one of the two is known to be 0 */
      otherwise do; b=b"0"; k=k"0"; end
    end
  end
  fex="0"; kf="1"
  if pos("11",self~pairs(b,k))>0 then fex="1"; else if k~pos("0")>0 then kf="0"
  return .array~of(bits~overlay(fex,2),known~overlay(kf,2))
::method pairs private                     /* value and mark of each, side by side */
  use arg b,k
  t=""; do i=1 to b~length; t=t||b~subchar(i)||k~subchar(i)" "; end
  return t
::method anyOf private
  use arg bits,known,places
  one=.false; all=.true
  do p over places~makearray(" ")
    if known~subchar(p)=="1" then do; if bits~subchar(p)=="1" then one=.true; end
    else all=.false
  end
  if one then return .array~of("1","1")
  if all then return .array~of("0","1")
  return .array~of("0","0")
/* the exception bits that an instruction raised: each is set and stays; FX says that one of them went from 0 to 1 */
::method raise private
  use arg bits,known,names
  do n over names~makearray(" ")
    p=wordpos(n,self~FPBITS)
    was=bits~subchar(p); wasKnown=known~subchar(p)
    if wasKnown & was then iterate
    bits=bits~overlay("1",p); known=known~overlay("1",p)
    if wasKnown then do; bits=bits~overlay("1",1); known=known~overlay("1",1); end
    else if \(known~subchar(1) & bits~subchar(1)) then known=known~overlay("0",1)     /* it may have been 1 already: FX is then not known */
  end
  return .array~of(bits,known)
/* there is no trap handler: a program that enables an exception and meets it is stopped, by name */
::method trapCheck private
  use arg bits,known,d
  if known~subchar(2) & bits~subchar(2) then
    call fault "NOT_MODELLED","a floating-point exception that the program has enabled (FEX of FPSCR is 1 after" d["fop"]"): this chip has no trap for it","The enable bits VE OE UE ZE XE can be set and read; an exception that would trap stops the program here."
::method toCr1 private
  use arg d
  if d["Rc"]==1 then self~crSet(4,4,x2d(b2x(self~fpscrBits~left(4))),self~at("K.FPSCR.BITS")~left(4))
/* a result of the arithmetic goes to its register and to FPSCR */
::method settle private
  use arg d,r,single=.false,whole=.false
  known=self~at("K.FPSCR.BITS"); how=r~raised
  /* The short way: every bit of FPSCR is known, nothing or only XX is raised, no exception is enabled that it could meet.
     Then FR, FI and FPRF are new, XX and FX may be set, and no other bit moves. */
  if (how=="" | how=="XX") & whole==.false then if known~pos("0")=0 & r~classed & r~fr\=="?" then do
    old=self~at("FPSCR")
    if old%1073741824//2=0 & (how=="" | old%8//2=0) then do
      c=r~fprf; if c==.nil then c=self~floatUnit~classOf(r~bits,single)
      v=old-(old//524288%4096)*4096+(r~fr*64+r~fi*32+c)*4096
      if how=="XX" then if v%33554432//2=0 then do; v=v+33554432; if v<2147483648 then v=v+2147483648; end
      if v\==old then self~set("FPSCR",v)
      self~put(d["FRT"],r~bits); self~toCr1(d); return
    end
  end
  bits=self~fpscrBits
  if how\=="" then do; t=self~raise(bits,known,how); bits=t[1]; known=t[2]; end
  fr=r~fr; fi=r~fi
  if how~pos("VX")>0 | how~wordpos("ZX")>0 then do; fr=0; fi=0; end
  if fr=="?" then do; bits=bits~overlay("0",14); known=known~overlay("0",14); end
  else do; bits=bits~overlay(fr,14); known=known~overlay("1",14); end
  bits=bits~overlay(fi,15); known=known~overlay("1",15)
  if r~classed then do; bits=bits~overlay(x2b(d2x(self~floatUnit~classOf(r~bits,single),2))~right(5),16); known=known~overlay("11111",16); end
  else known=known~overlay("00000",16)     /* the book leaves FPRF undefined after a conversion to a whole number */
  t=self~summed(bits,known); self~fpscrWrite(t[1],t[2])
  self~trapCheck(t[1],t[2],d)
  if whole==32 then self~put(d["FRT"],r~bits,"11110000")     /* the upper half is undefined */
  else self~put(d["FRT"],r~bits)
  self~toCr1(d)
/* an operand that has no value in full: the result has none, and neither have the bits that the instruction would have set */
::method unknownResult private
  use arg d
  known=self~at("K.FPSCR.BITS")~overlay(copies("0",20),1)~overlay("000",22)
  self~fpscrWrite(self~fpscrBits,known)
  if d["FRT"]\==.nil then self~put(d["FRT"],0,"00000000")
  if d["BF"]\==.nil then self~crSet(d["BF"]*4,4,0,"0000")
  self~toCr1(d)
::method address private                   /* of a load or a store */
  use arg d,update,indexed
  if update then do
    if d["RA"]=="R0" then call fault "INVALID_FORM",d["fop"] "with" d["RA"] "as the base: the book calls this form invalid"
    a=self~need(d["RA"]," as an address")
  end
  else a=self~base(d)
  if indexed then a=wrap(a+self~need(d["RB"]," as an index"),8); else a=wrap(a+d["D"],8)
  return a
::method op_float
  use arg d
  m=d["fop"]; f=self~floatUnit
  plan=self~planOf(m)
  if plan\==.nil then do; self~arithmetic(d,m,f,plan); return; end
  select
    /* ---- loads and stores of a single, and of a whole number ---- */
    when wordpos(m,"LFS LFSU LFSX LFSUX")>0 then do
      a=self~address(d,m~pos("U")>0,m~right(1)=="X")
      w=self~memory~read(a,4)
      if self~memory~known~pos("0")>0 then self~put(d["FRT"],0,"00000000")
      else self~put(d["FRT"],f~fromSingleWord(c2d(w)))
      if m~pos("U")>0 then self~put(d["RA"],a)
    end
    when wordpos(m,"STFS STFSU STFSX STFSUX")>0 then do
      a=self~address(d,m~pos("U")>0,m~right(1)=="X")
      if \self~fknown(d["FRS"]) then self~memory~write(a,"00000000"x,"0000")
      else do
        w=f~toSingleWord(self~at(d["FRS"]))
        if w==.nil then self~memory~write(a,"00000000"x,"0000")      /* no single has this value: the book leaves the word undefined */
        else self~memory~write(a,d2c(w,4))
      end
      if m~pos("U")>0 then self~put(d["RA"],a)
    end
    when m=="STFIWX" then do
      a=self~address(d,.false,.true); v=self~copy(d["FRS"]); k=self~kx~left(4)~reverse
      self~memory~write(a,d2c(v//4294967296,4),k)
    end
    when m=="LFIWAX" | m=="LFIWZX" then do
      a=self~address(d,.false,.true); w=self~memory~read(a,4)
      if self~memory~known~pos("0")>0 then self~put(d["FRT"],0,"00000000")
      else do; v=c2d(w); if m=="LFIWAX" then if v>=2147483648 then v=v+18446744069414584320; self~put(d["FRT"],v); end
    end
    /* ---- the sign ---- */
    when wordpos(m,"FNEG FABS FNABS")>0 then do
      v=self~copy(d["FRB"]); k=self~kx; s=v%f~SIGN; v=v//f~SIGN
      if m=="FNEG" then s=1-s; else s=(m=="FNABS")          /* the byte with the sign has seven other bits: it is known as the source is */
      self~put(d["FRT"],s*f~SIGN+v,k); self~toCr1(d)
    end
    when m=="FCPSGN" then do
      a=self~copy(d["FRA"]); ka=self~kx; v=self~copy(d["FRB"]); k=self~kx
      self~put(d["FRT"],(a%f~SIGN)*f~SIGN+v//f~SIGN,k~left(7)||(k~right(1) & ka~right(1))); self~toCr1(d)
    end
    when m=="FSEL" then do
      if \self~fknown(d["FRA"]) then self~uninitialised(d["FRA"] "(FSEL chooses by it)")
      x=f~open(self~at(d["FRA"])); from=d["FRB"]
      if x[1]=="Z" | (pos(x[1],"FI")>0 & x[2]=0) then from=d["FRC"]
      v=self~copy(from); self~put(d["FRT"],v,self~kx); self~toCr1(d)
    end
    /* ---- FPSCR ---- */
    when m=="MFFS" then do
      k=""; kb=self~at("K.FPSCR.BITS")
      do j=3 to 0 by -1; k=k||(kb~substr(j*8+1,8)~pos("0")=0); end
      self~put(d["FRT"],self~at("FPSCR"),k"1111"); self~toCr1(d)
    end
    when m=="MTFSF" | m=="MTFSFI" then do
      bits=self~fpscrBits; known=self~at("K.FPSCR.BITS")
      if m=="MTFSFI" then do; flm=copies("0",d["BF"])"1"copies("0",7-d["BF"]); new=copies("0",d["BF"]*4)x2b(d2x(d["U"],1))copies("0",28-d["BF"]*4); nk=copies("1",32); end
      else do
        flm=x2b(d2x(d["FLM"],2)); v=self~copy(d["FRB"]); new=x2b(d2x(v//4294967296,8))
        nk=""; kk=self~kx; do j=4 to 1 by -1; nk=nk||copies(kk~subchar(j),8); end
      end
      do i=0 to 7
        if flm~subchar(i+1)=="1" then do; bits=bits~overlay(new~substr(i*4+1,4),i*4+1); known=known~overlay(nk~substr(i*4+1,4),i*4+1); end
      end
      t=self~summed(bits,known); self~control(t[1],t[2],d); self~toCr1(d)
    end
    when m=="MTFSB0" | m=="MTFSB1" then do
      bits=self~fpscrBits; known=self~at("K.FPSCR.BITS"); p=d["BT"]+1
      if p\=2 & p\=3 then do                 /* FEX and VX are sums: they cannot be set or cleared by themselves */
        if m=="MTFSB1" & wordpos(p,"4 5 6 7 8 9 10 11 12 13 22 23 24")>0 then do; t=self~raise(bits,known,self~FPBITS~word(p)); bits=t[1]; known=t[2]; end
        else do; bits=bits~overlay((m=="MTFSB1"),p); known=known~overlay("1",p); end
      end
      t=self~summed(bits,known); self~control(t[1],t[2],d); self~toCr1(d)
    end
    when m=="MCRFS" then do
      bits=self~fpscrBits; known=self~at("K.FPSCR.BITS"); i=d["BFA"]*4
      self~crSet(d["BF"]*4,4,x2d(b2x(bits~substr(i+1,4))),known~substr(i+1,4))
      do p=i+1 to i+4                        /* the exception bits that were copied are cleared; FEX, VX, FR, FI, FPRF and the modes stay */
        if wordpos(p,"1 4 5 6 7 8 9 10 11 12 13 22 23 24")>0 then do; bits=bits~overlay("0",p); known=known~overlay("1",p); end
      end
      t=self~summed(bits,known); self~fpscrWrite(t[1],t[2])
    end
    /* ---- compare ---- */
    when m=="FCMPU" | m=="FCMPO" then do
      if \self~fknown(d["FRA"]) | \self~fknown(d["FRB"]) then do; self~unknownResult(d); return; end
      c=f~compare(self~at(d["FRA"]),self~at(d["FRB"]),m=="FCMPO"); how=c[2]
      if how~pos("VXVC?")>0 then do; if self~fpAt("VE")=="1" then how="VXSNAN"; else how="VXSNAN VXVC"; end
      bits=self~fpscrBits; known=self~at("K.FPSCR.BITS")
      if how\=="" then do; t=self~raise(bits,known,how); bits=t[1]; known=t[2]; end
      code=x2b(d2x(wordpos(c[1],"UN EQ - GT - - - LT"),1))
      bits=bits~overlay(code,17); known=known~overlay("1111",17)
      t=self~summed(bits,known); self~fpscrWrite(t[1],t[2]); self~trapCheck(t[1],t[2],d)
      self~crSet(d["BF"]*4,4,x2d(b2x(code)))
    end
    otherwise call fault "NOT_MODELLED","the floating-point instruction" m
  end
/* ---- arithmetic and conversions ---- */
::method arithmetic private
  use arg d,m,f,plan
  base=plan[1]; single=plan[2]
  ok=.true; ra=d["FRA"]; rb=d["FRB"]; rc=d["FRC"]
  if ra\==.nil then ok=self~fknown(ra)
  if ok then if rb\==.nil then ok=self~fknown(rb)
  if ok then if rc\==.nil then ok=self~fknown(rc)
  /* An instruction for single precision wants operands that a single can hold: with others the book leaves the result and
     the status undefined (4.3.5.1), and what is undefined has no value here.  A compiler never does that: its singles
     come from LFS, FRSP and the single-precision instructions. */
  if ok & single & wordpos(base,"FCFID FCFIDU")=0 then do n over .array~of("FRA","FRB","FRC")
    if d[n]\==.nil then if \f~isSingle(self~at(d[n])) then ok=.false
  end
  if \ok then do; self~unknownResult(d); return; end
  if self~at("K.FPSCR.BITS")~right(3)=="111" then rn=self~at("FPSCR")//8          /* NI and RN are known: read them at once */
  else do; rn=self~rounding; if self~fpAt("NI")=="1" then rn=4; end
  if rn>3 then call fault "NOT_MODELLED","the non-IEEE mode (NI of FPSCR is 1): the book lets each processor decide what it does"
  b=0; if d["FRB"]\==.nil then b=self~at(d["FRB"])
  whole=.false
  select case base
    when "FADD" then r=f~add(self~at(d["FRA"]),b,rn,single)
    when "FSUB" then r=f~add(self~at(d["FRA"]),b,rn,single,.true)
    when "FMUL" then r=f~multiply(self~at(d["FRA"]),self~at(d["FRC"]),rn,single)
    when "FDIV" then r=f~divide(self~at(d["FRA"]),b,rn,single)
    when "FSQRT" then r=f~squareRoot(b,rn,single)
    when "FMADD" then r=f~multiplyAdd(self~at(d["FRA"]),self~at(d["FRC"]),b,rn,single)
    when "FMSUB" then r=f~multiplyAdd(self~at(d["FRA"]),self~at(d["FRC"]),b,rn,single,.true)
    when "FNMADD" then r=f~multiplyAdd(self~at(d["FRA"]),self~at(d["FRC"]),b,rn,single,.false,.true)
    when "FNMSUB" then r=f~multiplyAdd(self~at(d["FRA"]),self~at(d["FRC"]),b,rn,single,.true,.true)
    when "FRSP" then do; r=f~toSingle(b,rn); single=.true; end
    when "FCTIW" then do; r=f~toInteger(b,rn,32); whole=32; end
    when "FCTIWZ" then do; r=f~toInteger(b,1,32); whole=32; end
    when "FCTIWU" then do; r=f~toInteger(b,rn,32,.true); whole=32; end
    when "FCTIWUZ" then do; r=f~toInteger(b,1,32,.true); whole=32; end
    when "FCTID" then r=f~toInteger(b,rn,64)
    when "FCTIDZ" then r=f~toInteger(b,1,64)
    when "FCTIDU" then r=f~toInteger(b,rn,64,.true)
    when "FCTIDUZ" then r=f~toInteger(b,1,64,.true)
    when "FCFID" then r=f~fromInteger(b,rn,single)
    when "FCFIDU" then r=f~fromInteger(b,rn,single,.true)
    when "FRIN" then r=f~toWhole(b,4)
    when "FRIZ" then r=f~toWhole(b,1)
    when "FRIP" then r=f~toWhole(b,2)
    when "FRIM" then r=f~toWhole(b,3)
    otherwise call fault "NOT_MODELLED","the floating-point instruction" m
  end
  self~settle(d,r,single,whole)
/* what MTFSF, MTFSFI and MTFSB wrote: a mode that is not modelled, or an exception that is now enabled and set, stops the program */
::method control private
  use arg bits,known,d
  if known~subchar(30) & bits~subchar(30) then call fault "NOT_MODELLED","the non-IEEE mode (NI of FPSCR set to 1 by" d["fop"]"): the book lets each processor decide what it does"
  self~fpscrWrite(bits,known); self~trapCheck(bits,known,d)
