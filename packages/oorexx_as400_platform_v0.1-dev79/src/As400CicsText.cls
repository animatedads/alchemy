/* As400CicsText.cls - what is text in CICS/400: EXEC CICS statements in a source, and the macros of a map set.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * IBM's CICS/400 takes COBOL/400 and ILE C.  COBOL is here since the emulator has it (IbmCobol.cls, Claude Fable 5.2): EXEC CICS ... END-EXEC as IBM has it.
 * There is no C.  Programs can also be written in CL and in RPG III, which IBM did not offer: that is ours, and so is the form of the statements there:
 *   CL     EXEC CICS READ FILE('ACCT') INTO(&REC) RIDFLD(&KEY) RESP(&R) END-EXEC          a statement of its own, with + to go on
 *   RPG    C/EXEC CICS READ FILE('ACCT') INTO(REC)        then lines with C+, at last C/END-EXEC
 * Each statement becomes the CALL of a stand-in program, as an API of QSYS has one (As400Apis.cls): it takes the variables by address.
 * The commands and their options: IBM's CICS for iSeries Application Programming Guide SC41-5454 ("App"). */
::requires "As400Core.cls"
::requires "As400Apis.cls"
::requires "As400Crypto.cls"
::requires "IbmCobol.cls"

::class As400CicsModule public mixinclass As400Module
::method module_lastChanged class
  return "2026-12-28"
::method module_lastChanged
  return "2026-12-28"

/* VERB, then its options.  s text in, d data in, n number in, o data out, os text out, on number out, b number in and out, bd data in and out, c a number or nothing, f no value.
   A star: it is needed */
::class As400CicsVerbs public inherit As400CicsModule
::constant TABLE "SEND MAP|MAP:s* MAPSET:s FROM:d LENGTH:n CURSOR:c DATAONLY:f MAPONLY:f ERASE:f ERASEAUP:f FREEKB:f ALARM:f FRSET:f LAST:f WAIT:f TERMINAL:f/SEND TEXT|FROM:d* LENGTH:n CURSOR:n ERASE:f FREEKB:f ALARM:f LAST:f WAIT:f TERMINAL:f/SEND CONTROL|CURSOR:n ERASE:f ERASEAUP:f FREEKB:f ALARM:f FRSET:f LAST:f WAIT:f TERMINAL:f/SEND|FROM:d* LENGTH:n ERASE:f LAST:f WAIT:f TERMINAL:f/RECEIVE MAP|MAP:s* MAPSET:s INTO:o* TERMINAL:f ASIS:f/RECEIVE|INTO:o LENGTH:b MAXLENGTH:n NOTRUNCATE:f ASIS:f TERMINAL:f/RETURN|TRANSID:s COMMAREA:d LENGTH:n IMMEDIATE:f/XCTL|PROGRAM:s* COMMAREA:d LENGTH:n/LINK|PROGRAM:s* COMMAREA:d LENGTH:n/ABEND|ABCODE:s CANCEL:f NODUMP:f/READ|FILE:s* INTO:o* LENGTH:b RIDFLD:d* KEYLENGTH:n GENERIC:f GTEQ:f EQUAL:f UPDATE:f/WRITE|FILE:s* FROM:d* LENGTH:n RIDFLD:d KEYLENGTH:n/REWRITE|FILE:s* FROM:d* LENGTH:n/DELETE|FILE:s* RIDFLD:d KEYLENGTH:n GENERIC:f NUMREC:on/UNLOCK|FILE:s*/STARTBR|FILE:s* RIDFLD:d* KEYLENGTH:n GENERIC:f GTEQ:f EQUAL:f REQID:n/READNEXT|FILE:s* INTO:o* LENGTH:b RIDFLD:bd* KEYLENGTH:n REQID:n/READPREV|FILE:s* INTO:o* LENGTH:b RIDFLD:bd* KEYLENGTH:n REQID:n/RESETBR|FILE:s* RIDFLD:d* KEYLENGTH:n GENERIC:f GTEQ:f EQUAL:f REQID:n/ENDBR|FILE:s* REQID:n/WRITEQ TS|QUEUE:s* FROM:d* LENGTH:n ITEM:b NUMITEMS:on REWRITE:f MAIN:f AUXILIARY:f NOSUSPEND:f/READQ TS|QUEUE:s* INTO:o* LENGTH:b NUMITEMS:on ITEM:n NEXT:f/DELETEQ TS|QUEUE:s*/WRITEQ TD|QUEUE:s* FROM:d* LENGTH:n/READQ TD|QUEUE:s* INTO:o* LENGTH:b NOSUSPEND:f/DELETEQ TD|QUEUE:s*/START|TRANSID:s* INTERVAL:n REQID:s FROM:d LENGTH:n TERMID:s/RETRIEVE|INTO:o* LENGTH:b/CANCEL|REQID:s* TRANSID:s/ASKTIME|ABSTIME:on/FORMATTIME|ABSTIME:n* DATE:os YYMMDD:os YYYYMMDD:os MMDDYY:os DDMMYY:os TIME:os DATESEP:s TIMESEP:s YEAR:on DAYOFWEEK:on/ASSIGN|APPLID:os SYSID:os USERID:os STARTCODE:os PROGRAM:os SCRNHT:on SCRNWD:on/SYNCPOINT|ROLLBACK:f/ENQ|RESOURCE:d* LENGTH:n NOSUSPEND:f/DEQ|RESOURCE:d* LENGTH:n/IGNORE CONDITION|*"
::constant KNOWN "ADDRESS ALLOCATE BIF CONNECT CONVERSE DELAY DISCARD DUMP ENTER EXTRACT FREE FREEMAIN GETMAIN HANDLE INQUIRE ISSUE JOURNAL LOAD POP POST PUSH QUERY RELEASE SET SPOOLCLOSE SPOOLOPEN SPOOLREAD SPOOLWRITE SUSPEND TRACE WAIT"
::constant CODES "NORMAL 0 ERROR 1 TERMIDERR 11 FILENOTFOUND 12 NOTFND 13 DUPREC 14 DUPKEY 15 INVREQ 16 IOERR 17 NOSPACE 18 NOTOPEN 19 ENDFILE 20 ILLOGIC 21 LENGERR 22 QZERO 23 ITEMERR 26 PGMIDERR 27 TRANSIDERR 28 ENDDATA 29 MAPFAIL 36 QIDERR 44 ENQBUSY 55 NOTAUTH 70 ROLLEDBACK 82 DISABLED 84"      /* App 540 */
::constant ABENDS "1 AEIA 11 AEIK 12 AEIL 13 AEIM 14 AEIN 15 AEIO 16 AEIP 17 AEIQ 18 AEIR 19 AEIS 20 AEIT 21 AEIU 22 AEIV 23 AEIW 26 AEIZ 27 AEI0 28 AEI1 29 AEI2 36 AEI9 44 AEYH 70 AEY7 82 AEXJ 84 AEXL"
::method code class
  use strict arg name
  c = self~CODES~makeArray(" "); do i = 1 to c~items by 2; if c[i] == name then return c[i + 1]; end; call as400Escape "ALC0385", "There is no condition" name"."
