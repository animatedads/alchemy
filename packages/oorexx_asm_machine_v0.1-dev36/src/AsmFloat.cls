/* AsmFloat.cls - IEEE 754 binary32 and binary64 arithmetic, exact to the last bit, with whole numbers only.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Values go in and come out as their bit patterns, written as whole numbers.  The object holds what the
 * processor keeps in MXCSR: rounding, flush and denormal switches, and the flags raised so far.
 * Rules for NaN, minimum, maximum and underflow are those of SSE (Intel manual, volume 1, chapter 11). */
::options digits 60

/* what a format is made of: fraction bits, exponent bias, highest exponent field */
::class AsmFormat private
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute n get
::attribute f get                          /* fraction bits */
::attribute bias get
::attribute top get
::attribute hidden get                     /* 2**f */
::attribute sign get                       /* the sign bit */
::attribute inf get
::attribute quiet get
::attribute nan get                        /* the NaN an invalid operation gives */
::attribute low get                        /* exponent of the last bit of a denormal */
::method init
  expose n f bias top hidden sign inf quiet nan low
  use arg n
  if n=4 then do; f=23; bias=127; top=255; end
  else do; f=52; bias=1023; top=2047; end
  hidden=2**f; sign=2**(8*n-1); inf=top*hidden; quiet=hidden%2; nan=sign+inf+quiet; low=1-bias-f

::class AsmFloat public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::constant INVALID 1
::constant DENORMAL 2
::constant ZERODIVIDE 4
::constant OVERFLOW 8
::constant UNDERFLOW 16
::constant INEXACT 32
::attribute rounding                       /* 0 nearest even, 1 down, 2 up, 3 toward zero */
::attribute flush                          /* a tiny result becomes 0 */
::attribute denormalsAreZero
::method init
  expose rounding flush denormalsAreZero raised single double
  rounding=0; flush=.false; denormalsAreZero=.false
  raised=.directory~new; single=.AsmFormat~new(4); double=.AsmFormat~new(8)
::method begin                             /* rounding, flush, denormals, from MXCSR */
  expose rounding flush denormalsAreZero raised
  use arg mxcsr
  rounding=mxcsr%8192//4; flush=mxcsr%32768//2; denormalsAreZero=mxcsr%64//2
  raised~empty
::method flags                             /* raised since begin, as in MXCSR */
  expose raised
  v=0
  do k over raised~allIndexes; v=v+k; end
  return v
::method raise private
  expose raised
  use arg k
  raised[k]=1
::method format private
  expose single double
  use arg n
  if n=4 then return single
  return double
/* bits -> array(kind,sign,significand,exponent of its last bit); kind is Z zero, F finite, I infinite, N not a number */
::method open private
  expose denormalsAreZero
  use arg v,t,quietly=.false
  s=v%t~sign; v=v//t~sign; e=v%t~hidden; m=v//t~hidden
  if e=t~top then do
    if m=0 then return .array~of("I",s,0,0)
    return .array~of("N",s,m,0)
  end
  if e>0 then return .array~of("F",s,m+t~hidden,e-t~bias-t~f,.false)
  if m=0 then return .array~of("Z",s,0,0)
  if denormalsAreZero then return .array~of("Z",s,0,0)
  return .array~of("F",s,m,t~low,.true)     /* denormal */
::method isSignalling private
  use arg v,t
  v=v//t~sign
  return v>t~inf & v<t~inf+t~quiet
/* the NaN that goes on: the first operand if it is one, else the second; made quiet */
::method carryNan private
  use arg a,b,ka,kb,t
  if self~isSignalling(a,t) | self~isSignalling(b,t) then self~raise(self~INVALID)
  v=b
  if ka="N" then v=a
  if v//t~hidden<t~quiet then v=v+t~quiet
  return v
::method denormals private
  use arg x,y=.nil
  hit=.false
  if x[1]="F" then hit=x[5]
  if y\==.nil then if y[1]="F" then hit=hit | y[5]
  if hit then self~raise(self~DENORMAL)
