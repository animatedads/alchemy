/* test_dds.rex - the DDS referee, references, logical files, level checks.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
say "the referee: one fault each, on the right line and position"
good = .array~of("     A                                      UNIQUE", "     A          R CUSTR                     TEXT('It''s (one)')", "     A            CUST           6S 0", "     A            NAME          20A         COLHDG('Customer' 'name') ALIAS(+", "     A                                      CUSTOMER_NAME)", "     A            BAL            9P 2       EDTCDE(J)", "     A          K CUST")
call fault good, 0, "", 0, "a right source"
call fault change(good, 3, "     A            CUST           6S 0"~overlay(" ", 6)), 0, "", 0, "a blank form type is right"
call fault change(good, 3, "    A             CUST           6S 0"), 3, "too far to the left", 5, "one column to the left"
call fault change(good, 3, "      A            CUST           6S 0"), 3, "1 position too far to the right", 7, "one column to the right"
call fault change(good, 3, "     A             CUST          6S 0"), 3, "it begins in 19", 20, "a name one column late"
call fault change(good, 3, "     A            CUST          6 S 0"), 3, "it ends in 34", 30, "a length one column early"
call fault change(good, 3, "     A            CUST           6X 0"), 3, "which is no data type", 35, "an unknown type"
call fault change(good, 3, "     A            CUST           6S 7"), 3, "more decimal positions than digits", 36, "decimals"
call fault change(good, 3, "     A            CUST          40S 0"), 3, "31 at most", 30, "too many digits"
call fault change(good, 3, "     A            CUST           6S 0  5  2"), 3, "place on a screen", 40, "a place in a physical file"
call fault change(good, 3, "     A  31        CUST           6S 0"), 3, "conditions of display files", 9, "a condition"
call fault change(good, 3, "     A            CUST              0"), 3, "has no length", 30, "no length"
call fault change(change(good, 5, "     A*"), 4, "     A            NAME          20A         VARCHAR(20)"), 4, "no DDS keyword VARCHAR", 45, "an invented keyword"
call fault change(change(good, 5, "     A*"), 4, "     A            NAME          20A         COLHDR('x')"), 4, "mean COLHDG", 45, "nearly a keyword"
call fault change(change(good, 5, "     A*"), 4, "     A            NAME          20A         DSPATR(HI)"), 4, "one of display files", 45, "a keyword of another kind of file"
call fault change(change(good, 5, "     A*"), 4, "     A            NAME          20A         UNIQUE"), 4, "belongs to the file level, before", 45, "a keyword in the wrong place"
call fault change(change(good, 5, "     A*"), 4, "     A            NAME          20A         FLTPCN(*SINGLE)"), 4, "is right, and is not modelled", 45, "a right one that is not here"
call fault change(change(good, 5, "     A*"), 4, "     A            NAME          20A         TEXT('open"), 4, "open bracket or quote", 45, "a quote that is not closed"
call fault change(good, 6, "     A            CUST           9P 2"), 6, "two fields CUST", 19, "a field twice"
call fault change(good, 7, "     A          K CUSTNO"), 7, "no field of the record format", 19, "a key that is no field"
call fault change(good, 7, "     A          X CUST"), 7, "or blank", 17, "position 17"
call fault change(good, 7, "// a comment"), 7, "no comment of DDS", 1, "a comment of another language"
call fault change(good, 2, "     A* gone"), 3, "stands before the record format", 17, "no record format"
bad3 = change(change(change(good, 5, "     A*"), 3, "     A            cust           6S 0"), 4, "     A            NAME          20A         FOO"); r = .As400DdsReferee~new("P", bad3)
call check "all faults in one pass", r~errors~makeArray("0A"x)~items = 2, r~errors

say "references"
root = SysTempFileName("/tmp/as400-test-??????"); src = root".src"; call SysMkDir src; s = .As400System~new(root); j = s~newJob("D", "QSECOFR"); .local~j = j
call put "FIELDS.pf", .array~of("     A          R FLDR", "     A            NUM            6S 0", "     A            TEXT20        20A", "     A            MONEY          9P 2")
o = attach("SHOP"); call ok "CHGCURLIB SHOP"; call ok "ADDLIBLE SHOP"
call put "CUST.pf", .array~of("     A                                      REF(FIELDS)", "     A          R CUSTR", "     A            CUST      R               REFFLD(NUM)", "     A            NAME      R               REFFLD(TEXT20)", "     A            CITY      R   -5          REFFLD(NAME *SRC)", "     A            BAL       R               REFFLD(MONEY SHOP/FIELDS)", "     A          K CUST")
call put "CUSTGLA.lf", .array~of("     A          R CUSTR                     PFILE(CUST)", "     A          K NAME", "     A          S CITY                      COMP(EQ 'Glasgow')")
call put "OWING.lf", .array~of("     A          R OWER                      PFILE(SHOP/CUST)", "     A            NAME", "     A            BAL", "     A            CITY", "     A          K NAME", "     A          O CITY                      VALUES('Perth' 'Oban')", "     A          S BAL                       COMP(GT 0)", "     A            NAME                      COMP(NE 'Eve')", "     A          O                           ALL")
call put "BADLF.lf", .array~of("     A          R CUSTR                     PFILE(CUST)", "     A          K NAME", "     A          S CITY                      COMP(EQ 5)")
o = attach("SHOP")
call check "a field reference file, relative length, *SRC, a file in REFFLD", shown("DSPFFD CUST")~space(0)~pos("CITYA15") > 0 & shown("DSPFFD CUST")~space(0)~pos("BALP92") > 0 & shown("DSPFFD CUST")~space(0)~pos("NAMEA20") > 0, shown("DSPFFD CUST") o
call check "characters against a number: refused with its line", o~pos("SHOP/BADLF is NOT created") > 0 & o~pos("Line 3") > 0, o
say "logical files"
call ok "RUNSQL SQL('INSERT INTO CUST VALUES (1, ''Tom'', ''Glasgow'', 5), (2, ''Ann'', ''Glasgow'', -1), (3, ''Eve'', ''Leeds'', 9), (4, ''Bob'', ''Perth'', 7), (5, ''Zoe'', ''Leeds'', 2)')"
call check "select", names("CUSTGLA") == "Ann Tom", names("CUSTGLA")
call check "omit, select with AND, ALL, fewer fields", names("OWING") == "Tom Zoe", names("OWING")
say "a program through a logical file"
call put "RAISE.rpgle", .array~of("     FCUSTGLA   UF   E           K DISK", rpg("READ", "CUSTGLA", 90), rpg("DOW", "NOT *IN90"), rpg("DSPLY", "NAME"), rpg("EVAL", "BAL = BAL + 100"), rpg("UPDATE", "CUSTR"), rpg("READ", "CUSTGLA", 90), rpg("ENDDO"), rpg("EVAL", "*INLR = *ON"))
call put "ENTER.rpgle", .array~of("     FOWING     O    E             DISK", rpg("EVAL", "NAME = 'Una'"), rpg("EVAL", "BAL = 3.5"), rpg("WRITE", "OWER"), rpg("EVAL", "*INLR = *ON"))
call put "BOTH.rpgle", .array~of("     FCUST      UF   E             DISK", "     FOWING     IF   E             DISK", rpg("EVAL", "*INLR = *ON"))
o = attach("SHOP"); t = shown("CALL RAISE")
call check "it reads in the order of the logical file's key", t~pos("Ann") > 0 & t~pos("Ann") < t~pos("Tom"), t
f = j~locate("CUST", "*FILE"); call check "and changes only its records, in the physical file", balances(f) == "105.00 99.00 9.00 7.00 2.00", balances(f)
call ok "CALL ENTER"; call check "a record written through fewer fields: the others are blank or 0", f~rows[6]~makeString("L", "|") == "0|Una||3.50", f~rows[6]~makeString("L", "|")
call refuses "CALL BOTH", "ALC0012", "two ways to the same records with writing are refused, not guessed"
call refuses "DLTF CUST", "ALC0010", "a physical file under a logical file stays"; call refuses "RNMOBJ CUST *FILE CUST2", "ALC0010", "and keeps its name"; call check "  with its records", f~rows~items = 6
o = .j~do("RUNSQL SQL('SELECT NAME FROM OWING ORDER BY NAME')"); call check "SQL over a logical file, with its omit (since v0.1-dev89)", o~ok & o~text~pos("Tom") > 0 & o~text~pos("Zoe") > 0, o~text
say "another job changes a record while the program has it"
r = .As400Run~new(j, j~locate("RAISE", "*PGM"), .array~new); call ok "RUNSQL SQL('DELETE FROM CUST WHERE CUST = 1')"
call check "nothing is overwritten: the program's job is told", late(r) == "ALC0011" & balances(f) == "99.00 9.00 7.00 2.00 3.50", balances(f)
r = .As400Run~new(j, j~locate("RAISE", "*PGM"), .array~new); call ok "RUNSQL SQL('UPDATE CUST SET BAL = 8 WHERE CUST = 4')"; x = r~go
call check "a change to a different record stays, and both are there", balances(f) == "199.00 9.00 8.00 2.00 3.50", balances(f)
say "level check"
was = level("CUST"); call check "13 hexadecimal digits, and a program keeps them", was~length = 13 & was~datatype("X") & shown("DSPPGMREF RAISE")~pos("CUSTGLA") > 0, was
call ok "DLTF CUSTGLA"; call ok "DLTF OWING"; call ok "DLTF CUST"
call put "CUST.pf", .array~of("     A          R CUSTR                     TEXT('other words')", "     A            CUST           6S 0       COLHDG('No')", "     A            NAME          20A", "     A            CITY          15A", "     A            BAL            9P 2"); o = attach("SHOP")
call check "texts and keys do not change the identifier", level("CUST") == was, level("CUST") was
call ok "CALL RAISE"; call ok "DLTF CUSTGLA"; call ok "DLTF OWING"; call ok "DLTF CUST"
call put "CUST.pf", .array~of("     A          R CUSTR", "     A            CUST           6S 0", "     A            NAME          20A", "     A            CITY          15A", "     A            BAL            9P 2", "     A            PHONE         12A"); call SysFileDelete src"/RAISE.rpgle"; o = attach("SHOP")
call check "a new field does", level("CUST") \== was; call refuses "CALL RAISE", "CPF4131", "the program was not compiled again"
call ok "CHGPF CUSTGLA LVLCHK(*NO)"; call ok "CALL RAISE"; call ok "CHGPF CUSTGLA LVLCHK(*YES)"; call refuses "CALL RAISE", "CPF4131", "the check is on again"
call ok "OVRDBF CUSTGLA CUSTGLA LVLCHK(*NO)"; call ok "CALL RAISE"; call ok "DLTOVR CUSTGLA"
s~powerDown; s = .As400System~new(root); j = s~newJob("D", "QSECOFR"); .local~j = j; call ok "CHGCURLIB SHOP"
call refuses "CALL RAISE", "CPF4131", "over a power down"; call ok "RUNSQL SQL('INSERT INTO CUST VALUES (1, ''Tom'', ''Glasgow'', 5, '''')')"; call check "  the logical file too", names("CUSTGLA") == "Tom", names("CUSTGLA")
say "what stands in quotes is kept as it is"
call ok "RUNSQL SQL('CREATE TABLE BLANKS (K INTEGER, V VARCHAR(40))')"; f = s~library("SHOP")~find("BLANKS", "*FILE"); values = .array~of("a  b", "a" || "09"x || "b", "  c", "it's   so", 'say "x   y"  z', "'  '", "a;  b;", '"', "x FETCH FIRST 5 ROWS ONLY", "x OPTIMIZE FOR 2 ROWS now OFFSET 3", "x")
do i = 1 to values~items; ignore = s~library("SHOP")~database~run("INSERT   INTO BLANKS   VALUES (" || i || ",   '" || values[i]~changeStr("'", "''") || "');"); end
r = s~library("SHOP")~database~run("SELECT V FROM BLANKS   ORDER BY K")~rows; do i = 1 to values~items; call check "  ["values[i]"]", r[i]["V"] == values[i], r[i]["V"]; end
s~library("SHOP")~database~commit(.array~of("UPDATE BLANKS SET V = 'u   v' WHERE K = 1", "UPDATE BLANKS SET V = 'w  x' WHERE K = 2")); r = s~library("SHOP")~database~run("SELECT K FROM BLANKS WHERE V = 'u   v' OR V = 'w  x'")~rows; call check "  in a transaction and in a condition, too", r~items = 2, r~items
call ok "CRTDTAQ X"; s~powerDown; address system "rm -rf '"root"' '"src"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0

fault: procedure; r = .As400DdsReferee~new("P", arg(1)); most = 1; if arg(6, "E") then most = arg(6)
  if arg(2) = 0 then do; call check "  " || arg(5), r~problems~items = 0, r~errors; return; end
  p = .nil; if r~problems~items > 0 then p = r~problems[1]
  if p == .nil then call check "  " || arg(5), .false, "nothing was found"
  else call check "  " || arg(5), p~line = arg(2) & p~position = arg(4) & p~text~pos(arg(3)) > 0 & r~problems~items <= most, r~errors
  return
change: procedure; use arg a, n, l; b = a~section(1); b[n] = l; return b
attach: procedure expose s src; return s~attach(.j, src, arg(1))~makeString("L", "0A"x)
shown: procedure; o = .j~do(arg(1)); return o~text
names: procedure; f = .j~locate(arg(1), "*FILE"); i = 0; k = 0; do x over f~definition~fields; i += 1; if x~name == "NAME" then k = i; end; t = ""; do r over f~rows; t = t r[k]; end; return t~strip
balances: procedure; use arg f; t = ""; do r over f~rows; t = t r[4]~trunc(2); end; return t~strip
level: procedure; parse value .j~locate(arg(1), "*FILE")~levels with "=" l; return l
late: procedure; use arg r; signal on syntax name l1; x = r~go; return "none"; l1: return as400Caught(condition("O"))~id
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" arg(3), m == arg(2), c "->" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
put: procedure expose src; t = .stream~new(src"/"arg(1)); t~open("write replace"); do l over arg(2); t~lineOut(l); end; t~close; return
rpg: procedure
  l = "     C"~left(25) || arg(1)~left(10) || arg(2); if arg(1) == "DSPLY" then l = "     C     "~left(11) || arg(2)~left(14) || "DSPLY"
  if arg(3, "E") then l = l~left(74) || arg(3)
  return l
::requires "As400System.cls"
