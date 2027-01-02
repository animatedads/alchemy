/* CilJson.cls - the text side of System.Text.Json: a JSON text becomes tokens, a text becomes a JSON string (dev37).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 * The classes are C# (guest/Json.cs); what goes over every character is here, because CIL on this chip would take a thousand
 * times as long.  The faults, their texts and their places are those of .NET (tests/assemblies/csharp141.cs and csharp142.cs, which
 * makes wrong texts by chance).
 *   .CilJson~read(text,flags,deepest)     flags: 1 comments are read over, 2 a comma may stand at the end
 *       ~tokens  array, four numbers for each token: what it is, where it begins and ends (bytes, from 0), the token behind it and its contents
 *                1 {  2 }  3 [  4 ]  5 a name  6 a string  7 a number  8 true  9 false  10 null  0 from here on the text is wrong
 *       ~fault   "" or the text of the fault;  ~at  its place
 */
::class CilJson public
::constant module_version "0.1-dev37"
::constant module_lastChanged "2027-01-02"
::method read class                        /* a text is read once: the last ones are kept */
  expose had order
  use arg text,flags=0,deepest=64
  if \var("had") then do; had=.directory~new; order=.queue~new; end
  key=flags deepest text
  if had~hasIndex(key) then return had[key]
  r=self~new(text,flags,deepest)
  had[key]=r; order~queue(key)
  if order~items>40 then had~remove(order~pull)
  return r
::attribute tokens get
::attribute fault get
::attribute at get
::attribute text get
::method init
  expose text flags deepest tokens fault at
  use arg text,flags,deepest
  tokens=.array~new; fault=""; at=0
  self~scan
::method add private
  expose tokens
  use arg kind,from,to
  tokens~append(kind); tokens~append(from); tokens~append(to); if kind=1 | kind=3 then tokens~append(0); else tokens~append(tokens~items%4+1)      /* 0: not closed yet */
::method wrong private                     /* place from 0 */
  expose fault at
  use arg fault,at
::method shown private                     /* a byte as the texts of the faults show it */
  use arg c
  if c<<"20"x | c>>"7E"x then return "0x"c~c2x
  return c
/* -> the place (from 1) of the next byte that counts, or 0 when a comment is wrong */
::method over private
  expose text flags
  use arg p
  n=text~length
  do forever
    q=verify(text,"20090A0D"x,,p); if q=0 then return n+1
    p=q
    if text~subchar(p)\=="/" | flags//2=0 then return p
    d=""; if p<n then d=text~subchar(p+1)
    select
      when d=="/" then do
        q=verify(text,"0A0D"x,"M",p+2); if q=0 then return n+1
        p=q
      end
      when d=="*" then do
        q=text~pos("*/",p+2); if q=0 then do; self~wrong("Expected end of comment, but instead reached end of data.",p-1); return 0; end
        p=q+2
      end
      otherwise self~wrong("'/' is an invalid start of a value.",p-1); return 0
    end
  end
