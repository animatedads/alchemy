/* As400Apis.cls - programs of QSYS that a program calls: user spaces, data queues, a list of objects.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Parameters and formats after IBM's descriptions of the APIs.
 * The emulator calls no program of the host.  So each API is a small CL program, made here from one line of a table and put beside the caller's.
 * It takes the parameters by address, as any program does, and hands their bytes to the platform; what comes back it writes into them.
 * Nothing of the emulator is changed. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Types.cls"
::requires "As400Crypto.cls"
::requires "As400ClText.cls"
::requires "As400Bytes.cls"
::options digits 40

/* NAME, then a parameter each:  NAME width   ?NAME width: may be left out   <NAME LEN width: bytes in, as many as LEN says   >NAME: bytes out   ?ERR: the error code */
::class As400Apis public
::constant TABLE "QUSCRTUS|NAME 20|ATTR 10|SIZE 4|INIT 1|AUT 10|TEXT 50|?REPLACE 10|?ERR/QUSCHGUS|NAME 20|POS 4|LEN 4|<DATA LEN|FORCE 1|?ERR/QUSRTVUS|NAME 20|POS 4|LEN 4|>DATA|?ERR/QUSDLTUS|NAME 20|?ERR/QUSLOBJ|NAME 20|FORMAT 8|OBJECT 20|TYPE 10|?ERR/QSNDDTAQ|NAME 10|LIB 10|LEN 3|<DATA LEN|?KEYLEN 2|<?KEY KEYLEN|?ASYNC 10|?JRNE 10/QRCVDTAQ|NAME 10|LIB 10|>LEN|>DATA|WAIT 3|?ORDER 2|?KEYLEN 2|<>?KEY KEYLEN|?SENDLEN 2|>?SENDER|?RMV 10|?ROOM 3|?ERR/QCLRDTAQ|NAME 10|LIB 10|?ORDER 2|?KEYLEN 2|<?KEY KEYLEN|?ERR/QWCRDTAA|>DATA|LEN 4|NAME 20|POS 4|SIZE 4|?ERR/QMHQRDQD|>DATA|LEN 4|FORMAT 8|NAME 20|?ERR/QMHRDQM|>DATA|LEN 4|FORMAT 8|NAME 20|<SEL SELLEN|SELLEN 4|SELFORMAT 8|ERR"
::constant MOST 4096                       /* the emulator's longest argument */
::attribute made class
::method init class
  self~made = .directory~new
::method knows class
  use strict arg name
  return ("/"self~TABLE)~pos("/"name"|") > 0
::method program class                     /* the CL program of an API, as an object in QSYS that is not on the list of QSYS */
  use strict arg name, qsys, count = (self~limit(name)), called = (name)       /* called: the name in this source; two calls with different numbers of parameters need two */
  p = .As400Program~new(called, name count, "ibm-cl", self~source(name, count)~lines); p~library = qsys; p~public = "*USE"; p~owner = "QSYS"; return p
::method stands class                      /* is a program one of these stand-ins? */
  use strict arg program, qsys
  return program~library == qsys & program~language == "ibm-cl"
/* The calls of APIs in a program -> .Array of .Array(line, name, number of parameters) */
::method calls class
  use strict arg program
  out = .array~new; l = program~lines
  if program~language == "ibm-cl" then do i = 1 to l~items
    b = as400Bare(l[i]); if b~pos("CALL") = 0 then iterate; t = .array~new
    do k = i to l~items; t~append(l[k]); c = l[k]~strip("T")~right(1); if c \== "+" & c \== "-" then leave; end
    do s over as400ClStatements(t)[1]
      if s~word(1)~upper \== "CALL" then iterate; u = s~upper~translate("  ", "()"); n = u~word(2); if n == "PGM" then n = u~word(3); n = n~substr(n~pos("/") + 1); if \self~knows(n) then iterate
      a = s~subWord(2); p = as400Bare(a)~pos("PARM("); if p > 0 then do; a = a~substr(p + 5); a = a~left(max(1, as400Bare(a)~lastPos(")")) - 1); end; else do; p = a~pos("("); if p > 0 then do; a = a~substr(p + 1); a = a~left(max(1, as400Bare(a)~lastPos(")")) - 1); end; else a = ""; end
      out~append(.array~of(i, n, as400ClItems(a)))
    end
  end
  else if program~language~abbrev("ibm-rpg") then do
    parse value "28 5 33 10 43 6 18 10" with o ol f fl r rl one onel; if program~language == "ibm-rpgle" then parse value "26 10 36 14 50 14 12 14" with o ol f fl r rl one onel
    do i = 1 to l~items
      u = l[i]~upper; if u~substr(6, 1) \== "C" | u~substr(7, 1) == "*" | u~substr(o, ol)~word(1)~left(4)~strip("T", "(") \== "CALL" then iterate; n = u~substr(f, fl)~strip~strip("B", "'"); if \self~knows(n) then iterate
      k = i; list = u~substr(r, rl)~strip; if list \== "" then do j = 1 to l~items; w = l[j]~upper; if w~substr(6, 1) == "C" & w~substr(7, 1) \== "*" & w~substr(o, ol)~strip == "PLIST" & w~substr(one, onel)~strip == list then k = j; end
      c = 0; do j = k + 1 to l~items; w = l[j]~upper; if w~substr(7, 1) == "*" | w = "" then iterate; if w~substr(6, 1) == "C" & w~substr(o, ol)~strip == "PARM" then c += 1; else leave; end
      out~append(.array~of(i, n, c))
    end
  end
  return out
