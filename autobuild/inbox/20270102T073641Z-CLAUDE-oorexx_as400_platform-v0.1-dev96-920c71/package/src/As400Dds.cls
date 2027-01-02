/* As400Dds.cls - DDS, the one description that database, screens and programs share: a referee for its form, and what it says.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * DDS goes by columns, and a line that is one column off means something else.  So the referee reads the whole source, says
 * everything that is wrong with its line and position, and does not repair.  The columns are IBM's:
 *   1-5 sequence   6 form type, A or blank   7 * a comment   7-16 condition (display files)   17 kind of name   19-28 name
 *   29 R a reference   30-34 length   35 type   36-37 decimals   38 usage   39-44 place (display files)   45-80 keywords */
::requires "As400Core.cls"
::options digits 40

::class As400DdsProblem public inherit As400Module
::attribute severity get                   /* ERROR; NOTE: it is right, and this platform does not do it */
::attribute line get
::attribute position get
::attribute text get
::method init
  expose severity line position text
  use strict arg severity, line, position, text
::method string
  expose severity line position text
  if line = 0 then return severity text
  return severity "line" line "position" position":" text

/* a line's meaning: a record format, a join, a field, a key, a select or omit */
::class As400DdsEntry public inherit As400Module
::attribute kind get                       /* FILE R J FIELD K S O AND */
::attribute name get
::attribute line get
::attribute refers
::attribute length
::attribute type
::attribute decimals
::attribute usage
::attribute condition                      /* of a printer file: "30 N31|32", one of the groups has to be true; "" always */
::attribute row                            /* the place on the paper: a line or "", a position or "+2" */
::attribute column
::attribute origin                         /* a reference: .Array of (the file, its field) */
::attribute fields                         /* of a record format in a physical or logical file: what belongs to it */
::attribute keys
::attribute selects
::attribute joins
::attribute keywords get                   /* .Array of .Array(name, text in the brackets, line) */
::method init
  expose kind name line keywords
  use strict arg kind, name, line
  keywords = .array~new; self~refers = .false; self~length = ""; self~type = ""; self~decimals = ""; self~usage = ""; self~condition = ""; self~row = ""; self~column = ""; self~origin = .nil
  self~fields = .array~new; self~keys = .array~new; self~selects = .array~new; self~joins = .array~new
::method all                               /* the texts of a keyword that can stand more than once */
  expose keywords
  use strict arg name
  out = .array~new; do k over keywords; if k[1] == name then out~append(k[2]); end; return out
::method keyword                           /* its text, "" for one without brackets, or .nil */
  expose keywords
  use strict arg name
  do k over keywords; if k[1] == name then return k[2]; end
  return .nil

::class As400DdsReferee public inherit As400Module
::attribute problems get
::attribute file get                       /* As400DdsEntry of the keywords before the first format */
::attribute formats get                    /* .Array of entries of kind R */
::attribute fields get
::attribute keys get
::attribute selects get                    /* S O and AND, in their order */
::method kindName private
  expose kind
  return word("physical logical display printer", pos(kind, "PLDW")) "files"
/* kind: P L D, and W for a printer */
::method init
  expose kind problems file formats fields keys selects joins known lost open cond keyCond
  use strict arg kind, lines
  problems = .array~new; formats = .array~new; fields = .array~new; keys = .array~new; selects = .array~new; joins = .array~new
  lost = .false                              /* a line could not be read: what needs all lines is not judged then */
  known = self~class~keywords; file = .As400DdsEntry~new("FILE", "", 0)
  n = 0; now = file; pending = ""; first = 0; open = ""; cond = ""; keyCond = ""
  do l over lines
    n += 1; l = l~strip("T", "0D"x)~strip("T")
    if l == "" then iterate
    if l~pos("09"x) > 0 then do; self~wrong(n, l~pos("09"x), "There is a tabulator. DDS goes by columns, and only blanks fill them."); lost = .true; iterate; end
    if l~length > 80 then do; self~wrong(n, 81, "The line has" l~length "characters; a DDS line ends in position 80."); lost = .true; iterate; end
    c = l~verify(xrange("20"x, "FF"x)); if c > 0 then do; self~wrong(n, c, "There is a control character, X'"l~substr(c, 1)~c2x"'."); lost = .true; iterate; end
    if l~substr(7, 1) == "*" then iterate
    if l~left(2) == "**" | l~strip~left(2) == "//" | l~strip~left(2) == "/*" | l~strip~left(2) == "--" then do; self~wrong(n, 1, "This is no comment of DDS: a comment has * in position 7."); lost = .true; iterate; end
    if \self~formType(n, l) then do; lost = .true; iterate; end
    joined = pending \== ""
    if joined then if l~substr(7, 38) \= "" then do; self~wrong(first, 45, "The keywords have an open bracket or quote, or end with + or -, and the next line does not carry them on."); pending = ""; joined = .false; end
    if kind == "W" & \joined then if self~conditions(n, l) then iterate
    if \joined then do; e = self~entry(n, l); keyCond = cond; if e \== .nil then do; now = e; if e~kind == "FIELD" then keyCond = ""; end; end
    text = l~substr(45)~strip("T")
    if \joined then first = n
    if joined then do                                                          /* + drops the blanks before the text, - keeps them */
      if pending~right(1) == "+" then text = pending~left(pending~length - 1) || text~strip("L")
      else if pending~right(1) == "-" then text = pending~left(pending~length - 1) || text
      else text = pending || text
    end
    pending = ""
    if text == "" then iterate
    if self~isOpen(text) | text~right(1) == "+" | text~right(1) == "-" then do; pending = text; iterate; end
    self~take(first, now, text)
  end
  if pending \== "" then self~wrong(first, 45, "The keywords have an open bracket or quote, or end with + or -, and the source ends.")
  if open \== "" then self~wrong(n, 7, "Indicators stand at the end, and nothing that they are for.")
  if kind == "W" then self~paper; else if kind \== "D" then self~whole; else if formats~items = 0 & \lost then self~wrong(0, 0, "There is no record format: R in position 17.")
