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
::options digits 60

/* The arithmetic of dates.  Nothing here knows the chip.  "" from a method means: there is no such date. */
::class CilDate public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2027-01-01"
::constant perDay 864000000000
::constant perSecond 10000000
::constant last 3155378975999999999            /* the ticks of DateTime.MaxValue */
::constant dayNames "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
::constant monthNames "January February March April May June July August September October November December"
::method leap class
  use arg y
  return (y//4=0 & y//100\=0) | y//400=0
::method daysIn class
  use arg y,m
  if m=2 then return 28+self~leap(y)
  return word("31 28 31 30 31 30 31 31 30 31 30 31",m)
::method days class                        /* year, month, day -> days since 1 January of the year 1, or "" */
  use arg y,m,d
  if \datatype(y,"W") | \datatype(m,"W") | \datatype(d,"W") then return ""
  if y<1 | y>9999 | m<1 | m>12 | d<1 then return ""
  if d>self~daysIn(y,m) then return ""
  n=(y-1)*365+(y-1)%4-(y-1)%100+(y-1)%400
  do k=1 to m-1; n=n+self~daysIn(y,k); end
  return n+d-1
/* ticks of a date and a time of day, or "" (which, "TIME" or "DATE", is said by the caller) */
::method ticks class
  use arg y,m,d,h=0,mi=0,s=0,ms=0
  n=self~days(y,m,d)
  if n=="" then return ""
  if h<0 | h>23 | mi<0 | mi>59 | s<0 | s>59 | ms<0 | ms>999 then return "TIME"
  return n*self~perDay+((h*60+mi)*60+s)*self~perSecond+ms*10000
::method parts class                       /* ticks -> array(year, month, day, hour, minute, second, ticks of the second, day of week, day of year) */
  use arg t
  n=t%self~perDay; rest=t//self~perDay
  dow=(n+1)//7
  y400=n%146097; n=n-y400*146097
  y100=n%36524; if y100=4 then y100=3
  n=n-y100*36524
  y4=n%1461; n=n-y4*1461
  y1=n%365; if y1=4 then y1=3
  n=n-y1*365
  y=y400*400+y100*100+y4*4+y1+1
  doy=n+1
  do m=1 to 12
    k=self~daysIn(y,m)
    if n<k then leave
    n=n-k
  end
  secs=rest%self~perSecond
  return .array~of(y,m,n+1,secs%3600,(secs%60)//60,secs//60,rest//self~perSecond,dow,doy)
::method addMonths class                   /* ticks and months -> ticks, or "" when the year leaves 1 to 9999 */
  use arg t,months
  p=self~parts(t)
  total=p[1]*12+p[2]-1+months
  y=total%12; m=total//12+1
  if total<12 | y>9999 then return ""
  d=min(p[3],self~daysIn(y,m))
  return self~days(y,m,d)*self~perDay+t//self~perDay
/* The text of a DateTime for a format.  -> the text, or .nil for a format that is not modelled.
   No format: MM/dd/yyyy HH:mm:ss.  One letter: a standard format.  More: the letters of a custom format. */
::method text class
  use arg t,kind,format="",culture=""
  british=(culture=="en-GB" & \(format=="R" | format=="r"))      /* Sept, am and pm (dev26, csharp76.cs) */
  if culture=="en-GB" then do                  /* dev24; measured with LANG=en_GB on .NET 8 and 11 */
    if format=="" then format="G"
    p=pos(format,"dDgGfFmMyY")
    if format~length=1 & p>0 then format=.array~of("dd/MM/yyyy","dddd d MMMM yyyy","dd/MM/yyyy HH:mm","dd/MM/yyyy HH:mm:ss","dddd d MMMM yyyy HH:mm","dddd d MMMM yyyy HH:mm:ss","d MMMM","d MMMM","MMMM yyyy","MMMM yyyy")[p]
  end
  if format=="" then format="G"
  if format~length=1 then do
    long="dddd, dd MMMM yyyy"
    select case format
      when "d" then format="MM/dd/yyyy"
      when "D" then format=long
      when "t" then format="HH:mm"
      when "T" then format="HH:mm:ss"
      when "g" then format="MM/dd/yyyy HH:mm"
      when "G" then format="MM/dd/yyyy HH:mm:ss"
      when "f" then format=long "HH:mm"
      when "F" then format=long "HH:mm:ss"
      when "s" then format="yyyy-MM-ddTHH:mm:ss"
      when "o", "O" then format="yyyy-MM-ddTHH:mm:ss.fffffffK"
      when "u" then format="yyyy-MM-dd HH:mm:ssZ"
      when "M", "m" then format="MMMM dd"
      when "Y", "y" then format="yyyy MMMM"
      when "R", "r" then format="ddd, dd MMM yyyy HH:mm:ss 'GMT'"
      otherwise return .nil
    end
  end
  else if format~left(1)=="%" & format~length=2 then format=format~substr(2)
  p=self~parts(t); out=""; i=1; n=format~length
  do while i<=n
    c=format~substr(i,1)
    k=1
    do while i+k<=n & format~substr(i+k,1)==c; k=k+1; end
    select
      when c=="y" then do
        v=p[1]; if k<=2 then v=p[1]//100
        out=out||right(v,max(k,length(v)),"0")
      end
      when c=="M" then do
        if k<=2 then out=out||right(p[2],max(k,length(p[2])),"0")
        else if k=3 then do; m=self~monthNames~word(p[2])~left(3); if british & p[2]=9 then m="Sept"; out=out||m; end
        else out=out||self~monthNames~word(p[2])
      end
      when c=="d" then do
        if k<=2 then out=out||right(p[3],max(k,length(p[3])),"0")
        else if k=3 then out=out||self~dayNames~word(p[8]+1)~left(3)
        else out=out||self~dayNames~word(p[8]+1)
      end
      when c=="H" then do; if k>2 then return .nil; out=out||right(p[4],max(k,length(p[4])),"0"); end
      when c=="h" then do
        if k>2 then return .nil
        h=p[4]//12; if h=0 then h=12
        out=out||right(h,max(k,length(h)),"0")
      end
      when c=="m" then do; if k>2 then return .nil; out=out||right(p[5],max(k,length(p[5])),"0"); end
      when c=="s" then do; if k>2 then return .nil; out=out||right(p[6],max(k,length(p[6])),"0"); end
      when c=="f" then do; if k>7 then return .nil; out=out||right(p[7],7,"0")~left(k); end
      when c=="t" then do
        if k>2 then return .nil
        w="AM"; if p[4]>=12 then w="PM"
        if british then w=w~lower
        out=out||w~left(k)
      end
      when c=="K" then do
        if k>1 then return .nil
        if kind=1 then out=out"Z"
        if kind=2 then out=out"+00:00"
      end
      when c=="'" | c=='"' then do
        e=format~pos(c,i+1)
        if e=0 then return .nil
        out=out||format~substr(i+1,e-i-1); k=e-i+1
      end
      when c=="\" then do
        if i=n then return .nil
        out=out||format~substr(i+1,1); k=2
      end
      when c=="F" | c=="z" | c=="g" | c=="%" then return .nil
      otherwise out=out||copies(c,k)
    end
    i=i+k
  end
  return out
/* The text of a TimeSpan: [-][d.]hh:mm:ss[.fffffff] */
::method spanText class
  use arg t
  sign=""; if t<0 then do; sign="-"; t=-t; end
  d=t%self~perDay; rest=t//self~perDay; secs=rest%self~perSecond; frac=rest//self~perSecond
  out=right(secs%3600,2,"0")":"right((secs%60)//60,2,"0")":"right(secs//60,2,"0")
  if d>0 then out=d"."out
  if frac>0 then out=out"."right(frac,7,"0")
  return sign||out
/* Text -> ticks as DateTime.Parse reads it, for the forms that are modelled:
   2026-12-31, 2026-12-31 14:30, 2026-12-31 14:30:05, 2026-12-31T14:30:05.25, 12/31/2026, 12/31/2026 6:45:07.
   "" when it is no date; .nil when it may be a date that is written in a way not modelled here. */
::method parse class
  use arg text,culture=""
  t=text~strip
  if t=="" then return ""                      /* dev26, and the next line: measured in csharp74.cs */
  if verify(t~strip("L","-"),"0123456789")=0 then do; if t~length<12 then return ""; return .nil; end
  if verify(t,"0123456789-/:. T")>0 then do
    if verify(t,"0123456789","M")=0 then if self~strange(t) then return ""      /* one word that is no part of a date */
    return .nil
  end
  parse var t date +10 mark +1 time
  if t~pos("/")>0 then do
    parse var t date " " time
    mark=" "
    if culture=="en-GB" then parse var date d "/" m "/" y
    else parse var date m "/" d "/" y
    if date~countStr("/")\=2 then return .nil
    if y~length\=4 then return .nil
  end
  else do
    if date~length<10 | date~substr(5,1)\=="-" | date~substr(8,1)\=="-" then return .nil
    parse var date y "-" m "-" d
    if mark\=="" & mark\==" " & mark\=="T" then return .nil
  end
  h=0; mi=0; s=0; frac=0
  time=time~strip
  if time\=="" then do
    parse var time h ":" mi ":" s
    if mi=="" then return .nil
    if s=="" then s=0
    parse var s s "." f
    if f\=="" then do
      if \datatype(f,"W") | f~length>7 then return .nil
      frac=left(f,7,"0")
    end
    if \datatype(h,"W") | \datatype(mi,"W") | \datatype(s,"W") then return ""
  end
  if \datatype(y,"W") | \datatype(m,"W") | \datatype(d,"W") then return ""
  r=self~ticks(y,m,d,h,mi,s)
  if r=="" | r=="TIME" then return ""
  return r+frac
::method strange class                     /* one word of letters that no date has in it */
  use arg t
  if verify(t,xrange("A","Z")xrange("a","z"))>0 | t=="" then return .false
  w=t~lower
  if wordpos(w~left(3),"jan feb mar apr may jun jul aug sep oct nov dec mon tue wed thu fri sat sun")>0 then return .false
  return wordpos(w,"a p am pm t z gmt utc ad bc of st nd rd th era")=0
::method refusal class                     /* the text of the FormatException of DateTime.Parse */
  use arg text
  if self~strange(text~strip) then return "The string '"text"' was not recognized as a valid DateTime. There is an unknown word starting at index '"verify(text,' ')-1"'."
  return "String '"text"' was not recognized as a valid DateTime."

/* The part of the base class library: System.DateTime and System.TimeSpan, kept by the surroundings. */
::class CilDates public
::constant module_version "0.1-dev26"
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
        when "int32,int32,int32,int32,int32,int32,int32" then t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6],a[7])
        when "int32,int32,int32,int32,int32,int32,int32,kind" then do; t=d~ticks(a[1],a[2],a[3],a[4],a[5],a[6],a[7]); kind=a[8]; end
        otherwise env~refuse(o)
      end
      if t=="" then self~outOfRange("Year, Month, and Day parameters describe an un-representable DateTime.")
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
    froms="FromDays FromHours FromMinutes FromSeconds FromMilliseconds FromTicks"
    units=.array~of(day,36000000000,600000000,second,10000,1)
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
      when key=="get_TotalDays()" then return self~ratio(t,day)
      when key=="get_TotalHours()" then return self~ratio(t,36000000000)
      when key=="get_TotalMinutes()" then return self~ratio(t,600000000)
      when key=="get_TotalSeconds()" then return self~ratio(t,second)
      when key=="get_TotalMilliseconds()" then return self~ratio(t,10000)
      when key=="ToString()" then return self~string(d~spanText(t))
      when key=="Duration()" then return self~checkedSpan(abs(t))
      when key=="Negate()" | key=="op_UnaryNegation(TimeSpan)" then return self~checkedSpan(-t)
      when key=="Add(TimeSpan)" | key=="op_Addition(TimeSpan,TimeSpan)" then return self~checkedSpan(t+self~ticksOf(o,args[2]))
      when key=="Subtract(TimeSpan)" | key=="op_Subtraction(TimeSpan,TimeSpan)" then return self~checkedSpan(t-self~ticksOf(o,args[2]))
      when args~items=2 & (types=="TimeSpan" | types=="TimeSpan,TimeSpan") then return self~compared(o,member,t,self~ticksOf(o,args[2]))
      otherwise env~refuse(o)
    end
  end
  /* System.DateTime */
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
    when key=="Parse(string)" | key=="TryParse(string,DateTime&)" then do
      text=""; r=""
      if args[1]~v\=0 then do; text=heap~object(args[1]~v)~text; r=d~parse(text,env~culture); end
      else if member=="Parse" then cpu~throw("System.ArgumentNullException","DateTime.Parse of a string that is null","Value cannot be null. (Parameter 's')")
      if r==.nil then call fault "NOT_MODELLED",o~signature 'of "'text'"',"Read: 2026-12-31, 2026-12-31 14:30:05, 2026-12-31T14:30:05.25, 12/31/2026, 12/31/2026 6:45:07. Names of months, AM and PM, and time zones are not."
      if member=="Parse" then do
        if r=="" then cpu~throw("System.FormatException",'"'text'" is no date',d~refusal(text))
        return self~date(r)
      end
      if r=="" then do; args[2]~v~put(self~date(0)); return self~bool(.false); end
      args[2]~v~put(self~date(r))
      return self~bool(.true)
    end
    when key=="SpecifyKind(DateTime,kind)" then return self~date(self~ticksOf(o,args[1]),args[2]~v)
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
        if n< -10000 | n>10000 then self~outOfRange("Years value must be between +/-10000. (Parameter 'years')")
        n=n*12
      end
      else if n< -120000 | n>120000 then self~outOfRange("Months value must be between +/-120000. (Parameter 'months')")
      r=d~addMonths(t,n)
      if r=="" then self~outOfRange("The added or subtracted value results in an un-representable DateTime. (Parameter 'months')")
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
  r=.CilDate~text(t,kind,format,env~culture)
  if r==.nil then call fault "NOT_MODELLED",'the format "'format'" of a DateTime ('o~signature')',"Modelled: the standard formats d D t T g G f F s o u M Y R, and custom formats of y M d H h m s f t K with text between."
  return r
::method shown                             /* a value of the chip that is a DateTime or a TimeSpan -> its text */
  use arg o,v,format=""
  s=self~structOf(v)
  if s~typeName=="System.TimeSpan" then do
    if format\=="" & format\=="c" then call fault "NOT_MODELLED",'the format "'format'" of a TimeSpan ('o~signature')'
    return .CilDate~spanText(self~ticksOf(o,v))
  end
  return self~formatted(o,self~ticksOf(o,v),self~kindOf(v),format)
