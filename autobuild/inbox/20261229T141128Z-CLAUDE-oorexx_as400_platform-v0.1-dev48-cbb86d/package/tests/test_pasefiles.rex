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
s~powerDown; address system "rm -rf '"root"'"; say; say .checks "checks," .bad "failed"; exit .bad > 0
sh: r = .s~pase~shell(.j, arg(1)); call check arg(1), r[1]~toString("L", "|") == arg(2), "line" sigl":" r[1]~toString("L", "|"); return
same: call check arg(1), arg(2) == arg(3), "line" sigl":" arg(2); return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~string~left(500)
  return
::requires "As400System.cls"
::requires "As400Pase.cls"
