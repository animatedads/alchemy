/* t06_subfiles.rex -- lists on the screen: SFL and SFLCTL.  The program here is
   a stand-in that calls exchange as the agreement with the engine says
   (REQ-00015875); no RPG has run a subfile yet.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
   usage: rexx t06_subfiles.rex PLUGINS                                      */
parse arg plugins .
.local~checks = 0; .local~fails = 0
here = filespec("location", .context~package~name)
src = linesOf(here"../examples/WRKCUST.dspf")
t = .Dspf5250Target~new
file = t~read("WRKCUST", src)
ctl = file~record("CUSTC")

-- the DDS
call check "the example has no errors", errors(t~problems(file)) == "", errors(t~problems(file))
call check "read, written, read, written: the same", t~write(file)~makeString == t~write(t~read("WRKCUST", t~write(file)))~makeString
sub = t~subfile(file, ctl)
call check "a page of 5 on lines 7 to 11", sub["PAGE"] = 5 & sub["SIZE"] = 50 & sub["FIRST"] = 7 & sub["HEIGHT"] = 1
p = t~picture(file, ctl)~makeString
call check "the picture has the lines of a page and More...", p~countStr("99999") >= 5 & p~pos("More...") > 0, p
call says "a control record not right behind", "WRKCUST", swapped(src), "must"
call says "SFLSIZ less than SFLPAG", "WRKCUST", change(src, "SFLSIZ(50)", "SFLSIZ(4)"), "less than SFLPAG"
call says "a page over the end of the screen", "WRKCUST", change(src, "SFLPAG(5)", "SFLPAG(19)"), "ends on line"
call says "no SFLDSP", "WRKCUST", change(src, "SFLDSP", "SFLXXX", "SFLDSPCTL"), "needs SFLDSP"
call says "a heading on the subfile's lines", "WRKCUST", change(src, "  6  2'Opt'", "  8  2'Opt'"), "belongs to the subfile"

-- the program: 12 customers
p = screenTerminal(plugins)
if p~isA(.String) then do; call check "the Terminal Machine is there", .false, p; call done; end
files = .directory~new; files["WRKCUST"] = file
w = .ScreenWorkstation~new(p, t, files)
rows = .directory~new
do i = 1 to 12
  d = .directory~new; d["OPT"] = " "; d["CUSTNO"] = 1000 + i; d["CNAME"] = "Customer" i; d["BAL"] = i * 10 - 30 || ".50"
  if i < 3 then do; d["BAL"] = "-" || (30 - i * 10)".50"; d["IN41"] = 1; end
  rows[i] = d
end
say "-- exchange, a page, keys"
out = shown(rows, 1)
call check "it waits at the control record", step(w, "EXFMT", "CUSTC", out) == "WAITING" & w~waiting~name == "CUSTC"
call check "page 1: customers 1 to 5, More...", has(w, "1001 1005 More...") & \has(w, "1006"), text(w)
call check "  a record's own indicator colours only that record", red(w) == "1 2", red(w)
call check "a field of a record that is not on the page", w~answer("OPT.7=2")~pos("no field") > 0
call check "typed in record 2, page down: the page turns, the program is not told", w~answer("OPT.2=2; POSN=ab; PAGEDOWN") == "" & step(w, "EXFMT", "CUSTC", out) == "WAITING", text(w)
call check "  page 2: 6 to 10", has(w, "1006 1010 More...") & \has(w, "1005"), text(w)
call check "  what was typed in the head is still there", has(w, "AB"), text(w)
call check "typed in record 7, page down", w~answer("OPT.7=4; PAGEDOWN") == ""
call check "  page 3: 11 and 12, the rest blank, Bottom", has(w, "1011 1012 Bottom") & \has(w, "1010") & \has(w, "More..."), text(w)
call check "page up, page up: 2 stands in record 2", w~answer("PAGEUP") == "" & w~answer("ROLLDOWN") == "" & word(line(w, 7 + 1), 1) == "2", text(w)
call check "page up on page 1: said, nothing sent", w~answer("PAGEUP")~pos("no page before") > 0, w~answer("PAGEUP")
call check "Enter with record 1", w~answer("OPT.1=4") == ""
call check "  the program gets it", step(w, "EXFMT", "CUSTC", out) == "ANSWER", ""
a = .answer
call check "  the head's field, by its name", a["POSN"] == "AB" & a["AID"] == "ENTER", a["POSN"]
call check "  records 1, 2 and 7, and no others", changed(a) == "1:OPT=4 2:OPT=2 7:OPT=4", changed(a)

-- page down past the end: PAGEDOWN(25) is the program's
call step w, "EXFMT", "CUSTC", out
call check "to the last page and past it: the program's key", w~answer("PAGEDOWN") == "" & w~answer("PAGEDOWN") == "" & w~answer("OPT.12=2; PAGEDOWN") == ""
call step w, "EXFMT", "CUSTC", out
call check "  AID PAGEDOWN and record 12", .answer["AID"] == "PAGEDOWN" & changed(.answer) == "12:OPT=2", changed(.answer)
call check "  nothing of the last round is left in it", .answer["POSN"] == .nil