::method keywords class                    /* name -> .Directory of kinds -> .Array(levels, state); read once */
  expose table
  if var("TABLE") then return table
  table = .directory~new; s = .stream~new(filespec("location", .context~package~name)"dds-keywords.txt")
  do l over s~arrayIn
    if l~strip == "" | l~left(2) == "--" then iterate
    if l~left(2) == "D " then do; do w over l~subWord(2)~makeArray(" "); self~know(table, w, "D", "", ""); end; iterate; end
    parse var l kinds name levels state .
    do k over kinds~makeArray(""); self~know(table, name, k, levels, state); end
  end
  s~close
  do i = 1 to 24; self~know(table, "CA"i~right(2, "0"), "D", "", ""); self~know(table, "CF"i~right(2, "0"), "D", "", ""); end
  return table
::method know class private
  use strict arg table, name, kind, levels, state
  if table[name] == .nil then table[name] = .directory~new
  table[name][kind] = .array~of(levels, state)
::method ok                                /* no ERROR */
  expose problems
  do p over problems; if p~severity == "ERROR" then return .false; end
  return .true
::method errors                            /* all of them as text, or "" */
  expose problems
  t = ""; do p over problems; if p~severity == "ERROR" then t = t || "0A"x || p~string; end
  return t~substr(2)
::method wrong
  expose problems
  use strict arg line, position, text, severity = "ERROR"
  problems~append(.As400DdsProblem~new(severity, line, position, text))
/* Position 6.  When the A stands elsewhere the whole line is shifted: that is said, once, instead of ten errors after it */
::method formType private
  use strict arg n, l
  f = l~substr(6, 1)
  if f == "A" then return .true
  if f == "a" then do; self~wrong(n, 6, "The form type is a small a; it is A."); return .false; end
  p = l~verify(" 0123456789")
  if p > 0 & p < 45 then if l~substr(p, 1) == "A" & (l~substr(p + 1, 1) == " " | l~substr(p + 1, 1) == "*") & p < 16 then do
    self~wrong(n, p, "The form type A stands in position" p", not in 6: the line is" abs(p - 6) word("positions position", 1 + (abs(p - 6) = 1)) "too far to the" word("left right", 1 + (p > 6))"."); return .false
  end
  if f == " " then return .true
  self~wrong(n, 6, "Position 6 is '"f"'; the form type of DDS is A."); return .false
