/* test_ifs.rex - stream files: open, read, write, lseek, close in ILE RPG, the commands, and who may do what.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-ifs-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("ONE", "QSECOFR"); .local~j = j
do c over .array~of("CRTLIB F", "CHGCURLIB F", "CRTSRCPF QRPGLESRC", "CRTSRCPF NOTES", "CRTUSRPRF CLERK", "CRTDIR '/home/fly'", "CRTDIR '/home/fly/data'"); call ok c; end
out = root"/IFS/home/fly/data/"; call host out"Names.csv", "a,b" || "0A"x || "Zo" || "C3AB"x || ",7" || "0A"x || "E282AC"x || "!" || "0A"x
say "directories and names"
call refuses "CRTDIR '/home/fly'", "CPFA0A0"; call refuses "CRTDIR '/no/way'", "CPFA0A9"; call refuses "RMVDIR '/home/fly'", "CPFA0AC"; call shows "WRKLNK '/home/fly/data'", "Names.csv"; call shows "WRKLNK '/HOME/Fly/DATA/names.CSV'", "16 bytes"; call shows "WRKLNK", "tmp"
do v over .array~of("/../../../../etc/passwd", "../../../etc/passwd", "/home/../../etc/passwd", "/etc/passwd", "/home/./../etc/passwd"); call refuses "WRKLNK '" || v || "'", "CPFA0A9"; end
do v over .array~of("/QDLS/F", "/qntc/x"); call refuses "WRKLNK '" || v || "'", "ALC0099"; end; call refuses "WRKLNK '/home/a*b'", "CPFA0A9"
say "a program reads and writes"
pr = .array~of("DCL-PR openIFS INT(10) EXTPROC('open');", "  path POINTER VALUE OPTIONS(*STRING);", "  oflag INT(10) VALUE;", "END-PR;", "DCL-PR readIFS INT(10) EXTPROC('read');", "  fd INT(10) VALUE;", "  buf POINTER VALUE;", "  bytes UNS(10) VALUE;", "END-PR;", "DCL-PR writeIFS INT(10) EXTPROC('write');", "  fd INT(10) VALUE;", "  buf POINTER VALUE;", "  bytes UNS(10) VALUE;", "END-PR;", "DCL-PR seekIFS INT(10) EXTPROC('lseek');", "  fd INT(10) VALUE;", "  off INT(10) VALUE;", "  from INT(10) VALUE;", "END-PR;", "DCL-PR closeIFS INT(10) EXTPROC('close');", "  fd INT(10) VALUE;", "END-PR;", "DCL-S fd INT(10);", "DCL-S got INT(10);", "DCL-S buf CHAR(8);", "DCL-S t CHAR(40);"); .local~pr = pr
call rpg "TEXT", "fd = openIFS('/home/fly/data/names.csv' : 16777217);", "got = readIFS(fd : %ADDR(buf) : 3);", "t = %CHAR(fd) + ' ' + %CHAR(got) + ' ' + %SUBST(buf : 1 : 3);", "DSPLY t;", "got = seekIFS(fd : 8 : 0);", "got = readIFS(fd : %ADDR(buf) : 8);", "t = %CHAR(got) + ' ' + %SUBST(buf : 1 : 1);", "DSPLY t;", "got = readIFS(fd : %ADDR(buf) : 8);", "t = 'end ' + %CHAR(got) + ' ' + %CHAR(closeIFS(fd)) + ' ' + %CHAR(closeIFS(fd));", "DSPLY t;"
call shows "CALL TEXT", "0 3 a,b"; call shows "CALL TEXT", "5 7"; call shows "CALL TEXT", "end 0 0 -1"
call rpg "RAW", "fd = openIFS('/home/fly/data/Names.csv' : 1);", "got = readIFS(fd : %ADDR(buf) : 8);", "IF %SUBST(buf : 4 : 1) = X'0A' AND %SUBST(buf : 1 : 1) = X'61' AND %SUBST(buf : 1 : 1) <> 'a';", "  DSPLY 'as they stand';", "ENDIF;", "got = closeIFS(fd);"; call shows "CALL RAW", "as they stand"
call rpg "OUT", "buf = 'x,y';", "fd = openIFS('/home/fly/data/out.txt' : 16777290);", "got = writeIFS(fd : %ADDR(buf) : 3);", "buf = X'25';", "got = got + writeIFS(fd : %ADDR(buf) : 1);", "got = closeIFS(fd);", "fd = openIFS('/home/fly/data/out.txt' : 258);", "buf = X'7A';", "got = writeIFS(fd : %ADDR(buf) : 1);", "got = closeIFS(fd);"
call ok "CALL OUT"; call check "written as UTF-8, and one byte behind it", bytes(out"out.txt") == "x,y" || "0A"x || "z", bytes(out"out.txt")~c2x; call ok "CALL OUT"; call check "O_TRUNC begins anew", bytes(out"out.txt")~length = 5
say "what goes wrong is -1, and the job log says why"
do v over .array~of("'/home/fly/none.txt' : 1|not there", "'/home/fly/data' : 1|directory", "'/home/fly/data/out.txt' : 10 + 16|already", "'/home/fly/data/out.txt' : 3|one of O_RDONLY", "'/no/x' : 10|not there"); parse var v a "|" b; call rpg "BADLY", "fd = openIFS("a");", "t = 'fd ' + %CHAR(fd);", "DSPLY t;"; call shows "CALL BADLY", "fd -1"; call shows "DSPJOBLOG", b; end
do v over .array~of("'/home/fly/data/out.txt' : 33|O_CCSID", "'/home/fly/data/out.txt' : 513|not modelled", "'/QSYS.LIB/F.LIB/X.FILE' : 1|another file system"); parse var v a "|" b; call rpg "BADLY", "fd = openIFS("a");"; call refuses "CALL BADLY", "RPG9001"; call shows "DSPJOBLOG", b; end
call rpg "WHY", "got = 9;", "t = %SUBST(buf : got : 1);"; call refuses "CALL WHY", "RPG9001"; call shows "DSPJOBLOG", "outside of the string"
say "who may"
c = s~newJob("TWO", "CLERK"); ignore = c~do("ADDLIBLE F"); .local~j = c; call refuses "RMVLNK '/home/fly/data/out.txt'", "CPFA09C"; call ok "CRTDIR mine"~changeStr("mine", "'/tmp/mine'"); call refuses "CRTDIR 'here'", "CPFA0A9"
call ok "CPYTOSTMF FROMMBR('/QSYS.LIB/F.LIB/QRPGLESRC.FILE/RAW.MBR') TOSTMF('/tmp/mine/raw.txt')"; call refuses "CPYTOSTMF FROMMBR('/QSYS.LIB/F.LIB/QRPGLESRC.FILE/RAW.MBR') TOSTMF('/home/fly/data/out.txt') STMFOPT(*REPLACE)", "CPFA09C"; call shows "WRKLNK '/tmp/mine'", "CLERK"; .local~j = j
call ok "RMVLNK '/tmp/mine/raw.txt'"; call ok "RMVDIR '/tmp/mine'"
say "the directories on the way; since v0.1-dev82"
call unix j, "mkdir -p /www/open/sub /www/shut/deep /www/list; echo o > /www/open/o; echo s > /www/shut/s; echo d > /www/shut/deep/d; echo l > /www/list/l; echo w > /www/open/w; chmod 666 /www/open/w /www/shut/s /www/shut/deep/d; chmod 700 /www/shut; chmod 755 /www/open /www/list; chmod 777 /www/open/sub", ""
.local~j = c; call ok "DSPF '/www/open/o'"; call refuses "DSPF '/www/shut/s'", "CPFA09C"; call refuses "DSPF '/www/shut/deep/d'", "CPFA09C"; call refuses "DSPF '/www/shut/nothing'", "CPFA09C"; call refuses "WRKLNK '/www/shut'", "CPFA09C"; call ok "WRKLNK '/www/open'"
call refuses "CRTDIR '/www/open/mine'", "CPFA09C"; call refuses "RMVLNK '/www/open/w'", "CPFA09C"; call refuses "CPYTOSTMF FROMMBR('/QSYS.LIB/F.LIB/QRPGLESRC.FILE/RAW.MBR') TOSTMF('/www/open/new.txt')", "CPFA09C"; call ok "CPYTOSTMF FROMMBR('/QSYS.LIB/F.LIB/QRPGLESRC.FILE/RAW.MBR') TOSTMF('/www/open/w') STMFOPT(*REPLACE)"; call ok "CRTDIR '/www/open/sub/hers'"; call ok "RMVDIR '/www/open/sub/hers'"; call refuses "RMVDIR '/www/open/sub'", "CPFA09C"
call unix c, "ls /www/shut; cat /www/shut/s; cat /www/open/o", "o"; call unix c, "echo n > /www/shut/n", "/www/shut/n:"; call unix c, "echo n > /www/open/n", "/www/open/n:"; call unix c, "rm /www/open/w", "It stays"; call unix c, "echo x > /www/open/sub/x; cat /www/open/sub/x", "x"; call check "nothing was left", \SysIsFile(root"/IFS/www/shut/n") & \SysIsFile(root"/IFS/www/open/n") & SysIsFile(root"/IFS/www/open/w") & SysIsFile(root"/IFS/www/open/sub/x")
.local~j = j; call ok "DSPF '/www/shut/s'"; call unix j, "cat /www/shut/deep/d; chmod 711 /www/shut", "d"; .local~j = c; call ok "DSPF '/www/shut/s'"; call refuses "WRKLNK '/www/shut'", "CPFA09C"; .local~j = j
call ok "CRTUSRPRF DORA"; call unix j, "chmod 755 /home", ""; d = s~newJob("D", "DORA"); call unix d, "pwd; echo m > f; cat f", "/home/DORA"; call check "the home of a user is made in a /home that is not open to her", SysIsFile(root"/IFS/home/DORA/f"); .local~j = d; call refuses "CRTDIR '/home/other'", "CPFA09C"; .local~j = j
say "members"
call ok "CPYFRMSTMF FROMSTMF('/home/fly/data/names.csv') TOMBR('/QSYS.LIB/F.LIB/NOTES.FILE/N.MBR')"; m = s~library("F")~find("NOTES", "*FILE")~member("N"); call check "three lines", m~items = 3 & m[1] == "a,b", m~items
call refuses "CPYFRMSTMF FROMSTMF('/home/fly/data/names.csv') TOMBR('/QSYS.LIB/F.LIB/NOTES.FILE/N.MBR')", "CPFA0A0"; call ok "CPYFRMSTMF FROMSTMF('/home/fly/data/names.csv') TOMBR('/QSYS.LIB/F.LIB/NOTES.FILE/N.MBR') MBROPT(*ADD)"; call check "six", s~library("F")~find("NOTES", "*FILE")~member("N")~items = 6
ignore = c~do("CRTDIR '/tmp/hers'"); s~powerDown; address system "mv '"root"' '"root"2'"; root = root"2"; s = .As400System~new(root); .local~s = s; j = s~newJob("ONE", "QSECOFR"); .local~j = j
call shows "WRKLNK '/home/fly/data'", "out.txt"; call check "the owner is known after the folder was moved", j~do("WRKLNK '/tmp'")~text~pos("CLERK") > 0, j~do("WRKLNK '/tmp'")~text; s~powerDown
address system "rm -r '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0

unix: r = .s~pase~shell(arg(1), arg(2)); t = r[1]~makeString("L", "|"); call check "$" arg(2), t~pos(arg(3)) > 0 | arg(3) == "" & t == "", t; return
host: procedure; s = .stream~new(arg(1)); s~open("write replace"); s~charOut(arg(2)); s~close; return
bytes: procedure; s = .stream~new(arg(1)); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
rpg: procedure; n = arg(1); l = .array~of("**FREE", "CTL-OPT DFTACTGRP(*NO);"); l~appendAll(.pr); do i = 2 to arg(); l~append(arg(i)); end; l~append("*INLR = *ON;"); .s~library("F")~find("QRPGLESRC", "*FILE")~put(n, l); call ok "CRTBNDRPG" n; return
ok: procedure; parse arg c; o = .j~do(c); call check "  ok:" c, o~ok, o~text; return
refuses: procedure; c = arg(1); o = .j~do(c); m = "nothing"; if o~message \== .nil then m = o~message~id; call check "  " || arg(2) || ":" c, m == arg(2), m o~text; return
shows: procedure; o = .j~do(arg(1)); call check "  " || arg(1) "shows" arg(2), o~text~pos(arg(2)) > 0, o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~right(400)~strip
  return
::requires "As400Session.cls"