::method has class
  use strict arg verb
  return ("/"self~TABLE)~pos("/"verb"|") > 0
::method condition class
  use strict arg code
  c = self~CODES~makeArray(" "); do i = 2 to c~items by 2; if c[i] = code then return c[i - 1]; end; return code
::method abend class                       /* what a condition becomes when nobody asked for it */
  use strict arg code
  c = self~ABENDS~makeArray(" "); do i = 1 to c~items by 2; if c[i] = code then return c[i + 1]; end; return "AEIA"
::method aid class                         /* the byte of a key, as a 3270 sends it */
  use strict arg key
  k = "ENTER 7D CLEAR 6D PA1 6C PA2 6E PA3 6B F1 F1 F2 F2 F3 F3 F4 F4 F5 F5 F6 F6 F7 F7 F8 F8 F9 F9 F10 7A F11 7B F12 7C F13 C1 F14 C2 F15 C3 F16 C4 F17 C5 F18 C6 F19 C7 F20 C8 F21 C9 F22 4A F23 4B F24 4C"~makeArray(" ")
  do i = 1 to k~items by 2; if k[i] == key then return k[i + 1]~x2c; end; return "7D"x
/* one command -> .Array(verb, .Directory option -> .Array(kind, value or .nil)) */
::method read class
  use strict arg text
  t = text~strip~strip("T", "."); u = as400Bare(t); w = u~word(1); two = u~word(2); if two~pos("(") > 0 then two = two~left(two~pos("(") - 1)
  if wordPos(w, "WRITEQ READQ DELETEQ") > 0 & wordPos(two, "TS TD") = 0 then do; t = w "TS" t~subWord(2); u = as400Bare(t); two = "TS"; end
  verb = w; line = .nil; do x over self~TABLE~makeArray("/"); parse var x n "|" .; if n == w two then do; verb = w two; line = x; leave; end; end
  if line == .nil then do x over self~TABLE~makeArray("/"); parse var x n "|" .; if n == w then line = x; end
  if line == .nil then do; if wordPos(w, self~KNOWN) > 0 then call as400Escape "ALC0385", "EXEC CICS" w two~strip "is a command of CICS that is not modelled."; call as400Escape "ALC0385", "'"w"' is no command of CICS."; end
  parse var line . "|" options; out = .directory~new; rest = t~subWord(1 + verb~words); if verb~words = 2 then if u~word(2) \== two then rest = t~substr(t~pos(" ") + 1)   /* MAP('X') is an option, too */
  if verb~words = 2 & wordPos(two, "MAP") > 0 then rest = t~substr(t~pos(" ") + 1)
  rest = rest~strip; free = options == "*"
  do while rest \== ""
    b = as400Bare(rest); e = b~verify(" (", "M"); if e = 0 then e = b~length + 1; k = b~left(e - 1); v = .nil; rest = rest~substr(e)~strip("L")
    if rest~left(1) == "(" then do; b = as400Bare(rest); d = 0; do i = 1 to b~length; if b~subchar(i) == "(" then d += 1; if b~subchar(i) == ")" then d -= 1; if d = 0 then leave; end; if d \= 0 then call as400Escape "ALC0385", "A bracket is open behind" k"."; v = rest~substr(2, i - 2)~strip; rest = rest~substr(i + 1)~strip("L"); end
    if k == "DATASET" then k = "FILE"
    if free then do; if v \== .nil then call as400Escape "ALC0385", verb "takes names of conditions."; ignore = self~code(k); out[k] = .array~of("f", .nil); iterate; end
    if k == "NOHANDLE" then kind = "f"; else if k == "RESP" | k == "RESP2" then kind = "on"; else do; kind = ""; do o over options~makeArray(" "); parse var o n ":" x; if n == k then kind = x~strip("T", "*"); end; end
    if kind == "" then call as400Escape "ALC0385", verb "has no option" k "here."; if out[k] \== .nil then call as400Escape "ALC0385", k "stands twice."
    if (kind == "f") \= (v == .nil) & kind \== "c" then call as400Escape "ALC0385", "Option" k "of" verb word("needs a value: "k"(...) takes no value.", 1 + (kind == "f"))
    if v \== .nil then if v == "" then call as400Escape "ALC0385", "Option" k "is empty."; out[k] = .array~of(kind, v)
  end
  do o over options~makeArray(" "); parse var o n ":" x; if x~right(1) == "*" then if out[n] == .nil then call as400Escape "ALC0385", verb "needs" n"."; end
  if verb == "SEND MAP" then if out["FROM"] == .nil & out["MAPONLY"] == .nil then call as400Escape "ALC0385", "SEND MAP needs FROM, or MAPONLY: there is no symbolic map with a name of its own here."
  if verb == "RETURN" | verb == "START" then if out["LENGTH"] \== .nil & out["COMMAREA"] == .nil & out["FROM"] == .nil then call as400Escape "ALC0385", "LENGTH of" verb "belongs to an area."
  return .array~of(verb, out)

/* ---- EXEC CICS in a source ---- */
::class As400CicsTranslator public inherit As400CicsModule
::constant CLFIELDS "EIBAID C 1 0 EIBTRNID C 4 0 EIBTRMID C 4 0 EIBCALEN P 5 0 EIBRESP P 9 0 EIBRESP2 P 9 0 EIBDATE P 7 0 EIBTIME P 7 0 EIBCPOSN P 5 0 EIBTASKN P 7 0 EIBDS C 8 0 EIBRSRCE C 8 0"
::constant RPGFIELDS "EIBAID EIBAID C 1 0 EIBTRN EIBTRNID C 4 0 EIBTRM EIBTRMID C 4 0 EIBCAL EIBCALEN P 5 0 EIBRSP EIBRESP P 9 0 EIBRS2 EIBRESP2 P 9 0 EIBDAT EIBDATE P 7 0 EIBTIM EIBTIME P 7 0 EIBCPS EIBCPOSN P 5 0 EIBTSK EIBTASKN P 7 0 EIBDS EIBDS C 8 0 EIBSRC EIBRSRCE C 8 0"      /* six letters are all that a name has */
::method has class                         /* is there anything to do? */
  use strict arg language, lines
  if language == "ibm-cobol" then do; do l over lines; if pos(l~subchar(7), "*/") > 0 then iterate; u = as400Bare(l~left(72)~substr(8))~space; if u~pos("EXEC CICS") > 0 then return .true; if u~word(1) == "COPY" & u~word(2)~left(2) \== "DD" then return .true; end; return .false; end
  do l over lines; u = l~upper; if language == "ibm-cl" then do; if as400Bare(u)~space~pos("EXEC CICS ") > 0 then return .true; end; else if u~substr(7, 10) == "/EXEC CICS" then return .true; end; return .false
