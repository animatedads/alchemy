/* t20_exec.rex -- REXX for TSO in the view Programs: the editor's marks, Check without an MVS, the deck, and BREXX/370 on AlchemyOS3xx.
   usage: rexx t20_exec.rex PLUGINS
   The bill was worked out by hand: 120 x 0.25, 300 x 0.10, 12 x 4.50, total 114.00, 20% of it 22.80.  The total is over 100: code 4.
   The printouts tests/os3/exec_*.prt were made by AlchemyOS3xx dev4 on 1 January 2027; user and password are taken out.  With AOS_HOME,
   AOS_VOLUMES and AOS_WORK set, MVS itself is asked again.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).          */
parse arg plugins .
.local~checks = 0; .local~fails = 0; nl = "0a"x
here = filespec("location", .context~package~name); bill = text(here"../examples/BILL.exec"); money = text(here"../examples/MONEY.exec")
.OodUi~use("en"); host = .OodPluginHost~new(plugins); host~enable("screens"); host~enable("rpg"); rpg = host~plugin("rpg")
host~setSetting("rpg", "engine", "exec-check")                            -- (the part that needs no MVS)
pr = .OodProject~new("Bill"); pr~addDoc("BILL", "BILL.exec", bill); pr~addDoc("MONEY", "MONEY.exec", money); pr~addDoc("OTHER", "OTHER.exec", "/* REXX */"nl"say 1"nl)
v = host~viewOpen("rpg", "rpg", pr)
say "the language"
call check "a .exec is REXX for TSO", .OodLanguages~forFile("BILL.exec") == "exec", .OodLanguages~forFile("BILL.exec")
call check "  and a .rex or .rexx stays the designer's ooRexx", .OodLanguages~forFile("a.rex") == "rexx" & .OodLanguages~forFile("a.rexx") == "rexx", .OodLanguages~forFile("a.rexx")
say "without an MVS"
a = host~viewAct(v, "check", 1, ""); call check "Check: BILL is right", a~pos("BILL is right") > 0, a
a = host~viewAct(v, "run", 1, ""); call check "Run says that only MVS runs it", a~pos("it only checks") > 0, a
d = pr~docNamed("BILL"); d~setText(bill~changeStr("if total > 100", "if total >"), .nil)
a = host~viewAct(v, "check", 1, ""); call check "a fault: line 30", a~pos("BILL line 30") > 0, a; d~setText(bill, .nil)
mark = SysTempFileName("/tmp/t20-??????"); r = rpg~engine("exec")~check(.RpgUnit~new("X", "exec", "/* REXX */"nl"'touch" mark"'"nl)); call check "Check runs no command of the exec", r~status == "OK" & \SysFileExists(mark), r~status
r = rpg~engine("exec")~run(.RpgUnit~new("X", "exec", "/* REXX */"nl"'touch" mark"'"nl)); call check "  and neither does Run", r~status == "UNAVAILABLE" & \SysFileExists(mark), r~status
r = rpg~engine("exec")~check(.RpgUnit~new("X", "exec", "/* REXX */"nl"#n = 1; $a@ = #n"nl"if #n ¬= 2 then say $a@"nl)); call check "# @ $ in names and the not sign are REXX", r~status == "OK", r~status r~line r~message
a = host~viewAct(v, "new", 1, "FRESH exec"); f = pr~docNamed("FRESH"); call check "New: an exec without a slip", f \== .nil & execSlips(f~text)~items = 0 & rpg~engine("exec")~check(.RpgUnit~new("FRESH", "exec", f~text))~status == "OK", a
say "the editor"
call check "the examples have no slips", execSlips(bill)~items = 0 & execSlips(money)~items = 0, execSlips(bill)~items
call slip "a = b ~= c; if a \= b then nop", "", "~= is not equal"
call slip "x = y", "", "an assignment"
call slip "loop = 1; loop: use = 2; raise = 3", "", "ooRexx words as names are REXX"
call slip "say a,"nl"  loop", "", "a word behind a comma begins no clause"
call slip "x = 'it''s ~a [1] ::' /* ~a [1] :: */", "", "strings and comments"
call slip "/* one /* two */ still"nl" three */", "", "nested comments over two lines"
call slip "s = 'abc'~reverse", "OO_MESSAGE", "a message"
call slip "::routine x", "OO_DIRECTIVE", "a directive"
call slip "say a[1]", "OO_BRACKET", "brackets"
call slip "x += 2", "OO_ASSIGN", "+="
call slip "say 'c' -"nl" 'd'", "OO_CONTINUE", "a line continued with -"
call slip "if a = 1 then loop i = 1 to 2", "OO_COMMAND", "LOOP"
call slip "s: use arg n", "OO_COMMAND", "USE ARG"
call slip "select case n", "OO_SELECT", "SELECT CASE"
call slip "09"x"say 1", "TAB", "a TAB"
call slip "say 'a", "STRING", "a string without its end"
call slip "say 1 /* a", "COMMENT", "a comment without its end"
s = execSlips("say 1"nl); call check "no word REXX in the first line", s~items = 1 & s[1][3] == "NO_REXX", s~items
k = rpg~kit("exec"); r = k~language~tokens("say left('A', 2) /* C */", "")[1]; t = ""; do x over r; t = t x[3]; end; call check "colours", t~space == "keyword keyword operator string operator number operator comment", t
call check "names", execNames(bill)~toString("L", " ") == "I N O.0 O.N TOTAL VALUE X", execNames(bill)~toString("L", " ")
say "the deck"
u = unit(bill, money); call check "the exec it calls goes with it, no other", u~members~items = 2 & u~members[2][1] == "MONEY", u~members~items
c = os3Deck(u); wide = 0; do l over c; if l~length > 80 | (l~left(2) == "//" & l~length > 71) then wide += 1; end; t = c~toString
call check "no card too wide", wide = 0, wide
call check "the lines for PULL are in no input of TSO", t~substr(t~pos("//SYSTSIN"))~makeArray~items = 3 & t~substr(t~pos("//SYSTSIN"))~pos("bolts") = 0, t~right(200)
call check "Check leaves every member at once", os3Deck(u, .false)~toString~pos("./ ADD NAME=BILL"nl"exit 0"nl) > 0 & os3Deck(u, .false)~toString~pos("./ ADD NAME=MONEY"nl"exit 0"nl) > 0, "deck"
t = os3Deck(unit("/* REXX */"nl"if a ¬= 1 then say '5' ¬ 1"nl, money))~toString; call check "the not sign of a PC goes as \", t~pos("if a \= 1 then say '5' \ 1") > 0, t
n = ""; do l over bill~makeArray(nl); j = n~makeArray(nl)~items + 1; n = n || l~left(72)right(j * 10, 8, 0)nl; end
call check "sequence numbers in every line are taken off", os3Deck(unit(n, money))~toString~pos("00000010") = 0, "deck"
call no "a name of 9", .RpgUnit~new("LONGNAME9", "exec", "/* REXX */"), "8 characters"
call no "a line of 81", unit("/* REXX */"nl"say '"copies("x", 75)"'", money), "line 2 is longer"
call no "a letter no card has", unit("/* REXX */"nl"say 'é'", money), "line 2 has a character"
call no "a line for the job", unit("/* REXX"nl"./ ADD NAME=X"nl"*/", money), "line 2 begins with"
a = host~viewAct(v, "punch", 1, ""); j = .nil; do x over pr~docs; if x~file == "BILL.jcl" then j = x; end; call check "Punch makes BILL.jcl", j \== .nil, a