/* sign, whole number>0, exponent, more: a non-zero rest below the last bit -> bits, rounded once */
::method pack private
  expose rounding flush
  use arg s,v,e,t,more=.false
  long=x2b(d2x(v))~strip("L","0")~length; p=t~f+1
  q=e+long-p                                /* exponent of the last bit when nothing limits it */
  tiny=(q<t~low)
  if tiny then do
    if q=t~low-1 then do                      /* rounding may still reach the smallest normal number */
      w=self~cut(s,v,q-e,more)
      if w[1]=t~hidden*2 then tiny=.false
    end
    q=t~low
  end
  w=self~cut(s,v,q-e,more); r=w[1]
  if tiny then if flush then do
    self~raise(self~UNDERFLOW); self~raise(self~INEXACT)
    return s*t~sign
  end
  if r=2*t~hidden then do; r=t~hidden; q=q+1; end
  if w[2] then do
    self~raise(self~INEXACT)
    if tiny then self~raise(self~UNDERFLOW)
  end
  if r<t~hidden then return s*t~sign+r       /* denormal, or zero */
  x=q+t~f+t~bias
  if x>=t~top then do
    self~raise(self~OVERFLOW); self~raise(self~INEXACT)
    if rounding=3 | (rounding=1 & s=0) | (rounding=2 & s=1) then return s*t~sign+t~inf-1
    return s*t~sign+t~inf
  end
  return s*t~sign+x*t~hidden+r-t~hidden
