/* CilMath.cls - oorexx_asm_machine_dotnet v0.1-dev9
 *
 * The functions of System.Math and System.MathF that have no exact result: Pow, Exp, Log, Log2, Log10, Sin, Cos, Tan,
 * Asin, Acos, Atan, Atan2, Sinh, Cosh, Tanh, Asinh, Acosh, Atanh, Cbrt.
 *
 * What the chip gives is the correctly rounded result: the float that is nearest to the true value of the function,
 * a tie to the even one.  That is one answer on every machine, and it needs no C library.
 * The .NET runtime takes these functions from the C library of the machine it runs on.  IEEE 754 and ECMA-335 do not
 * lay down the last bit of them, so a runtime may give the float next to this one (class: permitted variation).
 * tests/witness/real_dotnet.rex counts how often the runtime in front of it does.
 * The special cases (NaN, the infinities, the zeros, what is outside the domain) are laid down (C Annex F), are the
 * same on every runtime measured, and are exact here.
 *
 * How: the value is worked out in the decimal arithmetic of Rexx with d digits.  If the value less its error and the
 * value plus its error round to the same float, that float is the result.  If not, 60 digits more are taken
 * (the way of Ziv).  It ends, because the true value is never half-way between two floats: where a result can be a
 * fraction of whole numbers (Pow of a whole power, of a square) it is worked out with whole numbers and no error.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::options digits 2500

::class CilMath public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-31"
::constant names "Pow Exp Log Log2 Log10 Sin Cos Tan Asin Acos Atan Atan2 Sinh Cosh Tanh Asinh Acosh Atanh Cbrt"
::method table class
  expose table
  if \var("TABLE") then table=.directory~new
  return table
/* PI, LN2 or LN10 with d digits or more.  Kept, by the hundred digits: a constant is worked out once. */
::method constant class
  use arg name,d
  t=self~table; step=((d+99)%100)*100; key=name step
  if \t~hasIndex(key) then do
    select
      when name=="PI" then t[key]=cilMathPi(step)
      when name=="LN2" then t[key]=cilMathLn2(step)
      otherwise t[key]=cilMathLn(10,step+10)
    end
  end
  return t[key]
/* How many times more digits had to be taken, since the start: for the tests. */
::method retries class
  expose retries
  if \var("RETRIES") then retries=0
  return retries
::method countRetry class
  expose retries
  if \var("RETRIES") then retries=0
  retries=retries+1

/* name: one of names.  a, b: the bits of the arguments, floats of n bytes (b is .nil but for Pow and Atan2;
   Atan2 takes y first, as Math.Atan2 does).  runtime: the .NET the program is run as, 8 to 11.  -> the bits of the result
   slack is for the tests: the error is taken as 10**slack times what it is, so that more digits are needed often. */
::method evaluate class
  use arg name,a,b,n,runtime=8,slack=0
  x=cilFloatParts(a,n); y=.nil
  if b\==.nil then y=cilFloatParts(b,n)
  r=self~special(name,x,y,a,b,n,runtime)
  if r\==.nil then return r
  d=60
  do while d<=1200
    v=self~value(name,x,y,d)
    if v=0 then return 0
    r=cilMathRound(v<0,abs(v),d-slack,n)
    if r\=="" then return r
    self~countRetry
    d=d+60
  end
  call fault "NOT_MODELLED","Math."name": 1200 digits do not decide the last bit","This is a defect of CilMath.cls; say which arguments: "a~d2x b~string
  return .nil

