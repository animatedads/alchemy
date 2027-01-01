/* test_powerloss.rex - the current goes without PWRDWNSYS, and the system starts again from its disk; and a text that is longer than its column.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Found by Haiku 5.5 and Sonnet 5.6 at the screens, without the source; reported by Claude (Opus 5.6), lanes steel-cage and ringside (REQ-00017007, REQ-00017051).
 * The measure is the real machine: it starts again and says QABNORMSW 1; Db2 for i refuses a string that is too long with SQL0404. */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????")
say "the report itself: two starts on one folder, and nothing typed between"
s = .As400System~new(root, "ONE"); ignore = s~cluster; s~network~atHost = .false; s~network~put("QATOCIFC", .array~of("10.9.9.9", "TEST", "ETHLINE", "255.255.255.0", "*NO", "")); drop s
call start "the second start"; ignore = s~cluster; s~network~atHost = .false; call check "  the interface that was written is there", addresses() == "127.0.0.1 10.9.9.9", addresses()
call same "  the system says how it ended", s~value("QABNORMSW"), "1"; call check "  and its history says so", history()~pos("CPI091D") > 0, history()
say "a folder of an older version: the tables are there, and no objects of QUSRSYS"
drop s; call SysFileDelete root"/QUSRSYS.LIB/objects.txt"; call start "it starts"; ignore = s~cluster; s~network~atHost = .false; call check "  and takes up the table with its records", addresses() == "127.0.0.1 10.9.9.9", addresses()
say "what commands made is on the disk when they are done"
.local~j = s~newJob("J", "QSECOFR"); do c over .array~of("CRTLIB SHOP", "RUNSQL SQL('CREATE TABLE SHOP/STOCK (ITEM CHAR(10), QTY DEC(7,0))')", "RUNSQL SQL('INSERT INTO SHOP/STOCK VALUES(''BOLT'', 100)')", "CRTDTAARA SHOP/D *CHAR 3 ABC", "CHGDTAARA SHOP/D 'XYZ'", "CRTUSRPRF ANN", "CRTSRCPF SHOP/QCLSRC", "CRTPF SHOP/GONE RCDLEN(20)", "DLTF SHOP/GONE", "CRTPF SHOP/FLAT RCDLEN(20)", "CHGSYSVAL QDATFMT YMD"); call ok c; end
s~library("SHOP")~find("QCLSRC", "*FILE")~put("ONE", .array~of("PGM", "ENDPGM")); call ok "CRTCLPGM SHOP/ONE SRCFILE(SHOP/QCLSRC)"; call refuses "CHGSYSVAL QABNORMSW '0'", "CPF1030", "QABNORMSW is not for changing"
drop s; call start "the current goes, and comes again"; .local~j = s~newJob("J", "QSECOFR")
call shows "RUNSQL SQL('SELECT * FROM SHOP/STOCK')", "BOLT"; call shows "DSPDTAARA SHOP/D", "'XYZ'"; call check "the user", s~qsys~find("ANN", "*USRPRF") \== .nil; call check "the member and the program", s~library("SHOP")~find("QCLSRC", "*FILE")~member("ONE") \== .nil & s~library("SHOP")~find("ONE", "*PGM") \== .nil
call check "the file that was deleted stays deleted", s~library("SHOP")~find("GONE", "*FILE") == .nil; call same "the system value", s~value("QDATFMT"), "YMD"; call ok "CALL SHOP/ONE"; call ok "RUNSQL SQL('INSERT INTO SHOP/STOCK VALUES(''NUT'', 5)')"
say "a file without its table, as when the current goes in the middle of CRTPF"
drop s; address system "rm -rf '"root"/SHOP.LIB/db/tables/FLAT'"; call start "it starts"; .local~j = s~newJob("J", "QSECOFR"); call shows "RUNSQL SQL('SELECT * FROM SHOP/FLAT')", "0 records"; call check "  and the operator is told which file is empty", said()~pos("SHOP/FLAT") > 0, said(); call shows "RUNSQL SQL('SELECT * FROM SHOP/STOCK')", "NUT"
say "a table without its file, as before this version"
drop s; address system "cp -r '"root"/SHOP.LIB/db/tables/STOCK' '"root"/SHOP.LIB/db/tables/LEFT'"; call start "it starts"; .local~j = s~newJob("J", "QSECOFR"); call check "  there is no such file", s~library("SHOP")~find("LEFT", "*FILE") == .nil
say "a proper end"
s~powerDown; call check "the mark is gone", \SysIsFile(root"/running"); call start "the next start"; call same "  was normal", s~value("QABNORMSW"), "0"; call check "  and its history has no abnormal end", history()~pos("CPI091D") = 0, history(); .local~j = s~newJob("J", "QSECOFR")
say "a text that is longer than its column"
call ok "RUNSQL SQL('CREATE TABLE SHOP/P (NAME CHAR(5), WIDE VARCHAR(8), N DEC(3,0))')"; call ok "RUNSQL SQL('CREATE TABLE SHOP/W (NAME CHAR(20))')"; call ok "RUNSQL SQL('INSERT INTO SHOP/W VALUES(''ELEVENCHARS'')')"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''SIXSIX'', ''A'', 1)')", "SQL0404", "CHAR(5) with six"; call ok "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''FIVE5'', ''EIGHT888'', 1)')"; call ok "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''AB      '', ''X         '', 2)')"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''OK'', ''NINE99999'', 3)')", "SQL0404", "VARCHAR(8) with nine"; call refuses "RUNSQL SQL('INSERT INTO SHOP/P (N, NAME) VALUES(4, ''SIXSIX'')')", "SQL0404", "columns in another order"; call ok "RUNSQL SQL('INSERT INTO SHOP/P (N, NAME, WIDE) VALUES(4, ''IT''''S'', ''Y'')')"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''A'', ''B'', 5), (''TOOLONG'', ''B'', 6)')", "SQL0404", "the second of two rows"; call rows "SELECT N FROM SHOP/P", "1 2 4", "  and the first is not there either"
call refuses "RUNSQL SQL('UPDATE SHOP/P SET NAME = ''LONGER'' WHERE N = 1')", "SQL0404", "UPDATE"; call ok "RUNSQL SQL('UPDATE SHOP/P SET N = 7, NAME = ''SHORT'' WHERE N = 1')"; call rows "SELECT NAME FROM SHOP/P WHERE N = 7", "SHORT"
say "a text that is computed: the database computes it (nosqlserver from v0.94-dev14; until v0.1-dev57 this was refused here)"
call ok "RUNSQL SQL('UPDATE SHOP/P SET WIDE = WIDE || ''ES'' WHERE N = 4')"; call rows "SELECT WIDE FROM SHOP/P WHERE N = 4", "YES", "  put together, in a file without a key"
call ok "RUNSQL SQL('UPDATE SHOP/P SET NAME = WIDE WHERE N = 4')"; call rows "SELECT NAME FROM SHOP/P WHERE N = 4", "YES", "  from another column"
call refuses "RUNSQL SQL('UPDATE SHOP/P SET NAME = WIDE || WIDE WHERE N = 4')", "SQL0404", "what is computed is measured too: six in CHAR(5)"; call rows "SELECT NAME FROM SHOP/P WHERE N = 4", "YES", "  nothing of it stays"
call ok "RUNSQL SQL('INSERT INTO SHOP/P VALUES(UPPER(''abc''), ''A'' || ''B'', 5)')"; call rows "SELECT NAME, WIDE FROM SHOP/P WHERE N = 5", "ABC AB", "  a function, and texts joined"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(USER, ''A'', 8)')", "SQL0404", "USER is the user of the job: QSECOFR has seven letters"; call rows "SELECT N FROM SHOP/P", "7 2 4 5", "  nothing of it stays"
call ok "RUNSQL SQL('INSERT INTO SHOP/W VALUES(USER)')"; call shows "RUNSQL SQL('SELECT NAME FROM SHOP/W')", "QSECOFR"; ann = s~newJob("A", "ANN"); o = ann~do("RUNSQL SQL('INSERT INTO SHOP/W VALUES(CURRENT USER)')"); call check "another job, another user", o~ok, o~text; call shows "RUNSQL SQL('SELECT NAME FROM SHOP/W')", "ANN"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(NOPE(''x''), ''A'', 9)')", "SQL9010", "what the database cannot compute is refused, not kept"; call rows "SELECT N FROM SHOP/P", "7 2 4 5", "  nothing of it stays"
say "since nosqlserver v0.94-dev15: INSERT from SELECT, any expression in SELECT, rows that change places"
call ok "RUNSQL SQL('CREATE TABLE SHOP/P2 (NAME CHAR(5), WIDE VARCHAR(8), N DEC(3,0))')"; call ok "RUNSQL SQL('INSERT INTO SHOP/P2 SELECT * FROM SHOP/P WHERE N < 6')"; call rows "SELECT N FROM SHOP/P2", "2 4 5", "  INSERT from SELECT"
call ok "RUNSQL SQL('INSERT INTO SHOP/P2 (N, NAME, WIDE) SELECT N + 100, LEFT(NAME, 2), UPPER(WIDE) FROM SHOP/P WHERE N = 5')"; call rows "SELECT NAME, WIDE FROM SHOP/P2 WHERE N = 105", "AB AB", "  with expressions"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P2 (NAME, WIDE, N) SELECT WIDE || WIDE, WIDE, N FROM SHOP/P WHERE N = 4')", "SQL0404", "a row of the SELECT that is too long"; call rows "SELECT N FROM SHOP/P2", "2 4 5 105", "  nothing of it stays"
call shows "RUNSQL SQL('SELECT NAME || WIDE FROM SHOP/P2 WHERE N = 4')", "YES  YES"; call shows "RUNSQL SQL('SELECT N + 1 FROM SHOP/P2 WHERE N = 105')", "106"
call ok "RUNSQL SQL('UPDATE SHOP/P2 SET NAME = WIDE, WIDE = NAME WHERE N = 105')"; call rows "SELECT NAME, WIDE FROM SHOP/P2 WHERE N = 105", "AB AB", "  two columns change places"; call ok "RUNSQL SQL('UPDATE SHOP/P2 SET N = N + 1')"; call rows "SELECT N FROM SHOP/P2", "3 5 6 106", "  every row once"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(NULL, ''A'', 5)')", "SQL0407", "no value, where one must be"; call ok "RUNSQL SQL('CREATE TABLE SHOP/K (ID DEC(3,0) NOT NULL PRIMARY KEY)')"; call ok "RUNSQL SQL('INSERT INTO SHOP/K VALUES(1)')"; call refuses "RUNSQL SQL('INSERT INTO SHOP/K VALUES(1)')", "SQL0803", "the same key twice"; call ok "RUNSQL SQL('UPDATE SHOP/P SET N = 6, WIDE = ''a,(b)=c'' WHERE N = 5')"; call rows "SELECT N FROM SHOP/P", "7 2 4 6"
call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''A'', ''B'', ''MANY'')')", "SQL0408", "a word for a number"; call refuses "RUNSQL SQL('INSERT INTO SHOP/P VALUES(''A'')')", "SQL0117", "too few values"
x = .As400SqlSession~new(s~newJob("ODBC", "QSECOFR")); signal on syntax name refused; r = x~execute("INSERT INTO SHOP/P VALUES(?, ?, ?)", .array~of("TOOLONG", "B", 8)); call check "a program outside is refused too", .false; signal done
refused: call same "a program outside is refused too", as400Caught(condition("O"))~id, "SQL0404"
done: signal off syntax; call time "R"; do i = 1 to 60; ignore = .j~do("RUNSQL SQL('INSERT INTO SHOP/W VALUES(''ROW" i"'')')"); end; t = time("E"); call check "60 rows in" t~format(, 1) "seconds", t < 30, t
say "CHAR is CHAR since v0.1-dev60: n characters, filled with blanks, as on a real machine"
call ok "RUNSQL SQL('CREATE TABLE SHOP/CH (C CHAR(5), V VARCHAR(5), N DEC(3,0))')"; call ok "RUNSQL SQL('INSERT INTO SHOP/CH VALUES(''AB'', ''AB'', 1)')"
call shows "RUNSQL SQL('SELECT C || ''X'' FROM SHOP/CH')", "AB   X"; call shows "RUNSQL SQL('SELECT V || ''X'' FROM SHOP/CH')", "ABX"; call rows "SELECT LENGTH(C), LENGTH(V) FROM SHOP/CH", "5 2", "  LENGTH of CHAR(5) is 5, of VARCHAR what is in it"
call rows "SELECT N FROM SHOP/CH WHERE C = ''AB''", "1", "  found without the blanks"; call rows "SELECT N FROM SHOP/CH WHERE C = V", "1", "  CHAR and VARCHAR compare"
call ok "RUNSQL SQL('UPDATE SHOP/CH SET V = TRIM(C) || ''!'' ')"; call rows "SELECT V FROM SHOP/CH", "AB!"; call refuses "RUNSQL SQL('UPDATE SHOP/CH SET V = C || ''!'' ')", "SQL0404", "the blanks of a CHAR count when it is put into another column"
call check "a program reads the field without the filling, as before", s~library("SHOP")~find("CH", "*FILE")~rows[1][1] == "AB", s~library("SHOP")~find("CH", "*FILE")~rows[1][1]
call check "the DDS of the table says VARLEN for the VARCHAR", s~library("SHOP")~find("CH", "*FILE")~dds~makeString("L", "|")~pos("VARLEN") > 0, s~library("SHOP")~find("CH", "*FILE")~dds~makeString("L", "|")
say "as Db2 since v0.1-dev61 (nosqlserver v0.94-dev17): a VARCHAR compares without the blanks at its end, a number must fit its field, VALUES"
call ok "RUNSQL SQL('CREATE TABLE SHOP/VV (V VARCHAR(8), W VARCHAR(8), N DEC(3,0), AMT DEC(5,2))')"; call ok "RUNSQL SQL('INSERT INTO SHOP/VV VALUES(''AB  '', ''AB'', 1, 1.5)')"; call ok "RUNSQL SQL('INSERT INTO SHOP/VV VALUES(''CD'', ''XY'', 2, 1.239)')"
call rows "SELECT N FROM SHOP/VV WHERE V = ''AB''", "1", "  AB finds AB with two blanks in a VARCHAR"; call rows "SELECT N FROM SHOP/VV WHERE V = W", "1", "  and two VARCHAR compare so"; call rows "SELECT LENGTH(V) FROM SHOP/VV WHERE N = 1", "4", "  the blanks are kept"
call rows "SELECT A.N, B.N FROM SHOP/VV A JOIN SHOP/VV B ON A.V = B.W", "1 1", "  a join takes them as one key"
call rows "SELECT AMT FROM SHOP/VV WHERE N = 2", "1.23", "  digits beyond the decimal positions are cut"; call rows "SELECT AMT FROM SHOP/VV WHERE N = 1", "1.50", "  1.5 in DEC(5,2) is shown as 1.50"
call refuses "RUNSQL SQL('INSERT INTO SHOP/VV VALUES(''E'', ''F'', 3, 1000)')", "SQL0406", "1000 in DEC(5,2)"; call refuses "RUNSQL SQL('UPDATE SHOP/VV SET AMT = AMT * 1000')", "SQL0406", "a computed number that is too large"; call rows "SELECT COUNT(*) FROM SHOP/VV", "2", "  nothing was kept"
call rows "VALUES 1 + 2", "3", "  VALUES is a statement"; call rows "VALUES (USER, ''A'' || ''B'')", "QSECOFR AB", "  with a register in it"
call check "a program reads the number as before", s~library("SHOP")~find("VV", "*FILE")~rows[1][4] = 1.5, s~library("SHOP")~find("VV", "*FILE")~rows[1][4]
say "since v0.1-dev62 (nosqlserver v0.94-dev18): numbers of more than nine digits are exact"
call ok "RUNSQL SQL('CREATE TABLE SHOP/BIG (N DEC(3,0), AMT DEC(17,2), NAME CHAR(20))')"; call ok "RUNSQL SQL('INSERT INTO SHOP/BIG VALUES(1, 99999999.99, ''a LEFT JOIN b'')')"; call ok "RUNSQL SQL('INSERT INTO SHOP/BIG VALUES(2, 100000000000000.01, ''B'')')"
call rows "SELECT SUM(AMT) FROM SHOP/BIG WHERE N = 1", "99999999.99", "  SUM of 99999999.99 is 99999999.99 (it was 100000000)"; call rows "SELECT SUM(AMT) FROM SHOP/BIG", "100000100000000.00", "  SUM of both"
call rows "SELECT COUNT(*) FROM SHOP/BIG WHERE AMT = 100000000000000.02", "0", "  .01 is not .02 (it was)"; call rows "SELECT N FROM SHOP/BIG WHERE AMT > 100000000000000", "2", "  and the larger is found"
call rows "SELECT N FROM SHOP/BIG WHERE NAME = ''a LEFT JOIN b''", "1", "  SQL words inside a text are a text"; call rows "SELECT NAME FROM SHOP/BIG WHERE N = (SELECT MAX(N) FROM SHOP/BIG)", "B", "  a subquery for one value in WHERE"
say "since v0.1-dev82 (nosqlserver v0.94-dev20): the order of arithmetic in SELECT and SET"
call ok "RUNSQL SQL('CREATE TABLE SHOP/ARITH (C INTEGER, R INTEGER)')"; call ok "RUNSQL SQL('INSERT INTO SHOP/ARITH VALUES (3, 10 - 3 - 1)')"; call rows "SELECT R FROM SHOP/ARITH", "6", "VALUES"; call rows "SELECT 2 * C + 1 AS X FROM SHOP/ARITH", "7", "SELECT"; call ok "RUNSQL SQL('UPDATE SHOP/ARITH SET R = 10 - C - 1')"; call rows "SELECT R FROM SHOP/ARITH", "6", "SET"
say "since v0.1-dev63 (nosqlserver v0.94-dev19): arithmetic in WHERE"
call rows "SELECT N FROM SHOP/BIG WHERE N * 2 = 4", "2", "  WHERE N * 2 = 4 (it was refused: Unsupported predicate operator)"; call rows "SELECT N FROM SHOP/BIG WHERE AMT - 99999999 < 1 AND N + 1 > 1", "1", "  a difference and a sum"
call ok "RUNSQL SQL('UPDATE SHOP/BIG SET NAME = ''TWICE'' WHERE (N + 1) * 2 = 6')"; call rows "SELECT NAME FROM SHOP/BIG WHERE N = 2", "TWICE", "  and in the WHERE of UPDATE"
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
start: signal on syntax name notStarted; .local~s = .As400System~new(root, "ONE"); s = .s; call check arg(1), .true; return
notStarted: c = condition("O"); call check arg(1), .false, as400Caught(c)~string; exit 1
addresses: t = ""; do r over .s~network~interfaces; t = t r[1]; end; return t~strip
history: t = ""; do l over .s~history; t = t || l || "0A"x; end; return t
said: t = ""; do m over .s~operatorQueue~messages; t = t || m~string || "0A"x; end; return t
rows: o = .j~do("RUNSQL SQL('"arg(1)"')"); w = o~text~makeArray("0A"x); x = ""; do i = 2 to w~items - 1; x = x w[i]; end; n = arg(1); if arg(3, "E") then n = arg(3); call check n, x~space == arg(2), "line" sigl":" x~space; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
refuses: o = .j~do(arg(1)); id = "ran"; if \o~ok then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
same: call check arg(1), arg(2) == arg(3), "line" sigl":" arg(2); return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~string~left(600)
  return
::requires "As400System.cls"
::requires "As400Wire.cls"
::requires "As400Services.cls"
