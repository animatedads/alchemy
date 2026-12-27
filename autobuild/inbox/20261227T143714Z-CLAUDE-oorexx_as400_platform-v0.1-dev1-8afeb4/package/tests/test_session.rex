/* test_session.rex - a person at the 5250.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????")
s = .As400System~new(root); j = s~newJob("HOST", "QSECOFR"); ignore = s~attach(j, here"../examples/SHOP")
o = j~do("CRTJOBD QGPL/SHOPJOB INLLIBL(QGPL SHOP)"); o = j~do("CRTUSRPRF ANN JOBD(QGPL/SHOPJOB)"); o = j~do("CRTUSRPRF TILL JOBD(QGPL/SHOPJOB) INLPGM(SHOP/MAINT) INLMNU(*SIGNOFF) LMTCPB(*YES)")
w = .As400Session~new(s); .local~w = w
call turn "USER=NOBODY", "CPF2204", "an unknown user stays at the sign on"
call turn "USER=ANN", "Main menu", "the menu"
call turn "CMD=CALL MAINT", "Customer Maintenance", "an RPG IV program shows its display file"
y = w~send("LIMIT=2X"); call check "a letter in a number is refused at the keys", y~pos("LIMIT is a number") > 0, y
call turn "NAME=Jones; LIMIT=2000", "Kept: Jones", "Enter goes to the program"
call turn "F3", "Delete this customer?", "F3, and the next format"
call turn "ANSWER=Y", "DSPLY  Y", "the program ends; the platform's screen is back"
call turn "CMD=DSPPFM STOCK", "0 records", "an empty file"
call turn "CMD=CALL STOCKRUN", "Spooled file STOCKRUN number 1", "a report"
call turn "CMD=DSPSPLF 1", "1,224.75", "looked at"
call turn "CMD=6", "ADDAUTLE", "a long list"; call turn "PAGEDOWN", "CRTLIB", "turned"; call turn "PAGEUP", "ADDAUTLE", "and back"
call turn "CMD=NOSUCH", "CPD0030", "a wrong command"
call turn "F12", "Main menu", "F12"; call turn "F3", "S i g n", "signed off"
call turn "USER=TILL", "Customer Maintenance", "a user with an initial program sees that at once"
call turn "F3", "Delete this customer?", "  works in it"; call turn "ANSWER=N", "S i g n", "  and is signed off when it ends"
y = w~send("F3"); call check "F3 at the sign on ends the session", w~state == "ENDED"
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
turn: procedure; y = .w~send(arg(1)); call check arg(3), y == "" & .w~text~pos(arg(2)) > 0, y .w~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400Session.cls"
