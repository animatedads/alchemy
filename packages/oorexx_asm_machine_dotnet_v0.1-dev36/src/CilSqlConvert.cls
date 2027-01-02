/* CilSqlConvert.cls - oorexx_asm_machine_dotnet v0.1-dev20
 *
 * What SqlClient makes of a parameter's value when the parameter has a SqlDbType: the client converts the value to the
 * .NET type of that SqlDbType before it sends it, with the rules of System.Convert.  Each rule and text was read from
 * System.Data.SqlClient 4.6.1.6 on .NET 8 (tests/assemblies/csharp32.cs, csharp33.cs).  What was not measured is
 * refused by name.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilDecimal.cls"
::requires "CilDateTime.cls"
::requires "TSqlDialect.cls"
::options digits 45

::class CilSqlConverter public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2027-01-01"
::method init
  expose env client
  use arg env,client

/* o: the call, for a refusal.  dbType: the number of the SqlDbType.  v: the reference to the value, not null and not
   DBNull.  -> a TSqlTyped */
::method sent
  expose env client source text kind raw wanted
  use arg o,dbType,v
  self~look(o,v)
  select case dbType
    when 0 then return self~whole(o,"Int64",-9223372036854775808,9223372036854775807)
    when 8 then return self~whole(o,"Int32",-2147483648,2147483647)
    when 16 then return self~whole(o,"Int16",-32768,32767)
    when 20 then return self~whole(o,"Byte",0,255)
    when 2 then return self~truth(o)
    when 5 then return .TSqlTyped~new(self~decimal(o),.false)
    when 9, 17 then return .TSqlTyped~new(self~money(o,dbType),.false)
    when 6 then return .TSqlTyped~new(self~double(o,"Double"),.false)
    when 13 then return .TSqlTyped~new(self~single(o),.false)
    when 3, 10, 11, 12, 18, 22 then return .TSqlTyped~new(self~characters(o),.true)
    when 14 then do
      wanted="Guid"
      if kind\=="Guid" then self~fail("System.InvalidCastException")
      return .TSqlTyped~new(text,.true)
    end
    when 4, 15, 31, 33 then return .TSqlTyped~new(self~moment(o,dbType),.true)
    otherwise client~no(o,"The SqlDbType number" dbType "is not modelled.")
  end

/* The value: kind is the .NET name of its type, text its text, raw its number. */
::method look private
  expose env client text kind raw
  use arg o,v
  heap=env~cpu~heap; ob=heap~object(v~v); type=ob~type; raw=.nil
  if type=="string" then do; kind="String"; text=ob~text; return; end
  if type~left(4)\=="box " then client~no(o,"A parameter of this type is not modelled.")
  value=heap~boxed(v~v); type=type~substr(5)
  at=wordpos(type~changeStr("valuetype ",""),"int32 int64 int16 uint8 bool float64 float32 char System.Decimal System.DateTime System.Guid")
  if at=0 then client~no(o,"A parameter of this type is not modelled.")
  kind=word("Int32 Int64 Int16 Byte Boolean Double Single Char Decimal DateTime Guid",at)
  select
    when kind=="Boolean" then do; raw=(value~v<>0); text=word("False True",raw+1); end
    when kind=="Byte" then do; raw=wrap(value~v,1); text=raw; end
    when kind=="Char" then do; raw=wrap(value~v,2); text=env~shown(o,"char",value); end
    otherwise
      text=env~shown(o,type,value)
      raw=value
      if wordpos(kind,"Int32 Int64 Int16")>0 then raw=value~v
  end

::method fail private
  expose env kind wanted
  use arg exception
  m="Failed to convert parameter value from a" kind "to a" wanted"."
  env~cpu~throw(exception,m,m)
::method unmeasured private
  expose client kind wanted
  use arg o
  client~no(o,"What the client makes of this" kind "as a parameter of the type" wanted "was not measured.")

/* text of a double or a decimal -> a plain number; a value that is none, or infinite, is "" */
::method plain private
  use arg t
  if \t~datatype("N") then return ""
  return t

