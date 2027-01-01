/* As400Printer.cls - printer files: DDS says how a record looks on paper; a program only writes the record.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Rules, tables and examples: IBM i 7.2, "DDS for printer files".
 * The emulator has no printer files with DDS.  It gets the record formats as those of a display file, and what the program writes comes back
 * here by the way that a display's records take (As400Stations).  So nothing of the emulator is changed. */
::requires "As400Logical.cls"
::options digits 40

::class As400PrinterFile public subclass As400DisplayFile
::attribute pageLength
::attribute pageWidth
::attribute overflow
::attribute lpi
::attribute cpi
::attribute queue                          /* LIB/NAME */
::attribute copies
::attribute held
::attribute formType
::attribute wrapAt                         /* the width when it was made: +n is counted out then */
::attribute spoolName                      /* "" is the name of the file */
::method fromDds class
  use strict arg name, lines, text = "", finder = .nil
  f = self~new(name, text); f~dds = lines; f~make(finder); return f
::method init
  expose looked formats fileWords
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "PRTF"; self~pageLength = 66; self~pageWidth = 132; self~wrapAt = 132; self~overflow = 60; self~lpi = 6; self~cpi = 10; self~queue = "QGPL/QPRINT"; self~copies = 1; self~held = .false; self~formType = "*STD"; self~spoolName = ""; looked = .array~new; formats = .nil; fileWords = .array~new
/* references are looked up once; the text that is kept has everything in it */
::method make
  expose looked
  use strict arg finder
  r = .As400File~judge("W", self~name, self~dds); looked = .array~new
  do e over r~file~keywords; if e[1] \== "REF" then looked~appendAll(as400PaperLines(.nil, e)); end
  do f over r~formats
    looked~appendAll(as400PaperLines(f))
    do e over f~fields
      if e~refers then self~referred(r, e, finder)
      if e~keyword("MSGCON") \== .nil then self~message(e, finder)
      looked~appendAll(as400PaperLines(e))
    end
  end
  self~understand
::method referred private                  /* R in position 29.  A number is zoned on paper; its editing comes along when nothing about the number is changed */
  use strict arg r, e, finder
  own = e~length e~type~strip e~decimals; .As400PhysicalFile~refer(self~name, r, e, finder); if e~type \== "A" then e~type = "S"
  if own~strip == "" & e~keyword("EDTCDE") == .nil & e~keyword("EDTWRD") == .nil & e~keyword("DLTEDT") == .nil & e~origin \== .nil & e~type == "S" then do
    g = e~origin[1]; if g == .nil then known = .array~of(e~origin[2]); else if g~isA(.As400LogicalFile) then known = .array~new; else known = .As400DdsReferee~new("P", g~dds)~fields
    do x over known; if g \== .nil then if x~name \== e~origin[2] then iterate; do w over .array~of("EDTCDE", "EDTWRD"); if x~keyword(w) \== .nil then e~keywords~append(.array~of(w, x~keyword(w), 0, "")); end; end
  end
  e~refers = .false
::method message private                   /* MSGCON: the text is that of now; it becomes a constant */
  use strict arg e, finder
  parse upper value e~keyword("MSGCON") with n id where; l = "*LIBL"; q = where~strip; if q~pos("/") > 0 then parse var q l "/" q
  if finder == .nil then call as400Escape "CPF7302", "File" self~name "not created: MSGCON cannot be looked up here."
  if \n~datatype("W") then n = 0; if n < 1 | n > 132 then call as400Escape "CPF7302", "File" self~name "not created: MSGCON has a length of 1 to 132, a message and its file."
  f = finder~locate(q, "*MSGF", l, "*USE"); if \f~identifiers~hasItem(id) then call as400Escape "CPF7302", "File" self~name "not created: there is no message" id "in" f~qualified"."
  do k over e~keywords; if k[1] == "MSGCON" then do; k[1] = "DFT"; k[2] = "'"f~message(id)~left(n)~changeStr("'", "''")"'"; end; end