/* the columns 7 to 44 */
::method entry private
  expose kind formats fields keys selects joins lost early cond
  use strict arg n, l
  before = self~problems~items
  if "PL"~pos(kind) > 0 & l~substr(7, 10) \= "" then self~wrong(n, 7 + l~substr(7, 10)~verify(" ") - 1, "Positions 7 to 16 are for conditions of display files;" self~kindName "have none.")
  if kind == "D" then self~condition(n, l)
  t = l~substr(17, 1); allowed = word("RK RKSOJ RH R", pos(kind, "PLDW"))
  if t \== " " & allowed~pos(t) = 0 then do; self~wrong(n, 17, "Position 17 is '"t"'; for" self~kindName "it is" allowed~makeArray("")~toString("L", " ") "or blank."); lost = .true; return .nil; end
  if t == "H" then return .nil
  if l~substr(18, 1) \== " " then self~wrong(n, 18, "Position 18 is reserved; it is '"l~substr(18, 1)"'.")
  name = l~substr(19, 10); ref = l~substr(29, 1); rest = l~substr(29, 16)
  if name = "" then do
    if t == "J" then do
      if formats~items = 0 then do; self~wrong(n, 17, "The join stands before the record format."); return .nil; end
      if fields~items > 0 | keys~items > 0 then self~wrong(n, 17, "Joins stand between the record format and its first field.")
      if rest \= "" then self~wrong(n, 29 + rest~verify(" ") - 1, "A join has nothing in positions 29 to 44.")
      e = .As400DdsEntry~new("J", "", n); joins~append(e); return e
    end
    if t == "S" | t == "O" then do; e = .As400DdsEntry~new(t, "", n); selects~append(e); return e; end
    if t \== " " then do; self~wrong(n, 19, "A" t "in position 17 needs a name in 19 to 28."); return .nil; end
    if kind == "W" & l~substr(39, 6) \= "" then do                                  /* a constant has a place and no name */
      if l~substr(29, 10) \= "" then self~wrong(n, 29, "A constant has nothing in positions 29 to 38.")
      if formats~items = 0 then do; self~wrong(n, 39, "The constant stands before the record format."); return .nil; end
      e = .As400DdsEntry~new("FIELD", "", n); fields~append(e); self~placed(n, l, e); return e
    end
    if rest \= "" & kind \== "D" then self~wrong(n, 29 + rest~verify(" ") - 1, "There is" rest~strip "in the columns of a field, and no name in 19 to 28.")
    return .nil                                                               /* keywords of what stands before */
  end
  if t == "J" then do; self~wrong(n, 19, "A join has no name; its files stand in JOIN(FROM TO)."); return .nil; end
  if name~left(1) == " " then do; self~wrong(n, 19 + name~verify(" ") - 1, "The name" name~strip "begins in position" 19 + name~verify(" ") - 1"; it begins in 19."); name = name~strip"         "; end
  name = name~strip("T")
  if name~upper \== name then self~wrong(n, 19, "The name" name "has small letters.")
  letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ$#@"; c = name~upper~verify(letters"0123456789_")
  none = t == "K" & name == "*NONE"                                           /* a place in the key that is left out */
  if none then nop
  else if c > 0 then self~wrong(n, 18 + c, "'"name~substr(c, 1)"' cannot be in a name; perhaps the name" name "is too long or a column was missed.")
  else if letters~pos(name~upper~left(1)) = 0 then self~wrong(n, 19, "The name" name "does not begin with a letter.")
  name = name~upper
  select case t
    when "R" then do
      if rest \= "" & rest~left(1) == " " | rest~left(1) == "R" then self~wrong(n, 29 + max(0, rest~verify(" ") - 1), "A record format has nothing in positions 29 to 44.")
      do f over formats; if f~name == name then self~wrong(n, 19, "There are two record formats" name"."); end
      if kind == "P" & formats~items > 0 then self~wrong(n, 17, "A physical file has one record format, and this is the second.")
      e = .As400DdsEntry~new("R", name, n); formats~append(e); if kind == "D" then fields~empty
      else do; fields = e~fields; keys = e~keys; selects = e~selects; joins = e~joins; end
    end
    when "K" then do
      if rest \= "" then self~wrong(n, 29 + rest~verify(" ") - 1, "A key field has nothing in positions 29 to 44.")
      if selects~items > 0 then self~wrong(n, 17, "Key fields stand before select and omit.")
      do k over keys; if k~name == name & \none then self~wrong(n, 19, name "is a key field twice."); end
      e = .As400DdsEntry~new("K", name, n); keys~append(e)
    end
    when "S", "O" then do; e = .As400DdsEntry~new(t, name, n); selects~append(e); end
    otherwise do
      if formats~items = 0 & \var("EARLY") then self~wrong(n, 17, "The field" name "stands before the record format: a line with R in position 17."); if formats~items = 0 then early = 1
      if selects~items > 0 then do; e = .As400DdsEntry~new("AND", name, n); selects~append(e); return e; end
      if keys~items > 0 then self~wrong(n, 19, "The field" name "stands behind a key field; fields come first.")
      do f over fields; if f~name == name then self~wrong(n, 19, "There are two fields" name "in" formats~lastItem~name"."); end
      e = .As400DdsEntry~new("FIELD", name, n); fields~append(e); self~attributes(n, l, e)
    end
  end
  return e
::method condition private
  use strict arg n, l
  c = l~substr(7, 10); if c = "" then return
  if "AO "~pos(c~left(1)) = 0 & c~left(1) \== "*" then self~wrong(n, 7, "Position 7 is '"c~left(1)"'; it is A, O or blank in a condition.")
  if c~pos("*") > 0 then return                                               /* the name of a display size */
  do i = 2 to 8 by 3
    w = c~substr(i, 3); if w = "" then iterate
    if w~left(1) \== " " & w~left(1) \== "N" | \w~right(2)~datatype("W") | w~right(2)~pos(" ") > 0 | w~right(2) == "00" then self~wrong(n, 6 + i, "'"w"' is no indicator: blank or N, then 01 to 99, in positions 8-10, 11-13, 14-16.")
  end
