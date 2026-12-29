/* t11_mvs.rex -- MVS and the 3270: BMS read and written, maps on the Terminal Machine's 3270, the view, and the assembler for TSO.
   usage: rexx t11_mvs.rex PLUGINS [COUNT [SEED]]
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).          */
parse arg plugins count seed .
if count == "" then count = 300; if seed == "" then seed = 7
.local~checks = 0; .local~fails = 0
here = filespec("location", .context~package~name); t = .Bms3270Target~new; m = screenTerminal("")
src = linesOf(here"../examples/ACTSET.bms"); f = t~read("ACTSET", src); r = f~record("ACTMAP")
call check "ACTSET: 93 fields, none wrong", r~fields~items = 93 & t~problems(f)~items = 0, r~fields~items
call check "written, it is the same source", t~write(f)~makeString == src~makeString
call check "the 3270 shows what is drawn", t~wireCheck(m, f, r) == "", t~wireCheck(m, f, r)
a = t~tryOut(m, f, r, "PREFIX=JES; F8"); call check "a key and what was typed come back", a[2]~pos("gets PF8") > 0 & a[2]~pos("'JES'") > 0, a[1] a[2]
a = t~tryOut(m, f, r, "PREFIX=JES; PA1"); call check "  PA1 brings no fields", a[2]~pos("nothing else") > 0, a[2]
a = t~tryOut(m, f, r, "PREFIX=123456789"); call check "  nine characters do not fit into eight", a[1]~pos("8 places") > 0, a[1]
a = t~tryOut(m, f, r, "CLOCK=X"); call check "  a protected field takes none", a[1]~pos("takes no input") > 0, a[1]

say "refused, with the line"
head = .array~of("S        DFHMSD TYPE=MAP", "M        DFHMDI SIZE=(24,80)")
call no "OCCURS", "A        DFHMDF POS=(1,1),LENGTH=3,OCCURS=4", "OCCURS"
call no "a map not at line 1", "N        DFHMDI SIZE=(24,80),LINE=3", "LINE=3"
call no "an attribute there is not", "A        DFHMDF POS=(1,1),LENGTH=3,ATTRB=(LOUD)", "LOUD"
call no "a text not closed", "         DFHMDF POS=(1,1),LENGTH=3,INITIAL='ABC", "apostrophe"
call no "a macro this does not know", "A        DFHXXX POS=(1,1)", "DFHXXX"
call bad "overlap", "         DFHMDF POS=(1,1),LENGTH=9,INITIAL='ABCDEFGHI'", "         DFHMDF POS=(1,6),LENGTH=3,INITIAL='XYZ'", "overlaps"
call bad "a name of eight", "NAMEOF08 DFHMDF POS=(1,1),LENGTH=9", "", "7 are the most"
call bad "off the end", "A        DFHMDF POS=(24,75),LENGTH=9", "", "runs off"

say "one blank behind an entry field"      -- LENGTH=0: IBM's way to delimit an input field where the next attribute follows at once
z = t~read("S", head~copy~~append("A        DFHMDF POS=(2,1),LENGTH=5,ATTRB=(UNPROT)")~~append("         DFHMDF POS=(2,8),LENGTH=3,INITIAL='XYZ'")); w = t~write(z)
call check "  nothing is wrong with it, and BMS gets a field of no length", t~problems(z)~items = 0 & w~makeString~pos("POS=(2,7),LENGTH=0") > 0, w~makeString
call check "  the 3270 shows it, and it comes back as it was", t~wireCheck(m, z, z~records[1]) == "" & t~read("S", w)~records[1]~fields~items = 2, t~wireCheck(m, z, z~records[1])

say "cards"
long = "Tom's & Dyer's maps: a text so long that no card holds it, 'quoted' at each end"
f2 = t~read("S", head~~append("* A REMARK")); f2~records[1]~comments~empty
q = .ScreenField~new; q~row = 3; q~column = 2; q~text = long; q~digits = long~length; f2~records[1]~fields~append(q)
w = t~write(f2); wide = 0; do l over w; if l~length > 72 then wide += 1; end
call check "a long text goes over cards and comes back", wide = 0 & t~read("S", w)~records[1]~fields[1]~text == long, w~makeString

