/* CobolTrace.cls -- ANS COBOL on MVS, walked statement by statement.
   The compiler of 1972 has no trace by statement.  But its verbs are reserved
   words, so a copy of the program can be given, before each statement, a
   DISPLAY with the place and a PERFORM of a paragraph that says, by EXHIBIT
   CHANGED NAMED, which fields are not what they were.  The copy is compiled by
   IBM's compiler and run; the member itself is not touched.
     cobolTraced   a member -> the lines of the copy, or a syntax condition 93.900 that says why not
     CobolTrace    what the copy printed -> the steps (the shape of ExecTrace)
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).                         */

/* The words of a source: .Array of .Array(kind, text, line, column); kind W word, S literal, P period, O sign.  Columns 8 to 72. */
::routine cobolWords public
  use strict arg lines
  out = .array~new; n = 0; open = ""; held = .nil; pic = 0
  do l over lines
    n += 1; if "*/"~pos(l~substr(7, 1)) > 0 & l~length >= 7 then iterate
    l = l~left(72); i = 8
    if open \== "" then do                                                  -- a literal goes on behind the first quote of the next line
      i = l~pos(open, 8) + 1; if i = 1 then do; open = ""; iterate; end
      z = closing(l, open, i)
      if z = 0 then iterate
      i = z + 1; open = ""
    end
    do while i <= 72
      c = l~substr(i, 1)
      if c == " " then do; i += 1; iterate; end
      if c == "'" | c == '"' then do
        out~append(.array~of("S", "", n, i)); z = closing(l, c, i + 1)
        if z = 0 then do; open = c; leave; end
        i = z + 1; iterate
      end
      if c == "." & l~substr(i + 1, 1) == " " then do; out~append(.array~of("P", ".", n, i)); i += 1; pic = 0; iterate; end
      if pic = 0 & "(),;=<>+"~pos(c) > 0 then do; out~append(.array~of("O", c, n, i)); i += 1; iterate; end
      z = i
      do while z <= 72
        c = l~substr(z, 1)
        if c == " " | c == "'" | c == '"' then leave
        if pic = 0 & "()=<>"~pos(c) > 0 then leave
        if ".,;"~pos(c) > 0 & l~substr(z + 1, 1) == " " then leave
        z += 1
      end
      if z = i then z = i + 1
      w = l~substr(i, z - i)~upper; out~append(.array~of("W", w, n, i)); i = z
      if w == "PIC" | w == "PICTURE" then pic = 1; else if w \== "IS" then pic = 0
    end
  end
  return out
::routine closing
  use strict arg l, quote, i
  do forever
    z = l~pos(quote, i); if z = 0 then return 0
    if l~substr(z + 1, 1) == quote then do; i = z + 2; iterate; end
    return z
  end

/* The fields that may be looked at before every statement: .Array of .Directory with name, show (as EXHIBIT prints it), pic,
   digits, scale, signed, length (0: to the end of the line). */
