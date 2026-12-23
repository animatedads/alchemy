/* The data items of FETCH and the keys of SEARCH (RFC 3501, 6.4.4 and 6.4.5).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev20. */
::options digits 30
::class ImapFetchItem public
::attribute name get
::attribute label get
::attribute seen get
::method init
  expose name label seen numbers what fields start count
  use strict arg name,label=(name),seen=.false,numbers=.nil,what="",fields=.nil,start="",count=""
::method numbers; expose numbers; return numbers
::method wire
  expose name label numbers what fields start count
  use strict arg message
  select
    when name=="UID" then return "UID" message~uid
    when name=="FLAGS" then return "FLAGS ("||message~flags~toString("L"," ")||")"
    when name=="INTERNALDATE" then return 'INTERNALDATE "'||self~class~internalDate(message)||'"'
    when name=="RFC822.SIZE" then return "RFC822.SIZE" message~size
    when name=="ENVELOPE" then return "ENVELOPE" message~mime~envelope
    when name=="BODYSTRUCTURE" then return "BODYSTRUCTURE" message~mime~structure(.true)
    when name=="BODY" then return "BODY" message~mime~structure(.false)
    otherwise nop
  end
  data=self~section(message)
  if data==.nil then return label "NIL"
  if start\=="" then data=data~substr(start+1,min(count,max(0,data~length-start)))
  return label "{"||data~length||"}"||"0d0a"x||data
::method section private
  expose numbers what fields
  use strict arg message
  if numbers~items=0 then do
    if what=="" then return message~bytes
    whole=message~mime
  end
  else do
    whole=message~mime~numbered(numbers[1])
    do i=2 to numbers~items; if whole==.nil then return .nil; whole=whole~inside(numbers[i]); end
    if whole==.nil then return .nil
    if what=="" then return whole~body
    if what=="MIME" then return whole~header
    whole=whole~message
    if whole==.nil then return .nil
  end
  select
    when what=="HEADER" then return whole~header
    when what=="TEXT" then return whole~body
    when what=="FIELDS" then return whole~headers~choose(fields,.false)
    otherwise return whole~headers~choose(fields,.true)
  end
::method internalDate class
  use strict arg message
  d=message~internalDate
  if d=="" then return "01-Jan-1970 00:00:00 +0000"
  return d

::class ImapFetchItems public
/* an Array of ImapFetchItem, or .nil when the client asks for something that is not a data item */
::method parse class
  use strict arg text
  t=text~strip
  if t~left(1)=="(" then do
    if t~right(1)\==")" then return .nil
    t=t~substr(2,t~length-2)~strip
  end
  u=t~upper
  if u=="ALL" then t="FLAGS INTERNALDATE RFC822.SIZE ENVELOPE"
  else if u=="FAST" then t="FLAGS INTERNALDATE RFC822.SIZE"
  else if u=="FULL" then t="FLAGS INTERNALDATE RFC822.SIZE ENVELOPE BODY"
  out=.array~new
  do while t\==""
    p=t~pos(" "); q=t~pos("[")
    if q=0 | (p>0 & p<q) then do
      parse var t name t
      name=name~upper; t=t~strip
      select
        when wordpos(name,"UID FLAGS INTERNALDATE RFC822.SIZE ENVELOPE BODYSTRUCTURE BODY")>0 then out~append(.ImapFetchItem~new(name))
        when name=="RFC822" then out~append(.ImapFetchItem~new("SECTION","RFC822",.true,.array~new))
        when name=="RFC822.HEADER" then out~append(.ImapFetchItem~new("SECTION",name,.false,.array~new,"HEADER"))
        when name=="RFC822.TEXT" then out~append(.ImapFetchItem~new("SECTION",name,.true,.array~new,"TEXT"))
        otherwise return .nil
      end
      iterate
    end
    name=t~left(q-1)~upper; e=t~pos("]",q)
    if wordpos(name,"BODY BODY.PEEK")=0 | e=0 then return .nil
    section=t~substr(q+1,e-q-1); t=t~substr(e+1); start=""; count=""
    if t~left(1)=="<" then do
      parse var t "<" start "." count ">" rest
      if t~pos(">")=0 | \self~number(start) | \self~number(count) then return .nil
      if count=0 then return .nil
      start+=0; count+=0; t=rest
    end
    if t\=="" & t~left(1)\==" " then return .nil
    t=t~strip
    item=self~section(section,name=="BODY",start,count)
    if item==.nil then return .nil
    out~append(item)
  end
  if out~items=0 | out~items>100 then return .nil
  return out
