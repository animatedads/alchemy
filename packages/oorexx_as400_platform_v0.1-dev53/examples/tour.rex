/* tour.rex - a tour of the platform: every screen a picture, and a log of what was typed.  rexx examples/tour.rex FOLDER
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg out .; if out == "" then do; say "usage: rexx tour.rex FOLDER-FOR-THE-PICTURES"; exit 2; end
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-tour-??????"); call SysMkDir out
s = .As400System~new(root); j = s~newJob("HOST", "QSECOFR"); n = 0
do l over s~attach(j, here"SHOP"); say l; end
do c over .array~of("CRTJOBD QGPL/SHOPJOB INLLIBL(QGPL SHOP)", "CRTUSRPRF TOM JOBD(QGPL/SHOPJOB) CURLIB(SHOP) TEXT('Tom Dyer')", "GRTOBJAUT QUSRSYS *LIB QSYSOPR *USE", "GRTOBJAUT SHOP/STOCK *FILE *PUBLIC *CHANGE", "CHGLIBTEXT"); if c == "CHGLIBTEXT" then iterate; o = j~do(c); say ">" c; say o~text; end
w = .As400Session~new(s, "DSP01"); log = .stream~new(out"/session.txt"); log~open("write replace"); .local~n = 0
call shot "", "Sign on: the AlchemyOS4 screen"
call shot "USER=TOM", "The main menu, an object of type *MENU"
call shot "CMDLINE=2", "Work with Libraries: option 12 opens the next list"
call shot "OPT.4=12", "Work with Objects in SHOP: programs in CL and RPG IV, a table, a display file"
call shot "CMDLINE=CALL MAINT", "An RPG IV program on the emulated Machine Interface, at its own display file"
call shot "NAME=Muse; LIMIT=2500", "Enter: the program took the fields and answered"
call step "F3"; call step "ANSWER=N"
call step "CMDLINE=CALL STOCKRUN"
call shot "CMDLINE=DSPSPLF 1", "CL called two RPG IV programs; this is the report the second one printed"
call shot "CMDLINE=RUNSQL SQL('SELECT WAREHOUSE, ITEM, ONHAND, PRICE FROM STOCK')", "The records that the first RPG program wrote, read back with SQL"
f = .stream~new(root"/bang.clp"); f~open("write replace"); f~lineOut("PGM"); f~lineOut("CALL PGM(NOSUCHPGM)"); f~lineOut("ENDPGM"); f~close; ignore = s~attach(j, root"/bang.clp", "SHOP")
call step "CMDLINE=SBMJOB CMD(CALL SHOP/BANG) JOB(NIGHT)"
call step "F3"; call step "USER=QSYSOPR"; call step "CMDLINE=11"
call shot "CMDLINE=1", "A batch job failed and waits: the operator answers with option 2"
call shot "OPT.1=2; CMDLINE=RPY(C)", "Answered: the job has ended"
log~close; s~powerDown; address system "rm -rf '"root"'"; say .n "pictures in" out; exit 0
step: procedure expose w log; y = w~send(arg(1)); if y \== "" then do; say "REFUSED" arg(1) y; exit 1; end; log~lineOut("==> typed:" arg(1)); return
shot: procedure expose w log out
  if arg(1) \== "" then call step arg(1)
  .local~n = .n + 1; f = out"/"right(.n, 2, "0")".svg"; p = .stream~new(f); p~open("write replace"); p~charOut(.As400Picture~of(w, arg(2))); p~close
  log~lineOut("---- screen" .n":" arg(2)); log~lineOut(w~text); return
::requires "As400Session.cls"
::requires "As400Picture.cls"