::routine cobolFields public
  use strict arg words
  out = .array~new; names = .bag~new; where = ""; entry = .array~new; given = .set~new; levels = .array~new
  do i = 1 to words~items                                                   -- what the caller hands over has storage, other linkage may not
    if words[i][2] == "PROCEDURE" & i < words~items then if words[i + 1][2] == "DIVISION" then do
      do k = i + 2 to words~items while words[k][1] \== "P"; if words[k][1] == "W" & words[k][2] \== "USING" then given~put(words[k][2]); end
      last = i - 1; leave
    end
  end
  if \var("LAST") then return out
  passed = .true; found = .array~new
  do i = 1 to last
    w = words[i]
    if w[1] \== "P" then do; entry~append(w); iterate; end
    e = entry; entry = .array~new; if e~items = 0 then iterate
    if e~items >= 2 then if e[2][2] == "SECTION" | e[2][2] == "DIVISION" then do; where = e[1][2]; levels = .array~new; iterate; end
    if wordpos(where, "WORKING-STORAGE LINKAGE") = 0 | \e[1][2]~datatype("W") | e~items < 2 then iterate
    level = e[1][2] + 0; if level = 88 | level = 66 then iterate
    d = .directory~new; d["name"] = e[2][2]; d["pic"] = ""; d["usage"] = ""; d["times"] = 0; d["level"] = level; d["odd"] = .false
    do k = 3 to e~items
      t = e[k][2]; if e[k][1] \== "W" then iterate
      select
        when (t == "PIC" | t == "PICTURE") & k < e~items then do; j = k + 1; if e[j][2] == "IS" & j < e~items then j += 1; d["pic"] = e[j][2]; k = j; end
        when wordpos(t, "COMP COMPUTATIONAL COMP-1 COMPUTATIONAL-1 COMP-2 COMPUTATIONAL-2 COMP-3 COMPUTATIONAL-3 COMP-4 COMPUTATIONAL-4") > 0 then d["usage"] = t~changeStr("COMPUTATIONAL", "COMP")
        when wordpos(t, "INDEX POINTER DISPLAY-ST DEPENDING") > 0 then d["odd"] = .true
        when t == "OCCURS" & k < e~items then if e[k + 1][2]~datatype("W") then d["times"] = e[k + 1][2] + 0; else d["odd"] = .true
        otherwise nop
      end
    end
    do while levels~items > 0; if levels~lastItem["level"] < level then leave; levels~delete(levels~last); end
    if level = 1 | level = 77 then do; levels = .array~new; passed = (where \== "LINKAGE" | given~hasItem(d["name"])); end
    tables = (d["times"] > 0); odd = d["odd"]; usage = d["usage"]
    do g over levels; if g["times"] > 0 then do; tables += 1; d["times"] = g["times"]; end; if g["odd"] then odd = .true; if usage == "" then usage = g["usage"]; end
    levels~append(d); d["own"] = d["times"]; names~put(d["name"])
    if tables = 0 then d["times"] = 0
    if \passed | odd | tables > 1 | d["name"] == "FILLER" then iterate
    if d["pic"] == "" & wordpos(usage, "COMP-1 COMP-2") = 0 then iterate      -- (a group: its parts are shown)
    d["usage"] = usage; if \picture(d) then iterate
    found~append(d)
  end
  do d over found
    if names~allAt(d["name"])~items > 1 then iterate                         -- (a name that stands twice would want OF)
    if d["times"] = 0 then do; d["show"] = d["name"]; d["write"] = d["name"]; out~append(d); iterate; end
    do k = 1 to min(d["times"], 10)
      f = d~copy; f["show"] = d["name"]"("k")"; f["write"] = d["name"] "("k")"; out~append(f)
    end
  end
  return out
::routine picture                          -- length, digits, scale and sign out of the picture; .false: too long for EXHIBIT CHANGED
  use strict arg d
  d["length"] = 0; d["digits"] = 0; d["scale"] = 0; d["signed"] = .false
  p = d["pic"]; if p == "" then return .true
  full = ""
  do while p \== ""
    c = p~left(1); p = p~substr(2); n = 1
    if p~left(1) == "(" then do; parse var p "(" n ")" p; if \n~datatype("W") then return .false; end
    if n > 300 then return .false
    full = full || c~copies(n)
  end
  if full~verify("S9V") = 0 then do
    d["digits"] = full~countStr("9"); d["signed"] = (full~left(1) == "S"); if full~pos("V") > 0 then d["scale"] = full~length - full~pos("V")
    d["length"] = d["digits"]
  end
  else d["length"] = full~changeStr("V", "")~length
  return d["length"] <= 256

/* the copy of a member that says where it is; number: which member of the unit it is */
::routine cobolTraced public
  use strict arg lines, number
  words = cobolWords(lines); fields = cobolFields(words); start = 0; all = ""; sections = .false; alters = .false
  do i = 1 to words~items - 1; if words[i][2] == "PROCEDURE" & words[i + 1][2] == "DIVISION" then do; start = i; leave; end; end
  if start = 0 then raise syntax 93.900 array("it has no PROCEDURE DIVISION")
  do i = start + 2 to words~items
    w = words[i][2]; if words[i][1] \== "W" then iterate
    if wordpos(w, "DECLARATIVES NOTE SORT MERGE") > 0 then do; t = "a program with" w "cannot be stepped on MVS: a statement put into it there would change it"; raise syntax 93.900 array(t); end
    if w == "SECTION" then sections = .true
    if w == "ALTER" then alters = .true
  end
  marks = .directory~new
  do i = start + 2 to words~items
    t = words[i]; if t[1] \== "W" then iterate
    if \.CobolTrace~isVerb(t[2]) then iterate
    if t[2] == "GO" then do                                                   -- an altered GO TO must stay alone in its paragraph
      if alters then iterate
      k = i + 1; if k <= words~items then if words[k][2] == "TO" then k += 1
      if k <= words~items then if words[k][1] == "P" then iterate
    end
    if marks~hasIndex(t[3]) then marks[t[3]]~append(t[4]); else marks[t[3]] = .array~of(t[4])
  end
  out = .array~new; n = 0
  do l over lines
    n += 1
    if \marks~hasIndex(n) then do; out~append(l); iterate; end
    from = 1; l = l~left(72)
    do c over marks[n]
      before = l~left(c - 1)~overlay("", 1, from - 1); if from = 1 then before = l~left(c - 1)
      if before~strip \== "" & before~substr(8)~strip \== "" then out~append(before~strip("T"))
      out~append("           DISPLAY '"cobolMark(number, n)"' PERFORM ZZSTEP-SAYS")
      from = c
    end
    out~append(("" || " "~copies(from - 1) || l~substr(from))~strip("T"))
  end
  if sections then out~append("       ZZSTEP-SAYS SECTION."); else out~append("       ZZSTEP-SAYS.")
  if sections then out~append("       ZZSTEP-SAYS-1.")
  do f over fields                                                          -- (IKFCBL00 ends with IKF6005I-D COMPILER ERROR at CHANGED with an odd number of table elements)
    if f["times"] > 0 then out~append("           EXHIBIT NAMED"); else out~append("           EXHIBIT CHANGED NAMED")
    out~append("               "f["write"]"."); end
  out~append("           DISPLAY '"cobolMark(number, 0)"'.")
  return out
