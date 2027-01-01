/* test_strsql.rex - STRSQL: SQL statements at a display.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Why: two models that wrote a user manual from the screens looked for STRSQL and found "a command of the machine that is not here". */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j
do c over .array~of("CRTLIB SHOP", "CRTUSRPRF ANN", "CRTUSRPRF EVE", "GRTOBJAUT SHOP *LIB ANN *CHANGE", "GRTOBJAUT SHOP *LIB EVE *USE"); o = j~do(c); call check c, o~ok, o~text; end
a = s~newJob("A", "ANN"); o = a~do("STRSQL"); call check "in a job without a display", o~message~id == "ALC0050", o~text
w = .As400Session~new(s); .local~w = w; ignore = w~send("USER=ANN")
call turn "CMDLINE=STRSQL", "Enter SQL Statements", "it opens"; call check "  and says what to do, with the keys that are true", w~text~pos("Type an SQL statement") > 0 & w~text~pos("F12=Cancel") > 0 & w~text~pos("Disconnect") = 0, w~text
call turn "CMD1=CREATE TABLE SHOP/STOCK (ITEM CHAR(10), QTY DEC(7,0))", "Object SHOP/STOCK type *FILE is created.", "a table"
call turn "CMD1=INSERT INTO SHOP/STOCK VALUES('BOLT', 100)", "1 rows are changed by INSERT.", "a row, with quotes as they are"; call turn "CMD1=insert into shop/stock values('NUT', 5);", "1 rows are changed by INSERT.", "small letters and a semicolon"
call turn "CMD1=SELECT * FROM SHOP/STOCK", "BOLT", "a question"; call check "  with its heading, the other row and the count", w~text~pos("ITEM") > 0 & w~text~pos("NUT") > 0 & w~text~pos("2 records") > 0, w~text
call turn "CMD1=INSERT INTO SHOP/STOCK VALUES('ABCDEFGHIJK', 1)", "SQL0404", "a refusal is said, and the display stays"; call turn "CMD1=SELEKT 1", "SQL", "  a word that is no SQL too"; call turn "CMD1=SELECT * FROM SHOP/NONE", "CPF9801", "  a file that is not there"; call turn "CMD1=CREATE TABLE SHOP/STOCK (A CHAR(1))", "SHOP/STOCK", "  a file that is there"; call turn "CMD1=", "Enter SQL Statements", "Enter alone does nothing"
call turn "F13", "Type an SQL", "clear"; y = w~send("CMD1=SELECT ITEM FROM SHOP/STOCK;CMD2= WHERE QTY > 50"); call check "a statement over both rows", w~text~pos("1 records") > 0 & w~text~pos("NUT") = 0, y "0A"x || w~text
call turn "F9", "WHERE_QTY_>_50", "F9 brings it back"; call turn "F13", "Type an SQL statement", "F13 clears"; call check "  all", w~text~pos("BOLT") = 0, w~text
call turn "CMD1=DELETE FROM SHOP/STOCK WHERE ITEM = 'NUT';CMD2=", "1 rows are changed by DELETE.", "a deletion"; call turn "F6", "QPRINT", "F6 prints what is listed"
call turn "F3", "Interactive SQL has ended.", "F3 ends it"; call check "  and the menu is back", w~text~pos("Enter SQL Statements") = 0, w~text
call turn "CMDLINE=STRSQL", "Type an SQL statement", "again: a new one"; call check "  nothing of the last is listed", w~text~pos("DELETE") = 0, w~text; call turn "F12", "Interactive SQL has ended.", "F12 ends it too"
o = a~do("RUNSQL SQL('SELECT * FROM SHOP/STOCK')"); call check "what was typed is in the file", o~text~pos("BOLT") > 0 & o~text~pos("NUT") = 0, o~text
say "the rights are those of the user"
o = j~do("GRTOBJAUT SHOP/STOCK *FILE *PUBLIC *USE"); call check "the public may only read", o~ok, o~text; w2 = .As400Session~new(s); .local~w = w2; ignore = w2~send("USER=EVE"); call turn "CMDLINE=STRSQL", "Enter SQL Statements", "another user"; call turn "CMD1=SELECT * FROM SHOP/STOCK", "BOLT", "may read"; call turn "CMD1=DELETE FROM SHOP/STOCK", "CPF", "may not delete"; call turn "CMD1=CALL QCMD", "SQL", "a command is no statement"
drop s; s2 = .As400System~new(root); j2 = s2~newJob("H", "QSECOFR"); o = j2~do("RUNSQL SQL('SELECT * FROM SHOP/STOCK')"); call check "after a loss of power the rows of STRSQL are there", o~text~pos("BOLT") > 0, o~text
s2~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
turn: y = .w~send(arg(1)); if arg(3) == "" then return; call check arg(3), y == "" & .w~text~pos(arg(2)) > 0, "line" sigl":" y "0A"x || .w~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~string~left(2100)~changeStr(copies(" ", 20), "")
  return
::requires "As400System.cls"
::requires "As400Session.cls"