say "random maps"
x = random(1, 2, seed); same = 0; asm = 0; fields = 0; refused = 0; g = .Tso3270~new(t)
do i = 1 to count
  f3 = randomMap(t, i); r3 = f3~records[1]
  bads = 0; do p over t~problems(f3); if p~severity == "ERROR" then bads += 1; end
  if bads > 0 then do; refused += 1; iterate; end
  fields += r3~fields~items
  why = t~wireCheck(m, f3, r3); w = t~write(f3); back = t~read("R", w)
  if why == "" & t~write(back)~makeString == w~makeString & t~stream(back, back~records[1]) == t~stream(f3, r3) then same += 1; else say "FAILED map" i why
  if assembled(g~map(f3, r3))~substr(2) == filled(t, f3, r3) then asm += 1
end
call check count "maps of" fields "fields:" same "the same on the 3270 and after BMS," refused "with fields too close", same + refused = count & refused < count % 10
call check "  the assembler constants are that screen, byte by byte", asm = same, asm

say "the view"
.OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("screens"); pr = .OodProject~new("Mvs shop")
v = host~viewOpen("screens", "mvs", pr)
a = host~viewAct(v, "new", 1, "LOGON 24x80"); d = pr~formNamed("LOGON")~design
call add d, "STATIC", 2, 30, 14, "MVS 3.8J LOGON", ""; call add d, "STATIC", 5, 5, 8, "USER ID:", ""; call add d, "EDIT", 5, 16, 7, "", "UPPER"; call add d, "STATIC", 6, 5, 9, "PASSWORD:", ""; call add d, "EDIT", 6, 16, 8, "", "PASSWORD"
a = host~viewAct(v, "tosource", 1, "LOGON"); doc = pr~docs~lastItem
call check "a form becomes a BMS map", doc~file == "MVSSHOP.bms" & doc~text~pos("ATTRB=(UNPROT,DRK)") > 0, a doc~file doc~text
a = host~viewAct(v, "check", 1, ""); call check "  the terminal shows it", a~pos("shows the same screen") > 0, a
a = host~viewAct(v, "try", 1, "F3"); call check "  a key is tried", a~pos("key PF3") > 0, a
host~viewClose(v)
wide = .OodProject~new("Wide"); w = host~viewOpen("screens", "mvs", wide); a = host~viewAct(w, "new", 1, "BIG 27x132"); d = wide~formNamed("BIG")~design; call add d, "STATIC", 2, 30, 4, "WIDE", ""; a = host~viewAct(w, "tosource", 1, "BIG")
call check "a wide map has nothing of DDS in it", wide~docs~lastItem~text~pos("SIZE=(27,132)") > 0 & wide~docs~lastItem~text~pos("DSPSIZ") = 0, a wide~docs~lastItem~text
host~viewClose(w)

say "the AS/400's customer screen, over the form, to MVS"
out = SysTempFileName("/tmp/cust-??????"); address system "rexx '"here"../tools/dds2bms.rex' '"plugins"' '"out"' > /dev/null"
call check "CUSTMNT.dspf becomes CUSTSET.bms, line by line", rc = 0 & linesOf(out)~makeString == linesOf(here"../examples/CUSTSET.bms")~makeString, rc linesOf(out)~makeString; call SysFileDelete out
do p over .array~of("ACTIVE ACTSET", "CUSTMNT CUSTSET")
  parse var p n set; f4 = t~read(set, linesOf(here"../examples/"set".bms")); cards = g~job(n, "X.LOAD", g~program(linesOf(here"../examples/"n".asm"), f4))
  bad = 0; do l over cards; if l~length > 72 then bad += 1; if l~length = 72 & l~left(1) == "*" then bad += 1; end
  call check "the job of" n "is made, and no card runs over", bad = 0 & cards~items > 400, bad cards~items
end
call check "a comment that reaches column 72 is refused", late(g)~pos("column 71") > 0, late(g)
say "t11:" .checks - .fails "of" .checks
exit .fails > 0

no: a = refusal(t, head, arg(2)); call check arg(1), a~pos(arg(3)) > 0 & a~pos("Line 3") = 1, a; return
bad: p = ""; do x over t~problems(t~read("S", head~~append(arg(2))~~append(arg(3))~~append(" "))); p = p x~string"."; end; head = .array~of(head[1], head[2]); call check arg(1), p~pos(arg(4)) > 0, p; return
add: procedure
  use arg d, type, row, col, w, text, opts
  x = (col - 1) * 4; y = (row - 1) * 8; c = d~addControl(type, x, y); d~setGeometry(c, x, y, w * 4, 8)
  if text \== "" then d~setProp(c, "text", text); if opts \== "" then d~setProp(c, "opts", opts)
  return
