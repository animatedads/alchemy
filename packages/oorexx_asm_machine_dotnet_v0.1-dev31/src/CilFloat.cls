/* CilFloat.cls - oorexx_asm_machine_dotnet v0.1-dev7
 *
 * float32 and float64 of the CLI, exact to the last bit, with whole numbers only.  A value is its IEEE 754 bit pattern,
 * written as a whole number that is not negative: the same form as AsmFloat of oorexx_asm_machine has.
 *
 * Arithmetic (add, subtract, multiply, divide, square root, compare, one format to the other, from an integer) is done
 * by AsmFloat.cls of oorexx_asm_machine, used as it is, not copied.  Its rules for NaN are those of SSE, which is what
 * the .NET runtime runs on x64.
 *
 * What is here is what AsmFloat does not have and the CLI needs:
 *   the remainder (rem: fmod of C, always exact), floor, ceiling, truncate, round to even,
 *   the whole number in a float (conv.i4 and the others),
 *   the nearest float to a fraction of two whole numbers (cilFloatFromRatio: for text -> float, and int64 -> float32),
 *   the text the .NET runtime writes for a float: the shortest digits that give the same float back,
 *   the F and N formats, and Double.Parse.
 * Every rule of text here was read from the output of the .NET runtime 8.0.34 first (tests/assemblies/csharp9.cs).
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
::requires "AsmFloat.cls"
::options digits 2500

/* The one AsmFloat that does the arithmetic: round to nearest even, as the CLI has it. */
::class CilFloat public
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-31"
::method unit class
  expose unit
  if \var("UNIT") then unit=.AsmFloat~new
  return unit
/* ADD SUB MUL DIV REM of two floats of n bytes -> the bits of the result */
::method binary class
  use arg op,a,b,n
  u=self~unit
  select
    when op=="ADD" then return u~add(a,b,n)
    when op=="SUB" then return u~subtract(a,b,n)
    when op=="MUL" then return u~multiply(a,b,n)
    when op=="DIV" then return u~divide(a,b,n)
    otherwise return cilFloatRemainder(a,b,n)
  end
::method compare class                     /* -1 less, 0 equal, 1 greater, 2 unordered (one is NaN) */
  use arg a,b,n
  return self~unit~compare(a,b,n)
::method convert class                     /* float32 <-> float64 */
  use arg a,from,to
  if from=to then return a
  return self~unit~convert(a,from,to)
::method squareRoot class
  use arg a,n
  return self~unit~squareRoot(a,n)
::method nan class                         /* the NaN that 0/0 gives, and that Double.NaN is */
  use arg n
  if n=4 then return 4290772992            /* FFC00000 */
  return 18444492273895866368              /* FFF8000000000000 */
::method infinity class
  use arg n,negative=.false
  if n=4 then v=2139095040; else v=9218868437227405312
  if negative then v=v+2**(8*n-1)
  return v

/* bits -> array(kind, sign, m, e): kind Z zero, F finite (the value is m * 2**e, m a whole number above 0), I infinite, N not a number */
::routine cilFloatParts public
  use arg v,n
  numeric digits 40                            /* in this file each routine that is called often takes the digits it needs: see cilFloatDigits (dev29) */
  if n=4 then do; f=23; bias=127; top=255; end
  else do; f=52; bias=1023; top=2047; end
  h=2**(8*n-1); s=0
  if v>=h then do; s=1; v=v-h; end
  e=v%2**f; m=v//2**f
  if e=top then do
    if m=0 then return .array~of("I",s,0,0)
    return .array~of("N",s,m,0)
  end
  if e=0 then do
    if m=0 then return .array~of("Z",s,0,0)
    return .array~of("F",s,m,1-bias-f)
  end
  return .array~of("F",s,m+2**f,e-bias-f)
::routine cilBitLength                     /* of a whole number above 0 */
  use arg v
  numeric digits v~length+5
  x=v~d2x
  return (x~length-1)*4+x~left(1)~x2b~strip("L","0")~length
/* The float of n bytes that is nearest to num/den (whole numbers, den above 0), a tie to the even one.
   Too large is infinity; too small is a denormal or zero. */
