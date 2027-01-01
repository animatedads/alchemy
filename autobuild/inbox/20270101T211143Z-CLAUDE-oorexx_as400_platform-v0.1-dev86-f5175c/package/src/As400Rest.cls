/* As400Rest.cls - a program, or an SQL statement, as a web service: REST with JSON, after the idea of IBM's Integrated Web Services.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * ScriptAlias /web/services/ /www/NAME/webservices/services/ makes /web/services/stock/... a service, and stock.service there says what it does:
 *   GET /{item}                     a method and a path; {item} is a value
 *     PROGRAM WEB/PRICE             or SQL SELECT ... with ? for each value, or ROW SELECT ...: one row, or 404
 *     INPUT ITEM QTY                from the path, the query or the JSON that was sent, in this order; without the line: what the path has
 *     OUTPUT PRICE TEXT             without the line: every parameter that is no input
 *     STATUS RC                     the parameter that holds the status of HTTP
 * NAME?openapi says in the words of OpenAPI 3.0 what a service has.
 * What a parameter is, character or number, or a list of them (DIM), the program says itself.  The file is ours; IBM keeps its description as PCML and properties. */
::requires "As400Core.cls"
::requires "As400Http.cls"
::requires "As400Services.cls"
::requires "As400Columns.cls"
::requires "As400Bytes.cls"
::requires "As400Emulator.cls"

::class As400RestService public inherit As400Module
::attribute name get
::attribute operations get                 /* .Array of .Directory METHOD PARTS KIND WHAT INPUT OUTPUT STATUS */
::method init
  expose name operations
  use strict arg name, text
  operations = .array~new; o = .nil; n = 0
  do l over text~changeStr("0D"x, "")~makeArray("0A"x)
    n += 1; l = l~translate(" ", "09"x)~strip; if l == "" | l~left(1) == "#" then iterate; parse var l w rest; u = w~upper; rest = rest~strip
    if wordPos(u, "GET POST PUT DELETE") > 0 then do
      if o \== .nil then if \o~hasIndex("KIND") then self~wrong(n, "the operation before this one has neither PROGRAM nor SQL"); if rest~left(1) \== "/" | rest~words \= 1 then self~wrong(n, u "needs a path that begins with /")
      o = .directory~new; o["METHOD"] = u; o["PARTS"] = self~parts(rest); o["PATH"] = rest; o["INPUT"] = .nil; o["OUTPUT"] = .nil; o["STATUS"] = ""; operations~append(o); iterate
    end
    if o == .nil then self~wrong(n, "a method and a path come first: GET /{item}"); if rest == "" then self~wrong(n, w "needs a value")
    select case u
      when "PROGRAM", "SQL", "ROW" then do
        if o~hasIndex("KIND") then self~wrong(n, "an operation has one PROGRAM, SQL or ROW"); o["KIND"] = u
        if u == "PROGRAM" then do; parse upper var rest lib "/" pgm; if pgm == "" then self~wrong(n, "PROGRAM takes LIBRARY/NAME"); o["WHAT"] = .array~of(as400Name(lib, "library name"), as400Name(pgm, "program name")); end; else o["WHAT"] = rest
      end
      when "INPUT", "OUTPUT" then o[u] = rest~upper~makeArray(" ")
      when "STATUS" then o["STATUS"] = rest~upper
      otherwise self~wrong(n, "the word" w "is not known")
    end
  end
  if o == .nil then self~wrong(n, "there is no operation"); if \o~hasIndex("KIND") then self~wrong(n, "the last operation has neither PROGRAM nor SQL")
::method wrong private
  expose name
  use strict arg n, text
  call as400Escape "ALC0111", "Service" name", line" n":" text"."
::method parts private
  use strict arg path
  out = .array~new; do x over path~makeArray("/"); if x \== "" then out~append(x); end; return out