::method alias class                       /* the name of the stand-in for this number of parameters: as long as the API's own, so no column moves */
  use strict arg name, count
  return name~left(name~length - 1) || d2c(c2d("@") + count + 1)~translate("#$", "@A")
/* stand-ins that are not in the table: a program brings them with it (As400CicsText.cls) */
::method learn class
  expose learned
  use strict arg name, parts, class, meta
  if \var("LEARNED") then learned = .directory~new; if learned[name] == .nil then learned[name] = .array~of(parts, class, meta)
::method metaOf class
  expose learned
  use strict arg name
  return learned[name][3]
::method callFor class                     /* one call of it */
  expose learned
  use strict arg program
  c = .As400ApiCall; if var("LEARNED") then if learned[program~text~word(1)] \== .nil then c = learned[program~text~word(1)][2]; return c~new(program)
::method line class
  expose learned
  use strict arg name
  if var("LEARNED") then if learned[name] \== .nil then return learned[name][1]
  do x over self~TABLE~makeArray("/"); if x~abbrev(name"|") then return x~makeArray("|")~section(2); end
::method limit class                       /* parameters */
  use strict arg name
  return self~line(name)~items
::method least class
  use strict arg name
  n = 0; do x over self~line(name); if x~word(1)~pos("?") = 0 then n += 1; end; return n
::method source class                      /* -> .Directory LINES and STEPS: the number of a hand over -> what it is for */
  use strict arg name, count
  if self~made[name count] \== .nil then return self~made[name count]
  p = self~line(name); missing = p~section(count + 1); p = p~section(1, max(count, self~least(name))); l = .array~new; steps = .directory~new; d = .array~new; call = ""; scalars = ""; ask = .array~new; error = ""; names = ""
  do i = 1 to p~items
    n = p[i]~word(1); may = n~pos("?") > 0; in = n~pos("<") > 0; out = n~pos(">") > 0; n = n~translate("   ", "?<>")~strip; v = "&P"i; call = call v
    width = p[i]~word(2); if n == "ERR" then width = 272; else if in | out then width = self~MOST; if n == "KEY" then width = 256; if n == "LEN" & out then width = 3; if n == "SENDER" then width = 44
    d~append("DCL" v "*CHAR" width)
        if n == "ERR" then do; d~append("DCL &V *CHAR 4"); ask~append("CHGVAR &V %SST("v "1 4)"); scalars = scalars "ERR(&V)"; names = names n; end
    else if \in & \out then do; scalars = scalars n"("v")"; names = names n; end
    if n == "ERR" then error = i
  end
  l~append("PGM PARM("call~strip")"); l~appendAll(d); l~append("DCL &C *CHAR 256"); do x over .array~of("&M", "&N", "&AT", "&L", "&X"); l~append("DCL" x "*DEC (9 0)"); end; l~append("DCL &E *CHAR 64"); l~appendAll(ask)
  k = 1; steps[k] = .array~of("BEGIN", names~strip); l~append("QAPI OP(1)"scalars)
  do i = 1 to p~items
    n = p[i]~word(1); if n~pos("<") = 0 then iterate; may = n~pos("?") > 0; n = n~translate("   ", "?<>")~strip
    k += 1; steps[k] = .array~of("SIZE", n); l~append("QAPI OP("k") RTNN(&N)"); l~append("CHGVAR &AT 1"); l~append("DOWHILE (&N *GT 0)"); l~append("CHGVAR &M &N"); l~append("IF (&M *GT 256) (CHGVAR &M 256)"); l~append("CHGVAR &C %SST(&P"i "&AT &M)")
    k += 1; steps[k] = .array~of("IN", n); l~append("QAPI OP("k") C(&C)"); l~append("CHGVAR &AT (&AT + &M)"); l~append("CHGVAR &N (&N - &M)"); l~append("ENDDO")
  end
  k += 1; steps[k] = .array~of("DO", ""); l~append("QAPI OP("k") RTNE(&E) RTNL(&L)"); if error \== "" then l~append("IF (&L *GT 0) (CHGVAR %SST(&P"error "1 &L) &E)")
  do i = 1 to p~items
    n = p[i]~word(1); if n~pos(">") = 0 then iterate; n = n~translate("   ", "?<>")~strip; k += 1; steps[k] = .array~of("OUT", n); l~append("CHGVAR &AT 1"); l~append("CHGVAR &M 1"); l~append("DOWHILE (&M *GT 0)"); l~append("QAPI OP("k") RTNC(&C) RTNM(&M)"); l~append("IF (&M *GT 0) (CHGVAR %SST(&P"i "&AT &M) &C)"); l~append("CHGVAR &AT (&AT + &M)"); l~append("ENDDO")
  end
  l~append("ENDPGM"); lines = .array~new; do x over l; lines~append("  " || x); end
  r = .directory~new; r["LINES"] = lines; r["STEPS"] = steps; h = .array~new; do x over p; h~append(x~word(1)~translate("   ", "?<>")~strip); end; r["HERE"] = h; r["PARSED"] = as400ClStatements(lines); self~made[name count] = r; return r

