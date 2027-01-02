/* CilNumbers.cls - oorexx_asm_machine_dotnet v0.1-dev9
 *
 * The part of the base class library that is about numbers, kept by the surroundings:
 *   System.Math (what is exact), System.Double and System.Single (Parse, TryParse, IsNaN, Equals),
 *   System.Int32 and System.Int64 and the other whole numbers (Parse, TryParse), with a NumberStyles or without (CilStyles.cls),
 *   and the formats of ToString(format) and of a hole in a text: F, N, D, X, and the width of a hole.
 *
 * Every text and every rule here was read from the output of the .NET runtime 8.0.34 first
 * (tests/assemblies/csharp9.cs).  The numbers are written as the culture without a country writes them:
 * a point before the fraction, a comma between thousands.
 *
 * Math.Pow, Sin, Cos, Log, Exp and the like: the correctly rounded result, from CilMath.cls (dev9).  The runtime
 * takes them from the C library of the machine and may give the float beside it: permitted variation.
 * System.MathF is System.Math on float32.  System.BitConverter: the bits of a float as a whole number, and back.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
::requires "CilCore.cls"
::requires "CilMath.cls"
::requires "CilDecimal.cls"
::requires "CilFormat.cls"
::requires "CilStyles.cls"
::requires "CilDateTime.cls"
::options digits 45

::class CilNumbers public
::constant module_version "0.1-dev29"
::constant module_lastChanged "2027-01-01"
::attribute env get
::method init
  expose env
  use arg env
::method cpu
  expose env
  return env~cpu
::method heap
  expose env
  return env~cpu~heap
::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)
/* Is this a method of the numbers?  CilConsole asks before it hands a call over. */
::method has
  use arg o
  parse value o~name with owner "::" member
  if owner=="System.Math" | owner=="System.MathF" | owner=="System.Double" | owner=="System.Single" then return .true
  if owner=="System.BitConverter" then return wordpos(member,"DoubleToInt64Bits Int64BitsToDouble SingleToInt32Bits Int32BitsToSingle DoubleToUInt64Bits UInt64BitsToDouble SingleToUInt32Bits UInt32BitsToSingle")>0
  if wordpos(owner,self~WHOLES)>0 then return wordpos(member,"Parse TryParse Max Min Abs Sign")>0
  return .false
::method serve
  expose env
  use arg o,args
  parse value o~name with owner "::" member
  key=member"("o~paramTypes~toString("L",",")")"
  select
    when owner=="System.Math" | owner=="System.MathF" then return self~math(o,key,member,args)
    when owner=="System.BitConverter" then do      /* the bits of a float as a whole number, and back: nothing changes but the kind */
      v=args[1]~v
      select
        when member~left(6)=="Double" then do; if v>=2**63 then v=v-2**64; return .CilValue~new("I8",v); end
        when member~left(6)=="Single" then do; if v>=2**31 then v=v-2**32; return .CilValue~new("I4",v); end
        when member~right(6)=="Double" then do; if v<0 then v=v+2**64; return .CilValue~new("R8",v); end
        otherwise
          if v<0 then v=v+2**32
          return .CilValue~new("R4",v)
      end
    end
    when \o~instance & wordpos(owner,"System.Double System.Single System.Int32 System.Int64")>0 & wordpos(member,"Max Min Abs Sign Floor Ceiling Truncate Round Sqrt Pow Exp Log Log2 Log10 Sin Cos Tan Asin Acos Atan Atan2 Sinh Cosh Tanh Asinh Acosh Atanh Cbrt")>0 then return self~math(o,key,member,args)      /* the static members of the numbers (dev29) */
    when owner=="System.Double" then return self~float(o,key,args,8)
    when owner=="System.Single" then return self~float(o,key,args,4)
    when wordpos(owner,self~WHOLES)>0 then return self~integer(o,key,args,word(self~WHOLES,wordpos(owner,self~WHOLES)+1))
    otherwise env~refuse(o)
  end
  return .nil