/* length, type, decimals, usage, place */
::method attributes private
  expose kind
  use strict arg n, l, e
  ref = l~substr(29, 1); e~refers = ref == "R"
  if ref \== " " & ref \== "R" then self~wrong(n, 29, "Position 29 is '"ref"'; it is R, a reference, or blank.")
  d = l~substr(30, 5); y = l~substr(35, 1); q = l~substr(36, 2); u = l~substr(38, 1); at = l~substr(39, 6)
  if d \= "" then do
    if d~right(1) == " " then self~wrong(n, 30, "The length" d~strip "ends in position" 29 + d~strip("T")~length"; it ends in 34.")
    d = d~strip
    if d~verify("0123456789") = 0 then do; if d < 1 then self~wrong(n, 30, "The length of" e~name "is 0."); end
    else if d~verify("+-0123456789") = 0 & "+-"~pos(d~left(1)) > 0 & d~length > 1 then do; if \e~refers & kind \== "L" then self~wrong(n, 30, "The length" d "is relative, and there is no R in position 29."); end
    else self~wrong(n, 30, "The length of" e~name "is '"d"'.")
    e~length = d
  end
  if kind == "W" then self~placed(n, l, e)
  if q \= "" then do
    if q~right(1) == " " then self~wrong(n, 36, "The decimal positions" q~strip "stand in 36; they end in 37.")
    q = q~strip; if \q~datatype("W") | q~verify("+-0123456789") > 0 then do; self~wrong(n, 36, "The decimal positions of" e~name "are '"q"'."); q = ""; end
    e~decimals = q
  end
  types = "APSBFLTZHGJEO5"; if kind == "D" then types = "AXNSYWIMDFLTZJEOG+"; if kind == "W" then types = "ASFLTZGJEO"
  if y \== " " then do; if types~pos(y) = 0 then do; self~wrong(n, 35, "Position 35 is '"y"', which is no" word("data_type keyboard_shift", 1 + (kind == "D"))~translate(" ", "_") "of" self~kindName"."); y = ""; end; e~type = y; end
  if kind == "D" then do
    if "OIBHMP "~pos(u) = 0 then self~wrong(n, 38, "The usage is '"u"'; it is O, I, B, H, M, P or blank.")
    do w over .array~of(.array~of(39, "line", 27), .array~of(42, "position", 132))
      v = l~substr(w[1], 3); if v = "" | v~strip~left(1) == "+" then iterate
      if v~right(1) == " " then self~wrong(n, w[1], "The" w[2] v~strip "does not end in position" w[1] + 2"."); v = v~strip
      if \v~datatype("W") then self~wrong(n, w[1], "The" w[2] "is '"v"'."); else if v < 1 | v > w[3] then self~wrong(n, w[1], "The" w[2] v "is not on a screen.")
    end
    return
  end
  if kind == "W" then do
    if "OP "~pos(u) = 0 then self~wrong(n, 38, "The usage is '"u"'; for printer files it is O, P or blank."); e~usage = u~strip; if e~refers then return
    if e~length == "" then do; self~wrong(n, 30, "The field" e~name "has no length."); return; end
    if y == " " | y == "" then do; y = word("A S", 1 + (e~decimals \== "")); e~type = y; end
    if "AS"~pos(y) = 0 then do; self~wrong(n, 35, "The type" y "of" e~name "(floating point, date, time or double-byte) is not modelled."); return; end
    self~limits(n, e); return
  end
  if at \= "" then self~wrong(n, 39 + at~verify(" ") - 1, "Positions 39 to 44 are the place on a screen;" self~kindName "leave them blank. '"at~strip"' may belong to the keywords, which begin in 45.")
  if u \== " " & \(u == "B" | kind == "L" & "IN"~pos(u) > 0) then self~wrong(n, 38, "The usage is '"u"'; for" self~kindName "it is" word("B B,_I,_N", 1 + (kind == "L"))~translate(" ", "_") "or blank.")
  e~usage = u~strip
  if e~refers then return
  if kind == "L" then do                                                       /* what is left blank is as in the physical file */
    if "FLTZHGJEO5"~pos(y) > 0 & y \== "" & y \== " " then self~wrong(n, 35, "The type" y "of" e~name "(floating point, date, time, double-byte or hexadecimal) is not modelled.")
    return
  end
  if "LTZ"~pos(y) > 0 & y \== "" & y \== " " then do           /* a date, a time, a timestamp, in the form of *ISO (v0.1-dev96) */
    if e~length \== "" then self~wrong(n, 30, "The length of" e~name "stays blank: type" y "has its own."); if e~decimals \== "" then self~wrong(n, 36, e~name "is type" y "and has decimal positions."); e~length = word("10 8 26", "LTZ"~pos(y)); return
  end
  if e~length == "" then do; self~wrong(n, 30, "The field" e~name "has no length."); return; end
  if y == " " | y == "" then do; y = word("A P", 1 + (e~decimals \== "")); e~type = y; end                    /* IBM's default */
  if "FHGJEO5"~pos(y) > 0 then do; self~wrong(n, 35, "The type" y "of" e~name "(floating point, double-byte or hexadecimal) is not modelled."); return; end
  self~limits(n, e)