::method find                              /* -> .Array(operation, .Directory of values), .nil: no such path, or a text: the methods that this path has */
  expose operations
  use strict arg method, path
  p = self~parts(path); other = ""
  do o over operations
    q = o["PARTS"]; if q~items \= p~items then iterate; v = .directory~new; fits = .true
    do i = 1 to q~items; if q[i]~left(1) == "{" & q[i]~right(1) == "}" then v[q[i]~substr(2, q[i]~length - 2)~upper] = p[i]; else if q[i] \== p[i] then fits = .false; end
    if \fits then iterate; if o["METHOD"] == method then return .array~of(o, v); if other~wordPos(o["METHOD"]) = 0 then other = other o["METHOD"]
  end
  if other == "" then return .nil; return other~strip

::method openApi                           /* OpenAPI 3.0, as JSON.  What an SQL statement gives is not described */
  expose name operations
  use strict arg job, base
  paths = .directory~new; order = .array~new
  do o over operations
    p = base || o["PATH"]~strip("T", "/"); if \paths~hasIndex(p) then do; paths[p] = .array~new; order~append(p); end
    types = .directory~new; sig = .nil; if o["KIND"] == "PROGRAM" then do; sig = .As400RestCall~checked(job, o)[2]; do t over sig; types[t[1]] = self~schema(t); end; end
    in = .As400RestCall~inputsOf(o); inPath = .set~new; do x over o["PARTS"]; if x~left(1) == "{" then inPath~put(x~substr(2, x~length - 2)~upper); end; params = .array~new; body = .array~new; need = .array~new
    do x over in
      parse var x n ":" kind; s = types[n]; if s == .nil then s = '{"type":"'word("string number", 1 + (kind == "NUMBER"))'"}'
      if inPath~hasIndex(n) then do; q = n; do y over o["PARTS"]; if y~upper == "{"n"}" then q = y~substr(2, y~length - 2); end; params~append('{"name":'as400JsonText(q)',"in":"path","required":true,"schema":'s'}'); end
      else if o["METHOD"] == "GET" | o["METHOD"] == "DELETE" then params~append('{"name":'as400JsonText(n~lower)',"in":"query","required":true,"schema":'s'}'); else do; body~append(as400JsonText(n~lower)":"s); need~append(as400JsonText(n~lower)); end
    end
    t = '"parameters":['params~makeString("L", ",")']'; if body~items > 0 then t = t',"requestBody":{"required":true,"content":{"application/json":{"schema":{"type":"object","required":['need~makeString("L", ",")'],"properties":{'body~makeString("L", ",")'}}}}}'
    r = '{"type":"object"}'; if sig \== .nil then do; w = .array~new; do y over sig; if y[1] == o["STATUS"] then iterate; if o["OUTPUT"] == .nil then yes = \in~hasItem(y[1]); else yes = o["OUTPUT"]~hasItem(y[1]); if yes then w~append(as400JsonText(y[1]~lower)":"types[y[1]]); end; r = '{"type":"object","properties":{'w~makeString("L", ",")'}}'; end; else if o["KIND"] == "SQL" & o["WHAT"]~word(1)~upper == "SELECT" then r = '{"type":"array","items":{"type":"object"}}'
    paths[p]~append('"'o["METHOD"]~lower'":{'t',"responses":{"200":{"description":"Done","content":{"application/json":{"schema":'r'}}},"400":{"description":"A value is missing or does not fit"}}}')
  end
  out = .array~new; do p over order; out~append(as400JsonText(p)":{"paths[p]~makeString("L", ",")"}"); end; return '{"openapi":"3.0.3","info":{"title":'as400JsonText(name)',"version":"1"},"paths":{'out~makeString("L", ",")'}}'
::method schema private
  use strict arg t
  if t[2] == "C" then s = '{"type":"string","maxLength":'t[3]'}'; else if t[4] > 0 then s = '{"type":"number"}'; else s = '{"type":"integer"}'; if t[5] > 1 then s = '{"type":"array","maxItems":'t[5]',"items":'s'}'; return s