::method understand private
  expose looked formats fileWords
  r = .As400DdsReferee~new("W", looked); if \r~ok then call as400Escape "CPF7302", "File" self~name "not created:" r~errors
  formats = .directory~new; fileWords = r~file
  do f over r~formats
    formats[f~name] = f
    do e over f~fields                                                         /* editing that cannot be is refused here, and not on paper */
      if e~keyword("EDTWRD") \== .nil & e~name \== "" then do; w = as400Unquoted(e~keyword("EDTWRD")); m = as400EditPlaces(w, e~length); if m[1] \= e~length & m[2] \= e~length then call as400Escape "CPF7302", "File" self~name "not created:" e~name "has" e~length "digits, and its edit word has places for" m[1]"."; end
      x = e~keyword("EDTCDE"); if x \== .nil then do; if "1234ABCDJKLMNOPQWXYZ"~pos(x~word(1)~upper) = 0 | x~word(1)~length \= 1 then call as400Escape "CPF7302", "File" self~name "not created: EDTCDE(" || x || ") is not modelled."; if e~name \== "" then ignore = as400Edited(copies("0", e~length), e~decimals, .false, x); end
    end
  end
::method known
  expose formats
  if formats == .nil then self~understand; return formats
::method fileKeywords
  expose fileWords
  ignore = self~known; return fileWords
::method source                            /* for the emulator: only which fields a record has */
  expose formats looked
  out = .array~new
  do f over .As400DdsReferee~new("W", looked)~formats
    out~append(ddsLine("R", f~name, "", "", "")); n = 0
    do e over f~fields; if e~name == "" then iterate; n += 1; t = "S"; if e~type == "A" then t = "A"; d = e~decimals; if t == "A" then d = ""; else if d == "" then d = 0; out~append((ddsLine(" ", e~name, e~length, t, d)~left(37) || "O" || (n % 40 + 1)~right(3) || 1~right(3))); end
  end
  return out
::method levels
  t = ""; d = .DdsDisplay~new(self~name, self~source); do f over d~formats; t = t f~name"="as400LevelOf(f~name, f~length, f~fields); end; return t~strip
::method state
  expose looked
  d = self~state:super; d["LOOKED"] = looked~makeString("L", "0A"x); d["PAPER"] = self~pageLength self~pageWidth self~overflow self~lpi self~cpi self~copies (self~held + 0) self~queue self~formType self~wrapAt self~spoolName; return d
::method restore
  expose looked formats
  use strict arg d
  looked = d["LOOKED"]~makeArray("0A"x); formats = .nil; parse value d["PAPER"] with l w o i c n h q t a s; self~pageLength = l; self~pageWidth = w; self~overflow = o; self~lpi = i; self~cpi = c; self~copies = n; self~held = h = 1; self~queue = q; self~formType = t; self~wrapAt = a; self~spoolName = s~strip
  self~restore:super(d)
::method describe
  out = self~describe:super
  out~append("Page . . . . :" self~pageLength "lines of" self~pageWidth", overflow at line" self~overflow || "," self~lpi "lines and" self~cpi "characters an inch"); out~append("Output queue :" self~queue || "," self~copies "copies, form" self~formType || copies(", held", self~held)); return out

/* a source line of the display file that only passes: a printer file has no screen, and its reader would want one */
::method defined private
  return .nil

/* ---- one print file while a program has it open ---- */
::class As400PrintOut public inherit As400Module
::attribute spooled get
::attribute line get
::attribute page get
::attribute program get
::attribute queue get
::method init
  expose queue file job spooled program page line sheet started base marks number
  use strict arg job, file, program, queue
  page = 0; line = 1; sheet = .array~new; started = .false; base = 0; number = 0; marks = .array~new
  n = file~spoolName; if n == "" then n = file~name; spooled = queue~spool(n, job~string, .array~new); spooled~status = "OPN"; spooled~copies = file~copies; spooled~formType = file~formType; spooled~paper = file~pageLength file~pageWidth file~lpi file~cpi
::method close
  expose spooled file
  spooled~status = word("RDY HLD", 1 + file~held)
::method freshPage private                 /* the count goes up before each new page is printed */
  expose page line sheet base spooled number
  if page > 0 then base = spooled~lines~items; page += 1; number = min(9999, number + 1); sheet = .array~new; line = 1
::method skip private
  expose page line
  use strict arg to
  if page = 0 then self~freshPage; else if to < line then self~freshPage; line = to
::method space private
  expose page line file
  use strict arg n
  if n = 0 then return; if page = 0 then self~freshPage; line += n
  if line > file~pageLength then do; over = line - file~pageLength; self~freshPage; line = min(over, file~pageLength); end