/* -> .Array(lines, stand-ins as text, the line each new line came from).  copies: an object with copied(name) -> lines */
::method translate class
  use strict arg language, lines, copies = .nil
  if \self~has(language, lines) then return .nil
  if wordPos(language, "ibm-cl ibm-rpg ibm-cobol") = 0 then call as400Escape "ALC0385", "EXEC CICS stands in COBOL, CL and RPG III (CRTCBLPGM, CRTCLPGM, CRTRPGPGM) here, not in" language"."
  return self~new(language, copies)~work(lines)
::method init
  expose language copies out from stubs types fields n
  use strict arg language, copies
  out = .array~new; from = .array~new; stubs = .directory~new; types = .directory~new; fields = .array~new; n = 0
::method put private
  expose out from n
  use strict arg line
  out~append(line); from~append(n)
::method work
  expose language out from stubs n
  use strict arg lines
  signal on syntax name wrong; if language == "ibm-cl" then self~workCl(lines); else if language == "ibm-rpg" then self~workRpg(lines); else self~workCobol(lines)
  t = .array~new; do k over stubs~allIndexes~sort; t~append(k"~"stubs[k]); end; return .array~of(out, t~makeString("L", "0A"x), from~makeString("L", " "))
wrong:
  c = condition("O"); m = as400Caught(c); if m~id \== "ALC0385" then raise syntax 93.900 array(m); call as400Escape "ALC0385", "Line" n":" m~text
/* the fields of the EIB that the source names */
::method eib private
  expose language fields types
  use strict arg lines
  all = lines~makeString("L", " ")~upper~translate(" ", "()'*=<>,&+-"); f = self~CLFIELDS~makeArray(" "); if language \== "ibm-cl" then f = self~RPGFIELDS~makeArray(" ")
  step = 4 + (language \== "ibm-cl"); do i = 1 to f~items by step; k = i + step - 4; real = f[k]; mine = f[i]; if step = 4 then do; k = i; end; if all~wordPos(mine) > 0 | (step = 5 & self~inColumns(lines, mine)) then do; fields~append(.array~of(mine, real, f[k + 1], f[k + 2], f[k + 3])); types[mine] = .array~of(f[k + 1], f[k + 2], f[k + 3]); end; end
::method inColumns private
  use strict arg lines, name
  do l over lines; u = l~upper; if u~substr(6, 1) == "C" & u~substr(7, 1) \== "*" then if u~substr(18, 10)~strip == name | u~substr(33, 10)~strip == name | u~substr(43, 6)~strip == name then return .true; end; return .false
/* CL */
::method workCl private
  expose fields types n
  use strict arg lines
  self~eib(lines); joined = .array~new; hold = ""; first = 0
  do i = 1 to lines~items                                                     /* a comment inside of EXEC CICS is not looked for */
    l = lines[i]; if hold == "" then first = i; t = l~strip("T"); last = t~right(1)
    if (last == "+" | last == "-") & t \== "" then do; piece = t~left(t~length - 1); if last == "+" & hold \== "" then piece = piece~strip("L"); hold = hold || piece; if hold == "" then hold = " "; iterate; end
    piece = l; if hold \== "" then piece = l~strip("L"); joined~append(.array~of(first, hold || piece, i)); hold = ""
  end
  if hold \== "" then joined~append(.array~of(first, hold, lines~items)); declared = .false
  do x over joined; u = x[2]~upper~strip; if u~word(1) == "DCL" then self~declare(x[2]); end
  begun = .false; goes = .false; do x over joined; u = as400Bare(x[2])~space; if u~pos("EXEC CICS LINK") + u~pos("EXEC CICS XCTL") > 0 then goes = .true; end
  do x over joined
    n = x[1]; u = as400Bare(x[2])~strip; w = u~word(1)
    if \begun & w \== "" & w~left(2) \== "/*" & wordPos(w, "PGM DCL DCLF COPYRIGHT") = 0 then if \(w == "MONMSG" & \begun) then do; self~start; begun = .true; end
    if w == "PGM" then do; self~keep(lines, x); do f over fields; if self~declaredHere(joined, f[1]) then iterate; t = "*CHAR" f[4]; if f[3] == "P" then t = "*DEC ("f[4] f[5]")"; self~put("  DCL VAR(&"f[1]") TYPE("t~word(1)") LEN("t~subWord(2)~strip("B", "(")~strip("T", ")")")"); end; if goes then self~put("  DCL VAR(&DFHGO) TYPE(*CHAR) LEN(1)"); iterate; end
    if u~pos("EXEC CICS") > 1 then call as400Escape "ALC0385", "EXEC CICS is a statement of its own here: DO before it, and ENDDO behind it."
    if w \== "EXEC" then do; if u~pos("DFHRESP(") > 0 | u~pos("DFHENTER") > 0 | u~pos("DFHPF") > 0 | u~pos("DFHCLEAR") > 0 then self~put(self~names(x[2])); else self~keep(lines, x); iterate; end
    t = x[2]~strip~subWord(3)~strip; if t~upper~right(8) \== "END-EXEC" then call as400Escape "ALC0385", "END-EXEC is missing."; self~clStatement(t~left(t~length - 8))
  end
::method keep private
  use strict arg lines, x
  do i = x[1] to x[3]; self~put(lines[i]); end
::method declaredHere private
  use strict arg joined, name
  do x over joined; u = x[2]~upper; if u~word(1) == "DCL" & (u~pos("&"name")") > 0 | u~pos("&"name" ") > 0) then return .true; end; return .false
::method names private                     /* DFHRESP(NOTFND), DFHENTER, DFHPF3 where a value stands (App 548) */
  use strict arg text
  do forever; u = text~upper; p = u~pos("DFHRESP("); if p = 0 then leave; e = u~pos(")", p); text = text~left(p - 1) || .As400CicsVerbs~code(u~substr(p + 8, e - p - 8)~strip) || text~substr(e + 1); end
  do k = 24 to 0 by -1; w = "DFHPF"k; key = "F"k; if k = 0 then do; w = "DFHENTER"; key = "ENTER"; end; do forever; u = as400Bare(text); p = u~pos(w); if p = 0 then leave; text = text~left(p - 1) || "X'" || .As400CicsVerbs~aid(key)~c2x || "'" || text~substr(p + w~length); end; end
  do forever; u = as400Bare(text); p = u~pos("DFHCLEAR"); if p = 0 then leave; text = text~left(p - 1) || "X'6D'" || text~substr(p + 8); end
  w = "DFHBMUNP 40 DFHBMUNN 50 DFHBMPRO 60 DFHBMASK F0 DFHBMBRY C8 DFHBMDAR 4C DFHBMFSE C1 DFHBMPRF 61 DFHBMASF F1 DFHBMASB F8 DFHPA1 6C DFHPA2 6E DFHPA3 6B"~makeArray(" ")      /* the attribute bytes of a 3270, as DFHBMSCA names them */
  do j = 1 to w~items by 2; do forever; u = as400Bare(text); p = u~pos(w[j]); if p = 0 then leave; text = text~left(p - 1) || "X'" || w[j + 1] || "'" || text~substr(p + 8 - 2 * (w[j]~length = 6)); end; end; return text
