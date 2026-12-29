/* test_pase.rex - PASE for i and the integrated file system: the virtual AIX machine, the ppc64 chip and the platform together.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The program for the chip is tests/witness/pase_door.c of oorexx_asm_machine; its bytes stand below as hexadecimal. */
.local~checks = 0; .local~bad = 0
signal on syntax name absent; ignore = .Package~new("ShellAix.cls"); signal off syntax; signal there
absent: say "PASE: not run, oorexx_steel_cage_machines with ShellAix.cls is not in the path of ooRexx"; exit 0
there:
root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
call ok "CRTLIB SHOP"; call ok "CHGCURLIB SHOP"; call ok "CRTSRCPF QCLSRC"; call ok "CRTDTAARA DTAARA(SHOP/COUNT) TYPE(*DEC) LEN(5 0) VALUE(7)"
.s~library("SHOP")~find("QCLSRC", "*FILE")~put("HELLO", .array~of("PGM", "SNDPGMMSG MSG('hello from CL')", "ENDPGM"), "CLP", "A greeting")
say "the Korn shell of PASE"
call sh "echo $0 $SHELL; uname -s; pwd", "ksh /QOpenSys/usr/bin/sh|OS400|/home/QSECOFR"
call sh "nosuch", "ksh: nosuch:  not found.", 127
call sh "print -n 'a\tb'; echo", "a" || "09"x || "b"
call sh "lssrc -a", "ksh: lssrc:  not found.", 127
call sh "cd /tmp && echo one > a.txt && echo two >> a.txt && wc -l < a.txt && cat a.txt | tr a-z A-Z", "2|ONE|TWO"
call sh "echo 'echo \""script $1\""' > /tmp/s.sh; chmod +x /tmp/s.sh; /tmp/s.sh arg", '"script arg"' 
call sh "whence -v system; ls /QOpenSys", "system is /QOpenSys/usr/bin/system|QIBM|etc|pkgs|usr|var"
say "the libraries as /QSYS.LIB"
call sh "ls /QSYS.LIB/SHOP.LIB", "COUNT.DTAARA|QCLSRC.FILE"
call sh "cat /QSYS.LIB/SHOP.LIB/QCLSRC.FILE/HELLO.MBR | head -2", "PGM|SNDPGMMSG MSG('hello from CL')"
call sh "sed 's/hello/good day/' /QSYS.LIB/SHOP.LIB/QCLSRC.FILE/HELLO.MBR > /QSYS.LIB/SHOP.LIB/QCLSRC.FILE/DAY.MBR", ""
m = .s~library("SHOP")~find("QCLSRC", "*FILE")~member("DAY"); call check "a member that PASE wrote is a member", m \== .nil & m[2] == "SNDPGMMSG MSG('good day from CL')", m
call sh "rm /QSYS.LIB/SHOP.LIB/QCLSRC.FILE/DAY.MBR", ""; call check "and one that it removed is gone", .s~library("SHOP")~find("QCLSRC", "*FILE")~member("DAY") == .nil
call sh "echo x > /QSYS.LIB/SHOP.LIB/NEW.DTAARA", "/QSYS.LIB/SHOP.LIB/NEW.DTAARA: only a member of a source file can be written in /QSYS.LIB; nothing was kept"
call check "an object is not made by writing a file", .s~library("SHOP")~find("NEW", "*DTAARA") == .nil
say "from PASE to CL, and back"
call sh "system 'CRTCLPGM PGM(SHOP/HELLO) SRCFILE(SHOP/QCLSRC)' > /dev/null && system 'CALL SHOP/HELLO'", "hello from CL"
call sh "system 'DSPDTAARA SHOP/COUNT' | grep -c ""'7'""", "1"
call sh "system 'DLTLIB NOWHERE'; echo status $?", "status 255|CPF2110: There is no library NOWHERE."
call sh "system ""CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'echo deep')""; echo status $?", "status 255|ALC0396: PASE is in use by this job already: a command of PASE that calls CL cannot start PASE again."
call shows "CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'echo ""it''s fine""; echo $HOME')", "it's fine"; call shows "CALL QP2SHELL PARM('/QOpenSys/usr/bin/uname' '-s')", "OS400"
call refuses "CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'exit 3')", "CPFB9C0", "an exit status that is not 0 is an escape"
call refuses "CALL QP2TERM", "ALC0397", "QP2TERM is refused by name"; call refuses "CALL QP2SHELL", "MCH0802", "QP2SHELL without a path"
say "the integrated file system in CL"
call ok "MKDIR '/home/shop'"; call refuses "MKDIR '/home/shop'", "CPFA0A0", "a directory that is there"; call shows "MKDIR 'shop'", "/home/QSECOFR/shop"
call ok "CPYTOSTMF FROMMBR('/QSYS.LIB/SHOP.LIB/QCLSRC.FILE/HELLO.MBR') TOSTMF('/home/shop/hello.clp')"; call shows "DSPF '/home/shop/hello.clp'", "SNDPGMMSG MSG('hello from CL')"
call refuses "CPYTOSTMF FROMMBR('/QSYS.LIB/SHOP.LIB/QCLSRC.FILE/HELLO.MBR') TOSTMF('/home/shop/hello.clp')", "CPFA0A0", "STMFOPT(*NONE) does not write over a file"
call sh "sed 's/hello/copied/' /home/shop/hello.clp > /home/shop/c.clp", ""; call ok "CPYFRMSTMF FROMSTMF('/home/shop/c.clp') TOMBR('/QSYS.LIB/SHOP.LIB/QCLSRC.FILE/COPIED.MBR')"
call check "CPYFRMSTMF made the member", .s~library("SHOP")~find("QCLSRC", "*FILE")~member("COPIED")[2] == "SNDPGMMSG MSG('copied from CL')"
call refuses "CPYFRMSTMF FROMSTMF('/home/shop/c.clp') TOMBR('/QSYS.LIB/SHOP.LIB/NOFILE.FILE/X.MBR')", "CPFA0A9", "a source file that is not there"
call shows "WRKLNK '/home/shop'", "hello.clp"; call shows "WRKLNK '/QSYS.LIB/SHOP.LIB'", "QCLSRC.FILE"; call shows "WRKLNK '/QSYS.LIB/SHOP.LIB/QCLSRC.FILE'", "MBR"
call refuses "RMVDIR '/home/shop'", "CPFA0AC", "a directory that is not empty"; call ok "RMVLNK '/home/shop/c.clp'"; call refuses "DSPF '/home/shop/c.clp'", "CPFA0A9", "a removed link"
call refuses "RMVDIR '/QSYS.LIB/SHOP.LIB'", "CPFA0A2", "a library is not removed as a directory"; call refuses "DSPF '/QSYS.LIB/SHOP.LIB/COUNT.DTAARA'", "CPFA0A2", "an object is no stream of bytes"
say "a program for the processor"
.s~pase~world~file("/home/shop/upper", x2c(.resources~elf~makeString("L", "")), "0755")
call sh "echo /home/shop/hello.clp | /home/shop/upper | head -2; cat /tmp/count.txt", "PGM|SNDPGMMSG MSG('HELLO FROM CL')|42"
call sh "echo /QSYS.LIB/SHOP.LIB/QCLSRC.FILE/COPIED.MBR | /home/shop/upper | sed -n 2p", "SNDPGMMSG MSG('COPIED FROM CL')"
call sh "echo /nowhere | /home/shop/upper; echo status $?", "cat: cannot open /nowhere|status 2"
call sh "/home/shop/upper x", "ksh: /home/shop/upper: arguments do not reach a program for the processor yet (standard input does); nothing was done", 126
.s~pase~world~file("/home/shop/aixpgm", "01F7"x || copies("00"x, 40), "0755"); r = .s~pase~shell(.j, "/home/shop/aixpgm")
call check "an XCOFF program of AIX is refused by name", r[2] = 126 & r[1][1]~pos("an XCOFF program of AIX") > 0, r[1][1]
call sh "chmod -x /home/shop/upper; /home/shop/upper", "ksh: /home/shop/upper: cannot execute", 126
say "RPG, CL and PASE have the same files, on the disk"                                       /* from here to the next say: Claude (Opus 5.6) */
call ok "CRTSRCPF QRPGLESRC"; .s~library("SHOP")~find("QRPGLESRC", "*FILE")~put("WR", .array~of("**FREE", "CTL-OPT DFTACTGRP(*NO);", "DCL-PR openIFS INT(10) EXTPROC('open');", "  path POINTER VALUE OPTIONS(*STRING);", "  oflag INT(10) VALUE;", "END-PR;", "DCL-PR writeIFS INT(10) EXTPROC('write');", "  fd INT(10) VALUE;", "  buf POINTER VALUE;", "  bytes UNS(10) VALUE;", "END-PR;", "DCL-S fd INT(10);", "DCL-S n INT(10);", "DCL-S buf CHAR(8) INZ('from RPG');", "fd = openIFS('/home/shop/rpg.txt' : 16777290);", "n = writeIFS(fd : %ADDR(buf) : 8);", "*INLR = *ON;")); call ok "CRTBNDRPG WR"; call ok "CALL WR"
call sh "cat /home/shop/rpg.txt; echo; printf 'from PASE' > /home/shop/rpg.txt", "from RPG"; call shows "DSPF '/home/shop/rpg.txt'", "from PASE"; call check "  and it is on the disk at once", SysIsFile(root"/IFS/home/shop/rpg.txt")
i = .s~streams; i~keep(i~find("/tmp/b", .j), "0100FF"x); call sh "wc -c < /tmp/b; ln -s /home/shop/rpg.txt /tmp/l; cat /tmp/l; echo", "3|from PASE"; call sh "mkdir -p /QOpenSys/pkgs/mine; echo 1 > /QOpenSys/pkgs/mine/f", ""
call sh "ln -s /etc/passwd /tmp/out; cat /tmp/out", "cat: /tmp/out: No such file or directory", 1; call sh "cat ../../../../../../etc/passwd", "cat: ../../../../../../etc/passwd: No such file or directory", 1
call sh "echo x > '/tmp/a\b'", "/tmp/a\b: 'a\b' is no name of a file here. Nothing was kept."; call sh "ls /tmp | grep -c b", "1"
call sh "echo secret > /home/shop/secret; chmod 600 /home/shop/secret; ls -l /home/shop/secret | cut -c1-10", "-rw-------"
call ok "CRTUSRPRF BERT"; b = .s~newJob("B", "BERT"); r = .s~pase~shell(b, "cat /home/shop/secret; cat /home/shop/rpg.txt; echo; echo mine > /home/shop/rpg.txt; rm /home/shop/hello.clp; echo b > /tmp/bert; chmod 666 /tmp/bert"); t = r[1]~makeString("L", "|")
call check "another user: what he may not read is not there", t~pos("secret: No such file") > 0 & t~pos("from PASE") > 0, t; call check "  what he may not change stays", t~pos("BERT is not authorized to change /home/shop/rpg.txt") > 0 & t~pos("hello.clp: User BERT") > 0, t; call check "  it is as it was", .j~do("DSPF '/home/shop/rpg.txt'")~text~pos("from PASE") > 0 & SysIsFile(root"/IFS/home/shop/hello.clp")
r = .s~pase~shell(b, "rm -rf / 2>/dev/null; echo done"); call check "rm -rf / of another user takes nothing of ours", SysIsFile(root"/IFS/home/shop/hello.clp") & SysIsFile(root"/IFS/home/shop/secret") & .s~library("SHOP")~find("QCLSRC", "*FILE") \== .nil, r[1]~items
call sh "cat /home/shop/secret; ls /tmp | grep -c .; /QOpenSys/usr/bin/uname -s", "secret|7|OS400"
s2 = .As400System~new(root); j2 = s2~newJob("H", "QSECOFR"); r = s2~pase~shell(j2, "cat /tmp/l; echo; cat /QOpenSys/pkgs/mine/f; ls -l /home/shop/secret | cut -c1-10; wc -c < /tmp/b"); call check "all of it is there after a crash, without a power down", r[1]~makeString("L", "|") == "from PASE|1|-rw-------|3", r[1]~makeString("L", "|"); drop s2
call ok "RMVLNK '/tmp/b'"; call sh "ls /tmp/b", "ls: cannot access '/tmp/b': No such file or directory", 2
say "another user, and an IPL"
call ok "CRTUSRPRF USRPRF(ANNA) PASSWORD(*NONE)"; call ok "GRTOBJAUT OBJ(SHOP/QCLSRC) OBJTYPE(*FILE) USER(*PUBLIC) AUT(*EXCLUDE)"; a = .s~newJob("A", "ANNA")
r = .s~pase~shell(a, "pwd; whoami; cat /QSYS.LIB/SHOP.LIB/QCLSRC.FILE/HELLO.MBR; ls /QSYS.LIB/SHOP.LIB"); t = r[1]~makeString("L", "|")
call check "her own home, and no member of a file she may not read", t~pos("/home/ANNA|anna|") = 1 & t~pos("No such file") > 0 & t~pos("QCLSRC.FILE") > 0, t
r = .s~pase~shell(a, "system 'DLTF SHOP/QCLSRC'"); call check "CL from PASE runs with her authority", r[2] = 255 & .s~library("SHOP")~find("QCLSRC", "*FILE") \== .nil, r[1]~makeString("L", "|")
.s~powerDown; s = .As400System~new(root); .local~s = s; .local~j = s~newJob("H", "QSECOFR")
call shows "DSPF '/home/shop/hello.clp'", "SNDPGMMSG MSG('hello from CL')"; call sh "ls /tmp", "a.txt|bert|count.txt|l|out|s.sh"
.s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
sh: r = .s~pase~shell(.j, arg(1)); st = 0; if arg(3, "E") then st = arg(3); t = r[1]~makeString("L", "|"); call check "$" arg(1), t == arg(2) & r[2] = st, "line" sigl":" t "["r[2]"]"; return
shows: o = .j~do(arg(1)); call check arg(1) "->" arg(2), o~text~pos(arg(2)) > 0, "line" sigl":" o~text; return
ok: o = .j~do(arg(1)); call check arg(1), o~ok, "line" sigl":" o~text; return
refuses: o = .j~do(arg(1)); id = ""; if o~message \== .nil then id = o~message~id; call check arg(3), id == arg(2), "line" sigl":" o~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
::requires "As400System.cls"
::resource elf
7F454C460202010000000000000000000002001500000001000000001000000000000000000000400000000000000608000000020040003800030040
00040003000000010000000700000000000002000000000010000000000000001000000000000000000003E800000000000003E80000000000000100
6474E5520000000400000000000002000000000010000000000000001000000000000000000003E800000000000003E800000000000000016474E551
000000060000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000003C4C0001384283E0FB41FFD0FB61FFD83881FF5038A0007F38600000
38000003FB81FFE0FBA1FFE8FBC1FFF04400000240E300087C6300D03BC000002C23000038A00000408100347C6903A638C1FF4F6000000060000000
60000000600000008CE600012807000A4182001038A500014200FFF07C651B787FC429AE7C8323783880000038A00000380000054400000240E30008
7C6300D07C7E1B782C2300003F62FFFF408000903BBB7FC838A0001138600001380000043B81FF4F389D00114400000240E300087C6300D038600000
8C9C000138630001280400004082FFF438A3FFFF3881FF5038600001380000044400000240E300087C6300D07FA4EB7838A000013860000138000004
4400000240E300087C6300D03880000038A0000038600002380000014400000240E300087C6300D03881FF1038A000407FC3F3783800000344000002
40E300087C6300D02C230000408100903BA1FF0F7C651B783B4000003B800001480000446000000038600001380000044400000240E300087C6300D0
7F45D21438A000407FC3F378380000034400000240E300087C6300D07C651B782C23000040810040282500017C65E05E7C6903A67FA3EB7848000008
4240FFB08CC3000138E6FF9F54E7063E280700194181FFEC38C6FFE098C300004BFFFFE03B4000003B81FF107FC3F3783880000038A0000038000013
4400000240E300087C6300D03BBB7FC838A000057FC3F378380000037F84E3784400000240E300087C6300D07C651B78386000013800000444000002
40E300087C6300D03B7D00027FA4EB7838A0000138600001380000044400000240E300087C6300D03880000038A000007FC3F3783800000644000002
40E300087C6300D03880024138A001A47F63DB78380000054400000240E300087C6300D07C7E1B783C6033333C80199938A000033800000460633333
608499997863100A788400CA6463CCCC648499996063CCCD6084999A7C7A18127863E8C27C8320121C84000A7C8418501C63000A608400309881FF10
7F84E3787C63D050606300309861FF113860000A9861FF127FC3F3784400000240E300087C6300D03880000038A000007FC3F3783800000644000002
40E300087C6300D038600063380000064400000240E300087C6300D02C23FFF740820020389D002338A0001338600001380000044400000240E30008
7C6300D03880000038A0000038600000380000014400000240E300087C6300D0EBC1FFF0EBA1FFE8EB81FFE0EB61FFD8EB41FFD04E80002000000000
00000000000000000A002F746D702F636F756E742E747874006361743A2063616E6E6F74206F70656E2000636C6F7365206F662039393A2045424144
460A007F00000000100083E0002E74657874002E6272616E63685F6C74002E7368737472746162000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000010000000100000000
000000070000000010000000000000000000020000000000000003E80000000000000000000000000000002000000000000000000000000700000001
000000000000000300000000100003E800000000000005E8000000000000000000000000000000000000000000000008000000000000000000000012
000000030000000000000000000000000000000000000000000005E8000000000000001C000000000000000000000000000000010000000000000000
::END