check: procedure
  .local~checks = .checks + 1
  if arg(2) then do; say "  ok  " arg(1); return; end
  .local~fails = .fails + 1; say "FAILED" arg(1); say "       got:" arg(3)~string~left(1200)~strip
  return
::routine refusal
  use arg t, head, line
  signal on syntax name was
  x = t~read("S", .array~of(head[1], head[2], line)); return "it was taken"
was: return condition("A")[1]
::routine late
  use arg g
  signal on syntax name was
  x = g~job("X", "X.LOAD", .array~of("*"copies("-", 71), "         END")); return "it was taken"
was: return condition("A")[1]
::routine linesOf
  s = .stream~new(arg(1)); a = s~arrayIn; s~close; return a
::routine randomMap                        -- fields one behind another, with gaps of every size
  use arg t, n
  f = .ScreenFile~new("R"n); r = .ScreenRecord~new("M"n); f~records~append(r)
  sizes = t~sizes~makeArray(" "); parse value sizes[random(1, 4)] with rows "x" cols; f~rows = rows; f~columns = cols
  at = random(1, 90); k = 0
  do while at < rows * cols - 90 & k < 120
    k += 1; w = random(1, 40); q = .ScreenField~new(word("F"k "-", random(1, 2))~changeStr("-", "")); q~row = at % cols + 1; q~column = at // cols + 1; q~digits = w
    a = word("ASKIP PROT UNPROT UNPROT", random(1, 4)); if q~isConstant then a = word("ASKIP PROT", random(1, 2))
    if random(0, 1) then a = a word("BRT NORM DRK", random(1, 3)); if random(0, 3) = 0 & a~word(1) \== "ASKIP" then a = a "NUM"; if random(0, 9) = 0 then a = a "FSET"
    q~usage = word("O B", 1 + (a~word(1) == "UNPROT")); if q~isConstant then q~usage = ""
    if q~isConstant then do; q~text = "Ab'&1 x-"~copies(5)~left(w); if q~text~right(1) == " " then q~text = q~text~left(w - 1)"."; end
    if a~wordPos("NUM") > 0 then q~shift = "N"
    q~entries~append(.ScreenEntry~new("ATTRB("a")"))
    if random(0, 3) = 0 then q~entries~append(.ScreenEntry~new("COLOR("word("BLUE RED PINK GREEN TURQUOISE YELLOW NEUTRAL", random(1, 7))")"))
    if random(0, 5) = 0 then q~entries~append(.ScreenEntry~new("HILIGHT("word("BLINK REVERSE UNDERLINE", random(1, 3))")"))
    r~fields~append(q); gap = word("1 3 4 9 60 200", random(1, 6)); if random(1, 700) = 1 then gap = 2
    at += w + gap
  end
  return f
::routine assembled                        -- the bytes of the DC statements: as an assembler reads them
  use arg cards
  s = ""
  do l over cards
    if l~left(1) == "*" then iterate
    parse value l~substr(10) with op rest; rest = rest~strip("L")
    if op \== "DC" then do; if op == "DS" & rest~left(2) == "0C" then leave; iterate; end
    select
      when rest~left(2) == "X'" then s = s || rest~substr(3)~makeArray("'")[1]~x2c
      when rest~left(1) == "A" then nop
      otherwise do
        parse var rest type "'" text; text = text~left(quoteEnd(text) - 1)~changeStr("''", "'")~changeStr("&&", "&")
        if type~length > 1 then text = text~left(type~substr(3))
        s = s || dspfToEbcdic(text)
      end
    end
  end
  return s
::routine quoteEnd
  use arg t
  k = 1; do forever; k = t~pos("'", k); if t~substr(k + 1, 1) \== "'" then return k; k += 2; end
::routine filled                           -- the target's stream with every named field as wide as it is
  use arg t, f, r
  v = .directory~new; s = "F5C3"x; cur = t~cursorField(f, r)
  do p over t~pieces(f, r)
    s = s || "11"x || t~class~address(p[1]) || p[2]; if p[3] == .nil then iterate
    if p[3] == cur then s = s"13"x; if p[3]~isConstant then s = s || dspfToEbcdic(p[4]~strip("T")); else s = s || dspfToEbcdic(p[4])
  end
  return s
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
::requires "Tso3270.cls"
::requires "ScreenWorkstation.cls"