::method declare private
  expose types
  use strict arg text
  u = text~upper~translate("  ", "()")~space~subWord(2); w = u~makeArray(" "); w = w~section(1); do i = w~items to 1 by -1; if w[i] == "VAR" | w[i] == "TYPE" | w[i] == "LEN" then w~delete(i); end
  name = w[1]; if name~left(1) \== "&" then return; t = w[2]; a = w[3]; b = w[4]; if a == .nil then a = ""; if b == .nil then b = ""
  select case t
    when "*CHAR" then do; if \a~datatype("W") then a = 32; types[name~substr(2)] = .array~of("C", a, 0); end
    when "*DEC" then do; if \a~datatype("W") then do; a = 15; b = 5; end; if \b~datatype("W") then b = 0; types[name~substr(2)] = .array~of("P", a, b); end
    when "*INT" then do; if \a~datatype("W") then a = 4; types[name~substr(2)] = .array~of("B", a, 0); end
    when "*LGL" then types[name~substr(2)] = .array~of("C", 1, 0)
    otherwise nop
  end
::method clStatement private
  use strict arg text
  c = .As400CicsVerbs~read(text); v = c[1]; if v == "LINK" then do; self~clLink(c[2]); return; end
  self~clCall(self~stub(c)); if v == "RETURN" then self~put("  RETURN"); if v == "XCTL" then self~put("  IF COND(&DFHGO *EQ '1') THEN(RETURN)")
::method clCall private
  use strict arg s
  t = "  CALL PGM("s[1]")"; if s[2]~items = 0 then do; self~put(t); return; end; self~put(t "PARM( +"); do i = 1 to s[2]~items; self~put("     &"s[2][i]" " || word("+ )", 1 + (i = s[2]~items))); end
::method clLink private
  expose types
  use strict arg o
  p = o["PROGRAM"][2]; if p~left(1) \== "'" then call as400Escape "ALC0385", "LINK takes the name of the program in quotes: the machine puts it beside this one before the start."
  self~clCall(self~stub(.array~of("LINK", o))); self~put("  IF COND(&DFHGO *EQ '1') THEN(DO)"); t = "  CALL PGM("p~strip("B", "'")~upper")"; a = o["COMMAREA"]; if a \== .nil then t = t "PARM("a[2]")"; self~put(t); self~clCall(self~stub(.array~of("LINKBACK", .directory~new))); self~put("  ENDDO")
/* RPG III */
::method workRpg private
  expose types fields n
  use strict arg lines
  all = .array~new; do i = 1 to lines~items; u = lines[i]~upper; if u~substr(7, 5) == "/COPY" then do; self~mustCopy; do c over self~copied(u~substr(12)~strip~word(1)); all~append(.array~of(i, c)); end; end; else all~append(.array~of(i, lines[i])); end
  plain = .array~new; do x over all; plain~append(x[2]); end; self~eib(plain); ds = ""
  do l over plain
    u = l~upper~left(80); f = u~substr(6, 1); if u~substr(7, 1) == "*" then iterate
    if f == "I" & u~substr(19, 2) == "DS" then do; ds = u~substr(7, 6)~strip; k = u~substr(48, 4)~strip; if ds \== "" then types[ds] = .array~of("C", word(k 0, 1), 0); iterate; end
    if f == "I" & u~substr(7, 12)~strip == "" & u~substr(44, 8)~strip \== "" & u~substr(53, 6)~strip \== "" then do
      a = u~substr(44, 4)~strip; b = u~substr(48, 4)~strip; if \a~datatype("W") | \b~datatype("W") then iterate; d = u~substr(52, 1)~strip; t = u~substr(43, 1); w = b - a + 1; name = u~substr(53, 6)~strip
      if d == "" then types[name] = .array~of("C", w, 0); else if t == "B" then types[name] = .array~of("B", w, d); else if t == "P" then types[name] = .array~of("P", 2 * w - 1, d); else types[name] = .array~of("Z", w, d)
      if ds \== "" then if types[ds][2] < b then types[ds] = .array~of("C", b, 0); iterate
    end
    if f == "I" then ds = ""
    if f == "C" & u~substr(43, 6)~strip \== "" & u~substr(49, 3)~strip~datatype("W") then do; w = u~substr(49, 3)~strip; d = u~substr(52, 1)~strip; if d == "" then types[u~substr(43, 6)~strip] = .array~of("C", w, 0); else types[u~substr(43, 6)~strip] = .array~of("P", w, d); end
  end
  begun = .false; text = .nil; entry = .false
  do x over all
    n = x[1]; l = x[2]; u = l~upper; w = u~substr(7, 1)
    if text \== .nil then do
      if u~substr(7, 9) == "/END-EXEC" then do; self~rpgStatement(text); text = .nil; iterate; end
      if w == "+" then do; text = text l~substr(8)~strip; iterate; end; if w == "*" then iterate; call as400Escape "ALC0385", "A line of EXEC CICS has + in column 7, and the last is C/END-EXEC."
    end
    if u~substr(6, 1) == "C" & w \== "*" & \begun then do
      op = u~substr(28, 5)~strip; if u~substr(18, 10)~strip == "*ENTRY" & op == "PLIST" then do; entry = .true; self~put(l); iterate; end
      if entry & op == "PARM" then do; self~put(l); iterate; end
      self~start; begun = .true
    end
    if u~substr(7, 10) == "/EXEC CICS" then do; text = l~substr(17)~strip; iterate; end
    self~put(l)
  end
  if text \== .nil then call as400Escape "ALC0385", "C/END-EXEC is missing."
::method mustCopy private
  expose copies
  if copies == .nil then call as400Escape "ALC0385", "/COPY finds no member here."
::method copied private
  expose copies
  use strict arg name
  return copies~copied(name)
::method c private                         /* a calculation line */
  use strict arg one, op, two, result, length = "", decimals = "", ind = ""
  self~put(("     C" || copies(" ", 11) || one~left(10) || op~left(5) || two~left(10) || result~left(6) || length~right(3) || decimals~left(1) || " " || ind)~strip("T"))