/* ---- one request ---- */
::class As400RestCall public inherit As400Module
::method checked class                     /* the program of an operation and its parameters, or an escape */
  use strict arg j, o
  l = j~system~library(o["WHAT"][1]); p = .nil; if l \== .nil then p = l~find(o["WHAT"][2], "*PGM"); if p == .nil then call as400Escape "CPF9801", "Object" o["WHAT"][1]"/"o["WHAT"][2] "type *PGM not found."
  p~require(j, "*OBJOPR *EXECUTE"); types = as400Signature(j, p); known = .set~new; do t over types; known~put(t[1]); end
  do n over .array~of(self~inputsOf(o), o["OUTPUT"], .array~of(o["STATUS"])); if n == .nil then iterate; do x over n; if x \== "" & \known~hasIndex(x) then call as400Escape "ALC0111", p~qualified "has no parameter" x"."; end; end
  return .array~of(p, types)
::method init
  expose server peer request way
  use strict arg server, peer, request, way
::method answer
  expose server peer request way
  use strict arg who
  system = server~system; i = system~streams; j = system~newJob(server~instance, who, "BATCH"); jobs = server~web~subsystem~jobs; jobs~append(j); signal on syntax name refused; a = self~made(i, j); system~harden; signal leave
refused:
  m = as400Caught(condition("O")); server~complain(peer, request~method request~path":" m~string); s = 500; if wordPos(m~id, "CPF9802 CPF2182 CPF2189 CPFA09C") > 0 then s = 403; a = self~said(s, "The service did not do it.")
leave:
  jobs~removeItem(j); server~web~over(j); return a
::method said private
  use strict arg status, text
  return .As400HttpAnswer~new(status, "application/json", '{"error":'as400JsonText(text)'}'"0A"x)~add("Cache-Control", "no-store")
::method made private
  expose request way
  use strict arg i, j
  r = request; real = way[2]; base = real~left(real~lastPos("/webservices/services/") + 21); rest = real~substr(base~length + 1); parse var rest name "/" path; if name == "" | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") > 0 then return self~said(404, "There is no such service.")
  h = i~find(base || name".service", j); if \h[2] then return self~said(404, "There is no such service."); if \i~may(h, j, 4) then call as400Escape "CPFA09C", h[3]
  m = r~method; if m == "HEAD" then m = "GET"; service = .As400RestService~new(name, i~bytesOf(h)); if m == "GET" & path == "" & r~query~lower == "openapi" then return .As400HttpAnswer~new(200, "application/json", service~openApi(j, way[3]name)"0A"x)~add("Cache-Control", "no-store")
  x = service~find(m, path); if x == .nil then return self~said(404, "The service has no such path."); if x~isA(.String) then return self~said(405, "The path has other methods.")~add("Allow", x~changeStr(" ", ", "))
  o = x[1]; values = x[2]; f = .directory~new; do p over r~query~makeArray("&"); parse var p k "=" v; if k \== "" then f[as400Unescaped(k, .true)~upper] = as400Unescaped(v, .true); end
  if r~body \== "" then do                 /* JSON only: a page of another site cannot send that without being asked first */
    parse lower value r~header("content-type") with t ";" .; if t~strip \== "application/json" then return self~said(415, "The body has to be application/json.")
    signal on syntax name badJson; d = .As400JsonReader~new(r~body)~value; signal on syntax; if \d~isA(.directory) then return self~said(400, "The body has to be one JSON object."); do k over d~allIndexes; if \f~hasIndex(k~upper) then f[k~upper] = d[k]; end
  end
  do k over f~allIndexes; if \values~hasIndex(k) then values[k] = f[k]; end
  if o["KIND"] == "PROGRAM" then return self~program(j, o, x[1], values); return self~sql(j, o, values)
badJson: return self~said(400, "The body is no JSON:" as400Caught(condition("O"))~text)
syntax: raise propagate
::method inputsOf class                    /* the names of an operation's values, and .true for those that are numbers */
  use strict arg o
  if o["INPUT"] \== .nil then return o["INPUT"]; out = .array~new; do p over o["PARTS"]; if p~left(1) == "{" then out~append(p~substr(2, p~length - 2)~upper); end; return out
