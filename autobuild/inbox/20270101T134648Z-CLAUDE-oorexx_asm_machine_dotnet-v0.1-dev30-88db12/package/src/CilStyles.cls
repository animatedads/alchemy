/* CilStyles.cls - how a text is read as a number, as System.Globalization.NumberStyles lays it down (dev26).
 *
 * One reader for the whole numbers, float64, float32 and decimal.  The styles are bits:
 *   1 white space before, 2 white space behind, 4 a sign before, 8 a sign behind, 16 parentheses, 32 a decimal point,
 *   64 commas between thousands, 128 an exponent, 256 the sign of the currency, 512 hexadecimal, 1024 binary.
 * Parse without a style: 7 for whole numbers, 231 for floats, 111 for decimal.
 *
 * Measured on the .NET runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 (tests/assemblies/csharp69.cs and csharp70.cs).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::options digits 45

::class CilStyles public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2027-01-01"
::constant WHITE "090A0B0C0D20"x
/* -> array(negative, digits, exponent, digits behind the point): the value is digits * 10**exponent; or "" */
::method read class
  use arg text,style,symbol="A4"x
  may=.array~new
  do k=1 to 9; may[k]=(style%(2**(k-1))//2=1); end
  n=text~length; p=1; negative=.false; sign=.false; open=.false; currency=.false
  do forever                                   /* what stands before the digits, in any order */
    c=text~substr(p,1); if p>n then c=""
    select
      when c=="" then leave
      when may[1] & self~WHITE~pos(c)>0 & (\sign | currency) then p=p+1
      when may[3] & \sign & (c=="+" | c=="-") then do; sign=.true; negative=(c=="-"); p=p+1; end
      when may[5] & \sign & c=="(" then do; sign=.true; open=.true; negative=.true; p=p+1; end
      when may[9] & \currency & text~substr(p,symbol~length)==symbol then do; currency=.true; p=p+symbol~length; end
      otherwise leave
    end
  end
  whole=""; part=""; point=.false
  do while p<=n
    c=text~subchar(p)
    select
      when c~verify("0123456789")=0 then if point then part=part||c; else whole=whole||c
      when may[6] & \point & c=="." then point=.true
      when may[7] & \point & whole\=="" & c=="," then nop
      otherwise leave
    end
    p=p+1
  end
  if whole||part=="" then return ""
  e=0
  if may[8] & p<=n then if text~subchar(p)~upper=="E" then do
    q=p+1; minus=(text~substr(q,1)=="-")
    if minus | text~substr(q,1)=="+" then q=q+1
    last=text~verify("0123456789","N",q); if last=0 then last=n+1
    if last>q & q<=n then do
      e=text~substr(q,last-q)~strip("L","0"); if e=="" then e=0
      if e~length>4 then e=9999
      if minus then e=-e
      p=last
    end
  end
  do while p<=n                                /* what stands behind them */
    c=text~subchar(p)
    select
      when may[2] & self~WHITE~pos(c)>0 then p=p+1
      when may[4] & \sign & (c=="+" | c=="-") then do; sign=.true; negative=(c=="-"); p=p+1; end
      when open & c==")" then do; open=.false; p=p+1; end
      when may[9] & \currency & text~substr(p,symbol~length)==symbol then do; currency=.true; p=p+symbol~length; end
      otherwise leave
    end
  end
  if open then return ""
  if p<=n then if verify(text~substr(p),"00"x)>0 then return ""      /* characters of the number 0 behind it are allowed */
  return .array~of(negative,whole||part,e-part~length,part~length)
/* a whole number of a type -> the number, "" or "OVER" */
::method whole class
  use arg text,style,type,symbol="A4"x
  n=cilTypeBytes(type); unsigned=(type~left(1)=="u")
  if style>=512 then do                        /* hexadecimal and binary: the bits of the number */
    t=text
    if style//2=1 then t=t~strip("L",self~WHITE)
    if style%2//2=1 then t=t~strip("T",self~WHITE)
    if style>=1024 then do; if t=="" | verify(t,"01")>0 then return ""; v=x2d(b2x(t)); end
    else do; if t=="" | verify(t,"0123456789abcdefABCDEF")>0 then return ""; t=t~strip("L","0"); if t=="" then t=0; if t~length>2*n then return "OVER"; v=x2d(t); end
    if v>=256**n then return "OVER"
    if \unsigned then if v>=256**n%2 then v=v-256**n
    return v
  end
  r=self~read(text,style,symbol)
  if r=="" then return ""
  d=r[2]~strip("L","0"); e=r[3]
  if d=="" then return 0
  if e<0 then do                               /* digits behind the point: 7.0 is whole, 7.5 does not fit */
    tail=d~right(-e,"0"); if verify(tail,"0")>0 then return "OVER"
    if d~length+e<=0 then return 0
    d=d~left(d~length+e); e=0
  end
  if d~length+e>25 then return "OVER"
  v=d*10**e; if r[1] then v=-v
  if unsigned then do; low=0; high=256**n-1; end
  else do; low=-(256**n)%2; high=256**n%2-1; end
  if v<low | v>high then return "OVER"
  return v
/* What is wrong with a style -> the text of the ArgumentException, or "". */
::method wrong class
  use arg style,kind,runtime
  if style<0 | style>2047 then return "An undefined NumberStyles value is being used. (Parameter 'style')"
  if style<512 then return ""
  if kind=="W" then do
    if style%4//128=0 & style%512\=3 then return ""
    return "With the AllowHexSpecifier or AllowBinarySpecifier bit set in the enum bit field, the only other valid bits that can be combined into the enum value must be AllowLeadingWhite and AllowTrailingWhite. (Parameter 'style')"
  end
  if runtime<11 then return "The number styles AllowHexSpecifier and AllowBinarySpecifier are not supported on floating point data types. (Parameter 'style')"
  if kind=="D" then return "The number styles AllowHexSpecifier and AllowBinarySpecifier are not supported on the decimal type. (Parameter 'style')"
  if style>=1024 then return "NM"
  if style%16//2=1 | style%64//2=1 | style%256//2=1 | style%8//2=1 | style%128//2=0 then return "With the AllowHexSpecifier bit set in the enum bit field, the only other valid bits that can be combined into the enum value must be a subset of HexFloat (AllowLeadingWhite, AllowTrailingWhite, AllowLeadingSign, AllowDecimalPoint, and AllowExponent). AllowExponent is required when AllowHexSpecifier is specified. (Parameter 'style')"
  return "NM"                                  /* .NET 11 reads hexadecimal floats */
/* The style of a call: key is Parse(string) or has the style behind the text -> the key without it */
::method styled class
  use arg env,o,key,args,kind,usual
  if key~pos("(string,valuetype System.Globalization.NumberStyles")=0 then return .array~of(key,args,usual)
  style=args[2]~v
  bad=self~wrong(style,kind,env~cpu~program~runtime)
  if bad=="NM" then call fault "NOT_MODELLED",o~signature "with the style" style,".NET 11 reads hexadecimal floats with it; they are not read here."
  if bad\=="" then env~cpu~throw("System.ArgumentException","the style" style,bad)
  rest=args~copy; rest~delete(2)
  return .array~of(key~changeStr(",valuetype System.Globalization.NumberStyles",""),rest,style)
::method symbol class                       /* the sign of the currency, as the heap keeps texts */
  use arg env
  if env~culture=="en-GB" then return "C2A3"x
  return "C2A4"x
::method textGiven class
  use arg env,value
  if value~v=0 then env~cpu~throw("System.ArgumentNullException","Parse of a string that is null","Value cannot be null. (Parameter 's')")
  return env~cpu~heap~object(value~v)~text