::method limits private
  use strict arg n, e
  if \e~length~datatype("W") then return
  if e~type == "A" then do; if e~decimals \== "" then self~wrong(n, 36, e~name "is characters and has decimal positions."); if e~length > 32766 then self~wrong(n, 30, e~name "has" e~length "characters; 32766 are the most."); return; end
  top = word("31 31 9", pos(e~type, "PSB")); if e~decimals == "" then e~decimals = 0
  if e~length > top then self~wrong(n, 30, e~name "has" e~length "digits; type" e~type "has" top "at most here.")
  if e~decimals > e~length then self~wrong(n, 36, e~name "has more decimal positions than digits.")
/* ---- a printer file: indicators over several lines, places on the paper ---- */
::method conditions private                /* -> does the line have only indicators? */
  expose open cond
  use strict arg n, l
  a = l~substr(7, 1); t = ""; cond = ""
  if "AO "~pos(a) = 0 then self~wrong(n, 7, "Position 7 is '"a"'; it is A, O or blank.")
  do i = 8 to 14 by 3
    w = l~substr(i, 3); if w = "" then iterate
    if " N"~pos(w~left(1)) = 0 | \w~right(2)~datatype("W") | w~right(2)~pos(" ") > 0 | w~right(2) == "00" then do; self~wrong(n, i, "'"w"' is no indicator: blank or N, then 01 to 99, in positions 8-10, 11-13, 14-16."); iterate; end
    t = t w~strip
  end
  t = t~strip; if a == "O" & open == "" then self~wrong(n, 7, "An O begins no condition: there is none before it.")
  if open \== "" then do; if a == "O" then t = open"|"t; else t = (open t)~strip; end
  if l~substr(17) = "" then do; open = t; return .true; end
  open = ""; cond = t; return .false
::method placed private
  expose cond
  use strict arg n, l, e
  e~condition = cond; r = l~substr(39, 3); c = l~substr(42, 3)
  if r \= "" then do; if r~right(1) == " " then self~wrong(n, 39, "The line" r~strip "does not end in position 41."); r = r~strip; if \r~datatype("W") then self~wrong(n, 39, "The line is '"r"'."); else do; if r < 1 | r > 255 then self~wrong(n, 39, "The line is 1 to 255, not" r"."); e~row = r + 0; end; end
  if c = "" then do; if e~usage \== "P" & l~substr(38, 1) \== "P" then self~wrong(n, 42, "There is no position in 42 to 44."); return; end
  if c~right(1) == " " then self~wrong(n, 42, "The position" c~strip "does not end in position 44."); c = c~strip
  if c~left(1) == "+" then do; v = c~substr(2); if \v~datatype("W") | v == "" | v~pos("-") > 0 then self~wrong(n, 42, "The position is '"c"'."); if e~row \== "" then self~wrong(n, 42, "With" c "the line stays blank."); e~column = c; return; end
  if \c~datatype("W") then self~wrong(n, 42, "The position is '"c"'."); else do; if c < 1 | c > 255 then self~wrong(n, 42, "The position is 1 to 255, not" c"."); e~column = c + 0; end