::method rpgStatement private
  expose types
  use strict arg text
  c = .As400CicsVerbs~read(text); v = c[1]; o = c[2]
  if v == "LINK" then do
    p = o["PROGRAM"][2]; if p~left(1) \== "'" then call as400Escape "ALC0385", "LINK takes the name of the program in quotes: the machine puts it beside this one before the start."
    self~rpgCall(self~stub(c)); self~c("DFHGO", "IFEQ", "'1'", ""); self~c("", "CALL", p~upper, ""); a = o["COMMAREA"]; if a \== .nil then self~c("", "PARM", "", a[2]~upper~strip("L", ":")); self~rpgCall(self~stub(.array~of("LINKBACK", .directory~new))); self~c("", "END", "", ""); return
  end
  self~rpgCall(self~stub(c)); if v == "XCTL" then self~c("DFHGO", "IFEQ", "'1'", ""); if v == "RETURN" | v == "XCTL" then do; self~c("", "SETON", "", "", , , "LR"); self~c("", "RETRN", "", ""); end; if v == "XCTL" then self~c("", "END", "", "")
::method rpgCall private
  expose types
  use strict arg s
  self~c("", "CALL", "'"s[1]"'", ""); do x over s[2]; if x == "DFHGO" then self~c("", "PARM", "", x, 1); else if self~isEib(x) then do; t = types[x]; if t[1] == "P" then self~c("", "PARM", "", x, t[2], t[3]); else self~c("", "PARM", "", x, t[2]); end; else self~c("", "PARM", "", x); end
::method isEib private
  expose fields
  use strict arg name
  do f over fields; if f[1] == name then return .true; end; return .false
/* COBOL: COPY of members, the EIB as items of WORKING-STORAGE, each EXEC CICS a CALL with USING */
::constant COBOLFIELDS "EIBAID C 1 0 EIBTRNID C 4 0 EIBTRMID C 4 0 EIBCALEN B 2 0 EIBRESP B 4 0 EIBRESP2 B 4 0 EIBDATE P 7 0 EIBTIME P 7 0 EIBCPOSN B 2 0 EIBTASKN P 7 0 EIBDS C 8 0 EIBRSRCE C 8 0"
::method workCobol private
  expose types fields n copies out
  use strict arg lines
  src = .array~new; map = .array~new; i = 0
  do l over lines                           /* COPY NAME. or COPY NAME OF FILE.: a member of QLBLSRC, or of that source file */
    i += 1; n = i; u = l~left(72)~substr(8)~upper~space
    if pos(l~subchar(7), "*/") = 0 & u~word(1) == "COPY" & u~word(2)~left(2) \== "DD" then do
      name = u~word(2)~strip("T", "."); if wordPos(name, "DFHAID DFHBMSCA") > 0 then iterate; file = "QLBLSRC"; if wordPos(u~word(3), "OF IN") > 0 then file = u~word(4)~strip("T", "."); if u~pos("REPLACING") > 0 then call as400Escape "ALC0385", "COPY with REPLACING is not modelled."
      self~mustCopy; do c over self~copied(file","name); src~append(c); map~append(i); end; iterate
    end
    src~append(l); map~append(i)
  end
  all = ""; cics = .false; area = .false; ws = 0; first = 0; k = 0
  do l over src; k += 1; if pos(l~subchar(7), "*/") > 0 then iterate; u = as400Bare(l~left(72)~substr(8))~space; all = all u~translate(" ", "().,=<>:"); if u~pos("EXEC CICS") > 0 then cics = .true; 
    if u~abbrev("WORKING-STORAGE SECTION") then ws = k; if first = 0 & (u~abbrev("LINKAGE SECTION") | u~abbrev("PROCEDURE DIVISION")) then first = k; end
  area = all~wordPos("DFHCOMMAREA") > 0
  if cics then do                           /* the fields of the EIB that the program names, and the switch of LINK and XCTL */
    f = self~COBOLFIELDS~makeArray(" "); do j = 1 to f~items by 4; if all~wordPos(f[j]) > 0 then fields~append(.array~of(f[j], f[j], f[j + 1], f[j + 2], f[j + 3])); end
    add = .array~new; if ws = 0 then do; if first = 0 then call as400Escape "ALC0385", "The program has no PROCEDURE DIVISION."; if all~wordPos("DATA DIVISION") = 0 | all~wordPos("DATA") > all~wordPos("PROCEDURE") then add~append("       DATA DIVISION."); add~append("       WORKING-STORAGE SECTION."); ws = first - 1; end
    add~append("       77  DFHGO PIC X VALUE '0'."); if fields~items > 0 then add~append("       01  DFHEIBLK.")
    do x over fields; p = "X(" || x[4] || ")"; if x[3] == "B" then p = "S9(" || x[4] * 2 || ") COMP"; if x[3] == "P" then p = "S9(" || x[4] || ") COMP-3"; add~append("           02  " || x[1] "PIC" p || "."); end
    do j = add~items to 1 by -1; src~insert(add[j], ws); map~insert(map[max(1, ws)], ws); end
    d = .CobolTranslator~layout(src); do x over d~allIndexes; types[x] = d[x]; end
  end
  text = .nil; begin = 0
  do k = 1 to src~items
    l = src[k]; n = map[k]; if pos(l~subchar(7), "*/") > 0 then do; self~put(l); iterate; end
    body = l~left(72)~substr(8); u = as400Bare(body)
    if text \== .nil then do
      p = u~pos("END-EXEC"); if p = 0 then do; text = text body~strip; iterate; end
      rest = body~substr(p + 8)~strip; self~cobolStatement(text body~left(p - 1)~strip, rest); text = .nil; iterate
    end
    p = u~pos("EXEC "); if p > 0 then if u~substr(p)~space~abbrev("EXEC CICS") then do
      if body~left(p - 1)~strip \== "" then self~put(copies(" ", 7) || self~names(body~left(p - 1))); t = body~substr(u~pos("CICS", p) + 4); e = as400Bare(t)~pos("END-EXEC"); if e = 0 then do; text = t~strip; iterate; end
      self~cobolStatement(t~left(e - 1)~strip, t~substr(e + 8)~strip); iterate
    end
    if cics & begin = 0 & u~space~strip~abbrev("PROCEDURE DIVISION") then do; begin = 1; if area & u~wordPos("USING") = 0 then do; if u~pos(".") = 0 then call as400Escape "ALC0385", "PROCEDURE DIVISION and its period stand on one line."; l = "       PROCEDURE DIVISION USING DFHCOMMAREA."; u = l; body = l~substr(8); end; end
    if u~pos("DFH") > 0 then l = l~left(7) || self~names(body)
    self~put(l); if begin = 1 & u~pos(".") > 0 then do; begin = 2; if fields~items > 0 then self~cobolCall(self~stub(.array~of("ASKEIB", .directory~new))); end
  end
  if text \== .nil then call as400Escape "ALC0385", "END-EXEC is missing."
