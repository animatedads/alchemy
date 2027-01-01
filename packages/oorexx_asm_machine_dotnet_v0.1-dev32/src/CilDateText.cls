/* CilDateText.cls - texts of DateTime, DateTimeOffset and TimeSpan, written and read (dev27).
 *
 * Written: every standard and custom format.  Read: Parse for the usual ways to write a date (numbers in the order of the
 * culture, names of months and days, AM and PM, offsets, Z and GMT), ParseExact for every format, and both for TimeSpan.
 * Measured on the .NET runtimes 8.0.34, 9.0.23, 10.0.16 and 11.0.1 with TZ=UTC: tests/assemblies/csharp81.cs and csharp82.cs, and
 * random texts and formats, tests/witness/dates.cs.
 *
 * Nothing here knows the chip.  A failure comes back as an array of one element, the text of the FormatException; or of two,
 * the class of another exception and its text; .nil: not modelled.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::options digits 60

::class CilDateText public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2027-01-01"
::constant BADFORMAT "Input string was not in a correct format."
::constant dayNames "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
::constant monthNames "January February March April May June July August September October November December"

/* ---------- written ---------- */
/* One letter is a standard format -> the custom one it stands for, or "" */
::method expanded class
  use arg format,british,offset=.false
  if british then do; short="dd/MM/yyyy"; long="dddd d MMMM yyyy"; month="d MMMM"; year="MMMM yyyy"; end
  else do; short="MM/dd/yyyy"; long="dddd, dd MMMM yyyy"; month="MMMM dd"; year="yyyy MMMM"; end
  select case format
    when "" then if offset then return short "HH:mm:ss zzz"; else return short "HH:mm:ss"
    when "d" then return short
    when "D" then return long
    when "t" then return "HH:mm"
    when "T" then return "HH:mm:ss"
    when "g" then return short "HH:mm"
    when "G" then return short "HH:mm:ss"
    when "f" then return long "HH:mm"
    when "F" then return long "HH:mm:ss"
    when "s" then return "yyyy'-'MM'-'dd'T'HH':'mm':'ss"
    when "o", "O" then return "yyyy'-'MM'-'dd'T'HH':'mm':'ss'.'fffffffK"
    when "u" then return "yyyy'-'MM'-'dd HH':'mm':'ss'Z'"
    when "U" then if offset then return ""; else return long "HH:mm:ss"
    when "M", "m" then return month
    when "Y", "y" then return year
    when "R", "r" then return "ddd, dd MMM yyyy HH':'mm':'ss 'GMT'"
    otherwise return ""
  end
/* t: ticks; kind: 0 unspecified, 1 UTC, 2 local; offset: of a DateTimeOffset in minutes, or .nil */
::method text class
  use arg t,kind,format="",culture="",offset=.nil
  british=(culture=="en-GB"); given=format; whole=(offset\==.nil)
  if format~length<2 then do
    format=self~expanded(format,british,whole)
    if format=="" then return .array~of(self~BADFORMAT)
    if whole then if wordpos(given,"R r u")>0 then t=t-offset*600000000
  end
  latin=british & \(given=="R" | given=="r")
  p=.CilDate~parts(t); out=""; i=1; n=format~length; alone=0
  do while i<=n
    c=format~subchar(i); k=1
    if i\=alone then if pos(c,"hHmsfFtdMyzg")>0 then do while i+k<=n
      if format~subchar(i+k)\==c then leave
      k=k+1
    end
    select case c
      when "y" then do; v=p[1]; if k<=2 then v=v//100; out=out||v~right(max(k,v~length),"0"); end
      when "M" then select
        when k<=2 then out=out||p[2]~right(max(k,p[2]~length),"0")
        when k=3 then out=out||self~shortMonth(p[2],latin)
        otherwise out=out||self~monthNames~word(p[2])
      end
      when "d" then select
        when k<=2 then out=out||p[3]~right(max(k,p[3]~length),"0")
        when k=3 then out=out||self~dayNames~word(p[8]+1)~left(3)
        otherwise out=out||self~dayNames~word(p[8]+1)
      end
      when "H", "h", "m", "s" then do
        v=p[4]; if c=="m" then v=p[5]; if c=="s" then v=p[6]
        if c=="h" then do; v=v//12; if v=0 then v=12; end
        out=out||v~right(max(min(k,2),v~length),"0")
      end
      when "f", "F" then do
        if k>7 then return .array~of(self~BADFORMAT)
        v=p[7]~right(7,"0")~left(k)
        if c=="F" then do; v=v~strip("T","0"); if v=="" then if out~right(1)=="." then out=out~left(out~length-1); end
        out=out||v
      end
      when "t" then do
        w="AM"; if p[4]>=12 then w="PM"
        if latin then w=w~lower
        out=out||w~left(min(k,2))
      end
      when "g" then if british then out=out"AD"; else out=out"A.D."
      when "z" then do
        m=0; if whole then m=offset
        out=out||self~offsetText(m,k)
      end
      when "K" then select
        when whole then out=out||self~offsetText(offset,3)
        when kind=1 then out=out"Z"
        when kind=2 then out=out"+00:00"
        otherwise nop
      end
      when "'", '"' then do
        r=self~quoted(format,i); if i=alone then r[1]=0
        if r[1]=0 then return .array~of("Cannot find a matching quote character for the character '"c"'.")
        out=out||r[2]; k=r[1]-i
      end
      when "%" then do
        if i=n then return .array~of(self~BADFORMAT)
        if format~subchar(i+1)=="%" then return .array~of(self~BADFORMAT)
        alone=i+1                              /* the next letter, without those like it that follow */
      end
      when "\" then do
        if i=n | i=alone then return .array~of(self~BADFORMAT)
        out=out||format~subchar(i+1); k=2
      end
      otherwise out=out||c
    end
    i=i+k
  end
  return out
