/* CilDecimal.cls - oorexx_asm_machine_dotnet v0.1-dev10
 *
 * System.Decimal: decimal of C#.  A decimal is a sign, a whole number below 2**96 and a scale from 0 to 28; its value
 * is the whole number divided by 10**scale.  The scale is kept: 1.10 + 1.1 is 2.20.  Here it is a struct of the
 * surroundings with the fields neg, coef and scale, and all arithmetic is done on whole numbers of Rexx, so every
 * result is exact before it is rounded once, a tie to the even digit, as the runtime does.
 *
 * Every rule here was read from the output of the .NET runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 first
 * (tests/assemblies/csharp14.cs, and part H of tests/witness/real_dotnet.rex with random values).
 * Personality: the conversions between decimal and double or float.  .NET 8, 9 and 10 round a double to 15 digits
 * (a float to 7) on its way to a decimal, and go from a decimal to a double with two roundings; .NET 11 takes the
 * exact value of the double, and rounds once on the way back.  (decimal)0.1 is 0.1 on the first three and
 * 0.1000000000000000055511151231 on .NET 11.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::options digits 200

/* The arithmetic.  A decimal here is an array (neg, coef, scale); .nil means: it does not fit (OverflowException). */
::class CilDecimal public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-31"
::constant largest 79228162514264337593543950335
::method of class                          /* a whole number of Rexx -> a decimal of scale 0, or .nil */
  use arg n
  if abs(n)>self~largest then return .nil
  return .array~of(n<0,abs(n),0)
/* An exact value neg, coef / 10**scale (coef of any size, scale 0 or more) -> the decimal: digits are given up, rounded
   to even, until the coefficient fits and the scale is 28 or less. */
::method fit class
  use arg neg,coef,scale
  k=0; if scale>28 then k=scale-28
  do forever
    if k>scale then return .nil
    c=cilDecimalRounded(coef,10**k,"EVEN")
    if c<=self~largest then return .array~of(neg,c,scale-k)
    k=k+1
  end
::method signed class                      /* the coefficient with its sign, at the scale s */
  use arg d,s
  v=d[2]*10**(s-d[3])
  if d[1] then return -v
  return v
::method add class
  use arg a,b,subtract=.false
  s=max(a[3],b[3])
  x=self~signed(a,s); y=self~signed(b,s)
  if subtract then r=x-y; else r=x+y
  return self~fit(r<0,abs(r),s)
/* The product, exact, then rounded once.  Measured: when both numbers are below 2**32 a product of zero keeps the sum
   of the scales (0.0 * 0.00 is 0.000), and is plain 0 when that sum is above 47; when one of them is larger, a product
   of zero is plain 0 (0.000 * 12345678901 is 0).  That is the short way and the long way of the runtime. */
::method multiply class
  use arg a,b
  s=a[3]+b[3]; p=a[2]*b[2]
  if a[2]<2**32 & b[2]<2**32 then do
    if s>47 then return .array~of(.false,0,0)
  end
  else if p=0 then return .array~of(.false,0,0)
  return self~fit(a[1]\==b[1],p,s)
/* Division.  Measured: when the whole numbers divide without a rest, and the scale of the dividend is not below that
   of the divisor, the result has the difference of the scales (6.0 / 2 is 3.0, 1.00 / 1 is 1.00).  If not, as many
   digits as fit are worked out, the last one rounded to even, and then every zero at the end goes (1 / 8 is 0.125;
   a result that rounds to nothing is plain 0).  "ZERO" for a division by zero. */
::method divide class
  use arg a,b
  if b[2]=0 then return "ZERO"
  neg=(a[1]\==b[1]); first=a[3]-b[3]
  if first>=0 then if a[2]//b[2]=0 then return .array~of(neg,a[2]%b[2],first)
  do s=28 to 0 by -1
    p=s-first
    if p>=0 then do; num=a[2]*10**p; den=b[2]; end
    else do; num=a[2]; den=b[2]*10**(-p); end
    q=cilDecimalRounded(num,den,"EVEN")
    if q<=self~largest then leave
  end
  if s<0 then return .nil
  do while s>0 & q//10=0
    q=q%10; s=s-1
  end
  return .array~of(neg,q,s)
