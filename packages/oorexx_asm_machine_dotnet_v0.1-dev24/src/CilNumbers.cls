/* CilNumbers.cls - oorexx_asm_machine_dotnet v0.1-dev9
 *
 * The part of the base class library that is about numbers, kept by the surroundings:
 *   System.Math (what is exact), System.Double and System.Single (Parse, TryParse, IsNaN, Equals),
 *   System.Int32 and System.Int64 (TryParse, Parse of int64), System.Convert (four methods),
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
::requires "CilDateTime.cls"
::options digits 45

::class CilNumbers public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-31"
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
  if owner=="System.Math" | owner=="System.MathF" | owner=="System.Convert" | owner=="System.Double" | owner=="System.Single" then return .true
  if owner=="System.BitConverter" then return wordpos(member,"DoubleToInt64Bits Int64BitsToDouble SingleToInt32Bits Int32BitsToSingle DoubleToUInt64Bits UInt64BitsToDouble SingleToUInt32Bits UInt32BitsToSingle")>0
  if owner=="System.Int32" | owner=="System.Int64" then return wordpos(member,"Parse TryParse")>0 & o~signature\=="System.Int32::Parse(string)"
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
    when owner=="System.Double" then return self~float(o,key,args,8)
    when owner=="System.Single" then return self~float(o,key,args,4)
    when owner=="System.Convert" then return self~convert(o,key,args)
    when owner=="System.Int32" then return self~integer(o,key,args,"int32")
    when owner=="System.Int64" then return self~integer(o,key,args,"int64")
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

/* ---------- System.Double, System.Single ---------- */
::method float
  expose env
  use arg o,key,args,n
  cpu=self~cpu; heap=self~heap
  type="float64"; if n=4 then type="float32"
  select
    when key=="Parse(string)" then do
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Parse of a string that is null","Value cannot be null. (Parameter 's')")
      text=heap~object(args[1]~v)~text
      r=cilFloatParse(text,n)
      if r=="NM" then call fault "NOT_MODELLED",o~signature 'of "'text'"',"A number with a point and an exponent is read; a comma between thousands is not."
      if r=="" then cpu~throw("System.FormatException",'"'text'" is not a number',"The input string '"text"' was not in a correct format.")
      return .CilValue~new("R"n,r)
    end
    when key=="TryParse(string,"type"&)" then do
      if args[2]~kind\=="&" then env~refuse(o)
      r=""
      if args[1]~v\=0 then do
        text=heap~object(args[1]~v)~text
        r=cilFloatParse(text,n)
        if r=="NM" then call fault "NOT_MODELLED",o~signature 'of "'text'"',"A number with a point and an exponent is read; a comma between thousands is not."
      end
      if r=="" then do; args[2]~v~put(.CilValue~new("R"n,0)); return self~bool(.false); end
      args[2]~v~put(.CilValue~new("R"n,r))
      return self~bool(.true)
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

/* ---------- System.Int32, System.Int64 ---------- */
/* A text as a whole number of a type -> the number; "" when it is no number; "OVER" when the type cannot hold it */
::method wholeOf
  use arg text,type
  t=text~translate("     ","090A0B0C0D"x)~strip
  sign=""; d=t
  if t~left(1)=="-" | t~left(1)=="+" then do; sign=t~left(1); d=t~substr(2); end
  if d=="" | verify(d,"0123456789")>0 then return ""
  v=d~strip("L","0"); if v=="" then v=0
  if v~length>30 then return "OVER"
  if sign=="-" then v=-v
  n=cilTypeBytes(type)
  if v< -(256**n)%2 | v>(256**n)%2-1 then return "OVER"
  return v