/* what only the whole printer file shows */
::method paper private
  expose file formats lost
  if formats~items = 0 then do; if \lost then self~wrong(0, 0, "There is no record format: R in position 17."); return; end
  if lost then return
  do k over file~keywords; if wordPos(k[1], "SKIPA SKIPB") > 0 & k[4] == "" then self~wrong(k[3], 7, k[1] "at the file level needs an indicator."); end
  do f over formats
    lined = .false; before = .false
    do e over f~fields; if e~row \== "" then lined = .true; end
    do e over f~fields
      if lined & e~row == "" & e~column~string~left(1) \== "+" & e~usage \== "P" then self~wrong(e~line, 39, "One field of" f~name "has a line, so each has one, or +n in the position.")
      if e == f~fields[1] & e~column~string~left(1) == "+" then self~wrong(e~line, 42, "The first field of a record has nothing before it for" e~column".")
      n = 0; do w over .array~of("DFT", "DATE", "TIME", "PAGNBR", "MSGCON"); if e~keyword(w) \== .nil then n += 1; end
      if e~name == "" & n \= 1 then self~wrong(e~line, 45, "A constant has one of: a text in quotes, DATE, TIME, PAGNBR, MSGCON.")
      if e~name \== "" & n > 0 then self~wrong(e~line, 45, e~name "has a name; its text comes from the program, and not from the file.")
      self~together(e, "EDTCDE EDTWRD DFT MSGCON", "do not go together")
      if (e~keyword("EDTCDE") \== .nil | e~keyword("EDTWRD") \== .nil) & e~name \== "" & \e~refers & e~type \== "S" then self~wrong(e~line, 45, e~name "is characters, and is not edited.")
    end
    do e over .array~of(f)~union(f~fields); do k over e~keywords
      if wordPos(k[1], "SKIPA SKIPB SPACEA SPACEB") = 0 then iterate
      if lined then self~wrong(k[3], 45, k[1] "does not go together with lines in positions 39 to 41.")
      low = k[1]~left(4) == "SKIP"; if \k[2]~datatype("W") then self~wrong(k[3], 45, k[1]"("k[2]") needs a number."); else if k[2] < low | k[2] > 255 then self~wrong(k[3], 45, k[1] "takes" low+0 "to 255, not" k[2]".")
    end; end
  end
/* ---- positions 45 to 80 ---- */
::method isOpen private
  use strict arg t
  quote = .false; depth = 0
  do c over t~makeArray(""); if c == "'" then quote = \quote; if quote then iterate; if c == "(" then depth += 1; if c == ")" then depth -= 1; end
  return quote | depth > 0
::method take private
  expose kind known file formats keyCond
  use strict arg n, entry, text
  i = 1
  do while i <= text~length
    if text~substr(i, 1) == " " then do; i += 1; iterate; end
    at = min(80, 44 + i)
    if text~substr(i, 1) == "'" then do                                       /* a constant */
      if "DW"~pos(kind) = 0 then self~wrong(n, at, "There is text in quotes and no keyword before it; only display and printer files have constants.")
      e = i; do forever; e = text~pos("'", e + 1); if text~substr(e + 1, 1) \== "'" then leave; e += 1; end
      if kind == "W" then do; if entry~kind \== "FIELD" then self~wrong(n, at, "There is text in quotes and no place for it in positions 39 to 44."); entry~keywords~append(.array~of("DFT", text~substr(i, e - i + 1), n, "")); end
      i = e + 1; iterate
    end
    e = text~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_", "N", i); if e = 0 then e = text~length + 1
    if e = i then do; self~wrong(n, at, "'"text~substr(i, 1)"' begins no keyword."); return; end
    name = text~substr(i, e - i); inside = ""; i = e
    if text~substr(i, 1) == "(" then do
      depth = 0; quote = .false
      do e = i to text~length; c = text~substr(e, 1); if c == "'" then quote = \quote; if quote then iterate; if c == "(" then depth += 1; if c == ")" then do; depth -= 1; if depth = 0 then leave; end; end
      inside = text~substr(i + 1, e - i - 1)~strip; i = e + 1
    end
    else if text~substr(i)~strip("L")~left(1) == "(" then do; self~wrong(n, at, "There is a blank between" name "and its bracket."); return; end
    if name~upper \== name then self~wrong(n, at, "The keyword" name "has small letters."); name = name~upper
    k = known[name]
    if k == .nil then do; self~wrong(n, at, "There is no DDS keyword" name"." || self~nearest(name)); iterate; end
    x = k[kind]
    if x == .nil then do; t = ""; do o over k~allIndexes~sort; t = t"," word("physical logical display printer", pos(o, "PLDW")); end; self~wrong(n, at, name "is no keyword of" self~kindName"; it is one of" t~substr(3) "files."); iterate; end
    if name == "CCSID" & kind == "P" | name == "CCSID" & kind == "L" then if wordPos(inside~word(1), "37 1208") = 0 | inside~words > 1 then self~wrong(n, at, "CCSID("inside"): a field has the job's own code page here, 37, or 1208, UTF-8, whose length is in bytes.")
    if entry~keyword(name) \== .nil & kind \== "D" & wordPos(name, "JFLD JDUPSEQ") = 0 then self~wrong(n, at, name "stands here twice.")
    entry~keywords~append(.array~of(name, inside, n, keyCond))
    if kind == "D" then iterate
    level = word("F R J V K S S S", wordPos(entry~kind, "FILE R J FIELD K S O AND"))
    if x[1]~pos(level) = 0 then self~wrong(n, at, name "stands at the" self~levelName(level) "level; it belongs to the" self~levelName(x[1]~left(1)) "level" || word("._ ,_before_the_first_record_format.", 1 + (x[1] == "F"))~translate(" ", "_")~strip("T"))
    else if x[2] == "" then self~wrong(n, at, "The keyword" name "is right, and is not modelled here.")
  end