::method number class private
  use strict arg n
  if n=="" | n~length>10 then return .false
  return n~verify("0123456789")=0
::method section class private
  use strict arg text,seen,start,count
  numbers=.array~new; rest=text~strip
  do while rest~left(1)~datatype("W")
    p=rest~pos("."); n=rest; if p>0 then n=rest~left(p-1)
    if \self~number(n) then return .nil
    if n=0 | numbers~items>=40 then return .nil
    numbers~append(n+0)
    if p=0 then rest=""
    else do; rest=rest~substr(p+1); if rest=="" then return .nil; end
  end
  parse var rest kind list
  kind=kind~upper; list=list~strip; fields=.nil; what=kind; shown=kind
  if kind=="HEADER.FIELDS" | kind=="HEADER.FIELDS.NOT" then do
    if list~left(1)\=="(" | list~right(1)\==")" then return .nil
    fields=.array~new; names=""
    do f over list~substr(2,list~length-2)~changeStr('"',"")~space~makeArray(" ")
      if f~verify(xrange("21"x,"7e"x))<>0 | f~pos(":")>0 then return .nil
      fields~append(f~upper); names=names f~upper
    end
    if fields~items=0 | fields~items>200 then return .nil
    what="FIELDS"; if kind=="HEADER.FIELDS.NOT" then what="NOTFIELDS"
    shown=kind "("||names~strip||")"
  end
  else do
    if list\=="" then return .nil
    if wordpos(kind,"HEADER TEXT MIME")=0 & kind\=="" then return .nil
    if kind=="MIME" & numbers~items=0 then return .nil
  end
  label=""
  do n over numbers; label=label||"."||n; end
  if shown\=="" then label||="."||shown
  label="BODY["||label~substr(2)||"]"
  if start\=="" then label||="<"||start||">"
  return .ImapFetchItem~new("SECTION",label,seen,numbers,what,fields,start,count)

::class ImapSearch public
/* An ImapSearch, or .nil when the criteria are not understood.  code says why: BADCHARSET or SYNTAX. */
::attribute code class
::method parse class
  use strict arg text
  self~code="SYNTAX"
  signal on syntax name bad
  s=self~new(text)
  if \s~ok then return .nil
  return s
bad:
  return .nil
::attribute ok get
::method init
  expose tokens at root ok
  use strict arg text
  ok=.false; tokens=self~scan(text); at=1
  if tokens==.nil then return
  if tokens~items>=2 then if tokens[1][1]=="A" & tokens[1][2]~upper=="CHARSET" then do
    if wordpos(tokens[2][2]~upper,"UTF-8 US-ASCII")=0 then do; self~class~code="BADCHARSET"; return; end
    at=3
  end
  root=self~conjunction(0)
  if root==.nil then return
  ok=(at>tokens~items)
::method scan private
  use strict arg text
  out=.array~new; i=1; n=text~length
  do while i<=n
    c=text~substr(i,1)
    if c==" " then do; i+=1; iterate; end
    if c=="(" | c==")" then do; out~append(.array~of(c,c)); i+=1; iterate; end
    if c=='"' then do
      v=""; i+=1; closed=.false
      do while i<=n
        c=text~substr(i,1)
        if c=="\" then do; v||=text~substr(i+1,1); i+=2; iterate; end
        if c=='"' then do; closed=.true; i+=1; leave; end
        v||=c; i+=1
      end
      if \closed then return .nil
      out~append(.array~of("Q",v)); iterate
    end
    e=text~verify(' ()"',"M",i); if e=0 then e=n+1
    out~append(.array~of("A",text~substr(i,e-i))); i=e
  end
  if out~items>1000 then return .nil
  return out
