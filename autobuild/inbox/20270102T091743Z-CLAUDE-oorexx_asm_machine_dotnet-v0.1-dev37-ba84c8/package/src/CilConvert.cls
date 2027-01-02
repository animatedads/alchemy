/* CilConvert.cls - System.Convert as a whole, and bytes: Base64, hexadecimal, System.BitConverter, System.Text.Encoding (dev26).
 *
 * Every rule and text was measured on the .NET runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 first (tests/assemblies/csharp71.cs
 * and csharp72.cs).  What differs between them: a double as a decimal (CilDecimal.cls), and bits that are not 0 behind the last
 * byte of a Base64 text, which .NET 11 refuses.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::requires "CilDecimal.cls"
::requires "CilDateTime.cls"
::requires "CilNumbers.cls"
::requires "CilStyles.cls"
::requires "CilStrings.cls"
::options digits 45

::class CilConverts public
::constant module_version "0.1-dev35"
::constant module_lastChanged "2027-01-01"
::constant TARGETS "ToInt32 int32 ToInt64 int64 ToInt16 int16 ToByte uint8 ToSByte int8 ToUInt16 uint16 ToUInt32 uint32 ToUInt64 uint64 ToChar char ToDouble float64 ToSingle float32 ToBoolean bool"
::constant SHORTS "int32 Int32 int64 Int64 int16 Int16 uint8 Byte int8 SByte uint16 UInt16 uint32 UInt32 uint64 UInt64 char Char float64 Double float32 Single bool Boolean string String"
::constant CODES "- Empty object DBNull bool char int8 uint8 int16 uint16 int32 uint32 int64 uint64 float32 float64"
::method init
  expose env cpu heap
  use arg env
  cpu=env~cpu; heap=cpu~heap
::method has class
  use arg name
  parse value name with owner "::" member
  if owner=="System.Convert" then return .true
  if owner=="System.BitConverter" then return wordpos(member,"GetBytes ToString ToInt16 ToInt32 ToInt64 ToUInt16 ToUInt32 ToUInt64 ToDouble ToSingle ToBoolean ToChar")>0
  if owner=="System.Text.Encoding" then return .true
  if owner=="System.Boolean" | owner=="System.Char" then return member=="Parse" | member=="TryParse"
  return wordpos(owner,"System.Text.UTF8Encoding System.Text.ASCIIEncoding System.Text.UnicodeEncoding")>0
::method serve
  expose env cpu heap
  use arg o,args
  parse value o~name with owner "::" member
  key=member"("o~paramTypes~toString("L",",")")"
  if owner=="System.Boolean" | owner=="System.Char" then do
    to="bool"; if owner=="System.Char" then to="char"
    if key=="Parse(string)" then do
      if to=="char" & args[1]~v=0 then cpu~throw("System.ArgumentNullException","Parse of null","Value cannot be null. (Parameter 's')")
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Parse of null","Value cannot be null. (Parameter 'value')")
      return self~fromText(o,args[1],to)
    end
    if key\=="TryParse(string,"to"&)" then env~refuse(o)
    v=""
    if args[1]~v\=0 then do
      text=heap~object(args[1]~v)~text
      if to=="bool" then v=self~class~truth(text)
      else if cilUtf16Length(text)=1 then v=cilUtf16At(text,0)
    end
    good=(v\==""); if \good then v=0
    args[2]~v~put(.CilValue~new("I4",v))
    return self~bool(good)
  end
  if owner=="System.BitConverter" then return self~bits(o,key,member,args)
  if owner\=="System.Convert" then return self~encoding(o,key,member,args)
  p=wordpos(member,self~TARGETS)
  select
    when key=="IsDBNull(object)" then return self~bool(self~isDBNull(args[1]))
    when key=="GetTypeCode(object)" then return .CilValue~new("I4",self~codeOf(o,args[1]))
    when key=="ChangeType(object,class System.Type)" then return self~change(o,args)
    when member~pos("Base64")>0 | member~pos("HexString")>0 then return self~texts(o,key,member,args)
    when args~items=2 & o~paramTypes[2]=="int32" & (member=="ToString" | o~paramTypes[1]=="string") then return self~based(o,member,args)
    when args~items\=1 then env~refuse(o)
    when p//2=1 then return self~converted(o,o~paramTypes[1],args[1],word(self~TARGETS,p+1))
    when member=="ToDecimal" then return self~converted(o,o~paramTypes[1],args[1],"decimal")
    when member=="ToDateTime" then return self~converted(o,o~paramTypes[1],args[1],"DateTime")
    when member=="ToString" then return self~converted(o,o~paramTypes[1],args[1],"string")
    otherwise env~refuse(o)
  end
::method bool
  use arg b
  return .CilValue~new("I4",b=.true)
::method string
  expose heap
  use arg t
  return .CilValue~new("O",heap~newString(t))
::method isDBNull
  expose heap
  use arg v
  if v~v=0 then return .false
  return heap~object(v~v)~type=="class System.DBNull"
::method nameOf
  use arg type
  if type=="valuetype System.Decimal" | type=="decimal" then return "Decimal"
  if type=="valuetype System.DateTime" then return "DateTime"
  return word(self~SHORTS,wordpos(type,self~SHORTS)+1)
::method badCast
  expose cpu
  use arg from,to
  cpu~throw("System.InvalidCastException","Convert from" from "to" to,"Invalid cast from '"from"' to '"to"'.")
/* What is in an object -> array(type, value, name for a message): a type of its own, "null" or "DBNull" */
::method inside
  expose env cpu heap
  use arg o,v,change=.false
  if v~v=0 then return .array~of("null",v,"")
  ob=heap~object(v~v); type=ob~type
  if type=="string" then return .array~of("string",v,"String")
  if type=="class System.DBNull" then return .array~of("DBNull",v,"")
  if type~left(4)=="box " then do
    type=type~substr(5); inner=heap~boxed(v~v)
    if cpu~program~isEnum(type) then return .array~of(cpu~program~storageOf(type),inner,"Enum")
    if type=="valuetype System.Decimal" | type=="valuetype System.DateTime" | wordpos(type,self~SHORTS)>0 then return .array~of(type,inner,self~nameOf(type))
  end
  else if type~left(6)=="class " then if cpu~program~isA(type~substr(7),"System.IConvertible") then call fault "NOT_MODELLED",o~signature "of" type~substr(7)", which has IConvertible of its own"
  if change then cpu~throw("System.InvalidCastException","no IConvertible","Object must implement IConvertible.")
  cpu~throw("System.InvalidCastException","no IConvertible","Unable to cast object of type '"cilRuntimeName(type~changeStr("box ",""))"' to type 'System.IConvertible'.")