/* ---- one call of an API: what the CL program hands over, step by step ---- */
::class As400ApiCall public inherit As400Module
::attribute name get
::method init
  expose name given parts out count program
  use strict arg program
  parse value program~text with name count; given = .directory~new; parts = .directory~new; out = .directory~new
::attribute program get
::method step                              /* -> .Directory of BYTES and VALUES; what is wrong goes on as an escape message, unless the caller has an error code */
  expose name given parts out count
  use strict arg job, text
  source = .As400Apis~source(name, count); n = text~substr(text~pos("OP(") + 3); n = n~left(n~pos(")") - 1); s = source~steps[n + 0]; b = .directory~new; v = .directory~new
  do t over source~parsed[1]; if t~abbrev("QAPI OP("n")") then statement = t; end; r = as400ClMatch(text~strip("T"), 1, as400ClParts(statement, source~parsed[2]), 1)
  if r~items \= 1 then raise syntax 93.900 array("The parameters of" name "cannot be read; ways to read them:" r~items); r = r[1]
  select case s[1]
    when "BEGIN" then do; given~empty; parts~empty; out~empty; i = 0; do w over s[2]~makeArray(" "); i += 1; given[w] = r[i]; end; do w over source~here; given["HERE."w] = 1; end; end
    when "SIZE" then do; size = 0; if self~has(s[2]) then size = self~lengthOf(s[2]); if s[2] == "KEY" & size > 256 | size > .As400Apis~MOST then call as400Escape "ALC0079", name "takes up to" word("4096 256", 1 + (s[2] == "KEY")) "bytes here, not" size"."; given["SIZE."s[2]] = size; parts[s[2]] = ""; v["RTNN"] = size; end
    when "IN" then parts[s[2]] = parts[s[2]] || as400BytesOf(r[1])~left(min(256, given["SIZE."s[2]] - parts[s[2]]~length), "40"x)
    when "DO" then do
      e = ""; signal on syntax name wrong; self~carryOut(job); if self~has("ERR") then if self~number("ERR") >= 8 then e = self~bytes("ERR", 4)"00000000"x; signal answer
    end
    otherwise do; o = out[s[2]]; if o == .nil then o = ""; c = o~left(min(256, o~length)); out[s[2]] = o~substr(c~length + 1); b["RTNC"] = c; v["RTNM"] = c~length; end
  end
  d = .directory~new; d["VALUES"] = v; d["BYTES"] = b; return d
wrong:
  c = condition("O"); if job~queueWait \== .nil | job~cicsWaits then raise syntax 93.900 array(c~message)
  m = as400Caught(c); out~empty; most = 0; if self~has("ERR") then most = self~number("ERR"); if most < 8 | m~id~length \= 7 then raise syntax 93.900 array(m)
  e = (self~bytes("ERR", 4) || d2c(16, 4) || as400ToBytes(m~id)"00"x)~left(min(16, most, 64))
answer:
  signal off syntax; b["RTNE"] = e; v["RTNL"] = e~length; d = .directory~new; d["VALUES"] = v; d["BYTES"] = b; return d
::method has                               /* was an optional parameter given? */
  expose given
  use strict arg n
  return given~hasIndex(n) | given~hasIndex("HERE."n)
::method bytes
  expose given
  use strict arg n, width
  return as400BytesOf(given[n])~left(width, "40"x)
