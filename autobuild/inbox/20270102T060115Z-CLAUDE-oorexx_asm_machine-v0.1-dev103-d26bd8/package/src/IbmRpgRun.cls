/* What a compiled RPG program calls while it runs: dates, times and timestamps in all their forms, floating point, and powers.
 * IBM's compiler calls its runtime for the same things.  The interface is this emulator's own: one block of 700 bytes, see "serve".
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  A date is held as yyyy-mm-dd, a time as hh.mm.ss, a timestamp as
 * yyyy-mm-dd-hh.mm.ss.uuuuuu; only a conversion gives it another form.  A floating-point number is its IEEE bytes: the operations are
 * done in decimal digits with more places than the result has, and then rounded to the nearest number of 53 or 24 bits. */
::requires "AsmMachineCore.cls"
::class RpgRuntime public
::constant module_version "0.1-dev96"
::constant module_lastChanged "2027-01-01"
/* ---- days ---- */
::method dayNumber class
  use strict arg y,m,d
  a=(14-m)%12; y=y+4800-a; m=m+12*a-3
  return d+(153*m+2)%5+365*y+y%4-y%100+y%400-32045
::method ofDayNumber class
  use strict arg j
  a=j+32044; b=(4*a+3)%146097; c=a-146097*b%4; d=(4*c+3)%1461; e=c-1461*d%4; m=(5*e+2)%153
  return (100*b+d-4800+m%10)~right(4,"0")"-"||(m+3-12*(m%10))~right(2,"0")"-"||(e-(153*m+2)%5+1)~right(2,"0")
