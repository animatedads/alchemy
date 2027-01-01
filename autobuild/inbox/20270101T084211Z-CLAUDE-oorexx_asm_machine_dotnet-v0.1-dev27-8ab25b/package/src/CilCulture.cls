/* CilCulture.cls - System.Globalization.CultureInfo and what hangs on it, as a provider of formats (dev26).
 *
 * Two cultures are modelled: the one without a country (CultureInfo.InvariantCulture, "") and en-GB.  A culture, its
 * NumberFormat and its DateTimeFormat are objects of the heap whose culture is the heap key CUL.n.
 * A call that is given a provider is served under that culture: CilConsole~serve takes the provider away first.
 *
 * Measured on the .NET runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 (tests/assemblies/csharp68.cs and csharp70.cs).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilDateTime.cls"
::options digits 45

::class CilCultures public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2027-01-01"
::constant SPACE "System.Globalization."
::method init
  expose env
  use arg env
::method has class
  use arg name
  parse value name with owner "::" member
  if owner=="System.Threading.Thread" then return wordpos(member,"get_CurrentThread get_CurrentCulture set_CurrentCulture get_CurrentUICulture set_CurrentUICulture get_ManagedThreadId")>0
  return wordpos(owner,"System.Globalization.CultureInfo System.Globalization.NumberFormatInfo System.Globalization.DateTimeFormatInfo")>0
::method new_ private
  expose env
  use arg kind,culture
  heap=env~cpu~heap
  n=heap~newObject(self~SPACE||kind); heap~set("CUL."n,culture)
  return .CilValue~new("O",n)
/* The one object that stands for a culture each time it is asked for. */
::method kept
  expose env
  use arg kind,culture,key=(kind"."culture)
  heap=env~cpu~heap
  n=heap~at("CULT."key)
  if n\==.nil then return .CilValue~new("O",n)
  r=self~new_(kind,culture); heap~set("CULT."key,r~v)
  return r
/* The culture an object stands for, or .nil when it is no culture. */
::method of
  expose env
  use arg value
  if value~kind\=="O" then return .nil
  if value~v=0 then return .nil
  return env~cpu~heap~at("CUL."value~v)
::method serve
  expose env
  use arg o,args
  cpu=env~cpu; heap=cpu~heap
  parse value o~name with (self~SPACE) owner "::" member
  key=member"("o~paramTypes~toString("L",",")")"
  me=""
  if o~name~left(25)=="System.Threading.Thread::" then do      /* there is one thread; its cultures are those of CultureInfo */
    parse value o~name with "::" member
    if member=="get_CurrentThread" then do
      n=heap~at("THREAD"); if n==.nil then do; n=heap~newObject("System.Threading.Thread"); heap~set("THREAD",n); end
      return .CilValue~new("O",n)
    end
    if args[1]~v=0 then cpu~throw("System.NullReferenceException",o~signature "of null")
    if member=="get_ManagedThreadId" then return .CilValue~new("I4",1)
    rest=args~copy; rest~delete(1)
    return self~serve(.CilOutsideMethod~new(self~SPACE"CultureInfo::"member,.false,o~returnType,o~paramTypes,o~text),rest)
  end
  if o~instance then do
    if args[1]~v=0 then cpu~throw("System.NullReferenceException",o~signature "of null")
    if member\==".ctor" then do; me=self~of(args[1]); if me==.nil then env~refuse(o); end
  end
  select
    when owner=="CultureInfo" & (member==".ctor" | member=="GetCultureInfo") & key~pos("(string)")>0 then do
      at=1; if member==".ctor" then at=2
      if args[at]~v=0 then cpu~throw("System.ArgumentNullException","a culture without a name","Value cannot be null. (Parameter 'name')")
      given=heap~object(args[at]~v)~text; name=given
      if name~lower=="en-gb" then name="en-GB"
      if name\=="" & name\=="en-GB" then call fault "NOT_MODELLED",'the culture "'given'" ('o~signature')','The culture without a country ("") and en-GB are modelled.'
      if member=="GetCultureInfo" then return self~kept("CultureInfo",name)
      heap~set("CUL."args[1]~v,name); return .nil
    end
    when o~name~pos("::get_InvariantCulture")>0 then return self~kept("CultureInfo","")
    when member=="get_InvariantInfo" then return self~kept(owner,"")
    when member=="get_CurrentInfo" then return self~kept(owner,env~culture)
    when o~name~pos("::get_Current")>0 then return self~kept("CultureInfo",env~culture,"now."env~culture)
    when member=="set_CurrentCulture" then do
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","no culture for CurrentCulture","Value cannot be null. (Parameter 'value')")
      name=self~of(args[1]); if name==.nil then env~refuse(o)
      env~set("CULTURE",name); heap~set("CULT.now."name,args[1]~v)
      return .nil
    end
    when member=="set_CurrentUICulture" then return .nil      /* the language of messages: they are English here */
    when member=="get_NumberFormat" then return self~kept("NumberFormatInfo",me)
    when member=="get_DateTimeFormat" then return self~kept("DateTimeFormatInfo",me)
    when member=="ToString" & owner=="CultureInfo" then return self~text(me)
    when member=="Equals" & owner=="CultureInfo" then do
      other=self~of(args[2])
      if other==.nil then return .CilValue~new("I4",0)
      return .CilValue~new("I4",other==me & heap~object(args[2]~v)~type==heap~object(args[1]~v)~type)
    end
    when member=="get_IsReadOnly" & owner=="CultureInfo" then return .CilValue~new("I4",heap~at("CULT.CultureInfo."me)==args[1]~v)
    when wordpos(member,"GetMonthName GetAbbreviatedMonthName GetDayName GetAbbreviatedDayName")>0 then do
      n=args[2]~v; day=member~pos("Day")
      if n<1-(day>0) | n>12-6*(day>0) then env~refuse(o)
      format="MMMM"; if day>0 then do; format="dddd"; n=n+4; end      /* 4 January 2026 is a Sunday */
      if member~pos("Abbr")>0 then format=format~left(3)
      if day>0 then ticks=.CilDate~ticks(2026,1,n,0,0,0); else ticks=.CilDate~ticks(2026,n,1,0,0,0)
      return self~text(.CilDate~text(ticks,0,format,me))
    end
    when member=="GetFormat" then env~refuse(o)
    otherwise
      r=self~fact(me,owner"."member)
      if r=="" then env~refuse(o)
      parse var r kind +1 what
      if kind=="N" then return .CilValue~new("I4",what)
      return self~text(what)
  end