::method bytesIn                           /* a parameter, however it came */
  expose given parts
  use strict arg n, width
  if parts[n] \== .nil then return parts[n]; return self~bytes(n, width)
::method giveOut
  expose out
  use strict arg n, bytes
  out[n] = bytes
::method number                            /* binary of 4 bytes; packed in 2 or 3 */
  use strict arg n
  if "KEYLEN SENDLEN WAIT ROOM"~wordPos(n) > 0 | n == "LEN" & self~name == "QSNDDTAQ" then do
    x = self~bytes(n, word("2 3", 1 + (n == "WAIT" | n == "LEN" | n == "ROOM")))~c2x; s = x~right(1); x = x~left(x~length - 1); if \x~datatype("W") | "ABCDEF"~pos(s) = 0 then call as400Escape "CPF9506", n "of" self~name "is no packed number: X'" || x || s"'."
    if "BD"~pos(s) > 0 then return 0 - x; return x + 0
  end
  return self~bytes(n, 4)~c2d(4)
::method lengthOf                          /* DATA by LEN, KEY by KEYLEN */
  use strict arg n
  k = "LEN"; if n == "SEL" then k = "SELLEN"; if n == "KEY" then do; k = "KEYLEN"; if \self~has(k) then return 0; end
  x = self~number(k); if x < 0 | n == "DATA" & x = 0 & self~name == "QUSCHGUS" then call as400Escape "CPF3C12", "Length of data" x "is not valid."; return x
::method text                              /* characters of a parameter */
  expose given
  use strict arg n
  if given[n] == .nil then return ""; return given[n]~strip
::method qualified                         /* 10 characters of a name, 10 of its library */
  use strict arg n, start = 1
  t = as400TextOf(self~bytes(n, 20)); l = t~substr(11, 10)~strip~upper; if l == "" then l = "*LIBL"; return .array~of(t~left(10)~strip~upper, l)