/* A whole number: a string as Int32.Parse reads it; a number with a fraction goes to the nearest, a half to the even one. */
::method whole private
  expose client text kind raw wanted
  use arg o,wanted,low,high
  select
    when kind=="String" then do
      t=text~translate("     ","090A0B0C0D"x)~strip
      sign=""; digits_=t
      if t~left(1)=="-" | t~left(1)=="+" then do; sign=t~left(1); digits_=t~substr(2); end
      if digits_=="" | verify(digits_,"0123456789")>0 then self~fail("System.FormatException")
      n=digits_~strip("L","0"); if n=="" then n=0
      if sign=="-" & n\=0 then n="-"n
      if n~length>40 then self~fail("System.OverflowException")
    end
    when wordpos(kind,"Double Single Decimal")>0 then do
      n=self~plain(text)
      if n=="" then self~fail("System.OverflowException")
      if kind\=="Decimal" & n~abs>=9007199254740992 & n~abs<=high then self~unmeasured(o)
      if n~abs>1e30 then self~fail("System.OverflowException")
      n=self~nearest(n,0)
    end
    when kind=="DateTime" | kind=="Guid" then self~fail("System.InvalidCastException")
    otherwise n=raw
  end
  if n<low | n>high then self~fail("System.OverflowException")
  return .TSqlTyped~new(n,.false)

