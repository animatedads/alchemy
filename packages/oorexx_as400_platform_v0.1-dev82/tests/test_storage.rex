/* test_storage.rex - a program that returns with LR off keeps its storage, for whoever calls it next in the job.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The emulator keeps it inside of one run and says how a call ended: Claude (Fable 5.2). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); tmp = SysTempFileName("/tmp/as400-test-??????"); call SysMkDir tmp; s = .As400System~new(tmp"/one"); .local~s = s; .local~tmp = tmp; a = s~newJob("ONE", "QSECOFR"); b = s~newJob("TWO", "QSECOFR"); .local~j = a; ignore = s~attach(a, here"../examples/SHOP"); do w over .array~of(a, b); ignore = w~do("CHGCURLIB SHOP"); end; call ok "CALL STOCKRUN"
off = rpg("RETURN", ""); on = rpg("EVAL", "*INLR = *ON")
count = .array~of("     D N               S              5P 0 INZ(10)", "     D T               S              8A   INZ('A')", "     D ARR             S              3P 0 DIM(3)", "     D DS              DS                  INZ", "     D  D1                            2A", "     D  D2                            3S 0", rpg("EVAL", "N = N + 1"), rpg("EVAL", "T = %TRIM(T) + 'B'"), rpg("EVAL", "ARR(2) = ARR(2) + 2"), rpg("EVAL", "D2 = D2 + 3"), rpg("EVAL", "SHOWN = %CHAR(N) + T"), rpg("EVAL", "SHOWN = %TRIM(SHOWN) + %CHAR(ARR(2)) + '/'"), say("%TRIM(SHOWN) + %CHAR(D2)"))
call made "COUNT", count, off; call made "VIAONE", .array~of(rpg("CALL", "'COUNT'")), on; call made "VIATWO", .array~of("     D UNUSED          S            100A", rpg("CALL", "'COUNT'")), on
call made "TILL3", .array~of("     D N               S              5P 0", rpg("EVAL", "N = N + 1"), say("%CHAR(N)"), rpg("IF", "N = 3"), on, rpg("ENDIF", "")), off
f = .stream~new(tmp"/VIACL.clp"); do l over .array~of("PGM", "CALL COUNT", "CALL COUNT", "ENDPGM"); f~lineOut("             "l); end; f~close; ignore = s~attach(a, tmp"/VIACL.clp", "SHOP")
say "storage"
call says "CALL COUNT", "11AB2/3"; call says "CALL COUNT", "12ABB4/6"; call says "CALL VIAONE", "13ABBB6/9", "another caller, the same storage"; call says "CALL VIATWO", "14ABBBB8/12", "and a third"; call says "CALL VIACL", "15ABBBBB10/15 16ABBBBBB12/18", "a CL program, twice"; call says "CALL COUNT", "17ABBBBBBB14/21", "and called directly again"
.local~j = b; call says "CALL COUNT", "11AB2/3", "another job has its own"; .local~j = a; call says "CALL COUNT", "18ABBBBBBB16/24"
do want over .array~of(1, 2, 3, 1, 2); call says "CALL TILL3", want, "LR on begins anew"; end
call shows "DSPJOB", "SHOP/COUNT keeps its storage"; call ok "RCLRSC"; call says "CALL COUNT", "11AB2/3", "after RCLRSC"; call says "CALL COUNT", "12ABB4/6"; call made "COUNT", count, off; call says "CALL COUNT", "11AB2/3", "a program that is made again begins anew"
say "an open file"
call made "NEXTREC", .array~of("     FSTOCK     IF   E             DISK", rpg("READ", "STOCK", 90), rpg("IF", "*IN90"), say("'end'"), on, rpg("ELSE", ""), say("ITEM"), rpg("ENDIF", "")), off
call check "the first", said("CALL NEXTREC") == word(items(), 1)
call shows "WRKOBJLCK STOCK *FILE", "*SHRRD"; call refuses "DLTF STOCK", "CPF3202", "the job's own open file"; .local~j = b; call refuses "DLTF STOCK", "CPF3202", "nor another job"; .local~j = a
order = items(); call check "it reads on from call to call", word(order, 2) == said("CALL NEXTREC"), order
ignore = b~do("RUNSQL SQL('UPDATE STOCK SET ONHAND = 5 WHERE ITEM = ''"word(order, 3)"''')"); call check "a record that another job changed keeps its place", word(order, 3) == said("CALL NEXTREC"), order
ignore = b~do("RUNSQL SQL('DELETE FROM STOCK WHERE ITEM = ''"word(order, 1)"''')"); call check "one before it goes: the place stays", word(order, 4) == said("CALL NEXTREC"), order; call says "CALL NEXTREC", "end"; call check "LR closed it", s~locks~of(stock())~items = 0; call says "CALL NEXTREC", word(order, 2), "and it begins anew"
call ok "RCLRSC"; call check "RCLRSC closes", s~locks~of(stock())~items = 0; call says "CALL NEXTREC", word(order, 2)
call ok "CRTLIB OTHER"; call ok "CRTDUPOBJ STOCK SHOP *FILE OTHER"; call ok "ADDLIBLE OTHER"; call ok "CHGCURLIB OTHER"; call says "CALL SHOP/NEXTREC", word(order, 3), "an open file stays the one it is, with another library list"; call ok "RCLRSC"; call ok "CHGCURLIB SHOP"; call ok "RMVLIBLE OTHER"
call made "UPONE", .array~of("     FSTOCK     UF   E             DISK", "     D N               S              3P 0", rpg("EVAL", "N = N + 1"), rpg("IF", "N = 2"), rpg("EVAL", "ONHAND = 99"), rpg("UPDATE", "STOCKR"), rpg("ELSE", ""), rpg("READ", "STOCK", 90), rpg("ENDIF", "")), off
call ok "CALL UPONE"; .local~j = b; call refuses "RUNSQL SQL('UPDATE STOCK SET ONHAND = 1')", "CPF5027", "the record that it read stays locked between two calls"; .local~j = a; call ok "CALL UPONE"; call check "the second call updates what the first one read", pos("|99|", value()) > 0, value(); .local~j = b; call ok "RUNSQL SQL('UPDATE STOCK SET ONHAND = 1')"; .local~j = a; call ok "RCLRSC"
say "printing, errors, ends"
call made "LINES", .array~of("     FQSYSPRT   O    F  132        PRINTER", "     D N               S              3P 0", rpg("EVAL", "N = N + 1"), rpg("EXCEPT", "ONE"), rpg("IF", "N = 3"), on, rpg("ENDIF", "")), off, .array~of("     OQSYSPRT   E            ONE            1", "     O                       N             Z     10")
q = s~library("QGPL")~find("QPRINT", "*OUTQ"); n = q~files~items; call ok "CALL LINES"; call ok "CALL LINES"; call check "one spooled file, open", q~files~items = n + 1 & q~files~lastItem~status == "OPN", q~files~items n; call ok "CALL LINES"; call check "  with all lines, and closed with LR", q~files~items = n + 1 & q~files~lastItem~status == "RDY" & q~files~lastItem~lines~toString~space~translate(" ", "0A"x)~space == "1 2 3", q~files~lastItem~lines~toString; call ok "CALL LINES"; call check "then a new one", q~files~items = n + 2; call ok "RCLRSC"; call check "RCLRSC closes it", q~files~lastItem~status == "RDY"
call made "FAILS", .array~of("     D N               S              5P 0", "     D Z               S              5P 0", rpg("EVAL", "N = N + 1"), say("%CHAR(N)"), rpg("CALL", "'COUNT'"), rpg("IF", "N = 2"), rpg("EVAL", "N = 1 / Z"), rpg("ENDIF", "")), off
call ok "RCLRSC"; call says "CALL FAILS", "1 11AB2/3"; o = a~do("CALL FAILS"); call check "it fails", \o~ok, o~text; call says "CALL FAILS", "1 13ABBB6/9", "it begins anew; the one that it had called goes on"
w = .As400Session~new(s, "DSP01"); ignore = w~send("USER=QSECOFR"); ignore = w~send("CMDLINE=CHGCURLIB SHOP"); call made "SCREEN", .array~of("     FCUSTMNT   CF   E             WORKSTN", "     D N               S              3P 0", rpg("EVAL", "N = N + 1"), rpg("EXFMT", "CUSTREC"), rpg("IF", "N = 2"), say("'two'"), rpg("ENDIF", "")), off
ignore = w~send("CMDLINE=CALL SCREEN"); call check "at its screen", w~state == "PROGRAM", w~text; ignore = w~send("ENTER"); call check "back", w~state == "COMMAND" & w~text~pos("two") = 0, w~text; ignore = w~send("CMDLINE=CALL SCREEN"); ignore = w~send("ENTER"); call check "a program with a display keeps its count", w~text~pos("two") > 0, w~text; h = w~job; w~hangUp; call check "the job ends: nothing is held", h~activations~items = 0 & s~locks~of(s~library("SHOP")~find("CUSTMNT", "*FILE"))~items = 0
call ok "RCLRSC"; call ok "CRTJRNRCV R1"; call ok "CRTJRN JRN R1"; call ok "STRJRNPF STOCK JRN"; call ok "STRCMTCTL *CHG"; v = value(); call ok "CALL UPONE"; call ok "CALL UPONE"; call ok "ROLLBACK"; call check "rollback while the file is open", value() == v, value(); call says "CALL NEXTREC", word(items(), 1), "and others read what is there"
s~powerDown; address system "rm -rf '"tmp"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

made: procedure; n = arg(1); f = .stream~new(.tmp"/"n".rpgle"); f~open("write replace"); shown = .false; do l over arg(2); do x over l~makeArray("0A"x); if \shown & x~substr(6, 1) \== "F" then do; f~lineOut("     D SHOWN           S             40A"); shown = .true; end; f~lineOut(x); end; end; f~lineOut(arg(3)); if arg(3)~word(2) == "RETURN" then f~lineOut(rpg("EVAL", "*INLR = *ON")); if arg(4, "E") then do l over arg(4); f~lineOut(l); end; f~close; t = .s~attach(.s~jobs[1], .tmp"/"n".rpgle", "SHOP")~toString; if t~pos("is created") = 0 then say "FAILED to make" t; return
rpg: procedure; l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(3, "E") then l = l~left(74) || arg(3); return l
say: procedure; return rpg("EVAL", "SHOWN =" arg(1)) || "0A"x || "     C     " || "SHOWN"~left(14) || "DSPLY"
said: procedure; o = .j~do(arg(1)); t = ""; do l over o~lines; t = t l~subWord(2); end; return t~space
says: procedure; g = said(arg(1)); call check "  " || arg(1) "says" arg(2) || copies(":" arg(3), arg(3, "E")), g == arg(2), g .j~log~lastItem~string; return
stock: procedure; return .s~library("SHOP")~find("STOCK", "*FILE")
items: procedure; t = ""; do r over stock()~rows; t = t r[2]; end; return t~strip
value: procedure; t = ""; do r over stock()~rows; t = t r~toString("L", "|"); end; return t~strip
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(700)~strip
  return
::requires "As400Session.cls"