::method carryOut private
  expose name parts out
  use strict arg job
  system = job~system
  select case name
    when "QUSCRTUS" then do
      q = self~qualified("NAME"); if q[2] == "*LIBL" then call as400Escape "CPF9810", "Library" q[2] "not found: a new space needs the name of a library, or *CURLIB."; lib = job~libraryNamed(q[2]); size = self~number("SIZE"); a = self~text("AUT")~upper; if a == "" then a = "*CHANGE"; replace = self~has("REPLACE") & self~text("REPLACE")~upper == "*YES"
      if wordPos(a, "*ALL *CHANGE *USE *EXCLUDE *LIBCRTAUT") = 0 then call as400Escape "CPF3C2D", "Value" a "for authority parameter is not valid. Here are *ALL *CHANGE *USE *EXCLUDE *LIBCRTAUT."
      s = .As400UserSpace~new(q[1], self~text("TEXT"), size, self~bytes("INIT", 1), self~text("ATTR")~upper); old = lib~find(q[1], "*USRSPC")
      if old \== .nil then do; if \replace then call as400Escape "CPF9870", "Object" old~qualified "type *USRSPC exists already."; old~require(job, "*OBJEXIST"); lib~remove(old); end
      lib~require(job, "*OBJOPR *ADD"); s~owner = job~userName; if a \== "*LIBCRTAUT" then s~public = a; lib~add(s); if old \== .nil then do; s~owner = old~owner; s~public = old~public; do u over old~authorities; s~authorities[u] = old~authorities[u]; end; end          /* the new one has the authorities of the old one */
    end
    when "QUSDLTUS" then do; s = self~space(job, "*OBJEXIST"); system~locks~need(job, s, "*EXCL"); s~library~remove(s); end
    when "QUSCHGUS" then self~space(job, "*CHANGE")~write(self~number("POS"), parts["DATA"])
    when "QUSRTVUS" then do; n = self~number("LEN"); if n > .As400Apis~MOST then call as400Escape "ALC0079", name "takes up to" .As400Apis~MOST "bytes here, not" n"."; out["DATA"] = self~space(job, "*USE")~read(self~number("POS"), n); end
    when "QUSLOBJ" then self~listObjects(job)
    when "QCLRDTAQ" then do; q = self~queue(job, "*OBJOPR *READ"); k = self~keyOf(q); if k == .nil then q~clear; else q~clearBy(k[1], k[2]); end
    when "QWCRDTAA" then self~dataArea(job)
    when "QMHQRDQD" then self~queueDescription(job)
    when "QMHRDQM" then self~queueMessages(job)
    when "QSNDDTAQ" then do; key = ""; if self~has("KEYLEN") then key = as400TextOf(parts["KEY"]); q = self~queue(job, "*OBJOPR *ADD"); if self~has("KEYLEN") & key~length \= q~keyLength then call as400Escape word("CPF9506 CPF9502", 1 + (q~keyLength = 0)), word("Key_length_must_be Key_length_must_be_zero", 1 + (q~keyLength = 0))~translate(" ", "_") || copies(" "q~keyLength, q~keyLength > 0) "for data queue" q~qualified"."
      if self~has("ASYNC") then if wordPos(self~text("ASYNC")~upper, "*YES *NO") = 0 then call as400Escape "CPF3CF2", "Asynchronous request is *YES or *NO."; if self~has("JRNE") then if self~text("JRNE")~upper \== "*NO" then call as400Escape "ALC0079", "QSNDDTAQ: data from a journal entry is not modelled, only *NO."      /* a local queue takes both at once */
      q~send(as400TextOf(parts["DATA"]), key, job); end
    otherwise do                           /* QRCVDTAQ */
      q = self~queue(job, "*OBJOPR *READ"); order = ""; key = ""; k = self~keyOf(q); if k \== .nil then do; order = k[1]; key = k[2]; end
      if q~keyLength > 0 & order == "" then call as400Escape "CPF9501", "Data queue" q~qualified "requires a key value: order, length and key are needed."
      keep = .false; if self~has("RMV") then do; r = self~text("RMV")~upper; if wordPos(r, "*YES *NO") = 0 then call as400Escape "CPF9515", "Value for remove message parameter not valid: *YES or *NO, not" r"."; keep = r == "*NO"; end
      room = .nil; if self~has("ROOM") then do; room = self~number("ROOM"); if room < 0 then call as400Escape "CPF9514", "Value for data length parameter not valid:" room"."; end
      sendLen = 0; if self~has("SENDLEN") then do; sendLen = self~number("SENDLEN"); if sendLen < 0 | (sendLen > 0 & sendLen < 8) then call as400Escape "CPF9508", "Invalid sender ID length specified:" sendLen". It is 0, or 8 and more."; end
      e = job~entryFrom(q, order, key, self~number("WAIT"), \keep); n = 0; if e \== .nil then do; b = as400BytesOf(e~data); n = b~length; if room \== .nil then b = b~left(min(room, n)); out["DATA"] = b
        if sendLen > 0 & self~has("SENDER") then do; w = ""; if e~sender \== "" then do; parse value e~sender with number "/" user "/" who0 who; w = as400BytesOf(who0~left(10) || user~left(10) || number~right(6, "0") || who~left(10)); end; t = 8 + w~length; out["SENDER"] = as400NumberBytes(min(sendLen, t), "P", 7, 0) || as400NumberBytes(t, "P", 7, 0) || w~left(max(0, min(sendLen, t) - 8)); end
        if q~keyLength > 0 then out["KEY"] = as400BytesOf(e~key); end; out["LEN"] = x2c(n~right(5, 0)"F")
    end
  end
::method keyOf private                     /* order, length and key -> .Array(order, key), or .nil: none was asked for */
  expose parts
  use strict arg q
  if \self~has("KEYLEN") then return .nil; n = self~number("KEYLEN"); if n = 0 then return .nil
  if q~keyLength = 0 then call as400Escape "CPF9502", "Key length must be zero for data queue" q~qualified"."; if n \= q~keyLength then call as400Escape "CPF9506", "Key length must be" q~keyLength "for data queue" q~qualified"."
  o = self~text("ORDER")~upper; if wordPos(o, "EQ NE LT LE GT GE") = 0 then call as400Escape "CPF9504", "An invalid search order was specified: '"o"'."; return .array~of(o, as400TextOf(parts["KEY"]))