::method levelName private
  use strict arg l
  return word("file record join field key select/omit", pos(l, "FRJVKS"))
::method nearest private                   /* a keyword of this kind one or two letters away */
  expose kind known
  use strict arg name
  best = 3; found = ""
  do k over known~allIndexes~sort; if known[k][kind] == .nil then iterate; if abs(k~length - name~length) > 2 then iterate; d = distance(name, k); if d < best then do; best = d; found = k; end; end
  if found == "" | best >= name~length - 1 then return ""
  return " Did the author mean" found"?"
/* ---- what only the whole source shows ---- */
::method whole private
  expose kind file formats lost early
  if formats~items = 0 then do; if \lost & \var("EARLY") then self~wrong(0, 0, "There is no record format: R in position 17."); return; end
  if lost then return
  keyed = .true; do f over formats; if f~keys~items = 0 then keyed = .false; end
  self~together(file, "UNIQUE FIFO LIFO FCFO REFACCPTH", "are two answers to the same question, the order of equal keys")
  do w over .array~of("UNIQUE", "FIFO", "LIFO"); if file~keyword(w) \== .nil & \keyed then self~wrong(self~lineOf(file, w), 45, "The file is" w "and has no key field."); end
  if file~keyword("REFACCPTH") \== .nil & file~keyword("DYNSLT") \== .nil then self~wrong(self~lineOf(file, "DYNSLT"), 45, "REFACCPTH brings its own DYNSLT.")
  do f over formats
    if kind == "P" & f~fields~items = 0 & f~keyword("FORMAT") == .nil then self~wrong(f~line, 19, "The record format" f~name "has no fields.")
    if f~keyword("FORMAT") \== .nil & f~fields~items > 0 then self~wrong(f~fields[1]~line, 19, "With FORMAT the fields come from the other file.")
    do k over f~keys
      self~together(k, "ABSVAL SIGNED DIGIT ZONE", "do not go together"); self~together(k, "ABSVAL SIGNED UNSIGNED", "do not go together")
      if k~name == "*NONE" & kind == "P" then self~wrong(k~line, 19, "*NONE is for the keys of logical files.")
    end
    if kind == "L" then self~logical(f)
    if kind == "P" & f~fields~items > 0 then do k over f~keys; self~among(k); end
  end
::method lineOf private
  use strict arg e, name
  do k over e~keywords; if k[1] == name then return k[3]; end
  return e~line
::method together private                  /* keywords that exclude each other */
  use strict arg e, names, why
  first = ""
  do k over e~keywords; if wordPos(k[1], names) = 0 then iterate; if first \== "" then self~wrong(k[3], 45, first "and" k[1] why"."); else first = k[1]; end
