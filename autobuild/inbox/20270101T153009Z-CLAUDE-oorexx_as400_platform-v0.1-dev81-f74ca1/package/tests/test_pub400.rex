/* test_pub400.rex - the programs for the comparison with a real IBM i (tests/pub400), run here: in PASE, by the same script.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * What is expected is what this platform says.  Where the real machine says something else, the machine is right. */
signal on syntax name absent; ignore = .Package~new("ShellAix.cls"); signal off syntax; signal there
absent: say "PUB400: not run, oorexx_steel_cage_machines with ShellAix.cls is not in the path of ooRexx"; exit 0
there:
.local~checks = 0; .local~bad = 0; parse source . . me; here = filespec("location", me) || "pub400/judge/"
s = .As400System~new(SysTempFileName("/tmp/as400-test-??????")); j = s~newJob("H", "QSECOFR"); ignore = j~do("CRTLIB MYLIB"); ignore = s~pase~shell(j, "mkdir judge")
call SysFileTree here"*", "F.", "FO"; do i = 1 to f.0; x = .stream~new(f.i); t = x~charIn(1, x~chars)~changeStr("sleep 30", ":"); x~close; s~pase~world~file("/home/QSECOFR/judge/"filespec("name", f.i), t, "0755"); end
r = s~pase~shell(j, "sh judge/run.sh"); call check "without a library it says how to call it", r[1]~toString("L", "|")~pos("usage: run.sh LIBRARY") > 0, r[1]
r = s~pase~shell(j, "cd judge; ./run.sh MYLIB"); call check "it runs to its end", r[1]~items > 0 & r[1]~toString("L", "|")~pos("=== 99 end") > 0, r[1]
r = s~pase~shell(j, "cat /home/QSECOFR/judge/answers/raw.txt"); .local~t = r[1]~toString("L", "|")
do w over .array~of("J00 CRTCBLPGM yes", "J30A [000000003.33]", "J30B [-00000001.50]", "J30C [abcd ef     ]", "J30F CPF0818", "'ONE ONE             QGPL'", "J90A|CPF9801", "J90N|CPD0030", "J90V|CPF1070"); call check w, .t~pos(w) > 0; end
call check "the name of the library is not in the answers", .t~pos("MYLIB") = 0 & .t~pos("JLIB") > 0
l = ""; do v over s~library("MYLIB")~find("JLOG", "*FILE")~rows; l = l"|"v[1]; end
do w over .array~of("J10A    018 017.50", "J10B    009 009.99", "J20A 3.33", "J20B .67", "J20C -7", "J20D -8", "J20F -1 -2", "J20G status 103", "J20H status 105", "J20I status 100", "J20J 4 cXYbage [x]"); call check w, l~pos("|"w) > 0, l; end
r = s~pase~shell(j, "/home/QSECOFR/judge/cleanup.sh MYLIB; ls /QSYS.LIB/MYLIB.LIB | wc -l"); call check "and nothing of it stays", r[1][r[1]~items]~strip == "0", r[1]
say .checks "checks," .bad "failed"; exit .bad > 0
check: .local~checks = .checks + 1; if arg(2) then return; .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then do; v = arg(3); if v~isA(.Array) then v = v~toString("L", "|"); say "  got:" v~left(700); end; return
::requires "As400System.cls"