/* ---------- System.Math ---------- */
::method math
  expose env
  use arg o,key,member,args
  cpu=self~cpu
  if wordpos(member,.CilMath~names)>0 then do
    /* the correctly rounded result (CilMath.cls); the runtime may give the float beside it: permitted variation */
    n=8; if o~paramTypes[1]=="float32" then n=4
    as=cpu~program~runtime
    a=.CilFloat~convert(args[1]~v,args[1]~floatBytes,n); b=.nil
    if args~items=2 then b=.CilFloat~convert(args[2]~v,args[2]~floatBytes,n)
    if member=="Log" & args~items=2 then do          /* Math.Log(a, newBase): the lines of the runtime itself, not of the C library */
      x=cilFloatParts(a,n); y=cilFloatParts(b,n); one=cilFloatFromRatio(.false,1,1,n)
      if x[1]=="N" then return .CilValue~new("R"n,a)
      if y[1]=="N" then return .CilValue~new("R"n,b)
      if b=one then return .CilValue~new("R"n,.CilFloat~nan(n))
      if a\=one then if y[1]=="Z" | (y[1]=="I" & \y[2]) then return .CilValue~new("R"n,.CilFloat~nan(n))
      return .CilValue~new("R"n,.CilFloat~binary("DIV",.CilMath~evaluate("Log",a,.nil,n,as),.CilMath~evaluate("Log",b,.nil,n,as),n))
    end
    return .CilValue~new("R"n,.CilMath~evaluate(member,a,b,n,as))
  end
  select
    when key=="Sqrt(float64)" | key=="Sqrt(float32)" then return .CilValue~new(args[1]~kind,.CilFloat~squareRoot(args[1]~v,args[1]~floatBytes))
    when key=="Abs(float64)" | key=="Abs(float32)" then do
      n=args[1]~floatBytes; h=2**(8*n-1)
      return .CilValue~new(args[1]~kind,args[1]~v//h)
    end
    when key=="Abs(int32)" | key=="Abs(int64)" then do
      n=args[1]~bytes
      if args[1]~v=-(256**n)%2 then cpu~throw("System.OverflowException","Math.Abs of the smallest" args[1]~kindName,"Negating the minimum value of a twos complement number is invalid.")
      return .CilValue~new(args[1]~kind,abs(args[1]~v))
    end
    when key=="Floor(float64)" | key=="Floor(float32)" then return .CilValue~new(args[1]~kind,cilFloatToWhole("FLOOR",args[1]~v,args[1]~floatBytes))
    when key=="Ceiling(float64)" | key=="Ceiling(float32)" then return .CilValue~new(args[1]~kind,cilFloatToWhole("CEILING",args[1]~v,args[1]~floatBytes))
    when key=="Truncate(float64)" | key=="Truncate(float32)" then return .CilValue~new(args[1]~kind,cilFloatToWhole("TRUNCATE",args[1]~v,args[1]~floatBytes))
    when key=="Round(float64)" | key=="Round(float32)" then return .CilValue~new(args[1]~kind,cilFloatToWhole("ROUND",args[1]~v,args[1]~floatBytes))
    when member=="Round" & wordpos(o~paramTypes[1],"float64 float32")>0 then do      /* with digits, a mode, or both (dev29) */
      n=args[1]~floatBytes; digits=0; mode=0; runtime=cpu~program~runtime
      if o~paramTypes[2]=="int32" then digits=args[2]~v
      if o~paramTypes~lastItem\=="int32" then mode=args~lastItem~v
      most=15; if n=4 then most=6
      if runtime>=11 then do; if digits<0 then cpu~throw("System.ArgumentOutOfRangeException","Math.Round to" digits "digits","Rounding digits must be greater than or equal to 0. (Parameter 'digits')"); end
      else if digits<0 | digits>most then cpu~throw("System.ArgumentOutOfRangeException","Math.Round to" digits "digits","Rounding digits must be between 0 and" most", inclusive. (Parameter 'digits')")
      if mode<0 | mode>4 then cpu~throw("System.ArgumentException","Math.Round with a mode that is none","The value '"mode"' is not valid for this usage of the type MidpointRounding. (Parameter 'mode')")
      return .CilValue~new("R"n,self~rounded(args[1]~v,n,digits,mode,runtime))
    end
    when key=="Max(float64,float64)" | key=="Min(float64,float64)" | key=="Max(float32,float32)" | key=="Min(float32,float32)" then do
      /* a NaN wins; of the two zeros, Max gives the one without a sign and Min the one with it */
      n=args[1]~floatBytes; a=args[1]~v; b=args[2]~v; h=2**(8*n-1)
      c=.CilFloat~compare(a,b,n)
      if c=2 then return .CilValue~new("R"n,.CilFloat~nan(n))
      if c=0 then do
        if member=="Max" then return .CilValue~new("R"n,min(a,b))
        return .CilValue~new("R"n,max(a,b))
      end
      if (c>0)==(member=="Max") then return args[1]
      return args[2]
    end
    when key=="Max(int32,int32)" | key=="Max(int64,int64)" then return .CilValue~new(args[1]~kind,max(args[1]~v,args[2]~v))
    when key=="Min(int32,int32)" | key=="Min(int64,int64)" then return .CilValue~new(args[1]~kind,min(args[1]~v,args[2]~v))
    when key=="Sign(int32)" | key=="Sign(int64)" then return .CilValue~new("I4",sign(args[1]~v))
    when key=="Sign(float64)" | key=="Sign(float32)" then do
      x=cilFloatParts(args[1]~v,args[1]~floatBytes)
      if x[1]=="N" then cpu~throw("System.ArithmeticException","Math.Sign of NaN","Function does not accept floating point Not-a-Number values.")
      if x[1]=="Z" then return .CilValue~new("I4",0)
      if x[2] then return .CilValue~new("I4",-1)
      return .CilValue~new("I4",1)
    end
    otherwise env~refuse(o)
  end
  return .nil

/* Until .NET 10: times a power of ten, to a whole number, and divided again, each in the arithmetic of the float.
   .NET 11: the exact value is rounded (measured: csharp95.cs).  mode: ToEven, AwayFromZero, ToZero, down, up. */
::method rounded private
  use arg v,n,digits,mode,runtime
  x=cilFloatParts(v,n); if x[1]\=="F" then return v
  f=.CilFloat
  if runtime<11 then do
    limit=cilFloatFromInteger(10**16,8); if n=4 then limit=cilFloatFromInteger(10**8,4)
    if f~compare(v//2**(8*n-1),limit,n)>=0 then return v
    if digits>0 then do; power=cilFloatFromInteger(10**digits,n); v=f~binary("MUL",v,power,n); end
    select case mode
      when 0 then v=cilFloatToWhole("ROUND",v,n)
      when 1 then do
        half=4602678819172646911; if n=4 then half=1056964607      /* the float before 0.5 */
        if x[2] then half=half+2**(8*n-1)
        v=cilFloatToWhole("TRUNCATE",f~binary("ADD",v,half,n),n)
      end
      when 2 then v=cilFloatToWhole("TRUNCATE",v,n)
      when 3 then v=cilFloatToWhole("FLOOR",v,n)
      otherwise v=cilFloatToWhole("CEILING",v,n)
    end
    if digits>0 then v=f~binary("DIV",v,power,n)
    return v
  end
  numeric digits 1200
  if digits>400 then return v                  /* no float has as many behind the point and a value there that counts */
  top=x[3]*10**digits; under=1
  if x[4]>=0 then top=top*2**x[4]; else under=2**(-x[4])
  q=top%under; rest=top//under
  if rest=0 then return v
  up=.false
  select case mode
    when 0 then up=(2*rest>under | (2*rest=under & q//2=1))
    when 1 then up=(2*rest>=under)
    when 2 then nop
    when 3 then up=x[2]
    otherwise up=\x[2]
  end
  if up then q=q+1
  if q=0 then do; if x[2] then return 2**(8*n-1); return 0; end
  return cilFloatFromRatio(x[2],q,10**digits,n)

/* ---------- System.Double, System.Single ---------- */
::method float
  expose env
  use arg o,key,args,n
  cpu=self~cpu; heap=self~heap
  type="float64"; if n=4 then type="float32"
  select
    when key~left(6)=="Parse(" | key~left(9)=="TryParse(" then do      /* dev26: with a style, and commas between thousands */
      r=.CilStyles~styled(env,o,key,args,"F",231); key=r[1]; args=r[2]; style=r[3]
      if key=="Parse(string)" then do
        text=.CilStyles~textGiven(env,args[1]); r=self~floatRead(text,style,n)
        if r=="" then cpu~throw("System.FormatException",'"'text'" is not a number',"The input string '"text"' was not in a correct format.")
        return .CilValue~new("R"n,r)
      end
      if key\=="TryParse(string,"type"&)" then env~refuse(o)
      if args[2]~kind\=="&" then env~refuse(o)
      r=""
      if args[1]~v\=0 then r=self~floatRead(heap~object(args[1]~v)~text,style,n)
      good=(r\==""); if \good then r=0
      args[2]~v~put(.CilValue~new("R"n,r))
      return self~bool(good)
    end
    when key=="IsNaN("type")" then return self~bool(cilFloatParts(args[1]~v,n)[1]=="N")
    when key=="IsInfinity("type")" then return self~bool(cilFloatParts(args[1]~v,n)[1]=="I")
    when key=="IsPositiveInfinity("type")" then return self~bool(args[1]~v=.CilFloat~infinity(n))
    when key=="IsNegativeInfinity("type")" then return self~bool(args[1]~v=.CilFloat~infinity(n,.true))
    when key=="Equals("type")" then do          /* a NaN equals a NaN here, which == does not say */
      if args[1]~kind\=="&" then env~refuse(o)
      a=args[1]~v~get
      if a==.nil then a=cilZero(type)
      return self~bool(self~sameFloat(a~v,args[2]~v,n))
    end
    otherwise env~refuse(o)
  end
  return .nil
::method floatRead                         /* a text as a float -> its bits, or "" */
  expose env
  use arg text,style,n
  r=.CilStyles~read(text,style,.CilStyles~symbol(env))
  if r=="" then do                             /* the names of what is no number go in with every style */
    t=text~strip("B",.CilStyles~WHITE)~lower
    select case t
      when "nan","+nan","-nan" then return .CilFloat~nan(n)
      otherwise nop
    end
    far="infinity"; if env~culture=="en-GB" then far="E2889E"x
    if t==far | t=="+"far then return .CilFloat~infinity(n)
    if t=="-"far then return .CilFloat~infinity(n,.true)
    return ""
  end
  sign=""; if r[1] then sign="-"
  v=cilFloatParse(sign||r[2]"E"r[3],n)
  if v=="NM" then call fault "NOT_MODELLED","a number of more than 400 digits"
  return v
::method sameFloat                         /* Double.Equals: equal as == says, or both NaN */
  use arg a,b,n
  c=.CilFloat~compare(a,b,n)
  if c=2 then return cilFloatParts(a,n)[1]=="N" & cilFloatParts(b,n)[1]=="N"
  return c=0
/* Double.CompareTo, which Sort uses: a NaN is below every number, and equal to a NaN. -> -1, 0, 1 */
::method orderFloat
  use arg a,b,n
  c=.CilFloat~compare(a,b,n)
  if c\=2 then return c
  an=(cilFloatParts(a,n)[1]=="N"); bn=(cilFloatParts(b,n)[1]=="N")
  if an & bn then return 0
  if an then return -1
  return 1

/* ---------- the whole numbers: Parse and TryParse, with a style or without (dev26: every type, CilStyles.cls) ---------- */
::constant WHOLES "System.Int32 int32 System.Int64 int64 System.Int16 int16 System.Byte uint8 System.SByte int8 System.UInt16 uint16 System.UInt32 uint32 System.UInt64 uint64"
::method wholeValue                        /* a whole number of a type as the stack has it */
  use arg v,type
  if cilTypeBytes(type)=8 then return .CilValue~new("I8",signed(wrap(v,8),8))
  return .CilValue~new("I4",signed(wrap(v,4),4))
::method integer
  expose env
  use arg o,key,args,type
  cpu=self~cpu; heap=self~heap
  r=.CilStyles~styled(env,o,key,args,"W",7); key=r[1]; args=r[2]; style=r[3]
  select
    when key=="Parse(string)" then do
      text=.CilStyles~textGiven(env,args[1])
      v=.CilStyles~whole(text,style,type,.CilStyles~symbol(env))
      if v=="" then cpu~throw("System.FormatException",'"'text'" is not a number',"The input string '"text"' was not in a correct format.")
      if v=="OVER" then self~tooLarge(text,type)
      return self~wholeValue(v,type)
    end
    when key=="TryParse(string,"type"&)" then do
      if args[2]~kind\=="&" then env~refuse(o)
      v=""
      if args[1]~v\=0 then v=.CilStyles~whole(heap~object(args[1]~v)~text,style,type,.CilStyles~symbol(env))
      good=(v\=="" & v\=="OVER"); if \good then v=0
      args[2]~v~put(self~wholeValue(v,type))
      return self~bool(good)
    end
    otherwise env~refuse(o)
  end
  return .nil
::method tooLarge
  use arg what,type
  name=word("Int32 Int64 Int16 _unsigned_byte _signed_byte UInt16 UInt32 UInt64",wordpos(type,"int32 int64 int16 uint8 int8 uint16 uint32 uint64"))~translate(" ","_")~strip
  a="an"; if name~left(4)=="UInt" | name~left(6)=="signed" then a="a"
  self~cpu~throw("System.OverflowException",what "does not fit in" type,"Value was either too large or too small for" a name".")

/* ---------- formats ---------- */
/* A value of a primitive type as ToString(format) writes it.  No format: as ToString() does.
   F and N with a number of digits (2 when none is given) for integers and floats; D and X for integers. */
::method formatted
  expose env
  use arg o,type,value,format
  if format=="" then return env~shown(o,type,value)
  if type=="valuetype System.DateTime" | type=="valuetype System.TimeSpan" then return .CilDates~new(env)~shown(o,value,format)       /* dev11 */
  if type=="valuetype System.Guid" then return env~guids~shown(o,value,format)       /* dev18 */
  if type=="valuetype System.Decimal" then do          /* dev10 */
    dec=.CilDecimals~new(env)
    return dec~formatted(o,dec~decimalOf(o,value),format)
  end
  if type=="bool" | type=="char" then return env~shown(o,type,value)      /* they take no format and say nothing (dev26) */
  kind="W"; n=cilTypeBytes(type); bits=""
  if type=="float64" | type=="float32" then do; kind="F"; n=8; if type=="float32" then n=4; bits=value~v; end
  else if n=0 then call fault "NOT_MODELLED",'the format "'format'" of a' type "("o~signature")","Numbers, enums, dates, time spans and Guids take a format."
  return .CilFormat~given(env,o,.CilFormat~text(kind,env~shown(o,type,value),n,bits,format,env~culture,env~cpu~program~runtime),format,bits,n)
/* The width of a hole: {0,8} puts the text at the right of 8 characters, {0,-8} at the left. */
::method aligned
  use arg text,width
  n=cilUtf16Length(text)
  if abs(width)<=n then return text
  if width>0 then return copies(" ",width-n)text
  return text||copies(" ",-width-n)
