/* test_dates.rex - DATE, TIME and TIMESTAMP columns, and the limits of INTEGER and SMALLINT (v0.1-dev96).  Measure: IBM's SQL reference and the DDS reference.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "CRTSRCPF QDDSSRC", "CRTSRCPF QRPGLESRC"); call ok c; end
say "by SQL"
call sql "CREATE TABLE T (K INTEGER NOT NULL, D DATE, T TIME, Z TIMESTAMP, S SMALLINT, PRIMARY KEY (K))"; call sql "INSERT INTO T VALUES (1, '2027-01-31', '08.30.00', '2027-01-31-08.30.00', 32767), (2, '02/01/2027', '1:05 PM', '2027-02-01 13:05:07.5', -32768)"; call sql "INSERT INTO T (K, D) VALUES (2147483647, '31.12.2026')"
call same "each form becomes the one of the file", all("T"), "1|2027-01-31|08:30:00|2027-01-31-08.30.00.000000|32767/2|2027-02-01|13:05:00|2027-02-01-13.05.07.500000|-32768/2147483647|2026-12-31|-|-|-"
call no "INSERT INTO T (K, D) VALUES (9, '2027-02-30')", "SQL0181"; call no "INSERT INTO T (K, D) VALUES (9, 'x')", "SQL0180"; call no "INSERT INTO T (K, D) VALUES (9, 5)", "SQL0408"; call no "INSERT INTO T (K, T) VALUES (9, '25:00:00')", "SQL0181"
call no "INSERT INTO T (K) VALUES (2147483648)", "SQL0406"; call no "INSERT INTO T (K, S) VALUES (9, 32768)", "SQL0406"; call no "INSERT INTO T (K, S) VALUES (9, 'a')", "SQL0408"
call is "SELECT K FROM T WHERE D = '01/31/2027'", "1"; call is "SELECT K FROM T WHERE D BETWEEN '12/31/2026' AND '31.01.2027' ORDER BY K", "1;2147483647"; call is "SELECT K FROM T WHERE '2027-01-31' < D", "2"; call is "SELECT K FROM T WHERE D IN ('02/01/2027', '2020-01-01')", "2"; call is "SELECT K FROM T WHERE D NOT IN ('02/01/2027') ORDER BY K", "1;2147483647"
call is "SELECT K FROM T WHERE Z > '2027-01-31-08.00.00' ORDER BY K", "1;2"; call is "SELECT K FROM T WHERE T < '9:00 AM'", "1"; call is "SELECT D + 1 MONTH, YEAR(D), CHAR(D, USA) FROM T WHERE K = 1", "2027-02-28|2027|01/31/2027"; call is "SELECT MAX(D), COUNT(T) FROM T", "2027-02-01|2"; call is "SELECT K FROM T WHERE T IS NULL", "2147483647"
call no "SELECT K FROM T WHERE D = 'nonsense'", "SQL0180"
call sql "UPDATE T SET D = D + 1 MONTH, S = S - 1 WHERE K = 1"; call is "SELECT D, S FROM T WHERE K = 1", "2027-02-28|32766"; call no "UPDATE T SET S = S + 2 WHERE K = 1", "SQL0406"; call no "UPDATE T SET K = K + 1 WHERE K = 2147483647", "SQL0406"; call sql "UPDATE T SET D = '12/24/2027' WHERE D = '02/01/2027'"; call is "SELECT D, S FROM T ORDER BY K", "2027-02-28|32766;2027-12-24|-32768;2026-12-31|NULL"
call sql "CREATE TABLE B (D DATE NOT NULL DEFAULT '01/02/2027', K INTEGER)"; call sql "INSERT INTO B (K) VALUES (7)"; call sql "INSERT INTO B SELECT D, K FROM T WHERE K = 1"; call sql "INSERT INTO B (D) SELECT '03/04/2027' FROM T WHERE K = 1"; call same "DEFAULT, and INSERT with a query", all("B"), "2027-01-02|7/2027-02-28|1/2027-03-04|-"; call no "INSERT INTO B (D) SELECT 'x' FROM T", "SQL0180"
call sql "MERGE INTO B USING T ON B.K = T.K WHEN MATCHED THEN UPDATE SET D = '05/05/2027' WHEN NOT MATCHED THEN INSERT (D, K) VALUES ('06/06/2027', T.K)"; call is "SELECT D, K FROM B ORDER BY K", "2027-05-05|1;2027-06-06|2;2027-01-02|7;2027-06-06|2147483647;2027-03-04|NULL"
call is "SELECT D, COUNT(*) FROM B GROUP BY D HAVING COUNT(*) > 1", "2027-06-06|2"; call is "SELECT Q.D FROM (SELECT D FROM B WHERE D > '05/05/2027') Q WHERE Q.D = '06/06/2027'", "2027-06-06;2027-06-06"; call is "SELECT T.K FROM T JOIN B ON T.D < B.D WHERE B.D = '01/02/2027'", "2147483647"
say "two files, one name"
call sql "CREATE TABLE E (D CHAR(10), K INTEGER)"; call sql "INSERT INTO E VALUES ('05/05/2027', 1)"; call is "SELECT E.D, B.D FROM E, B WHERE B.D = '05/05/2027' AND E.D = '05/05/2027'", "05/05/2027|2027-05-05"; call is "SELECT X.K FROM E X JOIN B AS Y ON X.K = Y.K WHERE Y.D = '05/05/2027'", "1"; call no "SELECT K FROM E WHERE EXISTS (SELECT 1 FROM B WHERE D = '05/05/2027')", "SQL0084"
say "ALTER TABLE, views, listings"
call sql "ALTER TABLE E ALTER COLUMN D SET DATA TYPE DATE"; call same "a text becomes a date", all("E"), "2027-05-05|1"; call sql "ALTER TABLE E ADD COLUMN Q TIMESTAMP"; call sql "CREATE VIEW V AS SELECT D AS DD FROM B WHERE K = 1"; call is "SELECT DD FROM V WHERE DD = '05/05/2027'", "2027-05-05"
call is "SELECT COLUMN_NAME, DATA_TYPE, LENGTH FROM QSYS2.SYSCOLUMNS WHERE TABLE_NAME = 'E' ORDER BY ORDINAL_POSITION", "D|DATE|10;K|INTEGER|10;Q|TIMESTMP|26"; call ok "DSPFFD T"
say "DDS"
call put "QDDSSRC", "P", .array~of("     A          R PR", "     A            K              3S 0", "     A            DAY             L         ALWNULL", "     A            AT              T", "     A            STAMP           Z         ALWNULL", "     A          K K")
call ok "CRTPF P QDDSSRC"; call sql "INSERT INTO P VALUES (1, '01/31/2027', '8.30', NULL)"; call same "types L, T and Z", all("P"), "1|2027-01-31|08:30:00|-"; call is "SELECT K FROM P WHERE DAY = '31.01.2027'", "1"
call put "QDDSSRC", "BAD", .array~of("     A          R PR", "     A            DAY           10L"); call refuses "CRTPF BAD QDDSSRC", "stays blank"; call put "QDDSSRC", "REFS", .array~of("     A                                      REF(P)", "     A          R PR2", "     A            DAY       R"); call ok "CRTPF REFS QDDSSRC"; call sql "INSERT INTO REFS VALUES ('01/31/2027')"; call same "a field that refers to a date", all("REFS"), "2027-01-31"
say "a program sees characters"
call rpg "WRITES", "DCL-F P KEYED USAGE(*UPDATE:*OUTPUT);", "CHAIN 1 P;", "DSPLY DAY;", "DAY = '2027-03-01';", "UPDATE PR;", "K = 2;", "DAY = '2027-04-01';", "AT = '09:15:00';", "STAMP = '2027-04-01-09.15.00.000000';", "WRITE PR;"; call shows "CALL WRITES", "2027-01-31"; call same "and writes dates", all("P"), "1|2027-03-01|08:30:00|-/2|2027-04-01|09:15:00|2027-04-01-09.15.00.000000"
call rpg "WRONG", "DCL-F P KEYED USAGE(*UPDATE);", "CHAIN 1 P;", "DAY = 'tomorrow';", "UPDATE PR;"; o = .j~do("CALL WRONG"); call check "but nothing else", \o~ok, o~text; call is "SELECT DAY FROM P WHERE K = 1", "2027-03-01"
say "copies, journal, restart"
was = all("T"); do c over .array~of("CRTDUPOBJ T SHOP *FILE SHOP T2 *YES", "CPYF T T3 CRTFILE(*YES)", "CRTDUPOBJ T SHOP *FILE SHOP T4 *NO", "CPYF T T4 MBROPT(*ADD) FMTOPT(*MAP)"); call ok c; end; call same "CRTDUPOBJ", all("T2"), was; call same "CPYF", all("T3"), was; call same "CPYF with *MAP", all("T4"), was; call is "SELECT K FROM T3 WHERE D = '12/24/2027'", "2"
call ok "INZPFM REFS TOTRCDS(1)"; call ok "CRTSAVF SAVES"; call ok "SAVOBJ T SHOP OBJTYPE(*FILE) SAVF(SHOP/SAVES)"; call ok "DLTF T"; call ok "RSTOBJ T SHOP OBJTYPE(*FILE) SAVF(SHOP/SAVES)"; call same "saved and restored", all("T"), was; call is "SELECT K FROM T WHERE D = '12/24/2027'", "2"
do c over .array~of("CRTJRNRCV RCV", "CRTJRN JRN RCV", "STRJRNPF T JRN", "STRCMTCTL *CHG"); call ok c; end; call sql "UPDATE T SET D = '01/01/2030', K = K - 1 WHERE K > 2"; call ok "ROLLBACK"; call same "ROLLBACK", all("T"), was; call ok "ENDCMTCTL"
say "more than nine digits"
call sql "CREATE TABLE L (K INTEGER, D DECIMAL(15,2))"; call sql "INSERT INTO L VALUES (1, 1234567890123.45), (2, 1234567890123.46), (3, 1234567890123.45)"; call is "SELECT K, COUNT(*) OVER (PARTITION BY D) FROM L ORDER BY K", "1|2;2|1;3|2"; call is "SELECT D, LISTAGG(K, ',') FROM L GROUP BY D ORDER BY D", "1234567890123.45|1,3;1234567890123.46|2"
call sql "CREATE TABLE L2 (D DECIMAL(15,2), X CHAR(1), K INTEGER)"; call ok "CPYF L L2 MBROPT(*ADD) FMTOPT(*MAP)"; call is "SELECT K, D FROM L2 ORDER BY K", "1|1234567890123.45;2|1234567890123.46;3|1234567890123.45"
s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR"); call ok "CHGCURLIB SHOP"; call same "the next start", all("T"), was; call is "SELECT K FROM T WHERE D = '12/24/2027'", "2"; call no "INSERT INTO T (K, D) VALUES (9, '2027-02-30')", "SQL0181"; s~powerDown
address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
no: procedure; call refuses "RUNSQL SQL('"arg(1)~changeStr("'", "''")"')", arg(2); return
all: procedure; t = ""; do r over .s~library("SHOP")~find(arg(1), "*FILE")~rows; w = ""; do v over r; if as400IsNull(v) then w = w"|-"; else w = w"|"v~strip; end; t = t"/"w~substr(2); end; return t~substr(2)
sql: procedure; c = "RUNSQL SQL('"arg(1)~changeStr("'", "''")"')"; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
is: procedure; q = .As400SqlSession~new(.j); a = q~execute(arg(1)); w = .array~new; do r over a~rows; l = .array~new; do i = 1 to a~columns~items; v = r[i]; if v == .nil then v = "NULL"; if v~datatype("N") then v = v + 0; l~append(v~strip("T")); end; w~append(l~toString("L", "|")); end; call check arg(1), w~toString("L", ";") == arg(2), w~toString("L", ";"); return
put: procedure; use arg f, m, lines; .s~library("SHOP")~find(f, "*FILE")~put(m, lines); return
rpg: procedure; n = arg(1); l = .array~of("**FREE"); do i = 2 to arg(); l~append(arg(i)); end; l~append("*INLR = *ON;"); .s~library("SHOP")~find("QRPGLESRC", "*FILE")~put(n, l); call ok "CRTBNDRPG" n "SHOP/QRPGLESRC"; return
ok: procedure; o = .j~do(arg(1)); call check "  ok:" arg(1), o~ok, o~text; return
shows: procedure; o = .j~do(arg(1)); call check arg(1) "shows" arg(2), o~ok & o~text~pos(arg(2)) > 0, o~text; return
refuses: procedure; o = .j~do(arg(1)); call check arg(2)":" arg(1), \o~ok & o~text~pos(arg(2)) > 0, o~text; return
same: procedure; call check arg(1), arg(2) == arg(3), arg(2) " and not " arg(3); return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(500)~strip
  return
::requires "As400System.cls"
::options digits 20