say "what BREXX/370 printed"
e = .Os3Engine~new; call check "MVS takes exec", e~takes("exec"), "no"
bad = bill~changeStr("if total > 100 then", "if total > then"); badMoney = money~changeStr("return", "say 'in money'; return")~changeStr("right(format(amount, 7, 2), 11)", "amount + 'A'")
call reads "good", unit(bill, money), .true, "RAN", "", "BILL", 0; call check "  the bill and its code 4", bill(r) & r~message == "RETURN-CODE 4", r~message r~output~toString
call reads "syn", unit(bad, money), .true, "REFUSED", "ERROR 35", "BILL", 30
call reads "chk", unit(bad, money), .false, "REFUSED", "ERROR 35", "BILL", 30
call reads "run", unit(bill, badMoney), .true, "REFUSED", "ERROR 41", "MONEY", 3; call check "  what it said before", r~output[1] == "in money", r~output~toString
call reads "not", unit(bill, money), .true, "RAN", "", "BILL", 0; call check "  code 7", r~message == "RETURN-CODE 7" & r~output~toString == "not four", r~message
call reads "loop", unit(bill, money), .true, "LIMIT", "S322", "BILL", 0
p = text(here"os3/exec_good.prt"); r = e~read(p~changeStr("TSO KNOWS SYS1.PARMLIB", "Error 41 running BILL, line 3: made up"), unit(bill, money), .true)
call check "an exec that says such a line itself is not refused", r~status == "RAN", r~status