::method scan private
  expose text flags deepest tokens fault
  n=text~length; p=self~over(1)
  if p=0 then return
  if p>n then do; self~wrong("The input does not contain any JSON tokens. Expected the input to start with a valid JSON token, when isFinalBlock is true.",n); return; end
  commas=flags%2//2; open=.array~new              /* the first number of each { and [ that is open */
  depth="Expected depth to be zero at the end of the JSON payload. There is an open JSON object or array that should be closed."
  want="value"                                    /* value: one must come; first: a value, or ] ; name: one must come, or } ; next: , or the end */
  do forever
    if open~items=0 & want=="next" then do
      if p<=n then self~wrong("'"self~shown(text~subchar(p))"' is invalid after a single JSON value. Expected end of data.",p-1)
      return
    end
    if p>n then do
      if want=="name" | want=="item" then self~wrong("Expected start of a property name or value, but instead reached end of data.",n-(comma=n-1))
      else self~wrong(depth,n)
      return
    end
    c=text~subchar(p); inside=""; if open~items>0 then inside=word("1 3",1+(tokens[open[open~items]]=3))
    if want=="next" then do
      if c=="," then do
        comma=p-1; p=self~over(p+1); if p=0 then return
        if inside=1 then want="name"; else want="item"
        iterate
      end
      if c\=="}" & c\=="]" then do; self~wrong("'"self~shown(c)"' is invalid after a value. Expected either ',', '}', or ']'.",p-1); return; end
    end
    if (c=="}" | c=="]") & want\=="value" then do
      if (c=="}")\=(inside=1) then do
        if want=="next" then self~wrong("'"c"' is invalid without a matching open.",p-1)
        else if want~right(4)=="name" then self~wrong("'"c"' is an invalid start of a property name. Expected a '""'.",p-1)
        else self~wrong("'"c"' is an invalid start of a value.",p-1)
        return
      end
      if (want=="name" | want=="item") & \commas then do
        self~wrong("The JSON" word("object array",1+(c=="]")) "contains a trailing comma at the end which is not supported in this mode. Change the reader options.",p-1); return
      end
      self~add(2+2*(c=="]"),p-1,p)
      o=open[open~items]; open~delete(open~items); tokens[o+2]=p; tokens[o+3]=tokens~items%4
      want="next"; p=self~over(p+1); if p=0 then return
      iterate
    end
    if want=="name" | want=="firstname" then do
      if c=="/" & want=="firstname" then do; self~wrong("'/' is invalid after a value. Expected either ',', '}', or ']'.",p-1); return; end      /* as .NET has it */
      if c\=='"' then do; self~wrong("'"self~shown(c)"' is an invalid start of a property name. Expected a '""'.",p-1); return; end
      q=self~stringEnd(p); if q=0 then return
      from=p-1; p=verify(text,"20090A0D"x,,q+1); if p=0 then p=n+1      /* no comment may stand here */
      if p>n then do; self~wrong("Expected a value, but instead reached end of data.",n); return; end
      if text~subchar(p)\==":" then do; self~wrong("'"self~shown(text~subchar(p))"' is invalid after a property name. Expected a ':'.",p-1); return; end
      self~add(5,from,q); tokens[tokens~items]=p      /* its fourth number: the place behind the : */
      want="value"; p=self~over(p+1); if p=0 then return
      iterate
    end
    select
      when c=="{" | c=="[" then do
        if open~items>=deepest then do; self~wrong("The maximum configured depth of" deepest "has been exceeded. Cannot read next JSON" word("object array",1+(c=="["))".",p-1); return; end
        open~append(tokens~items+1); self~add(1+2*(c=="["),p-1,p)
        if c=="{" then want="firstname"; else want="first"
        p=self~over(p+1); if p=0 then return
        iterate
      end
      when c=='"' then do; q=self~stringEnd(p); if q=0 then return; self~add(6,p-1,q); end
      when c=="-" | datatype(c,"W") then do; q=self~numberEnd(p,open~items>0); if q=0 then return; self~add(7,p-1,q); end
      when c=="t" | c=="f" | c=="n" then do
        k=pos(c,"tfn"); w=word("true false null",k)
        if text~substr(p,w~length)\==w then do
          do j=1 to w~length while p+j-1<=n; if text~subchar(p+j-1)\==w~subchar(j) then leave; end
          self~wrong("'"text~substr(p)"' is an invalid JSON literal. Expected the literal '"w"'.",p+j-2); return
        end
        q=p+w~length-1; self~add(7+k,p-1,q)
      end
      when c=="/" & open~items>0 & want\=="item" then do; self~wrong("'/' is invalid after a value. Expected either ',', '}', or ']'.",p-1); return; end      /* as .NET has it */
      otherwise self~wrong("'"self~shown(c)"' is an invalid start of a value.",p-1); return
    end
    want="next"; p=self~over(q+1); if p=0 then return
  end
