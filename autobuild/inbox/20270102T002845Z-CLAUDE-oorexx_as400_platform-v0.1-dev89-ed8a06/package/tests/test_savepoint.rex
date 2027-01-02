/* test_savepoint.rex - savepoints of SQL, and COMMIT and ROLLBACK as statements.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
do c over .array~of("CRTLIB SHOP", "CHGCURLIB SHOP", "RUNSQL SQL('CREATE TABLE STOCK (ITEM CHAR(8), QTY DECIMAL(5,0))')", "RUNSQL SQL('CREATE TABLE OTHER (N DECIMAL(5,0))')", "CRTJRNRCV R1", "CRTJRN JRN R1", "CRTJRNRCV R2", "CRTJRN JR2 R2", "STRJRNPF STOCK JRN", "STRJRNPF OTHER JR2"); call ok c; end
say "without commitment control"
do q over .array~of("COMMIT", "ROLLBACK", "SAVEPOINT A ON ROLLBACK RETAIN CURSORS", "ROLLBACK TO SAVEPOINT A", "RELEASE SAVEPOINT A"); call wrong q, "CPF8350"; end
say "set, go back, go on"
call ok "STRCMTCTL *CHG"; call wrong "ROLLBACK TO SAVEPOINT", "SQL0882"; call wrong "ROLLBACK TO SAVEPOINT NONE", "SQL0880"; call wrong "RELEASE SAVEPOINT NONE", "SQL0880"
call sql "INSERT INTO STOCK VALUES ('BOLT', 1), ('NUT', 2), ('NUT', 2)"; call sql "SAVEPOINT A ON ROLLBACK RETAIN CURSORS"; a = all()
call sql "UPDATE STOCK SET QTY = QTY + 10"; call sql "INSERT INTO OTHER VALUES (7)"; call sql "savepoint b unique on rollback retain locks on rollback retain cursors"; b = all()
call sql "DELETE FROM STOCK WHERE ITEM = 'NUT'"; call sql "INSERT INTO STOCK VALUES ('GEAR', 5)"; call sql "SAVEPOINT C ON ROLLBACK RETAIN CURSORS"; call sql "DELETE FROM OTHER"
call sql "ROLLBACK TO SAVEPOINT B"; call same "back at B, in two files of two journals, in the same order", all(), b; call wrong "ROLLBACK TO SAVEPOINT C", "SQL0880"; call wrong "SAVEPOINT B ON ROLLBACK RETAIN CURSORS", "SQL0881"
call sql "INSERT INTO STOCK VALUES ('GEAR', 6)"; call sql "ROLLBACK TO SAVEPOINT b"; call same "B stays, and can be used again", all(), b; call sql "ROLLBACK WORK TO SAVEPOINT"; call same "without a name: the newest", all(), b
call sql "ROLLBACK TO SAVEPOINT A"; call same "back at A", all(), a; call wrong "RELEASE SAVEPOINT B", "SQL0880"; call sql "SAVEPOINT B ON ROLLBACK RETAIN CURSORS"; call sql "INSERT INTO STOCK VALUES ('LAST', 9)"; now = all()
call sql "RELEASE SAVEPOINT A"; call wrong "ROLLBACK TO SAVEPOINT B", "SQL0880"; call same "release changes no record", all(), now; call sql "COMMIT"; call ok "ROLLBACK"; call same "what COMMIT made final stays", all(), now
call sql "INSERT INTO STOCK VALUES ('GONE', 1)"; call sql "SAVEPOINT A ON ROLLBACK RETAIN CURSORS"; call sql "INSERT INTO STOCK VALUES ('GONE', 2)"; call sql "ROLLBACK TO SAVEPOINT A"; call sql "ROLLBACK"; call same "ROLLBACK after ROLLBACK TO", all(), now; call wrong "ROLLBACK TO SAVEPOINT A", "SQL0880"
say "a name set again moves"
call sql "INSERT INTO OTHER VALUES (1)"; call sql "SAVEPOINT M ON ROLLBACK RETAIN CURSORS"; call sql "INSERT INTO OTHER VALUES (2)"; call sql "SAVEPOINT M ON ROLLBACK RETAIN CURSORS"; x = all(); call sql "INSERT INTO OTHER VALUES (3)"; call sql "ROLLBACK TO SAVEPOINT M"; call same "to the second place", all(), x; call wrong "SAVEPOINT M UNIQUE ON ROLLBACK RETAIN CURSORS", "SQL0881"; call sql "ROLLBACK"
say "the words"
do t over .array~of("SAVEPOINT A|SQL0104", "SAVEPOINT A ON ROLLBACK RETAIN LOCKS|SQL0104", "SAVEPOINT A ON ROLLBACK RETAIN CURSORS NOW|SQL0104", "SAVEPOINT SYSA ON ROLLBACK RETAIN CURSORS|SQL0707", "SAVEPOINT 1A ON ROLLBACK RETAIN CURSORS|SQL0104", "RELEASE A|SQL0104", "ROLLBACK TO A|SQL0104", "COMMIT NOW|SQL0104"); parse var t q "|" w; call wrong q, w; end
call sql 'SAVEPOINT "aB" ON ROLLBACK RETAIN CURSORS'; call wrong "ROLLBACK TO SAVEPOINT AB", "SQL0880"; call sql 'ROLLBACK TO SAVEPOINT "aB"'
say "the journal"
call ok "ROLLBACK"; call sql "INSERT INTO STOCK VALUES ('P', 1)"; call sql "SAVEPOINT A ON ROLLBACK RETAIN CURSORS"; call sql "INSERT INTO STOCK VALUES ('Q', 1)"; call sql "ROLLBACK TO SAVEPOINT A"; call sql "RELEASE SAVEPOINT A"; call sql "COMMIT"; after = all()
e = s~journals~entriesOf(s~library("SHOP")~find("JRN", "*JRN")); t = ""; do i = e~items - 7 to e~items; t = t e[i]~code":"e[i]~type; end; call same "SC, PT, SB, PT, DR, SU, SQ, CM", t~strip, "C:SC R:PT C:SB R:PT R:DR C:SU C:SQ C:CM"; call same "  the name is in it", e[e~items - 5]~program, "A"; first = e[e~items - 7]~sequence; final = e~lastItem~sequence
o = .j~do("DSPJRN JRN FROMENT("final - 2") TOENT("final - 2")"); call check "DSPJRN says what SU is", o~text~pos("rolled back to a savepoint") > 0, o~text
call ok "ENDCMTCTL"; call ok "RMVJRNCHG JRN STOCK FROMENT("final") TOENT("first")"; call same "RMVJRNCHG takes the whole cycle out", all(), now; call refuses "RMVJRNCHG JRN STOCK FROMENT("final - 1") TOENT("first + 3")", "ALC0048"
say "RUNSQLSTM under one commitment"
call ok "CRTSRCPF QSQLSRC"; f = s~library("SHOP")~find("QSQLSRC", "*FILE"); f~put("GOOD", .array~of("INSERT INTO STOCK VALUES ('S1', 1);", "SAVEPOINT A ON ROLLBACK RETAIN CURSORS;", "INSERT INTO STOCK VALUES ('S2', 2);", "ROLLBACK TO SAVEPOINT A;", "INSERT INTO STOCK VALUES ('S3', 3);")); f~put("BAD", .array~of("INSERT INTO STOCK VALUES ('S4', 4);", "INSERT INTO NONE VALUES (1);"))
call ok "RUNSQLSTM SRCFILE(QSQLSRC) SRCMBR(GOOD) COMMIT(*CHG)"; call check "S1 and S3, not S2", all()~pos("S1") > 0 & all()~pos("S2") = 0 & all()~pos("S3") > 0, all(); call refuses "COMMIT", "CPF8350"; x = all(); call refuses "RUNSQLSTM SRCFILE(QSQLSRC) SRCMBR(BAD) COMMIT(*CHG)", "statement 2"; call same "an error takes all of it back", all(), x; call refuses "COMMIT", "CPF8350"
call ok "RUNSQLSTM SRCFILE(QSQLSRC) SRCMBR(GOOD) COMMIT(*CHG)"; call ok "RUNSQL SQL('DELETE FROM STOCK WHERE ITEM = ''S1'' OR ITEM = ''S3''')"
say "a session of a program outside"
q = .As400SqlSession~new(.j); r = state(q, "SAVEPOINT A ON ROLLBACK RETAIN CURSORS"); call check "not with autocommit", r \== "", r; q~autoCommit = .false; x = all(); ignore = q~execute("INSERT INTO OTHER VALUES (1)"); ignore = q~execute("SAVEPOINT A ON ROLLBACK RETAIN CURSORS"); ignore = q~execute("INSERT INTO OTHER VALUES (2)"); ignore = q~execute("ROLLBACK TO SAVEPOINT A"); call check "one of two", all()~pos("2.") + all()~pos("/2") = 0, all()
call same "SQLSTATE of no such savepoint", state(q, "ROLLBACK TO SAVEPOINT X"), "3B001 -880"; ignore = q~execute("SAVEPOINT U UNIQUE ON ROLLBACK RETAIN CURSORS"); call same "of a name that is taken", state(q, "SAVEPOINT U ON ROLLBACK RETAIN CURSORS"), "3B501 -881"; q~rollback; call same "of none at all", state(q, "ROLLBACK TO SAVEPOINT"), "3B502 -882"; call same "and ROLLBACK", all(), x; q~autoCommit = .true
say "the power goes in the middle of a cycle that went back to a savepoint"
call ok "STRCMTCTL *CHG"; x = all(); call sql "UPDATE STOCK SET QTY = 99"; call sql "INSERT INTO OTHER VALUES (5)"; call sql "SAVEPOINT A ON ROLLBACK RETAIN CURSORS"; call sql "DELETE FROM STOCK"; call sql "INSERT INTO STOCK VALUES ('NEW', 1)"; call sql "ROLLBACK TO SAVEPOINT A"; call sql "INSERT INTO STOCK VALUES ('MORE', 1)"; call check "something is open", all() \== x
s2 = .As400System~new(copyOf(root)); .local~s = s2; call same "the next start takes the rest back", all(), x; s2~powerDown
.local~s = s; .local~j = .j; call ok "ROLLBACK"; call same "and ROLLBACK does the same", all(), x
s~powerDown; address system "rm -rf '"root"' '"root"-2'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
copyOf: procedure; address system "cp -r '"arg(1)"' '"arg(1)"-2'"; return arg(1)"-2"
all: procedure; t = ""; do n over .array~of("STOCK", "OTHER"); t = t n; do r over .s~library("SHOP")~find(n, "*FILE")~rows; w = ""; do v over r; w = w"|"v~strip; end; t = t"/"w~substr(2); end; end; return t
state: procedure; use arg q, t; signal on syntax; ignore = q~execute(t); return ""
syntax: m = condition("O")~additional[1]; x = as400SqlState(m); return x[1] x[2]
sql: procedure; c = "RUNSQL SQL('"arg(1)~changeStr("'", "''")"')"; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
wrong: procedure; o = .j~do("RUNSQL SQL('"arg(1)"')"); call check arg(2)":" arg(1), \o~ok & o~text~pos(arg(2)) > 0, o~text; return
ok: procedure; o = .j~do(arg(1)); call check "  ok:" arg(1), o~ok, o~text; return
refuses: procedure; o = .j~do(arg(1)); call check arg(2)":" arg(1), \o~ok & o~text~pos(arg(2)) > 0, o~text; return
same: procedure; call check arg(1), arg(2) == arg(3), arg(2) " and not " arg(3); return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(500)~strip
  return
::requires "As400System.cls"
