/* As400Source.cls - source members: a list to work with, an editor that knows the columns of a line, and the commands behind it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The commands have the names that people and programs know.  The panels are our own. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"
::requires "As400Form.cls"
::requires "As400WorkList.cls"

/* What stands in which columns of a line.  FROM-TO:label ..., from the first column that belongs to a field */
::class As400Columns public inherit As400Module
::constant TYPES "CLP CLLE RPG RPGLE PLI CBL PF LF DSPF PRTF SQL REXX TXT"
::constant CREATES "CLP CRTCLPGM PGM CLLE CRTBNDCL PGM RPG CRTRPGPGM PGM RPGLE CRTBNDRPG PGM PLI CRTPLIPGM PGM CBL CRTCBLPGM PGM CBLLE CRTBNDCBL PGM PF CRTPF FILE LF CRTLF FILE DSPF CRTDSPF FILE PRTF CRTPRTF FILE"
::constant "RPGLE.F" "6-6:F 7-16:Name 17-17:IO/type 18-18:Designation 19-19:End 20-20:Add 21-21:Seq 22-22:Format 23-27:Length 28-28:Limits 29-33:KeyLen 34-34:Keyed 35-35:Organisation 36-42:Device 44-80:Keywords"
::constant "RPGLE.D" "6-6:D 7-21:Name 22-22:External 23-23:DS/type 24-25:Kind 26-32:From 33-39:To/length 40-40:Type 41-42:Dec 44-80:Keywords"
::constant "RPGLE.P" "6-6:P 7-21:Name 24-24:Begin/end 44-80:Keywords"
::constant "RPGLE.H" "6-6:H 7-80:Keywords"
::constant "RPGLE.C" "6-6:C 7-8:Level 9-11:If 12-25:Factor1 26-35:Opcode 36-49:Factor2 50-63:Result 64-68:Len 69-70:Dec 71-72:Hi 73-74:Lo 75-76:Eq"
::constant "RPGLE.O" "6-6:O 7-16:File 17-17:Type 21-29:If 30-43:Field/name 44-44:Edit 45-45:Blank 47-51:End 52-52:Format 53-80:Constant"
::constant "RPG.F" "6-6:F 7-14:Name 15-15:IO/type 16-16:Designation 17-17:End 19-19:Format 24-27:Length 31-31:Keyed 40-46:Device"
::constant "RPG.C" "6-6:C 7-8:Level 9-17:If 18-27:Factor1 28-32:Opcode 33-42:Factor2 43-48:Result 49-51:Len 52-52:Dec 53-53:Half 54-55:Hi 56-57:Lo 58-59:Eq"
::constant "DDS.A" "6-6:A 7-7:And/or 8-16:If 17-17:Level 19-28:Name 29-29:Reference 30-34:Length 35-35:Type 36-37:Dec 38-38:Use 39-41:Line 42-44:Column 45-80:Keywords"
::method kindOf class                      /* the type of a member, also when nobody said it: the name of its file is a hint */
  use strict arg file, member
  t = file~about(member)[1]; if t \== "" then return t
  parse value " QCLSRC:CLP QCLLESRC:CLLE QRPGSRC:RPG QRPGLESRC:RPGLE QPLISRC:PLI QLBLSRC:CBL QSQLSRC:SQL QREXSRC:REXX QTXTSRC:TXT " with (" "file~name":") t " "
  return t
::method table class                       /* -> .Array of .Array(from, to, label), or .nil */
  use strict arg type, spec
  if wordPos(type, "PF LF DSPF PRTF") > 0 then type = "DDS"; n = type"."spec~upper; if \self~hasMethod(n) then return .nil
  out = .array~new; do w over self~send(n)~makeArray(" "); parse var w a "-" b ":" t; out~append(.array~of(a, b, t)); end
  return out