/* QWCRDTAA: bytes available, bytes returned, type, library, length, decimal positions, value; after IBM's page (7.1) */
::method dataArea private
  expose out
  use strict arg job
  q = self~qualified("NAME"); n = q[1]; l = self~bytes("NAME", 20)~substr(11); l = as400TextOf(l)~strip~upper; size = self~number("LEN"); if size < 8 then call as400Escape "CPF3C24", "Length of the receiver variable is not valid:" size"."
  if n~left(1) == "*" then do
    if l \== "" then call as400Escape "CPF1021", "With" n "the library is blank."
    select case n; when "*LDA" then a = job~localData; when "*GDA" then call as400Escape "CPF1046", "DTAARA(*GDA) not valid because job is not a group job."; when "*PDA" then call as400Escape "CPF1072", "DTAARA(*PDA) not valid because job is not a prestart job."; otherwise call as400Escape "CPF1015", "Data area" n "not found."; end
  end
  else do; a = self~areaNamed(job, n, q[2]); l = a~library~name; job~system~locks~need(job, a, "*SHRRD"); end
  from = self~number("POS"); len = self~number("SIZE")
  select
    when a~kind == "*DEC" then do; b = as400NumberBytes(a~value, "P", a~length, a~decimals); len = a~length; end      /* a number comes whole, whatever part was asked for */
    when a~kind == "*LGL" then do; b = as400BytesOf(a~value); len = 1; end
    when from = -1 then do; b = as400BytesOf(a~value); len = a~length; end
    otherwise do
      if from < 1 | from > a~length then call as400Escape "CPF1088", "Starting position" from "is outside of data area" n"."; if len < 1 then call as400Escape "CPF1863", "Length of value not valid:" len"."
      if from + len - 1 > a~length then call as400Escape "CPF1089", "Substring specified for data area" n "not valid: it has" a~length "characters."; b = as400BytesOf(a~value(from, len))
    end
  end
  d = 0; if a~kind == "*DEC" then d = a~decimals; all = 36 + b~length; out["DATA"] = (d2c(all, 4) || d2c(min(size, all), 4) || as400BytesOf(a~kind~left(10) || l~left(10)) || d2c(len, 4) || d2c(d, 4) || b)~left(min(size, all))
/* QMHQRDQD, RDQD0100.  IBM's page could not be read on 1 January 2027: the places are those that programs in public use, and the rest from knowledge of QSYSINC */
::method queueDescription private
  expose out
  use strict arg job
  size = self~number("LEN"); if size < 8 then call as400Escape "CPF3C24", "Length of the receiver variable is not valid:" size"."; f = self~text("FORMAT"); if f \== "RDQD0100" then call as400Escape "CPF3C21", "Format name" f "is not valid: RDQD0100 is here."
  n = self~qualified("NAME"); q = job~locate(n[1], "*DTAQ", n[2], "*OBJOPR *READ"); k = q~items
  d = d2c(q~maxLength, 4) || d2c(q~keyLength, 4) || as400BytesOf(q~sequence~substr(2, 1) || word("N Y", 1 + q~senderId)"N"q~text~left(50)"00 ") || d2c(k, 4) || d2c(max(k, 16), 4) || as400BytesOf(q~name~left(10) || q~library~name~left(10)) || d2c(2147483647, 4) || d2c(16, 4) || d2c(-1, 4) || "00"x~copies(8)
  out["DATA"] = (d2c(min(size, 120), 4) || d2c(120, 4) || d)~left(min(size, 120))