/* The results that are laid down or exact. -> the bits, or .nil when the value has to be worked out */
::method special class
  use arg name,x,y,a,b,n,runtime=8
  f=.CilFloat; kx=x[1]; neg=x[2]
  one=cilFloatFromRatio(.false,1,1,n); nan=f~nan(n)
  /* outside the domain: the NaN that the runtime gives on Linux x64 (measured on .NET 8 to 11) - without the sign
     bit from Log, Log2, Log10, Asin and Acos, with it from the others.  Which NaN is not laid down.
     Personality: MathF.Log and MathF.Log2 of .NET 10 and 11 give the one with the sign bit. */
  if wordpos(name,"Log Log2 Log10 Asin Acos")>0 then nan=nan-2**(8*n-1)
  if n=4 & runtime>=10 then if name=="Log" | name=="Log2" then nan=f~nan(n)
  if name=="Pow" then return self~powSpecial(x,y,a,b,n)
  if name=="Atan2" then do                 /* x here is the first argument of Math.Atan2: y of the point */
    ky=y[1]
    if kx=="N" | ky=="N" then return f~unit~add(a,b,n)
    if kx=="Z" then do
      if y[2] then return .nil             /* +-pi */
      return a
    end
    if ky=="I" then if kx=="F" then do
      if y[2] then return .nil             /* +-pi */
      return neg*2**(8*n-1)
    end
    return .nil
  end
  if kx=="N" then return f~unit~add(a,a,n)
  zero=(kx=="Z"); inf=(kx=="I")
  select
    when name=="Sin" | name=="Tan" then do
      if zero then return a
      if inf then return nan
    end
    when name=="Cos" then do
      if zero then return one
      if inf then return nan
    end
    when name=="Asin" then do
      if zero then return a
      if inf then return nan
      if cilMathAboveOne(x)>0 then return nan
    end
    when name=="Acos" then do
      if inf then return nan
      c=cilMathAboveOne(x)
      if c>0 then return nan
      if c=0 then if \neg then return 0
    end
    when name=="Atan" | name=="Asinh" | name=="Cbrt" then do
      if zero then return a
      if inf then if name\=="Atan" then return a
    end
    when name=="Sinh" then do
      if zero | inf then return a
      if cilMathAbove(x,800) then return f~infinity(n,neg)
    end
    when name=="Cosh" then do
      if zero then return one
      if inf then return f~infinity(n)
      if cilMathAbove(x,800) then return f~infinity(n)
    end
    when name=="Tanh" then do
      if zero then return a
      if inf then return cilFloatFromRatio(neg,1,1,n)
      if cilMathAbove(x,25) then return cilFloatFromRatio(neg,1,1,n)
    end
    when name=="Acosh" then do
      if inf then if \neg then return a
      if zero | neg | inf then return nan
      c=cilMathAboveOne(x)
      if c<0 then return nan
      if c=0 then return 0
    end
    when name=="Atanh" then do
      if zero then return a
      if inf then return nan
      c=cilMathAboveOne(x)
      if c>0 then return nan
      if c=0 then return f~infinity(n,neg)
    end
    when name=="Log" | name=="Log2" | name=="Log10" then do
      if zero then return f~infinity(n,.true)
      if neg then return nan
      if inf then return a
      if cilMathAboveOne(x)=0 then return 0
    end
    when name=="Exp" then do
      if zero then return one
      if inf then do
        if neg then return 0
        return a
      end
      if cilMathAbove(x,800) then do
        if neg then return 0
        return f~infinity(n)
      end
    end
    otherwise nop
  end
  return .nil

