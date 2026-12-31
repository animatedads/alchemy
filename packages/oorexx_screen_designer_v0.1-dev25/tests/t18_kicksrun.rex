/* t18_kicksrun.rex -- Run and Send in the designer's view for a COBOL program with EXEC CICS.   usage: rexx t18_kicksrun.rex PLUGINS
   The first part needs no MVS: a machine that is only played.  The second: AOS_HOME, AOS_VOLUMES and KICKS_WORK (see t16).
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026. */
parse arg plugins .
.local~n = 0; .local~bad = 0; nl = "0a"x; here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here; ex = here"../examples/"
say "without MVS"
u = .RpgUnit~new("SHOPCUST", "cob", text(ex"SHOPCUST.cob")); r = .KicksRun~new("", "", "")
call check "a program with EXEC CICS is known, a comment is not one", isKicks(u~members[1][3]) & \isKicks("      * EXEC CICS")
call refuse "without a .kicks document its file is asked for", r, u, "uses the file CUSTFILE"
u~beside~append(.array~of("SHOP.kicks", text(ex"SHOP.kicks"))); call refuse "a file that the script names is missing", r, u, "names CUSTFILE.jcl"
u~beside~append(.array~of("CUSTFILE.jcl", text(ex"CUSTFILE.jcl"))); u~beside~append(.array~of("SHOPSET.bms", text(ex"SHOPSET.bms")))
s = r~setup(u); call check "the script: five lines, three files, transaction SHOP", s[1]~items = 5 & s[2]~items = 3 & s[3] == "SHOP", s[1]~toString s[2]~items s[3]
u~transaction = "NONE"; call refuse "a transaction that is not there", r, u, "no transaction NONE"
v = .RpgUnit~new("HELLO", "cob", "           EXEC CICS SEND MAP('A') MAPSET('HMAP') END-EXEC."); v~beside~append(.array~of("HMAP.bms", "x")); v~beside~append(.array~of("OTHER.bms", "x")); s = r~setup(v)
call check "no script: the map it names, not the other one, and transaction HELL", s[1]~toString("L", "|") == "map HMAP.BMS|program HELLO.COB|transaction HELL HELLO", s[1]~toString("L", "|")
bms = .Bms3270Target~new~read("SHOPSET", lines(ex"SHOPSET.bms"))~records; d = .Played~new; t = .KicksTerminal~new(d, bms, .array~of("SHOP")); w = t~do(.array~of("enter SHOP"))
call check "the fields have the names of the map", fieldNames(t) == "CUSTNO CNAME NEWLIM", fieldNames(t)
do x over .array~of("NOPE=1|no entry field NOPE", "CUSTNO=1234567|has 6 places", "PF25|PF1 to PF24", "PF|no key PF", "Ctrl+Alt+Del|no key", "PF3; PF4|One key", "CNAME=" || "00"x || "|cannot be typed", "SHOP|empty screen"); parse var x a "|" b; w = t~answer(a); call check "refused:" a, w~pos(b) > 0 & d~orders~items = 1, w; end
w = t~answer("custno=1042; f6"); call check "sent: the whole field, and PF6", w == "" & d~orders[2]~toString("L", "|") == "key PF6|type 4 24 1042  ", w d~orders[2]~toString("L", "|")
d~page = .array~of("SHOP has ended"); w = t~answer("PF3"); call check "a screen with no field and no key named: it is over", t~over & t~shows("has ended")
d~page = .array~new; w = t~answer("CLEAR"); call check "an empty screen is not", \t~over; w = t~answer("SHOP"); call check "  and takes a transaction", d~orders~lastItem[1] == "enter SHOP", w
d~fails = .true; w = t~answer("ENTER"); call check "a machine that has gone says so", w~pos("gone") > 0 & t~lost \== "", w