::method specOf class                      /* the letter of a line, or "" for a comment, free form and other languages */
  use strict arg type, line
  if line~substr(7, 1) == "*" then return ""
  s = line~substr(6, 1)~upper; if wordPos(type, "PF LF DSPF PRTF") > 0 & s == " " & line \= "" then s = "A"
  if self~table(type, s) == .nil then return ""
  return s
::method heading class                     /* the names over their columns */
  use strict arg type, spec
  t = self~table(type, spec); if t == .nil then return ""
  l = ""; do x over t; n = x[2] - x[1] + 1; if n > 2 & x[1] > 6 then w = x[3]~left(n, "-"); else w = x[3]~left(n); l = l~overlay(w, x[1]); end
  return l

/* the editor: 16 lines at a time, a command of two places before each, and a line for commands of the whole member */
::class As400Editor public subclass As400Form
::constant PAGE 16
::constant WIDTH 72
::attribute frame get                      /* EDIT, or PROMPT while one line is asked for field by field */
  expose showing
  return showing
::method init
  expose showing file member type text lines first left marks saved before force sure find look asked spec dirty
  use strict arg file, member, look, type = "", text = ""
  self~init:super("EDIT", file~qualified"("member")"); showing = "EDIT"
  l = file~member(member); saved = l; if l == .nil then l = .array~new; lines = l~section(1); if type == "" then type = .As400Columns~kindOf(file, member)
  first = 1; left = 1; if wordPos(type, "RPG RPGLE PF LF DSPF PRTF") > 0 then left = 6
  marks = .directory~new; before = .nil; force = .false; sure = .false; find = ""; asked = 0; spec = ""; dirty = saved == .nil & \look; if text == "" & saved \== .nil then text = file~about(member)[2]
  self~lay
::method say private
  use strict arg text
  if text~length <= 78 then do; self~values["MSG1"] = ""; self~message = text; return; end
  k = text~left(79)~lastPos(" "); if k = 0 then k = 79; self~values["MSG1"] = text~left(k - 1); self~message = text~substr(k + 1)~left(78)~strip
