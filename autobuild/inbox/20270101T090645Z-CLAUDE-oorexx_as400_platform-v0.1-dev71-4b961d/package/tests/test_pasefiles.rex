/* test_pasefiles.rex - the door through which a program in PASE asks for files and directories, asked directly: links, the root, the libraries, other users.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6); the ten methods that are asked: Claude (Fable 5.2), with changes. */
if SysSearchPath("REXX_PATH", "ShellAix.cls") == "" | SysSearchPath("REXX_PATH", "AsmMachines.cls") == "" then do; say "NOT RUN: PASE needs oorexx_steel_cage_machines and oorexx_asm_machine.  0 checks."; exit 0; end
.local~checks = 0; .local~bad = 0; root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j
do c over .array~of("CRTLIB SHOP", "CRTSRCPF SHOP/QCLSRC", "CRTUSRPRF USRPRF(BOB) PASSWORD(*NONE)", "CRTUSRPRF USRPRF(EVE) PASSWORD(*NONE)"); o = j~do(c); call check c, o~ok, o~text; end
s~library("SHOP")~find("QCLSRC", "*FILE")~put("ONE", .array~of("PGM"))
call sh "mkdir -p /tmp/w/sub/deep; printf hello > /tmp/w/a.txt; printf x > /tmp/w/sub/b; ln -s /QSYS.LIB/SHOP.LIB /tmp/w/lib; ln -s sub /tmp/w/way; ln -s nowhere /tmp/w/none; cd /tmp/w", ""
w = s~pase~world; d = .As400PaseFiles~new(w, j); .local~d = d
say "what a file is"
r = d~status("a.txt", .true); call check "a file: kind, bytes, rights", r[1] r[2] == "f 5" & r[8] = 1, r~toString("L", " "); r = d~status("way", .true); call check "a link, followed", r[1] == "d"; r = d~status("way", .false); call check "  and not followed", r[1] r[2] == "l 3", r~toString("L", " ")
call same "the same file has one number, by any way", d~status("/tmp/w/sub/b", .true)[7], d~status("way/../sub/b", .true)[7]; call same "  and through a link", d~status("way/b", .true)[7], d~status("sub/b", .true)[7]
call same "nothing there", d~status("no", .true), -2; call same "a link to nothing", d~status("none", .true), -2; call same "an empty name", d~status("", .true), -2; call same "a descriptor that is not open", d~statusOf(9), -9
fd = d~open("sub", 0, 0); n = d~entries(fd); call check "a directory", n~items = 2, n~items; call same "  is not read as a file", d~read(fd, 10)[1], -21; call same "  nor written", d~open("sub", 1, 0), -21; call same "a file is no directory", d~open("a.txt", 16384, 0), -20; call same "  and has no entries", d~entries(d~open("a.txt", 0, 0)), -20
say "changes"
call same "mkdir", d~makeDirectory("new", 493), 0; call same "  twice", d~makeDirectory("new", 493), -17; call same "  on a link to nothing", d~makeDirectory("none", 493), -17; call same "  without a parent", d~makeDirectory("x/y", 493), -2; call same "  without a name", d~makeDirectory("", 493), -2
call same "rmdir of what is not empty", d~removeDirectory("sub"), -39; call same "  of a file", d~removeDirectory("a.txt"), -20; call same "  of a link", d~removeDirectory("way"), -20; call same "  where one stands", d~removeDirectory("/tmp/w"), -16; call same "  the root", d~removeDirectory("/"), -16; call same "  of an empty one", d~removeDirectory("new"), 0
call same "rename a directory", d~rename("sub", "moved"), 0; call same "  what was open is open under its new name", d~entries(fd)~items, 2; call check "  with all in it", w~node("moved/b")["data"] == "x" & w~exists("moved/deep") & \w~present("sub")
call same "  into itself", d~rename("moved", "moved/deep/x"), -22; call same "  onto a file", d~rename("moved", "a.txt"), -20; call same "a file onto a directory", d~rename("a.txt", "moved"), -21; call same "the root", d~rename("/", "/tmp/w/root"), -16; call check "  still stands", w~isDir("/") & w~exists("/tmp/w/a.txt"); call same "onto the root", d~rename("moved", "/"), -16
call same "a file over a file", d~rename("a.txt", "moved/b"), 0; call same "  the new one wins", w~node("moved/b")["data"], "hello"; call same "rename a link: the link, not what it shows", d~rename("way", "path"), 0; call same "  it is a link yet", d~link("path"), "sub"; call same "  a file is none", d~link("moved/b"), -22
say "the libraries, also by a link and in small letters"
do x over .array~of("/QSYS.LIB/NEW.LIB", "/tmp/w/lib/X", "lib/../NEW", "/QSYS.LIB/SHOP.LIB/QCLSRC.FILE/D"); call same "mkdir" x, d~makeDirectory(x, 493), -13; end
call same "rmdir of a library", d~removeDirectory("/QSYS.LIB/SHOP.LIB"), -13; call same "a file into a library by a link", d~rename("moved/b", "/tmp/w/lib/B.PGM"), -13; call same "a member out of it", d~rename("lib/QCLSRC.FILE/ONE.MBR", "one"), -13; call check "  it is there yet", w~exists("/QSYS.LIB/SHOP.LIB/QCLSRC.FILE/ONE.MBR") & w~node("moved/b")["data"] == "hello"
call same "a file made in a library by a link", d~open("lib/X.PGM", 65, 420), -13; call same "a library is a directory", d~status("lib", .true)[1], "d"; call same "/QSYS.LIBRARY is none", d~makeDirectory("/QSYS.LIBRARY", 493), 0; call same "  gone again", d~removeDirectory("/QSYS.LIBRARY"), 0
say "where one stands"
call same "chdir", d~change("moved/deep"), 0; call same "getcwd", d~current, "/tmp/w/moved/deep"; call same "chdir to a file", d~change("../b"), -20; call same "  to nothing", d~change("no"), -2; call same "  to no name", d~change(""), -2; call same "the directory above gets another name", d~rename("/tmp/w/moved", "/tmp/w/sub"), 0; call same "  one goes along", d~current, "/tmp/w/sub/deep"
d~closeAll; call same "the shell stands where it stood", w~cwd, "/tmp/w"; e = .As400PaseFiles~new(w, j); ignore = e~change("/"); ignore = e~rename("/tmp/w", "/tmp/v"); e~closeAll; call same "  also when its directory has a new name", w~cwd, "/tmp/v"
w~mkdir("/tmp/gone"); w~cwd = "/tmp/gone"; e = .As400PaseFiles~new(w, j); ignore = e~change("/"); call same "the program removes it", e~removeDirectory("/tmp/gone"), 0; e~closeAll; call same "  then the shell stands above it", w~cwd, "/tmp"
call sh "cat /tmp/v/sub/b; ls /tmp/v", "hellolib|none|path|sub"; s~powerDown; s = .As400System~new(root); .local~s = s; j = s~newJob("H", "QSECOFR"); .local~j = j; call sh "cat /tmp/v/sub/b", "hello"
say "who, when, and chance"
w = s~pase~world; d = .As400PaseFiles~new(w, j); call same "the security officer is 0", d~userId, 0; call same "the number of the process is that of the job", d~processId, j~number + 0; call check "random bytes are other ones each time", d~random(16) \== d~random(16) & d~random(16)~length = 16
t = d~now; numeric digits 20; call check "the time is that of today, in UTC", abs(t[1] - date("T")) < 86400 & t[2] >= 0 & t[2] < 1000000000, t[1] t[2]; w~file("/tmp/fresh", "x"); call same "a file that was made just now belongs to who made it", d~status("/tmp/fresh", .true)[4], d~userId
b = s~newJob("B", "BOB"); .local~j = b; call sh "printf mine > /tmp/bob.txt; chmod 644 /tmp/bob.txt", ""; d = .As400PaseFiles~new(s~pase~world, b); n = d~userId; call check "BOB has a number of his own", n >= 100 & d~status("/tmp/bob.txt", .true)[4] = n, n d~status("/tmp/bob.txt", .true)[4]
x = s~newJob("E", "EVE"); .local~j = x; call sh "printf evil > /tmp/evil.txt", ""; w = s~pase~world; d = .As400PaseFiles~new(w, x); call check "EVE another one, and BOB's file has his", d~userId \= n & d~status("/tmp/bob.txt", .true)[4] = n
ignore = d~rename("/tmp/evil.txt", "/tmp/bob.txt"); o = s~pase~shell(x, "true"); .local~j = b; call sh "cat /tmp/bob.txt", "mine"; .local~j = x; ignore = s~pase~shell(x, "true"); ignore = d~rename("/tmp/bob.txt", "/tmp/mine.txt"); ignore = s~pase~shell(x, "true"); .local~j = b; call sh "cat /tmp/bob.txt", "mine"
say "owners, links, times"
.local~j = b; call sh "printf open > /tmp/open.txt; chmod 666 /tmp/open.txt; ln -s /QSYS.LIB/SHOP.LIB /tmp/lib2", ""; .local~j = x; o = s~pase~shell(x, "chmod 600 /tmp/open.txt"); call check "who may write a file is not its owner: chmod is refused", o[1]~toString~pos("only the owner") > 0, o[1]~toString; call sh "echo more >> /tmp/open.txt; cat /tmp/open.txt", "openmore"
.local~j = b; call sh "ls -l /tmp/open.txt | cut -c1-10; chmod 600 /tmp/open.txt; ls -l /tmp/open.txt | cut -c1-10", "-rw-rw-rw-|-rw-------"
w = s~pase~world; d = .As400PaseFiles~new(w, b, s~pase); if d~hasMethod("MAKELINK") then do; call same "a link made by a program", d~makeLink("bob.txt", "/tmp/one.lnk"), 0; call same "  twice", d~makeLink("bob.txt", "/tmp/one.lnk"), -17; call same "  into a library", d~makeLink("x", "/QSYS.LIB/SHOP.LIB/X"), -13; call same "  into a library through a link", d~makeLink("x", "/tmp/lib2/X"), -13; call same "  without a name", d~makeLink("x", ""), -2; call same "  to nothing", d~makeLink("", "/tmp/two.lnk"), -2
  call same "the rights of a library object", d~rights("/tmp/lib2/QCLSRC.FILE", 511), -1; call same "a file cut", d~resize("/tmp/bob.txt", 2), 0; call same "  has its bytes", w~node("/tmp/bob.txt")["data"], "mi"; call same "  below nothing", d~resize("/tmp/bob.txt", -1), -22; call same "  a directory", d~resize("/tmp", 0), -21
  f1 = d~open("/tmp/bob.txt", 0, 0); f2 = d~duplicate(f1); ignore = d~read(f1, 1); call same "two numbers, one place", d~read(f2, 1)[2], "i"; ignore = d~close(f1); call check "  one closed, the other open", d~read(f1, 1)[1] = -9 & d~read(f2, 1)[1] = 0; call same "a number that is not open", d~duplicate(77), -9; end
t = d~now[1]; call check "a file that was written now", abs(d~status("/tmp/bob.txt", .true)[6] - t) < 60, d~status("/tmp/bob.txt", .true)[6]; address system "touch -d '2001-02-03 04:05:06 UTC' '"s~streams~find("/tmp/open.txt", b)[1]"'"; call same "a file of 2001 has the time of the disk", d~status("/tmp/open.txt", .true)[6], 981173106
call check "a library says when it was changed", abs(d~status("/QSYS.LIB/SHOP.LIB", .true)[6] - t) < 600 & abs(d~status("/QSYS.LIB/SHOP.LIB/QCLSRC.FILE", .true)[6] - t) < 600, d~status("/QSYS.LIB/SHOP.LIB", .true)[6]
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
sh: r = .s~pase~shell(.j, arg(1)); call check arg(1), r[1]~toString("L", "|") == arg(2), "line" sigl":" r[1]~toString("L", "|"); return
same: call check arg(1), arg(2) == arg(3), "line" sigl":" arg(2); return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~string~left(500)
  return
::requires "As400System.cls"
::requires "As400Pase.cls"