if e~unavailable \== "" then say "MVS itself: not run," e~unavailable
else do
  say "MVS itself"
  host~setSetting("rpg", "engine", "")
  call check "it is the one that is asked when it is there", rpg~engine("exec")~id == "os3xx", rpg~engine("exec")~id
  a = host~viewAct(v, "check", 1, ""); call check "Check", a~pos("BILL is right") > 0, a
  r = e~run(unit(bill, money)); call check "Run: the bill", bill(r) & r~message == "RETURN-CODE 4", r~status r~message r~output~toString
  r = e~run(unit(bad, money)); call check "a fault with all lines for PULL unread: no line goes to TSO", r~code == "ERROR 35" & r~line = 30 & r~output~toString~pos("IKJ56500I") = 0, r~status r~output~toString
  r = e~run(unit("/* REXX */"nl"/*% it's a ""test"" of an argument that is longer than one card */"nl"/*< O'Brien, 5 & more */"nl"parse arg a; say a; parse pull b; say b; say queued(); return 3"nl, money))
  call check "quotes, a long argument, and RETURN as the code", r~output~toString == "it's a ""test"" of an argument that is longer than one card"nl" O'Brien, 5 & more"nl"0" & r~message == "RETURN-CODE 3", r~status r~message r~output~toString
end
say "t20:" .checks "checks," .fails "wrong"
exit (.fails > 0)

unit: procedure
  use arg one, two
  return .RpgUnit~new("BILL", "exec", one, .array~of(.array~of("MONEY", "exec", two), .array~of("OTHER", "exec", "/* REXX */")))
bill: procedure
  use arg r
  t = ""; do l over r~output; t = t"|"l~space; end
  return t == "|BOLTS 120 30.00|NUTS 300 30.00|HINGE 12 54.00|TOTAL 114.00|VAT 20% 22.80|TSO KNOWS SYS1.PARMLIB"
slip: procedure
  use strict arg line, code, name
  have = ""; do s over execSlips("/* REXX */" || "0a"x || line); have = have s[3]; end
  call check name, have~strip == code, have
  return
reads:
  use arg name, u, go, status, code, member, line
  r = e~read(text(here"os3/exec_"name".prt"), u, go)
  call check name":" status code member line, r~status == status & r~code == code & r~member == member & r~line = line, r~status r~code r~member r~line r~message
  return
no: procedure
  use arg what, u, why
  call check "refused:" what, refusal(u)~pos(why) > 0, refusal(u)
  return
refusal: procedure
  use arg u
  signal on syntax name refused
  c = os3Deck(u); return "taken"
refused:
  return condition("O")~additional[1]
check: procedure
  use arg name, ok, said = ""
  .local~checks = .checks + 1
  if ok then say "  ok   " name
  else do; say "  WRONG" name "--" said; .local~fails = .fails + 1; end
  return
::routine text
  use strict arg f
  s = .stream~new(f); t = s~charIn(1, s~chars); s~close
  return t~changeStr("0d"x, "")
::requires "OodPlugins.cls"
::requires "OodProject.cls"
::requires "OodUi.cls"
::requires "RpgPlugin.cls"
::requires "Decks.cls"
::requires "ExecEngine.cls"
::requires "Os3Engine.cls"