::method cobolCall private
  use strict arg s
  self~put("           CALL '" || s[1] || "'" || copies(" USING", s[2]~items > 0)); do x over s[2]; self~put("               " || x); end
::method cobolStatement private
  use strict arg text, rest
  c = .As400CicsVerbs~read(text~changeStr('"', "'")); v = c[1]; o = c[2]
  if v == "LINK" then do
    p = o["PROGRAM"][2]; if p~left(1) \== "'" then call as400Escape "ALC0385", "LINK takes the name of the program in quotes: the machine puts it beside this one before the start."
    self~cobolCall(self~stub(c)); self~put("           IF DFHGO = '1'"); t = "               CALL" p~upper; if o["COMMAREA"] \== .nil then t = t "USING" self~bare(o["COMMAREA"][2]); self~put(t); self~cobolCall(self~stub(.array~of("LINKBACK", .directory~new))); self~put("           END-IF")
  end
  else do; self~cobolCall(self~stub(c)); if v == "RETURN" then self~put("           GOBACK"); if v == "XCTL" then self~put("           IF DFHGO = '1' GOBACK END-IF"); end
  if rest \== "" then self~put("           "rest)
/* the first thing that a program does: the EIB */
::method start private
  expose fields language
  if fields~items = 0 then return; s = self~stub(.array~of("ASKEIB", .directory~new)); if language == "ibm-cl" then self~clCall(s); else self~rpgCall(s)
/* ---- the stand-in of a statement -> .Array(its name, the variables of the call) ---- */
::method stub private
  expose stubs fields language
  use strict arg command
  verb = command[1]; o = command[2]; parts = .array~new; meta = .array~of(verb~translate("_", " ")); variables = .array~new
  do k over o~allIndexes~sort
    kind = o[k][1]; v = o[k][2]; if kind == "f" | v == .nil then do; meta~append(k); iterate; end
    if verb == "LINK" & k == "COMMAREA" then do; meta~append("WIDTH='"self~widthOf(self~typeOf(v))~c2x"'"); iterate; end
    if kind == "c" then kind = "n"; fixed = .false
    if v~left(1) == "'" & v~right(1) == "'" & v~length > 1 then do; v = v~substr(2, v~length - 2)~changeStr("''", "'"); if kind == "s" then v = v~upper; if "s d bd"~wordPos(kind) = 0 then call as400Escape "ALC0385", k "is no text."; fixed = .true; end
    else if v~datatype("W") then do; if "n b"~wordPos(kind) = 0 then call as400Escape "ALC0385", k "is no number."; fixed = .true; end
    if fixed then do; if kind == "bd" then call as400Escape "ALC0385", k "gives something back, so it is a variable."; meta~append(k"='"v~c2x"'"); iterate; end
    t = self~typeOf(v); name = self~bare(v); if "s d o os bd"~wordPos(kind) > 0 & kind \== "d" & kind \== "o" & kind \== "bd" & t[1] \== "C" then call as400Escape "ALC0385", k "takes characters, and" v "is a number."
    if "o os on b bd"~wordPos(kind) > 0 then if self~isEib(name) then call as400Escape "ALC0385", v "belongs to CICS."
    w = self~widthOf(t); if w > 4096 then call as400Escape "ALC0385", v "has" w "bytes; 4096 are the most that go over here."
    if "s d n b bd"~wordPos(kind) > 0 then do; i = parts~items + 1; if w > 32 then parts~append("<A"i w); else parts~append("A"i w); variables~append(name); meta~append(k"<A"i","t~makeString("L", ",")); end
    if "o os on b bd"~wordPos(kind) > 0 then do; i = parts~items + 1; parts~append(">A"i); variables~append(name); meta~append(k">A"i","t~makeString("L", ",")); end
  end
  do f over fields; i = parts~items + 1; parts~append(">A"i); variables~append(f[1]); meta~append("@"f[2]">A"i","f[3]","f[4]","f[5]); end
  if verb == "LINK" | verb == "XCTL" then do; i = parts~items + 1; parts~append(">A"i); variables~append("DFHGO"); meta~append("@GO>A"i",C,1,0"); end
  text = parts~makeString("L", "|")"~"meta~makeString("L", " "); name = cicsStubName(text); stubs[name] = text; return .array~of(name, variables)
::method bare private
  use strict arg v
  return v~upper~strip("L", "&")~strip("L", ":")
::method typeOf private
  expose types language
  use strict arg v
  if language == "ibm-cl" & v~left(1) \== "&" then call as400Escape "ALC0385", "'"v"' is neither a variable nor a value in quotes."
  t = types[self~bare(v)]; if t == .nil then call as400Escape "ALC0385", "The length of" v "is not known: it is defined in this program," word("by_DCL. in_I_specifications_or_with_a_length_in_a_C_specification. in_the_DATA_DIVISION,_by_a_name_that_stands_there_once.", wordPos(language, "ibm-cl ibm-rpg ibm-cobol"))~translate(" ", "_"); return t
::method widthOf private
  use strict arg t
  if t[1] == "P" then return t[2] % 2 + 1; return t[2]

/* ---- one EXEC CICS that is under way: what the stand-in hands over, and what it takes back ---- */
::class As400CicsCall public subclass As400ApiCall
::method learn class                       /* the stand-ins of a program -> their names */
  use strict arg text
  out = .array~new; do l over text~makeArray("0A"x); parse var l n "~" parts "~" meta; if n \== cicsStubName(parts"~"meta) then call as400Escape "ALC0389", "The program is damaged: the stand-in" n "of its EXEC CICS is not the one that the translator made. Compile it again."; .As400Apis~learn(n, parts~makeArray("|"), .As400CicsCall, meta); out~append(n); end; return out
::method lengthOf
  use strict arg n
  do x over .As400Apis~line(self~name); if x~word(1)~translate("  ", "<>")~strip == n then return x~word(2); end; return 0