::routine cobolMark public; use strict arg number, line; return "??STEP" number~right(2, 0) line~right(5, 0)

/* steps: .Array of .Array(member, line, lines printed before it, the fields before it); output: what the program itself printed */
::class CobolTrace public
::constant most 20000
::attribute steps get
::attribute output get
::attribute last get
::attribute types get
::method isVerb class
  use strict arg w
  return wordpos(w, "ACCEPT ADD ALTER CALL CANCEL CLOSE COMPUTE DELETE DISPLAY DIVIDE EXAMINE EXHIBIT GO GOBACK IF INSPECT MOVE MULTIPLY OPEN PERFORM READ READY RELEASE RESET RETURN REWRITE SEARCH SET START STOP STRING SUBTRACT TRANSFORM UNSTRING WRITE") > 0
::method init
  expose steps output last types
  use strict arg unit, lines
  steps = .array~new; output = .array~new; types = .directory~new; vars = .directory~new; known = .array~new; i = 0
  do m over unit~members
    f = .directory~new; known~append(f)
    do d over cobolFields(cobolWords(m[3]~changeStr("0d"x, "")~makeArray("0a"x)))
      name = d["show"]; if unit~members~items > 1 then name = m[1]"."name       -- (two programs may have the same names)
      d["full"] = name; f[d["show"]] = d
      if d["pic"] \== "" then types[name] = (d["pic"] d["usage"])~strip; else types[name] = d["usage"]
    end
  end
  do while i < lines~items
    i += 1; l = lines[i]
    if l~left(7) \== "??STEP " | l~words \= 3 | \l~word(3)~datatype("W") then do; output~append(l); iterate; end
    number = l~word(2) + 0; line = l~word(3) + 0
    if line = 0 | number > known~items then iterate
    printed = output~items; fields = known[number]; changed = .false
    do while i < lines~items
      i += 1; l = lines[i]
      if l~left(7) == "??STEP " then leave
      name = l~word(1); if \fields~hasIndex(name) then iterate
      d = fields[name]; lead = name~length + 2; if l~substr(name~length + 1, 3) == " = " then lead += 2
      do while l~length <= 132 & d["length"] > 0 & lead - 1 + d["length"] > 120 * rows(l) & i < lines~items
        if lines[i + 1]~left(7) == "??STEP " then leave
        i += 1; l = l~left(120 * rows(l)) || lines[i]
      end
      v = cobolValue(d, l~substr(lead)); if vars~hasIndex(d["full"]) then if vars[d["full"]] == v then iterate
      if \changed then do; vars = vars~copy; changed = .true; end
      vars[d["full"]] = v
    end
    if steps~items >= self~most then leave
    steps~append(.array~of(unit~members[number][1], line, printed, vars))
  end
  last = vars
::routine rows; use strict arg l; return max(1, (l~length + 119) % 120)
::routine cobolValue                       -- as a person writes it: -12.50 and not 0125}
  use strict arg d, v
  if d["length"] = 0 then return v~strip
  v = v~left(d["length"]); if d["digits"] = 0 then return v~strip("T")
  sign = ""; c = v~right(1); p = "}JKLMNOPQR"~pos(c)
  if p > 0 then do; sign = "-"; v = v~left(v~length - 1) || (p - 1); end
  else do; p = "{ABCDEFGHI"~pos(c); if p > 0 then v = v~left(v~length - 1) || (p - 1); end
  if \v~datatype("W") | v~pos(" ") > 0 then return v                         -- (nothing was ever put there, or no number)
  whole = v~left(v~length - d["scale"])~strip("L", "0"); if whole == "" then whole = 0
  if d["scale"] > 0 then return sign || whole"."v~right(d["scale"])
  return sign || whole