if value("KICKS_WORK", , "ENVIRONMENT") == "" | value("AOS_HOME", , "ENVIRONMENT") == "" | value("AOS_VOLUMES", , "ENVIRONMENT") == "" then say "t18: KICKS itself not run: KICKS_WORK, AOS_HOME or AOS_VOLUMES is not set"
else do
  say "in the view, with KICKS"; .OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("screens"); host~enable("rpg"); pr = .OodProject~new("Shop")
  do n over .array~of("SHOPCUST.cob", "SHOPSET.bms", "SHOP.kicks", "CUSTFILE.jcl"); pr~addDoc(n~changeStr(".", "_"), n, text(ex || n)); end
  v = host~viewOpen("rpg", "rpg", pr); doc = pr~docNamed("SHOPCUST_cob"); was = doc~text
  doc~setText(was~changeStr("MOVE SPACES TO KEPT.", "MOVE SPACES TO KEPTT."), .nil); call act "check", "", "SHOPCUST line", "Check: a wrong name, at its line"; ln = a~word(a~wordPos("line") + 1)~strip("T", ":"); src = doc~text~makeArray(nl); if ln~datatype("W") & ln > 0 then ln = src[ln]; call check "  it is that line", ln~pos("KEPTT") > 0, a nl host~viewData(v, 1)
  doc~setText(was~changeStr("IF EIBAID = DFHCLEAR GO TO 0100-FIRST.", "IF EIBAIDD = DFHCLEAR GO TO 0100-FIRST."), .nil); call act "check", "", "SHOPCUST line 49", "  a line that the preprocessor of KICKS writes otherwise"
  doc~setText(was, .nil); call act "check", "", "SHOPCUST is right", "  the program as it is"; call time "R"; call act "run", "", "SHOP is at the terminal", "Run: the transaction waits"; first = time("E")
  p = host~viewData(v, 1); call check "  its screen and its fields", p~pos("Customer Maintenance") > 0 & p~pos("CUSTNO CNAME NEWLIM") > 0, p
  call act "send", "CUSTNO=1042", "at the terminal", "Send"; call check "  the customer is there", host~viewData(v, 1)~pos("Smith") > 0 & host~viewData(v, 1)~pos("1,250.50") > 0, host~viewData(v, 1)
  call act "send", "NEWLIM=123456789", "has 7 places", "Send: too long, refused"; call act "send", "CNAME=Jones; NEWLIM=2000", "at the terminal", "Send: a change"; call check "  kept", host~viewData(v, 1)~pos("Kept") > 0, host~viewData(v, 1)
  call act "step", "+1", "cannot step", "Step says that it cannot"
  call act "send", "PF3", "ran to its end", "Send PF3: it ends"; call act "send", "ENTER", "No program is waiting", "Send after the end"
  call act "test", "keep jones", "kept", "Test: keep"
  call time "R"; call act "run", "SHOP", "at the terminal", "Run again, by its name"; again = time("E"); call act "send", "CUSTNO=1042", "at the terminal", "  from its start"; call check "  Smith again, the change is gone", host~viewData(v, 1)~pos("Smith") > 0, host~viewData(v, 1)
  call check "  the second time takes no compiling", again < first / 3, first again; say "         first run" format(first, , 0) "s, second" format(again, , 1) "s"
  call act "test", "", "1 of 1", "Test: the kept one passes"
  call act "run", "NONE", "no transaction NONE", "Run with a wrong name"
  call act "punch", "", "Kicks.rex", "Punch says where it goes"
  v2 = host~viewClose(v); call SysSleep 8; o = .array~new; address system "ps ax | grep '[r]exx .*KicksDesk.rex' | grep -w" SysQueryProcess("PID") with output using (o) error using (.array~new); call check "closed: no machine is left", o~items = 0, o~toString
end
say "t18:" .n "checks," .bad "wrong"; exit .bad > 0
act: a = host~viewAct(v, arg(1), row(), arg(2)); call check arg(4), a~pos(arg(3)) > 0, a; return
row: k = 0; do x over pr~docs; if wordPos(x~file~lower~substr(x~file~lastPos(".") + 1), "cob") > 0 then do; k += 1; return k; end; end; return 1
text: procedure; s = .stream~new(arg(1)); t = s~charIn(1, s~chars); s~close; return t
lines: procedure; s = .stream~new(arg(1)); a = s~arrayIn; s~close; return a
fieldNames: procedure; t = ""; do f over arg(1)~waiting~fields; t = t f~name; end; return t~strip
refuse: signal on syntax name no; ignore = arg(2)~setup(arg(3)); call check arg(1), .false; return
no: w = condition("O")~additional[1]; call check arg(1), w~pos(arg(4)) > 0, w; return
check: .local~n = .n + 1; if arg(2) then say "  ok   " arg(1); else do; .local~bad = .bad + 1; say "  WRONG" arg(1); if arg(3, "E") then say arg(3)~string~left(1800)~strip; end; return
::requires "OodPlugins.cls"
::requires "OodPluginViews.cls"
::requires "OodProject.cls"
::requires "Bms3270Target.cls"
::requires "KicksRun.cls"
::class Played                             -- a desk without a machine: the customer screen, or what page says
::attribute orders get
::attribute page
::attribute fails
::method init; expose orders; orders = .array~new; self~page = .nil; self~fails = .false
::method order
  expose orders
  use strict arg o
  orders~append(o); if self~fails then return .array~of("WRONG", "it is gone")
  a = .array~of("OK"); do i = 1 to 24; l = ""; if i = 1 & self~page == .nil then l = "Customer Maintenance"; if self~page \== .nil then if i <= self~page~items then l = self~page[i]; a~append("R" l~left(80)); end
  if self~page == .nil then do; a~append("F 4 24 6"); a~append("F 5 24 30"); a~append("F 8 24 7"); end
  return a