::method carryOut
  use strict arg job
  meta = .As400Apis~metaOf(self~name)~makeArray(" "); in = .directory~new; outs = .array~new
  do i = 2 to meta~items
    m = meta[i]; e = m~verify("=<>", "M"); if e = 0 then do; in[m] = 1; iterate; end; k = m~left(e - 1); s = m~subchar(e); r = m~substr(e + 1)
    if s == "=" then do; in[k] = as400ToBytes(r~strip("B", "'")~x2c); in["TYPE "k] = "C"; if r~strip("B", "'")~x2c~datatype("W") then in["NUMBER "k] = r~strip("B", "'")~x2c; iterate; end
    a = r~makeArray(","); if s == ">" then do; outs~append(.array~of(k, a)); if in["OUT "k] == .nil then in["OUT "k] = cicsWidth(a); iterate; end
    b = self~bytesIn(a[1], cicsWidth(a)); in[k] = b; if a[2] \== "C" then in["NUMBER "k] = cicsNumber(b, a)
  end
  if job~cics == .nil then call as400Escape "ALC0387", "EXEC CICS outside of CICS: STRCICSUSR starts a shell, and the program runs there as a transaction."
  back = job~cics~execute(meta[1], in); do x over outs; v = back[x[1]]; if v == .nil then iterate; if x[2][2] == "C" then v = v~left(cicsWidth(x[2]), "40"x); else v = cicsBytes(v, x[2]); self~giveOut(x[2][1], v); end
::routine cicsStubName                     /* made from what it does, so the same statement has the same one everywhere, and one that was changed is found out */
  use strict arg text
  numeric digits 20; h = 7; do c over text~makeArray(""); h = (h * 263 + c~c2d) // 78364164091; end
  name = ""; do 7; name = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"~subchar(h // 36 + 1) || name; h = h % 36; end; return "@"name
::routine cicsWidth
  use strict arg a
  if a[2] == "P" then return a[3] % 2 + 1; return a[3]
::routine cicsNumber
  use strict arg b, a
  numeric digits 31; select case a[2]
    when "P" then do; x = b~c2x; s = x~right(1); x = x~left(x~length - 1); if \x~datatype("W") | "ABCDEF"~pos(s) = 0 then call as400Escape "ALC0389", "A number of EXEC CICS is not packed: X'" || b~c2x || "'."; if "BD"~pos(s) > 0 then x = 0 - x; end
    when "B" then x = b~c2d(b~length)
    otherwise do; h = b~c2x; x = ""; do i = 2 to h~length by 2; x = x || h~subchar(i); end; if \x~datatype("W") then call as400Escape "ALC0389", "A number of EXEC CICS is no number: X'" || h || "'."; if "BD"~pos(h~subchar(h~length - 1)) > 0 then x = 0 - x; end
  end
  if a[4] > 0 then x = x / 10 ** a[4]; return x % 1
::routine cicsBytes
  use strict arg v, a
  numeric digits 31; v = v * 10 ** a[4]; v = v % 1; n = a[3]; select case a[2]
    when "P" then return ((abs(v)~right(cicsWidth(a) * 2 - 1, "0")) || word("F D", 1 + (v < 0)))~x2c
    when "B" then return v~d2c(n)
    otherwise return ("F" || abs(v)~right(n, "0")~makeArray("")~makeString("L", "F"))~x2c
  end

/* ---- a map set: DFHMSD, DFHMDI, DFHMDF (App 553 to 577) ---- */
::class As400BmsField public inherit As400CicsModule
::attribute name
::attribute at                             /* of its attribute byte on the screen, from 0 */
::attribute size
::attribute flags                          /* words of ATTRB */
::attribute text
::attribute color
::attribute light
::attribute right                          /* JUSTIFY=(RIGHT,ZERO): "0" or " ", else "" */
::attribute offset                         /* of L in the symbolic map, from 0 */
::class As400BmsMap public inherit As400CicsModule
::attribute name
::attribute fields
::attribute size                           /* of the symbolic map */
::class As400BmsSet public inherit As400CicsModule
::attribute name get
::attribute maps get                       /* .Array of As400BmsMap */
::attribute language get                   /* LANG=, or "" */
::method init
  expose name maps language prefix
  use strict arg lines
  name = ""; maps = .array~new; language = ""; prefix = 0; map = .nil; set = .directory~new; done = .false
  do s over self~statements(lines)
    n = s[1]; label = s[2]; o = s[4]; signal on syntax name wrong
    select case s[3]
      when "PRINT", "TITLE", "EJECT", "SPACE", "END" then nop
      when "DFHMSD" then do; if o["TYPE"] == "FINAL" then do; done = .true; iterate; end; if name \== "" then self~bad("a map set begins once"); name = label; self~may(o, "TYPE MODE LANG CTRL TIOAPFX STORAGE BASE TERM SUFFIX COLOR HILIGHT MAPATTS DSATTS EXTATT DATA"); if o["DSATTS"] \== .nil then self~bad("DSATTS is not modelled: colour and highlighting stay as the map has them"); if o["TIOAPFX"] == "YES" then prefix = 12; if o["LANG"] \== .nil then language = o["LANG"]; set = o; end
      when "DFHMDI" then do
        if name == "" then self~bad("DFHMDI stands before DFHMSD"); if label == "" then self~bad("a map has a name"); self~may(o, "SIZE LINE COLUMN CTRL COLOR HILIGHT MAPATTS TIOAPFX DATA"); map = .As400BmsMap~new; map~name = label; map~fields = .array~new; map~size = prefix; maps~append(map); line = 1; column = 1; if o["LINE"] \== .nil then line = o["LINE"]; if o["COLUMN"] \== .nil then column = o["COLUMN"]
        if \line~datatype("W") | \column~datatype("W") then self~bad("LINE and COLUMN are numbers here"); z = o["SIZE"]; if z == .nil then z = "(24,80)"; parse var z "(" deep "," wide ")"; if \deep~datatype("W") | \wide~datatype("W") then self~bad("SIZE is (lines,columns)"); if line + deep > 25 | column + wide > 81 then self~bad("the map is larger than a screen of 24 by 80"); mapColor = first2(o["COLOR"], set["COLOR"]); mapLight = first2(o["HILIGHT"], set["HILIGHT"]); last = -1
      end
      when "DFHMDF" then do
        if map == .nil then self~bad("DFHMDF stands before DFHMDI"); self~may(o, "POS LENGTH ATTRB INITIAL JUSTIFY COLOR HILIGHT CASE"); f = .As400BmsField~new; f~name = label; p = o["POS"]; if p == .nil then self~bad("a field has a POS here")
        if p~left(1) == "(" then do; parse var p "(" r "," c ")"; if \r~datatype("W") | \c~datatype("W") then self~bad("POS is (line,column)"); if r < 1 | r > deep | c < 1 | c > wide then self~bad("POS" p "is outside of the map"); end
        else do; if \p~datatype("W") then self~bad("POS is a number or (line,column)"); if p < 0 | p >= deep * wide then self~bad("POS" p "is outside of the map"); r = p % wide + 1; c = p // wide + 1; end
        f~at = (line + r - 2) * 80 + column + c - 2; f~text = ""; if o["INITIAL"] \== .nil then f~text = self~quoted(o["INITIAL"]); z = o["LENGTH"]; if z == .nil then z = f~text~length; if \z~datatype("W") then self~bad("LENGTH is a number"); if z > 256 | (z = 0 & label \== "") then self~bad("LENGTH is 1 to 256"); f~size = z % 1
        if f~at // 80 + 1 + f~size > 80 & f~at // 80 \= 79 then self~bad("a field that goes on in the next line is not modelled: cut it in two"); if f~at < last then self~bad("fields stand in the order of their places"); if f~at < last + 1 then self~bad("the field lies over the one before it"); last = f~at + f~size
        a = o["ATTRB"]; if a == .nil then a = "ASKIP"; else a = a~translate("  ,", "() ")~translate(" ", ",")~space; do w over a~makeArray(" "); if wordPos(w, "ASKIP PROT UNPROT NUM NORM BRT DRK IC FSET") = 0 then self~bad("ATTRB" w "is not modelled"); end; f~flags = a; f~color = first2(o["COLOR"], mapColor); f~light = first2(o["HILIGHT"], mapLight)
        j = o["JUSTIFY"]; f~right = ""; if j \== .nil then do; if j~pos("RIGHT") > 0 | j~pos("ZERO") > 0 then f~right = "0"; if j~pos("BLANK") > 0 & f~right \== "" then f~right = " "; end; else if a~wordPos("NUM") > 0 then f~right = "0"
        if label \== "" then do; do x over map~fields; if x~name == label then self~bad("the field" label "is there twice"); end; f~offset = map~size; map~size += 3 + f~size; end; map~fields~append(f)
      end
      otherwise self~bad(s[3] "is no macro of a map set")
    end
    signal off syntax
  end
  if maps~items = 0 then call as400Escape "ALC0391", "There is no map."; if \done then call as400Escape "ALC0391", "DFHMSD TYPE=FINAL is missing."; if wordPos(language, "CL RPG COBOL") = 0 & language \== "" then call as400Escape "ALC0391", "LANG="language": symbolic maps are made for COBOL, RPG and CL here."; return