-- SFLRCDNBR
out = shown(rows, 8); call step w, "EXFMT", "CUSTC", out
call check "SFLRCDNBR(CURSOR) 8: its page, the cursor in it", has(w, "1006 1010") & cursorRow(w) = 9, cursorRow(w) text(w)
call check "a CA key brings nothing", w~answer("OPT.8=4; F3") == ""
call step w, "EXFMT", "CUSTC", out
call check "  only the key", .answer["AID"] == "F3" & changed(.answer) == "", changed(.answer)
call check "SFLRCDNBR 13 of 12 is refused", step(w, "EXFMT", "CUSTC", shown(rows, 13))~pos("no record 13") > 0

-- no records, SFLDSP off, WRITE and READ apart, a foot below the list
w = .ScreenWorkstation~new(p, t, files)
call check "SFLDSP with no records is refused, as IBM's text says", step(w, "EXFMT", "CUSTC", shown(.directory~new, 1))~pos("no records") > 0
out = shown(.directory~new, 1); out~remove("IN50")
call check "SFLDSP off: the head alone", step(w, "EXFMT", "CUSTC", out) == "WAITING" & has(w, "Work Customers") & \has(w, "1001 "), text(w)
none = w~answer("F3"); call step w, "EXFMT", "CUSTC", out
r = step(w, "WRITE", "CUSTC", shown(rows, 1))
call check "WRITE, then READ with no records given again", r == "ANSWER" & step(w, "READ", "CUSTC", .directory~new~~put(1, "IN50")~~put(1, "IN51")) == "WAITING" & has(w, "1001 1005"), r text(w)
call check "  and it can be typed in and paged", w~answer("OPT.3=2; PAGEDOWN") == "" & has(w, "1006") & w~answer("ENTER") == "", text(w)
call step w, "READ", "CUSTC", .directory~new~~put(1, "IN50")
call check "  record 3 comes back", changed(.answer) == "3:OPT=2", changed(.answer)

-- SFLSIZ = SFLPAG: the program pages
f2 = t~read("WRKCUST", change(src, "SFLSIZ(50)", "SFLSIZ(5)")); files["WRKCUST"] = f2
w = .ScreenWorkstation~new(p, t, files); five = .directory~new; do i = 1 to 5; five[i] = rows[i]; end
call step w, "EXFMT", "CUSTC", shown(five, 1)
call check "SFLSIZ = SFLPAG: page down goes to the program at once", w~answer("PAGEDOWN") == "" & step(w, "EXFMT", "CUSTC", shown(five, 1)) == "ANSWER" & .answer["AID"] == "PAGEDOWN"
call step w, "EXFMT", "CUSTC", shown(five, 1)
call check "  page up, which the DDS does not name, is refused in words", w~answer("PAGEUP")~pos("not supported") > 0, w~answer("PAGEUP")
f3 = t~read("WRKCUST", change(src, "SFLSIZ(50)", "SFLSIZ(50) SFLDROP(CF11)")); files["WRKCUST"] = f3
w = .ScreenWorkstation~new(p, t, files)
call check "SFLDROP is refused by name", step(w, "EXFMT", "CUSTC", shown(rows, 1))~pos("SFLDROP") > 0

-- in the designer: the buttons on a list
.OodUi~use("en")
host = .OodPluginHost~new(plugins); host~enable("screens")
pr = .OodProject~new("Shop"); pr~addDoc("WRKCUST", "WRKCUST.dspf", src~makeString)
v = host~viewOpen("screens", "as400", pr); rowOf = 0
d = host~viewData(v, 1)
do i = 1 to 40
  a = host~viewAct(v, "check", i, "")
  if a~pos("CUSTC") > 0 then do; rowOf = i; leave; end
end
call check "5250 check on the control record: the same picture on both", rowOf > 0 & a~pos("same screen") > 0, a
a = host~viewAct(v, "try", rowOf, "OPT.2=4")
d = host~viewData(v, rowOf)
call check "Try: sample records, and what the program gets", d~pos("CNAME 5") > 0 & d~pos("*" "OPT.2") > 0, a d~left(3000)
a = host~viewAct(v, "try", rowOf, "PAGEDOWN")
d = host~viewData(v, rowOf)
call check "Try PAGEDOWN: the next page", d~pos("CNAME 7") > 0 & d~pos("CNAME 5") = 0, a d~left(3000)

a = host~viewAct(v, "toform", 1, "")
doc = pr~docs[1]; before = doc~text
a = a host~viewAct(v, "tosource", 0, "CUSTL")
call check "the record of the list as a form and back: the source is the same", pr~formNamed("CUSTL") \== .nil & t~write(t~read("W", doc~text~makeArray))~makeString == t~write(t~read("W", before~makeArray))~makeString, a doc~text

