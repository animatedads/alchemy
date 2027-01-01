/* CilFormat.cls - oorexx_asm_machine_dotnet v0.1-dev26
 *
 * The formats of numbers: the standard ones C D E F G N P R X B with a number of digits, and the custom ones ("#,##0.00;(0)").
 * A number is a sign, its digits without zeros in front, and a scale: 0.digits * 10**scale.  Integers and decimals have all their
 * digits.  A float has its exact digits, rounded to what the format asks for (a tie to the even one); a custom format takes
 * 15 digits of a double and 7 of a float first, as the runtime does.  Measured: tests/assemblies/csharp67.cs and csharp68.cs, and
 * random numbers and formats against .NET (tests/witness/formats.cs).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilFloat.cls"
::options digits 20

::class CilFormat public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2027-01-01"
/* -> the text; "INVALID": .NET throws a FormatException.  kind: W a whole number, D a decimal, F a float.  plain: the text
   without a format.  bytes: of a whole number (for X and B) or of a float.  value: the bits of a float. */
::method text class
  use arg kind,plain,bytes,value,format,culture="",runtime=8
  numeric digits 20
  if kind=="F" then do
    parts=cilFloatParts(value,bytes)
    if parts[1]=="N" then return "NaN"
    if parts[1]=="I" then do; far="Infinity"; if culture=="en-GB" then far="∞"; if parts[2] then return "-"far; return far; end
  end
  letter=format~left(1); upper=letter~upper; count=format~substr(2)
  if \datatype(letter,"L") & \datatype(letter,"U") then upper=""
  if upper\=="" & count\=="" then if verify(count,"0123456789")>0 then upper=""
  if upper=="" then return self~custom(kind,plain,bytes,value,format,runtime)
  if count\=="" then do; count=count~strip("L","0"); if count=="" then count=0; end
  if count~length>9 then return "INVALID"
  select
    when upper=="D" & kind=="W" then do
      parse value self~apart(plain) with sign +1 d; sign=sign~strip
      if count\=="" then if d~length<count then d=copies("0",count-d~length)d
      return sign||d
    end
    when (upper=="X" | upper=="B") & kind=="W" then do
      numeric digits 40
      x=plain; if x<0 then x=x+256**bytes
      h=x~d2x; if upper=="B" then h=h~x2b~strip("L","0")
      if h=="" then h="0"
      if letter=="x" then h=h~lower
      if count\=="" then if h~length<count then h=copies("0",count-h~length)h
      return h
    end
    when upper=="R" then do; upper="G"; if kind=="F" then count=""; end
    when upper=="X" & kind=="F" then return "HEXFLOAT"
    when wordpos(upper,"C E F G N P")=0 then return "INVALID"
    otherwise nop
  end
  if upper=="G" then do
    if count\=="" then if count=0 & kind=="D" then count=29
    if count=="" then count=0
    if count=0 then if letter==letter~upper then return plain; else return plain~lower
    if kind=="F" then n=self~float(value,bytes,count,.true); else n=self~round(self~number(plain),count)
    return self~general(n,count,letter,kind)
  end
  if count=="" then do; count=2; if upper=="E" then count=6; else if culture=="en-GB" & upper\=="C" then count=3; end
  more=count; if upper=="P" then more=count+2
  if upper=="E" then do
    if kind=="F" then n=self~float(value,bytes,count+1,.true); else n=self~round(self~number(plain),count+1)
    d=n[2]; e=n[3]-1; if d=="" then e=0
    d=d~left(count+1,"0"); t=d~left(1); if count>0 then t=t"."d~substr(2)
    return self~signOf(n,kind)||t||letter||self~exponent(e,3,.true)
  end
  if kind=="F" then n=self~float(value,bytes,more,.false)
  else do; n=self~number(plain); n=self~round(n,n[3]+more); end
  if upper=="P" & n[2]\=="" then n[3]=n[3]+2
  t=self~fixed(n,count,upper\=="F"); sign=self~signOf(n,kind)
  british=(culture=="en-GB")
  select
    when upper=="P" then if british then return sign||t"%"; else return sign||t "%"
    when upper=="C" then do
      if british then return sign"£"t
      if sign=="" then return "¤"t
      return "(¤"t")"
    end
    otherwise return sign||t
  end