/* one record.  -> is the overflow line reached? */
::method write
  expose file line page job number
  use strict arg format, values
  f = file~known[format]; if f == .nil then raise syntax 93.900 array("The printer file" file~name "has no format" format".")
  outer = file~fileKeywords; self~moves(outer, values, "SKIPB"); self~moves(f, values, "SKIPB SPACEB"); if page = 0 then self~freshPage
  bold = self~chosen(f, "HIGHLIGHT", values); at = 0; order = .array~new
  do e over f~fields                       /* +n counts from the end of the field before it, whether that is printed or not */
    if e~usage == "P" then iterate
    text = self~textOf(e, values); r = e~row; c = e~column
    if c~string~left(1) == "+" then do; c = at + c~substr(2) + 1; r = was; if c > file~wrapAt then do; c -= file~wrapAt; if r \== "" then r += 1; end; end; if r == "" then r = ""; at = c + text~length - 1; was = r
    if \as400Holds(e~condition, values) then iterate; order~append(.array~of(e, r, c, text))
  end
  if order~items > 0 then if order[1][2] \== "" then do                         /* with lines: in the order of the paper */
    k = .array~new; n = 0; do o over order; n += 1; k~append(o[2]~right(4) o[3]~right(4) n~right(6)); end; new = .array~new; do x over k~sort; new~append(order[x~word(3)]); end; order = new
  end
  do o over order
    e = o[1]; self~moves(e, values, "SKIPB SPACEB"); if o[2] \== "" then self~skip(o[2])
    if e~keyword("PAGNBR") \== .nil then do; if self~resets(e, values) then number = 1; o[4] = self~pageText(e); end
    self~put(o[3], o[4], bold | self~chosen(e, "HIGHLIGHT", values), self~chosen(e, "UNDERLINE", values)); self~moves(e, values, "SPACEA SKIPA")
  end
  self~moves(f, values, "SPACEA SKIPA"); self~moves(outer, values, "SKIPA"); self~render; return line >= file~overflow
::method moves private                     /* the skips and spaces of one entry, in this order: when its indicators say so */
  use strict arg e, values, which
  do w over which~makeArray(" "); do k over e~keywords; if k[1] == w then if as400Holds(k[4], values) then do; if w~left(4) == "SKIP" then self~skip(k[2]); else self~space(k[2]); end; end; end
::method chosen private
  use strict arg e, name, values
  do k over e~keywords; if k[1] == name then return as400Holds(k[4], values); end; return .false
::method resets private                    /* PAGNBR with an indicator that is on */
  use strict arg e, values
  do k over e~keywords; if k[1] == "PAGNBR" then return k[4] \== "" & as400Holds(k[4], values); end; return .false
::method pageText private
  expose number
  use strict arg e
  return self~edited(e, number~right(4, "0"), 0, .false)
::method edited private
  use strict arg e, digits, decimals, negative
  x = e~keyword("EDTCDE"); if x \== .nil then return as400Edited(digits, decimals, negative, x)
  x = e~keyword("EDTWRD"); if x \== .nil then return as400EditWord(digits, negative, as400Unquoted(x))
  return digits                                                                 /* unedited: figure 18 shows the digits of a negative number and no sign */
  return digits
::method textOf private
  expose job number file
  use strict arg e, values
  if e~name \== "" then do
    v = values[e~name]; if v == .nil then v = ""; if e~type == "A" then return v~left(e~length)
    if \v~datatype("N") then v = 0; d = e~decimals; if d == "" then d = 0; return self~edited(e, (v~abs * 10 ** d)~trunc~right(e~length, "0"), d, v < 0)
  end
  x = e~keyword("DFT"); if x \== .nil then return as400Unquoted(x)
  if e~keyword("PAGNBR") \== .nil then return self~pageText(e)
  if e~keyword("TIME") \== .nil then do; t = time("N")~changeStr(":", ""); if e~keyword("EDTCDE") == .nil & e~keyword("EDTWRD") == .nil then return as400EditWord(t, .false, "0 :  :  "); return self~edited(e, t, 0, .false); end
  x = e~keyword("DATE"); if x \== .nil then do
    d = job~date; if wordPos("*SYS", x~upper) > 0 then d = date("S")~substr(3); full = "20"d; if d~left(2) > 39 then full = "19"d; y = d~left(2); if wordPos("*YY", x~upper) > 0 then y = full~left(4); m = d~substr(3, 2); n = d~substr(5, 2)
    select case job~system~value("QDATFMT"); when "DMY" then t = n || m || y; when "YMD" then t = y || m || n; when "JUL" then t = y || (date("B", full, "S") - date("B", full~left(4)"0101", "S") + 1)~right(3, "0"); otherwise t = m || n || y; end
    c = e~keyword("EDTCDE"); if c \== .nil then if c~upper~word(1) == "Y" then do                      /* the separators of the job's format, and no zero goes */
      if job~system~value("QDATFMT") == "JUL" then return t~left(y~length)"/"t~right(3); if job~system~value("QDATFMT") == "YMD" then return y"/"m"/"n; return t~left(2)"/"t~substr(3, 2)"/"y; end
    return self~edited(e, t, 0, .false)
  end
  return ""