::routine cilFloatFromRatio public
  use arg negative,num,den,n
  if n=4 then do; f=23; bias=127; top=255; end
  else do; f=52; bias=1023; top=2047; end
  signBit=0; if negative then signBit=2**(8*n-1)
  if num=0 then return signBit
  p=f+1; low=1-bias-f
  e=cilBitLength(num)-cilBitLength(den)-p
  numeric digits 60+num~length+den~length+abs(e)%3
  do forever                                   /* q = floor(num/den / 2**e) with p bits */
    if e>=0 then do; top_=num; bottom=den*2**e; end
    else do; top_=num*2**(-e); bottom=den; end
    q=top_%bottom
    if q>=2**p then do; e=e+1; iterate; end
    if q<2**(p-1) then if e>low then do; e=e-1; iterate; end
    leave
  end
  if e<low then do                             /* below the smallest exponent: a denormal, cut at the last bit there is */
    e=low; top_=num; bottom=den*2**(-e)
    if e<0 then do; top_=num*2**(-e); bottom=den; end
    q=top_%bottom
  end
  r=top_-q*bottom
  if 2*r>bottom | (2*r=bottom & q//2=1) then q=q+1
  if q>=2**p then do; q=q%2; e=e+1; end
  field=e+bias+f
  if q<2**(p-1) then return signBit+q          /* a denormal */
  if field>=top then return signBit+top*2**f
  return signBit+field*2**f+q-2**f
::routine cilFloatFromInteger public       /* the nearest float to a whole number */
  use arg v,n
  return cilFloatFromRatio(v<0,abs(v),1,n)
/* The whole number in a float, cut toward zero (conv.i4 and the others) -> the number, or "" for NaN and the infinities */
::routine cilFloatWhole public
  use arg v,n
  x=cilFloatParts(v,n)
  if x[1]=="Z" then return 0
  if x[1]\=="F" then return ""
  numeric digits 60+abs(x[4])
  if x[4]>=0 then w=x[3]*2**x[4]
  else w=x[3]%2**(-x[4])
  if x[2] then return -w
  return w
/* floor, ceiling, truncate, round (a tie to the even whole number).  A result that is zero keeps the sign of the value. */
::routine cilFloatToWhole public
  use arg how,v,n
  x=cilFloatParts(v,n)
  if x[1]\=="F" then return v
  if x[4]>=0 then return v
  numeric digits 60+abs(x[4])
  d=2**(-x[4]); q=x[3]%d; r=x[3]-q*d
  if r=0 then return v
  select
    when how=="FLOOR" then if x[2] then q=q+1
    when how=="CEILING" then if \x[2] then q=q+1
    when how=="ROUND" then if 2*r>d | (2*r=d & q//2=1) then q=q+1
    otherwise nop
  end
  return cilFloatFromRatio(x[2],q,1,n)
/* rem (III.3.55): fmod of C.  The result has the sign of the dividend and is always exact. */
::routine cilFloatRemainder public
  use arg a,b,n
  x=cilFloatParts(a,n); y=cilFloatParts(b,n)
  if x[1]=="N" | y[1]=="N" then return .CilFloat~unit~add(a,b,n)       /* the NaN goes through as an addition gives it */
  if x[1]=="I" | y[1]=="Z" then return .CilFloat~nan(n)
  if y[1]=="I" | x[1]=="Z" then return a
  e=min(x[4],y[4])
  numeric digits 60+abs(x[4])+abs(y[4])
  r=(x[3]*2**(x[4]-e))//(y[3]*2**(y[4]-e))
  if e>=0 then return cilFloatFromRatio(x[2],r*2**e,1,n)
  return cilFloatFromRatio(x[2],r,2**(-e),n)
/* The digits of a finite float that is not zero: the fewest that give the same float back, and of those the nearest;
   of two that are as near, the one whose last digit is even (460384.875 as float32 is 460384.88).
   -> array(digits, x): the value is d.ddd * 10**x */
::routine cilFloatDigits public
  use arg v,n
  x=cilFloatParts(v,n)
  numeric digits 60+abs(x[4])                  /* enough for each product here; with the 2500 of this file every step fills the memory (dev29) */
  if x[4]>=0 then do; num=x[3]*2**x[4]; den=1; end
  else do; num=x[3]; den=2**(-x[4]); end
  t=(num%den)~length-1                         /* the power of ten of the first digit, or one above it */
  if num<den then do
    t=-((den%num)~length)
    do while num*10**(-t)<den; t=t-1; end
    do while num*10**(-t)>=10*den; t=t+1; end
  end
  /* A number gives this float back when it lies less than half a step from it, or half a step and the float is even.  Below a
     power of two the step is half as large.  A number of k digits that does is also one of k+1, so k is found by halves (dev29). */
  m=x[3]; most=17; f=52; bias=1023; if n=4 then do; most=9; f=23; bias=127; end
  below=2; if m=2**f & x[4]>1-bias-f then below=1
  unit=1; if x[4]>=0 then unit=2**x[4]
  low=(4*m-below)*unit; high=(4*m+2)*unit; den4=4*den; even=(m//2=0)
  from=1; upTo=most; best=.nil
  do while from<=upTo
    k=(from+upTo)%2; s=t-k+1; found=.nil
    if s>=0 then do; a=num; p=10**s; b=den*p; l=low; h=high; p=p*den4; end
    else do; p=10**(-s); a=num*p; b=den; l=low*p; h=high*p; p=den4; end
    lo=a%b; r=a-lo*b
    first=lo; second=lo+1                      /* the nearer one first; as near as each other: the even one (the runtime does so) */
    if 2*r>b | (2*r=b & lo//2=1) then do; first=lo+1; second=lo; end
    do c over .array~of(first,second)
      if c=0 then iterate
      y=c*p
      if (y>l & y<h) | (even & (y=l | y=h)) then do; found=c; leave; end
    end
    if found==.nil then from=k+1
    else do; best=found; at=s; upTo=k-1; end
  end
  d=best~strip("T","0")
  return .array~of(d,best~length-1+at)
/* The text the .NET runtime writes for a float with no format (Double.ToString(), Console.WriteLine(double)):
   the shortest digits; plain when at most 17 digits (float32: 9) stand before the point and at most 3 zeros behind
   it before the first digit, else d.dddE+xx. */
::routine cilFloatText public
  use arg v,n
  x=cilFloatParts(v,n)
  sign=""; if x[2] then sign="-"
  select
    when x[1]=="N" then return "NaN"
    when x[1]=="I" then return sign"Infinity"
    when x[1]=="Z" then return sign"0"
    otherwise nop
  end
  parse value cilFloatDigits(v,n)~toString("L"," ") with d e
  most=17; if n=4 then most=9
  k=d~length; at=e+1                           /* at: how many digits stand before the point */
  if at>most | at< -3 then do
    t=d~left(1)
    if k>1 then t=t"."d~substr(2)
    if e<0 then return sign||t"E-"right(-e,max(2,length(-e)),"0")
    return sign||t"E+"right(e,max(2,length(e)),"0")
  end
  if at<=0 then return sign"0."copies("0",-at)d
  if at>=k then return sign||d||copies("0",at-k)
  return sign||d~left(at)"."d~substr(at+1)
/* The F format: a float with a fixed number of digits behind the point, rounded from its exact value, a tie to the
   even digit.  groups: the N format, with a comma between each three digits before the point. */
::routine cilFloatFixed public
  use arg v,n,decimals,groups=.false
  x=cilFloatParts(v,n)
  sign=""; if x[2] then sign="-"
  if x[1]=="N" then return "NaN"
  if x[1]=="I" then return sign"Infinity"
  if x[1]=="Z" then do; num=0; den=1; end
  else if x[4]>=0 then do; num=x[3]*2**x[4]; den=1; end
  else do; num=x[3]; den=2**(-x[4]); end
  return sign||cilFixedText(num*10**decimals,den,decimals,groups)
/* A whole number of units of 10**-decimals, given as a fraction, rounded to even and written with its point. */
::routine cilFixedText public
  use arg a,b,decimals,groups
  q=a%b; r=a-q*b
  if 2*r>b | (2*r=b & q//2=1) then q=q+1
  t=q
  if t~length<=decimals then t=copies("0",decimals+1-t~length)t
  whole=t~left(t~length-decimals); part=t~right(decimals)
  if groups then do
    g=""
    do while whole~length>3
      g=","whole~right(3)g; whole=whole~left(whole~length-3)
    end
    whole=whole||g
  end
  if decimals=0 then return whole
  return whole"."part
/* Double.Parse and Single.Parse with the culture that has no country -> the bits; "" when the text is no number;
   "NM" for a text the runtime takes and this does not (a comma between thousands). */
::routine cilFloatParse public
  use arg text,n
  t=text~translate("     ","090A0B0C0D"x)~strip
  if t=="" then return ""
  low=t~lower
  if low=="nan" then return .CilFloat~nan(n)
  if low=="infinity" then return .CilFloat~infinity(n)
  if low=="-infinity" then return .CilFloat~infinity(n,.true)
  if t~pos(",")>0 then return "NM"
  negative=.false
  if t~left(1)=="-" then do; negative=.true; t=t~substr(2); end
  else if t~left(1)=="+" then t=t~substr(2)
  parse upper var t mantissa "E" exponent
  if t~upper~pos("E")>0 then do
    es=""
    if exponent~left(1)=="+" then exponent=exponent~substr(2)
    else if exponent~left(1)=="-" then do; es="-"; exponent=exponent~substr(2); end
    if exponent=="" | verify(exponent,"0123456789")>0 then return ""
    if exponent~length>6 then exponent=999999
    exponent=es||exponent
  end
  else exponent=0
  parse var mantissa whole "." part
  if mantissa~countStr(".")>1 then return ""
  if whole||part=="" then return ""
  if verify(whole||part,"0123456789")>0 then return ""
  digits_=(whole||part)~strip("L","0")
  if digits_=="" then do
    if negative then return 2**(8*n-1)
    return 0
  end
  x=exponent-part~length                       /* the value is digits_ * 10**x */
  if digits_~length+x>400 then return .CilFloat~infinity(n,negative)
  if digits_~length+x< -400 then do
    if negative then return 2**(8*n-1)
    return 0
  end
  if digits_~length>400 then return "NM"
  if x>=0 then return cilFloatFromRatio(negative,digits_*10**x,1,n)
  return cilFloatFromRatio(negative,digits_,10**(-x),n)