::method stringEnd private                 /* the place of the " at its end, or 0 */
  expose text
  use arg p
  stop='"\'xrange("00"x,"1F"x); n=text~length; q=p+1
  do forever
    k=verify(text,stop,"M",q)
    if k=0 then do; self~wrong("Expected end of string, but instead reached end of data.",n); return 0; end
    c=text~subchar(k)
    if c=='"' then return k
    if c\=="\" then do; self~wrong("'"self~shown(c)"' is invalid within a JSON string. The string should be correctly escaped.",k-1); return 0; end
    if k=n then do; self~wrong("Expected end of string, but instead reached end of data.",n); return 0; end
    e=text~subchar(k+1)
    if pos(e,'"\/bfnrtu')=0 then do; self~wrong("'"self~shown(e)"' is an invalid escapable character within a JSON string. The string should be correctly escaped.",k); return 0; end
    q=k+2
    if e=="u" then do 4
      if q>n then do; self~wrong("Expected end of string, but instead reached end of data.",n); return 0; end
      d=text~subchar(q)
      if pos(d,"0123456789abcdefABCDEF")=0 then do; self~wrong("'"self~shown(d)"' is not a hex digit following '\u' within a JSON string. The string should be correctly escaped.",q-1); return 0; end
      q=q+1
    end
  end
::method numberEnd private                 /* the place of its last digit, or 0 */
  expose text
  use arg p,inside
  digits="0123456789"; n=text~length; dig="Expected a digit ('0'-'9')"
  if text~subchar(p)=="-" then do
    p=p+1
    if p>n then do; self~wrong(dig", but instead reached end of data.",n); return 0; end
    if verify(text~subchar(p),digits)>0 then do; self~wrong("'"self~shown(text~subchar(p))"' is invalid within a number, immediately after a sign character ('+' or '-')." dig".",p-1); return 0; end
  end
  more=".eE"; expected="a delimiter"
  if text~subchar(p)=="0" then do
    p=p+1
    if p<=n then if verify(text~subchar(p),digits)=0 then do; self~wrong("Invalid leading zero before '"text~subchar(p)"'.",p-1); return 0; end
  end
  else p=self~run(p,digits)
  if p<=n then if text~subchar(p)=="." then do
    p=p+1
    if p>n then do; self~wrong(dig", but instead reached end of data.",n); return 0; end
    if verify(text~subchar(p),digits)>0 then do; self~wrong("'"self~shown(text~subchar(p))"' is invalid within a number, immediately after a decimal point ('.')." dig".",p-1); return 0; end
    p=self~run(p,digits); expected="'E' or 'e'"
  end
  if p<=n then if pos(text~subchar(p),"eE")>0 then do
    p=p+1; expected="a delimiter"
    if p>n then do; self~wrong(dig", but instead reached end of data.",n); return 0; end
    if pos(text~subchar(p),"+-")>0 then do; p=p+1; if p>n then do; self~wrong(dig", but instead reached end of data.",n); return 0; end; end
    if verify(text~subchar(p),digits)>0 then do; self~wrong("'"self~shown(text~subchar(p))"' is invalid within a number, immediately after a sign character ('+' or '-')." dig".",p-1); return 0; end
    p=self~run(p,digits)
  end
  if p>n then do
    if \inside then return n
    self~wrong("'"text~subchar(n)"' is an invalid end of a number. Expected a delimiter.",n); return 0
  end
  if pos(text~subchar(p),",]} /"||"0A0D09"x)=0 then do; self~wrong("'"self~shown(text~subchar(p))"' is an invalid end of a number. Expected" expected".",p-1); return 0; end
  return p-1
::method run private
  expose text
  use arg p,digits
  q=verify(text,digits,,p); if q=0 then return text~length+1
  return q
/* line (from 0) and byte in the line of a place */
::method lineOf class
  use arg text,place
  t=text~left(place); k=t~lastPos("0A"x)
  return .array~of(t~countStr("0A"x),place-k)