/* QMHRDQM, RDQM0100 and RDQM0200, chosen by RDQS0100 or RDQS0200: after IBM's page (7.3) */
::method queueMessages private
  expose out
  use strict arg job
  size = self~number("LEN"); if size < 8 then call as400Escape "CPF3C24", "Length of the receiver variable is not valid:" size"."; size = min(size, .As400Apis~MOST)
  f = self~text("FORMAT"); g = self~text("SELFORMAT"); if wordPos(f, "RDQM0100 RDQM0200") = 0 then call as400Escape "CPF3C21", "Format name" f "is not valid."; if wordPos(g, "RDQS0100 RDQS0200") = 0 then call as400Escape "CPF3C21", "Format name" g "is not valid."
  n = self~qualified("NAME"); q = job~locate(n[1], "*DTAQ", n[2], "*OBJOPR *READ"); s = self~partOf("SEL"); keyed = g == "RDQS0200"; if keyed & s~length < 17 | \keyed & s~length \= 8 then call as400Escape "CPF950D", "Length of the message selection is not valid:" s~length"."
  how = as400TextOf(s~left(1)); ask = s~substr(5, 4)~c2d(4); if ask < 0 | ask > 65536 then call as400Escape "CPF950C", "Length to retrieve is not valid:" ask"."; all = q~entries; if q~sequence == "*LIFO" then do; b = .array~new; do i = all~items to 1 by -1; b~append(all[i]); end; all = b; end
  keyAsk = 0
  if keyed then do
    if q~keyLength = 0 then call as400Escape "CPF950E", q~qualified "has no keys."; if how \== "K" then call as400Escape "CPF950B", "Selection type" how "is not valid: K."; keyAsk = s~substr(9, 4)~c2d(4); k = s~substr(13, 4)~c2d(4); if keyAsk < 0 | keyAsk > 256 then call as400Escape "CPF950C", "Length to retrieve is not valid:" keyAsk"."; if k \= q~keyLength | s~length < 16 + k then call as400Escape "CPF950F", "Key length must be" q~keyLength"."
    order = as400TextOf(s~substr(2, 2)); if wordPos(order, "EQ NE LT LE GT GE") = 0 then call as400Escape "CPF9504", "An invalid search order was specified: '"order"'."; key = as400TextOf(s~substr(17, k)); b = .array~new; do e over all; if q~fits(e~key, order, key) then b~append(e); end; all = b
  end
  else do; if q~keyLength > 0 then call as400Escape "CPF950B", q~qualified "has keys: RDQS0200 is needed."; select case how; when "F" then all = all~section(1, 1); when "L" then if all~items > 0 then all = .array~of(all~lastItem); when "A" then nop; when "R" then do; b = .array~new; do i = all~items to 1 by -1; b~append(all[i]); end; all = b; end; otherwise call as400Escape "CPF950B", "Selection type" how "is not valid: F, L, A or R."; end; end
  keyGot = min(keyAsk, q~keyLength); textGot = min(ask, q~maxLength); first = 64; at = first; body = ""; given = 0; need = first; sizes = .array~new; texts = .array~new
  do e over all
    t = as400BytesOf(e~data); own = t~length; t = t~left(min(ask, own)); if f == "RDQM0100" then t = t~left(textGot, "00"x); x = machineTime(e~at); if f == "RDQM0200" then x = x || d2c(own, 4); x = x || as400BytesOf(e~key)~left(keyGot) || t; x = x~left((x~length + 3) % 4 * 4, "00"x); texts~append(x); sizes~append(4 + x~length); need += 4 + x~length
  end
  do i = 1 to texts~items; if at + sizes[i] > size then leave; given = i; at += sizes[i]; end; at = first; do i = 1 to given; at += sizes[i]; next = at; if i = given then next = 0; body = body || d2c(next, 4) || texts[i]; end
  e1 = 0; e2 = 0; if f == "RDQM0100" then do; e1 = (12 + keyGot + textGot + 3) % 4 * 4; e2 = (12 + q~keyLength + q~maxLength + 3) % 4 * 4; end; firstAt = first; if given = 0 then firstAt = 0; have = first + body~length
  out["DATA"] = ((d2c(min(size, have), 4) || d2c(need, 4) || d2c(given, 4) || d2c(all~items, 4) || d2c(keyGot, 4) || d2c(q~keyLength, 4) || d2c(textGot, 4) || d2c(q~maxLength, 4) || d2c(e1, 4) || d2c(e2, 4) || d2c(firstAt, 4) || as400BytesOf(q~library~name~left(10)))~left(first, "00"x) || body)~left(min(size, have))
::method partOf private
  expose parts
  use strict arg n
  return parts[n]
::method areaNamed private                 /* with the messages of data areas */
  use strict arg job, n, l
  signal on syntax name wrong; return job~locate(n, "*DTAARA", l, "*USE")
wrong: m = as400Caught(condition("O")); id = m~id; p = wordPos(id, "CPF9801 CPF2110 CPF9802 CPF2182"); if p > 0 then id = word("CPF1015 CPF1021 CPF1016 CPF1022", p); call as400Escape id, m~text
::method space private
  use strict arg job, need
  q = self~qualified("NAME"); return job~locate(q[1], "*USRSPC", q[2], need)
::method queue private
  use strict arg job, need
  l = self~text("LIB")~upper; if l == "" then l = "*LIBL"; return job~locate(self~text("NAME")~upper, "*DTAQ", l, need)