::method take private
  expose tokens at
  if at>tokens~items then raise syntax 88.900 array("SEARCH ends too soon")
  t=tokens[at]; at+=1
  return t
::method word private
  t=self~take
  if t[1]=="(" | t[1]==")" then raise syntax 88.900 array("SEARCH word expected")
  return t[2]
::method conjunction private
  expose tokens at
  use strict arg depth
  if depth>30 then raise syntax 88.900 array("SEARCH too deep")
  all=.array~new
  do while at<=tokens~items
    if tokens[at][1]==")" then leave
    all~append(self~key(depth))
  end
  if all~items=0 then return .nil
  /* what is known without opening the message is asked first */
  sorted=.array~new
  do cost=0 to 2; do k over all; if k["COST"]=cost then sorted~append(k); end; end
  d=.directory~new; d["OP"]="AND"; d["LIST"]=sorted; d["COST"]=sorted[sorted~items]["COST"]
  return d
::method key private
  expose at
  use strict arg depth
  d=.directory~new; d["COST"]=0; t=self~take
  if t[1]=="(" then do
    inner=self~conjunction(depth+1); closing=self~take
    if inner==.nil | closing[1]\==")" then raise syntax 88.900 array("SEARCH group")
    return inner
  end
  if t[1]\=="A" then raise syntax 88.900 array("SEARCH key expected")
  k=t[2]~upper; d["OP"]=k
  select
    when wordpos(k,"ALL OLD NEW RECENT")>0 then nop
    when wordpos(k,"ANSWERED DELETED DRAFT FLAGGED SEEN")>0 then do; d["OP"]="FLAG"; d["ARG"]="\"||k~left(1)||k~substr(2)~lower; end
    when wordpos(k,"UNANSWERED UNDELETED UNDRAFT UNFLAGGED UNSEEN")>0 then do; d["OP"]="NOFLAG"; d["ARG"]="\"||k~substr(3,1)||k~substr(4)~lower; end
    when k=="KEYWORD" then do; d["OP"]="FLAG"; d["ARG"]=self~word; end
    when k=="UNKEYWORD" then do; d["OP"]="NOFLAG"; d["ARG"]=self~word; end
    when wordpos(k,"BEFORE ON SINCE")>0 then d["ARG"]=self~date(self~word)
    when wordpos(k,"SENTBEFORE SENTON SENTSINCE")>0 then do; d["ARG"]=self~date(self~word); d["COST"]=1; end
    when k=="LARGER" | k=="SMALLER" then do
      n=self~word; if n=="" | n~verify("0123456789")<>0 then raise syntax 88.900 array("SEARCH number")
      d["ARG"]=n
    end
    when wordpos(k,"FROM TO CC BCC SUBJECT")>0 then do; d["OP"]="HEADER"; d["NAME"]=k; d["ARG"]=self~word; d["COST"]=1; end
    when k=="HEADER" then do; d["NAME"]=self~word~upper; d["ARG"]=self~word; d["COST"]=1; end
    when k=="BODY" | k=="TEXT" then do; d["ARG"]=self~word; d["COST"]=2; end
    when k=="NOT" then do; d["LIST"]=.array~of(self~key(depth+1)); d["COST"]=d["LIST"][1]["COST"]; end
    when k=="OR" then do; a=self~key(depth+1); b=self~key(depth+1); d["LIST"]=.array~of(a,b); d["COST"]=max(a["COST"],b["COST"]); end
    when k=="UID" then d["ARG"]=self~set(self~word)
    when k~left(1)~datatype("W") | k~left(1)=="*" then do; d["OP"]="SEQUENCE"; d["ARG"]=self~set(k); end
    otherwise raise syntax 88.900 array("SEARCH key unknown")
  end
  return d
