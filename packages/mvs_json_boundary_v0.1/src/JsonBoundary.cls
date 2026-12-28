/* JSON boundary shim for MVS 3.8j TK5. Architecture: Tom Dyer. Code: Muse.
   JSON stays on the host. MVS sees fixed-width flat records in EBCDIC.
   Code page is always explicit: CP037 and CP1047 differ at [ ] and ^,
   so a payload converted with the wrong one is mangled, never guessed. */

::class JsonNull public
::method string; return "null"

::class JsonBool public
::attribute value
::method init; expose value; use arg value
::method string; expose value; return value~?("true","false")

::class JsonObject public
::attribute keys
::attribute map
::method init; expose keys map; keys=.array~new; map=.directory~new
::method put; expose keys map; use arg k,v
  if map[k]==.nil then keys~append(k)
  map[k]=v; return self
::method get; expose map; use arg k; return map[k]
::method has; expose map; use arg k; return map~hasIndex(k)

::class JsonArray public
::attribute items
::method init; expose items; items=.array~new
::method append; expose items; use arg v; items~append(v); return self

::class Ebcdic public
/* Printable ASCII 32..126 -> EBCDIC, generated from iconv IBM037/IBM1047.
   Differences: [ BA vs AD, ] BB vs BD, ^ B0 vs 5F. { C0 } D0 | 4F in both
   of these tables (some 1047 variants put | at 6A - named, not assumed). */
::method table class; use arg cp
  select
    when cp="CP037" then return "405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A1"x
    when cp="CP1047" then return "405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9ADE0BD5F6D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A1"x
    otherwise raise syntax 93.900 array("JSONB-001 unknown code page" cp "- say CP037 or CP1047, never guess")
  end
::method toEbcdic class; use arg text,cp
  t=self~table(cp); out=""
  do i=1 to text~length
    c=text~subchar(i); n=c~c2d
    if n<32 | n>126 then raise syntax 93.900 array("JSONB-002 character outside printable ASCII at" i "hex" c~c2x "- transliterate before the boundary")
    out=out||t~subchar(n-31)
  end
  return out
::method fromEbcdic class; use arg bytes,cp
  t=self~table(cp); out=""
  do i=1 to bytes~length
    p=t~pos(bytes~subchar(i))
    if p=0 then raise syntax 93.900 array("JSONB-003 EBCDIC byte" bytes~subchar(i)~c2x "at" i "has no printable ASCII in" cp)
    out=out||(p+31)~d2c
  end
  return out
::method fromEbcdicLenient class; use arg bytes,cp
  /* For showing mangling: unmapped bytes become <XX> instead of raising. */
  t=self~table(cp); out=""
  do i=1 to bytes~length
    p=t~pos(bytes~subchar(i))
    if p=0 then out=out||"<"bytes~subchar(i)~c2x">"
    else out=out||(p+31)~d2c
  end
  return out
::method differences class
  a=self~table("CP037"); b=self~table("CP1047"); out=.array~new
  do i=1 to a~length
    if a~subchar(i)\==b~subchar(i) then out~append((i+31)~d2c "CP037" a~subchar(i)~c2x "CP1047" b~subchar(i)~c2x)
  end
  return out

::class JsonParser public
::attribute text; ::attribute pos; ::attribute len
::method init; expose text pos len; use arg text; pos=1; len=text~length
::method parse class; use arg text; p=self~new(text); v=p~value; p~ws
  if p~pos<=p~len then raise syntax 93.900 array("JSONB-010 trailing text at" p~pos)
  return v
::method ws; expose text pos len
  do while pos<=len & text~subchar(pos)~verify(" "||"09"x||"0A"x||"0D"x)=0; pos+=1; end
::method peek; expose text pos len; self~ws
  if pos>len then return ""; return text~subchar(pos)
::method expect; expose text pos; use arg ch
  if self~peek()\==ch then raise syntax 93.900 array("JSONB-011 expected" ch "at" pos)
  pos+=1