::method shortMonth class
  use arg m,latin
  if latin & m=9 then return "Sept"
  return self~monthNames~word(m)~left(3)
::method offsetText class
  use arg minutes,k
  s="+"; if minutes<0 then s="-"
  m=abs(minutes); h=m%60
  if k=1 then return s||h
  if k=2 then return s||h~right(2,"0")
  return s||h~right(2,"0")":"||(m//60)~right(2,"0")
::method quoted class                      /* a quoted text that begins at i -> array(the place behind it or 0, the text) */
  use arg f,i
  q=f~subchar(i); t=""; i=i+1
  do while i<=f~length
    c=f~subchar(i)
    if c==q then return .array~of(i+1,t)
    if c=="\" then do; i=i+1; if i>f~length then return .array~of(0,""); c=f~subchar(i); end
    t=t||c; i=i+1
  end
  return .array~of(0,"")
/* TimeSpan */
::method span class
  use arg t,format="",culture=""
  minus=(t<0); a=abs(t); second=10000000
  d=a%(86400*second); h=(a%(3600*second))//24; m=(a%(60*second))//60; s=(a%second)//60; f=a//second
  if format~length<2 then do
    if format=="" then format="c"
    sign=""; if minus then sign="-"
    select
      when pos(format,"ctT")>0 then do
        out=h~right(2,"0")":"m~right(2,"0")":"s~right(2,"0")
        if d>0 then out=d"."out
        if f>0 then out=out"."f~right(7,"0")
      end
      when format=="g" then do
        out=h":"m~right(2,"0")":"s~right(2,"0")
        if d>0 then out=d":"out
        if f>0 then out=out"."f~right(7,"0")~strip("T","0")
      end
      when format=="G" then out=d":"h~right(2,"0")":"m~right(2,"0")":"s~right(2,"0")"."f~right(7,"0")
      otherwise return .array~of(self~BADFORMAT)
    end
    return sign||out
  end
  out=""; i=1; n=format~length; alone=0
  do while i<=n
    c=format~subchar(i); k=1
    if i\=alone then if pos(c,"dhmsfF")>0 then do while i+k<=n
      if format~subchar(i+k)\==c then leave
      k=k+1
    end
    select case c
      when "d" then do; if k>8 then return .array~of(self~BADFORMAT); out=out||d~right(max(k,d~length),"0"); end
      when "h", "m", "s" then do
        if k>2 then return .array~of(self~BADFORMAT)
        v=h; if c=="m" then v=m; if c=="s" then v=s
        out=out||v~right(max(k,v~length),"0")
      end
      when "f", "F" then do
        if k>7 then return .array~of(self~BADFORMAT)
        v=f~right(7,"0")~left(k); if c=="F" then v=v~strip("T","0")
        out=out||v
      end
      when "'", '"' then do
        r=self~quoted(format,i); if i=alone then r[1]=0
        if r[1]=0 then return .array~of("Cannot find a matching quote character for the character '"c"'.")
        out=out||r[2]; k=r[1]-i
      end
      when "%" then do
        if i=n then return .array~of(self~BADFORMAT)
        if format~subchar(i+1)=="%" then return .array~of(self~BADFORMAT)
        alone=i+1
      end
      when "\" then do
        if i=n | i=alone then return .array~of(self~BADFORMAT)
        out=out||format~subchar(i+1); k=2
      end
      otherwise return .array~of(self~BADFORMAT)
    end
    i=i+k
  end
  return out

/* ---------- read ---------- */
::method noDate class
  use arg text
  return .array~of("String '"text"' was not recognized as a valid DateTime.")
::method noSuchDate class
  use arg text
  return .array~of("The DateTime represented by the string '"text"' is not supported in calendar 'System.Globalization.GregorianCalendar'.")
/* What was read -> array(ticks as written, offset in minutes or "" when none was written, "Z" when it was written as UTC).
   today: ticks; a text without a date means that day, one without a year that year; .nil: not known, so not modelled. */
::method parse class
  use arg text,culture="",today=.nil,runtime=8
  british=(culture=="en-GB")
  t=text; n=t~length; i=1; bad=self~noDate(text)
  nums=.array~new; lens=.array~new; month=0; named=0; dow=-1; time=.false; h=0; mi=0; s=0; frac=0; mark=""; offset=""; zulu=""; last=""; iso=.false; early=0
  white="090A0B0C0D20"x
  do while i<=n
    c=t~subchar(i)
    select
      when white~pos(c)>0 then i=i+1
      when datatype(c,"W") then do
        e=t~verify("0123456789","N",i); if e=0 then e=n+1
        v=t~substr(i,e-i); after=t~substr(e,1)
        if v~length>8 then return bad
        if after==":" then do                  /* a time */
          r=self~timeAt(t,i); if r==.nil then return .nil
          if time | offset\=="" | last=="mark" then return bad
          parse var r h mi s frac i
          time=.true; last="time"; early=nums~items; iterate
        end
        x=t~substr(e,4)~upper~strip("L"," ")~left(3); if pos(x~left(2),"AM PM")>0 & x~left(1)\==" " & x~left(2)\=="M " & \datatype(x~right(1),"U") then do      /* 3pm */
          if time | v~length>2 then return bad
          h=v; time=.true; last="time"; i=e; iterate
        end
        if offset\=="" then return bad
        if datatype(after,"M") then if pos(after~lower,"tzap")=0 then if self~monthOf(t~substr(e,3)~lower)>0 then return .nil
        if (month=0 & nums~items=3) | (month>0 & nums~items=2) then if e<=n then return .nil
        if time & early>0 then return .nil       /* a number behind the time of a date */
        nums~append(v); lens~append(e-i); last="number"
        i=e
        full=(month=0 & nums~items=3) | (month>0 & nums~items=2)      /* then a - begins an offset */
        if time & datatype(after,"M") & last=="number" then if nums~items>1 then return .nil
        if full & after=="-" & datatype(t~substr(i+1,1),"W") then nop
        else if i<=n then if pos(after,"/-.")>0 then do
          if t~substr(i+1)~strip=="" then return .nil
          x=t~subchar(i+1)
          if pos(x,"/-.,")>0 then return .nil
          if \datatype(x,"W") & \datatype(x,"M") & x\==" " then return bad
          i=i+1; last="mark"
        end
      end
      when datatype(c,"M") then do
        e=t~verify(xrange("A","Z")xrange("a","z"),"N",i); if e=0 then e=n+1
        w=t~substr(i,e-i)~lower
        m=self~monthOf(w,british)
        select
          when m>0 then do
            if month>0 then return bad
            if nums~items=2 then if lens[1]<3 then return .nil
            month=m; named=nums~items; last="month"
            if e<=n then if pos(t~subchar(e),"-/.")>0 then do; e=e+1; if verify(t~substr(e,1),"0123456789")>0 then last="mark"; end
          end
          when self~dayOf(w)>=0 then do; if dow>=0 then return bad; dow=self~dayOf(w); last="day"; end
          when w=="am" | w=="pm" then do
            if \time | mark\=="" | offset\=="" then return bad
            mark=w~left(1)~upper; last="am"
          end
          when w=="t" & nums~items=3 & month=0 & last=="number" & time=0 then do      /* ISO 8601: two digits each, then an offset or Z */
            if lens[2]>2 then return .nil
            if lens[1]<3 then return bad
            r=self~isoAt(t,i+1); if r==.nil then if t~pos(" ",i)>0 then return .nil; else return bad
            parse var r h mi s frac offset zulu; if offset=="-" then offset=""
            if offset\=="" then if abs(offset)>840 then return .array~of("The time zone offset of string '"text"' must be within plus or minus 14 hours.")
            time=.true; iso=.true; i=n+1; last="zone"; iterate
          end
          when w~left(1)=="t" & last=="number" & datatype(t~substr(i+1,1),"W") then return bad
          when w=="z" | w=="gmt" then do
            if offset\=="" then return bad
            offset=0; zulu="Z"; last="zone"
          end
          when \self~strange(w,british) then return .nil
          otherwise                            /* a date in front of it that is none is told first */
            if mark\=="" | offset\=="" then return .nil
            if (month=0 & nums~items=3) | (month>0 & nums~items>1) | time then do
              r=self~parse(t~left(i-1)~strip("T",white),culture,today,runtime)
              if r==.nil then return .nil
              if nums~items+(month>0)>3 then return .nil
              if r~items=1 then if r[1]~left(8)=="String '" & r[1]~pos("because")=0 then return bad
            end
            return .array~of("The string '"text"' was not recognized as a valid DateTime. There is an unknown word starting at index '"cilUtf16Length(t~left(i-1))"'.")
        end
        i=e
      end
      when (c=="+" | c=="-") & (time | (month=0 & nums~items=3) | (month>0 & nums~items=2)) & offset=="" & datatype(t~substr(i+1,1),"W") then do      /* an offset */
        begin=i; r=self~offsetAt(t,i+1,0); if r==.nil then return bad
        parse var r offset i
        if \time then if offset>840 | i<=n | white~pos(t~substr(begin-1,1))>0 then return .nil
        if offset>840 & i<=n then return .nil
        if offset>840 then do
          r=self~parse(t~left(begin-1),culture,today,runtime); if r==.nil then return .nil
          if r~items=1 then if r[1]~pos("because")>0 then return .nil; else return bad
          return .array~of("The time zone offset of string '"text"' must be within plus or minus 14 hours.")
        end
        if c=="-" then offset=-offset
        last="zone"
      end
      when c=="," then do
        if last=="mark" | t~substr(i-1,1)=="-" then return .nil
        if last=="" | last=="comma" | i=n then return bad
        last="comma"; i=i+1
      end
      when verify(c,xrange("00"x,"7F"x))>0 then return .nil
      when pos(c,"/-.")>0 & last=="number" & \time & datatype(t~substr(i+1,1),"A") then do; if datatype(t~substr(i+1,1),"W") then return .nil; i=i+1; last="mark"; end
      when c==":" then return .nil
      when (last=="mark" | (last=="" & \(c=="-" & verify(t~substr(2),"0123456789")=0))) & pos(c,"/-.")>0 then return .nil
      when c=="-" & i=1 & verify(t~substr(2),"0123456789")=0 then return bad
      when pos(c,"-+")>0 & \time then return .nil
      when pos(c,"/-.:()")>0 then return bad
      otherwise return .nil
    end
  end
  if last=="mark" then return bad
  /* which number is what */
  y=""; d=""; k=nums~items; there=k+(month>0)
  if time & k+(month>0)=2 then do              /* two parts and a time: .NET takes none that was tried */
    if k=1 then if lens[1]<3 then return .nil
    if early=0 then return .nil
    return bad
  end
  select
    when month>0 then select
      when k=2 then do
        if lens[1]<3 & nums[1]>31 then return .nil
        if lens[1]>=3 then do; if lens[2]>=3 then return bad; y=nums[1]; d=nums[2]; end
        else do; d=nums[1]; y=nums[2]; end
        if lens[1]<3 & lens[2]<3 then if named\=1 then if named=0 then nop; else return .nil
      end
      when k=1 then do
        d=nums[1]; most=31
        if lens[1]>=3 then do; y=d; d=1; end
        /* beside a month a short number is a day only in the order of the culture, 2 May in en-GB and May 2 in the other; else it
           is a year: "2 May" is May 2002 (measured) */
        else if british\=(named>0) then do; y=d; d=1; end
        else if d>most then return bad
      end
      when k=0 then if time then return .nil; else return bad
      otherwise return bad
    end
    when k=3 then select
      when lens[1]>=3 then do; if lens[2]>=3 | lens[3]>=3 then return bad; y=nums[1]; month=nums[2]; d=nums[3]; end
      when lens[2]>=3 then return .nil
      otherwise
        y=nums[3]
        if british then do; d=nums[1]; month=nums[2]; end
        else do; month=nums[1]; d=nums[2]; end
    end
    when k=2 then select
      when lens[1]>=3 & lens[2]<3 then do; y=nums[1]; month=nums[2]; d=1; end
      when lens[2]>=3 & lens[1]<3 then do; y=nums[2]; month=nums[1]; d=1; end
      when lens[1]>=3 then return bad
      when british then do; d=nums[1]; month=nums[2]; end
      otherwise month=nums[1]; d=nums[2]
    end
    when k=1 then if time then return .nil; else return bad
    when k=0 then do
      if \time then return bad
      if today==.nil then return .nil
      day=today%864000000000
      d="today"
    end
    otherwise return bad
  end
  if d\=="today" then do
    if y=="" then do; if today==.nil then return .nil; y=.CilDate~parts(today)[1]; end
    else if y~length<3 then do; y=y; if y<50 then y=2000+y; else y=1900+y; end
    day=.CilDate~days(y,month,d)
    if day=="" & named>0 & k=2 then if lens[1]<3 & lens[2]<3 then return .nil
    if day=="" then if iso then return self~noSuchDate(text); else return bad
  end
  if zulu=="Z" & \time & there=2 then return bad
  next=0
  if time then do
    if mark\=="" then do
      if h>23 then return bad
      if mark=="A" then do; if h>12 then return bad; if h=12 then h=0; end
      else if h<12 then h=h+12
    end
    if h=24 & runtime>=11 then if mi=0 & s=0 & frac=0 then do; h=0; next=1; end; else return bad
    if h>23 | mi>59 | s>59 then return self~noSuchDate(text)
  end
  if dow>=0 then if (day+1)//7\=dow then return .array~of("String '"text"' was not recognized as a valid DateTime because the day of week was incorrect.")
  r=(day+next)*864000000000+((h*60+mi)*60+s)*10000000+frac
  if r>.CilDate~last then return .nil
  return .array~of(r,offset,zulu)
::method strange class                     /* a word of letters that no date has in it */
  use arg w,british=.false
  if wordpos(w~left(3),"jan feb mar apr may jun jul aug sep oct nov dec mon tue wed thu fri sat sun")>0 then do
    if self~monthOf(w,british)>0 | self~dayOf(w)>=0 then return .false
    return .true
  end
  return wordpos(w,"am pm t z gmt")=0
::method monthOf class
  use arg w,british=.false
  do k=1 to 12
    m=self~monthNames~word(k)~lower
    if w==m | w==m~left(3) then return k
  end
  if british & w=="sept" then return 9
  return 0
::method dayOf class
  use arg w
  do k=0 to 6; d=self~dayNames~word(k+1)~lower; if w==d | w==d~left(3) then return k; end
  return -1
::method timeAt class                      /* h:m, h:m:s, h:m:s.f -> "h m s f i", or .nil */
  use arg t,i
  n=t~length; v=.array~new; frac=0
  do j=1 to 3
    e=t~verify("0123456789","N",i); if e=0 then e=n+1
    if e=i | e-i>2 then return .nil
    v[j]=cilPlainNumber(t~substr(i,e-i)); i=e
    if j=3 then leave
    if t~substr(i,1)\==":" then leave
    i=i+1
  end
  if v~items=3 then if pos(t~substr(i,1),".,")>0 & t~substr(i,1)\=="" then if datatype(t~substr(i+1,1),"W") then do
    e=t~verify("0123456789","N",i+1); if e=0 then e=n+1
    f=t~substr(i+1,e-i-1); frac=self~fraction(f); i=e
  end
  else if t~substr(i,1)=="." & t~verify("0123456789.:/-","M",i+1)=0 then i=i+1      /* 15:04:05. */
  if v~items=2 then do; if t~substr(i,1)=="." then return .nil; v[3]=0; end
  return v[1] v[2] v[3] frac i
::method isoAt class                       /* hh:mm[:ss[.f]] [zone] and the end -> "h mi s frac offset zulu", or .nil */
  use arg t,i
  blank="090A0B0C0D20"x; v=.array~of(0,0,0); frac=0; offset="-"; zulu=""
  t=t~substr(i)~strip("L",blank)
  do j=1 to 3
    if t~length<2 | verify(t~left(2),"0123456789")>0 then return .nil
    v[j]=cilPlainNumber(t~left(2)); t=t~substr(3)
    if j=3 then leave
    if t~left(1)\==":" then do; if j=1 then return .nil; leave; end
    t=t~substr(2)
  end
  if j=3 then if t~left(1)=="." | t~left(1)=="," then do
    e=verify(t,"0123456789",,2); if e=0 then e=t~length+1
    if e=2 then return .nil
    frac=self~fraction(t~substr(2,e-2)); t=t~substr(e)
  end
  t=t~strip("L",blank)
  if t~left(1)=="+" | t~left(1)=="-" then do
    r=self~offsetAt(t,2,0); if r==.nil then return .nil
    parse var r offset e; if t~left(1)=="-" then offset=-offset
    t=t~substr(e)
  end
  else if t~left(1)~upper=="Z" then do; offset=0; zulu="Z"; t=t~substr(2); end
  if t~strip("B",blank)\=="" then return .nil
  return v[1] v[2] v[3] frac offset zulu
::method fraction class                    /* digits behind the point -> ticks, rounded */
  use arg f
  if f~length<=7 then return cilPlainNumber(f~left(7,"0"))
  return (f~left(7)||"."||f~substr(8))~format(,0)~strip
::method offsetAt class                    /* hh, hh:mm, hhmm, h -> "minutes i", or .nil.  form: 0 any, 1 %z, 2 zz, 3 zzz */
  use arg t,i,form
  n=t~length; e=t~verify("0123456789","N",i); if e=0 then e=n+1
  k=e-i
  if k=0 then return .nil
  select
    when form=0 & (k=3 | k=4) then do
      h=t~substr(i,k-2); m=t~substr(i+k-2,2); if m>59 then return .nil
      return h*60+m e
    end
    when form=1 then k=min(k,2)
    when form=2 then do; if k<2 then return .nil; k=2; end
    when form=3 then k=min(k,2)
    when k>2 then return .nil
    otherwise nop
  end
  h=t~substr(i,k); i=i+k
  if form=1 | form=2 then return h*60 i
  if t~substr(i,1)==":" & datatype(t~substr(i+1,2),"W") & t~substr(i+1,2)~length=2 & verify(t~substr(i+1,2),"0123456789")=0 then do
    m=t~substr(i+1,2); if m>59 then return .nil
    return h*60+m i+3
  end
  if form=3 then do                            /* zzz reads hhmm as well */
    if verify(t~substr(i,2),"0123456789")=0 then do; m=t~substr(i,2); if m>59 then return .nil; return h*60+m i+2; end
    return .nil
  end
  return h*60 i
/* ---- ParseExact ----  -> as parse; white: 1 before, 2 behind, 4 inside */
::method exact class
  use arg text,format,culture="",today=.nil,white=0,runtime=8
  british=(culture=="en-GB"); bad=self~noDate(text); t=text
  if format=="" then return .array~of("Format specifier '' was invalid.")
  given=""
  if format~length=1 then do
    given=format; if format=="R" | format=="r" then british=.false
    format=self~expanded(format,british); if format=="" then return .array~of("FORMAT",self~BADFORMAT)
    if given=="U" then return .nil
  end
  if t=="" then return bad
  if white%4//2=1 then if format~pos("%")>0 | format~pos("'")>0 | format~pos('"')>0 then return .nil
  blank="090A0B0C0D20"x
  if white//2=1 then t=t~strip("L",blank)
  if white%2//2=1 then t=t~strip("T",blank)
  i=1; n=format~length; p=1; has=.directory~new; two=.false; offset=""; zulu=""; dow=-1; twelve=.false
  do while i<=n
    c=format~subchar(i); k=1
    if pos(c,"hHmsfFtdMyzg")>0 then do while i+k<=n
      if format~subchar(i+k)\==c then leave
      k=k+1
    end
    if white%4//2=1 then do while p<=t~length; if blank~pos(t~subchar(p))=0 then leave; p=p+1; end
    select case c
      when "y" then do
        v=self~digitsAt(t,p,k); if v=="" then return bad
        p=p+v~length; if k<=2 then two=.true
        if \self~same(has,"y",v) then return self~twice(c)
      end
      when "M" then do
        if k<=2 then do; v=self~digitsAt(t,p,k); if v=="" then return bad; p=p+v~length; end
        else do
          v=0
          do m=1 to 12
            w=self~monthNames~word(m); if k=3 then w=self~shortMonth(m,british)
            if t~substr(p,w~length)~caselessEquals(w) then do; v=m; p=p+w~length; leave; end
          end
          if v=0 then return bad
        end
        if \self~same(has,"M",v) then return self~twice(c)
      end
      when "d" then do
        if k<=2 then do
          v=self~digitsAt(t,p,k); if v=="" then return bad
          p=p+v~length; if \self~same(has,"d",v) then return self~twice(c)
        end
        else do
          v=-1
          do m=0 to 6
            w=self~dayNames~word(m+1); if k=3 then w=w~left(3)
            if t~substr(p,w~length)~caselessEquals(w) then do; v=m; p=p+w~length; leave; end
          end
          if v<0 then return bad
          if dow>=0 & dow\=v then return self~twice(c)
          dow=v
        end
      end
      when "h", "H", "m", "s" then do
        v=self~digitsAt(t,p,min(k,2)); if v=="" then return bad
        p=p+v~length; key=c~lower; if c=="m" then key="i"
        if c=="h" then twelve=.true
        if \self~same(has,key,v) then return self~twice(c)
      end
      when "f", "F" then do
        if k>7 then return bad
        e=t~verify("0123456789","N",p); if e=0 then e=t~length+1
        e=max(p,min(e,p+k)); v=t~substr(p,e-p)
        if c=="f" & v~length\=k then return bad
        p=e; v=self~fraction(v)
        if \self~same(has,"f",v) then return self~twice(c)
      end
      when "t" then do
        w=t~substr(p,min(k,2)); x="AP"; if british then x="ap"
        if k=1 then do; if pos(w,x)=0 | w=="" then return bad; w=w"M"; end
        w=w~upper
        if w\=="AM" & w\=="PM" then return bad
        p=p+min(k,2); if \self~same(has,"t",w~left(1)) then return self~twice(c)
      end
      when "g" then return .nil
      when "z", "K" then do
        x=t~substr(p,1)
        if c=="K" & (x=="Z" | x=="z") then do; if offset\=="" then return .nil; offset=0; zulu="Z"; p=p+1; end
        else if c=="K" & x\=="+" & x\=="-" then nop
        else do
          if x\=="+" & x\=="-" then return bad
          if offset\=="" then return .nil
          form=min(k,3); if c=="K" then form=3
          r=self~offsetAt(t,p+1,form); if r==.nil then return bad
          parse var r v p
          if given=="o" | given=="O" then if c=="K" then if t~substr(p-3,1)\==":" then return bad
          if v>840 then if i+k<=n | dow>=0 then return .nil
          if v>840 then return .array~of("The time zone offset of string '"text"' must be within plus or minus 14 hours.")
          if x=="-" then v=-v
          if offset\=="" then if offset\=v then return self~twice(c)
          offset=v
        end
      end
      when "'", '"' then do
        r=self~quoted(format,i); if r[1]=0 then return .nil
        if p+r[2]~length-1>t~length | t~substr(p,r[2]~length)\==r[2] then return bad
        p=p+r[2]~length; k=r[1]-i
      end
      when "%" then if i=n then return self~badSpecifier(format); else if format~subchar(i+1)=="%" then return self~badSpecifier(format)
      when "\" then do
        if i=n then return self~badSpecifier(format)
        if p>t~length | t~substr(p,1)\==format~subchar(i+1) then return bad
        p=p+1; k=2
      end
      when " " then do                         /* with AllowInnerWhite it may be any space, or none */
        if white%4//2=0 then do; if t~substr(p,1)\==" " | p>t~length then return bad; p=p+1; end
      end
      when "." then do
        if p<=t~length & t~substr(p,1)=="." then p=p+1
        else if i<n & format~substr(i+1,1)=="F" then do; do while format~substr(i+k,1)=="F"; k=k+1; end; if k=2 & runtime<11 then return bad; end
        else return bad
      end
      otherwise
        if p>t~length | t~substr(p,1)\==c then return bad
        p=p+1
    end
    i=i+k
  end
  if white%4//2=1 then do while p<=t~length; if blank~pos(t~subchar(p))=0 then leave; p=p+1; end
  if p<=t~length then return bad
  /* the parts together */
  h=self~part(has,"h",0); mi=self~part(has,"i",0); s=self~part(has,"s",0); frac=self~part(has,"f",0); mark=has["t"]
  if twelve then do
    if mark==.nil then mark="A"
    if h>12 then return bad
    if mark=="A" then do; if h=12 then h=0; end
    else if h<12 then h=h+12
  end
  else if mark\==.nil then if (mark=="A" & h>=12) | (mark=="P" & h<12) then return bad
  y=has["y"]; m=has["M"]; d=has["d"]
  if y==.nil then do
    if today==.nil then return .nil
    now=.CilDate~parts(today); y=now[1]
    if m==.nil & d==.nil then do; m=now[2]; d=now[3]; end
  end
  else if two then if y<50 then y=2000+y; else if y<100 then y=1900+y
  if m==.nil then m=1
  if d==.nil then d=1
  next=0
  if h=24 & mi=0 & s=0 & frac=0 & runtime>=11 then do; h=0; next=1; end
  day=.CilDate~days(y,m,d)
  if day=="" | h>23 | mi>59 | s>59 then return self~noSuchDate(text)
  if dow>=0 then if (day+1)//7\=dow then return .array~of("String '"text"' was not recognized as a valid DateTime because the day of week was incorrect.")
  r=(day+next)*864000000000+((h*60+mi)*60+s)*10000000+frac
  if r>.CilDate~last then return .nil
  return .array~of(r,offset,zulu)
::method twice class
  use arg c
  return .array~of("DateTime pattern '"c"' appears more than once with different values.")
::method badSpecifier class
  use arg format
  return .array~of("Format specifier '"format"' was invalid.")
/* What was read, by the DateTimeStyles -> array(ticks, kind): 16 AdjustToUniversal, 32 AssumeLocal, 64 AssumeUniversal, 128
   RoundtripKind.  The machine has no time zone: local time is UTC. */
::method styled class
  use arg r,styles=0
  adjust=(styles%16//2=1); t=r[1]; zone=r[2]
  if zone=="" then select
    when styles%32//4=0 then return .array~of(t,0)
    when adjust then return .array~of(t,1)
    otherwise return .array~of(t,2)
  end
  t=t-zone*600000000
  if t<0 | t>.CilDate~last then return .nil
  if adjust then return .array~of(t,1)
  if r[3]=="Z" & styles%128//2=1 then return .array~of(t,1)
  return .array~of(t,2)
::method digitsAt class                    /* one letter: one or two digits; more: exactly as many */
  use arg t,p,k
  most=max(k,2); least=k; if k>1 then most=k
  e=t~verify("0123456789","N",p); if e=0 then e=t~length+1
  if p>t~length then return ""
  m=min(e-p,most); if m<least then return ""
  return t~substr(p,m)
::method same class                        /* a part that is there twice must be the same */
  use arg has,key,v
  if datatype(v,"W") then v=cilPlainNumber(v)
  if has[key]\==.nil then return has[key]=v
  has[key]=v; return .true
::method part class
  use arg has,key,zero
  if has[key]==.nil then return zero
  return has[key]
/* TimeSpan.Parse -> ticks, or an array: a FormatException, or OverflowException and its text */
::method spanRead class
  use arg text,take="*"                        /* take: the orders of marks that a standard format allows; no mark is days alone */
  t=text~strip("B","090A0B0C0D20"x)
  bad=.array~of("String '"text"' was not recognized as a valid TimeSpan.")
  over=.array~of("System.OverflowException","The TimeSpan string '"text"' could not be parsed because at least one of the numeric components is out of range or contains too many digits.")
  minus=(t~left(1)=="-"); if minus then t=t~substr(2)
  if t=="" | verify(t,"0123456789:.")>0 then return bad
  /* numbers and the marks between them */
  a=.array~new; marks=""
  do while .true
    e=t~verify("0123456789"); if e=0 then e=t~length+1
    if e=1 then if text~pos("::")>0 | text~pos(":.")>0 then return .nil; else return bad
    a~append(t~left(e-1)); t=t~substr(e)
    if t=="" then leave
    marks=marks||t~left(1); t=t~substr(2)
  end
  d=0; h=0; m=0; s=0; f=""
  if take\=="*" then if marks=="" then do; if take==":::." then return bad; end; else if wordpos(marks,take)=0 then do
    do x over a; if x~length>2 then return .nil; end      /* which error .NET tells was not laid down */
    return bad
  end
  if take~pos(".:")>0 & marks~right(1)=="." then if a~lastItem~length>7 then return bad
  select case marks
    when "" then d=a[1]
    when ":" then do; h=a[1]; m=a[2]; end
    when "::" then if a[1]>23 & take\==": :: .: ::. .:: .::." then do; d=a[1]; h=a[2]; m=a[3]; end      /* 114:08:51 is 114 days and 8:51 */
    else do; h=a[1]; m=a[2]; s=a[3]; end
    when ".:" then do; d=a[1]; h=a[2]; m=a[3]; end
    when "::." then do; h=a[1]; m=a[2]; s=a[3]; f=a[4]; end
    when ".::", ":::" then do; d=a[1]; h=a[2]; m=a[3]; s=a[4]; end
    when ".::.", ":::." then do; d=a[1]; h=a[2]; m=a[3]; s=a[4]; f=a[5]; end
    otherwise return bad
  end
  return self~spanOf(minus,d,h,m,s,f,over)
::method spanOf class
  use arg minus,d,h,m,s,f,over
  if f~length>7 then do                        /* digits after zeros are rounded; without a zero in front they are too many */
    if f=0 then f=0
    else if f~left(1)\=="0" then return over
    else f=self~fraction(f)~right(7,"0")
  end
  f=f~left(7,"0")
  if d>10675199 | h>23 | m>59 | s>59 then return over
  t=(((d*24+h)*60+m)*60+s)*10000000+f
  if minus then t=-t
  if t>9223372036854775807 | t< -9223372036854775808 then return over
  return t
/* TimeSpan.ParseExact, a custom format */
::method spanExact class
  use arg text,format
  bad=.array~of(self~BADFORMAT)
  if format~length<2 then return self~spanStandard(text,format)
  if text=="" then if verify(format,"F")=0 & format~length<8 then return 0; else return bad
  t=text; i=1; p=1; n=format~length; d=0; h=0; m=0; s=0; f=""; seen=""
  do while i<=n
    c=format~subchar(i); k=1
    if pos(c,"dhmsfF")>0 then do while i+k<=n; if format~subchar(i+k)\==c then leave; k=k+1; end
    if pos(c,"dhmsfF")>0 then do; x=c; if c=="F" then x="f"; if seen~pos(x)>0 then return bad; seen=seen||x; end
    select case c
      when "d", "h", "m", "s" then do
        if k>2 & c\=="d" | k>8 then return bad
        if c=="d" & k=1 then do
          e=t~verify("0123456789","N",p); if e=0 then e=t~length+1
          v=t~substr(p,max(0,min(e-p,8)))
        end
        else v=self~digitsAt(t,p,k)
        if v=="" then return bad
        p=p+v~length; call value c,v
      end
      when "f", "F" then do
        if k>7 then return bad
        e=t~verify("0123456789","N",p); if e=0 then e=t~length+1
        e=max(p,min(e,p+k)); f=t~substr(p,e-p); if c=="f" & f~length\=k then return bad
        if e=p & p=1 then p=2; else p=e        /* without a digit at the very start .NET loses a character */
      end
      when "'", '"' then do
        r=self~quoted(format,i); if r[1]=0 then return bad
        if p+r[2]~length-1>t~length | t~substr(p,r[2]~length)\==r[2] then return bad
        p=p+r[2]~length; k=r[1]-i
      end
      when "%" then if i=n then return bad; else if format~subchar(i+1)=="%" then return bad
      when "\" then do
        if i=n then return bad
        if p>t~length | t~substr(p,1)\==format~subchar(i+1) then return bad
        p=p+1; k=2
      end
      otherwise return bad
    end
    i=i+k
  end
  if p<=t~length then return .array~of("String '"text"' was not recognized as a valid TimeSpan.")
  return self~spanOf(.false,d,h,m,s,f,.array~of("System.OverflowException","The TimeSpan string '"text"' could not be parsed because at least one of the numeric components is out of range or contains too many digits."))
::method spanStandard class                /* ParseExact with c, t, T, g, G */
  use arg text,format
  if format=="" | pos(format,"ctTgG")=0 then return .array~of("Format specifier '"format"' was invalid.")
  select case format
    when "g" then take=": :: ::. ::: :::."
    when "G" then take=":::."
    otherwise take=": :: .: ::. .:: .::."
  end
  return self~spanRead(text,take)

/* The arithmetic of dates.  Nothing here knows the chip.  "" from a method means: there is no such date. */
::class CilDate public
::constant module_version "0.1-dev28"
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
/* The texts are in CilDateText.cls (dev27): written for every format, .nil for one that .NET refuses. */
::method text class
  use arg t,kind,format="",culture=""
  r=.CilDateText~text(t,kind,format,culture)
  if r~isA(.array) then return .nil
  return r
::method spanText class
  use arg t
  return .CilDateText~span(t)
/* Text -> ticks as DateTime.Parse reads it; "" when it is no date; .nil when it is not modelled */
::method parse class
  use arg text,culture="",today=.nil
  r=.CilDateText~parse(text,culture,today)
  if r==.nil then return .nil
  if r~items<3 then return ""
  r=.CilDateText~styled(r); if r==.nil then return .nil
  return r[1]
/* digits without the zeros in front */
::routine cilPlainNumber
  use arg d
  d=d~strip("L","0"); if d=="" then return 0
  return d
