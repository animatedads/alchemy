/* CageCore.cls - small things that all parts of the cage builder use.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
 * The routines for JSON text follow BenchJsonText.cls of Cornerman Bench (Claude (Opus 5.6)). */
::options digits 20
::requires "json.cls"
::routine cageRefuse public
  use strict arg code, detail; raise syntax 98.900 array(.CageRefusal~new(code, detail))
::routine cageWhy public                   /* the refusal in a condition; anything else is a fault of ours */
  use strict arg co
  if co~additional~isA(.array) then if co~additional~items > 0 then if co~additional[1]~isA(.CageRefusal) then return co~additional[1]
  where = ""; if co~traceback~isA(.list) then if co~traceback~items > 0 then where = co~traceback~makeArray[1]~strip
  return .CageRefusal~new("INTERNAL", "the cage builder failed (" || co~code || ")", where)
::class CageRefusal public
::attribute code get
::attribute detail get
::attribute where get
::method init; expose code detail where; use strict arg code, detail, where = ""
::method string; expose code detail; return code":" detail
::routine cageRead public                  /* a whole file, or .nil */
  use strict arg f; if \SysIsFile(f) then return .nil; s = .stream~new(f); if s~open("read") \== "READY:" then return .nil; t = ""; if s~chars > 0 then t = s~charIn(1, s~chars); s~close; return t
::routine cageReadSoon public              /* a file that is being replaced is away for a moment */
  use strict arg f; do 8; t = cageRead(f); if t \== .nil then if t \== "" then return t; call SysSleep 0.02; end; return .nil
::routine cageWrite public                 /* a file that is there as a whole or not at all */
  use strict arg f, t; s = .stream~new(f".tmp"); if s~open("write replace") \== "READY:" then return .false; s~charOut(t); s~close; if SysIsFile(f) then call SysFileDelete f; return .File~new(f".tmp")~renameTo(.File~new(f))
::routine cageJson public                  /* directories, arrays, texts; .true and .false as CageYes */
  use strict arg v
  if v == .nil then return "null"
  if v~isA(.array) then do; b = .MutableBuffer~new("["); do i = 1 to v~items; if i > 1 then b~append(","); b~append(cageJson(v[i])); end; return b~append("]")~string; end
  if v~isA(.CageYes) then return word("false true", v~is + 1)
  if v~isA(.CageNumber) then return v~string
  if v~isA(.directory) then do; b = .MutableBuffer~new("{"); n = 0; do k over v~allIndexes~sort; n += 1; if n > 1 then b~append(","); b~append(cageWord(k), ":", cageJson(v[k])); end; return b~append("}")~string; end
  return cageWord(v~string)
::class CageYes public; ::attribute is get; ::method init; expose is; use strict arg is
::class CageNumber public; ::method init; expose n; use strict arg n; n = format(n, , 0)~strip
::method string; expose n; return n
::routine cageWord public
  use strict arg t; plain = xrange("20"x, "7E"x)~changeStr('"', "")~changeStr("\", ""); if t~verify(plain) = 0 then return '"'t'"'
  b = .MutableBuffer~new('"'); i = 1; n = t~length
  do while i <= n
    j = t~verify(plain, , i); if j = 0 then do; b~append(t~substr(i)); leave; end
    if j > i then b~append(t~substr(i, j - i)); c = t~subchar(j); i = j + 1
    select
      when c == '"' then b~append('\"'); when c == "\" then b~append("\\"); when c == "0A"x then b~append("\n"); when c == "09"x then b~append("\t"); when c << " " | c == "7F"x then b~append("\u00", c~c2x)
      otherwise do; l = cageUtf8(t, j); if l = 0 then b~append("\\x", c~c2x); else do; b~append(t~substr(j, l)); i = j + l; end; end
    end
  end
  return b~append('"')~string
::routine cageUtf8 public                  /* bytes of the UTF-8 character at j, 0 when it is none */
  use strict arg t, j; a = t~subchar(j)~c2d; l = 0; if a >= 194 & a <= 223 then l = 2; else if a >= 224 & a <= 239 then l = 3; else if a >= 240 & a <= 244 then l = 4; if l = 0 | j + l - 1 > t~length then return 0
  v = a - word("0 192 224 240", l); do k = 1 to l - 1; d = t~subchar(j + k)~c2d; if d < 128 | d > 191 then return 0; v = v * 64 + d - 128; end
  if l = 3 & (v < 2048 | (v >= 55296 & v <= 57343)) then return 0; if l = 4 & (v < 65536 | v > 1114111) then return 0; return l
::routine cagePrintable public
  use strict arg t; b = .MutableBuffer~new; i = 1; do while i <= t~length; c = t~subchar(i); if c <<= "7F"x then do; b~append(c); i += 1; iterate; end; l = cageUtf8(t, i); if l = 0 then do; b~append("\x"c~c2x); i += 1; end; else do; b~append(t~substr(i, l)); i += l; end; end; return b~string