::method value; expose text pos len
  c=self~peek()
  select
    when c="{" then return self~object
    when c="[" then return self~array
    when c='"' then return self~string
    when text~substr(pos,4)=="true" then do; pos+=4; return .JsonBool~new(.true); end
    when text~substr(pos,5)=="false" then do; pos+=5; return .JsonBool~new(.false); end
    when text~substr(pos,4)=="null" then do; pos+=4; return .JsonNull~new; end
    otherwise return self~number
  end
::method object; expose pos
  self~expect("{"); o=.JsonObject~new
  if self~peek()="}" then do; pos+=1; return o; end
  do forever
    k=self~string; self~expect(":"); o~put(k,self~value)
    c=self~peek()
    if c="}" then do; pos+=1; return o; end
    self~expect(",")
  end
::method array; expose pos
  self~expect("["); a=.JsonArray~new
  if self~peek()="]" then do; pos+=1; return a; end
  do forever
    a~append(self~value); c=self~peek()
    if c="]" then do; pos+=1; return a; end
    self~expect(",")
  end
::method string; expose text pos len
  self~expect('"'); out=""
  do forever
    if pos>len then raise syntax 93.900 array("JSONB-012 unterminated string")
    c=text~subchar(pos); pos+=1
    if c='"' then return out
    if c="\" then do
      e=text~subchar(pos); pos+=1
      select
        when e='"' then out=out||'"'
        when e="\" then out=out||"\"
        when e="/" then out=out||"/"
        when e="b" then out=out||"08"x
        when e="f" then out=out||"0C"x
        when e="n" then out=out||"0A"x
        when e="r" then out=out||"0D"x
        when e="t" then out=out||"09"x
        when e="u" then do
          h=text~substr(pos,4); pos+=4
          if h~verify("0123456789abcdefABCDEF")\=0 then raise syntax 93.900 array("JSONB-013 bad \u escape" h)
          n=h~x2d
          if n>126 then raise syntax 93.900 array("JSONB-014 \u"h "outside printable ASCII - transliterate before the boundary")
          out=out||n~d2c
        end
        otherwise raise syntax 93.900 array("JSONB-015 bad escape \"e)
      end
    end
    else out=out||c
  end
::method number; expose text pos len
  start=pos
  if pos<=len & text~subchar(pos)="-" then pos+=1
  do while pos<=len & text~subchar(pos)~verify("0123456789.eE+-")=0; pos+=1; end
  n=text~substr(start,pos-start)
  if n="" | \n~datatype("N") then raise syntax 93.900 array("JSONB-016 bad value at" start)
  return n

::class JsonWriter public
::method write class; use arg v
  select
    when v~isA(.JsonObject) then do
      parts=.array~new
      do k over v~keys; parts~append(self~quote(k)":"self~write(v~get(k))); end
      return "{"parts~makestring("L",",")"}"
    end
    when v~isA(.JsonArray) then do
      parts=.array~new
      do i over v~items; parts~append(self~write(i)); end
      return "["parts~makestring("L",",")"]"
    end
    when v~isA(.JsonNull) then return "null"
    when v~isA(.JsonBool) then return v~string
    when v~datatype("N") then return v~string
    otherwise return self~quote(v~string)
  end
::method quote class; use arg s
  out='"'
  do i=1 to s~length
    c=s~subchar(i)
    select
      when c='"' then out=out||'\"'
      when c="\" then out=out||"\\"
      when c=="0A"x then out=out||"\n"
      when c=="0D"x then out=out||"\r"
      when c=="09"x then out=out||"\t"
      otherwise out=out||c
    end
  end
  return out||'"'

/* Schema: JsonObject {"record":"ORDER","fields":[
     {"name":"id","type":"integer","length":6},
     {"name":"customer","type":"string","length":20},
     {"name":"total","type":"number","length":9,"decimals":2},
     {"name":"paid","type":"boolean","length":1},
     {"name":"lines","type":"array","count":3,"fields":[...]} ]}        */
::class FlatRecord public
::method jsonToFlat class; use arg jsonText,schema,cp
  v=.JsonParser~parse(jsonText)
  if \v~isA(.JsonObject) then raise syntax 93.900 array("JSONB-020 top level must be a JSON object")
  ascii=self~encodeObject(v,schema~get("fields"),"")
  return .Ebcdic~toEbcdic(ascii,cp)
::method flatToJson class; use arg bytes,schema,cp
  ascii=.Ebcdic~fromEbcdic(bytes,cp)
  ref=.directory~new; ref["pos"]=1
  o=self~decodeObject(ascii,ref,schema~get("fields"))
  if ref["pos"]-1\=ascii~length then raise syntax 93.900 array("JSONB-021 record length" ascii~length "does not match schema" (ref["pos"]-1))
  return .JsonWriter~write(o)
::method recordLength class; use arg schema; return self~fieldsLength(schema~get("fields"))
::method fieldsLength class; use arg fields
  n=0
  do f over fields~items
    if f~get("type")="array" then n+=f~get("count")*self~fieldsLength(f~get("fields"))
    else n+=f~get("length")
  end
  return n
::method encodeObject class; use arg obj,fields,path
  out=""
  do f over fields~items
    name=f~get("name"); type=f~get("type"); v=obj~get(name)
    if v==.nil | v~isA(.JsonNull) then do
      if f~get("required")~isA(.JsonBool) & \f~get("required")~value then v=self~defaultFor(type)
      else raise syntax 93.900 array("JSONB-022 missing required field" path||name)
    end
    select
      when type="string" then do
        s=v~string; len=f~get("length")
        if s~length>len then raise syntax 93.900 array("JSONB-023 field" path||name "length" s~length "over" len "- refusing to truncate silently")
        out=out||left(s,len)
      end
      when type="integer" | type="number" then out=out||self~encodeNumber(v,f,path||name)
      when type="boolean" then do
        if v~isA(.JsonBool) then out=out||v~value~?("Y","N")
        else out=out||(v==.true)~?("Y","N")
      end
      when type="array" then do
        if \v~isA(.JsonArray) then raise syntax 93.900 array("JSONB-024 field" path||name "must be an array")
        if v~items~items>f~get("count") then raise syntax 93.900 array("JSONB-025 field" path||name "has" v~items~items "items, OCCURS" f~get("count"))
        do item over v~items; out=out||self~encodeObject(item,f~get("fields"),path||name"."); end
        do i=v~items~items+1 to f~get("count")
          out=out||self~encodeObject(self~blankObject(f~get("fields")),f~get("fields"),path||name".")
        end
      end
      otherwise raise syntax 93.900 array("JSONB-026 unknown field type" type "for" path||name)
    end
  end
  return out
::method blankObject class; use arg fields
  o=.JsonObject~new
  do f over fields~items
    if f~get("type")="array" then o~put(f~get("name"),.JsonArray~new)
    else o~put(f~get("name"),self~defaultFor(f~get("type")))
  end
  return o
::method defaultFor class; use arg type
  select
    when type="string" then return ""
    when type="boolean" then return .JsonBool~new(.false)
    otherwise return 0
  end
::method encodeNumber class; use arg v,f,name
  len=f~get("length"); dec=f~get("decimals"); if dec==.nil then dec=0
  if \v~datatype("N") then raise syntax 93.900 array("JSONB-027 field" name "must be a number, got" v)
  scaled=(v*(10**dec))~format(,0)
  if (v*(10**dec))\=scaled then raise syntax 93.900 array("JSONB-028 field" name "value" v "has more than" dec "decimals - refusing to round silently")
  sign=""; digits=scaled
  if scaled<0 then do; sign="-"; digits=-scaled; end
  s=sign||right(digits,len-sign~length,"0")
  if s~length>len then raise syntax 93.900 array("JSONB-029 field" name "value" v "does not fit" len "digits")
  return s
::method decodeObject class; use arg ascii,ref,fields
  o=.JsonObject~new
  do f over fields~items
    name=f~get("name"); type=f~get("type")
    select
      when type="array" then do
        a=.JsonArray~new
        do i=1 to f~get("count"); a~append(self~decodeObject(ascii,ref,f~get("fields"))); end
        o~put(name,a)
      end
      otherwise do
        len=f~get("length"); raw=ascii~substr(ref["pos"],len); ref["pos"]+=len
        if raw~length<len then raise syntax 93.900 array("JSONB-030 record short at field" name)
        select
          when type="string" then o~put(name,raw~strip("T"))
          when type="boolean" then do
            if raw="Y" then o~put(name,.JsonBool~new(.true))
            else if raw="N" | raw=" " then o~put(name,.JsonBool~new(.false))
            else raise syntax 93.900 array("JSONB-031 boolean field" name "holds" raw "- expected Y or N")
          end
          otherwise do
            dec=f~get("decimals"); if dec==.nil then dec=0
            t=raw~strip
            if t="" then t="0"
            if \t~datatype("N") then raise syntax 93.900 array("JSONB-032 numeric field" name "holds" raw)
            o~put(name,(t/(10**dec))~format(,dec))
          end
        end
      end
    end
  end
  return o

::class CopybookGenerator public
::method generate class; use arg schema
  rec=schema~get("record"); if rec==.nil then rec="RECORD"
  lines=.array~new
  lines~append("      * Generated from JSON schema by JsonBoundary. Architecture: Tom Dyer.")
  lines~append("       01  "self~cobolName(rec)"-RECORD.")
  self~emit(lines,schema~get("fields"),2,"")
  return lines~makestring("L","0A"x)||"0A"x
::method emit class; use arg lines,fields,level,prefix
  do f over fields~items
    name=self~cobolName(prefix||f~get("name")); type=f~get("type")
    indent=copies(" ",5+level*3)
    select
      when type="array" then do
        lines~append(indent||level name "OCCURS" f~get("count") "TIMES.")
        self~emit(lines,f~get("fields"),level+1,"")
      end
      when type="string" then lines~append(indent||level name "PIC X("f~get("length")").")
      when type="boolean" then lines~append(indent||level name "PIC X(1).")
      otherwise do
        dec=f~get("decimals"); len=f~get("length")
        if dec==.nil | dec=0 then pic="PIC S9("len")"
        else pic="PIC S9("||(len-dec)||")V9("||dec||")"
        lines~append(indent||level name pic "DISPLAY.")
      end
    end
  end
::method cobolName class; use arg s
  out=""
  do i=1 to s~length
    c=s~subchar(i)~upper
    if c~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-")=0 then out=out||c
    else out=out||"-"
  end
  if out~length>30 then out=out~left(30)
  return out

/* MAS extension proposal: ops 1400-14FF hex (5120-5119+255), JSON range.
   Standalone gateway: handle(op,payload) -> reply string, errors named. */
::class JsonGateway public
::attribute schema; ::attribute codepage
::method init; expose schema codepage; use arg schema,codepage
  if codepage==.nil then codepage="CP037"
::method handle; expose schema codepage; use arg op,payload
  signal on syntax name failed
  select
    when op=5120 then return "OK "||.FlatRecord~jsonToFlat(payload,schema,codepage)~c2x
    when op=5121 then return "OK "||.FlatRecord~flatToJson(payload~x2c,schema,codepage)
    when op=5122 then do; .JsonParser~parse(payload); return "OK VALID"; end
    when op=5123 then return "OK "||.CopybookGenerator~generate(schema)
    otherwise return "ERR JSONB-040 unknown op" op "- JSON range is 5120-5123 (1400-1403 hex)"
  end
  failed: return "ERR" condition("O")~message