::method program private
  use strict arg j, o, op, values
  c = self~class~checked(j, o); p = c[1]; types = c[2]; in = self~class~inputsOf(o); args = .array~new
  do t over types
    number = t[2] \== "C"; v = ""; if number then v = 0
    if t[5] > 1 then do                    /* a list: what is not given is blank or 0 */
      list = .array~new; if in~hasItem(t[1]) then do; list = values[t[1]]; if list == .nil then return self~said(400, "The value" t[1]~lower "is missing."); if \list~isA(.Array) then return self~said(400, "The value" t[1]~lower "has to be a list."); if list~items > t[5] then return self~said(400, "The list" t[1]~lower "has more than" t[5] "values."); end
      b = ""; do k = 1 to t[5]; x = v; if k <= list~items then do; x = list[k]; if x == .nil then return self~said(400, "The value" t[1]~lower k "has to be a text or a number."); why = self~unfit(t, x, t[1]~lower k); if why \== "" then return self~said(400, why); end; b = b || self~stored(t, x); end
      a = .As400Argument~new(""); a~bytes = b; args~append(a); iterate
    end
    if in~hasItem(t[1]) then do
      v = values[t[1]]; if v == .nil then return self~said(400, "The value" t[1]~lower "is missing."); why = self~unfit(t, v, t[1]~lower); if why \== "" then return self~said(400, why)
      if number then do; numeric digits 40; v = format(v, , t[4])~strip; end
      else do; a = .As400Argument~new(v); a~bytes = self~stored(t, v); args~append(a); iterate; end
    end
    args~append(.As400Argument~new(v, \number))
  end
  back = j~callFor(p, args); out = .array~new; status = 200; want = o["OUTPUT"]
  do i = 1 to types~items
    t = types[i]; v = back[i]; if t[1] == o["STATUS"] then do; if v~datatype("W") then if v >= 200 & v <= 599 then status = v + 0; iterate; end
    if want == .nil then yes = \in~hasItem(t[1]); else yes = want~hasItem(t[1]); if \yes then iterate
    if t[5] > 1 then do; l = .array~new; do k = 0 to t[5] - 1; b = v~substr(k * t[6] + 1, t[6]); if t[2] == "C" then l~append(as400JsonText(as400From037(b)~strip("T"))); else l~append(as400JsonValue(as400BytesNumber(b, t[2], t[4]), .true)); end; out~append(as400JsonText(t[1]~lower)":["l~makeString("L", ",")"]"); end
    else out~append(as400JsonText(t[1]~lower)":"as400JsonValue(v, t[2] \== "C"))
  end
  return .As400HttpAnswer~new(status, "application/json", "{"out~makeString("L", ",")'}'"0A"x)~add("Cache-Control", "no-store")
::method unfit private                     /* why the value is none for the parameter, or "" */
  use strict arg t, v, name
  if \v~isA(.String) then return "The value" name "has to be a text or a number."
  if t[2] \== "C" then do; if \v~datatype("N") then return "The value" name "has to be a number."; numeric digits 40; if abs(v) * 10 ** t[4] >= 10 ** self~most(t) then return "The value" name "is too large."; if t[2] == "I" & v < 0 then return "The value" name "has to be 0 or more."; return ""; end
  b = as400To037(v); if b~verify("3F"x, "M") > 0 & v~pos("1A"x) = 0 | v~verify(xrange("00"x, "1F"x), "M") > 0 then return "The value" name "has a character that the program cannot take."; if b~length > t[3] then return "The value" name "is longer than" t[3] "characters."; return ""
::method stored private
  use strict arg t, v
  if t[2] == "C" then return as400To037(v)~left(t[3], "40"x); return as400NumberBytes(v, t[2], t[3], t[4], t[6])
::method most private                      /* digits that it can hold, those behind the point too */
  use strict arg t
  if t[2] == "B" | t[2] == "I" then return word("4 9 18", wordPos(t[3], "2 4 8")); return t[3]
