/* What a mail client asks to see of a message: its structure, its envelope and its parts (RFC 3501, 6.4.5 and 7.4.2).
 * The message is only read; the stored bytes are never changed.  Limits: 20 levels, 1000 parts; what is beyond them is
 * shown as one piece of data.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 23 Dec 2026, dev20. */
::options digits 30
::class ImapWireText public
::method string class
  use strict arg value
  if value~length<=1000 then if value~verify(xrange("20"x,"7e"x))=0 then return '"'||value~changeStr("\","\\")~changeStr('"','\"')||'"'
  return "{"||value~length||"}"||"0d0a"x||value
::method nstring class
  use strict arg value
  if value==.nil then return "NIL"
  return self~string(value)

::class ImapHeaders public
::method init
  expose fields
  use strict arg text
  fields=.array~new; crlf="0d0a"x; current=.nil
  do line over text~makeArray(crlf)
    if line=="" then leave
    first=line~left(1)
    if first==" " | first=="09"x then do
      if current<>.nil then do; current[2]||=line||crlf; current[3]||=" "||line~strip("L","2009"x); end
      iterate
    end
    p=line~pos(":")
    if p<2 then do; current=.nil; iterate; end
    current=.array~of(line~left(p-1)~strip~upper,line||crlf,line~substr(p+1)~strip("B","2009"x))
    fields~append(current)
  end
/* the value of the first field of that name, or .nil */
::method value
  expose fields
  use strict arg name
  do f over fields; if f[1]==name then return f[3]; end
  return .nil
::method values
  expose fields
  use strict arg name
  out=.array~new
  do f over fields; if f[1]==name then out~append(f[3]); end
  return out
/* the fields named (or all but those named), as they stand in the message, and an empty line */
::method choose
  expose fields
  use strict arg names,except
  out=.MutableBuffer~new
  do f over fields
    if names~hasItem(f[1])<>except then out~append(f[2])
  end
  return out~append("0d0a"x)~string

::class ImapAddresses public
/* an address list field as the envelope shows it */
::method wire class
  use strict arg text
  if text==.nil then return "NIL"
  out=""; piece=""; quoted=.false; depth=0; angle=.false; i=1; n=text~length
  do while i<=n
    c=text~substr(i,1)
    if quoted then do
      if c=="\" then do; piece||=text~substr(i,2); i+=2; iterate; end
      if c=='"' then quoted=.false
    end
    else if depth>0 then do
      if c=="\" then do; piece||=text~substr(i,2); i+=2; iterate; end
      if c=="(" then depth+=1; else if c==")" then depth-=1
    end
    else select
      when c=='"' then quoted=.true
      when c=="(" then depth=1
      when c=="<" then angle=.true
      when c==">" then angle=.false
      when c=="," & \angle then do; out||=self~one(piece); piece=""; i+=1; iterate; end
      when c==":" & \angle then do; out||="(NIL NIL "||.ImapWireText~string(self~plain(piece))||" NIL)"; piece=""; i+=1; iterate; end
      when c==";" & \angle then do; out||=self~one(piece)||"(NIL NIL NIL NIL)"; piece=""; i+=1; iterate; end
      otherwise nop
    end
    piece||=c; i+=1
  end
  out||=self~one(piece)
  if out=="" then return "NIL"
  return "("||out||")"
::method one class private
  use strict arg text
  if text~strip=="" then return ""
  name=.nil; p=text~lastPos("<"); q=text~lastPos(">")
  if p>0 & q>p then do
    address=text~substr(p+1,q-p-1); name=self~plain(text~left(p-1))
    if name=="" then name=.nil
    r=address~pos(":"); if address~left(1)=="@" & r>0 then address=address~substr(r+1)
  end
  else do
    address=text; a=text~pos("("); b=text~lastPos(")")
    if a>0 & b>a then do; name=text~substr(a+1,b-a-1); address=text~left(a-1)||text~substr(b+1); end
  end
  address=address~strip; at=address~lastPos("@")
  if at=0 then return "("||.ImapWireText~nstring(name)||" NIL "||.ImapWireText~string(address)||' "")'
  return "("||.ImapWireText~nstring(name)||" NIL "||.ImapWireText~string(address~left(at-1))||" "||.ImapWireText~string(address~substr(at+1))||")"
/* a display name without its quotes */
::method plain class private
  use strict arg text
  t=text~strip
  if t~pos('"')=0 then return t
  out=""; i=1
  do while i<=t~length
    c=t~substr(i,1)
    if c=="\" then do; out||=t~substr(i+1,1); i+=2; iterate; end
    if c\=='"' then out||=c
    i+=1
  end
  return out~strip

::class ImapMimePart public
::attribute header get
::attribute body get
::attribute headers get
::attribute type get
::attribute subtype get
::method init
  expose header body headers type subtype parameters children message
  use strict arg bytes,depth=0,budget=(.array~of(1000)),standard="TEXT/PLAIN"
  crlf="0d0a"x
  if bytes~left(2)==crlf then do; header=crlf; body=bytes~substr(3); end
  else do
    p=bytes~pos(crlf||crlf)
    if p=0 then do; header=bytes; body=""; end
    else do; header=bytes~left(p+3); body=bytes~substr(p+4); end
  end
  headers=.ImapHeaders~new(header); children=.nil; message=.nil; parameters=.array~new
  ct=headers~value("CONTENT-TYPE"); full=""
  if ct<>.nil then do
    parse var ct full ";" rest
    full=full~strip~upper
    if full~countStr("/")<>1 | full~words<>1 | full~left(1)=="/" | full~right(1)=="/" then full=""
    else parameters=self~class~parameters(rest)
  end
  if full=="" then do
    full=standard; if full=="TEXT/PLAIN" then parameters=.array~of(.array~of("CHARSET","us-ascii"))
  end
  parse var full type "/" subtype
  if type=="MULTIPART" then do
    boundary=self~parameter("BOUNDARY")
    if depth<20 & boundary<>.nil then if boundary\=="" then do
      inner="TEXT/PLAIN"; if subtype=="DIGEST" then inner="MESSAGE/RFC822"
      found=.array~new
      do piece over self~split(body,boundary,budget[1])
        budget[1]-=1
        found~append(.ImapMimePart~new(piece,depth+1,budget,inner))
      end
      if found~items>0 then children=found
    end
    if children==.nil then do; type="TEXT"; subtype="PLAIN"; parameters=.array~of(.array~of("CHARSET","us-ascii")); end
  end
  else if type=="MESSAGE" & subtype=="RFC822" then do
    if depth<20 & budget[1]>0 then do; budget[1]-=1; message=.ImapMimePart~new(body,depth+1,budget); end
    else do; type="APPLICATION"; subtype="OCTET-STREAM"; end
  end
::method parameter
  expose parameters
  use strict arg name
  do pair over parameters; if pair[1]==name then return pair[2]; end
  return .nil
::method parameters class
  use strict arg text
  out=.array~new; rest=text
  do 100
    rest=rest~strip("L","; "||"09"x)
    p=rest~pos("="); if p<2 then leave
    name=rest~left(p-1)~strip~upper; rest=rest~substr(p+1)~strip("L"," "||"09"x)
    if rest~left(1)=='"' then do
      value=""; i=2
      do while i<=rest~length
        c=rest~substr(i,1)
        if c=="\" then do; value||=rest~substr(i+1,1); i+=2; iterate; end
        if c=='"' then leave
        value||=c; i+=1
      end
      rest=rest~substr(i+1); q=rest~pos(";"); if q>0 then rest=rest~substr(q); else rest=""
    end
    else do
      q=rest~pos(";")
      if q=0 then do; value=rest~strip; rest=""; end
      else do; value=rest~left(q-1)~strip; rest=rest~substr(q); end
    end
    out~append(.array~of(name,value))
  end
  return out
/* the pieces between the boundary lines of a multipart body */
::method split private
  use strict arg text,boundary,limit
  crlf="0d0a"x; content=crlf||text; mark=crlf||"--"||boundary; out=.array~new; start=0; from=1
  do forever
    p=content~pos(mark,from)
    if p=0 then do
      if start>0 & out~items<limit then out~append(content~substr(start))     /* no closing line: the rest is the last part */
      leave
    end
    after=p+mark~length; e=content~pos(crlf,after); if e=0 then e=content~length+1
    tail=content~substr(after,e-after)~strip("T"," "||"09"x)
    if tail\=="" & tail\=="--" then do; from=after; iterate; end              /* another, longer boundary */
    if start>0 then do
      if p>start then out~append(content~substr(start,p-start)); else out~append("")
      if out~items>=limit then leave
    end
    if tail=="--" then leave
    start=e+2; from=e
  end
  return out
::method isMultipart
  expose children
  return children<>.nil
::method message
  expose message
  return message
/* part number N of a message, and of a part inside it (RFC 3501, 6.4.5) */
::method numbered
  expose children
  use strict arg n
  if children<>.nil then do; if n>children~items then return .nil; return children[n]; end
  if n=1 then return self
  return .nil
::method inside
  expose children message
  use strict arg n
  if children<>.nil then return self~numbered(n)
  if message<>.nil then return message~numbered(n)
  return .nil
::method envelope
  expose headers
  t=.ImapWireText; a=.ImapAddresses; from=a~wire(headers~value("FROM"))
  sender=a~wire(headers~value("SENDER")); if sender=="NIL" then sender=from
  reply=a~wire(headers~value("REPLY-TO")); if reply=="NIL" then reply=from
  return "("||t~nstring(headers~value("DATE")) t~nstring(headers~value("SUBJECT")) from sender reply a~wire(headers~value("TO")) a~wire(headers~value("CC")) a~wire(headers~value("BCC")) t~nstring(headers~value("IN-REPLY-TO")) t~nstring(headers~value("MESSAGE-ID"))||")"
::method listWire private
  use strict arg list
  if list~items=0 then return "NIL"
  out=""
  do pair over list; out=out .ImapWireText~string(pair[1]) .ImapWireText~string(pair[2]); end
  return "("||out~strip("L")||")"
::method disposition private
  expose headers
  value=headers~value("CONTENT-DISPOSITION")
  if value==.nil then return "NIL"
  parse var value kind ";" rest
  if kind~strip=="" then return "NIL"
  return "("||.ImapWireText~string(kind~strip~upper) self~listWire(self~class~parameters(rest))||")"
/* BODYSTRUCTURE, or with extension=.false BODY */
::method structure
  expose headers body type subtype parameters children message
  use strict arg extension
  t=.ImapWireText; tail=""
  if extension then tail=" "||self~disposition t~nstring(headers~value("CONTENT-LANGUAGE")) t~nstring(headers~value("CONTENT-LOCATION"))
  if children<>.nil then do
    out=.MutableBuffer~new("(")
    do c over children; out~append(c~structure(extension)); end
    out~append(" ",t~string(subtype))
    if extension then out~append(" ",self~listWire(parameters),tail)
    return out~append(")")~string
  end
  encoding=headers~value("CONTENT-TRANSFER-ENCODING"); if encoding==.nil then encoding="7BIT"
  out="("||t~string(type) t~string(subtype) self~listWire(parameters) t~nstring(headers~value("CONTENT-ID")) t~nstring(headers~value("CONTENT-DESCRIPTION")) t~string(encoding~strip~upper) body~length
  if message<>.nil then out=out message~envelope message~structure(extension) body~countStr("0d0a"x)
  else if type=="TEXT" then out=out body~countStr("0d0a"x)
  if extension then out=out t~nstring(headers~value("CONTENT-MD5"))||tail
  return out||")"
/* the text of this part as a person reads it, for SEARCH: transfer encoding undone */
::method searchText
  expose headers body type children message
  if children<>.nil then do
    out=""
    do c over children; out||=c~searchText||"0a"x; end
    return out
  end
  if message<>.nil then return message~searchText
  if type\=="TEXT" then return ""
  encoding=headers~value("CONTENT-TRANSFER-ENCODING"); if encoding==.nil then return body
  return .ImapDecoding~transfer(body,encoding~strip~upper)

::class ImapDecoding public
::method transfer class
  use strict arg text,encoding
  signal on syntax name asIs
  if encoding=="BASE64" then return text~changeStr("0d0a"x,"")~decodeBase64
  if encoding=="QUOTED-PRINTABLE" then return self~quoted(text~changeStr("="||"0d0a"x,""),.false)
asIs:
  return text
::method quoted class
  use strict arg text,word
  if word then text=text~translate(" ","_")
  if text~pos("=")=0 then return text
  out=.MutableBuffer~new; from=1
  do forever
    p=text~pos("=",from)
    if p=0 then do; out~append(text~substr(from)); leave; end
    out~append(text~substr(from,p-from)); hex=text~substr(p+1,2)
    if hex~datatype("X") & hex~verify("2009"x)=0 | \hex~datatype("X") | hex~strip~length<2 then do; out~append("="); from=p+1; iterate; end
    out~append(hex~x2c); from=p+3
  end
  return out~string
/* a header value with its =?charset?B|Q?...?= words undone */
::method header class
  use strict arg value
  if value~pos("=?")=0 then return value
  out=""; rest=value~changeStr("?= =?","?==?")
  do 1000
    p=rest~pos("=?"); if p=0 then leave
    body=rest~substr(p+2); parse var body charset "?" kind "?" data "?=" after
    if body~pos("?=")=0 | wordpos(kind~upper,"B Q")=0 then do; out||=rest~left(p+1); rest=body; iterate; end
    out||=rest~left(p-1)
    if kind~upper=="B" then out||=self~transfer(data,"BASE64"); else out||=self~quoted(data,.true)
    rest=after
  end
  return out||rest
