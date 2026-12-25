/* BenchJsonText.cls - an answer of the bench as JSON text, for the page on a person's own computer.  In Cornerman the core
 * writes the JSON.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 25 December 2026.
 * Only the fields that BenchTools names are numbers or yes-or-no: a register 09 must not become 9.                 */
::requires "BenchService.cls"
::routine benchJson public
  use strict arg v,name=""
  if v==.nil then return "null"
  if v~isA(.array) then do
    b=.mutablebuffer~new("["); do i=1 to v~items; if i>1 then b~append(","); b~append(benchJson(v[i],name)); end
    return b~append("]")~string
  end
  if v~isA(.directory) then do
    b=.mutablebuffer~new("{"); n=0
    do k over v~allIndexes~sort; n=n+1; if n>1 then b~append(","); b~append(benchJsonWord(k),":",benchJson(v[k],k)); end
    return b~append("}")~string
  end
  if wordpos(name,.BenchTools~YESNO)>0 then return word("false true",(v=1)+1)
  if wordpos(name,.BenchTools~NUMBERS)>0 then if v~datatype("W") then return format(v,,0)~strip
  return benchJsonWord(v~string)
/* a text as a JSON string; a byte that is no part of a UTF-8 character stands as \xNN */
::routine benchJsonWord public
  use strict arg t
  plain=xrange("20"x,"7e"x)~changestr('"',"")~changestr("\","")
  if t~verify(plain)=0 then return '"'t'"'
  b=.mutablebuffer~new('"'); i=1; n=t~length
  do while i<=n
    j=t~verify(plain,,i)
    if j=0 then do; b~append(t~substr(i)); leave; end
    if j>i then b~append(t~substr(i,j-i))
    c=t~subchar(j); i=j+1
    select
      when c=='"' then b~append('\"')
      when c=="\" then b~append("\\")
      when c=="0a"x then b~append("\n")
      when c=="09"x then b~append("\t")
      when c<<" " | c=="7f"x then b~append("\u00",c~c2x)
      otherwise do
        long=benchUtf8(t,j)
        if long=0 then b~append("\\x",c~c2x)
        else do; b~append(t~substr(j,long)); i=j+long; end
      end
    end
  end
  return b~append('"')~string
::routine benchUtf8                        /* bytes of the UTF-8 character at j, 0 when it is none */
  use strict arg t,j
  a=t~subchar(j)~c2d; long=0; v=0
  if a>=194 & a<=223 then do; long=2; v=a-192; end
  else if a>=224 & a<=239 then do; long=3; v=a-224; end
  else if a>=240 & a<=244 then do; long=4; v=a-240; end
  if long=0 | j+long-1>t~length then return 0
  do k=1 to long-1
    d=t~subchar(j+k)~c2d
    if d<128 | d>191 then return 0
    v=v*64+d-128
  end
  if long=3 & (v<2048 | (v>=55296 & v<=57343)) then return 0
  if long=4 & (v<65536 | v>1114111) then return 0
  return long