::method converted
  expose env cpu heap
  use arg o,type,v,to,name=(self~nameOf(type))
  if type=="object" then do
    if to=="string" then do                    /* Convert.ToString(object): the text of any object, and "" of null */
      if v~v=0 then return self~string("")
      return self~string(env~shownObject(o,v))
    end
    in=self~inside(o,v); type=in[1]; v=in[2]; name=in[3]
  end
  select
    when type=="null" then do
      if to=="DateTime" then return .CilDates~new(env)~date(0)
      if to=="decimal" then return .CilDecimals~new(env)~value(.array~of(.false,0,0))
      return cilZero(to)
    end
    when type=="DBNull" then cpu~throw("System.InvalidCastException","a DBNull","Object cannot be cast from DBNull to other types.")
    when to=="string" then do
      if type=="string" then return v
      return self~string(env~shown(o,type,v))
    end
    when type=="string" then return self~fromText(o,v,to)
    when type=="valuetype System.DateTime" then do; if to=="DateTime" then return v; self~badCast(name,self~nameOf(to)); end
    when to=="DateTime" then self~badCast(name,"DateTime")
    when to=="char" & wordpos(type,"bool float32 float64 valuetype System.Decimal")>0 then self~badCast(name,"Char")
    when type=="char" & wordpos(to,"bool float32 float64 decimal")>0 then self~badCast(name,self~nameOf(to))
    otherwise nop
  end
  decimals=.CilDecimals~new(env); as=cpu~program~runtime
  if type=="valuetype System.Decimal" then do
    d=decimals~decimalOf(o,v)
    select case to
      when "decimal" then return decimals~value(d)
      when "bool" then return self~bool(d[2]\=0)
      when "float64" then return .CilValue~new("R8",.CilDecimal~toFloat(d,as))
      when "float32" then return .CilValue~new("R4",.CilFloat~convert(.CilDecimal~toFloat(d,as),8,4))
      otherwise return decimals~integer(.CilDecimal~round(d,0,"EVEN"),to)
    end
  end
  if type~left(5)=="float" then do
    n=type~substr(6)/8
    select
      when to=="bool" then return self~bool(cilFloatParts(v~v,n)[1]\=="Z")
      when to~left(5)=="float" then do
        m=to~substr(6)/8; if m=n then return v
        return .CilValue~new("R"m,.CilFloat~convert(v~v,n,m))
      end
      when to=="decimal" then return decimals~checked(.CilDecimal~fromFloat(v~v,n,as))
      otherwise nop
    end
    x=v~v; if n=4 then x=.CilFloat~convert(x,4,8)
    w=cilFloatWhole(cilFloatToWhole("ROUND",x,8),8)
    if w=="" then w=2**200
    if w=0 then w=0                            /* -0 */
    bytes=cilTypeBytes(to)
    if to=="int64" & (w< -2**63 | w>2**63-1) | to=="uint64" & (w<0 | w>2**64-1) then cpu~throw("System.OverflowException","a float that does not fit in" to,"Arithmetic operation resulted in an overflow.")
    if bytes<4 then if w< -2**31 | w>2**31-1 then .CilNumbers~new(env)~tooLarge("a float","int32")      /* by way of an int32 */
    return self~whole(w,to)
  end
  select                                       /* whole numbers, bool and char */
    when type=="bool" then w=(v~v\=0)
    when type=="char" | type=="uint16" then w=wrap(v~v,2)
    when type=="uint8" then w=wrap(v~v,1)
    when type=="uint32" then w=wrap(v~v,4)
    when type=="uint64" then w=wrap(v~v,8)
    when cilTypeBytes(type)>0 & type~left(3)=="int" then w=v~v
    otherwise env~refuse(o)
  end
  select case to
    when "bool" then return self~bool(w\=0)
    when "float64" then return .CilValue~new("R8",cilFloatFromInteger(w,8))
    when "float32" then return .CilValue~new("R4",cilFloatFromInteger(w,4))
    when "decimal" then return decimals~value(.array~of(w<0,abs(w),0))
    otherwise return self~whole(w,to)
  end