::method set private
  use strict arg text
  out=.array~new
  do piece over text~makeArray(",")
    parse var piece a ":" b
    if piece~pos(":")=0 then b=a
    do x over .array~of(a,b)
      if x\=="*" then if x=="" | x~verify("0123456789")<>0 | x~length>10 then raise syntax 88.900 array("SEARCH set")
    end
    out~append(.array~of(a,b))
  end
  if out~items=0 | text~right(1)=="," then raise syntax 88.900 array("SEARCH set")
  return out
/* "1-Feb-2026" or "Wed, 1 Feb 2026 10:00:00 +0000" as 20260201; "" when it is no date */
::method day class
  use strict arg text
  t=text~translate(" ","-,")~space
  if \t~word(1)~datatype("W") then t=t~subWord(2)
  parse var t d m y .
  p="JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC"~pos(m~left(3)~upper)
  if \d~datatype("W") | \y~datatype("W") | m~length<3 | p//3<>1 then return ""
  if y<50 then y+=2000; else if y<100 then y+=1900
  return y~right(4,0)||(p%3+1)~right(2,0)||d~right(2,0)
::method date private
  use strict arg text
  d=.ImapSearch~day(text)
  if d=="" then raise syntax 88.900 array("SEARCH date")
  return d
::method matches
  expose root
  use strict arg sequence,message,count,highest
  return self~test(root,sequence,message,count,highest)
::method test private
  use strict arg k,sequence,message,count,highest
  op=k["OP"]; arg=k["ARG"]
  select
    when op=="AND" then do
      do x over k["LIST"]; if \self~test(x,sequence,message,count,highest) then return .false; end
      return .true
    end
    when op=="OR" then return self~test(k["LIST"][1],sequence,message,count,highest) | self~test(k["LIST"][2],sequence,message,count,highest)
    when op=="NOT" then return \self~test(k["LIST"][1],sequence,message,count,highest)
    when op=="ALL" | op=="OLD" then return .true
    when op=="NEW" | op=="RECENT" then return .false
    when op=="FLAG" then return message~hasFlag(arg)
    when op=="NOFLAG" then return \message~hasFlag(arg)
    when op=="SEQUENCE" then return self~within(arg,sequence,count)
    when op=="UID" then return self~within(arg,message~uid,highest)
    when op=="LARGER" then return message~size>arg
    when op=="SMALLER" then return message~size<arg
    when wordpos(op,"BEFORE ON SINCE")>0 then return self~compare(op,.ImapSearch~day(message~internalDate),arg)
    when wordpos(op,"SENTBEFORE SENTON SENTSINCE")>0 then do
      d=message~mime~headers~value("DATE"); if d==.nil then return .false
      d=.ImapSearch~day(d); if d=="" then return .false
      return self~compare(op~substr(5),d,arg)
    end
    when op=="HEADER" then do
      do v over message~mime~headers~values(k["NAME"])
        if arg=="" then return .true
        if .ImapDecoding~header(v)~caselessPos(arg)>0 then return .true
      end
      return .false
    end
    otherwise nop
  end
  if arg=="" then return .true
  if op=="TEXT" then if .ImapDecoding~header(message~mime~header)~caselessPos(arg)>0 then return .true
  return message~mime~searchText~caselessPos(arg)>0
::method compare private
  use strict arg op,day,wanted
  if day=="" then return .false
  if op=="BEFORE" then return day<wanted
  if op=="ON" then return day=wanted
  return day>=wanted
::method within private
  use strict arg set,n,highest
  do pair over set
    a=pair[1]; if a=="*" then a=highest
    b=pair[2]; if b=="*" then b=highest
    if n>=min(a,b) & n<=max(a,b) then return .true
  end
  return .false
::requires "ImapMime.cls"