-- random typing and paging against a plain table
files["WRKCUST"] = file; bad = ""; n = 0
call random 1, 2, 11
do round = 1 to 60 while bad == ""
  count = random(1, 23); rs = .directory~new
  do i = 1 to count; d = .directory~new; d["OPT"] = " "; d["CUSTNO"] = 2000 + i; d["CNAME"] = "N"i; d["BAL"] = i; rs[i] = d; end
  w = .ScreenWorkstation~new(p, t, files); out = shown(rs, 1); want = .directory~new; top = 1
  call step w, "EXFMT", "CUSTC", out
  do move = 1 to random(1, 8)
    i = top + random(0, 4); s = ""
    if i <= count then do; v = word("2 4", random(1, 2)); s = "OPT."i"="v";"; end
    k = word("PAGEDOWN PAGEUP", random(1, 2))
    if k == "PAGEDOWN" then ok = (top + 5 <= count); else ok = (top > 1)
    if k == "PAGEDOWN" & \ok then iterate                                 -- (that is the program's)
    said = w~answer(s || k); n += 1
    if ok \= (said == "") then bad = "round" round k "said" said
    if ok then do; if s \== "" then want[i] = v; top = top + word("5 -5", 1 + (k == "PAGEUP")); end
    do i = 1 to count
      on = (i >= top & i < top + 5)
      if on \= has(w, 2000 + i) then bad = "round" round "customer" i "on page from" top
      if on, want[i] \== .nil then if word(line(w, 7 + i - top), 1) \== want[i] then bad = "round" round "option of" i "is" line(w, 7 + i - top)
    end
  end
  none = w~answer("ENTER"); call step w, "EXFMT", "CUSTC", out
  s = ""; do i = 1 to count; if want[i] \== .nil then s = s i":OPT="want[i]; end
  if changed(.answer) \== s~strip then bad = "round" round "wanted" s "got" changed(.answer)
end
call check "60 random lists," n "keys: pages, kept options and CHANGED as a plain table says", bad == "", bad
call done

::routine done
  say "t06:" .checks - .fails "of" .checks
  exit .fails
::routine step                             -- as the engine does it: refused when it waits, taken again when there is an answer
  use arg w, op, format, out
  signal on syntax name no
  .local~answer = w~exchange("WRKCUST", format, op, out)
  return "ANSWER"
no:
  t = condition("O")~message
  if t~pos("WAITING") > 0 then return "WAITING"
  return t
::routine shown
  use arg rows, top
  o = .directory~new; o["SUBFILE"] = rows; o["TOPREC"] = top; o["POSN"] = ""; o["IN50"] = 1; o["IN51"] = 1
  return o
::routine changed
  use arg a
  s = ""; c = a["CHANGED"]
  if c == .nil then return "none"
  do n = 1 to 30
    if c[n] == .nil then iterate
    do f over c[n]~allIndexes~~sort; s = s n":"f"="c[n][f]; end
  end
  return s~strip
::routine text
  use arg w
  return "0a"x || w~screen~makeString
::routine line
  use arg w, n
  return w~screen[n]~translate(" ", "_")
::routine has
  use arg w, words
  t = " "w~screen~makeString(, " ")~translate(" ", "_" || "0a"x)" "
  do wd over words~makeArray(" "); if t~pos(" " || wd || " ") = 0 then return .false; end
  return .true
::routine red                              -- the records on the page whose balance is red
  use arg w
  s = ""
  do f over w~waiting~fields; if f~name~abbrev("BAL."), f~hasWord("COLOR", "RED") then s = s f~name~substr(5); end
  return s~strip
::routine cursorRow
  use arg w
  do f over w~waiting~fields; if f~hasWord("DSPATR", "PC") then return f~row; end
  return 0
::routine change
  use arg src, a, b, but = ""
  o = .array~new
  do l over src
    if l~pos(a) > 0 & (but == "" | l~pos(but) = 0) then l = l~changeStr(a, b)
    o~append(l)
  end
  return o
::routine swapped                          -- the foot between the two
  use arg src
  o = .array~new; foot = .array~new
  do l over src; if l~pos("R FOOT") > 0 | foot~items > 0 then foot~append(l); end
  do l over src
    if l~pos("R CUSTC") > 0 then o~appendAll(foot)
    if l~pos("R FOOT") > 0 then leave
    o~append(l)
  end
  return o
::routine says
  use arg what, name, src, part
  t = .Dspf5250Target~new
  s = errors(t~problems(t~read(name, src)))
  call check what, s~pos(part) > 0, s
::routine errors
  use arg list
  s = ""; do p over list; if p~severity == "ERROR" then s = s p~where":" p~text";"; end
  return s~strip
::routine check
  use arg what, ok, seen = ""
  .local~checks = .checks + 1
  if ok == .true then do; say "  ok  " what; return; end
  .local~fails = .fails + 1
  say "  FAIL" what "[" || seen || "]"
::routine linesOf
  use arg f
  s = .stream~new(f); a = s~arrayIn; s~close
  return a
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "Dspf5250Target.cls"
::requires "ScreenWorkstation.cls"
::requires "OodProject.cls"
