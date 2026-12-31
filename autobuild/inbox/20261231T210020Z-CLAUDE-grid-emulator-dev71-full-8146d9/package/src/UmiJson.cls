/* UmiJson.cls -- dev47: JSON for the grid task contract's JSON mode (GRID-PROTOCOL.md draft 1, ChatGPT, in
   rexxos_crexx_umi v0.1-dev6).  One contract, two encodings: the native wire (CRXARG02/CRXRES02 over the µMI banks)
   and JSON lines (Tom Dyer's decision, 17 Dec 2026).  This is the JSON half for an ooRexx MI and an ooRexx worker.
     - jsonEncode(node): the canonical compact form the draft digests: no spaces, ASCII only (every character past
       7F as \uXXXX, a surrogate pair past FFFF), the escapes \" \\ \b \f \n \r \t and \u00XX for other controls and DEL --
       byte for byte what Python's json.dumps(v, ensure_ascii=True, separators=(',',':')) writes.
     - jsonParse(text): a strict parser.  A duplicate key, trailing text, a lone surrogate, invalid UTF-8 or a nesting
       deeper than 64 raise syntax 93.900.  A node is a directory: t = "int" "num" "str" "arr" "obj" "true" "false"
       "null"; v = the value (for "obj" a directory of nodes and k, the keys in order; for "arr" an array of nodes).
     - .UmiJsonArgs: a call's arguments, typed by the caller (a Rexx string does not say whether it is a number):
         a=.UmiJsonArgs~new~int(7)~string("rows of a block")
         a~text    -> [7,"rows of a block"]      a~digest -> SHA-256 of that text, lower case
   Architecture: Tom Dyer.  Draft 1: ChatGPT.  This file: Claude (Opus 5.5), grid chat, 17 Dec 2026. */

::class UmiJsonArgs public
::method init
  expose nodes
  nodes=.array~new
::method int
  expose nodes
  use strict arg v
  numeric digits 24
  if \datatype(v, "W") then raise syntax 93.900 array("UmiJsonArgs: argument" nodes~items+1 "is not a whole number")
  if v< -(2**63) | v>=2**63 then raise syntax 93.900 array("UmiJsonArgs: argument" nodes~items+1 "is outside signed 64 bits")
  nodes~append(jsonNode("int", v+0))
  return self
::method string
  expose nodes
  use strict arg v
  if \jsonUtf8(v) then raise syntax 93.900 array("UmiJsonArgs: argument" nodes~items+1 "is not UTF-8 text")
  nodes~append(jsonNode("str", v))
  return self
::method items
  expose nodes
  return nodes~items
::method node
  expose nodes
  return jsonNode("arr", nodes)
::method text
  return jsonEncode(self~node)
::method digest
  return umiJsonSha(self~text)

::routine jsonNode public
  use strict arg t, v=""
  d=.directory~new; d["t"]=t; d["v"]=v
  return d

/* canonical compact JSON of a node */
::routine jsonEncode public
  use strict arg n
  numeric digits 24
  select
    when n["t"]=="int" | n["t"]=="num" then return n["v"]
    when n["t"]=="str" then return jsonQuote(n["v"])
    when n["t"]=="true" | n["t"]=="false" | n["t"]=="null" then return n["t"]
    when n["t"]=="arr" then do
      b=.mutableBuffer~new("[")
      do i=1 to n["v"]~items
        if i>1 then b~append(",")
        b~append(jsonEncode(n["v"][i]))
      end
      return b~append("]")~string
    end
    when n["t"]=="obj" then do
      b=.mutableBuffer~new("{"); first=1
      do k over n["k"]
        if \first then b~append(","); first=0
        b~append(jsonQuote(k), ":", jsonEncode(n["v"][k]))
      end
      return b~append("}")~string
    end
    otherwise raise syntax 93.900 array("jsonEncode: not a node")
  end