::method lay private
  expose showing lines first left marks type member look dirty
  v = self~values; v~empty; showing = "EDIT"; v["MSG1"] = ""; first = max(1, first); head = ""
  do i = 1 to self~PAGE; n = i~right(2, "0"); k = first + i - 1; l = lines[k]; v["N"n] = ""; v["S"n] = ""
    if marks[k] \== .nil then v["N"n] = marks[k]; if l == .nil then l = ""; else v["S"n] = (k // 1000)~right(3); v["T"n] = l~substr(left, self~WIDTH)~strip("T")
    if head == "" then do; s = .As400Columns~specOf(type, l); if s \== "" then head = .As400Columns~heading(type, s); end; end
  v["SCALE"] = ""; do i = 1 to 13; v["SCALE"] = v["SCALE"] || "....+...." || i // 10; end
  v["SCALE"] = v["SCALE"]~substr(left, self~WIDTH); v["HEAD"] = head~substr(left, self~WIDTH)~strip("T"); v["CMD"] = ""
  t = type; if t == "" then t = "no type"; v["KIND"] = t; t = "Lines" first "to" min(first + self~PAGE - 1, max(first, lines~items)) "of" lines~items", columns" left "to" left + self~WIDTH - 1
  if look then t = t"   (only to look at)"; else if dirty then t = t"   changed, not saved"; v["PLACE"] = t
::method turn                              /* F3 and F12 do not throw work away without a word */
  expose showing sure dirty lines
  use strict arg job, a
  self~message = ""; key = a["AID"]; self~take(a)
  if showing == "PROMPT" then do; if wordPos(key, "F3 F12") > 0 then self~lay; else self~fields; return .nil; end
  ok = self~typed; if \ok then return .nil
  if wordPos(key, "F3 F12") > 0 then do
    if \dirty | sure then do; self~done = .true; return .nil; end
    self~lay; self~say("It is not saved. F10 saves; the same key again leaves without saving."); sure = .true; return .nil
  end
  sure = .false; return self~key(job, key)
::method typed private                     /* the lines and the commands before them -> .true when all went well */
  expose lines first left marks look dirty before spec
  was = lines~section(1); v = self~values
  do i = 1 to self~PAGE; n = i~right(2, "0"); k = first + i - 1; now = v["T"n]~strip("T"); l = lines[k]
    x = v["N"n]~upper~space(0); if x == "" then marks~remove(k); else marks[k] = x
    if l == .nil then do; if now == "" then iterate; do while lines~items < k; lines~append(""); end; l = ""; end
    if now == l~substr(left, self~WIDTH)~strip("T") then iterate
    lines[k] = (l~left(left - 1) || now~left(self~WIDTH) || l~substr(left + self~WIDTH))~strip("T"); end
  if look then do; ch = \self~same(lines, was) | marks~items > 0; lines = was; marks~empty; self~lay; if ch then self~say("This member is only to look at: STRSEU with OPTION(2) changes it."); return \ch; end
  why = ""; if marks~items > 0 then do; signal on syntax name wrong; why = self~carryOut; signal off syntax; end
  if \self~same(lines, was) then do; before = was; dirty = .true; end
  if why == "" then return .true
  if why \== "ASKS" then do; self~lay; self~say(why); end; return .false
wrong:
  self~lay; self~say(as400Caught(condition("O"))~string); return .false
::method same private
  use strict arg a, b
  if a~items \= b~items then return .false; do i = 1 to a~items; if a[i] \== b[i] then return .false; end; return .true
/* I In D Dn DD C CC M MM with A or B, RP RPn, P Px.  Either all of them are done, or none and they stay where they are */
::method carryOut private
  expose lines marks asked spec
  gone = .set~new; pick = .array~new; more = .directory~new; open = .table~new; to = 0; moves = .false; keys = marks~allIndexes~sortWith(.NumericComparator~new); ask = 0
  do k over keys; x = marks[k]; n = 1; w = x~left(1)
    if wordPos(x, "DD CC MM") > 0 then do; if open[x] == .nil then do; open[x] = k; iterate; end;
      if w \== "D" & pick~items > 0 then return "One copy or move at a time."; do i = open[x] to min(k, lines~items); if w == "D" then gone~put(i); else pick~append(i); end; open~remove(x); if w == "M" then moves = .true; iterate; end
    if x~left(2) == "RP" then do; w = "RP"; n = x~substr(3); end; else n = x~substr(2)
    if w == "P" then do; if n \== "" & \n~datatype("M") then return "'" || x || "' is no command: P asks for the fields of a line, PC for those of a C line."; ask = k; spec = n; iterate; end
    if n == "" then n = 1; if \n~datatype("W") | n < 1 | wordPos(w, "I D RP C M A B") = 0 then return "'" || x || "' is no command for a line. I D C M RP, with a number; DD CC MM in pairs; A or B says where to; P asks for the fields."
    select case w
      when "I" then more[k] = n
      when "D" then do i = k to min(k + n - 1, lines~items); gone~put(i); end
      when "RP" then more[k] = -n
      when "C", "M" then do; if pick~items > 0 then return "One copy or move at a time."; do i = k to min(k + n - 1, lines~items); pick~append(i); end; moves = w == "M"; end
      otherwise do; if to \= 0 then return "Only one A or B."; to = k; if w == "B" then to = k - 1; end
    end
  end
  do w over open~allIndexes; return w "stands before one line; the other end of the block needs one too."; end
  if pick~items > 0 then if \self~hasTarget(keys) then return "Where to? A behind a line, or B before it."
  if pick~items = 0 & self~hasTarget(keys) then return "A and B say where to; C or M says what."
  if moves then do i over pick; if i <= to & to < pick[pick~items] & i = pick[1] then return "A block cannot be moved into itself."; end
  copy = .array~new; do i over pick; copy~append(lines[i]); if moves then gone~put(i); end
  out = .array~new; asked = 0; if pick~items > 0 & to = 0 then out~appendAll(copy); to = min(to, max(1, lines~items))
  do i = 1 to max(lines~items, 1)
    if i <= lines~items & \gone~hasIndex(i) then out~append(lines[i]); if i = ask then asked = max(1, out~items)
    if more[i] \== .nil then do abs(more[i]); if more[i] > 0 then out~append(""); else out~append(lines[i]); end
    if i = to & pick~items > 0 then out~appendAll(copy); end
  marks~empty; if ask > lines~items then do; do while out~items < ask; out~append(""); end; asked = ask; end; lines = out
  if ask > 0 then return self~ask; return ""
::method hasTarget private
  expose marks
  do k over arg(1); if wordPos(marks[k], "A B") > 0 then return .true; end; return .false
/* one line, field by field */
::method ask private
  expose showing lines asked spec type first
  l = lines[asked]; if spec == "" then spec = .As400Columns~specOf(type, l); spec = spec~upper; if first > asked | first + self~PAGE <= asked then first = asked
  if spec == "" & wordPos(type, "PF LF DSPF PRTF") > 0 then spec = "A"
  t = .As400Columns~table(type, spec); if t == .nil then do; w = ""; do s over .array~of("H", "F", "D", "P", "C", "O", "A"); if .As400Columns~table(type, s) \== .nil then w = w "P"s; end
    if w == "" then return "Lines of type" type "have no columns to ask for."; return "Which kind of line?" w~strip"."; end
  self~lay; v = self~values; v~empty; showing = "PROMPT"
  do i = 1 to 16; n = i~right(2, "0"); v["P"n] = ""; v["V"n] = ""; x = t[i + 1]; if x == .nil then iterate; v["P"n] = (x[3]~left(14) "columns" x[1] "to" x[2]); v["V"n] = l~substr(x[1], x[2] - x[1] + 1)~strip; end
  v["PLACE"] = "Line" asked": a" spec "line.  Numbers go to the right by themselves."; if spec == "C" & type == "RPGLE" then if wordPos(v["V04"]~upper~changeStr("(", " ")~word(1), self~LONG) > 0 then do; v["V05"] = l~substr(36)~strip; do i = 6 to 11; v["V"i~right(2, "0")] = ""; end; end; return "ASKS"
::constant LONG "EVAL EVALR IF ELSEIF DOW DOU WHEN FOR RETURN CALLP DATA-INTO XML-INTO"      /* RPG IV: their factor 2 goes on to column 80 */
::constant RIGHT "Length KeyLen From To/length Dec Len End Line Column"
::method fields private
  expose lines asked spec type dirty before
  t = .As400Columns~table(type, spec); l = lines[asked]; if l~substr(6, 1)~strip == "" then l = l~overlay(spec, 6); why = ""
  wide = spec == "C" & type == "RPGLE" & wordPos(self~values["V04"]~strip~upper~changeStr("(", " ")~word(1), self~LONG) > 0
  do i = 1 to t~items - 1; x = t[i + 1]; if wide & i > 5 then leave; if wide & i = 5 then x = .array~of(36, 80, "Factor2"); n = x[2] - x[1] + 1; w = self~values["V"i~right(2, "0")]~strip; if w~length > n then why = x[3] "takes" n "characters; '"w"' has" w~length"."
    if wordPos(x[3], self~RIGHT) > 0 & w~datatype("N") then w = w~right(n); else w = w~left(n); l = l~overlay(w, x[1]); end
  if why \== "" then do; self~message = why~left(78)~strip; return; end
  if l~strip("T") \== lines[asked] then do; before = lines~section(1); lines[asked] = l~strip("T"); dirty = .true; end
  self~lay
::method key private
  expose lines first left dirty before find look
  use strict arg job, key
  c = self~values["CMD"]~strip; o = .nil
  select case key
    when "F7" then first = max(1, first - self~PAGE)
    when "F8" then if first + self~PAGE <= lines~items + 1 then first += self~PAGE
    when "F11" then left = word("6 29 1", wordPos(left, "1 6 29") + (wordPos(left, "1 6 29") = 0))
    when "F10" then do; if look then do; self~done = .true; return .nil; end; why = self~keep(job); if why == "" then do; self~done = .true; self~message = lines~items "lines are saved."; return .nil; end; self~lay; self~say(why); return .nil; end
    when "F14" then return self~create(job)
    otherwise if c \== "" then return self~whole(job, c)
  end
  self~lay; return .nil
::method whole private                     /* the command line of the editor */
  expose lines first left find before dirty
  use strict arg job, c
  w = c~word(1)~upper; r = c~subWord(2); say = ""
  if w~datatype("W") then do; if "+-"~pos(w~left(1)) > 0 then first += w; else first = w; first = max(1, min(first, max(1, lines~items))); self~lay; return .nil; end
  select
    when w == "TOP" then first = 1
    when w == "BOT" then first = max(1, lines~items - self~PAGE + 2)
    when w == "LEFT" | w == "RIGHT" then do; if r == "" then r = 20; if \r~datatype("W") then say = "LEFT 20, RIGHT 20."; else left = max(1, min(60, left + word(r (-r), 1 + (w == "LEFT")))); end
    when w == "FIND" | w == "F" then do; if r \== "" then find = r~strip("B", "'"); say = self~search; end
    when w == "CHANGE" then say = self~change(r)
    when w == "SAVE" then do; say = self~keep(job); if say == "" then say = lines~items "lines are saved."; end
    when w == "UNDO" then if before == .nil then say = "Nothing to undo."; else do; x = lines; lines = before; before = x; dirty = .true; say = "The lines are as they were before the last change; UNDO again takes that back."; end
    when w == "CANCEL" then do; self~done = .true; return .nil; end
    when w == "COMPILE" then return self~create(job)
    otherwise say = w "is not a command of the editor: FIND x, CHANGE /x/y/ ALL, TOP, BOT, a line number, LEFT, RIGHT, UNDO, SAVE, COMPILE, CANCEL."
  end
  self~lay; self~say(say); return .nil
::method search private                    /* from the line behind the first one shown; at the end from the top */
  expose lines first left find
  if find == "" then return "FIND what?"
  do n = 1 to lines~items; k = (first + n - 1) // lines~items + 1; p = lines[k]~caselessPos(find); if p = 0 then iterate
    first = k; if p < left | p >= left + self~WIDTH then left = max(1, p - 10); return "'"find"' stands in line" k", column" p"."; end
  return "'"find"' is not there."
::method change private
  expose lines before dirty first
  use strict arg r
  d = r~left(1); if r~countStr(d) < 3 | d~datatype("A") then return "CHANGE /old/new/ or CHANGE /old/new/ ALL; without ALL it is the first one from the line at the top."
  parse var r (d) x (d) y (d) all; if x == "" then return "CHANGE /old/new/: what is old?"; all = all~strip~upper == "ALL"; was = lines~section(1); n = 0; long = 0
  do i = word(first 1, 1 + all) to lines~items; c = lines[i]~countStr(x); if c = 0 then iterate
    if all then do; lines[i] = lines[i]~changeStr(x, y); n += c; end; else do; lines[i] = lines[i]~changeStr(x, y, 1); n = 1; end
    if lines[i]~length > 80 then long += 1; if \all then leave; end
  if n > 0 then do; before = was; dirty = .true; end; t = n "changed."; if long > 0 then t = t long "of the lines are now longer than 80."; if \all & n > 0 then t = "Line" i "is changed."; return t
::method keep private                      /* "" or why not */
  expose file member type text lines saved force dirty
  use strict arg job
  now = file~member(member); other = (now == .nil) \= (saved == .nil); if \other & now \== .nil then other = \self~same(now, saved)
  if other & \force then do; force = .true; return "Somebody else has changed this member since you opened it. Save again to put yours in its place."; end
  signal on syntax name wrong
  file~require(job, "*OBJOPR *ADD *UPD"); do while lines~items > 0; if lines~lastItem \= "" then leave; lines~delete(lines~items); end
  file~put(member, lines~section(1), type, text); saved = lines~section(1); force = .false; dirty = .false; return ""
wrong:
  return as400Caught(condition("O"))~string
::method create private                    /* saved, and made; the line that is wrong comes to the top */
  expose file member lines first look type
  use strict arg job
  if \look then do; why = self~keep(job); if why \== "" then do; self~lay; self~say(why); return .nil; end; end
  signal on syntax name wrong
  c = as400CreateCommand(job, file, member, type); signal off syntax
  o = job~do(c, .false); if o~message == .nil then do; t = "Made."; if o~lines~items > 0 then t = o~lines~lastItem; self~lay; self~say(t); return .nil; end
  t = o~message~string; n = 0; p = t~pos("(line" member" "); if p > 0 then parse value t~substr(p) with "(line" . n ")"; else if t~pos("ERROR line") > 0 then parse var t "ERROR line" n .
  n = n~strip; if n~datatype("W") then if n > 0 & n <= lines~items then first = max(1, n - 3); self~lay; if n~datatype("W") then if n > 0 then t = "Line" n":" t; self~say(t~translate(" ", "0A"x)); return .nil
wrong:
  self~lay; self~say(as400Caught(condition("O"))~string); return .nil

/* the command that makes the object of a member, in the library of its source file */
::routine as400CreateCommand public
  use strict arg job, file, member, type = ""
  if type == "" then type = .As400Columns~kindOf(file, member); k = wordPos(type, .As400Columns~CREATES)
  if type == "" then call as400Escape "ALC0081", "Member" member "has no type, so what is made of it is not known. CHGPFM FILE("file~qualified") MBR("member") SRCTYPE(PF): one of" .As400Columns~TYPES"."
  if k = 0 then call as400Escape "ALC0081", "Of a member of type" type "nothing is made. RUNSQLSTM runs one of type SQL, STRREXPRC one of type REXX."
  l = file~library~name; if file~library~library == .nil then l = "QTEMP"
  return .As400Columns~CREATES~word(k + 1) .As400Columns~CREATES~word(k + 2)"("l"/"member") SRCFILE("l"/"file~name") SRCMBR("member")"

/* the library list, to type in */
::class As400LibraryForm public subclass As400Form
::constant PLACES 30
::method init
  expose was
  use strict arg job
  self~init:super("LIBL", "Edit Library List"); v = self~values; i = 0; was = job~userList
  if job~userList~items > self~PLACES then call as400Escape "ALC0082", "The list has more than" self~PLACES "libraries; CHGLIBL sets it."
  do i = 1 to self~PLACES; n = i~right(2, "0"); v["S"n] = ""; v["L"n] = ""; l = job~userList[i]; if l \== .nil then do; v["S"n] = (i * 10)~right(3); v["L"n] = l~name; end; end
  v["CURLIB"] = job~currentLibrary~name; self~order(job)
::method order private
  use strict arg job
  t = ""; do l over job~libraryList; t = t l~name; end; self~values["ORDER"] = t~strip~left(72)~strip
::method key
  use strict arg job, key
  v = self~values; a = .array~new; t = ""
  do i = 1 to self~PLACES; n = i~right(2, "0"); l = v["L"n]~strip~upper; if l == "" then iterate; s = v["S"n]~strip; if s == "" then s = 9999; if \s~datatype("W") then do; self~message = "'"s"' is no number: the numbers say the order."; return .nil; end; a~append(s~right(6, "0") || i~right(3, "0") || l); end
  do x over a~sort; t = t x~substr(10); end; if t == "" then t = "*NONE"
  c = v["CURLIB"]~strip~upper; if c == "" then c = "*SAME"
  o = job~do("CHGLIBL LIBL("t~strip") CURLIB("c")"); if \o~ok then do; self~message = o~message~string~left(78)~strip; return .nil; end
  self~order(job); self~done = .true; self~message = ("Files and programs are now looked for in:" self~values["ORDER"])~left(78)~strip; return .nil

::class As400SourceCommands public mixinclass Object
::method sourceFile private
  use strict arg job, q, level = "*USE"
  f = job~locate(q~name, "*FILE", q~library, level); if \f~isA(.As400SourceFile) then call as400Escape "CPF3210", f~qualified "is no source file."
  return f
::method memberOf private
  use strict arg f, m
  m = m~upper; l = f~member(m); if l == .nil then call as400Escape "CPF9815", "There is no member" m "in" f~qualified"."; return l
::method sourceType private
  use strict arg t
  t = t~upper; if t == "*NONE" then return ""; if wordPos(t, .As400Columns~TYPES) = 0 then call as400Escape "CPD0084", "The type is one of" .As400Columns~TYPES", not" t"."; return t
::method do_strpdm
  use strict arg job, p
  o = job~do("GO MENU(SOURCES)", .false); if \o~ok then call as400Escape o~message~id, o~message~text
::method do_wrkmbrpdm
  use strict arg job, p
  if p["FILE"] == .nil then do                                                  /* which files are there? */
    w = .As400WorkList~new("Work with Source Files", "File       Library    Members  Text", "(no source file: CRTSRCPF makes one)"); w~option(8, "Description", "DSPOBJD OBJ(&F) OBJTYPE(*FILE)")~option(12, "Work with members", "WRKMBRPDM FILE(&F)")~option(25, "Find, STRING('x') below", "FNDSTRPDM FILE(&F)")
    do l over job~libraryList; if \job~rightsTo(l)~hasIndex("*EXECUTE") then iterate
      do f over l~objects("*FILE"); if \f~isA(.As400SourceFile) then iterate; if job~rightsTo(f)~items = 0 then iterate; n = f~qualified; if l == job~temporary then n = "QTEMP/"f~name; w~row(f~name~left(10) l~name~left(10) f~members~items~right(7) "" f~text~left(40), "F", n); end; end
    job~work(w); return
  end
  f = self~sourceFile(job, p["FILE"]); n = f~qualified; if f~library~library == .nil then n = "QTEMP/"f~name; m = p["MBR"]~upper
  w = .As400WorkList~new("Work with Members of" n, "Member     Type    Lines  Changed            Text", "(no members: F6 makes one)")
  w~option(2, "Edit", "STRSEU SRCFILE(&F) SRCMBR(&M)")~option(3, "Copy, TOMBR(x) below", "CPYSRCF FROMFILE(&F) TOFILE(&F) FROMMBR(&M)")~option(4, "Delete", "RMVM FILE(&F) MBR(&M)")~option(5, "Display", "DSPPFM FILE(&F) MBR(&M)")~option(7, "Rename, NEWMBR(x) below", "RNMM FILE(&F) MBR(&M)")
  w~option(13, "Text, TEXT('x')", "CHGPFM FILE(&F) MBR(&M)")~option(14, "Compile", "&MAKE")~option(16, "Run", "&RUN"); w~key("F6", "New member", "?STRSEU SRCFILE("n")")~key("F11", "Source files", "WRKMBRPDM")
  do x over f~members; if m \== "*ALL" & m \== x & \(m~right(1) == "*" & x~abbrev(m~strip("T", "*"))) then iterate
    a = f~about(x); t = .As400Columns~kindOf(f, x); run = ""; if wordPos(t, "CLP CLLE RPG RPGLE PLI CBL") > 0 then run = "CALL PGM("f~library~name"/" || x || ")"; if t == "SQL" then run = "RUNSQLSTM SRCFILE("n") SRCMBR(" || x || ")"
    if t == "REXX" then run = "STRREXPRC SRCMBR(" || x || ") SRCFILE("n")"; make = ""; if wordPos(t, .As400Columns~CREATES) > 0 then make = as400CreateCommand(job, f, x)
    w~row(x~left(10) t~left(7) f~member(x)~items~right(5) "" a[3]~left(17) "" a[2]~left(30), "F", n, "M", x, "MAKE", make, "RUN", run); end
  job~work(w); return

::method do_strseu
  use strict arg job, p
  look = p["OPTION"] == "5"; f = self~sourceFile(job, p["SRCFILE"], .array~of("*OBJOPR *ADD *UPD", "*USE")[1 + look]); m = as400Name(p["SRCMBR"]); t = p["TYPE"]~upper; if t == "*SAME" then t = ""; else t = self~sourceType(t)
  if look then ignore = self~memberOf(f, m)
  job~fill(.As400Editor~new(f, m, look, t, p["TEXT"]))
::method do_addpfm
  use strict arg job, p
  f = self~sourceFile(job, p["FILE"], "*OBJOPR *ADD"); m = as400Name(p["MBR"]); if f~member(m) \== .nil then call as400Escape "CPF7306", "Member" m "is in" f~qualified "already."
  f~put(m, .array~new, self~sourceType(p["SRCTYPE"]), p["TEXT"]); job~complete("Member" m "is added to" f~qualified".")
::method do_chgpfm
  use strict arg job, p
  f = self~sourceFile(job, p["FILE"], "*OBJOPR *UPD"); m = p["MBR"]~upper; ignore = self~memberOf(f, m); a = f~about(m); t = a[1]; if p["SRCTYPE"]~upper \== "*SAME" then t = self~sourceType(p["SRCTYPE"]); x = p["TEXT"]; if x == "" then x = a[2]
  f~note(m, t, x); job~complete("Member" m "is changed.")
::method do_rmvm
  use strict arg job, p
  f = self~sourceFile(job, p["FILE"], "*OBJOPR *DLT"); m = p["MBR"]~upper; ignore = self~memberOf(f, m); f~drop(m); job~complete("Member" m "is removed from" f~qualified".")
::method do_rnmm
  use strict arg job, p
  f = self~sourceFile(job, p["FILE"], "*OBJOPR *ADD *DLT"); m = p["MBR"]~upper; l = self~memberOf(f, m); n = as400Name(p["NEWMBR"]); if f~member(n) \== .nil then call as400Escape "CPF7306", "Member" n "is in" f~qualified "already."
  a = f~about(m); f~put(n, l, .As400Columns~kindOf(f, m), a[2]); f~drop(m); job~complete("Member" m "is now" n".")
::method do_cpysrcf
  use strict arg job, p
  f = self~sourceFile(job, p["FROMFILE"], "*USE"); m = p["FROMMBR"]~upper; g = self~sourceFile(job, p["TOFILE"], "*OBJOPR *ADD *UPD"); n = p["TOMBR"]~upper; if n == "*FROMMBR" then n = m; else n = as400Name(n); l = self~memberOf(f, m)
  if f == g & m == n then call as400Escape "CPF2874", "A member is not copied onto itself: TOMBR names another."
  g~put(n, l~section(1), .As400Columns~kindOf(f, m), f~about(m)[2]); job~complete(l~items "lines are copied to" g~qualified"("n").")
::method do_fndstrpdm
  use strict arg job, p
  f = self~sourceFile(job, p["FILE"]); m = p["MBR"]~upper; n = 0
  do x over f~members; if m \== "*ALL" & m \== x & \(m~right(1) == "*" & x~abbrev(m~strip("T", "*"))) then iterate; i = 0
    do l over f~member(x); i += 1; if l~caselessPos(p["STRING"]) > 0 then do; n += 1; job~show((x || "("i")")~left(17) l~left(60)); end; end; end
  if n = 0 then job~complete("'"p["STRING"]"' is not there.")
::method do_edtlibl
  use strict arg job, p
  job~fill(.As400LibraryForm~new(job))