::method logical private
  expose file formats
  use strict arg f
  p = f~keyword("PFILE"); j = f~keyword("JFILE"); dynamic = file~keyword("DYNSLT") \== .nil
  if j \== .nil then do
    if p \== .nil then self~wrong(self~lineOf(f, "PFILE"), 45, "PFILE and JFILE exclude each other.")
    if formats~items > 1 then self~wrong(f~line, 17, "A join logical file has one record format.")
    if j~words < 2 then self~wrong(self~lineOf(f, "JFILE"), 45, "JFILE needs two files at least; the same file can stand twice.")
    if j~words > 256 then self~wrong(self~lineOf(f, "JFILE"), 45, "JFILE takes 256 files.")
    if f~keyword("FORMAT") \== .nil then self~wrong(self~lineOf(f, "FORMAT"), 45, "FORMAT is not for join logical files.")
    if file~keyword("REFACCPTH") \== .nil then self~wrong(self~lineOf(file, "REFACCPTH"), 45, "REFACCPTH is not for join logical files.")
    if file~keyword("UNIQUE") \== .nil then self~wrong(self~lineOf(file, "UNIQUE"), 45, "UNIQUE of a join logical file is not modelled.")
    if f~fields~items = 0 then self~wrong(f~line, 19, "A join logical file names every field.")
    if f~joins~items \= j~words - 1 & j~words > 1 then self~wrong(f~line, 17, "There are" j~words - 1 "secondary files and" f~joins~items "joins (J in position 17); each secondary file has one.")
    do x over f~joins
      if x~all("JFLD")~items = 0 then self~wrong(x~line, 45, "The join has no JFLD(FROM-FIELD TO-FIELD).")
      do y over x~all("JFLD"); if y~words \= 2 then self~wrong(self~lineOf(x, "JFLD"), 45, "JFLD("y") needs a from field and a to field."); end
      if x~keyword("JOIN") == .nil then do; if j~words > 2 then self~wrong(x~line, 45, "With more than two files every join has JOIN(FROM TO)."); end
      else if x~keyword("JOIN")~words \= 2 then self~wrong(x~line, 45, "JOIN needs a from file and a to file.")
    end
    if file~keyword("JDFTVAL") \== .nil & f~selects~items > 0 & \dynamic then self~wrong(f~selects[1]~line, 17, "Select and omit together with JDFTVAL need DYNSLT.")
  end
  else do
    if p == .nil | p == "" then do; self~wrong(f~line, 45, "The record format of a logical file needs PFILE(FILE), or JFILE."); return; end
    n = 0; do x over formats; if x~keyword("PFILE") \== .nil then n += x~keyword("PFILE")~words; end; if n > 32 & f == formats[1] then self~wrong(f~line, 45, "PFILE takes 32 files in one logical file.")
    if f~joins~items > 0 then self~wrong(f~joins[1]~line, 17, "Joins belong to a record format with JFILE.")
    if (formats~items > 1 | p~words > 1) & f~keys~items = 0 & file~keyword("REFACCPTH") == .nil then self~wrong(f~line, 19, "With several formats or files each format needs a key field.")
    do w over .array~of("JDFTVAL"); if file~keyword(w) \== .nil & f == formats[1] then self~wrong(self~lineOf(file, w), 45, w "is for join logical files."); end
    do x over f~fields
      if x~keyword("JREF") \== .nil then self~wrong(self~lineOf(x, "JREF"), 45, "JREF is for join logical files.")
      if x~usage == "N" then self~wrong(x~line, 38, "The usage N is for join logical files.")
      if x~keyword("SST") \== .nil & x~usage \== "I" then self~wrong(x~line, 38, "A field with SST is input only: I in position 38.")
    end
  end
  do x over f~fields
    if j \== .nil & x~usage == "B" then self~wrong(x~line, 38, "A join logical file is read only; its fields are I, N or blank.")
    self~together(x, "CONCAT RENAME SST", "do not go together")
    if x~keyword("CONCAT") \== .nil & (x~length || x~type~strip || x~decimals) \== "" then self~wrong(x~line, 30, "Length, type and decimals of a CONCAT field follow from its parts.")
  end
  if file~keyword("REFACCPTH") \== .nil & f~keys~items + f~selects~items > 0 then do; e = f~keys~firstItem; if e == .nil then e = f~selects[1]; self~wrong(e~line, 17, "With REFACCPTH keys, select and omit come from the other file."); end
  if f~selects~items = 0 then return
  if f~keys~items = 0 & \dynamic then self~wrong(f~selects[1]~line, 17, "Select and omit need a key field, or DYNSLT before the record format.")
  do s over f~selects; self~selection(s, s == f~selects~lastItem); end
  if f~selects[1]~kind == "AND" then self~wrong(f~selects[1]~line, 17, "The first select or omit has S or O in position 17.")
::method among private
  expose fields
  use strict arg e
  do f over fields; if f~name == e~name then return; end
  self~wrong(e~line, 19, e~name "is no field of the record format.")
::method selection private
  use strict arg s, last
  if s~keyword("ALL") \== .nil then do; if s~name \== "" | \last then self~wrong(s~line, 45, "ALL stands without a field name, and last."); return; end
  if s~name == "" then do; self~wrong(s~line, 19, "Select and omit need a field name, or the keyword ALL."); return; end
  n = 0; do k over s~keywords; if wordPos(k[1], "COMP CMP RANGE VALUES") > 0 then n += 1; end
  if n \= 1 then self~wrong(s~line, 45, "Select and omit take one of COMP, RANGE and VALUES.")

::routine distance private                 /* how many letters are different, more or less */
  use strict arg a, b
  row = .array~new; do j = 0 to b~length; row[j + 1] = j; end
  do i = 1 to a~length
    was = row[1]; row[1] = i
    do j = 1 to b~length; k = min(row[j + 1] + 1, row[j] + 1, was + (a~substr(i, 1) \== b~substr(j, 1))); was = row[j + 1]; row[j + 1] = k; end
  end
  return row[b~length + 1]

/* The format level identifier: 13 hexadecimal digits.  IBM names what goes into it (the format's name and length; number,
 * order, names, types, sizes and decimals of the fields); how IBM makes the digits is not public, so these are our own.
 * Keys, select and omit, texts and edit codes do not count. */
::routine as400LevelOf public
  use strict arg format, length, fields    /* of the emulator's DdsField */
  t = format length fields~items; do f over fields; t = t"/"f~name f~type f~digits f~decimals f~usage; end
  h = 7; do c over t~makeArray(""); h = (h * 257 + c~c2d) // 4503599627370449; end
  return h~d2x(13)