::method cut private                       /* v without its last n bits, rounded -> array(result, inexact) */
  expose rounding
  use arg s,v,n,more
  if n<=0 then return .array~of(v*2**(-n),more)
  if n>180 then do; r=0; d=1; h=2; end        /* far below half of the last bit */
  else do; m=2**n; r=v%m; d=v//m; h=m%2; end
  if d=0 & \more then return .array~of(r,.false)
  select
    when rounding=0 then if d>h | (d=h & (more | r//2=1)) then r=r+1
    when rounding=1 then r=r+s
    when rounding=2 then r=r+1-s
    otherwise nop
  end
  return .array~of(r,.true)

::method add
  use arg a,b,n
  t=self~format(n)
  return self~sum(a,b,t)
::method subtract
  use arg a,b,n
  t=self~format(n)
  y=self~open(b,t)
  if y[1]="N" then return self~sum(a,b,t)
  return self~sum(a,(b+t~sign)//(2*t~sign),t)
::method sum private
  expose rounding
  use arg a,b,t
  x=self~open(a,t); y=self~open(b,t)
  if x[1]="N" | y[1]="N" then return self~carryNan(a,b,x[1],y[1],t)
  if x[1]="I" & y[1]="I" then if x[2]\=y[2] then do
    self~raise(self~INVALID)
    return t~nan
  end
  self~denormals(x,y)
  if x[1]="I" then return a
  if y[1]="I" then return b
  if x[1]="Z" & y[1]="Z" then do
    if x[2]=y[2] then return x[2]*t~sign
    return (rounding=1)*t~sign
  end
  if x[1]="Z" then return self~pack(y[2],y[3],y[4],t)
  if y[1]="Z" then return self~pack(x[2],x[3],x[4],t)
  if x[4]<y[4] then do; z=x; x=y; y=z; end    /* x has the higher exponent */
  gap=x[4]-y[4]; e=y[4]; big=x[3]; small=y[3]
  if gap>120 then do                          /* the small one only decides the rounding */
    e=x[4]-120; gap=120; small=1; rest=.true
  end
  else rest=.false
  v=big*2**gap*(1-2*x[2])+small*(1-2*y[2])
  if v=0 then return (rounding=1)*t~sign
  return self~pack(v<0,abs(v),e,t)
::method multiply
  use arg a,b,n
  t=self~format(n); x=self~open(a,t); y=self~open(b,t); s=(x[2]\=y[2])
  if x[1]="N" | y[1]="N" then return self~carryNan(a,b,x[1],y[1],t)
  if (x[1]="I" & y[1]="Z") | (x[1]="Z" & y[1]="I") then do
    self~raise(self~INVALID)
    return t~nan
  end
  self~denormals(x,y)
  if x[1]="I" | y[1]="I" then return s*t~sign+t~inf
  if x[1]="Z" | y[1]="Z" then return s*t~sign
  return self~pack(s,x[3]*y[3],x[4]+y[4],t)
::method divide
  use arg a,b,n
  t=self~format(n); x=self~open(a,t); y=self~open(b,t); s=(x[2]\=y[2])
  if x[1]="N" | y[1]="N" then return self~carryNan(a,b,x[1],y[1],t)
  if x[1]=y[1] then if x[1]\="F" then do      /* 0/0, inf/inf */
    self~raise(self~INVALID)
    return t~nan
  end
  if y[1]="Z" & x[1]="F" then do
    self~raise(self~ZERODIVIDE)
    return s*t~sign+t~inf
  end
  self~denormals(x,y)
  if x[1]="I" | y[1]="Z" then return s*t~sign+t~inf
  if x[1]="Z" | y[1]="I" then return s*t~sign
  v=x[3]*2**110
  return self~pack(s,v%y[3],x[4]-110-y[4],t,v//y[3]>0)
::method squareRoot
  use arg a,n
  t=self~format(n); x=self~open(a,t)
  if x[1]="N" then return self~carryNan(a,a,"N","N",t)
  if x[1]="Z" then return x[2]*t~sign
  if x[2]=1 then do
    self~raise(self~INVALID)
    return t~nan
  end
  self~denormals(x)
  if x[1]="I" then return a
  k=120                                       /* enough bits for one correct rounding */
  if (x[4]-k)//2\=0 then k=k+1
  v=x[3]*2**k; r=2**((x2b(d2x(v))~strip("L","0")~length+1)%2)
  do forever                                  /* Newton, from above */
    q=(r+v%r)%2
    if q>=r then leave
    r=q
  end
  return self~pack(0,r,(x[4]-k)%2,t,r*r\=v)
/* SSE: the second operand comes back when either is NaN or both are zero */
::method minimum
  use arg a,b,n
  return self~choose(a,b,n,-1)
::method maximum
  use arg a,b,n
  return self~choose(a,b,n,1)
::method choose private
  use arg a,b,n,want
  t=self~format(n); c=self~order(a,b,t,.true)
  if c=want then return self~zeroed(a,t)
  return self~zeroed(b,t)
::method zeroed private                    /* the operand as the instruction saw it */
  use arg v,t
  x=self~open(v,t)
  if x[1]="Z" then return x[2]*t~sign
  return v
/* -1 less, 0 equal, 1 greater, 2 unordered.  loud: a quiet NaN is invalid too */
::method compare
  use arg a,b,n,loud=.false
  return self~order(a,b,self~format(n),loud)
::method order private
  use arg a,b,t,loud
  x=self~open(a,t); y=self~open(b,t)
  if x[1]="N" | y[1]="N" then do
    if loud | self~isSignalling(a,t) | self~isSignalling(b,t) then self~raise(self~INVALID)
    return 2
  end
  self~denormals(x,y)
  if x[1]="Z" then va=0
  else do; va=a//t~sign; if x[2] then va=-va; end
  if y[1]="Z" then vb=0
  else do; vb=b//t~sign; if y[2] then vb=-vb; end
  return sign(va-vb)
::method fromInteger                       /* a signed whole number */
  use arg v,n
  if v=0 then return 0
  return self~pack(v<0,abs(v),0,self~format(n))
/* to a signed integer of size bytes, as a bit pattern; what does not fit gives 80..00 */
::method toInteger
  expose rounding
  use arg a,n,size,truncate
  t=self~format(n); x=self~open(a,t); m=2**(8*size)
  if x[1]="Z" then return 0
  if x[1]="F" then if x[4]<=70 then do
    keep=rounding
    if truncate then rounding=3
    w=self~cut(x[2],x[3],-x[4],.false); rounding=keep
    v=w[1]
    if x[2] then v=-v
    if v>=-(m%2) & v<m%2 then do
      if w[2] then self~raise(self~INEXACT)
      if v<0 then v=v+m
      return v
    end
  end
  self~raise(self~INVALID)
  return m%2
::method convert                           /* from one format to the other */
  use arg a,from,to
  t=self~format(from); u=self~format(to); x=self~open(a,t)
  select case x[1]
    when "N" then do
      if self~isSignalling(a,t) then self~raise(self~INVALID)
      m=x[3]
      if u~f>t~f then m=m*2**(u~f-t~f)
      else m=m%2**(t~f-u~f)
      if m<u~quiet then m=m+u~quiet
      return x[2]*u~sign+u~inf+m
    end
    when "I" then return x[2]*u~sign+u~inf
    when "Z" then return x[2]*u~sign
    otherwise nop
  end
  self~denormals(x)
  return self~pack(x[2],x[3],x[4],u)

/* bits -> decimal text for a person: 17 digits for a double, 9 for a single, no trailing zeros */
::routine floatText public
  use arg v,n
  if n=4 then do; f=23; bias=127; top=255; show=9; end
  else do; f=52; bias=1023; top=2047; show=17; end
  s=""; h=2**(8*n-1)
  if v>=h then do; s="-"; v=v-h; end
  e=v%2**f; m=v//2**f
  if e=top then do
    if m=0 then return s"inf"
    return "nan"
  end
  if e=0 then do; if m=0 then return s"0"; e=1; end
  else m=m+2**f
  x=e-bias-f
  if x>=0 then d=m*2**x
  else d=m/2**(-x)
  numeric digits show
  do k=show-2 to show                         /* the shortest that is as good for reading */
    numeric digits k
    y=(d+0)/1
    numeric digits 60
    if abs(y-d)*2**60<abs(d)*2**(60-f-1) then leave
  end
  numeric digits show
  return s||y/1