/* QUSLOBJ: the generic header 0100, the input parameters, the header section, the list */
::method listObjects private
  use strict arg job
  s = self~space(job, "*CHANGE"); f = self~text("FORMAT")~upper; size = word("30 108 0", (wordPos(f, "OBJL0100 OBJL0200") + 2) // 3 + 1); if size = 0 then call as400Escape "CPF3C21", "Format name" f "is not valid. Here are OBJL0100 and OBJL0200."
  q = self~qualified("OBJECT"); type = self~text("TYPE")~upper; if type \== "*ALL" then if .As400Types~known(type) == .nil then call as400Escape "CPF3C31", "Object type" type "is not valid."
  if q[1]~left(1) == "*" & q[1] \== "*ALL" then call as400Escape "ALC0079", "The object is a name, NAME* or *ALL here, not" q[1]"."; libs = .array~new
  select case q[2]
    when "*LIBL" then libs = job~libraryList; when "*USRLIBL" then libs = job~userList; when "*CURLIB" then libs = .array~of(job~libraryNamed("*CURLIB"))
    when "*ALL", "*ALLUSR" then do l over job~system~libraries; if q[2] == "*ALL" | l~name~left(1) \== "Q" | l~name == "QGPL" then libs~append(l); end
    otherwise libs = .array~of(job~libraryNamed(q[2]))
  end
  list = .array~new; whole = .true
  do l over libs
    if \as400Permits(l, job, "*OBJOPR *READ") then do; whole = .false; if libs~items = 1 then l~require(job, "*OBJOPR *READ"); iterate; end
    do o over l~objects; if type \== "*ALL" & o~type \== type then iterate; if q[1] \== "*ALL" then if q[1]~right(1) == "*" then do; if \o~name~abbrev(q[1]~strip("T", "*")) then iterate; end; else if o~name \== q[1] then iterate
      t = o~name~left(10) || l~name~left(10) || o~type~left(10); if size = 108 then if as400Permits(o, job, "*OBJOPR") then t = t" "o~attribute~left(10) || o~text~left(50)copies(" ", 17); else t = t"A"copies(" ", 77); list~append(as400ToBytes(t)); end
  end
  n = list~items; data = list~toString("L", ""); at = 384; name = as400ToBytes(self~qualified("NAME")[1]~left(10) || s~library~name~left(10)); used = at + data~length
  h = as400ToBytes("QUSLOBJ"~left(64)) || d2c(192, 4) || as400ToBytes("0100"f~left(8)"QUSLOBJ   1"date("S")~substr(3) || time("N")~changeStr(":", "")word("P C", whole + 1)) || d2c(used, 4) || d2c(192, 4) || d2c(128, 4) || d2c(320, 4) || d2c(20, 4) || d2c(at, 4) || d2c(data~length, 4) || d2c(n, 4) || d2c(size, 4) || d2c(37, 4) || as400ToBytes("US" || "ENU" || "0")
  i = name || as400ToBytes(f~left(8) || q[1]~left(10) || q[2]~left(10) || type~left(10)"  "); e = 0; if self~has("ERR") then e = self~number("ERR"); i = i || d2c(e, 4)
  if used > s~size then call as400Escape "CPF3CAA", "List is too large for user space" s~qualified":" used "bytes, and it has" s~size"."
  s~write(1, h~left(192, "00"x) || i~left(128, "00"x) || name~left(64, "00"x) || data)
::routine as400Permits
  use strict arg o, job, words
  have = job~rightsTo(o); do r over as400RightsOf(words); if \have~hasIndex(r) then return .false; end; return .true
::routine as400ToBytes public
  use strict arg t
  return toEbcdic(t)

/* *USRSPC: bytes, up to 16773120 of them */
::class As400UserSpace public subclass As400Object
::constant TYPE "*USRSPC"
::constant MOST 16773120
::attribute initial get
::method init
  expose data initial
  use strict arg name, text = "", size = 1, initial = "00"x, attribute = ""
  if size < 1 | size > self~MOST then call as400Escape "CPF3C2C", "Value" size "for size parameter is not valid: 1 to" self~MOST"."
  self~init:super(name, text); self~attribute = attribute; data = .MutableBuffer~new(copies(initial, size))
::method size
  expose data
  return data~length
::method within private
  expose data
  use strict arg from, n
  if from < 1 then call as400Escape "CPF3C0F", "Value" from "for starting position parameter is not valid."; if n < 1 then call as400Escape "CPF3C12", "Length of data" n "is not valid."
  if from + n - 1 > data~length then call as400Escape "CPF3C14", "Starting position" from "and length" n "cause space overflow:" self~qualified "has" data~length "bytes."
::method read
  expose data
  use strict arg from, n
  self~within(from, n); return data~substr(from, n)
::method write
  expose data
  use strict arg from, bytes
  self~within(from, bytes~length); data~overlay(bytes, from); self~touched
::method describe
  expose data
  out = self~describe:super; out~append("Size . . . . :" data~length "bytes"); return out
::method state                             /* what is still the initial value at the end is not written */
  expose data initial
  d = self~state:super; t = data~string~strip("T", initial); d["SPACE"] = data~length initial~c2x t~c2x; return d
::method restore
  expose data initial
  use strict arg d
  parse value d["SPACE"] with n i t; initial = i~x2c; data = .MutableBuffer~new((t~strip~x2c)~left(n, initial)); self~restore:super(d)
::routine machineTime                      /* 2027-01-01 14:05:09 -> the 8 bytes of a system time: 2000-01-01 is X'8000000000000000', in steps of 1/4096 microsecond */
  use strict arg at
  if at == "" then return "00"x~copies(8); numeric digits 30; parse var at y "-" m "-" d h ":" i ":" s
  return d2c((((date("B", y || m || d, "S") - date("B", "20000101", "S")) * 86400 + h * 3600 + i * 60 + s) * 4096000000 + 2 ** 63), 8)