::method lastDay class
  use strict arg y,m
  if m=2 then return 28+(y//4=0 & y//100\=0 | y//400=0)
  return word("31 0 31 30 31 30 31 31 30 31 30 31",m)
::method dateOk class                       /* yyyy-mm-dd, and a day that there is */
  use strict arg t
  parse var t y "-" m "-" d; if t~length\=10 | y~length\=4 | m~length\=2 | d~length\=2 then return .false
  if (y||m||d)~verify("0123456789")>0 then return .false
  return y>=1 & m>=1 & m<=12 & d>=1 & d<=self~lastDay(y,max(1,min(12,m)))
::method timeOk class                       /* hh.mm.ss; 24.00.00 is the end of a day */
  use strict arg t
  parse var t h "." m "." s; if t~length\=8 | h~length\=2 | m~length\=2 | s~length\=2 then return .false
  if (h||m||s)~verify("0123456789")>0 then return .false
  return h<=23 & m<=59 & s<=59 | h=24 & m=0 & s=0
/* ---- forms: the name of the form, then one character for the separator, or 0 for none ---- */
::method form class                         /* kind D, T or S and the form as written -> (name, separator) or .nil */
  use strict arg kind,f
  f=f~upper; if f=="" then f="*ISO"
  select case kind
    when "D" then do; names="*LONGJUL *MDY *DMY *YMD *JUL *ISO *USA *EUR *JIS *CMDY *CDMY *CYMD *MDYY *DMYY *YYMD"; seps="/ / / / / - / . - / / / / / /"; may="/-.,& /-.,& /-.,& /-.,& /-.,& - / . - /-.,& /-.,& /-.,& /-.,& /-.,& /-.,&"; end
    when "T" then do; names="*HMS *ISO *USA *EUR *JIS"; seps=": . : . :"; may=":.,& . : . :"; end
    otherwise names="*ISO"; seps="-"; may="-"
  end
  do n over names~makearray(" ")
    if f==n then return .array~of(n,seps~word(names~wordPos(n)))
    if f~left(n~length)==n & f~length=n~length+1 then do
      s=f~right(1); if s==0 then do; if kind=="T" & n=="*USA" then return .nil; return .array~of(n,""); end
      if may~word(names~wordPos(n))~pos(s)=0 then return .nil
      if s=="&" then s=" "; return .array~of(n,s)
    end
  end
  return .nil
::method size class                         /* how many characters a form has */
  use strict arg kind,w
  n=w[1]; s=(w[2]\=="")
  if kind=="S" then return 20+6*s
  if kind=="T" then return 6+2*s
  select
    when wordpos(n,"*MDY *DMY *YMD")>0 then return 6+2*s
    when n=="*JUL" then return 5+s
    when n=="*LONGJUL" then return 7+s
    when wordpos(n,"*CMDY *CDMY *CYMD")>0 then return 7+2*s
    otherwise return 8+2*s
  end
::method write class                        /* the value in a form -> the characters, or a status as a number with a blank before it: 114, the year has no place there */
  use strict arg kind,w,v
  n=w[1]; s=w[2]
  if kind=="S" then do; if s=="" then return v~translate("","-.")~space(0)~changestr("-","")~changestr(".",""); return v; end
  if kind=="T" then do
    parse var v h "." m "." c
    if n=="*USA" then do; half=word("AM PM",1+(h>=12 & h<24)); u=h//12; if u=0 then u=12; return u~right(2,"0")":"m half; end
    return h||s||m||s||c
  end
  parse var v y "-" m "-" d
  if wordpos(n,"*MDY *DMY *YMD *JUL")>0 then if y<1940 | y>2039 then return " 114"
  if wordpos(n,"*CMDY *CDMY *CYMD")>0 then do; if y<1900 | y>2899 then return " 114"; c=y%100-19; end
  z=y~right(2); j=(self~dayNumber(y,m,d)-self~dayNumber(y,1,1)+1)~right(3,"0")
  select case n
    when "*MDY" then return m||s||d||s||z; when "*DMY" then return d||s||m||s||z; when "*YMD" then return z||s||m||s||d
    when "*JUL" then return z||s||j; when "*LONGJUL" then return y||s||j
    when "*CMDY" then return c||m||s||d||s||z; when "*CDMY" then return c||d||s||m||s||z; when "*CYMD" then return c||z||s||m||s||d
    when "*USA","*MDYY" then return m||s||d||s||y; when "*EUR","*DMYY" then return d||s||m||s||y
    otherwise return y||s||m||s||d
  end
::method read class                         /* characters in a form -> the value, or "" when they are none */
  use strict arg kind,w,t
  n=w[1]; s=w[2]; t=t~strip("T")
  if kind=="S" then do
    if s=="" then do; if t~length\=20 & t~length\=14 then return ""; t=t~left(20,"0"); if t~verify("0123456789")>0 then return ""; t=t~left(4)"-"t~substr(5,2)"-"t~substr(7,2)"-"t~substr(9,2)"."t~substr(11,2)"."t~substr(13,2)"."t~substr(15); end
    if t~length=19 then t=t".000000"; if t~length<20 | t~length>26 then return ""; t=t~left(26,"0")
    if \self~dateOk(t~left(10)) | t~substr(11,1)\=="-" | \self~timeOk(t~substr(12,8)) | t~substr(20,1)\=="." | t~substr(21)~verify("0123456789")>0 then return ""
    return t
  end
  if kind=="T" then do
    if n=="*USA" then do
      if t~length\=8 | t~substr(3,1)\==":" | t~substr(6,1)\==" " then return ""; h=t~left(2); m=t~substr(4,2); half=t~right(2)~upper
      if (h||m)~verify("0123456789")>0 | wordpos(half,"AM PM")=0 then return ""; if h>12 | m>59 then return ""; if h=0 & (half=="PM" | m\=0) then return ""
      if h=12 then h=0; if half=="PM" then h=h+12; return h~right(2,"0")"."m".00"
    end
    if s=="" then do; if t~length\=6 then return ""; t=t~left(2)"."t~substr(3,2)"."t~right(2); end
    else do; if t~length\=8 | t~substr(3,1)\==s | t~substr(6,1)\==s then return ""; t=t~left(2)"."t~substr(4,2)"."t~right(2); end
    if \self~timeOk(t) then return ""; return t
  end
  if t~length\=self~size(kind,w) then return ""
  p=word("MDY DMY YMD YJ EJ EMD MDE DME EMD CMDY CDMY CYMD MDE DME EMD",wordpos(n,"*MDY *DMY *YMD *JUL *LONGJUL *ISO *USA *EUR *JIS *CMDY *CDMY *CYMD *MDYY *DMYY *YYMD"))
  i=1; c=""; y=""; m=""; d=""; j=""; k=0
  do x over p~makearray("")
    k=k+1; if k>1 & s\=="" & \(k=2 & p~left(1)=="C") then do; if t~substr(i,1)\==s then return ""; i=i+1; end
    l=word("1 2 2 2 3 4",pos(x,"CYMDJE")); u=t~substr(i,l); i=i+l; if u~verify("0123456789")>0 then return ""
    select case x; when "C" then c=u; when "Y" then y=u; when "E" then y=u; when "M" then m=u; when "D" then d=u; otherwise j=u; end
  end
  if y~length=2 then if c\=="" then y=19+c||y; else y=word("20 19",1+(y>=40))||y
  if j\=="" then do; if y<1 then return ""; most=365+(self~lastDay(y,2)=29); if j<1 | j>most then return ""; return self~ofDayNumber(self~dayNumber(y,1,1)+j-1); end
  t=y"-"m"-"d; if \self~dateOk(t) then return ""; return t
/* ---- durations ---- */
::method parts class                        /* a value -> day number and microseconds */
  use strict arg kind,v
  numeric digits 30
  j=0; u=0
  if kind\=="T" then do; y=v~left(4); m=v~substr(6,2); d=v~substr(9,2); j=self~dayNumber(y,m,d); end
  if kind=="T" then t=v; else t=v~substr(12)
  if kind\=="D" then do; parse var t h "." m "." s "." f; u=((h*60+m)*60+s)*1000000+word(f 0,1); end
  return .array~of(j,u)
::method whole class
  use strict arg kind,j,u
  numeric digits 30
  day=86400000000; j=j+u%day; u=u//day; if u<0 then do; u=u+day; j=j-1; end
  f=(u//1000000)~right(6,"0"); s=u%1000000; t=(s%3600)~right(2,"0")"."||(s//3600%60)~right(2,"0")"."||(s//60)~right(2,"0")
  if kind=="T" then return t
  if j<1721426 | j>5373484 then return " 113"                     /* 0001-01-01 to 9999-12-31 */
  if kind=="D" then return self~ofDayNumber(j); return self~ofDayNumber(j)"-"t"."f
::method add class                          /* a value and a duration of n units: Y M D H N S U -> the value, or " 113" */
  use strict arg kind,v,unit,n
  numeric digits 30
  if unit=="Y" then do; n=n*12; unit="M"; end
  if unit=="M" then do
    y=v~left(4); m=v~substr(6,2); d=v~substr(9,2); rest=v~substr(11); k=y*12+m-1+n; if k<12 then return " 113"; y=k%12; m=k//12+1; if y>9999 then return " 113"
    return y~right(4,"0")"-"m~right(2,"0")"-"min(d,self~lastDay(y,m))~right(2,"0")rest
  end
  p=self~parts(kind,v); by=word("86400000000 3600000000 60000000 1000000 1",pos(unit,"DHNSU"))
  return self~whole(kind,p[1],p[2]+n*by)
::method difference class                   /* from b to a in whole units */
  use strict arg kind,a,b,unit
  numeric digits 30
  if unit=="Y" | unit=="M" then do
    y1=a~left(4); m1=a~substr(6,2); d1=a~substr(9,2); r1=a~substr(11); y2=b~left(4); m2=b~substr(6,2); d2=b~substr(9,2); r2=b~substr(11); n=(y1-y2)*12+m1-m2; x=d1||r1; y=d2||r2
    if n>0 & x<<y then n=n-1; if n<0 & x>>y then n=n+1; if unit=="Y" then n=n%12; return n
  end
  p=self~parts(kind,a); q=self~parts(kind,b); u=(p[1]-q[1])*86400000000+p[2]-q[2]
  return u%word("86400000000 3600000000 60000000 1000000 1",pos(unit,"DHNSU"))
/* ---- floating point ---- */
::method toFloat class                      /* a number -> the nearest one of 53 (8 bytes) or 24 bits (4 bytes), as bytes; "" when it is too large */
  use strict arg x,bytes=8
  numeric digits 900; numeric fuzz 0
  parse value (if8(bytes)) with p bias most width
  sign=(x<0); x=abs(x); if x=0 then return copies("00"x,bytes)
  e=(bitsOf(x))-1                                                  /* 2**e <= x < 2**(e+1) */
  low=1-bias; shift=p-1-max(e,low); if shift>=0 then y=x*2**shift; else y=x/2**(-shift)
  n=y%1; r=y-n; if r>0.5 | r=0.5 & n//2=1 then n=n+1
  if n>=2**p then do; n=n%2; shift=shift-1; end
  if n<2**(p-1) then ex=0; else do; ex=p-1-shift+bias; n=n-2**(p-1); end
  if ex>=most then return ""
  return d2c(sign*2**(8*bytes-1)+ex*2**(p-1)+n,bytes)
::method ofFloat class                      /* its exact value; the program never makes an infinity or something that is no number */
  use strict arg b
  numeric digits 900
  parse value (if8(b~length)) with p bias most width
  n=c2d(b); sign=n%2**(8*b~length-1); n=n//2**(8*b~length-1); ex=n%2**(p-1); m=n//2**(p-1)
  if ex=most then return "NAN"; if ex=0 then ex=1; else m=m+2**(p-1)
  k=ex-bias-p+1; if k>=0 then v=m*2**k; else v=m/2**(-k); if sign then v=-v; return v
::method floatText class                    /* %CHAR and %EDITFLT: +1.234500000000000E+003, 16 digits; 8 digits and a shorter exponent for 4 bytes */
  use strict arg b
  numeric digits 900
  v=self~ofFloat(b); n=word("16 8",1+(b~length=4)); e=word("3 2",1+(b~length=4)); if v=0 then return "+0."copies("0",n-1)"E+"copies("0",e)
  numeric digits n; w=abs(v)+0; numeric digits 900
  t=format(w,1,n-1,3,0); parse var t m "E" x; if x=="" then x=0; x=x+0; return word("+ -",1+(v<0))||m~strip"E"word("+ -",1+(x<0))||abs(x)~right(e,"0")
::method power class                        /* x ** y for numbers -> a decimal with many places, or "" */
  use strict arg x,y
  if y=y%1 & abs(y)<=100000 then do; numeric digits 60; signal on syntax name no; if x=0 & y<0 then return ""; return x**(y%1); end
  if x<0 then return ""; if x=0 then do; if y>0 then return 0; return ""; end
  numeric digits 50; return self~exp(y*self~log(x))
no: return ""
::method root class                         /* the square root, 40 digits */
  use strict arg x
  numeric digits 45; if x<0 then return ""; if x=0 then return 0
  parse value format(x,1,44,6,0) with m "E" e; if e=="" then e=0; if e//2\=0 then do; m=m*10; e=e-1; end
  r=(m+1)/2; do 200; s=(r+m/r)/2; if s=r then leave; if abs(s-r)<1E-42 then do; r=s; leave; end; r=s; end
  numeric digits 40; return (r+0)*("1E"||(e%2))
::method log class
  use strict arg x
  numeric digits 60; two=0.693147180559945309417232121458176568075500134360255254120680009493393621969695; k=0
  do while x>1.5; x=x/2; k=k+1; end; do while x<0.75; x=x*2; k=k-1; end
  z=(x-1)/(x+1); q=z*z; t=z; s=z; i=1; do 400; t=t*q; i=i+2; d=t/i; s=s+d; if abs(d)<1E-58 then leave; end
  return 2*s+k*two
::method exp class
  use strict arg x
  numeric digits 60; two=0.693147180559945309417232121458176568075500134360255254120680009493393621969695
  if abs(x)>1000 then do; if x<0 then return 0; return ""; end
  k=(x/two)%1; x=x-k*two; t=1; s=1; do i=1 to 400; t=t*x/i; s=s+t; if abs(t)<1E-58 then leave; end
  return s*2**k
::routine if8
  use arg b
  if b=4 then return "24 127 255 8"; return "53 1023 2047 11"
::routine bitsOf                            /* the smallest n with x < 2**n */
  use arg x
  numeric digits 900
  parse value format(x,1,20,6,0) with m "E" e; if e=="" then e=0
  n=(e*3.3219280948873623)%1-1; do while 2**n<=x; n=n+1; end; do while 2**(n-1)>x; n=n-1; end; return n
/* UCS-2 and the characters of CCSID 37, one for one.  The table: each byte of CCSID 37 as Unicode, all below U+0100 (the code page as IBM publishes it) */
::class RpgWide public
::constant module_version "0.1-dev96"
::constant module_lastChanged "2027-01-01"
::constant table "000102039C09867F978D8E0B0C0D0E0F101112139D8508871819928F1C1D1E1F80818283840A171B88898A8B8C050607909116939495960498999A9B14159E1A20A0E2E4E0E1E3E5E7F1A22E3C282B7C26E9EAEBE8EDEEEFECDF21242A293BAC2D2FC2C4C0C1C3C5C7D1A62C255F3E3FF8C9CACBC8CDCECFCC603A2340273D22D8616263646566676869ABBBF0FDFEB1B06A6B6C6D6E6F707172AABAE6B8C6A4B57E737475767778797AA1BFD0DDDEAE5EA3A5B7A9A7B6BCBDBE5B5DAFA8B4D77B414243444546474849ADF4F6F2F3F57D4A4B4C4D4E4F505152B9FBFCF9FAFF5CF7535455565758595AB2D4D6D2D3D530313233343536373839B3DBDCD9DA9F"
::method down class                        /* pairs of bytes -> characters of CCSID 37.  A character that is not in it cannot be carried */
  use arg b
  high=""; low=""; n=b~length%2; o=.mutableBuffer~new; o2=.mutableBuffer~new; do i=1 to b~length-1 by 2; o~append(b~subchar(i)); o2~append(b~subchar(i+1)); end; k=o~string~verify("00"x)
  if k>0 then call fault "NOT_MODELLED","the character U+"||b~substr(2*k-1,2)~c2x "of a UCS-2 field in an expression","Modelled: the characters that CCSID 37 has. Such a field can still be moved as it is: in records, structures and by reference."
  return o2~string~translate(xrange("00"x,"FF"x),self~table~x2c)
::method up class
  use arg b
  b=b~translate(self~table~x2c,xrange("00"x,"FF"x)); o=.mutableBuffer~new; do i=1 to b~length; o~append("00"x,b~subchar(i)); end; return o~string
/* XML-SAX: a document -> its events, each as "number length exception bytes(hexadecimal)"; the length is -1 where IBM gives no value.
 * The events and what comes with them: ILE RPG Reference, "XML events"; the numbers of the exceptions: ILE RPG Programmer's Guide, "XML Parser Error Codes".
 * White space between two elements is an event *XML_CHARS, as in the example of the Programmer's Guide ("Processing XML Documents").
 * The numbers of the events themselves are not published, and are this machine's own. */
::class RpgSax public
::constant module_version "0.1-dev95"
::constant module_lastChanged "2027-01-01"
::constant names "START_DOCUMENT VERSION_INFO ENCODING_DECL STANDALONE_DECL DOCTYPE_DECL START_ELEMENT CHARS PREDEF_REF UCS2_REF UNKNOWN_REF END_ELEMENT ATTR_NAME ATTR_CHARS ATTR_PREDEF_REF ATTR_UCS2_REF UNKNOWN_ATTR_REF END_ATTR PI_TARGET PI_DATA START_CDATA END_CDATA COMMENT EXCEPTION END_DOCUMENT"
::constant exception 23
::attribute events get
::method init
  expose t p events cpu
  use arg t,cpu
  events=.array~new; p=1; signal on syntax; self~give("START_DOCUMENT"); if t~left(1)\=="<" then self~wrong(302); self~all; self~give("END_DOCUMENT"); return
syntax:
  o=condition("O"); parse value o~message with "SAX " n "."; n=n~strip("T","."); if \n~datatype("W") then raise propagate
  events~append(self~class~exception max(0,p-1) n)
::method wrong private; raise syntax 93.900 array("SAX" arg(1))
::method give private                      /* an event; no characters: it has no value */
  expose events cpu
  use arg name,v
  k=wordpos(name,self~class~names); if arg(2,"O") then do; events~append(k "-1 0"); return; end
  b=cpu~ebcdicOf(v); if b~length>32767 then call fault "NOT_MODELLED","a piece of" b~length "characters in an XML document"; events~append(k b~length 0 b~c2x)
::method unicode private                   /* one character as UCS-2 */
  expose events
  use arg name,n; events~append(wordpos(name,self~class~names) 2 0 d2x(n,4))
::method past private                      /* white space */
  expose t p
  q=t~verify(" "||"0A0D09"x,"N",p); if q=0 then q=t~length+1; if p>t~length then return; p=q
::method name private                      /* a name; code: what is wrong when there is none */
  expose t p
  use arg code
  q=t~verify(" =/<>?&;'"||'"'||"0A0D09"x,"M",p); if q=0 then do; p=t~length+1; self~wrong(300); end; w=t~substr(p,q-p); if w=="" then self~wrong(code); if pos(w~left(1),"0123456789-.")>0 then self~wrong(code); p=q; return w
::method upTo private                      /* what stands before these characters; the place goes behind them */
  expose t p
  use arg x
  q=t~pos(x,p); if q=0 then do; p=t~length+1; self~wrong(300); end; w=t~substr(p,q-p); p=q+x~length; return w
::method all private
  expose t p
  if t~left(5)=="<?xml" & pos(t~substr(6,1)," ?"||"0A0D09"x)>0 then self~declaration
  root=.false; typed=.false
  do forever
    self~past; if p>t~length then leave; if t~subchar(p)\=="<" then self~wrong(1)
    select
      when t~substr(p,4)=="<!--" then self~comment
      when t~substr(p,2)=="<?" then self~instruction
      when t~substr(p,9)=="<!DOCTYPE" then do; if root then self~wrong(35); if typed then self~wrong(19); typed=.true; self~docType; end
      when t~substr(p,2)=="<!" then self~wrong(2)
      when t~substr(p,2)=="</" then self~wrong(2)
      otherwise do; if root then self~wrong(36); root=.true; self~element; end
    end
  end
  if \root then self~wrong(300)
::method declaration private
  expose t p
  p=6; part=0; names="version encoding standalone"; seen=""
  do forever
    self~past; if t~substr(p,2)=="?>" then do; p=p+2; leave; end; if p>t~length then self~wrong(300)
    if pos(t~subchar(p),"?<>")>0 then self~wrong(34); n=self~name(34); k=wordpos(n,names); if k<=part then self~wrong(word("28 30 32 34",part+1)); if part=0 & k>1 then self~wrong(28); part=k; self~past
    if t~substr(p,1)\=="=" then self~wrong(word("29 31 33",k)); p=p+1; self~past; q=t~substr(p,1); if q\=="'" & q\=='"' then self~wrong(word("29 31 33",k)); p=p+1; v=self~upTo(q); if v=="" then self~wrong(word("29 31 33",k)); if k=3 & v\=="yes" & v\=="no" then self~wrong(33)
    self~give(word("VERSION_INFO ENCODING_DECL STANDALONE_DECL",k),v)
  end
  if part=0 then self~wrong(28)
::method docType private                   /* IBM: the whole of it, with its delimiters; the parser does not read it */
  expose t p
  from=p; depth=0; do forever; q=t~verify("[]>","M",p); if q=0 then do; p=t~length+1; self~wrong(300); end; c=t~subchar(q); p=q+1; if c=="[" then depth=depth+1; if c=="]" then depth=depth-1; if c==">" & depth<=0 then leave; end
  self~give("DOCTYPE_DECL",t~substr(from,p-from))
::method comment private
  expose t p
  p=p+4; q=t~pos("--",p); if q=0 then do; p=t~length+1; self~wrong(300); end; v=t~substr(p,q-p); p=q+2; if t~substr(p,1)\==">" then self~wrong(10); p=p+1; self~give("COMMENT",v)
::method instruction private               /* IBM: the data keeps the white space behind it, and not the one before it */
  expose t p
  p=p+2; n=self~name(25); if n~upper=="XML" then self~wrong(12); self~give("PI_TARGET",n); self~past; v=self~upTo("?>"); if v\=="" then self~give("PI_DATA",v)
::method element private
  expose t p
  p=p+1; name=self~name(20); self~give("START_ELEMENT",name); seen=.set~new
  do forever
    from=p; self~past; if p>t~length then self~wrong(300)
    if t~subchar(p)=="/" then do; if t~substr(p+1,1)\==">" then self~wrong(22); p=p+2; self~give("END_ELEMENT",name); return; end
    if t~subchar(p)==">" then do; p=p+1; leave; end
    if from=p then self~wrong(20); a=self~name(21); if seen~hasIndex(a) then self~wrong(3); seen~put(a); self~give("ATTR_NAME",a); self~past; if t~substr(p,1)\=="=" then self~wrong(21); p=p+1; self~past; q=t~substr(p,1); if q\=="'" & q\=='"' then self~wrong(21); p=p+1
    self~text("ATTR_",q); self~give("END_ATTR")
  end
  do forever
    self~text("","<")
    select
      when t~substr(p,4)=="<!--" then self~comment
      when t~substr(p,9)=="<![CDATA[" then do; p=p+9; v=self~upTo("]]>"); self~give("START_CDATA","<![CDATA["); if v\=="" then self~give("CHARS",v); self~give("END_CDATA","]]>"); end
      when t~substr(p,2)=="<!" then self~wrong(24)
      when t~substr(p,2)=="<?" then self~instruction
      when t~substr(p,2)=="</" then do; p=p+2; n=self~name(23); if n\==name then self~wrong(5); self~past; if t~substr(p,1)\==">" then self~wrong(23); p=p+1; self~give("END_ELEMENT",name); return; end
      otherwise self~element
    end
  end
::method text private                      /* characters up to this one, in pieces: a reference is a piece of its own.  Of an attribute the quote is passed */
  expose t p
  use arg kind,stop
  do forever
    q=t~verify(stop"&"||copies("<",kind\==""),"M",p); if q=0 then do; p=t~length+1; self~wrong(300); end
    v=t~substr(p,q-p); if kind=="" & v~pos("]]>")>0 then self~wrong(8); if v\=="" then self~give(kind"CHARS",v); p=q; c=t~subchar(p)
    if c==stop then do; if kind\=="" then p=p+1; return; end
    if c=="<" then self~wrong(4)
    e=t~verify(" <>&'"||'";='||"0A0D09"x,"M",p+1); if e=0 then do; p=t~length+1; self~wrong(300); end; w=t~substr(p+1,e-p-1); if w=="" then self~wrong(27); if t~subchar(e)\==";" then self~wrong(word("16 14",1+(w~left(1)=="#")))
    select
      when wordpos(w,"amp apos gt lt quot")>0 then self~give(kind"PREDEF_REF",substr("&'><"||'"',wordpos(w,"amp apos gt lt quot"),1))
      when w~left(1)=="#" then do
        if w~left(2)=="#x" then do; w=w~substr(3); if w=="" | \w~datatype("X") | w~pos(" ")>0 then self~wrong(13); n=w~x2d; end; else do; w=w~substr(2); if w=="" | w~verify("0123456789")>0 then self~wrong(14); n=w; end
        if n<32 & wordpos(n,"9 10 13")=0 | n>1114111 | n>=55296 & n<=57343 | n=65534 | n=65535 then self~wrong(15); if n>65535 then call fault "NOT_MODELLED","the character reference &#"n";, which UCS-2 cannot hold"; self~unicode(kind"UCS2_REF",n)
      end
      otherwise self~give(word("UNKNOWN_REF UNKNOWN_ATTR_REF",1+(kind\=="")),w)
    end
    p=e+1
  end
/* XML-INTO: a document, the options of %XML, the map of a variable and its bytes -> (status, elements that got a value, the new bytes).
 * IBM's rules: the names of the document are in lower case, or in the case that the option says; every subfield needs an element or an attribute
 * unless allowmissing=yes; every element and attribute needs a subfield unless allowextra=yes.  Anything else is status 353; what is no XML is 351. */
::class RpgXml public
::constant module_version "0.1-dev96"
::constant module_lastChanged "2027-01-01"
::attribute result get
::method init
  expose opts fields p t result cpu
  use arg doc,options,map,was,top,cpu,skip=(-1)                 /* skip: a handler has had so many elements already; it is no error when there are no more */
  opts=.directory~new; opts["case"]="lower"; opts["allowmissing"]="no"; opts["allowextra"]="no"; opts["trim"]="all"; opts["path"]=""; result=.array~of(351,0,.nil)
  do o over options~makearray(" "); if o=="" then iterate; parse var o k "=" v; opts[k~lower]=v; end
  signal on syntax name wrong
  t=doc; p=1; root=self~document
  lines=map~makearray("|"); parse value lines[1] with name many size type; fields=.array~new; do i=2 to lines~items; if lines[i]\=="" then fields~append(lines[i]~makearray(" ")); end
  path=opts["path"]; if path=="" then do; if many>0 then raise syntax 93.900 array("XML 353"); path=name; end
  parts=path~makearray("/"); found=.array~new; if self~same(parts[1],root[1],path\==opts["path"]) then found~append(root)
  do i=2 to parts~items; next=.array~new; do x over found; do y over x[3]; if self~same(parts[i],y[1],.false) then next~append(y); end; end; found=next; end
  if skip>0 then do; next=.array~new; do i=skip+1 to found~items; next~append(found[i]); end; found=next; end
  if found~items=0 & skip>=0 then do; result=.array~of(0,0,.nil); return; end; if found~items=0 then raise syntax 93.900 array("XML 353")
  out=was; k=0; limit=top; if many=0 then limit=1
  do x over found while k<limit; k=k+1; out=self~element(x,"",out,(k-1)*size,type,name); end
  result=.array~of(0,k,out); return
wrong: o=condition("O"); parse value o~message with "XML " n .; n=n~strip("T","."); if wordpos(n,"351 353")=0 then raise propagate; result=.array~of(n,0,.nil); return
::method same private                      /* a name of the program and one of the document */
  expose opts
  use arg a,b,ofProgram=.true
  if \ofProgram & opts["case"]\=="any" then return a==b
  select case opts["case"]; when "any" then return a~upper==b~upper; when "upper" then return a~upper==b; otherwise return a~lower==b; end
::method element private
  expose fields opts
  use arg x,prefix,out,base,type,name
  if type\=="D" then return self~store(fields[1],self~textOf(x),out,base)
  seen=.directory~new; do f over fields; r=f[1]; if r~left(prefix~length)\==prefix then iterate; r=r~substr(prefix~length+1); if r=="" | r~pos(".")>0 then iterate; seen[f[1]]=0; end
  given=.array~new; do a over x[2]; given~append(.array~of(a[1],a[2],.nil)); end; do y over x[3]; given~append(.array~of(y[1],.nil,y)); end
  do a over given
    hit=.nil; do f over fields; if seen[f[1]]==.nil then iterate; if self~same(f[1]~substr(prefix~length+1),a[1]) then hit=f; end
    if hit==.nil then do; if opts["allowextra"]=="yes" then iterate; raise syntax 93.900 array("XML 353"); end
    dims=""; if hit~items>5 then dims=hit[6]; dims=dims~makearray(","); own=""; if dims~items>0 then own=dims[dims~items]; n=seen[hit[1]]; shift=0; if own\=="" then do; parse var own many "*" step; if n>=many then do; if opts["allowextra"]=="yes" then iterate; raise syntax 93.900 array("XML 353"); end; shift=n*step; end; else if n>0 then raise syntax 93.900 array("XML 353")
    seen[hit[1]]=n+1
    if hit[2]=="D" then do; if a[3]==.nil then raise syntax 93.900 array("XML 353"); out=self~element(a[3],hit[1]".",out,base+shift,"D",hit[1]); end
    else do; v=a[2]; if v==.nil then do; if a[3][3]~items>0 then raise syntax 93.900 array("XML 353"); v=self~textOf(a[3]); end; out=self~store(hit,v,out,base+shift); end
  end
  if opts["allowmissing"]\=="yes" then do f over fields; n=seen[f[1]]; if n==.nil then iterate; want=1; if f~items>5 then if f[6]\=="" then do; d=f[6]~makearray(","); parse value d[d~items] with want "*" .; end; if n<want then raise syntax 93.900 array("XML 353"); end
  return out
::method textOf private                    /* trim=all: blanks in front and behind go, and several in a row are one */
  expose opts
  use arg x
  v=x[4]; if opts["trim"]=="none" then return v; return v~translate("   ","0A0D09"x)~space
::method store private
  expose cpu
  use arg f,v,out,base
  parse value f[2] f[3] f[4] f[5] with kind pos len dec; at=base+pos; r=.RpgRuntime
  select
    when kind=="C" then b=cpu~ebcdicOf(v)~left(len,"40"x)
    when kind=="V" then do; v=v~left(min(len,v~length)); b=d2c(v~length,2)||cpu~ebcdicOf(v)~left(len,"40"x); end
    when kind~left(1)=="D" then do; w=r~read(kind~substr(2,1),r~form(kind~substr(2,1),kind~substr(3)),v); if w=="" then raise syntax 93.900 array("XML 353"); b=cpu~ebcdicOf(w); end
    otherwise do
      if \v~datatype("N") then raise syntax 93.900 array("XML 353"); numeric digits 40; n=v*10**dec; n=n%1; store=kind~left(1); unsigned=(kind~right(1)=="U" & kind~length>1)
      select case store
        when "P","S" then do; if abs(n)>=10**len then raise syntax 93.900 array("XML 353"); d=abs(n)~format(,0)~strip~right(len,"0"); if store=="P" then b=x2c((d||word("F D",1+(n<0)))~right(2*(len%2+1),"0")); else do; b=""; do c over d~makearray(""); b=b||x2c("F"c); end; if n<0 then b=b~left(len-1)||x2c("D"d~right(1)); end; end
        when "F" then b=r~toFloat(v,len)
        otherwise do; size=word("1 2 4 8",1+(len>3)+(len>5)+(len>10)); if store=="B" then size=2+2*(len>4); if unsigned then do; if n<0 | n>=2**(8*size) then raise syntax 93.900 array("XML 353"); end; else if n>=2**(8*size-1) | n<-(2**(8*size-1)) then raise syntax 93.900 array("XML 353"); b=d2c(n,size); end
      end
    end
  end
  return out~overlay(b,at)
/* ---- the document -> (name, attributes, children, text) ---- */
::method document private
  expose p t
  self~between; if t~substr(p,1)\=="<" then raise syntax 93.900 array("XML 351"); x=self~node; self~between; if p<=t~length then raise syntax 93.900 array("XML 351"); return x
::method between private                   /* blanks, comments, processing instructions, and a document type */
  expose p t
  do while p<=t~length
    if pos(t~subchar(p)," "||"0A0D09"x)>0 then p=p+1
    else if t~substr(p,4)=="<!--" then do; q=t~pos("-->",p+4); if q=0 then raise syntax 93.900 array("XML 351"); p=q+3; end
    else if t~substr(p,2)=="<?" then do; q=t~pos("?>",p+2); if q=0 then raise syntax 93.900 array("XML 351"); p=q+2; end
    else if t~substr(p,2)=="<!" then do; q=t~pos(">",p); if q=0 | t~substr(p,q-p)~pos("[")>0 then raise syntax 93.900 array("XML 351"); p=q+1; end
    else leave
  end
::method word1 private
  expose p t
  q=t~verify(" =/>"||"0A0D09"x,"M",p); if q=0 | q=p then raise syntax 93.900 array("XML 351"); w=t~substr(p,q-p); p=q; return w
::method skip private
  expose p t
  do while p<=t~length; if pos(t~subchar(p)," "||"0A0D09"x)=0 then leave; p=p+1; end
::method node private
  expose p t
  p=p+1; name=self~word1; attrs=.array~new; kids=.array~new; text=""
  do forever
    self~skip; if t~substr(p,2)=="/>" then do; p=p+2; return .array~of(name,attrs,kids,text); end; if t~substr(p,1)==">" then do; p=p+1; leave; end
    a=self~word1; self~skip; if t~substr(p,1)\=="=" then raise syntax 93.900 array("XML 351"); p=p+1; self~skip; q=t~substr(p,1); if q\=="'" & q\=='"' then raise syntax 93.900 array("XML 351"); e=t~pos(q,p+1); if e=0 then raise syntax 93.900 array("XML 351"); attrs~append(.array~of(a,self~decoded(t~substr(p+1,e-p-1)))); p=e+1
  end
  do forever
    if p>t~length then raise syntax 93.900 array("XML 351")
    if t~substr(p,2)=="</" then do; p=p+2; w=self~word1; self~skip; if w\==name | t~substr(p,1)\==">" then raise syntax 93.900 array("XML 351"); p=p+1; return .array~of(name,attrs,kids,text); end
    if t~substr(p,9)=="<![CDATA[" then do; e=t~pos("]]>",p); if e=0 then raise syntax 93.900 array("XML 351"); text=text||t~substr(p+9,e-p-9); p=e+3; iterate; end
    if t~substr(p,2)=="<!" | t~substr(p,2)=="<?" then do; self~between; iterate; end
    if t~substr(p,1)=="<" then do; kids~append(self~node); iterate; end
    e=t~pos("<",p); if e=0 then raise syntax 93.900 array("XML 351"); text=text||self~decoded(t~substr(p,e-p)); p=e
  end
::method decoded private
  use arg v
  o=""; do while v~pos("&")>0; parse var v a "&" n ";" v; o=o||a; select case n; when "lt" then o=o"<"; when "gt" then o=o">"; when "amp" then o=o"&"; when "quot" then o=o'"'; when "apos" then o=o"'"; otherwise if n~left(2)=="#x" & n~substr(3)~datatype("X") then o=o||x2c(n~substr(3)~right(2,"0")); else if n~left(1)=="#" & n~substr(2)~datatype("W") then do; if n~substr(2)>126 then raise syntax 93.900 array("XML 351"); o=o||d2c(n~substr(2)); end; else raise syntax 93.900 array("XML 351"); end; end
  return o||v