::method put private                       /* where something stands already the new one stands over it, as on paper; only its blanks let the old one through */
  expose sheet line file marks page
  use strict arg column, text, bold, under
  if text \== "" & column <= file~pageWidth then do
    text = text~left(min(text~length, file~pageWidth - column + 1)); t = sheet[line]; if t == .nil then t = ""; if t~length < column + text~length - 1 then t = t~left(column + text~length - 1)
    old = t~substr(column, text~length); do i = 1 to text~length; if text~substr(i, 1) == " " then text = text~overlay(old~substr(i, 1), i); end; sheet[line] = t~overlay(text, column)
    if bold then marks~append(page line column text~length "B"); if under then marks~append(page line column text~length "U")
  end
::method render private                    /* the page that is being printed, behind those that are done */
  expose sheet spooled base page marks
  l = spooled~lines; do while l~items > base; l~delete(l~items); end
  n = 0; if sheet~items > 0 then n = sheet~last; if n = 0 then n = 1
  do i = 1 to n; t = sheet[i]; if t == .nil then t = ""; t = t~strip("T"); if i = 1 & page > 1 then t = "0C"x || t; l~append(t); end; spooled~marks = marks

/* The workstation as the emulator sees it, when a program has printer files: a record for one of them goes to paper, all others go on */
::class As400Stations public inherit As400Module
::method init
  expose run job unit
  use strict arg run, job, unit
::method exchange
  expose run job unit
  use strict arg file, format, operation, out
  f = unit~fileUnder(file)
  if \f~isA(.As400PrinterFile) then do; if job~workstation == .nil then raise syntax 93.900 array("This job has no display for" operation "of" format"."); return job~workstation~exchange(file, format, operation, out); end
  if operation \== "WRITE" then raise syntax 93.900 array(file "is a printer file; it takes WRITE and not" operation".")
  p = run~writing; if job~paperFor(p, file, f)~write(format, out) then run~overflows(p, file); return .directory~new
::method waiting
  expose job
  if job~workstation == .nil then return .nil; return job~workstation~waiting

/* ---- small things ---- */
/* do the indicators say so?  "30 N31|32" */
::routine as400Holds public
  use strict arg condition, values
  if condition == "" then return .true
  do g over condition~makeArray("|")
    good = .true; do w over g~makeArray(" "); if w == "" then iterate; on = values["IN"w~right(2)] == 1; if on = (w~left(1) == "N") then good = .false; end; if good then return .true
  end
  return .false
::routine as400Unquoted public
  use strict arg t
  t = t~strip; if t~left(1) == "'" & t~right(1) == "'" & t~length > 1 then return t~substr(2, t~length - 2)~changeStr("''", "'"); return t
/* An entry as DDS again, with its indicators and its place; word: one keyword of the file level */
::routine as400PaperLines public
  use strict arg e, word = .nil
  out = .array~new
  if word \== .nil then do; words = .array~of(word); body = ""; end
  else do; words = e~keywords; kind = " "; if e~kind == "R" then kind = "R"; body = kind" "e~name~left(10)" "; if e~kind == "FIELD" then body = body || e~length~right(5) || e~type~left(1) || e~decimals~right(2) || e~usage~left(1) || e~row~right(3) || e~column~right(3); out~appendAll(as400Conditioned(e~condition, body~left(28), "")); end
  do k over words; t = k[1]; if k[1] == "DFT" then t = "DFT("k[2]")"; else if k[2] \== "" then t = t"("k[2]")"; out~appendAll(as400Conditioned(k[4], copies(" ", 28), t)); end
  return out