/* a string as Python's json.dumps(s, ensure_ascii=True) writes it; the string must be UTF-8 */
::routine jsonQuote public
  use strict arg s
  b=.mutableBuffer~new('"')
  i=1; n=s~length
  do while i<=n
    c=s~subchar(i); o=c~c2d
    if o<128 then do
      select
        when c=='"' then b~append('\"')
        when c=='\' then b~append('\\')
        when o=8 then b~append('\b')
        when o=12 then b~append('\f')
        when o=10 then b~append('\n')
        when o=13 then b~append('\r')
        when o=9 then b~append('\t')
        when o<32 | o=127 then b~append('\u00'o~d2x(2)~lower)       /* Python escapes DEL too */
        otherwise b~append(c)
      end
      i+=1; iterate
    end
    parse value utf8At(s, i) with cp len
    if cp<0 then raise syntax 93.900 array("jsonQuote: not UTF-8 text at byte" i)
    if cp<65536 then b~append('\u'cp~d2x(4)~lower)
    else do
      cp=cp-65536
      b~append('\u' || (55296+cp%1024)~d2x(4)~lower, '\u' || (56320+cp//1024)~d2x(4)~lower)
    end
    i+=len
  end
  return b~append('"')~string

/* the code point and length of the UTF-8 sequence at i, or "-1 1" */
::routine utf8At
  use strict arg s, i
  o=s~subchar(i)~c2d
  select
    when o<128 then return o 1
    when o>=194 & o<=223 then do; n=2; cp=o-192; min=128; end
    when o>=224 & o<=239 then do; n=3; cp=o-224; min=2048; end
    when o>=240 & o<=244 then do; n=4; cp=o-240; min=65536; end
    otherwise return -1 1
  end
  if i+n-1>s~length then return -1 1
  do k=1 to n-1
    c=s~subchar(i+k)~c2d
    if c<128 | c>191 then return -1 1
    cp=cp*64+(c-128)
  end
  if cp<min | cp>1114111 | (cp>=55296 & cp<=57343) then return -1 1
  return cp n
::routine jsonUtf8 public
  use strict arg s
  i=1
  do while i<=s~length
    if s~subchar(i)~c2d<128 then do; i+=1; iterate; end
    parse value utf8At(s, i) with cp len
    if cp<0 then return .false
    i+=len
  end
  return .true
::routine utf8Of
  use strict arg cp
  select
    when cp<128 then return cp~d2c
    when cp<2048 then return (192+cp%64)~d2c || (128+cp//64)~d2c
    when cp<65536 then return (224+cp%4096)~d2c || (128+(cp%64)//64)~d2c || (128+cp//64)~d2c
    otherwise return (240+cp%262144)~d2c || (128+(cp%4096)//64)~d2c || (128+(cp%64)//64)~d2c || (128+cp//64)~d2c
  end

::routine umiJsonSha public
  use strict arg text
  .UmiHost~nativeCrypto
  return umiSha(text)

/* strict parse of one JSON text */
::routine jsonParse public
  use strict arg text
  p=.directory~new; p["s"]=text; p["i"]=1
  n=jsonValue(p, 0)
  call jsonWs p
  if p["i"]<=text~length then raise syntax 93.900 array("JSON: text after the value at byte" p["i"])
  return n
::routine jsonWs
  use arg p
  s=p["s"]; i=p["i"]
  do while i<=s~length
    if pos(s~subchar(i), " "||"090a0d"x)=0 then leave
    i+=1
  end
  p["i"]=i
::routine jsonValue
  use arg p, depth
  if depth>64 then raise syntax 93.900 array("JSON: nested deeper than 64")
  call jsonWs p
  s=p["s"]; i=p["i"]
  if i>s~length then raise syntax 93.900 array("JSON: a value is missing at the end")
  c=s~subchar(i)
  select
    when c=='{' then do
      d=.directory~new; keys=.array~new; p["i"]=i+1
      call jsonWs p
      if s~subchar(p["i"])=='}' then do; p["i"]=p["i"]+1; n=jsonNode("obj", d); n["k"]=keys; return n; end
      do forever
        call jsonWs p
        if s~subchar(p["i"])\=='"' then raise syntax 93.900 array("JSON: an object key must be a string, at byte" p["i"])
        k=jsonString(p)
        if d~hasIndex(k) then raise syntax 93.900 array("JSON: the key" k~left(min(40, k~length)) "appears twice")
        call jsonWs p
        if s~subchar(p["i"])\==':' then raise syntax 93.900 array("JSON: ':' expected at byte" p["i"])
        p["i"]=p["i"]+1
        d[k]=jsonValue(p, depth+1); keys~append(k)
        call jsonWs p
        c=s~subchar(p["i"]); p["i"]=p["i"]+1
        if c=='}' then leave
        if c\==',' then raise syntax 93.900 array("JSON: ',' or '}' expected at byte" p["i"]-1)
      end
      n=jsonNode("obj", d); n["k"]=keys
      return n
    end
    when c=='[' then do
      a=.array~new; p["i"]=i+1
      call jsonWs p
      if s~subchar(p["i"])==']' then do; p["i"]=p["i"]+1; return jsonNode("arr", a); end
      do forever
        a~append(jsonValue(p, depth+1))
        call jsonWs p
        c=s~subchar(p["i"]); p["i"]=p["i"]+1
        if c==']' then leave
        if c\==',' then raise syntax 93.900 array("JSON: ',' or ']' expected at byte" p["i"]-1)
      end
      return jsonNode("arr", a)
    end
    when c=='"' then return jsonNode("str", jsonString(p))
    when s~substr(i, 4)=="true" then do; p["i"]=i+4; return jsonNode("true"); end
    when s~substr(i, 5)=="false" then do; p["i"]=i+5; return jsonNode("false"); end
    when s~substr(i, 4)=="null" then do; p["i"]=i+4; return jsonNode("null"); end
    otherwise do
      j=i
      if s~subchar(j)=='-' then j+=1
      if s~subchar(j)=='0' then j+=1
      else do
        if pos(s~subchar(j), "123456789")=0 then raise syntax 93.900 array("JSON: no value at byte" i)
        do while pos(s~subchar(j), "0123456789")>0 & j<=s~length; j+=1; end
      end
      t="int"
      if s~subchar(j)=='.' then do
        t="num"; j+=1
        if pos(s~subchar(j), "0123456789")=0 then raise syntax 93.900 array("JSON: a digit expected after '.' at byte" j)
        do while pos(s~subchar(j), "0123456789")>0 & j<=s~length; j+=1; end
      end
      if pos(s~subchar(j), "eE")>0 then do
        t="num"; j+=1
        if pos(s~subchar(j), "+-")>0 then j+=1
        if pos(s~subchar(j), "0123456789")=0 then raise syntax 93.900 array("JSON: an exponent digit expected at byte" j)
        do while pos(s~subchar(j), "0123456789")>0 & j<=s~length; j+=1; end
      end
      p["i"]=j
      v=s~substr(i, j-i)
      if v=="-0" then v="0"                               /* Python reads -0 as 0, and so writes it */
      return jsonNode(t, v)
    end
  end
::routine jsonString
  use arg p
  s=p["s"]; i=p["i"]+1
  b=.mutableBuffer~new
  do forever
    if i>s~length then raise syntax 93.900 array("JSON: a string is not closed")
    c=s~subchar(i); o=c~c2d
    if c=='"' then leave
    if o<32 then raise syntax 93.900 array("JSON: a control character inside a string at byte" i)
    if c=='\' then do
      e=s~subchar(i+1)
      select
        when e=='"' | e=='\' | e=='/' then do; b~append(e); i+=2; end
        when e=='b' then do; b~append("08"x); i+=2; end
        when e=='f' then do; b~append("0c"x); i+=2; end
        when e=='n' then do; b~append("0a"x); i+=2; end
        when e=='r' then do; b~append("0d"x); i+=2; end
        when e=='t' then do; b~append("09"x); i+=2; end
        when e=='u' then do
          h=s~substr(i+2, 4)
          if h~length<4 | \datatype(h, "X") then raise syntax 93.900 array("JSON: a bad \u escape at byte" i)
          cp=h~x2d; i+=6
          if cp>=55296 & cp<=56319 then do
            h2=s~substr(i+2, 4)
            if s~substr(i, 2)\=='\u' | h2~length<4 | \datatype(h2, "X") then raise syntax 93.900 array("JSON: a lone surrogate at byte" i-6)
            lo=h2~x2d
            if lo<56320 | lo>57343 then raise syntax 93.900 array("JSON: a lone surrogate at byte" i-6)
            cp=65536+(cp-55296)*1024+(lo-56320); i+=6
          end
          else if cp>=56320 & cp<=57343 then raise syntax 93.900 array("JSON: a lone surrogate at byte" i-6)
          b~append(utf8Of(cp))
        end
        otherwise raise syntax 93.900 array("JSON: a bad escape at byte" i)
      end
      iterate
    end
    if o<128 then do; b~append(c); i+=1; iterate; end
    parse value utf8At(s, i) with cp len
    if cp<0 then raise syntax 93.900 array("JSON: not UTF-8 at byte" i)
    b~append(s~substr(i, len)); i+=len
  end
  p["i"]=i+1
  return b~string

::requires "UmiHost.cls"