::method text
  expose env
  use arg t
  return .CilValue~new("O",env~cpu~heap~newString(t))
/* What a culture says of itself: "T" and a text, "N" and a number, or "" */
::method fact
  use arg culture,what
  gb=(culture=="en-GB")
  select case what
    when "CultureInfo.get_Name" then return "T"culture
    when "CultureInfo.get_DisplayName","CultureInfo.get_EnglishName" then if gb then return "TEnglish (United Kingdom)"; else return "TInvariant Language (Invariant Country)"
    when "CultureInfo.get_TwoLetterISOLanguageName" then if gb then return "Ten"; else return "Tiv"
    when "NumberFormatInfo.get_CurrencySymbol" then if gb then return "T"||"C2A3"x; else return "T"||"C2A4"x
    when "NumberFormatInfo.get_NumberDecimalSeparator","NumberFormatInfo.get_CurrencyDecimalSeparator","NumberFormatInfo.get_PercentDecimalSeparator" then return "T."
    when "NumberFormatInfo.get_NumberGroupSeparator","NumberFormatInfo.get_CurrencyGroupSeparator","NumberFormatInfo.get_PercentGroupSeparator" then return "T,"
    when "NumberFormatInfo.get_NegativeSign" then return "T-"
    when "NumberFormatInfo.get_PercentSymbol" then return "T%"
    when "NumberFormatInfo.get_NaNSymbol" then return "TNaN"
    when "NumberFormatInfo.get_NumberDecimalDigits" then if gb then return "N3"; else return "N2"
    when "NumberFormatInfo.get_PositiveInfinitySymbol" then if gb then return "T"||"E2889E"x; else return "TInfinity"
    when "NumberFormatInfo.get_NegativeInfinitySymbol" then if gb then return "T-"||"E2889E"x; else return "T-Infinity"
    when "DateTimeFormatInfo.get_LongDatePattern" then if gb then return "Tdddd d MMMM yyyy"; else return "Tdddd, dd MMMM yyyy"
    when "DateTimeFormatInfo.get_PMDesignator" then if gb then return "Tpm"; else return "TPM"
    when "DateTimeFormatInfo.get_ShortDatePattern" then if gb then return "Tdd/MM/yyyy"; else return "TMM/dd/yyyy"
    when "DateTimeFormatInfo.get_LongTimePattern" then return "THH:mm:ss"
    when "DateTimeFormatInfo.get_ShortTimePattern" then return "THH:mm"
    when "DateTimeFormatInfo.get_DateSeparator" then return "T/"
    when "DateTimeFormatInfo.get_AMDesignator" then if gb then return "Tam"; else return "TAM"
    when "DateTimeFormatInfo.get_FirstDayOfWeek" then if gb then return "N1"; else return "N0"
    otherwise return ""
  end
/* ---- a call with a provider ---- */
/* Is the parameter a provider?  Its type is IFormatProvider, or a class that is one. */
::method provider class
  use arg type
  return wordpos(type,"class System.IFormatProvider class System.Globalization.CultureInfo class System.Globalization.NumberFormatInfo class System.Globalization.DateTimeFormatInfo")//2=1
/* -> array(the call without its provider, the values without it, the culture to serve it under), or .nil: there is none */
::method without
  expose env
  use arg o,args
  types=.array~new; rest=.array~new; culture=.nil; found=.false; first=0
  if o~instance then do; rest~append(args[1]); first=1; end
  do k=1 to o~paramTypes~items
    type=o~paramTypes[k]
    if self~class~provider(type) then do; found=.true; culture=self~cultureFor(o,args[first+k]); iterate; end
    types~append(type); rest~append(args[first+k])
  end
  if \found then return .nil
  new=.CilOutsideMethod~new(o~name,o~instance,o~returnType,types,o~text)
  new~methodTypes=o~methodTypes
  return .array~of(new,rest,culture)
::method cultureFor                         /* the culture a provider means: "", en-GB, or .nil for the culture of the machine */
  expose env
  use arg o,value
  if value~kind\=="O" then env~refuse(o)
  if value~v=0 then return .nil
  culture=self~of(value)
  if culture==.nil then call fault "NOT_MODELLED",o~signature "with a provider that is" env~cpu~heap~describe(value~v),"A provider is a CultureInfo, a NumberFormatInfo or a DateTimeFormatInfo; a class with GetFormat of its own is not asked."
  type=env~cpu~heap~object(value~v)~type
  if type~right(11)\=="CultureInfo" then do      /* the one for numbers says nothing of dates, and the other way round */
    date=(o~name~left(15)=="System.DateTime" | o~name~left(15)=="System.TimeSpan")
    if type~right(18)=="DateTimeFormatInfo" then usable=date
    else usable=\date
    if \usable then return .nil
    if culture\==env~culture then if wordpos(o~name,"System.String::Format System.String::Create System.Text.StringBuilder::AppendFormat")>0 then env~refuse(o)
  end
  return culture