::routine as400Conditioned private
  use strict arg condition, body, words
  out = .array~new; last = "     A"copies(" ", 10); groups = condition~makeArray("|"); if condition == "" then groups = .array~new; g = 0
  do x over groups
    g += 1; w = x~space~makeArray(" "); n = 0
    do while n < w~items
      a = " "; if n = 0 & g > 1 then a = "O"; t = "     A" || a; do 3; n += 1; if n <= w~items then t = t || w[n]~right(3); else t = t"   "; end
      if n >= w~items & g = groups~items then last = t; else out~append(t~strip("T"))
    end
  end
  out~appendAll(ddsLines(last~left(16) || body, words)); return out

/* ---- editing ---- */
/* Edit codes (table 5, page 72, and table 6, page 75).  digits: with leading zeros; -> as wide as the field on paper is */
::routine as400Edited public
  use strict arg digits, decimals, negative, words
  code = words~word(1)~upper; extra = words~word(2); n = digits~length; if decimals == "" then decimals = 0
  if code == "X" then return digits
  if code == "Z" then do; t = digits~strip("L", "0"); return t~right(n); end
  if code == "W" | code == "Y" then do
    if code == "Y" then p = word("- - 2,1 2,2 2,2,1 2,2,2 3,2,2 2,2,4", min(n, 8)); else p = word("- - - - 2,3 4,2 4,3 4,2,2", min(n, 8)); if p == "-" | n > 8 then return digits
    gone = 1; if code == "Y" & n = 7 then gone = 2; if code == "W" & n > 5 then gone = 3
    t = digits; do i = 1 to gone; if t~substr(i, 1) == "0" then t = t~overlay(" ", i); else leave; end
    out = ""; at = 1; do x over p~makeArray(","); if out \== "" then out = out"/"; out = out || t~substr(at, x); at += x; end; return out
  end
  k = "1234ABCDJKLMNOPQ"~pos(code) - 1; if k < 0 then call as400Escape "CPF7302", "The edit code" code "is not modelled."
  commas = k // 4 < 2; zero = k // 2 = 0; sign = k % 4; whole = digits~left(n - decimals); part = digits~right(decimals)
  w = whole~length; if commas then w += max(0, (whole~length - 1) % 3); w += decimals + (decimals > 0); behind = word("0 2 1 0", sign + 1); front = sign = 3 | (extra \== "" & extra \== "*")
  t = whole~strip("L", "0"); if commas then do; c = ""; do while t~length > 3; c = ","t~right(3)c; t = t~left(t~length - 3); end; t = t || c; end
  if decimals > 0 then t = t"."part; if t == "" then t = "0"; if digits = 0 & \zero then t = ""
  blank = digits = 0 & \zero; if sign = 3 & negative & \blank then t = "-"t; if extra \== "" & extra \== "*" & \blank then t = extra || t
  if extra == "*" then t = copies("*", max(0, w + front - t~length)) || t; else t = t~right(w + (sign = 3) + (extra \== ""))
  if behind > 0 then do; if negative & \blank then t = t || word("CR -", sign); else t = t || copies(" ", behind); end
  return t
/* Edit words (page 77): body, status, expansion.  -> how many digits: with a zero in the first column counted, and not */
::routine as400EditPlaces public
  use strict arg word, digits
  n = 0; stop = as400EditStop(word, digits); do i = 1 to word~length; c = word~substr(i, 1); if c == " " | i = stop then n += 1; end
  first = n; if word~left(1) == "0" | word~left(1) == "*" then first = n - 1; return .array~of(n, first)
::routine as400EditStop public            /* a star behind the last blank belongs to the expansion when the blanks are enough */
  use strict arg word, digits
  stop = word~verify("0*", "M"); if stop > word~lastPos(" ") & word~countStr(" ") = digits then return 0; return stop