wrong:
  c = condition("O"); m = as400Caught(c); if m~id \== "ALC0391" then raise syntax 93.900 array(m); call as400Escape "ALC0391", "Line" n":" m~text"."
::method bad private
  use strict arg text
  call as400Escape "ALC0391", text
::method may private
  use strict arg o, names
  do k over o~allIndexes; if names~wordPos(k) = 0 then self~bad(k"= is not modelled"); end
::method quoted private
  use strict arg v
  if v~left(1) \== "'" then self~bad("INITIAL stands in apostrophes"); return v~substr(2, v~length - 2)~changeStr("''", "'")~changeStr("&&", "&")
::method map
  expose maps
  use strict arg name
  do m over maps; if m~name == name then return m; end; return .nil
::method statements private                /* -> .Array of .Array(line, label, macro, .Directory of operands): a sign in column 72, and the next line from column 16 */
  use strict arg lines
  out = .array~new; hold = ""; first = 0; more = .false; i = 0
  do l over lines
    i += 1; l = l~left(80); if \more then do; if l~left(1) == "*" | l~strip == "" then iterate; first = i; hold = l~left(71); end; else hold = hold || l~substr(16, 56); more = l~substr(72, 1) \== " "
    if more then do; if as400Bare(hold)~pos("'") = 0 & hold~countStr("'") // 2 = 0 then hold = hold~strip("T"); iterate; end
    t = hold; label = ""; if t~left(1) \== " " then parse var t label t; parse value t~strip("L") with macro t; t = t~strip("L"); d = .directory~new; parts = .array~new; q = .false; depth = 0; p = ""
    do c over t~makeArray(""); if c == "'" then q = \q; if \q then do; if c == "(" then depth += 1; if c == ")" then depth -= 1; if c == " " & depth = 0 then leave; if c == "," & depth = 0 then do; parts~append(p); p = ""; iterate; end; end; p = p || c; end; if p \== "" then parts~append(p)
    do p over parts; if p == "" then iterate; parse var p k "=" v; if p~pos("=") = 0 then call as400Escape "ALC0391", "Line" first": '"p"' is no operand."; if v~left(1) \== "'" then v = v~upper; d[k~strip~upper] = v; end
    out~append(.array~of(first, label~upper, macro~upper, d))
  end
  return out
::method symbolic                          /* the member that programs copy, for LANG=RPG and LANG=CL */
  expose maps language name
  out = .array~new
  do m over maps
    if language == "COBOL" then do          /* as IBM makes it: mapI, and mapO that redefines it (level 01 REDEFINES: oorexx_asm_machine from v0.1-dev67) */
      first = 0; if m~size > 0 then do; first = m~size; do f over m~fields; if f~name \== "" then do; first = f~offset; leave; end; end; end
      out~append("       01  "m~name"I."); if first > 0 then out~append("           02  FILLER PIC X("first").")
      do f over m~fields; if f~name == "" then iterate; do x over .array~of("02  "f~name"L PIC S9(4) COMP.", "02  "f~name"F PIC X.", "02  FILLER REDEFINES" f~name"F.", "    03  "f~name"A PIC X.", "02  "f~name"I PIC X("f~size")."); out~append("           " || x); end; end
      out~append("       01  "m~name"O REDEFINES" m~name"I."); if first > 0 then out~append("           02  FILLER PIC X("first").")
      do f over m~fields; if f~name == "" then iterate; out~append("           02  FILLER PIC X(3)."); out~append("           02  "f~name"O PIC X("f~size")."); end
      iterate
    end
    if language == "RPG" then do
      if m~name~length > 5 then call as400Escape "ALC0391", "For RPG a map has a name of up to 5 characters:" m~name"."; out~append("     I*" m~name "of map set" name); out~append("     I" || (m~name"I")~left(12) || "DS" || copies(" ", 27) || m~size~right(4))
      do f over m~fields; if f~name == "" then iterate; if f~name~length > 5 then call as400Escape "ALC0391", "For RPG a field has a name of up to 5 characters:" f~name"."; a = f~offset + 1; do x over .array~of(.array~of("B", a, a + 1, "0", "L"), .array~of(" ", a + 2, a + 2, " ", "A"), .array~of(" ", a + 3, a + 2 + f~size, " ", "I")); out~append("     I" || copies(" ", 36) || x[1] || x[2]~right(4) || x[3]~right(4) || x[4] || f~name || x[5]); end; end
    end
    else do; out~append("  DCL VAR(&"m~name"I) TYPE(*CHAR) LEN("m~size")   /* map" m~name "of" name "*/"); do f over m~fields; if f~name \== "" then out~append("  /*" f~name~left(10) "length" f~offset + 1 "2   attribute" f~offset + 3 "1   data" f~offset + 4 f~size "*/"); end; end
  end
  return out
::routine first2
  use strict arg a, b
  if a \== .nil then return a; if b \== .nil then return b; return ""
