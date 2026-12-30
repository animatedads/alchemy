/* test_terminal.rex - CALL QP2TERM: the console of PASE at a 5250, and what a shell leaves behind for the next one.
 * Architecture: Tom Dyer, who asked for it on 29 December 2026.  Code: Claude (Opus 5.6). */
if SysSearchPath("REXX_PATH", "ShellAix.cls") == "" | SysSearchPath("REXX_PATH", "AsmMachines.cls") == "" then do; say "NOT RUN: PASE needs oorexx_steel_cage_machines and oorexx_asm_machine.  0 checks."; exit 0; end
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j
do c over .array~of("CRTLIB SHOP", "CRTSRCPF SHOP/QCLSRC", "CRTDTAQ SHOP/DQ MAXLEN(10)", "CRTUSRPRF ANN", "CRTUSRPRF EVE"); o = j~do(c); call check c, o~ok, o~text; end
say "each call is a new shell"
call check "a variable, and the next call", sh(j, "PW=secret; export PW; echo $PW") == "secret" & sh(j, "echo [$PW]") == "[]", sh(j, "echo [$PW]"); a = s~newJob("A", "ANN"); call check "  and another user", sh(a, "echo [$PW] $USER $HOME") == "[] ann /home/ANN", sh(a, "echo [$PW] $USER $HOME"); call check "  the directory stays, as before", sh(a, "cd /tmp") == "" & sh(a, "pwd") == "/tmp"; call check "  the last status does not", sh(a, "false") == "" & sh(a, "echo $?") == "0"
call check "a line that ends too early is an error of the shell, status 2", s~pase~shell(a, "if true")[2] = 2 & sh(a, "if true")~abbrev("ksh: "), sh(a, "if true")
r = s~pase~shell(a, "printf mine > /tmp/ann.txt; alias x=y"); r = s~pase~shell(j, "true"); call check "what was written before an error belongs to who wrote it", sh(j, "ls -l /tmp/ann.txt")~pos(" ann ") > 0, sh(j, "ls -l /tmp/ann.txt")
say "the console"
w = .As400Session~new(s); .local~w = w; ignore = w~send("USER=ANN"); o = a~do("CALL QP2TERM"); call check "in a job without a display", o~message~id == "ALC0050", o~text
call turn "CMDLINE=CALL QP2TERM", "-sh", "it opens"; call check "  with a prompt", row(1) == "$", row(1); call turn "CMD1=echo hello", "hello", "a command"; call check "  what was typed, what came, the prompt", row(2) == "> echo hello" & row(3) == "hello" & row(4) == "$", w~text
call turn "CMD1=X=5", "> X=5", "a variable"; call turn "CMD1=cd /tmp", "> cd /tmp", "a directory"; call turn "CMD1=echo $X $(pwd)", "5 /tmp", "both are there in the next command"; call turn "CMD1=false", "> false", "a status"; call turn "CMD1=echo is $?", "is 1", "  that one too"
call check "QP2SHELL of the same user knows nothing of it", sh(a, "echo [$X]") == "[]", sh(a, "echo [$X]"); call turn "CMD1=echo $X $(pwd)", "5 /tmp", "  and leaves the console alone"
call turn "F13", "$", "F13 clears"; call check "  all", row(2) == "", w~text; call turn "CMD1=for i in 1 2 3", ">", "a loop over several lines"; call turn "CMD1=do echo n$i", ">", "  goes on"; call turn "CMD1=done", "n3", "  and runs"
call turn "CMD1=echo 'one", ">", "a quote that is open"; call turn "CMD1=two'", "two", "  is closed"; call turn "CMD1=echo a |", ">", "a pipe"; call turn "CMD1=tr a b", "> tr a b", "  goes on"; call check "  and has its result", w~text~pos("0A"x" b") > 0 | row(lastRow() - 1) == "b", w~text; call turn "CMD1=echo long \", ">", "a line that goes on"; call turn "CMD1=er", "long er", "  joined"
call turn "CMD1=done", "ksh:", "nonsense is told"; call check "  and the shell lives", w~text~pos("-sh ") > 0; call turn "CMD1=nosuch", "not found", "an unknown command"; call turn "CMD1=# a remark", "> # a remark", "a remark"; call turn "CMD1=", "$", "nothing typed"
call turn "F9", "===> #_a_remark", "F9 brings it back"; call turn "F9", "===> nosuch", "  and the one before"; call turn "F13", "nosuch", "what is typed stays"; call turn "", "not found", "  and Enter runs it"
call turn "CMD1=ls /QSYS.LIB", "WRKUSRPRF.CMD", "a long list: its end"; call turn "F17", "ADDAUTLE", "F17: the top"; call turn "F8", "ADDPFM", "F8"; call turn "F7", "ADDAUTLE", "F7"; call turn "F18", "WRKUSRPRF.CMD", "F18: the bottom"
call turn "F13", "$", "clear"; call turn "CMD1=echo" copies("abcdefghi ", 7); call turn "CMD2=x", "> x", "the second row alone"; ignore = w~send("CMD1=echo" copies("0123456789", 6)"; CMD2=" || "0A"x) ; ignore = w~send("CMD1="copies("a", 60))
ignore = w~send("CMD1=L=" || copies("0123456789", 5)); call turn "CMD1=echo ${L}" || copies("abcde", 10), "0123456789", "a line of 100 characters"; call check "  is cut", row(lastRow() - 1) == copies("0123456789", 5) || copies("abcde", 6)~left(28), row(lastRow() - 1); call turn "F11", "wrapped", "F11 lets it go on"; call check "  in the next row", row(lastRow() - 1) == copies("abcde", 10)~substr(29), row(lastRow() - 1); call turn "F11", "cut", "F11 again"
call turn "F6", "spooled file QPRINT", "F6 prints"; f = s~library("QGPL")~find("QPRINT", "*OUTQ")~files~lastItem; call check "  the output", f~name == "QPRINT" & f~lines~toString~pos("0123456789") > 0
say "CL from the console"
call turn "F13", "$", "clear"; call turn "CMD1=system 'CRTDTAARA SHOP/D *CHAR 3 ABC'", "$", "a command"; call turn "CMD1=system 'DSPDTAARA SHOP/D'", "ABC", "  and another"; call turn "CMD1=system 'STRSEU SHOP/QCLSRC ONE'", "ALC0050", "one that wants a display is refused, and the console stays"; call turn "CMD1=system 'CALL QP2TERM'", "ALC0050", "a console in the console"; call turn "F13", "$", "clear"; call turn "CMD1=system 'SIGNOFF'", "ALC0050", "SIGNOFF"; call turn "CMD1=system ""CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'ls')""", "ALC0396", "PASE in PASE"
say "leaving"
call turn "CMD1=Y=7", "$", "a variable"; call turn "F12", "goes back to it", "F12"; call turn "CMDLINE=CALL QP2TERM", "-sh", "back"; call check "  without the old message", w~text~pos("goes back") = 0; call turn "CMD1=echo y$Y", "y7", "  as it was"
v = .As400Session~new(s, "DSP02"); ignore = v~send("USER=EVE"); ignore = v~send("CMDLINE=CALL QP2TERM"); ignore = v~send("CMD1=echo [$Y] $USER $(pwd)"); call check "EVE at another display has a shell of her own", v~text~pos("[] eve /home/EVE") > 0, v~text; ignore = v~send("CMD1=cat /tmp/ann.txt"); call check "  and reads what everybody may read", v~text~pos("mine") > 0; ignore = v~send("CMD1=echo no > /tmp/ann.txt"); call check "  but does not write it", v~text~pos("not authorized") > 0, v~text; call turn "CMD1=cat /tmp/ann.txt", "mine", "ANN has her file"
call turn "CMD1=exit 4", "ended with status 4", "exit"; call check "  the menu", w~text~pos("Main Menu") > 0; call turn "CMDLINE=CALL QP2TERM", "-sh", "a new one"; call turn "CMD1=echo [$Y]", "[]", "  is new"; call turn "F3", "The shell has ended", "F3"
call turn "CMDLINE=CALL QP2TERM PARM('/QOpenSys/usr/bin/ls')", "ALC0397", "another program than the shell"; call turn "CMDLINE=CALL QP2TERM PARM('/QOpenSys/usr/bin/sh')", "-sh", "the shell by name"; call turn "F3", "ended", "F3"
z = .As400Session~new(s, "DSP03"); ignore = z~send("USER=QSECOFR"); ignore = z~send("CMDLINE=CALL QP2TERM"); call check "the security officer sees #", z~text~pos("0A"x" #") > 0, z~text; ignore = z~send("CMD1=PS1='ready> '"); call check "PS1", z~text~pos("ready>") > 0
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
sh: return .s~pase~shell(arg(1), arg(2))[1]~toString("L", "|")
turn: y = .w~send(arg(1)); if arg() = 1 then return; call check arg(3), y == "" & .w~text~pos(arg(2)) > 0, "line" sigl":" y "0A"x || .w~text; return
row: t = .w~text~makeArray("0A"x); r = t[arg(1) + 2]; if r == .nil then return ""; return r~strip
lastRow: do i = 17 to 1 by -1; if row(i) \== "" then return i; end; return 0
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~string~left(2100)~changeStr(copies(" ", 20), "")
  return
::requires "As400System.cls"
::requires "As400Session.cls"