::method whole                             /* a whole number as a type, or OverflowException */
  expose env cpu
  use arg w,to
  bytes=cilTypeBytes(to); low=-(256**bytes)%2; high=256**bytes%2-1
  if to=="char" | to~left(1)=="u" then do; low=0; high=256**bytes-1; end
  if w<low | w>high then do
    if to=="char" then cpu~throw("System.OverflowException",w "as a char","Value was either too large or too small for a character.")
    .CilNumbers~new(env)~tooLarge(w,to)
  end
  return .CilNumbers~new(env)~wholeValue(w,to)
::method fromText
  expose env cpu heap
  use arg o,v,to
  if v~v=0 then do                             /* null: the zero of the type, but for a char */
    if to=="char" then cpu~throw("System.ArgumentNullException","a char of null","Value cannot be null. (Parameter 'value')")
    return self~converted(o,"null",v,to,"")
  end
  text=heap~object(v~v)~text
  select
    when to=="bool" then do
      r=self~class~truth(text)
      if r=="" then cpu~throw("System.FormatException",'"'text'" is no bool',"String '"text"' was not recognized as a valid Boolean.")
      return self~bool(r)
    end
    when to=="char" then do
      if cilUtf16Length(text)\=1 then cpu~throw("System.FormatException",'"'text'" is no character',"String must be exactly one character long.")
      return .CilValue~new("I4",cilUtf16At(text,0))
    end
    when to=="decimal" then return env~serve(.CilOutsideMethod~new("System.Decimal::Parse",.false,"valuetype System.Decimal",.array~of("string"),o~text),.array~of(v))
    when to=="DateTime" then return env~serve(.CilOutsideMethod~new("System.DateTime::Parse",.false,"valuetype System.DateTime",.array~of("string"),o~text),.array~of(v))
    otherwise
      numbers=.CilNumbers~new(env)
      if to~left(5)=="float" then return numbers~float(o,"Parse(string)",.array~of(v),to~substr(6)/8)
      return numbers~integer(o,"Parse(string)",.array~of(v),to)
  end
