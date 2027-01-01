/* test_session.rex - a person at the 5250.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????")
s = .As400System~new(root); j = s~newJob("HOST", "QSECOFR"); ignore = s~attach(j, here"../examples/SHOP")
call host "CRTJOBD QGPL/SHOPJOB INLLIBL(QGPL SHOP)"; call host "CRTUSRPRF ANN JOBD(QGPL/SHOPJOB)"; call host "CRTUSRPRF TILL JOBD(QGPL/SHOPJOB) INLPGM(SHOP/MAINT) INLMNU(*SIGNOFF) LMTCPB(*YES)"; call host "CRTUSRPRF LIM JOBD(QGPL/SHOPJOB) LMTCPB(*YES)"
f = .stream~new(root"/shop.menu"); f~open("write replace"); f~lineOut("MENU SHOPMENU The Shop"); f~lineOut("1 | Stock | DSPPFM SHOP/STOCK"); f~close; ignore = s~attach(j, root"/shop.menu", "SHOP"); call host "CRTUSRPRF KIM JOBD(QGPL/SHOPJOB) INLMNU(SHOPMENU) INLPGM(SHOP/STOCKRUN)"
w = .As400Session~new(s); .local~w = w
say "sign on"
call check "the screen of AlchemyOS4", w~text~pos("(C) AlchemyOS4 Environment") > 0 & w~text~pos("System  . . . . . : ALCHEMY4") > 0 & w~text~pos("QINTER") > 0, w~text
call turn "USER=NOBODY", "CPF1120", "an unknown user stays at the sign on"
call turn "USER=QUSER; PASSWD=secret", "ALC0014", "a password that nobody can check is not taken"
w~authenticator = .Doorman~new
call turn "USER=ANN; PASSWD=wrong", "CPF1120", "a wrong password"; call check "  and it is not on the screen", w~text~upper~pos("WRONG") = 0
call turn "USER=ANN; PASSWD=SESAME; CURLIB=NOLIB", "CPF2110", "a library that is not there"
call turn "USER=TILL; PASSWD=SESAME; CURLIB=QGPL", "ALC0013", "limited capabilities choose nothing here"
call turn "USER=ANN; PASSWD=SESAME; CURLIB=SHOP; INLPGM=MAINT", "Customer Maintenance", "library and program chosen at the sign on"
call turn "F3", "Delete this customer?", "  it runs"; call turn "ANSWER=N", "AlchemyOS4 Main Menu", "  then the menu"; call turn "CMDLINE=DSPLIBL", "SHOP       CUR", "  with that library"; call turn "F3", "Sign On", "  off again"
w~authenticator = .nil
say "commands and programs"
call turn "USER=ANN", "AlchemyOS4 Main Menu", "the menu"
call turn "CMDLINE=CALL MAINT", "Customer Maintenance", "an RPG IV program shows its display file"
y = w~send("LIMIT=2X"); call check "a letter in a number is refused at the keys", y~pos("LIMIT is a number") > 0, y
call turn "NAME=Jones; LIMIT=2000", "Kept: Jones", "Enter goes to the program"
call turn "F3", "Delete this customer?", "F3, and the next format"; call turn "ANSWER=Y", "DSPLY  Y", "the program ends; the platform's screen is back"
call turn "CMDLINE=DSPPFM STOCK", "0 records", "an empty file"
call turn "CMDLINE=CALL STOCKRUN", "Spooled file STOCKRUN number 1", "a report"
call turn "CMDLINE=NOSUCH", "CPD0030", "a wrong command"
call turn "CMDLINE=dspffd stock; F4", "FILE       LIB/name, required", "F4: what the command takes"; call check "  and what was typed stays", w~text~pos("stock") > 0, w~text; call turn "F12", "===>", "  F12 goes back"
call turn "F9", "===> NOSUCH", "F9: the last command again"
call turn "F12", "AlchemyOS4 Main Menu", "F12"; call turn "CMDLINE=77", "There is no option 77", "a wrong option"
call turn "CMDLINE=DSPDTAARA QTEMP/A_LONG_NAME_THAT_IS_NOT_THERE_AT_ALL_AND_GOES_ON_OVER_THE_END_OF_ITS_LINE", "CPD0078", "a command over two lines"
call turn "F12", "AlchemyOS4 Main Menu", "  F12"
say "menus"
call turn "CMDLINE=1", "SHOP       USR", "option 1"; call turn "F12", "7. My printed output", "back"
call turn "CMDLINE=10", "Help and Information", "a menu in a menu"; call turn "CMDLINE=1", "F9   brings back", "  its text"; call turn "F12", "Help and Information", "  back to where one was"
call turn "CMDLINE=4", "QSYS/ANN", "&USER"; call turn "F16", "AlchemyOS4 Main Menu", "F16"
say "lists to work with"
call turn "CMDLINE=2", "12=Work with objects", "libraries, with their options"; n = rowOf("SHOP")
call turn "OPT."n"=12", "Work with Objects SHOP/*ALL", "a list opened from a list"
k = rowOf("STOCK      *FILE"); call turn "OPT."k"=5", "WASHER", "an option shows something"; call turn "F12", "Work with Objects", "  F12: the list again"; call turn "F12", "Work with Libraries", "  F12: the list before it"
call turn "OPT."n"=99", "Option 99 is not one for this line", "a wrong option"; call turn "F12", "AlchemyOS4 Main Menu", "  F12: the menu"
call host "CRTSAVF QGPL/KEEP"; call turn "CMDLINE=WRKLIB SHOP", "9=Save", "save and restore are in the list of libraries"; call turn "OPT.1=9; CMDLINE=SAVF(QGPL/KEEP)", "not yours to save", "  not for everybody, and it says why"; call host "GRTOBJAUT SHOP/STOCK *FILE ANN AUT(*ALL)"; call turn "OPT.1=9; CMDLINE=SAVF(QGPL/KEEP)", "1 objects of SHOP are saved in QGPL/KEEP, 6 are not", "  option 9: what she may, and the rest by name"; call turn "F12", "Work with Libraries", "  F12"; call turn "OPT.1=10; CMDLINE=SAVF(QGPL/KEEP) RSTLIB(SHOP2)", "restored to SHOP2", "  option 10"; call turn "F12", "Work with Libraries", "  F12"; call turn "F12", "AlchemyOS4 Main Menu", "  F12"
call host "DLTLIB SHOP2"; call host "RVKOBJAUT SHOP/STOCK *FILE ANN"
call host "CHGOBJOWN SHOP/FILL *PGM ANN"
call turn "CMDLINE=WRKOBJ SHOP/*ALL *PGM", "STOCKRUN", "programs"; call turn "OPT."rowOf("FILL")"=7; CMDLINE=NEWOBJ(LOADER)", "LOADER", "an option with the rest on the command line"; call check "  the list is as it is now", rowOf("FILL") = 99 & rowOf("LOADER") < 99, w~text; call turn "OPT."rowOf("LOADER")"=7; CMDLINE=NEWOBJ(FILL)", "FILL", "  and back"
call turn "OPT."rowOf("LISTING")"=4", "CPF9802", "nothing more is allowed in a list than at the command line"
call turn "CMDLINE=WRKSPLF", "STOCKRUN", "printed output"; call turn "OPT.1=3", "HLD", "  hold"; call turn "OPT.1=5", "1,224.75", "  display"; call turn "F12", "HLD", "  back"; call turn "OPT.1=4", "(no spooled files)", "  delete"
call turn "CMDLINE=SBMJOB CMD(CALL STOCKRUN) HOLD(*YES)", "is submitted", "a held job"; call turn "CMDLINE=WRKUSRJOB", "held", "my jobs"; k = rowOf("BATCH"); call turn "OPT."k"=6", "is released", "  released"; call turn "F5", "OUTQ", "  F5: it has run"; call turn "OPT."k"=8", "QPJOBLOG", "  its spooled files"; call turn "F12", "Work with User Jobs", "  back"
call turn "CMDLINE=WRKOBJ QSYS/*ALL *CMD", "ADDAUTLE", "a long list"; call turn "PAGEDOWN", "ADDLIBLE", "  turned"; call turn "F16", "AlchemyOS4 Main Menu", "  F16"
call turn "F3", "Sign On", "signed off"
say "who sees what"
call turn "USER=TILL", "Customer Maintenance", "a user with an initial program sees that at once"
call turn "F3", "Delete this customer?", "  works in it"; call turn "ANSWER=N", "Sign On", "  and is signed off when it ends"
call turn "USER=KIM", "The Shop", "a menu of one's own, after the initial program"; call turn "CMDLINE=1", "WASHER", "  its option"; call turn "F3", "Sign On", "  off"
call turn "USER=LIM", "AlchemyOS4 Main Menu", "limited capabilities"; call turn "CMDLINE=DSPLIBL", "CPD0032", "  typed: refused"; call turn "CMDLINE=1", "SHOP       USR", "  the menu's option: allowed"; call turn "F12", "Main Menu", "  back"
call turn "CMDLINE=GO OPER", "CPD0032", "  GO is typed too"; call turn "CMDLINE=11", "Running the System", "  a menu that a menu opens"; call turn "CMDLINE=7", "CPF1124", "  the history log is for everybody"; call turn "F3", "Sign On", "  off"
say "the operator"
call host "GRTOBJAUT QUSRSYS *LIB QSYSOPR *USE"; call host "CRTDTAARA QGPL/X"; f = .stream~new(root"/bang.clp"); f~open("write replace"); f~lineOut("PGM"); f~lineOut("SNDPGMMSG MSGID(CPF9898) MSGF(QCPFMSG) MSGDTA('Bang') MSGTYPE(*ESCAPE)"); f~lineOut("ENDPGM"); f~close; ignore = s~attach(j, root"/bang.clp", "SHOP"); call host "SBMJOB CMD(CALL SHOP/BANG) JOB(NIGHT)"
call turn "USER=QSYSOPR", "AlchemyOS4 Main Menu", "the operator"; call turn "CMDLINE=11", "Running the System", "  his menu"; call turn "CMDLINE=1", "waits for a reply", "  what the system asks"
call turn "OPT.1=2; CMDLINE=RPY(C)", "(replied C)", "  answered from the list"; call check "  and the job has ended", s~jobNamed("NIGHT")~status == "OUTQ"; call turn "F3", "Sign On", "  off"
y = w~send("F3"); call check "F3 at the sign on ends the session", w~state == "ENDED"
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
turn: procedure; y = .w~send(arg(1)); call check arg(3), y == "" & .w~text~pos(arg(2)) > 0, y .w~text; return
host: procedure expose j; o = j~do(arg(1)); call check "host:" arg(1), o~ok, o~text; return
rowOf: procedure                                   /* the number of the record whose line begins so, on the page that is shown */
  t = .w~screen; do i = 8 to 18; if t[i]~translate(" ", "00"x)~substr(6)~pos(arg(1)) > 0 then return i - 7; end
  return 99
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::class Doorman
::method check; use strict arg user, password; return password == "SESAME"
::requires "As400Session.cls"
