/* CilDateTime.cls - oorexx_asm_machine_dotnet v0.1-dev11
 *
 * System.DateTime and System.TimeSpan.  A DateTime is a count of ticks (100 nanoseconds) since 1 January of the year 1,
 * and a kind (0 unspecified, 1 UTC, 2 local); a TimeSpan is a count of ticks with a sign.  Here each is a struct of the
 * surroundings with plain Rexx fields (ticks, kind), and the arithmetic is whole numbers.
 *
 * The clock.  DateTime.Now, UtcNow and Today do not read the clock of the computer this runs on while a program runs.
 * The surroundings keep a clock as state (CLOCK): it is set by the host, or taken from the computer once, at the first
 * reading; every reading moves it on by one millisecond.  So a run can be repeated, and a step back puts the clock back.
 * The machine has no time zone: local time is UTC.
 *
 * Every text and every rule here was read from the output of the .NET runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 first
 * (tests/assemblies/csharp15.cs; they agree).  Texts are those of the culture without a country.
 * Where a double goes in (AddDays, TimeSpan.FromSeconds) the runtime works in float64 and cuts; that is done here step
 * for step with AsmFloat: AddSeconds(0.0006) adds 5999 ticks, not 6000.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilDateText.cls"
::options digits 60

/* The part of the base class library: System.DateTime and System.TimeSpan, kept by the surroundings. */
::class CilDates public
::constant module_version "0.1-dev29"
::constant module_lastChanged "2027-01-01"
::method init
  expose env
  use arg env
::method cpu
  expose env
  return env~cpu
::method date                              /* ticks and kind -> the value of the chip */
  use arg ticks,kind=0
  f=.directory~new; f["ticks"]=ticks; f["kind"]=kind
  return .CilValue~new("S",.CilStruct~new("System.DateTime",f))
::method span
  use arg ticks
  f=.directory~new; f["ticks"]=ticks
  return .CilValue~new("S",.CilStruct~new("System.TimeSpan",f))
::method isOurs                            /* is this value a DateTime or a TimeSpan?  -> its type name, or "" */
  use arg v
  if v~kind\=="S" then return ""
  n=v~v~typeName
  if n=="System.DateTime" | n=="System.TimeSpan" then return n
  return ""
/* The struct behind a value: itself, what a pointer points to, or what is in a box.  -> the CilStruct, or .nil */
::method structOf
  use arg v
  if v~kind=="&" then do
    s=v~v~get
    if s==.nil then return .CilStruct~new(v~v~type~substr(11))
    v=s
  end
  if v~kind=="O" then do
    if v~v=0 then self~cpu~throw("System.NullReferenceException","a date is asked of null")
    v=self~cpu~heap~at("V."v~v)
    if v==.nil then return .nil
  end
  if v~kind\=="S" then return .nil
  return v~v
::method ticksOf                           /* the ticks of a DateTime or a TimeSpan in any of those forms */
  expose env
  use arg o,v
  s=self~structOf(v)
  if s==.nil then env~refuse(o)
  t=s~field("ticks")
  if t==.nil then return 0
  return t
::method part private                      /* the one field of a DateOnly or a TimeOnly (dev29) */
  use arg v
  f=v~v~fields~allItems
  if f~items=0 then return 0
  return f[1]~v