::method truth class                       /* bool.Parse: True and False in any case, with white space and zeros around -> 1, 0 or "" */
  use arg text
  t=text~strip("B",.CilStyles~WHITE"00"x)~lower
  if t=="true" then return 1
  if t=="false" then return 0
  return ""
::method codeOf                            /* Convert.GetTypeCode */
  expose env cpu heap
  use arg o,v
  if v~v=0 then return 0
  type=heap~object(v~v)~type
  if type=="string" then return 18
  if type=="class System.DBNull" then return 2
  if type~left(4)=="box " then do
    type=type~substr(5); if cpu~program~isEnum(type) then type=cpu~program~storageOf(type)
    if type=="valuetype System.Decimal" then return 15
    if type=="valuetype System.DateTime" then return 16
    p=wordpos(type,"bool char int8 uint8 int16 uint16 int32 uint32 int64 uint64 float32 float64")
    if p>0 then return p+2
  end
  else if type~left(6)=="class " then if cpu~program~isA(type~substr(7),"System.IConvertible") then env~refuse(o)
  return 1
::method change                            /* Convert.ChangeType(object, Type) */
  expose env cpu heap
  use arg o,args
  if args[2]~v=0 then env~refuse(o)
  to=heap~object(args[2]~v)~text; v=args[1]
  if to=="class System.String" then to="string"
  if to=="object" | to=="class System.Object" then env~refuse(o)
  if v~v=0 then do
    if cilIsReference(to) then return v
    cpu~throw("System.InvalidCastException","null as" to,"Null object cannot be converted to a value type.")
  end
  in=self~inside(o,v,.true)
  select
    when to=="valuetype System.Decimal" then kind="decimal"
    when to=="valuetype System.DateTime" then kind="DateTime"
    when wordpos(to,self~SHORTS)//2=1 then kind=to
    otherwise call fault "NOT_MODELLED",o~signature "to" to,"The primitive types, string, decimal and DateTime are made."
  end
  if in[1]=="DBNull" & kind=="string" then return self~string("")
  if in[3]=="Enum" & kind=="string" then return self~string(env~shownObject(o,v))
  r=self~converted(o,in[1],in[2],kind,in[3])
  if kind=="string" then return r
  return cpu~boxOf(to,r)
/* ---- a base: 2, 8, 10 or 16 ---- */
::method based
  expose env cpu heap
  use arg o,member,args
  base=args[2]~v
  if wordpos(base,"2 8 10 16")=0 then cpu~throw("System.ArgumentException","the base" base,"Invalid Base.")
  if member=="ToString" then do
    type=o~paramTypes[1]; n=cilTypeBytes(type)
    if wordpos(type,"int32 int64 int16 uint8")=0 then env~refuse(o)
    w=args[1]~v; if type=="uint8" then w=wrap(w,1)
    if base=10 then return self~string(w)
    w=wrap(w,n); hex=d2x(w)
    if base=16 then return self~string(hex~lower)
    b=x2b(hex)~strip("L","0"); if b=="" then b=0
    if base=2 then return self~string(b)
    b=b~right((b~length+2)%3*3,"0"); t=""
    do k=1 to b~length by 3; t=t||(4*b~subchar(k)+2*b~subchar(k+1)+b~subchar(k+2)); end
    return self~string(t)
  end
  to=word(self~TARGETS,wordpos(member,self~TARGETS)+1)
  if cilTypeBytes(to)=0 | to=="bool" | to=="char" then env~refuse(o)
  if args[1]~v=0 then return cilZero(to)
  t=heap~object(args[1]~v)~text; unsigned=(to~left(1)=="u"); minus=.false
  if t=="" then cpu~throw("System.ArgumentOutOfRangeException","a number of no text","Specified argument was out of the range of valid values. (Parameter 'Index was out of range. Must be non-negative and less than the size of the collection.')")
  if t~left(1)=="-" then do
    if base\=10 then cpu~throw("System.ArgumentException","a sign in base" base,"String cannot contain a minus sign if the base is not 10.")
    if unsigned then cpu~throw("System.OverflowException","a negative number as" to,"The string was being parsed as an unsigned number and could not have a negative sign.")
    minus=.true; t=t~substr(2)
  end
  else if t~left(1)=="+" then t=t~substr(2)
  if base=16 then if t~left(2)~upper=="0X" then t=t~substr(3)
  known="0123456789abcdef"~left(base); low=t~lower
  p=verify(low,known); if p=0 then p=t~length+1
  if p=1 then cpu~throw("System.FormatException",'"'t'" in base' base,"Could not find any recognizable digits.")
  w=0
  big=(cilTypeBytes(to)=8); most=2**32; if big then most=2**64
  do k=1 to p-1
    w=w*base+known~pos(low~subchar(k))-1
    if w>=2**70 then leave
  end
  numbers=.CilNumbers~new(env)
  if base=10 & \unsigned then do
    if minus then w=-w
    small=(cilTypeBytes(to)<4 & w=2**31)         /* this one gets through to the check of the smaller type */
    if \small then if w< -most%2 | w>=most%2 then do; if big then numbers~tooLarge(t,"int64"); numbers~tooLarge(t,"int32"); end
  end
  else if w>=most then do; if big then numbers~tooLarge(t,"uint64"); numbers~tooLarge(t,"uint32"); end
  if p<=t~length then cpu~throw("System.FormatException",'"'t'" in base' base,"Additional non-parsable characters are at the end of the string.")
  if base\=10 & \unsigned then do
    n=cilTypeBytes(to)
    if w>=256**n then numbers~tooLarge(t,to)
    if w>=256**n%2 then w=w-256**n
  end
  return self~whole(w,to)