/* ---- strings ---- */
::method plain class                       /* what stands between the "" of a JSON string -> the text; .nil: half of a pair stands alone */
  use arg t
  k=t~pos("\"); if k=0 then return t
  out=.mutableBuffer~new; from=1
  do while k>0
    out~append(t~substr(from,k-from)); e=t~subchar(k+1); from=k+2
    if e\=="u" then out~append(e~translate("080C0A0D09"x,"bfnrt"))
    else do
      u=x2d(t~substr(k+2,4)); from=k+6
      if u>=56320 & u<57344 then return .nil
      if u>=55296 & u<56320 then do
        if t~substr(from,2)\=="\u" then return .nil
        v=x2d(t~substr(from+2,4)); if v<56320 | v>57343 then return .nil
        u=65536+(u-55296)*1024+v-56320; from=from+6
      end
      out~append(self~utf8(u))
    end
    k=t~pos("\",from)
  end
  return out~append(t~substr(from))~string
::method half class                        /* what .NET says of the half of a pair */
  use arg t
  k=t~pos("\u")
  do while k>0
    if k>1 then if t~subchar(k-1)=="\" then do; k=t~pos("\u",k+1); iterate; end
    u=x2d(t~substr(k+2,4))
    if u>=56320 & u<57344 then return "Cannot read invalid UTF-16 JSON text as string. Invalid surrogate value: '0x"u~d2x"'."
    if u>=55296 & u<56320 then do
      if t~substr(k+6,2)\=="\u" then return "Cannot read incomplete UTF-16 JSON text as string with missing low surrogate."
      return "Cannot read invalid UTF-16 JSON text as string. Invalid surrogate value: '0x"x2d(t~substr(k+8,4))~d2x"'."
    end
    k=t~pos("\u",k+1)
  end
  return "Cannot read incomplete UTF-16 JSON text as string with missing low surrogate."
::method utf8 class private
  use arg u
  select
    when u<128 then return d2c(u)
    when u<2048 then return d2c(192+u%64)d2c(128+u//64)
    when u<65536 then return d2c(224+u%4096)d2c(128+u%64//64)d2c(128+u//64)
    otherwise return d2c(240+u%262144)d2c(128+u%4096//64)d2c(128+u%64//64)d2c(128+u//64)
  end
/* A text as JSON writes it, with its "".  mode 0: the encoder of .NET, which leaves the ASCII that no HTML minds; 1: UnsafeRelaxedJsonEscaping;
   2: made with UnicodeRanges.All.  Measured with every code unit. */
::method quote class
  expose plainest
  use arg text,mode,runtime
  if \var("plainest") then plainest=xrange("20"x,"7E"x)~changeStr('"',"")~changeStr("\","")~changeStr("&","")~changeStr("'","")~changeStr("+","")~changeStr("<","")~changeStr(">","")~changeStr("`","")
  if verify(text,plainest)=0 then return '"'text'"'
  if mode=1 then left=plainest"&'+<>`"; else left=plainest
  w=.CilLetters~wide(text); out=.mutableBuffer~new('"')
  do k=1 to w~length by 2
    two=w~substr(k,2); u=two~c2d
    if u<128 then do
      c=two~right(1); j=pos(c,"080C0A0D09"x||"\")
      select
        when pos(c,left)>0 then out~append(c)
        when j>0 then out~append("\"substr("bfnrt\",j,1))
        when c=='"' & mode=1 then out~append('\"')
        otherwise out~append("\u"two~c2x)
      end
      iterate
    end
    if u>=55296 & u<57344 then do
      next=0; if k+3<=w~length then next=w~substr(k+2,2)~c2d
      if u<56320 & next>=56320 & next<57344 then do; out~append("\u"two~c2x"\u"w~substr(k+2,2)~c2x); k=k+2; iterate; end
      two="FFFD"x; u=65533                        /* half of a pair that stands alone */
    end
    free=(mode>0)
    if free then free=(wordpos(.CilUnicode~category(u,runtime),"11 12 13 14 16 17 29")=0 & u\=65279)
    if free then out~append(.CilLetters~narrow(two)); else out~append("\u"two~c2x)
  end
  return out~append('"')~string
/* JsonNamingPolicy: camel, and words with _ or - between them in small (or capital) letters */
::method name class
  use arg text,policy                          /* camel snake SNAKE kebab KEBAB */
  w=.CilLetters~wide(text); n=w~length%2; out=.mutableBuffer~new
  if policy=="camel" then do
    if n=0 then return text
    if \self~upper(w,1) then return text
    do k=1 to n
      if k=2 then if \self~upper(w,2) then leave
      if k>1 & k<n then if \self~upper(w,k+1) then do
        if w~substr(2*k+1,2)=="0020"x then do; out~append(.CilUnicode~lower(w~substr(2*k-1,2)~c2d)~d2c(2)); k=k+1; end
        leave
      end
      out~append(.CilUnicode~lower(w~substr(2*k-1,2)~c2d)~d2c(2))
    end
    return .CilLetters~narrow(out~string||w~substr(out~length+1))
  end
  bar="_"; if policy~lower=="kebab" then bar="-"
  big=(policy==policy~upper); state="start"
  do k=1 to n
    u=w~substr(2*k-1,2)~c2d; c=.CilUnicode~category(u)
    select
      when c=0 then do                             /* a capital letter */
        if state=="small" | state=="blank" then out~append("00"x||bar)
        else if state=="big" & k<n then if .CilUnicode~category(w~substr(2*k+1,2)~c2d)=1 then out~append("00"x||bar)
        if \big then u=.CilUnicode~lower(u)
        out~append(u~d2c(2)); state="big"
      end
      when c=1 | c=8 then do                       /* a small letter, a digit */
        if state=="blank" then out~append("00"x||bar)
        if big & c=1 then u=.CilUnicode~upper(u)
        out~append(u~d2c(2)); state="small"
      end
      when c=11 then if state\=="start" then state="blank"
      otherwise out~append(u~d2c(2)); state="start"
    end
  end
  return .CilLetters~narrow(out~string)
::method upper class private
  use arg w,k
  return .CilUnicode~category(w~substr(2*k-1,2)~c2d)=0
/* DateTime in a JSON string: YYYY-MM-DD[Thh:mm[:ss[.f]][Z|+hh:mm]] -> array(year month day hour minute second, 100 ns, kind 0 none 1 Z 2 offset, minutes), or .nil */
::method date class
  use arg t
  if t~length<10 | t~length>42 then return .nil
  if \self~shape(t~left(10),"9999-99-99") then return .nil
  r=.array~of(t~left(4),t~substr(6,2),t~substr(9,2),0,0,0,0,0,0); t=t~substr(11)
  if t=="" then return r
  if \self~shape(t~left(6),"T99:99") then return .nil
  r[4]=t~substr(2,2); r[5]=t~substr(5,2); t=t~substr(7)
  if t~left(1)==":" then do
    if \self~shape(t~left(3),":99") then return .nil
    r[6]=t~substr(2,2); t=t~substr(4)
    if t~left(1)=="." then do
      k=verify(t,"0123456789",,2); if k=0 then k=t~length+1
      if k<3 | k>18 then return .nil
      r[7]=t~substr(2,k-2)~left(7,"0"); t=t~substr(k)
    end
  end
  if t=="" then return r
  if t=="Z" then do; r[8]=1; return r; end
  if self~shape(t,"s99:99") then parse var t sign 2 h ":" m
  else if self~shape(t,"s99") then do; parse var t sign 2 h; m=0; end
  else return .nil
  if h>14 | m>59 | (h=14 & m>0) then return .nil
  r[8]=2; r[9]=h*60+m; if sign=="-" then r[9]=-r[9]
  return r
::method shape class private
  use arg t,like
  if t~length\=like~length then return .false
  do k=1 to like~length
    l=like~subchar(k); c=t~subchar(k)
    select
      when l=="9" then if \datatype(c,"W") then return .false; else nop
      when l=="s" then if pos(c,"+-")=0 then return .false; else nop
      otherwise if c\==l then return .false
    end
  end
  return .true
::requires "CilLetters.cls"
::requires "CilUnicode.cls"