::method given class                       /* the text, or the exception of a format that .NET does not take (dev26) */
  use arg env,o,t,format,value="",bytes=8
  if t=="HEXFLOAT" then if env~cpu~program~runtime<11 then t="INVALID"; else t=self~hexadecimal(value,bytes,format)
  if t=="INVALID" then env~cpu~throw("System.FormatException",'the format "'format'"',"Format specifier was invalid.")
  return t
/* .NET 11 writes a float in hexadecimal: -0x1.4p+1 */
::method hexadecimal class
  use arg value,bytes,format
  numeric digits 20
  x=cilFloatParts(value,bytes); letter=format~left(1); count=format~substr(2)
  sign=""; if x[2] then sign="-"
  if x[1]=="Z" then do; lead=0; rest=""; e=0; end
  else do
    bits=53; if bytes=4 then bits=24
    m=x[3]; e=x[4]+bits-1; do while m<2**(bits-1); m=m*2; e=e-1; end
    rest=(m-2**(bits-1))*(1+(bytes=4)); lead=1
    rest=rest~d2x(13-7*(bytes=4))
  end
  rest=rest~strip("T","0")
  if count\=="" then do
    if rest~length>count then do
      cut=rest~substr(count+1); up=(cut>>"8" | (cut=="8" & (("1"rest~left(count))~right(1)~x2d//2=1)))
      rest=rest~left(count)
      if up then do; w=("1"rest)~x2d+1; w=w~d2x(count+1); lead=w~left(1); rest=w~substr(2)
        if lead=2 & count>0 then do; lead=1; e=e+1; end
      end
    end
    rest=rest~left(count,"0")
  end
  t="0X"lead; if rest\=="" then t=t"."rest
  t=sign||t"P"; if e<0 then t=t||e; else t=t"+"e
  if letter=="x" then t=t~lower
  return t
::method apart class                       /* a sign or a blank in front */
  use arg t
  if t~left(1)=="-" then return t
  return " "t
::method signOf class                      /* a zero that is no float has no sign */
  use arg n,kind
  if n[2]=="" & kind\=="F" then return ""
  return n[1]
::method number class                      /* a plain text -> array(sign, digits, scale) */
  use arg t
  parse value self~apart(t) with sign +1 t; sign=sign~strip
  parse var t w "." f
  d=w||f; s=w~length; z=verify(d,"0")
  if z=0 then return .array~of(sign,"",0)
  return .array~of(sign,d~substr(z)~strip("T","0"),s-z+1)
::method round class                       /* to so many digits, half away from zero */
  use arg n,count
  d=n[2]; s=n[3]
  if count<0 then return .array~of(n[1],"",0)
  if count>=d~length then return n
  up=(d~substr(count+1,1)>=5); d=d~left(count)
  if up then do
    k=count
    do while k>0
      if d~substr(k,1)<9 then leave
      k=k-1
    end
    if k=0 then return .array~of(n[1],"1",s+1)
    return .array~of(n[1],d~left(k-1)||(d~substr(k,1)+1),s)
  end
  d=d~strip("T","0")
  if d=="" then s=0
  return .array~of(n[1],d,s)
/* The digits of a float: count significant ones, or count behind the point; exact, and a tie goes to the even digit. */
::method float class
  use arg value,bytes,count,significant
  x=cilFloatParts(value,bytes); sign=""; if x[2] then sign="-"
  if x[1]=="Z" then return .array~of(sign,"",0)
  numeric digits 1100
  if x[4]>=0 then do; all=x[3]*2**x[4]; point=0; end
  else do; all=x[3]*5**(-x[4]); point=-x[4]; end
  s=all~length-point                         /* 0.all * 10**s */
  keep=count; if \significant then keep=s+count
  if keep<0 then return .array~of(sign,"",0)
  if keep>=all~length then return .array~of(sign,all~strip("T","0"),s)
  head=all~left(keep); if head=="" then head=0
  rest=all~substr(keep+1); half=5||copies("0",rest~length-1)
  if rest>>half | (rest==half & head//2=1) then do
    was=head~length; head=head+1
    if keep=0 then s=s+1; else if head~length>was then s=s+1
  end
  head=head~strip("T","0")
  if head=="" | head=0 then return .array~of(sign,"",0)
  return .array~of(sign,head,s)
::method fixed class
  use arg n,count,groups
  d=n[2]; s=n[3]
  if s>0 then do; whole=d~left(s,"0"); part=d~substr(s+1); end
  else do; whole="0"; part=copies("0",-s)d; if d=="" then part=""; end
  if groups then do; g=""; do while whole~length>3; g=","whole~right(3)g; whole=whole~left(whole~length-3); end; whole=whole||g; end
  if count=0 then return whole
  return whole"."part~left(count,"0")
::method exponent class
  use arg e,least,plus
  t=e~abs; if t~length<least then t=t~right(least,"0")
  if e<0 then return "-"t
  if plus then return "+"t
  return t
::method general class
  use arg n,count,letter,kind
  d=n[2]; s=n[3]; sign=self~signOf(n,kind)
  if d=="" then return sign"0"
  if s>count | s< -3 then do
    t=d~left(1); if d~length>1 then t=t"."d~substr(2)
    e="E"; if letter==letter~lower then e="e"
    return sign||t||e||self~exponent(s-1,2,.true)
  end
  if s>0 then do; t=d~left(s,"0"); rest=d~substr(s+1); end
  else do; t="0"; rest=copies("0",-s)d; end
  if rest\=="" then t=t"."rest
  return sign||t

/* ---- custom formats ---- */
::method section class                     /* where section number which begins (from 1) */
  use arg f,which
  if which=0 then return 1
  k=1
  do while k<=f~length
    c=f~substr(k,1); k=k+1
    select
      when c=="'" | c=='"' then do; e=f~pos(c,k); if e=0 then return 1; k=e+1; end
      when c=="\" then k=k+1
      when c==";" then do
        which=which-1
        if which>0 then iterate
        if k<=f~length & f~substr(k,1)\==";" then return k
        return 1
      end
      otherwise nop
    end
  end
  return 1
::method custom class
  use arg kind,plain,bytes,value,f,runtime
  if kind=="F" then do; n=self~float(value,bytes,15-8*(bytes=4),.true); end
  else n=self~number(plain)
  sign=n[1]; d=n[2]; s=n[3]
  which=0; if d=="" then which=2; else if sign=="-" then which=1
  from=self~section(f,which)
  if d=="" & runtime>=11 then if self~section(f,1)\=1 then sign=""      /* -0.0 with a section for negative numbers */
  do forever
    places=0; point=-1; first=999999; last=0; science=.false; comma=-1; commas=0; groups=.false; shift=0
    k=from
    do while k<=f~length
      c=f~substr(k,1); k=k+1
      if c==";" then leave
      select
        when c=="#" then places=places+1
        when c=="0" then do; if first=999999 then first=places; places=places+1; last=places; end
        when c=="." then if point<0 then point=places
        when c=="," then if places>0 & point<0 then do
          again=.false
          if comma>=0 then do; if comma=places then do; commas=commas+1; again=.true; end; else groups=.true; end
          if \again then do; comma=places; commas=1; end
        end
        when c=="%" then shift=shift+2
        when c=="'" | c=='"' then do; e=f~pos(c,k); if e=0 then k=f~length+1; else k=e+1; end
        when c=="\" then k=k+1
        when c=="E" | c=="e" then do
          x=f~substr(k,1); y=f~substr(k+1,1)
          if x=="0" | ((x=="+" | x=="-") & y=="0") then do
            k=k+1; do while f~substr(k,1)=="0" & k<=f~length; k=k+1; end
            science=.true
          end
        end
        otherwise if f~substr(k-1,3)=="E280B0"x then do; shift=shift+3; k=k+2; end
      end
    end
    if point<0 then point=places
    if comma>=0 then if comma=point then shift=shift-commas*3; else groups=.true
    if d\=="" then do
      s=s+shift
      if science then at=places; else at=s+places-point
      r=self~round(.array~of(sign,d,s),at); d=r[2]; s=r[3]
      if d=="" then do
        other=self~section(f,2)
        if other\=from then do            /* rounded to zero: the section of zero; .NET 11 drops the minus with it */
          from=other; if runtime>=11 then sign=""
          iterate
        end
      end
    end
    else s=0
    leave
  end
  if d=="" then do; s=0; if kind\=="F" then sign=""; end
  if first<point then first=point-first; else first=0
  if last>point then last=point-last; else last=0
  if science then do; pos=point; adjust=0; end
  else do; pos=max(s,point); adjust=s-point; end
  marks=""
  if groups then do; total=pos+min(adjust,0); total=max(total,first); do m=3 by 3 while m<total; marks=marks m; end; end
  out=""; written=.false; cur=1
  if sign=="-" & from=1 & s\=0 then out="-"
  k=from
  do while k<=f~length
    c=f~substr(k,1); k=k+1
    if c==";" then leave
    if adjust>0 then if c=="#" | c=="0" | c=="." then do while adjust>0
      if cur<=d~length then do; out=out||d~substr(cur,1); cur=cur+1; end; else out=out"0"
      if groups & pos>1 then if wordpos(pos-1,marks)>0 then out=out","
      pos=pos-1; adjust=adjust-1
    end
    select
      when c=="#" | c=="0" then do
        x=""
        if adjust<0 then do; adjust=adjust+1; if pos<=first then x="0"; end
        else if cur<=d~length then do; x=d~substr(cur,1); cur=cur+1; end
        else if pos>last then x="0"
        if x\=="" then do
          out=out||x
          if groups & pos>1 then if wordpos(pos-1,marks)>0 then out=out","
        end
        pos=pos-1
      end
      when c=="." then if pos=0 & \written then if last<0 | (point<places & cur<=d~length) then do; out=out"."; written=.true; end
      when c=="%" then out=out"%"
      when c=="," then nop
      when c=="'" | c=='"' then do; e=f~pos(c,k); if e=0 then e=f~length+1; out=out||f~substr(k,e-k); k=e+1; end
      when c=="\" then do; if k<=f~length then out=out||f~substr(k,1); k=k+1; end
      when c=="E" | c=="e" then do
        if science then do
          least=0; plus=.false; x=f~substr(k,1); y=f~substr(k+1,1)
          select
            when x=="0" then least=1
            when x=="+" & y=="0" then plus=.true
            when x=="-" & y=="0" then nop
            otherwise out=out||c; iterate
          end
          k=k+1
          do while k<=f~length & f~substr(k,1)=="0"; least=least+1; k=k+1; end
          least=min(least,10); e=0; if d\=="" then e=s-point
          out=out||c||self~exponent(e,least,plus); science=.false
        end
        else do
          out=out||c; x=f~substr(k,1)
          if x=="+" | x=="-" then do; out=out||x; k=k+1; end
          do while k<=f~length & f~substr(k,1)=="0"; out=out"0"; k=k+1; end
        end
      end
      otherwise out=out||c
    end
  end
  if sign=="-" & from=1 & s=0 & out\=="" then out="-"out
  return out