/* n to so many places, a half to the even neighbour */
::method nearest private
  use arg n,places
  scaled=n*10**places
  down=scaled~trunc; rest=(scaled-down)~abs
  if rest>0.5 | (rest=0.5 & down//2\=0) then down=down+scaled~sign
  if places=0 then return down
  return (down/10**places)~format(,places)~strip

::method truth private
  expose text kind raw wanted
  use arg o
  wanted="Boolean"
  select
    when kind=="String" then do
      t=text~translate("     ","090A0B0C0D"x)~strip~lower
      if t\=="true" & t\=="false" then self~fail("System.FormatException")
      b=(t=="true")
    end
    when wordpos(kind,"Double Single Decimal")>0 then do
      n=self~plain(text)
      if n=="" then self~unmeasured(o)
      b=(n\=0)
    end
    when kind=="Guid" then self~fail("System.InvalidCastException")
    when kind=="Char" | kind=="DateTime" then self~unmeasured(o)
    otherwise b=(raw\=0)
  end
  return .TSqlTyped~new(b,.false)

/* the digits of a text as Decimal.Parse takes them: a sign, digits with commas between, a point.  "" when it is none */
::method numeral private
  expose client
  use arg o,given
  t=given~translate("     ","090A0B0C0D"x)~strip
  sign=""
  if t~left(1)=="-" | t~left(1)=="+" then do; if t~left(1)=="-" then sign="-"; t=t~substr(2); end
  if t=="" then return ""
  if verify(t,"0123456789.,")>0 then do
    if verify(t,"0123456789.,+-() ")=0 then if verify(t,"0123456789","M")>0 then client~no(o,'The number "'given'" as a text is not read.')
    return ""
  end
  parse var t whole "." fraction
  if t~countStr(".")>1 | verify(whole||fraction,"0123456789","M")=0 then return ""
  if fraction~pos(",")>0 | whole~left(1)=="," then client~no(o,'The number "'given'" as a text is not read.')
  whole=whole~changeStr(",","")~strip("L","0"); if whole=="" then whole=0
  if fraction\=="" then return sign||whole"."fraction
  return sign||whole

::method decimal private
  expose env text kind raw wanted
  use arg o
  wanted="Decimal"
  select
    when kind=="String" then do
      n=self~numeral(o,text)
      if n=="" then self~fail("System.FormatException")
      if n~length>28 then self~unmeasured(o)
      return n
    end
    when kind=="Double" | kind=="Single" then do      /* as Convert.ToDecimal: .NET 11 gives the exact value, those before 15 digits */
      if self~plain(text)=="" then self~unmeasured(o)
      size=8; if kind=="Single" then size=4
      d=.CilDecimal~fromFloat(raw~v,size,env~cpu~program~runtime)
      if \d~isA(.Array) then self~fail("System.OverflowException")
      return .CilDecimal~text(d)
    end
    when kind=="Decimal" then return text
    when kind=="Char" | kind=="Guid" then self~fail("System.InvalidCastException")
    when kind=="DateTime" then self~unmeasured(o)
    otherwise return raw
  end
::method money private                     /* four places; a half that lies exactly between was only seen going to the even one */
  expose wanted
  use arg o,dbType
  n=self~decimal(o)
  limit=922337203685477; if dbType=17 then limit=214748
  if n~abs>=limit then self~unmeasured(o)
  scaled=(n*10000)~abs
  if scaled-scaled~trunc=0.5 then if scaled~trunc//2=0 then self~unmeasured(o)
  return self~nearest(n,4)

::method double private
  expose env text kind raw wanted
  use arg o,wanted
  select
    when kind=="String" then do
      n=text~translate("     ","090A0B0C0D"x)~strip
      if n~pos(",")>0 then n=self~numeral(o,n)
      r=""
      if n\=="" then r=cilFloatParse(n,8)
      if r=="NM" then self~unmeasured(o)
      if r=="" then self~fail("System.FormatException")
      n=cilFloatText(r,8)
    end
    when kind=="Single" then n=cilFloatText(raw~v,8)
    when kind=="Double" then n=text
    when kind=="Decimal" then do
      n=cilFloatText(.CilDecimal~toFloat(.CilDecimals~new(env)~decimalOf(o,raw),env~cpu~program~runtime),8)
    end
    when kind=="Char" | kind=="Guid" then self~fail("System.InvalidCastException")
    when kind=="DateTime" then self~unmeasured(o)
    otherwise
      if raw~abs>9007199254740992 then self~unmeasured(o)
      n=raw
  end
  if self~plain(n)=="" then self~unmeasured(o)
  return n
::method single private
  expose kind text wanted
  use arg o
  if kind=="Single" then do
    wanted="Single"
    if self~plain(text)=="" then self~unmeasured(o)
    return text
  end
  n=self~double(o,"Single")
  s=cilFloatText(.CilFloat~convert(cilFloatParse(n,8),8,4),4)
  if s\==n then self~unmeasured(o)          /* a double that a float does not write the same */
  return n

::method characters private
  expose text kind wanted
  use arg o
  wanted="String"
  if kind=="Guid" then self~fail("System.InvalidCastException")
  return text

/* DateTime 4 to 1/300 of a second (as AddWithValue sends it), SmallDateTime 15 to the minute, Date 31, DateTime2 33 */
::method moment private
  expose env client text kind raw wanted
  use arg o,dbType
  wanted="DateTime"
  if kind=="String" then do
    ticks=.CilDate~parse(text,env~culture)
    if ticks=="" then self~fail("System.FormatException")
    if ticks==.nil then self~unmeasured(o)
    if ticks~isA(.Array) then ticks=ticks[1]
    if \ticks~datatype("W") then self~unmeasured(o)
  end
  else if kind=="DateTime" then ticks=.CilDates~new(env)~ticksOf(o,raw)
  else if wordpos(kind,"Int32 Int64 Int16 Byte Double Single Decimal Boolean Char Guid")>0 then self~fail("System.InvalidCastException")
  if dbType=4 then return client~dateTimeText(o,ticks)
  if dbType=15 then do
    minute=600000000
    rest=ticks//minute
    if rest>=299900000 & rest<300000000 then self~unmeasured(o)
    ticks=ticks-rest; if rest>=300000000 then ticks=ticks+minute
  end
  q=.CilDate~parts(ticks)
  day=q[1]~right(4,0)"-"q[2]~right(2,0)"-"q[3]~right(2,0)
  if dbType=31 then return day
  if dbType=15 then if q[1]<1900 | q[1]>2078 then self~unmeasured(o)
  return day q[4]~right(2,0)":"q[5]~right(2,0)":"q[6]~right(2,0)"."q[7]~right(7,0)
