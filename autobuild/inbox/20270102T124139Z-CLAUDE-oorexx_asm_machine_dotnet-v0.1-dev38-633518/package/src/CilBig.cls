/* CilBig.cls - oorexx_asm_machine_dotnet v0.1-dev34
 *
 * The whole numbers of any length behind System.Numerics.BigInteger.  ooRexx has them already: NUMERIC DIGITS as long as the
 * number.  guest/Big.cs holds the digits as a text and asks here, by Alchemy.Kernel.Big(what, a, b, c): texts in, a text out.
 * Bits are those of two's complement, as .NET has them.  Measured: tests/assemblies/csharp127.cs and csharp128.cs.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilFormat.cls"
::options digits 30

::class CilBig public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2027-01-01"
::constant LONGEST 30000                     /* digits: a longer number is refused, before the memory and the time are used */
::method serve class                         /* env: the surroundings.  -> a text */
  use arg env,what,a,b,c
  if wordpos(c,"S U s u")>0 then return self~cut(self~serve(env,what,a,b,""),c)      /* of 128 bits */
  numeric digits max(20,a~length+b~length+5)
  select case what
    when "add" then return a+b
    when "sub" then return a-b
    when "mul" then do; if a~length+b~length>self~LONGEST then self~tooLong("a product"); return a*b; end
    when "div" then return a%b
    when "rem" then return a//b
    when "cmp" then return (a-b)~sign
    when "neg" then return 0-a
    when "abs" then return abs(a)
    when "not" then return -1-a
    when "norm" then return trunc(a)           /* 007, +5, -0 and 12.9 */
    when "and" then return self~bits("bitAnd",a,b)
    when "or" then return self~bits("bitOr",a,b)
    when "xor" then return self~bits("bitXor",a,b)
    when "shl" then do
      if b*0.30103+a~length>self~LONGEST then self~tooLong("a shift by" b)
      numeric digits a~length+b%3+10
      return a*2**b
    end
    when "shr" then do                         /* toward minus infinity */
      if b>a~length*4+4 then return (a>=0)-1
      numeric digits a~length+b%3+10
      return self~down(a,2**b)
    end
    when "shru" then return self~unsignedShift(a,b,c)
    when "pow" then do
      if b=0 then return 1
      if abs(a)<=1 then do; if b//2=0 then return abs(a); return a; end
      if (abs(a)~length)*b>self~LONGEST*4 then self~tooLong("a power with the exponent" b)
      numeric digits abs(a)~length*b+5
      return a**b
    end
    when "modpow" then do                      /* the sign is that of the power, as // has it */
      numeric digits 2*max(a~length,c~length)+5; m=abs(c)
      r=1//m; x=abs(a)//m; n=b; numeric digits max(digits(),b~length+5)
      do while n>0
        if n//2=1 then r=r*x//m
        n=n%2; if n>0 then x=x*x//m
      end
      if a<0 & b//2=1 then return 0-r
      return r
    end
    when "gcd" then do
      x=abs(a); y=abs(b)
      do while y\=0; t=x//y; x=y; y=t; end
      return x
    end
    when "hex" then return self~hexOf(a)       /* whole bytes of two's complement, as few as say the sign, the highest first */
    when "unhex" then do; numeric digits a~length*2+5; return a~x2d(a~length); end      /* the first digit says the sign */
    when "bits" then return self~bitLength(abs(a))
    when "toDouble" then do
      if env~cpu~program~runtime>=11 then return cilFloatFromInteger(a,8)
      n=self~bitLength(abs(a)); if n<=53 then return cilFloatFromInteger(a,8)
      numeric digits max(40,a~length+5); p=2**(n-53)      /* until .NET 10 the bits that have no room are cut */
      if n>1024 then return cilFloatFromInteger(a,8)
      return cilFloatFromInteger((a%p)*p,8)
    end
    when "fromDouble" then do                  /* a: the bits */
      numeric digits 800
      p=cilFloatParts(a,8); if p[1]=="I" | p[1]=="N" then return p[1]
      if p[1]=="Z" then return 0
      n=p[3]; if p[4]>=0 then n=n*2**p[4]; else n=n%2**(-p[4])
      if p[2] then n=0-n
      return n
    end
    when "top" then do                         /* the highest 64 bits of a number above 0, for the logarithm */
      n=self~bitLength(a); numeric digits max(40,a~length+25)
      if n>64 then return a%2**(n-64)
      return a*2**(64-n)
    end
    when "low" then do                         /* the lowest b bits, without a sign */
      numeric digits max(a~length,b%3)+5; m=2**b; r=a//m; if r<0 then r=r+m; return r
    end
    when "saturate" then do                    /* a double as a number of 128 bits: what is too large is the largest */
      n=self~serve(env,"fromDouble",a,"",""); numeric digits 800
      if n=="N" then return 0
      low=-(2**127); high=2**127-1; if b=="U" then do; low=0; high=2**128-1; end
      if n=="I" then if a~length=20 & a>=2**63 then return low; else return high
      if n<low then return low; if n>high then return high; return n
    end
    when "wideDouble" then do                  /* until .NET 9 a few bits are added twice from 2**88 on, and that shows below 2**104 */
      x=abs(a); if env~cpu~program~runtime>=10 | x<2**88 then return cilFloatFromInteger(a,8)
      numeric digits 50
      l=((x%2**24)//2**52)~d2c(7); l=bitOr(l,(x//2**24)~d2c(7))~c2d
      return cilFloatFromInteger(word("1 -1",1+(a<0))*(x%2**76*2**76+l*2**24),8)
    end
    when "runtime" then return env~cpu~program~runtime
    when "text" then return .CilFormat~given(env,.nil,.CilFormat~text(word("D W",1+(c==16)),a,16,"",b,env~culture,env~cpu~program~runtime),b)
    otherwise call fault "INTERNAL_ERROR","Kernel.Big does not know" what
  end
::method cut class private                   /* to 128 bits, with (S) and without (U) a sign; s and u: "!" when it does not fit */
  use arg v,how
  numeric digits v~length+45
  low=-(2**127); high=2**127-1; if how~upper=="U" then do; low=0; high=2**128-1; end
  if v>=low & v<=high then return v
  if how\==how~upper then return "!"
  v=v//2**128; if v<low then v=v+2**128; if v>high then v=v-2**128
  return v
::method tooLong class private
  use arg what
  call fault "NOT_MODELLED","a BigInteger:" what "would have more than" self~LONGEST "digits","Shorter numbers are calculated."
::method down class private                  /* x / y, toward minus infinity; y above 0 */
  use arg x,y
  numeric digits x~length+y~length+5
  q=x%y; if x<0 then if x//y\=0 then q=q-1
  return q
::method bitLength class
  use arg v
  if v=0 then return 0
  numeric digits v~length+5
  h=v~d2x
  return (h~length-1)*4+h~left(1)~x2b~strip("L","0")~length
::method hexOf class
  use arg v
  numeric digits v~length+5
  if v>=0 then n=self~bitLength(v)+1; else n=self~bitLength(-1-v)+1
  return v~d2x((n+7)%8*2)
::method bits class private
  use arg what,a,b
  x=self~hexOf(a); y=self~hexOf(b); n=max(x~length,y~length)
  numeric digits n*2+5
  x=x~right(n,word("0 F",1+(a<0)))~x2c; y=y~right(n,word("0 F",1+(b<0)))~x2c
  return .Message~new(x,what,"I",y)~send~c2x~x2d(n)
/* x >>> n: .NET takes the limbs of two's complement, of 32 bits until .NET 10 and of 64 from .NET 11, and no more of them than
   the number has; a shift by whole limbs leaves the highest bit where it says the sign (found in 2424 measured values). */
::method unsignedShift class private
  use arg a,b,c
  if a>=0 then return self~serve(.nil,"shr",a,b,"")
  numeric digits a~length+25
  limb=32; if c>=11 then limb=64
  if b//limb=0 then return self~serve(.nil,"shr",a,b,"")
  n=self~bitLength(-1-a)+1; n=(n+limb-1)%limb
  if b>=limb*n then return -1
  numeric digits a~length+limb*n%3+10
  return (a+2**(limb*n))%2**b