/* Pow (C Annex F.10.4.4), and the powers that are a fraction of whole numbers. */
::method powSpecial class
  use arg x,y,a,b,n
  f=.CilFloat; kx=x[1]; ky=y[1]
  one=cilFloatFromRatio(.false,1,1,n)
  if ky=="Z" then return one
  if kx=="F" then if \x[2] then if cilMathAboveOne(x)=0 then return one
  if kx=="N" | ky=="N" then return f~unit~add(a,b,n)
  odd=.false; whole=.false                 /* is y a whole number, and an odd one? */
  if ky=="F" then do
    if y[4]>=0 then do; whole=.true; odd=(y[4]=0 & y[3]//2=1); end
    else if y[3]//2**(-y[4])=0 then do; whole=.true; odd=((y[3]%2**(-y[4]))//2=1); end
  end
  yNeg=y[2]; negative=(x[2] & odd)
  if ky=="I" then do
    if kx=="Z" then do; if yNeg then return f~infinity(n); return 0; end
    if kx=="I" then do; if yNeg then return 0; return f~infinity(n); end
    c=cilMathAboveOne(x)
    if c=0 then return one                 /* -1 to an infinite power */
    if (c>0)==yNeg then return 0
    return f~infinity(n)
  end
  if kx=="Z" then do
    if yNeg then return f~infinity(n,negative)
    return negative*2**(8*n-1)
  end
  if kx=="I" then do
    if yNeg then return negative*2**(8*n-1)
    return f~infinity(n,negative)
  end
  if x[2] then if \whole then return f~nan(n)
  /* both are finite and not zero.  x = mx * 2**ex and y = my * 2**ey, mx and my odd */
  mx=x[3]; ex=x[4]; my=y[3]; ey=y[4]
  do while mx//2=0; mx=mx%2; ex=ex+1; end
  do while my//2=0; my=my%2; ey=ey+1; end
  do while ey<0                            /* a power with halves in it: exact only of a square */
    if ex//2\=0 then return .nil
    s=cilMathWholeRoot(mx)
    if s*s\=mx then return .nil
    mx=s; ex=ex%2; ey=ey+1
  end
  if ey>40 then return .nil
  w=my*2**ey
  if mx=1 then do
    if w*abs(ex)>3000 then do
      if (ex<0)==yNeg then return f~infinity(n,negative)
      return negative*2**(8*n-1)
    end
    k=w*ex; if yNeg then k=-k
    if k>=0 then return cilFloatFromRatio(negative,2**k,1,n)
    return cilFloatFromRatio(negative,1,2**(-k),n)
  end
  if yNeg then return .nil                 /* 1 / an odd number: never a float, never half-way */
  if w*cilMathBitLength(mx)>4000 | w*abs(ex)>3000 then return .nil
  k=w*ex
  if k>=0 then return cilFloatFromRatio(negative,mx**w*2**k,1,n)
  return cilFloatFromRatio(negative,mx**w,2**(-k),n)

/* The value with d good digits, as a number of Rexx with its sign.  The special cases are gone before. */
::method value class
  use arg name,x,y,d
  w=d+10
  numeric digits w
  neg=x[2]; kx=x[1]
  select
    when name=="Sin" | name=="Cos" | name=="Tan" then do
      sc=cilMathSinCos(x,w)
      if name=="Cos" then return sc[2]
      if name=="Sin" then v=sc[1]; else v=sc[1]/sc[2]
    end
    when name=="Asin" then do
      u=cilMathDecimal(x,w)
      if u=1 then v=.CilMath~constant("PI",w)/2
      else v=cilMathAtan(u/cilMathSqrt((1-u)*(1+u),w),w)
    end
    when name=="Acos" then do
      u=cilMathDecimal(x,w); if neg then u=-u
      if u=-1 then return .CilMath~constant("PI",w)
      return 2*cilMathAtan(cilMathSqrt((1-u)/(1+u),w),w)
    end
    when name=="Atan" then do
      if kx=="I" then v=.CilMath~constant("PI",w)/2
      else v=cilMathAtan(cilMathDecimal(x,w),w)
    end
    when name=="Atan2" then do             /* x is y of the point, y is x of the point */
      pi=.CilMath~constant("PI",w)
      select
        when kx=="Z" then v=pi
        when kx=="I" & y[1]=="I" then do; v=pi/4; if y[2] then v=3*v; end
        when kx=="I" | y[1]=="Z" then v=pi/2
        when y[1]=="I" then v=pi
        otherwise
          v=cilMathAtan(cilMathDecimal(x,w)/cilMathDecimal(y,w),w)
          if y[2] then v=pi-v
      end
    end
    when name=="Sinh" | name=="Cosh" | name=="Tanh" then do
      u=cilMathDecimal(x,w)
      if u<0.5 then do
        s=u; t=u; u2=u*u; small="1E-"||(w+2)
        do j=1 until t<s*small
          t=t*u2/((2*j)*(2*j+1)); s=s+t
        end
        c=cilMathSqrt(1+s*s,w)
      end
      else do
        e=cilMathExp(u,w); s=(e-1/e)/2; c=(e+1/e)/2
      end
      if name=="Cosh" then return c
      if name=="Sinh" then v=s; else v=s/c
    end
    when name=="Asinh" then do
      u=cilMathDecimal(x,w)
      if u<0.1 then do
        s=u; t=u; u2=u*u; c=1; small="1E-"||(w+2)
        do j=1 until abs(t)<s*small
          c=c*(2*j-1)/(2*j); t=-t*u2; s=s+c*t/(2*j+1)
        end
        v=s
      end
      else v=cilMathLn(u+cilMathSqrt(u*u+1,w),w)
    end
    when name=="Acosh" then do
      u=cilMathDecimal(x,w)
      t=(u-1)+cilMathSqrt((u-1)*(u+1),w)
      return cilMathLn1p(t,w)
    end
    when name=="Atanh" then do
      u=cilMathDecimal(x,w)
      v=cilMathLn1p(2*u/(1-u),w)/2
    end
    when name=="Log" then return cilMathLn(cilMathDecimal(x,w),w)
    when name=="Log2" then return cilMathLn(cilMathDecimal(x,w),w)/.CilMath~constant("LN2",w)
    when name=="Log10" then return cilMathLn(cilMathDecimal(x,w),w)/.CilMath~constant("LN10",w)
    when name=="Exp" then do
      u=cilMathDecimal(x,w); if neg then u=-u
      return cilMathExp(u,w)
    end
    when name=="Cbrt" then v=cilMathExp(cilMathLn(cilMathDecimal(x,w),w)/3,w)
    when name=="Pow" then do
      t=cilMathLn(cilMathDecimal(x,w),w)*cilMathDecimal(y,w); if y[2] then t=-t
      neg=.false
      if x[2] then do                      /* y is a whole number here: odd gives a result below zero */
        if y[4]=0 then neg=(y[3]//2=1)
        else if y[4]<0 then neg=((y[3]%2**(-y[4]))//2=1)
      end
      if t>800 then v="1E+500"
      else if t<-800 then v="1E-500"
      else v=cilMathExp(t,w)
    end
    otherwise call fault "NOT_MODELLED","Math."name
  end
  if neg then return -v
  return v

/* ---------- the arithmetic ---------- */

/* v above 0 with a relative error below 10**(5-d) -> the bits of the float of n bytes, or "" when d digits do not decide */
::routine cilMathRound public
  use arg negative,v,d,n
  numeric digits d+20
  e=v*("1E-"||(d-5))
  one=cilMathBits(negative,v-e,n)
  if one==cilMathBits(negative,v+e,n) then return one
  return ""
/* The float of n bytes nearest to the number of Rexx v, v above 0. */
::routine cilMathBits public
  use arg negative,v,n
  if v<"1E-400" then return negative*2**(8*n-1)
  if v>"1E+400" then return .CilFloat~infinity(n,negative)
  parse upper var v m "E" ex
  if ex=="" then ex=0
  parse var m ip "." fp
  ex=ex-fp~length; num=ip||fp
  if ex>=0 then return cilFloatFromRatio(negative,num*10**ex,1,n)
  return cilFloatFromRatio(negative,num,10**(-ex),n)
/* |x| of the parts of a float, with d digits: exact when it has no more. */
::routine cilMathDecimal public
  use arg x,d
  numeric digits d
  if x[4]>=0 then return x[3]*2**x[4]
  return x[3]/2**(-x[4])
/* |x| against 1: -1 below, 0 equal, 1 above.  Exact. */
::routine cilMathAboveOne public
  use arg x
  if x[4]>=0 then return sign(x[3]*2**x[4]-1)
  return sign(x[3]-2**(-x[4]))
::routine cilMathAbove public             /* is |x| above the whole number k? */
  use arg x,k
  if x[4]>=0 then return x[3]*2**x[4]>k
  return x[3]>k*2**(-x[4])
::routine cilMathBitLength public
  use arg v
  h=v~d2x
  return (h~length-1)*4+h~left(1)~x2b~strip("L","0")~length
::routine cilMathWholeRoot public         /* the whole number below or at the square root of the whole number v */
  use arg v
  if v<2 then return v
  g=2**((cilMathBitLength(v)+1)%2)
  do forever
    h=(g+v%g)%2
    if h>=g then return g
    g=h
  end
::routine cilMathLn2 public
  use arg d
  numeric digits d+10
  s=0; t=1/3; small="1E-"||(d+12)
  do j=1 by 2 while t>small
    s=s+t/j; t=t/9
  end
  return 2*s
::routine cilMathPi public                 /* Machin: 16 atan(1/5) - 4 atan(1/239) */
  use arg d
  numeric digits d+10
  return 16*cilMathAtanInverse(5,d+10)-4*cilMathAtanInverse(239,d+10)
::routine cilMathAtanInverse
  use arg k,d
  numeric digits d
  s=0; t=1/k; k2=k*k; sg=1; small="1E-"||(d+2)
  do j=1 by 2 while t>small
    s=s+sg*t/j; t=t/k2; sg=-sg
  end
  return s
/* e**t, |t| below 1000 */
::routine cilMathExp public
  use arg t,d
  numeric digits d
  if t=0 then return 1
  ln2=.CilMath~constant("LN2",d)
  q=t/ln2; k=0
  if q>=0.5 then k=(2*q+1)%2               /* the nearest whole number */
  if q<=-0.5 then k=-((1-2*q)%2)
  r=t-k*ln2
  s=1; term=1; small="1E-"||(d+2)
  do j=1 until abs(term)<small
    term=term*r/j; s=s+term
  end
  if k>=0 then return s*2**k
  return s/2**(-k)
/* ln u, u above 0.  Exact where it has to be: u near 1 is not scaled. */
::routine cilMathLn public
  use arg u,d
  numeric digits d
  k=0
  do p=10 to 0 by -1
    j=2**p; s=2**j
    do while u>=s; u=u/s; k=k+j; end
    do while u*s<=1; u=u*s; k=k-j; end
  end
  if u>1.42 then do; u=u/2; k=k+1; end
  if u<0.70 then do; u=u*2; k=k-1; end
  r=cilMathAtanhSeries((u-1)/(u+1),d)*2
  if k=0 then return r
  return k*.CilMath~constant("LN2",d)+r
/* ln(1+t), t above 0, without the loss that 1+t has when t is small */
::routine cilMathLn1p public
  use arg t,d
  numeric digits d
  if t>0.5 then return cilMathLn(1+t,d)
  return cilMathAtanhSeries(t/(2+t),d)*2
::routine cilMathAtanhSeries               /* z + z**3/3 + z**5/5 ..., |z| below 0.5 */
  use arg z,d
  numeric digits d
  if z=0 then return 0
  s=z; t=z; z2=z*z; small="1E-"||(d+2)
  do j=3 by 2 until abs(t)<abs(s)*small
    t=t*z2; s=s+t/j
  end
  return s
::routine cilMathSqrt public
  use arg u,d
  numeric digits d
  if u=0 then return 0
  k=0; v=u
  do p=9 to 0 by -1
    j=2**p; s=4**j
    do while v>=s; v=v/s; k=k+j; end
    do while v*s<=1; v=v*s; k=k-j; end
  end
  g=1; small="1E-"||(d-3)
  do 80
    h=(g+v/g)/2
    if abs(h-g)<h*small then do; g=h; leave; end
    g=h
  end
  g=(g+v/g)/2
  if k>=0 then return g*2**k
  return g/2**(-k)
/* atan u, u not below 0 */
::routine cilMathAtan public
  use arg u,d
  numeric digits d
  if u=0 then return 0
  if u>1 then return .CilMath~constant("PI",d)/2-cilMathAtan(1/u,d)
  f=1
  do while u>0.2
    u=u/(1+cilMathSqrt(1+u*u,d)); f=f*2
  end
  s=u; t=u; u2=u*u; small="1E-"||(d+2)
  do j=3 by 2 until abs(t)<s*small
    t=-t*u2; s=s+t/j
  end
  return f*s
/* The sine and the cosine of |x|, x in the parts of a float of any size. -> array(sin, cos)
   The whole part of x is taken away with as many digits of pi as it has itself, and 25 more: the nearest a float64
   comes to a multiple of pi/2 is about 1E-19 of itself. */
::routine cilMathSinCos public
  use arg x,d
  bits=cilMathBitLength(x[3])+x[4]
  extra=0; if bits>0 then extra=(bits*302)%1000+2
  w=d+extra+25
  numeric digits w
  if x[4]>=0 then u=x[3]*2**x[4]; else u=x[3]/2**(-x[4])
  half=.CilMath~constant("PI",w)/2
  q=(2*u/half+1)%2                         /* the nearest whole number of quarter turns */
  r=u-q*half; quarter=q//4
  numeric digits d
  r2=r*r; s=r; t=r; c=1; tc=1; small="1E-"||(d+2)
  do j=1 until abs(tc)<small
    tc=-tc*r2/((2*j-1)*(2*j)); c=c+tc
    t=-t*r2/((2*j)*(2*j+1)); s=s+t
  end
  select case quarter
    when 0 then return .array~of(s,c)
    when 1 then return .array~of(c,-s)
    when 2 then return .array~of(-s,-c)
    otherwise return .array~of(-c,s)
  end