::method hashOf                            /* GetHashCode: the two halves of the ticks (dev27) */
  use arg o,v
  x=wrap(self~ticksOf(o,v),8); return .CilValue~new("I4",signed(c2d(bitxor(d2c(x%4294967296,4),d2c(x//4294967296,4))),4))
::method kindOf
  use arg v
  s=self~structOf(v)
  if s==.nil then return 0
  k=s~field("kind")
  if k==.nil then return 0
  return k
::method has
  use arg o
  parse value o~name with owner "::" .
  return owner=="System.DateTime" | owner=="System.TimeSpan"
::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)
::method string
  use arg text
  return .CilValue~new("O",self~cpu~heap~newString(text))
::method outOfRange
  use arg text
  self~cpu~throw("System.ArgumentOutOfRangeException","a date that cannot be",text)
::method spanOverflow
  self~cpu~throw("System.OverflowException","a TimeSpan that is too long","TimeSpan overflowed because the duration is too long.")
::method checkedDate                       /* ticks that may be out of range -> the DateTime, or the exception of an addition */
  use arg t,kind
  if t<0 | t>.CilDate~last then self~outOfRange("The added or subtracted value results in an un-representable DateTime. (Parameter 'value')")
  return self~date(t,kind)
::method checkedSpan
  use arg t
  if t< -9223372036854775808 | t>9223372036854775807 then self~spanOverflow
  return self~span(t)
/* value (the bits of a float64) times perUnit ticks, as the runtime works it out.
   DateTime.AddDays and its kin: the whole part exactly, the fraction multiplied as a float64 and cut. */
::method unitsOfDate
  use arg bits,perUnit,most
  x=cilFloatParts(bits,8); f=.CilFloat
  /* Personality: a NaN.  The runtime casts it to a whole number.  .NET 8 on x64 gets the smallest one and the date
     cannot be; .NET 9, 10 and 11 get 0, and the date comes back as it was (measured; the rule of the casts, dev8). */
  if x[1]=="N" then do
    if self~cpu~program~runtime>=9 then return 0
    return ""
  end
  whole=cilFloatToWhole("TRUNCATE",bits,8)
  w=cilFloatWhole(whole,8)
  if w=="" then return ""
  if abs(w)>most then return ""
  frac=f~binary("SUB",bits,whole,8)
  return w*perUnit+cilFloatWhole(f~binary("MUL",frac,cilFloatFromInteger(perUnit,8),8),8)
/* TimeSpan.FromDays and its kin: the product as a float64, cut.  "" for too long, "NAN" for a NaN. */
::method unitsOfSpan
  use arg bits,perUnit
  x=cilFloatParts(bits,8)
  if x[1]=="N" then return "NAN"
  p=.CilFloat~binary("MUL",bits,cilFloatFromInteger(perUnit,8),8)
  t=cilFloatWhole(p,8)
  if t=="" then return ""
  if t>9223372036854775807 | t< -9223372036854775808 then return ""
  return t
::method ratio                             /* ticks / perUnit as a float64: one conversion and one division, as the runtime does */
  use arg t,perUnit
  return .CilValue~new("R8",.CilFloat~binary("DIV",cilFloatFromInteger(t,8),cilFloatFromInteger(perUnit,8),8))
/* The clock of the machine: ticks, UTC.  Each reading moves it on by a millisecond. */
::method now
  expose env
  c=env~at("CLOCK")
  if c==.nil then do
    parse value date("S") with y +4 m +2 d +2
    parse value time("L") with h ":" mi ":" s "." .
    c=.CilDate~ticks(y,m,d,h,mi,s)
  end
  env~set("CLOCK",c+10000)
  return c
::method serve
  expose env
  use arg o,args
  cpu=self~cpu; heap=cpu~heap; d=.CilDate
  parse value o~name with owner "::" member
  if member\==".ctor" & member\=="ToString" & o~instance then if args~items=2 & o~paramTypes[1]=="object" then do      /* Equals and CompareTo of a box (dev27) */
    b=args[2]; short=owner~substr(8)
    if b~v=0 then if member=="CompareTo" then return .CilValue~new("I4",1); else return self~bool(.false)
    same=(heap~object(b~v)~type=="box valuetype" owner)
    if member=="CompareTo" & \same then cpu~throw("System.ArgumentException","CompareTo of another type","Object must be of type" short".")
    if \same then return self~bool(.false)
    return self~compared(o,member,self~ticksOf(o,args[1]),self~ticksOf(o,b))
  end
  types=o~paramTypes~toString("L",",")~changeStr("valuetype System.DateTimeKind","kind")~changeStr("valuetype System.DateTime","DateTime")~changeStr("valuetype System.TimeSpan","TimeSpan")
  key=member"("types")"
  day=d~perDay; second=d~perSecond
  if member==".ctor" then do
    first=1; place=.nil
    if args~items>o~paramTypes~items then do; first=2; place=args[1]; end
    a=.array~new
    do k=first to args~items; a~append(args[k]~v); end
    if owner=="System.TimeSpan" then do
      select case types
        when "int64" then t=a[1]
        when "int32,int32,int32" then t=((a[1]*60+a[2])*60+a[3])*second
        when "int32,int32,int32,int32" then t=(((a[1]*24+a[2])*60+a[3])*60+a[4])*second
        when "int32,int32,int32,int32,int32" then t=(((a[1]*24+a[2])*60+a[3])*60+a[4])*second+a[5]*10000
        when "int32,int32,int32,int32,int32,int32" then t=(((a[1]*24+a[2])*60+a[3])*60+a[4])*second+a[5]*10000+a[6]*10
        otherwise env~refuse(o)
      end
      r=self~checkedSpan(t)
    end
    else do
      kind=0
      select case types
        when "int64" then t=a[1]
        when "int64,kind" then do; t=a[1]; kind=a[2]; end
        when "int32,int32,int32" then t=d~ticks(a[1],a[2],a[3])
        when "int32,int32,int32,int32,int32,int32" then t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6])
        when "int32,int32,int32,int32,int32,int32,kind" then do; t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6]); kind=a[7]; end
        when "valuetype System.DateOnly,valuetype System.TimeOnly" then t=self~part(args[1])*864000000000+self~part(args[2])      /* dev29 */
        when "valuetype System.DateOnly,valuetype System.TimeOnly,kind" then do; t=self~part(args[1])*864000000000+self~part(args[2]); kind=a[3]; end
        when "int32,int32,int32,int32,int32,int32,int32" then t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6],a[7])
        when "int32,int32,int32,int32,int32,int32,int32,int32" then do
          t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6],a[7]); if a[8]<0 | a[8]>999 then t="TIME"
          if datatype(t,"W") then t=t+a[8]*10
        end
        when "int32,int32,int32,int32,int32,int32,int32,kind" then do; t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6],a[7]); kind=a[8]; end
        otherwise env~refuse(o)
      end
      if t=="" then self~outOfRange("Year, Month, and Day parameters describe an un-representable DateTime.")
      if t=="TIME" then do k=7 to a~items; if k<9 then if a[k]<0 | a[k]>999 then self~outOfRange("Valid values are between 0 and 999, inclusive. (Parameter '"word("millisecond microsecond",k-6)"')"); end
      if t=="TIME" then self~outOfRange("Hour, Minute, and Second parameters describe an un-representable DateTime.")
      if t<0 | t>d~last then self~outOfRange("Ticks must be between DateTime.MinValue.Ticks and DateTime.MaxValue.Ticks. (Parameter 'ticks')")
      r=self~date(t,kind)
    end
    if place==.nil then return r
    if place~kind\=="&" then env~refuse(o)
    place~v~put(r)
    return .nil
  end
  if owner=="System.TimeSpan" then do
    if wordpos(member,"Parse TryParse ParseExact TryParseExact")>0 then return self~readSpan(o,member,args)
    if wordpos(member,"Multiply op_Multiply Divide op_Division")>0 then return self~scaled(o,member,types,args)
    froms="FromDays FromHours FromMinutes FromSeconds FromMilliseconds FromTicks FromMicroseconds"
    units=.array~of(day,36000000000,600000000,second,10000,1,10)
    w=wordpos(member,froms)
    if w>0 then do
      if types=="int64" & member=="FromTicks" then return self~checkedSpan(args[1]~v)
      if types\=="float64" then env~refuse(o)
      t=self~unitsOfSpan(args[1]~v,units[w])
      if t=="NAN" then cpu~throw("System.ArgumentException","a TimeSpan of NaN","TimeSpan does not accept floating point Not-a-Number values.")
      if t=="" then self~spanOverflow
      return self~span(t)
    end
    t=self~ticksOf(o,args[1])
    select
      when key=="get_Ticks()" then return .CilValue~new("I8",t)
      when key=="get_Days()" then return .CilValue~new("I4",t%day)
      when key=="get_Hours()" then return .CilValue~new("I4",(t%36000000000)//24)
      when key=="get_Minutes()" then return .CilValue~new("I4",(t%600000000)//60)
      when key=="get_Seconds()" then return .CilValue~new("I4",(t%second)//60)
      when key=="get_Milliseconds()" then return .CilValue~new("I4",(t%10000)//1000)
      when key=="get_Microseconds()" then return .CilValue~new("I4",(t%10)//1000)
      when key=="get_Nanoseconds()" then return .CilValue~new("I4",(t//10)*100)
      when key=="get_TotalMicroseconds()" then return self~ratio(t,10)
      when key=="get_TotalNanoseconds()" then return .CilValue~new("R8",.CilFloat~binary("MUL",cilFloatFromInteger(t,8),cilFloatFromInteger(100,8),8))
      when key=="GetHashCode()" then return self~hashOf(o,args[1])
      when key=="op_UnaryPlus(TimeSpan)" then return self~span(t)
      when key=="ToString(string)" then return self~string(self~told(o,.CilDateText~span(t,env~textOf(args[2]),env~culture)))
      when key=="get_TotalDays()" then return self~ratio(t,day)
      when key=="get_TotalHours()" then return self~ratio(t,36000000000)
      when key=="get_TotalMinutes()" then return self~ratio(t,600000000)
      when key=="get_TotalSeconds()" then return self~ratio(t,second)
      when key=="get_TotalMilliseconds()" then return self~ratio(t,10000)
      when key=="ToString()" then return self~string(d~spanText(t))
      when key=="Duration()" then do
        if t= -9223372036854775808 then cpu~throw("System.OverflowException","Duration of the smallest TimeSpan","The duration cannot be returned for TimeSpan.MinValue because the absolute value of TimeSpan.MinValue exceeds the value of TimeSpan.MaxValue.")
        return self~span(abs(t))
      end
      when key=="Negate()" | key=="op_UnaryNegation(TimeSpan)" then do
        if t= -9223372036854775808 then cpu~throw("System.OverflowException","the smallest TimeSpan negated","Negating the minimum value of a twos complement number is invalid.")
        return self~span(-t)
      end
      when key=="Add(TimeSpan)" | key=="op_Addition(TimeSpan,TimeSpan)" then return self~checkedSpan(t+self~ticksOf(o,args[2]))
      when key=="Subtract(TimeSpan)" | key=="op_Subtraction(TimeSpan,TimeSpan)" then return self~checkedSpan(t-self~ticksOf(o,args[2]))
      when args~items=2 & (types=="TimeSpan" | types=="TimeSpan,TimeSpan") then return self~compared(o,member,t,self~ticksOf(o,args[2]))
      otherwise env~refuse(o)
    end
  end
  /* System.DateTime */
  if member=="DateText" then do                /* (ticks, offset in minutes, format), of a DateTimeOffset */
    return self~string(self~told(o,.CilDateText~text(args[1]~v,0,env~textOf(args[3]),env~culture,args[2]~v)))
  end
  if member=="DateRead" then do                /* (text, format or formats, exact, styles, try, ticks&, offset&): is it a date? */
    exact=(args[3]~v\=0)
    r=self~reading(o,args[1],args[2],exact,args[4]~v,args[5]~v\=0,"input")
    if r~items=1 then return self~bool(.false)
    offset=r[2]; if offset=="" then offset=0
    args[6]~v~put(.CilValue~new("I8",r[1])); args[7]~v~put(.CilValue~new("I4",offset))
    return self~bool(.true)
  end
  select
    when key=="get_Now()" then return self~date(self~now,2)
    when key=="get_UtcNow()" then return self~date(self~now,1)
    when key=="get_Today()" then do; t=self~now; return self~date(t-t//day,2); end
    when key=="DaysInMonth(int32,int32)" then do
      if args[1]~v<1 | args[1]~v>9999 | args[2]~v<1 | args[2]~v>12 then self~outOfRange("Month must be between one and twelve. (Parameter 'month')")
      return .CilValue~new("I4",d~daysIn(args[1]~v,args[2]~v))
    end
    when key=="IsLeapYear(int32)" then do
      if args[1]~v<1 | args[1]~v>9999 then self~outOfRange("Year must be between 1 and 9999. (Parameter 'year')")
      return self~bool(d~leap(args[1]~v))
    end
    when wordpos(member,"Parse TryParse ParseExact TryParseExact")>0 then return self~read(o,key,member,args)
    when key=="SpecifyKind(DateTime,kind)" then return self~date(self~ticksOf(o,args[1]),args[2]~v)
    when key=="FromBinary(int64)" then do
      v=wrap(args[1]~v,8); kind=word("0 1 2 2",v%2**62+1); v=v//2**62
      if v>d~last then env~refuse(o)
      return self~date(v,kind)
    end
    when key=="FromFileTimeUtc(int64)" | key=="FromFileTime(int64)" then do
      if args[1]~v<0 | args[1]~v>d~last-504911232000000000 then env~refuse(o)
      return self~date(args[1]~v+504911232000000000,1+(member=="FromFileTime"))
    end
    when key=="FromOADate(float64)" then do    /* days since 30 December 1899, to the millisecond */
      f=.CilFloat; half="0.5"; if args[1]~v>=2**63 then half="-0.5"
      ms=cilFloatWhole(cilFloatToWhole("TRUNCATE",f~binary("ADD",f~binary("MUL",args[1]~v,cilFloatFromInteger(86400000,8),8),cilFloatParse(half,8),8),8),8)
      if ms=="" then env~refuse(o)
      if ms<0 then ms=ms-(ms//86400000)*2
      t=(ms+59926435200000)*10000
      if t<31241376000000000 | t>d~last then env~refuse(o)
      return self~date(t)
    end
    when key=="Compare(DateTime,DateTime)" then return .CilValue~new("I4",sign(self~ticksOf(o,args[1])-self~ticksOf(o,args[2])))
    otherwise nop
  end
  t=self~ticksOf(o,args[1]); kind=self~kindOf(args[1])
  p=d~parts(t)
  gets="get_Year() get_Month() get_Day() get_Hour() get_Minute() get_Second()"
  w=wordpos(key,gets)
  if w>0 then return .CilValue~new("I4",p[w])
  adds="AddDays AddHours AddMinutes AddSeconds AddMilliseconds"
  w=wordpos(member,adds)
  if w>0 & types=="float64" then do
    per=.array~of(day,36000000000,600000000,second,10000)[w]
    n=self~unitsOfDate(args[2]~v,per,(d~last+1)%per)
    if n=="" then self~outOfRange("Value to add was out of range. (Parameter 'value')")
    return self~checkedDate(t+n,kind)
  end
  select
    when key=="get_Millisecond()" then return .CilValue~new("I4",p[7]%10000)
    when key=="get_Microsecond()" then return .CilValue~new("I4",(p[7]%10)//1000)
    when key=="get_Nanosecond()" then return .CilValue~new("I4",(p[7]//10)*100)
    when key=="AddMicroseconds(float64)" then do
      n=self~unitsOfDate(args[2]~v,10,(d~last+1)%10)
      if n=="" then self~outOfRange("Value to add was out of range. (Parameter 'value')")
      return self~checkedDate(t+n,kind)
    end
    when key=="ToUniversalTime()" then return self~date(t,1)      /* no time zone: the same time (dev27) */
    when key=="ToLocalTime()" then return self~date(t,2)
    when key=="IsDaylightSavingTime()" then return self~bool(.false)
    when key=="ToBinary()" then return .CilValue~new("I8",signed(t+kind*2**62,8))
    when key=="ToFileTimeUtc()" | key=="ToFileTime()" then do
      if t<504911232000000000 then env~refuse(o)
      return .CilValue~new("I8",t-504911232000000000)
    end
    when key=="ToOADate()" then do
      if t=0 then return .CilValue~new("R8",0)
      if t<31241376000000000 then env~refuse(o)
      ms=(t-599264352000000000)%10000
      if ms<0 then do; rest=ms//86400000; if rest\=0 then ms=ms-(86400000+rest)*2; end
      return .CilValue~new("R8",.CilFloat~binary("DIV",cilFloatFromInteger(ms,8),cilFloatFromInteger(86400000,8),8))
    end
    when key=="Deconstruct(int32&,int32&,int32&)" then do
      do k=1 to 3; args[k+1]~v~put(.CilValue~new("I4",p[k])); end
      return .nil
    end
    when key=="GetHashCode()" then return self~hashOf(o,args[1])
    when key=="get_DayOfWeek()" then return .CilValue~new("I4",p[8])
    when key=="get_DayOfYear()" then return .CilValue~new("I4",p[9])
    when key=="get_Ticks()" then return .CilValue~new("I8",t)
    when key=="get_Kind()" then return .CilValue~new("I4",kind)
    when key=="get_Date()" then return self~date(t-t//day,kind)
    when key=="get_TimeOfDay()" then return self~span(t//day)
    when key=="AddTicks(int64)" then return self~checkedDate(t+args[2]~v,kind)
    when key=="AddMonths(int32)" | key=="AddYears(int32)" then do
      n=args[2]~v
      if member=="AddYears" then do
        if n< -10000 | n>10000 then self~outOfRange("Years value must be between +/-10000. (Parameter 'value')")
        n=n*12
      end
      else if n< -120000 | n>120000 then self~outOfRange("Months value must be between +/-120000. (Parameter 'months')")
      r=d~addMonths(t,n)
      if r=="" then self~outOfRange("The added or subtracted value results in an un-representable DateTime. (Parameter '"word("months value",1+(member=="AddYears"))"')")
      return self~date(r,kind)
    end
    when key=="Add(TimeSpan)" | key=="op_Addition(DateTime,TimeSpan)" then return self~checkedDate(t+self~ticksOf(o,args[2]),kind)
    when key=="Subtract(TimeSpan)" | key=="op_Subtraction(DateTime,TimeSpan)" then return self~checkedDate(t-self~ticksOf(o,args[2]),kind)
    when key=="Subtract(DateTime)" | key=="op_Subtraction(DateTime,DateTime)" then return self~span(t-self~ticksOf(o,args[2]))
    when key=="ToString()" then return self~string(d~text(t,kind,"",env~culture))
    when key=="ToString(string)" then return self~string(self~formatted(o,t,kind,env~textOf(args[2])))
    when key=="ToShortDateString()" then return self~string(d~text(t,kind,"d",env~culture))
    when key=="ToLongDateString()" then return self~string(d~text(t,kind,"D",env~culture))
    when key=="ToShortTimeString()" then return self~string(d~text(t,kind,"t",env~culture))
    when key=="ToLongTimeString()" then return self~string(d~text(t,kind,"T",env~culture))
    when args~items=2 & (types=="DateTime" | types=="DateTime,DateTime") then return self~compared(o,member,t,self~ticksOf(o,args[2]))
    otherwise env~refuse(o)
  end
  return .nil
/* Parse, TryParse, ParseExact and TryParseExact of DateTime; the intrinsic of DateTimeOffset asks them as well (dev27).
   .NET throws for a format that is none in TryParseExact too. */
::method read
  expose env
  use arg o,key,member,args
  heap=self~cpu~heap; try=(member~left(3)=="Try"); exact=(member~right(5)=="Exact")
  key=key~changeStr("valuetype System.Globalization.DateTimeStyles","style")
  n=args~items; out=.nil; styles=0
  if try then do; out=args[n]; if out~kind\=="&" then env~refuse(o); n=n-1; end
  if o~paramTypes[n]~right(14)=="DateTimeStyles" then do; styles=args[n]~v; n=n-1; end
  if exact\=(n=2) | n>2 | o~paramTypes[1]\=="string" then env~refuse(o)
  r=self~reading(o,args[1],args[n],exact,styles,try,"s")
  if r~items=1 then do; out~v~put(self~date(0)); return self~bool(.false); end
  r=.CilDateText~styled(r,styles)
  if r==.nil then call fault "NOT_MODELLED",o~signature "of a date that its offset moves out of the years 1 to 9999"
  if \try then return self~date(r[1],r[2])
  out~v~put(self~date(r[1],r[2])); return self~bool(.true)
::method readSpan                          /* TimeSpan.Parse and its kin (dev27) */
  expose env
  use arg o,member,args
  cpu=self~cpu; heap=cpu~heap; try=(member~left(3)=="Try"); exact=(member~right(5)=="Exact")
  n=args~items; out=.nil; styles=0
  if try then do; out=args[n]; if out~kind\=="&" then env~refuse(o); n=n-1; end
  if o~paramTypes[n]~right(14)=="TimeSpanStyles" then do; styles=args[n]~v; n=n-1; end
  if exact\=(n=2) | n>2 | o~paramTypes[1]\=="string" | styles<0 | styles>1 then env~refuse(o)
  formats=.array~of("")
  do k=1 to n
    if args[k]~v\=0 then iterate
    if try then do; out~v~put(self~span(0)); return self~bool(.false); end
    cpu~throw("System.ArgumentNullException","a time span of null","Value cannot be null. (Parameter '"word("input format",k)"')")
  end
  text=heap~object(args[1]~v)~text
  if exact then if heap~object(args[2]~v)~type=="string" then formats[1]=heap~object(args[2]~v)~text
  else do k=0 to heap~object(args[2]~v)~length-1
    v=heap~element(args[2]~v,k); if v~v=0 then env~refuse(o)
    formats[k+1]=heap~object(v~v)~text
  end
  do f over formats
    if exact then r=.CilDateText~spanExact(text,f); else r=.CilDateText~spanRead(text)
    if r==.nil then call fault "NOT_MODELLED",o~signature 'of "'text'"' f
    if \r~isA(.array) then leave
  end
  if formats~items>1 & r~isA(.array) then if try then nop; else env~refuse(o)
  if \r~isA(.array) then do
    if styles=1 & f~length>1 then r=-r         /* AssumeNegative, for a custom format */
    if \try then return self~span(r)
    out~v~put(self~span(r)); return self~bool(.true)
  end
  if try then do; out~v~put(self~span(0)); return self~bool(.false); end
  if r~items=2 then cpu~throw(r[1],'"'text'"',r[2])
  cpu~throw("System.FormatException",'"'text'" is no time span',r[1])
::method scaled                            /* times and divided by, as a float64, to the nearest tick, a tie to the even one */
  expose env
  use arg o,member,types,args
  a=args[1]; b=args[2]; f=.CilFloat
  if types=="float64,TimeSpan" then do; a=args[2]; b=args[1]; end
  x=cilFloatFromInteger(self~ticksOf(o,a),8)
  if member~pos("Di")>0 then do
    if b~kind\=="R8" then return .CilValue~new("R8",f~binary("DIV",x,cilFloatFromInteger(self~ticksOf(o,b),8),8))
    op="DIV"; name="divisor"
  end
  else do; op="MUL"; name="factor"; end
  if b~kind\=="R8" then env~refuse(o)
  if cilFloatParts(b~v,8)[1]=="N" then self~cpu~throw("System.ArgumentException","a TimeSpan and NaN","TimeSpan does not accept floating point Not-a-Number values. (Parameter '"name"')")
  w=cilFloatWhole(cilFloatToWhole("ROUND",f~binary(op,x,b~v,8),8),8)
  if w=="" then do; if cilFloatParts(f~binary(op,x,b~v,8),8)[1]=="N" then self~cpu~throw("System.ArgumentException","a TimeSpan that is NaN","TimeSpan does not accept floating point Not-a-Number values."); self~spanOverflow; end
  if w>9223372036854775807 | w< -9223372036854775808 then self~spanOverflow
  return self~span(w)
/* -> what CilDateText gives, or the exception; with try an array of one element says that it is no date */
::method reading
  expose env
  use arg o,given,format,exact,styles,try,name
  cpu=self~cpu; heap=cpu~heap; runtime=cpu~program~runtime
  why=""
  if styles<0 | styles>255 then env~refuse(o)
  if styles%32//4=3 then why="The DateTimeStyles values AssumeLocal and AssumeUniversal cannot be used together. (Parameter 'styles')"
  else if styles%128=1 & styles%16//8>0 then why="The DateTimeStyles value RoundtripKind cannot be used with the values AssumeLocal, AssumeUniversal or AdjustToUniversal. (Parameter 'styles')"
  if why\=="" then do; if o~name~left(15)\=="System.DateTime" then env~refuse(o); cpu~throw("System.ArgumentException","styles" styles,why); end
  if given~v=0 then do
    if try then return .array~of("null")
    cpu~throw("System.ArgumentNullException","a date of null","Value cannot be null. (Parameter '"name"')")
  end
  text=heap~object(given~v)~text
  today=self~now; today=today-today//.CilDate~perDay
  if styles%8//2=1 then today=0                /* NoCurrentDateDefault: 1 January of the year 1 */
  if \exact then r=.CilDateText~parse(text,env~culture,today,runtime)
  else do
    formats=.array~new
    if format~v=0 then do
      if try then return .array~of("null")
      cpu~throw("System.ArgumentNullException","a format of null","Value cannot be null. (Parameter 'format')")
    end
    if heap~object(format~v)~type=="string" then formats~append(heap~object(format~v)~text)
    else do k=0 to heap~object(format~v)~length-1
      v=heap~element(format~v,k); if v~v=0 then env~refuse(o)
      formats~append(heap~object(v~v)~text)
    end
    if formats~items=0 then env~refuse(o)
    do f over formats
      r=.CilDateText~exact(text,f,env~culture,today,styles//8,runtime)
      if r==.nil then leave
      if r~items=2 then cpu~throw("System.FormatException",'the format "'f'"',r[2])
      if r~items>2 then leave
    end
    if r\==.nil then if formats~items>1 & r~items=1 then r=.CilDateText~noDate(text)
  end
  if r==.nil then do
    hint="Read: numbers in the order of the culture, names of months and days, AM and PM, Z, GMT and offsets."
    if exact then call fault "NOT_MODELLED",o~signature 'of "'text'" with the format "'f'"',hint
    call fault "NOT_MODELLED",o~signature 'of "'text'"',hint
  end
  if r~items=1 & \try then cpu~throw("System.FormatException",'"'text'" is no date',r[1])
  return r
::method compared                          /* the comparisons of both types, by their ticks */
  expose env
  use arg o,member,a,b
  select case member
    when "op_Equality", "Equals" then return self~bool(a=b)
    when "op_Inequality" then return self~bool(a\=b)
    when "op_LessThan" then return self~bool(a<b)
    when "op_LessThanOrEqual" then return self~bool(a<=b)
    when "op_GreaterThan" then return self~bool(a>b)
    when "op_GreaterThanOrEqual" then return self~bool(a>=b)
    when "CompareTo", "Compare" then return .CilValue~new("I4",sign(a-b))
    otherwise env~refuse(o)
  end
/* The text of a value of one of the two types, with a format or without: for ToString, a hole of a text, the console. */
::method formatted
  expose env
  use arg o,t,kind,format
  return self~told(o,.CilDateText~text(t,kind,format,env~culture))
::method told                              /* a text, or the FormatException of its format */
  expose env
  use arg o,r
  if r~isA(.array) then self~cpu~throw("System.FormatException","a format that is none ("o~signature")",r[1])
  return r
::method shown                             /* a value of the chip that is a DateTime or a TimeSpan -> its text */
  expose env
  use arg o,v,format=""
  s=self~structOf(v)
  if s~typeName=="System.TimeSpan" then do
    return self~told(o,.CilDateText~span(self~ticksOf(o,v),format,env~culture))
  end
  return self~formatted(o,self~ticksOf(o,v),self~kindOf(v),format)