/* ---- bytes ---- */
::method bytesOf                           /* an array of bytes as a string of ooRexx, or a part of it */
  expose cpu heap
  use arg o,v,name,from=0,count=""
  if v~v=0 then cpu~throw("System.ArgumentNullException","no array","Value cannot be null. (Parameter '"name"')")
  n=heap~object(v~v)~length; if count=="" then count=n-from
  if from<0 | count<0 | from+count>n then call fault "NOT_MODELLED",o~signature "outside of the array: from" from", count" count "of" n
  out=.mutableBuffer~new
  do k=from to from+count-1; out~append(d2c(wrap(heap~element(v~v,k)~v,1))); end
  return out~string
::method newBytes
  expose heap
  use arg s
  n=heap~newArray("uint8",s~length)
  do k=1 to s~length; heap~setElement(n,k-1,.CilValue~new("I4",c2d(s~subchar(k)))); end
  return .CilValue~new("O",n)
::method texts
  expose env cpu heap
  use arg o,key,member,args
  select
    when key=="ToBase64String(uint8[])" then return self~string(self~bytesOf(o,args[1],"inArray")~encodeBase64)
    when key=="ToBase64String(uint8[],int32,int32)" then return self~string(self~bytesOf(o,args[1],"inArray",args[2]~v,args[3]~v)~encodeBase64)
    when key=="ToBase64String(uint8[],valuetype System.Base64FormattingOptions)" then do
      t=self~bytesOf(o,args[1],"inArray")~encodeBase64
      if args[2]~v=1 then do; lines=""; do while t~length>76; lines=lines||t~left(76)"0D0A"x; t=t~substr(77); end; t=lines||t; end
      else if args[2]~v\=0 then env~refuse(o)
      return self~string(t)
    end
    when key=="ToHexString(uint8[])" then return self~string(c2x(self~bytesOf(o,args[1],"inArray")))
    when key=="ToHexString(uint8[],int32,int32)" then return self~string(c2x(self~bytesOf(o,args[1],"inArray",args[2]~v,args[3]~v)))
    when key=="FromHexString(string)" then do
      t=self~given(args[1],"s")
      if t~length//2=1 then cpu~throw("System.FormatException","hexadecimal","The input is not a valid hex string as its length is not a multiple of 2.")
      if verify(t,"0123456789abcdefABCDEF")>0 then cpu~throw("System.FormatException","hexadecimal","The input is not a valid hex string as it contains a non-hex character.")
      return self~newBytes(x2c(t))
    end
    when key=="FromBase64String(string)" then do
      t=self~given(args[1],"s")~changeStr(" ","")~changeStr("09"x,"")~changeStr("0A"x,"")~changeStr("0D"x,"")
      bare=t~strip("T","="); pad=t~length-bare~length
      letters=xrange("A","Z")xrange("a","z")"0123456789+/"
      wrong=(t~length//4\=0 | pad>2 | verify(bare,letters)>0)
      if \wrong then if pad>0 then if cpu~program~runtime>=11 then wrong=((letters~pos(bare~right(1))-1)//(4**pad)\=0)
      if wrong then cpu~throw("System.FormatException","Base64","The input is not a valid Base-64 string as it contains a non-base 64 character, more than two padding characters, or an illegal character among the padding characters.")
      if t=="" then return self~newBytes("")
      b=""
      do k=1 to bare~length; b=b||x2b(d2x(letters~pos(bare~subchar(k))-1,2))~right(6); end
      return self~newBytes(x2c(b2x(b~left(b~length%8*8))))
    end
    otherwise env~refuse(o)
  end
::method given
  expose cpu heap
  use arg v,name
  if v~v=0 then cpu~throw("System.ArgumentNullException","no text","Value cannot be null. (Parameter '"name"')")
  return heap~object(v~v)~text
/* ---- System.BitConverter: the bytes of a value, the low one first ---- */
::method bits
  expose env cpu heap
  use arg o,key,member,args
  if member=="GetBytes" & args~items=1 then do
    type=o~paramTypes[1]; n=cilTypeBytes(type); v=args[1]~v
    if type=="bool" then do; n=1; v=(v\=0); end
    if type~left(5)=="float" then n=type~substr(6)/8
    if n=0 then env~refuse(o)
    return self~newBytes(d2c(wrap(v,n),n)~reverse)
  end
  if member=="ToString" then do
    from=0; count=""
    if args~items>1 then from=args[2]~v
    if args~items>2 then count=args[3]~v
    hex=c2x(self~bytesOf(o,args[1],"value",from,count)); t=""
    do k=1 to hex~length by 2; t=t"-"hex~substr(k,2); end
    return self~string(t~substr(2))
  end
  if key\==member"(uint8[],int32)" then env~refuse(o)
  p=wordpos(member,self~TARGETS); if p//2=0 then env~refuse(o)
  to=word(self~TARGETS,p+1); n=cilTypeBytes(to)
  if to=="bool" then n=1
  if to~left(5)=="float" then n=to~substr(6)/8
  raw=c2d(self~bytesOf(o,args[1],"value",args[2]~v,n)~reverse)
  if to=="bool" then return self~bool(raw\=0)
  if to~left(5)=="float" then return .CilValue~new("R"n,raw)
  return .CilNumbers~new(env)~wholeValue(signedOr(raw,n,to),to)
/* ---- System.Text.Encoding: UTF-8, ASCII and UTF-16 ---- */
::method encoding
  expose env cpu heap
  use arg o,key,member,args
  if \o~instance then do
    p=wordpos(member,"get_UTF8 get_ASCII get_Unicode get_Latin1 get_BigEndianUnicode get_Default"); if p=0 then env~refuse(o)
    n=heap~at("ENC."p)
    if n==.nil then do
      n=heap~newObject(word("System.Text.UTF8Encoding System.Text.ASCIIEncoding System.Text.UnicodeEncoding System.Text.Latin1Encoding System.Text.UnicodeEncoding System.Text.UTF8Encoding",p))
      heap~set("ENC."p,n); if p\=6 then heap~set("ENCM."n,.true); if p=5 then heap~set("ENCB."n,.true)
    end
    return .CilValue~new("O",n)
  end
  if args[1]~v=0 then cpu~throw("System.NullReferenceException",o~signature "of null")
  parse value heap~object(args[1]~v)~type with "System.Text." kind "Encoding"
  kinds="UTF8 ASCII Unicode Latin1"; if wordpos(kind,kinds)=0 then env~refuse(o)
  if member==".ctor" then do                   /* ENCM: it has a mark for the beginning of a file; ENCB: the high byte first; ENCT: what is wrong is an exception (dev35) */
    if wordpos(key,".ctor() .ctor(bool) .ctor(bool,bool)")=0 then env~refuse(o)
    if kind=="Unicode" then do; heap~set("ENCM."args[1]~v,args~items<3); if args~items=3 then do; heap~set("ENCB."args[1]~v,args[2]~v\=0); heap~set("ENCM."args[1]~v,args[3]~v\=0); end; end
    else if args~items>1 then do; heap~set("ENCM."args[1]~v,args[2]~v\=0); if args~items=3 then heap~set("ENCT."args[1]~v,args[3]~v\=0); end
    return .nil
  end
  big=(heap~at("ENCB."args[1]~v)==.true)
  if key=="GetPreamble()" then do
    mark=""; if heap~at("ENCM."args[1]~v)==.true then select
      when kind=="UTF8" then mark="EFBBBF"x
      when kind=="Unicode" then if big then mark="FEFF"x; else mark="FFFE"x
      otherwise nop
    end
    return self~newBytes(mark)
  end
  select
    when key=="get_WebName()" | key=="get_BodyName()" | key=="get_HeaderName()" then return .CilValue~new("O",heap~newString(word("utf-8 us-ascii utf-16 iso-8859-1 utf-16BE",wordpos(kind,kinds)+2*big)))      /* dev32 */
    when key=="get_CodePage()" then return .CilValue~new("I4",word("65001 20127 1200 28591 1201",wordpos(kind,kinds)+2*big))      /* dev31 */
    when key=="GetBytes(string)" | key=="GetByteCount(string)" then do
      t=self~given(args[2],"s")
      if kind\=="UTF8" then do
        w=.CilStrings~wide(t); t=""
        do k=1 to w~length by 2
          c=w~substr(k,2)
          if kind=="Unicode" then do; if \big then c=c~reverse; t=t||c; end
          else if c2d(c)<128 | (kind=="Latin1" & c2d(c)<256) then t=t||c~right(1)
          else t=t"?"
        end
      end
      if member=="GetBytes" then return self~newBytes(t)
      return .CilValue~new("I4",t~length)
    end
    when key=="GetString(uint8[])" | key=="GetString(uint8[],int32,int32)" then do
      if args~items=2 then s=self~bytesOf(o,args[2],"bytes")
      else do
        if args[2]~v\=0 then if args[3]~v>=0 & args[4]~v>=0 & args[3]~v+args[4]~v>heap~object(args[2]~v)~length then cpu~throw("System.ArgumentOutOfRangeException","outside of the array","Index and count must refer to a location within the buffer. (Parameter 'bytes')")
        s=self~bytesOf(o,args[2],"bytes",args[3]~v,args[4]~v)
      end
      select
        when kind=="Unicode" then do
          if s~length//2=1 then env~refuse(o)
          if big then w=s; else do; w=""; do k=1 to s~length by 2; w=w||s~substr(k,2)~reverse; end; end
          return self~string(.CilStrings~narrow(w))
        end
        when verify(s,xrange("00"x,"7F"x))=0 then return self~string(s)
        when kind=="ASCII" then return self~string(s~translate(copies("?",128),xrange("80"x,"FF"x)))      /* measured in dev35 */
        when kind=="Latin1" then do
          out=.mutableBuffer~new; do k=1 to s~length; c=c2d(s~subchar(k)); if c<128 then out~append(d2c(c)); else out~append(d2c(192+c%64),d2c(128+c//64)); end
          return self~string(out~string)
        end
        otherwise
          if heap~at("ENCT."args[1]~v)==.true then if cilUtf8Mended(s)\==s then call fault "NOT_MODELLED",o~signature "of bytes that are no UTF-8, with an encoding that throws","The same bytes with Encoding.UTF8 give U+FFFD."
          return self~string(cilUtf8Mended(s))
      end
    end
    otherwise env~refuse(o)
  end
/* raw as the signed or unsigned number of a type of n bytes */
::routine signedOr
  use arg raw,n,to
  if to~left(1)=="u" | to=="char" then return raw
  return signed(raw,n)
::routine cilUtf8Mended                     /* bytes as UTF-8: what is none becomes U+FFFD, one for each part that could have begun a character */
  use arg s
  out=.mutableBuffer~new; i=1; n=s~length; bad="EFBFBD"x
  do while i<=n
    c=c2d(s~subchar(i)); low=128; high=191
    select
      when c<128 then do; out~append(s~subchar(i)); i=i+1; iterate; end
      when c>=194 & c<224 then more=1
      when c>=224 & c<240 then do; more=2; if c=224 then low=160; if c=237 then high=159; end
      when c>=240 & c<245 then do; more=3; if c=240 then low=144; if c=244 then high=143; end
      otherwise out~append(bad); i=i+1; iterate
    end
    k=1
    do while k<=more & i+k<=n
      d=c2d(s~subchar(i+k)); if d<low | d>high then leave
      low=128; high=191; k=k+1
    end
    if k>more then out~append(s~substr(i,k)); else out~append(bad)
    i=i+k
  end
  return out~string