::method integer
  expose env
  use arg o,key,args,type
  cpu=self~cpu; heap=self~heap
  kind="I4"; name="Int32"
  if type=="int64" then do; kind="I8"; name="Int64"; end
  select
    when key=="Parse(string)" then do
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Parse of a string that is null","Value cannot be null. (Parameter 's')")
      text=heap~object(args[1]~v)~text
      v=self~wholeOf(text,type)
      if v=="" then cpu~throw("System.FormatException",'"'text'" is not a number',"The input string '"text"' was not in a correct format.")
      if v=="OVER" then cpu~throw("System.OverflowException",text "does not fit in" type,"Value was either too large or too small for an" name".")
      return .CilValue~new(kind,v)
    end
    when key=="TryParse(string,"type"&)" then do
      if args[2]~kind\=="&" then env~refuse(o)
      v=""
      if args[1]~v\=0 then v=self~wholeOf(heap~object(args[1]~v)~text,type)
      if v=="" | v=="OVER" then do; args[2]~v~put(.CilValue~new(kind,0)); return self~bool(.false); end
      args[2]~v~put(.CilValue~new(kind,v))
      return self~bool(.true)
    end
    otherwise env~refuse(o)
  end
  return .nil

/* ---------- System.Convert ---------- */
::method convert
  expose env
  use arg o,key,args
  cpu=self~cpu; heap=self~heap
  select
    when key=="ToInt32(float64)" then do        /* to the nearest whole number, a tie to the even one */
      w=cilFloatWhole(cilFloatToWhole("ROUND",args[1]~v,8),8)
      if w=="" then w=2**40
      if w< -2147483648 | w>2147483647 then cpu~throw("System.OverflowException",cilFloatText(args[1]~v,8) "does not fit in int32","Value was either too large or too small for an Int32.")
      return .CilValue~new("I4",w)
    end
    when key=="ToDouble(int32)" then return .CilValue~new("R8",cilFloatFromInteger(args[1]~v,8))
    when key=="ToDouble(string)" | key=="ToInt32(string)" then do
      if args[1]~v=0 then call fault "NOT_MODELLED",o~signature "of null"
      if key=="ToDouble(string)" then return self~float(.CilOutsideMethod~new("System.Double::Parse",.false,"float64",.array~of("string"),o~text),"Parse(string)",args,8)
      return self~integer(.CilOutsideMethod~new("System.Int32::Parse",.false,"int32",.array~of("string"),o~text),"Parse(string)",args,"int32")
    end
    otherwise env~refuse(o)
  end
  return .nil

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
  letter=format~left(1); count=format~substr(2)
  hint="Modelled: F and N with a number of digits, for integers and floats; D and X for integers."
  if count\=="" then if verify(count,"0123456789")>0 | count~length>2 then call fault "NOT_MODELLED",'the format "'format'" of a' type "("o~signature")",hint
  upper=letter~upper
  if type=="float64" | type=="float32" then do
    n=8; if type=="float32" then n=4
    if upper\=="F" & upper\=="N" then call fault "NOT_MODELLED",'the format "'format'" of a' type "("o~signature")",hint
    if count=="" then count=2
    return cilFloatFixed(value~v,n,count,upper=="N")
  end
  n=cilTypeBytes(type)
  if n=0 | type=="bool" | type=="char" then call fault "NOT_MODELLED",'the format "'format'" of a' type "("o~signature")",hint
  x=env~shown(o,type,value)                    /* the number as it is written without a format */
  sign=""; if x<0 then sign="-"
  select
    when upper=="F" | upper=="N" then do
      if count=="" then count=2
      return sign||cilFixedText(abs(x)*10**count,1,count,upper=="N")
    end
    when upper=="D" then do
      d=abs(x)
      if count\=="" then if d~length<count then d=d~right(count,"0")
      return sign||d
    end
    when upper=="X" then do
      if x<0 then x=x+256**n
      h=x~d2x
      if letter=="x" then h=h~lower
      if count\=="" then if h~length<count then h=h~right(count,"0")
      return h
    end
    otherwise call fault "NOT_MODELLED",'the format "'format'" of a' type "("o~signature")",hint
  end
/* The width of a hole: {0,8} puts the text at the right of 8 characters, {0,-8} at the left. */
::method aligned
  use arg text,width
  n=cilUtf16Length(text)
  if abs(width)<=n then return text
  if width>0 then return copies(" ",width-n)text
  return text||copies(" ",-width-n)