::method sql private
  use strict arg j, o, values
  p = .array~new
  do n over self~class~inputsOf(o)
    parse var n n ":" type; v = values[n]; if v == .nil then return self~said(400, "The value" n~lower "is missing."); if \v~isA(.String) then return self~said(400, "The value" n~lower "has to be a text or a number.")
    if type == "NUMBER" then do; if \v~datatype("N") then return self~said(400, "The value" n~lower "has to be a number."); v = .As400SqlNumber~new(v); end; p~append(v)
  end
  a = .As400SqlSession~new(j)~execute(o["WHAT"], p); if \a~isQuery then return .As400HttpAnswer~new(200, "application/json", '{"rows":'max(0, a~updateCount)'}'"0A"x)~add("Cache-Control", "no-store")
  rows = .array~new; do r over a~rows
    f = .array~new; i = 0; do c over a~columns; i += 1; n = c~alias; if n == "" then n = c~name; v = r[i]; f~append(as400JsonText(n~lower)":"as400JsonValue(v, wordPos(c~typeName, "DECIMAL NUMERIC SMALLINT INTEGER BIGINT") > 0)); end; rows~append("{"f~makeString("L", ",")"}"); if o["KIND"] == "ROW" then leave
  end
  if o["KIND"] == "ROW" then do; if rows~items = 0 then return self~said(404, "There is none."); t = rows[1]; end; else t = "["rows~makeString("L", ",")"]"; return .As400HttpAnswer~new(200, "application/json", t"0A"x)~add("Cache-Control", "no-store")

/* ---- the parameters of a program -> .Array of .Array(name, C P Z B or I (unsigned), length or digits, decimals, how many, bytes of one) ---- */
::routine as400Signature public
  use strict arg job, program
  known = .local~as400.signatures; if known == .nil then do; known = .identityTable~new; .local~as400.signatures = known; end; x = known[program]; if x \== .nil then return x
  if program~language == "ibm-pli" then do; x = .array~new; do t over program~parameters; x~append(.array~of(t[1], t[2], t[3], t[4], 1, t[3])); end; end; else do
    x = .array~new; cpu = .As400CallUnit~new(job, program)~build~cpu
    do o over as400Places(cpu)
      inner = .array~new; do z over cpu~objects; if z~kind = 1, z~based = 1, z~base == o~base, z \== o then inner~append(z); end      /* an array is an object of all its bytes, .A.NAME, and the array over it */
      if inner~items = 1 & o~name~left(3) == ".A." then if inner[1]~elements > 1 & inner[1]~place = 0 & inner[1]~each = inner[1]~length then do; o = inner[1]; inner~empty; end
      n = o~name~strip("L", "&")~upper; if inner~items > 0 then call as400Escape "ALC0111", program~qualified":" n~changeStr(".A.", "") "is a data structure, which a service cannot have here."; e = max(1, o~elements)
      select case o~type; when 4 then x~append(.array~of(n, "C", o~length, 0, e, o~length)); when 3 then x~append(.array~of(n, "P", o~digits, o~fraction, e, o~length)); when 2 then x~append(.array~of(n, "Z", o~digits, o~fraction, e, o~length)); when 0 then x~append(.array~of(n, "B", o~length, 0, e, o~length)); when 10 then x~append(.array~of(n, "I", o~length, 0, e, o~length)); otherwise call as400Escape "ALC0111", program~qualified":" n "is of a type that a service cannot have here."; end
    end
  end
  do t over x; if t[2] == "?" | t[3] == "*" then call as400Escape "ALC0111", program~qualified":" t[1] "has no fixed length or a type that a service cannot have here."; end; if known~items > 500 then known~empty; known[program] = x; return x