/* The remainder: the sign of the dividend, always exact.  Measured: a dividend that is zero, or smaller than the
   divisor, comes back as it is, with its own scale; else the result has the larger scale. */
::method remainder class
  use arg a,b
  if b[2]=0 then return "ZERO"
  if a[2]=0 then return a
  s=max(a[3],b[3])
  x=a[2]*10**(s-a[3]); y=b[2]*10**(s-b[3])
  if x<y then return a
  return .array~of(a[1],x//y,s)
::method compare class                     /* -1, 0, 1 */
  use arg a,b
  s=max(a[3],b[3])
  return sign(self~signed(a,s)-self~signed(b,s))
/* how: EVEN, AWAY, DOWN (toward zero), FLOOR, CEILING.  A decimal with places digits behind the point, or fewer. */
::method round class
  use arg a,places,how
  if a[3]<=places then return a
  d=10**(a[3]-places)
  select
    when how=="FLOOR" then do; c=a[2]%d; if a[1] then if c*d\=a[2] then c=c+1; end
    when how=="CEILING" then do; c=a[2]%d; if \a[1] then if c*d\=a[2] then c=c+1; end
    otherwise c=cilDecimalRounded(a[2],d,how)
  end
  return .array~of(a[1],c,places)
::method whole class                       /* the whole number in it, cut toward zero, with its sign */
  use arg a
  c=a[2]%10**a[3]
  if a[1] then return -c
  return c
::method text class                        /* what ToString() gives: every digit of the scale; a zero has no sign */
  use arg a
  t=a[2]
  if a[3]>0 then do
    if t~length<=a[3] then t=copies("0",a[3]-t~length+1)||t
    t=t~left(t~length-a[3])"."t~right(a[3])
  end
  if a[1] then if a[2]\=0 then return "-"t
  return t
/* The text of the F and N formats: digits behind the point, a tie away from zero; no sign when all digits are zero. */
::method fixed class
  use arg a,digits_,grouped
  r=a
  if a[3]>digits_ then r=self~round(a,digits_,"AWAY")
  t=r[2]
  if r[3]<digits_ then t=t||copies("0",digits_-r[3])
  if t~length<=digits_ then t=copies("0",digits_-t~length+1)||t
  whole=t~left(t~length-digits_); rest=t~right(digits_)
  if grouped then do
    g=""
    do while whole~length>3; g=","whole~right(3)||g; whole=whole~left(whole~length-3); end
    whole=whole||g
  end
  if digits_>0 then whole=whole"."rest
  if r[1] then if r[2]\=0 then return "-"whole
  return whole
/* Text -> decimal as Decimal.Parse reads it: blanks around, a sign before or behind, digits with commas between
   thousands, one point.  "" when it is no number, .nil when it does not fit. */
::method parse class
  use arg text
  t=text~strip
  neg=.false
  if t~left(1)=="-" | t~left(1)=="+" then do; neg=(t~left(1)=="-"); t=t~substr(2); end
  else if t~right(1)=="-" | t~right(1)=="+" then do; neg=(t~right(1)=="-"); t=t~left(t~length-1)~strip("T"); end
  parse var t whole "." rest
  if t~countStr(".")>1 then return ""
  whole=whole~changeStr(",","")
  if whole=="" & rest=="" then return ""
  if verify(whole||rest,"0123456789")>0 then return ""
  if whole=="" then whole=0
  return self~fit(neg,whole||rest,rest~length)
/* float64 or float32 bits -> decimal.  .NET 8 to 10: the float is brought to a whole number of 15 digits (7 for a
   float32) with the arithmetic of float64, rounded to even, and the zeros at the end go.  .NET 11: the exact value. */
::method fromFloat class
  use arg bits,n,runtime
  x=cilFloatParts(bits,n)
  if x[1]=="N" | x[1]=="I" then return .nil
  if x[1]=="Z" then return .array~of(.false,0,0)
  f=.CilFloat
  if runtime>=11 then do
    if x[4]>96 then return .nil
    if x[4]>=0 then return self~fit(x[2],x[3]*2**x[4],0)
    if x[4]< -200 then return .array~of(.false,0,0)        /* far below what the last digit of a decimal can hold */
    num=x[3]; den=2**(-x[4])
    do s=28 to 0 by -1
      q=cilDecimalRounded(num*10**s,den,"EVEN")
      if q<=self~largest then leave
    end
    if s<0 then return .nil
    if q=0 then return .array~of(.false,0,0)               /* measured: what rounds to nothing is plain 0 */
    /* measured: when the digits hold the float exactly, the zeros at the end go; a rounded result keeps them */
    if q*den=num*10**s then do while s>0 & q//10=0; q=q%10; s=s-1; end
    return .array~of(x[2],q,s)
  end
  wide=52; bias=1022; digits_=15; if n=4 then do; wide=23; bias=126; digits_=7; end
  field=(bits//2**(8*n-1))%2**wide
  e=field-bias
  if e< -94 then return .array~of(.false,0,0)
  if e>96 then return .nil
  d=f~convert(bits//2**(8*n-1),n,8)            /* the size of it, as a float64 */
  power=digits_-1-self~floorShift(e*19728)
  if power>=0 then do
    if power>28 then power=28
    d=f~binary("MUL",d,self~tenAsFloat(power),8)
  end
  else do
    if power\=-1 | f~compare(d,self~tenAsFloat(digits_),8)>=0 then d=f~binary("DIV",d,self~tenAsFloat(-power),8)
    else power=0
  end
  if f~compare(d,self~tenAsFloat(digits_-1),8)<0 & power<28 then do
    d=f~binary("MUL",d,self~tenAsFloat(1),8); power=power+1
  end
  mant=cilFloatWhole(cilFloatToWhole("ROUND",d,8),8)
  if mant=0 then return .array~of(.false,0,0)
  if power<0 then return .array~of(x[2],mant*10**(-power),0)
  most=min(power,digits_-1)
  do while most>0 & mant//10=0; mant=mant%10; power=power-1; most=most-1; end
  return .array~of(x[2],mant,power)
::method floorShift class                  /* v shifted right by 16 bits, as a signed shift does it */
  use arg v
  if v>=0 then return v%65536
  return -((65535-v)%65536)
::method tenAsFloat class                  /* 10**k as the float64 nearest to it: the table of the runtime */
  use arg k
  return cilFloatFromRatio(.false,10**k,1,8)
/* decimal -> the bits of a float64.  .NET 8 to 10: the low 64 bits and the high 32 bits are made floats, added, and
   divided by the float of 10**scale (three roundings).  .NET 11: the nearest float64. */
::method toFloat class
  use arg a,runtime
  if runtime>=11 then return cilFloatFromRatio(a[1],a[2],10**a[3],8)
  f=.CilFloat
  low=cilFloatFromRatio(.false,a[2]//2**64,1,8); high=cilFloatFromRatio(.false,(a[2]%2**64)*2**64,1,8)
  d=f~binary("DIV",f~binary("ADD",low,high,8),self~tenAsFloat(a[3]),8)
  if a[1] then d=d+2**63
  return d

::routine cilDecimalUnsigned               /* a whole number of the chip read as an unsigned one of that many bytes */
  use arg v,bytes
  if v<0 then return v+256**bytes
  return v
::routine cilDecimalRounded public         /* num / den as a whole number; how: EVEN, AWAY (a tie goes up), DOWN */
  use arg num,den,how
  q=num%den; r=num-q*den
  if r=0 | how=="DOWN" then return q
  if 2*r>den then return q+1
  if 2*r=den then if how=="AWAY" | q//2=1 then return q+1
  return q

/* The part of the base class library that is about decimal, kept by the surroundings. */
::class CilDecimals public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-31"
::constant typeName "System.Decimal"
::method init
  expose env
  use arg env
::method cpu
  expose env
  return env~cpu
/* a decimal (neg, coef, scale) -> the value of the chip, and back */
::method value
  use arg d
  f=.directory~new; f["neg"]=d[1]; f["coef"]=d[2]; f["scale"]=d[3]
  return .CilValue~new("S",.CilStruct~new("System.Decimal",f))
::method decimalOf                         /* a struct on the stack, a pointer to one, or a box with one */
  expose env
  use arg o,v
  if v~kind=="&" then do
    s=v~v~get
    if s==.nil then return .array~of(.false,0,0)
    v=s
  end
  if v~kind=="O" then do
    if v~v=0 then self~cpu~throw("System.NullReferenceException","a decimal is asked of null")
    v=self~cpu~heap~at("V."v~v)
    if v==.nil then env~refuse(o)
  end
  if v~kind\=="S" then env~refuse(o)
  if v~v~typeName\=="System.Decimal" then env~refuse(o)
  c=v~v~field("coef")
  if c==.nil then return .array~of(.false,0,0)       /* the zero of the type: no field was ever stored */
  return .array~of(v~v~field("neg"),c,v~v~field("scale"))
::method isDecimal                         /* is this value of the chip a decimal? */
  use arg v
  if v~kind\=="S" then return .false
  return v~v~typeName=="System.Decimal"
::method has
  use arg o
  parse value o~name with owner "::" member
  types=o~paramTypes~toString("L",",")
  if owner=="System.Decimal" then return .true
  if owner=="System.Math" | owner=="System.Convert" then return types~pos("System.Decimal")>0 | member=="ToDecimal"
  return .false
::method overflow
  use arg what="a Decimal"
  self~cpu~throw("System.OverflowException","a value that does not fit" what,"Value was either too large or too small for" what".")
::method checked                           /* the result of the arithmetic -> the value, or the exception */
  use arg r
  if r==.nil then self~overflow
  if r=="ZERO" then self~cpu~throw("System.DivideByZeroException","a decimal divided by zero","Attempted to divide by zero.")
  return self~value(r)
::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)
::method serve
  expose env
  use arg o,args
  cpu=self~cpu; heap=cpu~heap; d=.CilDecimal; as=cpu~program~runtime
  parse value o~name with owner "::" member
  types=o~paramTypes~toString("L",",")
  key=member"("types~changeStr("valuetype System.Decimal","decimal")")"
  if owner=="System.Math" then do
    a=self~decimalOf(o,args[1])
    select
      when key=="Round(decimal)" then return self~value(d~round(a,0,"EVEN"))
      when key=="Round(decimal,int32)" then do
        if args[2]~v<0 | args[2]~v>28 then cpu~throw("System.ArgumentOutOfRangeException","Math.Round to" args[2]~v "digits","Decimal can only round to between 0 and 28 digits of precision. (Parameter 'decimals')")
        return self~value(d~round(a,args[2]~v,"EVEN"))
      end
      when key=="Round(decimal,valuetype System.MidpointRounding)" then return self~value(d~round(a,0,self~mode(o,args[2])))
      when key=="Round(decimal,int32,valuetype System.MidpointRounding)" then return self~value(d~round(a,args[2]~v,self~mode(o,args[3])))
      when key=="Floor(decimal)" then return self~value(d~round(a,0,"FLOOR"))
      when key=="Ceiling(decimal)" then return self~value(d~round(a,0,"CEILING"))
      when key=="Truncate(decimal)" then return self~value(d~round(a,0,"DOWN"))
      when key=="Abs(decimal)" then return self~value(.array~of(.false,a[2],a[3]))
      when key=="Sign(decimal)" then do
        if a[2]=0 then return .CilValue~new("I4",0)
        if a[1] then return .CilValue~new("I4",-1)
        return .CilValue~new("I4",1)
      end
      when key=="Max(decimal,decimal)" | key=="Min(decimal,decimal)" then do
        b=self~decimalOf(o,args[2]); c=d~compare(a,b)
        if member=="Max" then do; if c<0 then return self~value(b); return self~value(a); end
        if c>0 then return self~value(b)
        return self~value(a)
      end
      otherwise env~refuse(o)
    end
  end
  if owner=="System.Convert" then do
    select
      when key=="ToDecimal(int32)" | key=="ToDecimal(int64)" then return self~value(d~of(args[1]~v))
      when key=="ToDecimal(float64)" then return self~checked(d~fromFloat(args[1]~v,8,as))
      when key=="ToDecimal(float32)" then return self~checked(d~fromFloat(args[1]~v,4,as))
      when key=="ToDecimal(string)" then do
        if args[1]~v=0 then return self~value(.array~of(.false,0,0))
        return self~parsed(heap~object(args[1]~v)~text)
      end
      when key=="ToDecimal(decimal)" then return self~value(self~decimalOf(o,args[1]))
      when key=="ToInt32(decimal)" then return self~integer(d~round(self~decimalOf(o,args[1]),0,"EVEN"),"int32")
      when key=="ToInt64(decimal)" then return self~integer(d~round(self~decimalOf(o,args[1]),0,"EVEN"),"int64")
      when key=="ToDouble(decimal)" then return .CilValue~new("R8",d~toFloat(self~decimalOf(o,args[1]),as))
      otherwise env~refuse(o)
    end
  end
  /* System.Decimal */
  select
    when member==".ctor" then do
      /* newobj gives no place (the value is the result); call on a pointer stores it there */
      first=1; place=.nil
      if args~items>o~paramTypes~items then do; first=2; place=args[1]; end
      select
        when types=="int32" | types=="int64" then r=d~of(args[first]~v)
        when types=="uint32" then r=d~of(cilDecimalUnsigned(args[first]~v,4))
        when types=="uint64" then r=d~of(cilDecimalUnsigned(args[first]~v,8))
        when types=="float64" then r=d~fromFloat(args[first]~v,8,as)
        when types=="float32" then r=d~fromFloat(args[first]~v,4,as)
        when types=="int32,int32,int32,bool,uint8" then do
          scale=cilDecimalUnsigned(args[first+4]~v,1)
          if scale>28 then cpu~throw("System.ArgumentOutOfRangeException","a decimal with the scale" scale,"Decimal's scale value must be between 0 and 28, inclusive. (Parameter 'scale')")
          r=.array~of(args[first+3]~v\=0,cilDecimalUnsigned(args[first]~v,4)+cilDecimalUnsigned(args[first+1]~v,4)*2**32+cilDecimalUnsigned(args[first+2]~v,4)*2**64,scale)
        end
        when types=="int32[]" then do
          if args[first]~v=0 then cpu~throw("System.ArgumentNullException","a decimal from an array that is null","Value cannot be null. (Parameter 'bits')")
          arr=heap~object(args[first]~v)
          if arr~length\=4 then cpu~throw("System.ArgumentException","a decimal from an array of" arr~length,"Decimal byte array constructor requires an array of length four containing valid decimal bytes.")
          w=.array~new
          do k=0 to 3; w~append(cilDecimalUnsigned(heap~element(args[first]~v,k)~v,4)); end
          scale=(w[4]%65536)//256
          if w[4]//65536\=0 | (w[4]%2**24)//128\=0 | scale>28 then cpu~throw("System.ArgumentException","a decimal from bits that are none","Decimal byte array constructor requires an array of length four containing valid decimal bytes.")
          r=.array~of(w[4]>=2**31,w[1]+w[2]*2**32+w[3]*2**64,scale)
        end
        otherwise env~refuse(o)
      end
      if r==.nil then self~overflow
      if place==.nil then return self~value(r)
      if place~kind\=="&" then env~refuse(o)
      place~v~put(self~value(r))
      return .nil
    end
    when wordpos(member,"op_Addition op_Subtraction op_Multiply op_Division op_Modulus Add Subtract Multiply Divide Remainder")>0 then do
      a=self~decimalOf(o,args[1]); b=self~decimalOf(o,args[2])
      select
        when member=="op_Addition" | member=="Add" then return self~checked(d~add(a,b))
        when member=="op_Subtraction" | member=="Subtract" then return self~checked(d~add(a,b,.true))
        when member=="op_Multiply" | member=="Multiply" then return self~checked(d~multiply(a,b))
        when member=="op_Division" | member=="Divide" then return self~checked(d~divide(a,b))
        otherwise return self~checked(d~remainder(a,b))
      end
    end
    when member=="op_UnaryNegation" | member=="Negate" then do
      a=self~decimalOf(o,args[1])
      return self~value(.array~of(\a[1],a[2],a[3]))
    end
    when member=="op_UnaryPlus" then return self~value(self~decimalOf(o,args[1]))
    when member=="op_Increment" then return self~checked(d~add(self~decimalOf(o,args[1]),.array~of(.false,1,0)))
    when member=="op_Decrement" then return self~checked(d~add(self~decimalOf(o,args[1]),.array~of(.false,1,0),.true))
    when wordpos(member,"op_Equality op_Inequality op_LessThan op_LessThanOrEqual op_GreaterThan op_GreaterThanOrEqual Compare CompareTo Equals")>0 then do
      if member=="Equals" & types=="object" then do
        if args[2]~v=0 then return self~bool(.false)
        other=heap~at("V."args[2]~v)
        if other==.nil then return self~bool(.false)
        if \self~isDecimal(other) then return self~bool(.false)
      end
      else if types~changeStr("valuetype System.Decimal","decimal")\=="decimal" & types~changeStr("valuetype System.Decimal","decimal")\=="decimal,decimal" then env~refuse(o)
      c=d~compare(self~decimalOf(o,args[1]),self~decimalOf(o,args[2]))
      select case member
        when "op_Equality", "Equals" then return self~bool(c=0)
        when "op_Inequality" then return self~bool(c\=0)
        when "op_LessThan" then return self~bool(c<0)
        when "op_LessThanOrEqual" then return self~bool(c<=0)
        when "op_GreaterThan" then return self~bool(c>0)
        when "op_GreaterThanOrEqual" then return self~bool(c>=0)
        otherwise return .CilValue~new("I4",c)
      end
    end
    when member=="op_Implicit" then do               /* an integer becomes a decimal */
      t=o~paramTypes[1]
      select
        when wordpos(t,"int8 int16 int32 int64")>0 then return self~value(d~of(args[1]~v))
        when wordpos(t,"uint8 char uint16 uint32 uint64")>0 then return self~value(d~of(cilDecimalUnsigned(args[1]~v,cilTypeBytes(t))))
        otherwise env~refuse(o)
      end
    end
    when member=="op_Explicit" then do
      t=o~paramTypes[1]
      if t=="float64" then return self~checked(d~fromFloat(args[1]~v,8,as))
      if t=="float32" then return self~checked(d~fromFloat(args[1]~v,4,as))
      a=self~decimalOf(o,args[1]); to=o~returnType
      if to=="float64" then return .CilValue~new("R8",d~toFloat(a,as))
      if to=="float32" then return .CilValue~new("R4",.CilFloat~convert(d~toFloat(a,as),8,4))
      return self~integer(d~round(a,0,"DOWN"),to)
    end
    when wordpos(key,"ToInt32(decimal) ToInt64(decimal) ToUInt32(decimal) ToByte(decimal) ToInt16(decimal)")>0 then return self~integer(d~round(self~decimalOf(o,args[1]),0,"DOWN"),o~returnType)
    when key=="ToDouble(decimal)" then return .CilValue~new("R8",d~toFloat(self~decimalOf(o,args[1]),as))
    when key=="Round(decimal)" then return self~value(d~round(self~decimalOf(o,args[1]),0,"EVEN"))
    when key=="Round(decimal,int32)" then do
      if args[2]~v<0 | args[2]~v>28 then cpu~throw("System.ArgumentOutOfRangeException","Decimal.Round to" args[2]~v "digits","Decimal can only round to between 0 and 28 digits of precision. (Parameter 'decimals')")
      return self~value(d~round(self~decimalOf(o,args[1]),args[2]~v,"EVEN"))
    end
    when key=="Round(decimal,int32,valuetype System.MidpointRounding)" then return self~value(d~round(self~decimalOf(o,args[1]),args[2]~v,self~mode(o,args[3])))
    when key=="Round(decimal,valuetype System.MidpointRounding)" then return self~value(d~round(self~decimalOf(o,args[1]),0,self~mode(o,args[2])))
    when key=="Truncate(decimal)" then return self~value(d~round(self~decimalOf(o,args[1]),0,"DOWN"))
    when key=="Floor(decimal)" then return self~value(d~round(self~decimalOf(o,args[1]),0,"FLOOR"))
    when key=="Ceiling(decimal)" then return self~value(d~round(self~decimalOf(o,args[1]),0,"CEILING"))
    when key=="Abs(decimal)" then do; a=self~decimalOf(o,args[1]); return self~value(.array~of(.false,a[2],a[3])); end
    when key=="ToString()" then return .CilValue~new("O",heap~newString(d~text(self~decimalOf(o,args[1]))))
    when key=="ToString(string)" then return .CilValue~new("O",heap~newString(self~formatted(o,self~decimalOf(o,args[1]),env~textOf(args[2]))))
    when key=="Parse(string)" then do
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Decimal.Parse of a string that is null","Value cannot be null. (Parameter 's')")
      return self~parsed(heap~object(args[1]~v)~text)
    end
    when key=="TryParse(string,decimal&)" then do
      r=""
      if args[1]~v\=0 then r=d~parse(heap~object(args[1]~v)~text)
      if r=="" | r==.nil then do; args[2]~v~put(self~value(.array~of(.false,0,0))); return self~bool(.false); end
      args[2]~v~put(self~value(r))
      return self~bool(.true)
    end
    when key=="GetBits(decimal)" then do
      a=self~decimalOf(o,args[1])
      n=heap~newArray("int32",4)
      flags=a[3]*65536; if a[1] then flags=flags+2**31
      w=.array~of(a[2]//2**32,(a[2]%2**32)//2**32,a[2]%2**64,flags)
      do k=1 to 4
        v=w[k]; if v>=2**31 then v=v-2**32
        heap~setElement(n,k-1,.CilValue~new("I4",v))
      end
      return .CilValue~new("O",n)
    end
    when key=="get_Scale()" then return .CilValue~new("I4",self~decimalOf(o,args[1])[3])
    otherwise env~refuse(o)
  end
  return .nil
::method parsed
  use arg text
  r=.CilDecimal~parse(text)
  if r=="" then self~cpu~throw("System.FormatException",'"'text'" is not a decimal',"The input string '"text"' was not in a correct format.")
  if r==.nil then self~overflow
  return self~value(r)
::method mode                              /* MidpointRounding: 0 ToEven, 1 AwayFromZero, 2 ToZero, 3 ToNegativeInfinity, 4 ToPositiveInfinity */
  expose env
  use arg o,v
  w="EVEN AWAY DOWN FLOOR CEILING"~word(v~v+1)
  if w=="" then env~refuse(o)
  return w
/* decimal that is a whole number -> an integer of the type, or OverflowException with the words of the runtime */
::method integer
  use arg a,type
  n=.CilDecimal~whole(a)
  names=.directory~new
  names["int32"]="an Int32"; names["int64"]="an Int64"; names["uint32"]="a UInt32"; names["uint64"]="a UInt64"
  names["int16"]="an Int16"; names["uint16"]="a UInt16"; names["uint8"]="an unsigned byte"; names["int8"]="a signed byte"; names["char"]="a character"
  if \names~hasIndex(type) then call fault "NOT_MODELLED","a decimal as" type
  bytes=cilTypeBytes(type); unsigned=(type~left(1)=="u" | type=="char")
  low=-(256**bytes)%2; high=(256**bytes)%2-1
  if unsigned then do; low=0; high=256**bytes-1; end
  if n<low | n>high then self~overflow(names[type])
  kind="I4"; if bytes=8 then kind="I8"
  if unsigned then if n>=(256**bytes)%2 then if bytes>=4 then n=n-256**bytes
  return .CilValue~new(kind,n)
/* ToString(format) and a hole with a format: F and N; no format is ToString() */
::method formatted
  use arg o,a,format
  if format=="" then return .CilDecimal~text(a)
  letter=format~left(1)~upper; count=format~substr(2)
  if (letter\=="F" & letter\=="N") | verify(count,"0123456789")>0 | count~length>2 then call fault "NOT_MODELLED",'the format "'format'" of a decimal ('o~signature')',"Modelled for a decimal: F and N with a number of digits."
  if count=="" then count=2
  return .CilDecimal~fixed(a,count,letter=="N")