::routine as400EditWord public
  use strict arg digits, negative, word, currency = "$"
  n = digits~length; stop = as400EditStop(word, n); star = .false; if stop > 0 then star = word~substr(stop, 1) == "*"; fill = " "; if star then fill = "*"
  m = as400EditPlaces(word, n); counted = m[1] = n; if \counted & m[2] \= n then call as400Escape "CPF7302", "The edit word '"word"' has places for" m[1] "digits, and not for" n"."
  floating = 0; if stop > 2 then if word~substr(stop - 1, 1) == currency then floating = stop - 1          /* in the first column it is fixed */
  body = 0; do i = 1 to word~length; if word~substr(i, 1) == " " | i = stop then body = i; end
  out = ""; if floating > 0 then out = fill; k = 0; on = .false; first = 0          /* a floating sign has its place before the body */
  do i = 1 to body
    c = word~substr(i, 1); if i = floating then iterate
    select
      when i = stop & \counted then c = fill                                      /* a zero before all the places: at least one digit may go */
      when c == " " | i = stop then do
        k += 1; d = digits~substr(k, 1); if d \== "0" then on = .true
        if on then c = d; else c = fill; if on & first = 0 then first = out~length + 1; if i = stop | (\counted & k = 1) then on = .true
      end
      when i = 1 & c == currency then nop
      when c == "&" then c = " "
      when on then do; if first = 0 then first = out~length + 1; end
      otherwise c = fill
    end
    out = out || c
  end
  if floating > 0 & on then do; if first = 0 then first = out~length + 1; out = out~overlay(currency, first - 1); end
  rest = word~substr(body + 1); u = rest~upper; e = u~pos("CR"); m = u~pos("-")
  if \negative then if e > 0 & (m = 0 | e < m) then rest = rest~overlay("  ", e); else if m > 0 then rest = rest~overlay(" ", m)
  return out || rest~translate(" ", "&")
/* A spooled file as a picture (SVG), its pages one below the other: paper with bars, as such printers had it.  Bold and underlined by the marks */
::routine as400PaperPicture public
  use strict arg spooled
  parse value spooled~paper with long wide lpi cpi .; cx = 96 / cpi; cy = 96 / lpi; edge = 40; w = wide * cx + 2 * edge; h = long * cy; pages = .array~new; now = .array~new
  do l over spooled~lines; if l~left(1) == "0C"x then do; pages~append(now); now = .array~new; l = l~substr(2); end; now~append(l); end; pages~append(now)
  size = min(cy, cx / .6)~format(, 2); out = .array~new; all = pages~items * (h + 14)
  out~append('<svg xmlns="http://www.w3.org/2000/svg" width="'w~format(, 0)'" height="'all~format(, 0)'" font-family="Liberation Mono, Courier New, monospace" font-size="'size'">'); out~append('<rect width="100%" height="100%" fill="#8a8f8c"/>'); top = 0; page = 0
  do p over pages
    page += 1; out~append('<rect class="sheet" x="0" y="'top'" width="'w'" height="'h'" fill="#fdfcf5"/>'); do i = 0 by 6 while i < long; out~append('<rect x="'edge - 6'" y="'top + i * cy'" width="'w - 2 * edge + 12'" height="'min(3, long - i) * cy'" fill="#dcefdc"/>'); end
    do y = top + 8 by 16 while y < top + h; out~append('<circle cx="14" cy="'y'" r="4" fill="#8a8f8c"/><circle cx="'w - 14'" cy="'y'" r="4" fill="#8a8f8c"/>'); end
    do n = 1 to p~items
      bold = copies("0", wide); do m over spooled~marks; parse var m a b c d k; if a = page & b = n then if k == "B" then bold = bold~overlay(copies("1", d), c); else out~append('<rect class="under" x="'edge + (c - 1) * cx'" y="'top + n * cy - 1.5'" width="'d * cx'" height="1"/>'); end
      i = 1; t = p[n]; do while i <= t~length; b = bold~substr(i, 1); e = bold~verify(b, , i); if e = 0 | e > t~length then e = t~length + 1; u = t~substr(i, e - i)
        if u \= "" then do; k = u~verify(" ") - 1; u = u~strip; at = ""; do z = 0 to u~length - 1; at = at (edge + (i + k - 1 + z) * cx)~format(, 1); end; out~append('<text x="'at~strip'" y="'top + n * cy - cy * .28'" xml:space="preserve"' || copies(' font-weight="bold"', b)'>'u~changeStr("&", "&amp;")~changeStr("<", "&lt;")'</text>'); end; i = e; end
    end
    top += h + 14
  end
  out~append("</svg>"); return out~makeString("L", "0A"x)