/* ---- JSON ---- */
::routine as400JsonText public
  use strict arg t
  t = t~string~changeStr("\", "\\")~changeStr('"', '\"')~changeStr("0A"x, "\n")~changeStr("0D"x, "\r")~changeStr("09"x, "\t"); if t~verify(xrange("00"x, "1F"x), "M") > 0 then do; o = ""; do i = 1 to t~length; c = t~subChar(i); if c << " " then c = "\u00"c2x(c); o = o || c; end; t = o; end; return '"'t'"'
::routine as400JsonValue public
  use strict arg v, number
  if v == .nil then return "null"; if \number | \v~datatype("N") then return as400JsonText(v~strip("T")); numeric digits 40; n = (v + 0)~string; if n~left(1) == "." then n = "0"n; return n
/* objects are directories, arrays .Array, numbers and texts strings, null .nil */
::class As400JsonReader public inherit As400Module
::attribute value get
::method init
  expose t at value
  use strict arg t
  at = 1; value = self~next(1); self~blanks; if at <= t~length then self~wrong("something stands behind its end")
::method wrong private
  expose at
  use strict arg text
  call as400Escape "ALC0112", text", at character" at
::method blanks private
  expose t at
  k = t~verify(" " || "090A0D"x, "N", at); if k = 0 then at = t~length + 1; else at = k
::method next private
  expose t at
  use strict arg depth
  if depth > 20 then self~wrong("it is too deep"); self~blanks; c = t~substr(at, 1)
  select
    when c == '"' then return self~text
    when c == "{" then do
      d = .directory~new; at += 1; self~blanks; if t~substr(at, 1) == "}" then do; at += 1; return d; end
      do forever; self~blanks; if t~substr(at, 1) \== '"' then self~wrong("a name is wanted"); k = self~text; self~blanks; if t~substr(at, 1) \== ":" then self~wrong("a colon is wanted"); at += 1; d[k] = self~next(depth + 1); self~blanks; e = t~substr(at, 1); at += 1; if e == "}" then return d; if e \== "," then self~wrong("a comma is wanted"); end
    end
    when c == "[" then do
      a = .array~new; at += 1; self~blanks; if t~substr(at, 1) == "]" then do; at += 1; return a; end
      do forever; a~append(self~next(depth + 1)); self~blanks; e = t~substr(at, 1); at += 1; if e == "]" then return a; if e \== "," then self~wrong("a comma is wanted"); end
    end
    otherwise
      e = t~verify("+-.0123456789abcdefghijklmnopqrstuvwxyzE", "N", at); if e = 0 then e = t~length + 1; w = t~substr(at, e - at); if w == "" then self~wrong("a value is wanted")
      select case w; when "true" then v = "1"; when "false" then v = "0"; when "null" then v = .nil; otherwise do; v = w; if \w~datatype("N") | w~left(1) == "+" | w~left(1) == "." | w~right(1) == "." then self~wrong("'"w"' is no value"); end; end; at = e; return v
  end
::method text private
  expose t at
  o = .MutableBuffer~new; at += 1
  do forever
    k = t~verify('"\' || xrange("00"x, "1F"x), "M", at); if k = 0 then self~wrong("a text has no end"); o~append(t~substr(at, k - at)); c = t~subChar(k); at = k + 1; if c == '"' then return o~string; if c \== "\" then self~wrong("a text has a control character"); c = t~substr(at, 1); at += 1; k = '"\/bfnrt'~pos(c); if k > 0 & c \== "" then do; o~append(('"\/' || "080C0A0D09"x)~subChar(k)); iterate; end
    if c \== "u" then self~wrong("\"c "is not known"); n = self~code; if n >= 55296 & n <= 56319 then do; if t~substr(at, 2) \== "\u" then self~wrong("half a character"); at += 2; m = self~code; if m < 56320 | m > 57343 then self~wrong("half a character"); n = 65536 + (n - 55296) * 1024 + m - 56320; end; else if n >= 56320 & n <= 57343 then self~wrong("half a character")
    select; when n < 128 then o~append(d2c(n)); when n < 2048 then o~append(d2c(192 + n % 64), d2c(128 + n // 64)); when n < 65536 then o~append(d2c(224 + n % 4096), d2c(128 + n % 64 // 64), d2c(128 + n // 64)); otherwise o~append(d2c(240 + n % 262144), d2c(128 + n % 4096 // 64), d2c(128 + n % 64 // 64), d2c(128 + n // 64)); end
  end
::method code private
  expose t at
  h = t~substr(at, 4); if h~verify("0123456789ABCDEFabcdef") > 0 then self~wrong("\u needs four hexadecimal digits"); at += 4; return x2d(h)
