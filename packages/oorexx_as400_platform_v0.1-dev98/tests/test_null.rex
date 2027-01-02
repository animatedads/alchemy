/* test_null.rex - records with no value in a field (NULL).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "CRTSRCPF QDDSSRC", "CRTSRCPF QRPGLESRC"); call ok c; end
say "by SQL"
call ok "RUNSQL SQL('CREATE TABLE T (K INTEGER NOT NULL, N DECIMAL(5,2), C CHAR(6), V VARCHAR(6), PRIMARY KEY (K))')"; call sql "INSERT INTO T VALUES (1, NULL, NULL, NULL), (2, 2.5, 'b', ''), (3, 0, '', 'v')"; call same "no value is not 0 and not blank", all("T"), "1|-|-|-/2|2.50|b|/3|0.00||v"
call refuses "RUNSQL SQL('INSERT INTO T VALUES (NULL, 1, ''x'', ''y'')')", "SQL0407"; call sql "INSERT INTO T (K) VALUES (4)"; call same "a column that is not named has none", all("T"), "1|-|-|-/2|2.50|b|/3|0.00||v/4|-|-|-"
call sql "UPDATE T SET C = NULL WHERE K = 2"; call sql "UPDATE T SET N = 7 WHERE K = 4"; call same "UPDATE takes it away and gives it", all("T"), "1|-|-|-/2|2.50|-|/3|0.00||v/4|7.00|-|-"
call is "SELECT K FROM T WHERE N IS NULL", "1"; call is "SELECT K FROM T WHERE C IS NOT NULL", "3"; call is "SELECT COUNT(*), COUNT(N), COUNT(V) FROM T", "4|3|2"; call is "SELECT K FROM T WHERE C = '' OR C <> ''", "3"; call is "SELECT K, COALESCE(N, -1) FROM T WHERE K < 3", "1|-1;2|2.50"
call is "SELECT K FROM T ORDER BY N, K", "3;2;4;1"; call is "SELECT K FROM T ORDER BY N DESC, K", "1;4;2;3"; call is "SELECT K FROM T ORDER BY N NULLS FIRST", "1;3;2;4"; call shows "RUNSQL SQL('SELECT N FROM T WHERE K = 1')", "-"
say "what the system tells"
call shows "DSPFFD T", "yes"; call is "SELECT COLUMN_NAME, IS_NULLABLE FROM QSYS2.SYSCOLUMNS WHERE TABLE_NAME = 'T' ORDER BY ORDINAL_POSITION", "K|N;N|Y;C|Y;V|Y"
say "DDS"
call put "QDDSSRC", "D", .array~of("     A          R DR", "     A            K              3S 0", "     A            A              5A         ALWNULL", "     A            B              5S 1       ALWNULL DFT(*NULL)", "     A            C              5A         DFT('std') ALWNULL", "     A            E              9A         VARLEN", "     A          K K")
call ok "CRTPF D QDDSSRC"; call ok "INZPFM D TOTRCDS(1)"; call same "DFT(*NULL) is no value, ALWNULL alone is blank", all("D"), "0||-|std|"; call refuses "RUNSQL SQL('UPDATE D SET K = NULL')", "SQL0407"
call put "QDDSSRC", "BAD", .array~of("     A          R DR", "     A            B              5S 1       DFT(*NULL)"); call refuses "CRTPF BAD QDDSSRC", "ALWNULL"
say "a program"
call rpg "READS", "DCL-F T KEYED;", "CHAIN 1 T;", "IF N = 0 AND C = ' ';", "  DSPLY 'first values';", "ENDIF;"; call shows "CALL READS", "first values"
call rpg "WRITES", "DCL-F T KEYED USAGE(*UPDATE:*OUTPUT);", "CHAIN 1 T;", "C = 'rpg';", "UPDATE T;", "K = 5;", "N = 0;", "C = ' ';", "WRITE T;"; call ok "CALL WRITES"
call same "what it did not touch stays without a value, what it wrote has one", all("T"), "1|-|rpg|-/2|2.50|-|/3|0.00||v/4|7.00|-|-/5|0.00||"
say "copies"
was = all("T"); do c over .array~of("CRTDUPOBJ T SHOP *FILE SHOP T2 *YES", "CPYF T T3 CRTFILE(*YES)", "CRTDUPOBJ T SHOP *FILE SHOP T4 *NO"); call ok c; end; call same "CRTDUPOBJ", all("T2"), was; call same "CPYF", all("T3"), was; call ok "CPYF T T4 MBROPT(*ADD) FMTOPT(*MAP)"; call same "CPYF with *MAP", all("T4"), was
call ok "RNMOBJ T4 *FILE T5"; call same "RNMOBJ", all("T5"), was; call ok "CRTSAVF SAVES"; call ok "SAVOBJ T SHOP OBJTYPE(*FILE) SAVF(SHOP/SAVES)"; call ok "DLTF T"; call ok "RSTOBJ T SHOP OBJTYPE(*FILE) SAVF(SHOP/SAVES)"; call same "saved and restored", all("T"), was; call sql "INSERT INTO T (K) VALUES (9)"; call sql "DELETE FROM T WHERE K = 9"
say "journal"
do c over .array~of("CRTJRNRCV RCV", "CRTJRN JRN RCV", "STRJRNPF T JRN", "STRCMTCTL *CHG"); call ok c; end; call sql "UPDATE T SET N = NULL"; call sql "UPDATE T SET N = 0 WHERE K = 1"; call sql "DELETE FROM T WHERE K > 3"; call ok "ROLLBACK"; call same "ROLLBACK", all("T"), was
call sql "UPDATE T SET N = 0 WHERE K = 1"; call ok "COMMIT"; call check "NULL to 0 is a change", all("T") \== was; call ok "ENDCMTCTL"; e = s~journals~entriesOf(s~library("SHOP")~find("JRN", "*JRN")); n = e~lastItem~sequence; call ok "RMVJRNCHG JRN T FROMENT("n") TOENT("n - 3")"; call same "RMVJRNCHG", all("T"), was
call ok "STRCMTCTL *CHG"; call sql "UPDATE T SET V = NULL, N = NULL"; address system "cp -r '"root"' '"root"-2'"; s2 = .As400System~new(root"-2"); .local~s = s2; call same "after the power went", all("T"), was; s2~powerDown; .local~s = s; call ok "ROLLBACK"
call ok "ENDCMTCTL"; s~powerDown; s = .As400System~new(root); .local~s = s; call same "and the next start", all("T"), was; s~powerDown
address system "rm -rf '"root"' '"root"-2'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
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
