/* test_aix.rex -- the virtual AIX machine and PASE for i (ShellAix.cls): the Korn shell, the System Resource Controller,
 * the program door.  Needs nothing but this package.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.
 * No AIX was at hand: the expected texts come from IBM's AIX 7.3 documentation, and where it gives none they are ours. */
passed = 0; failed = 0
w = .ShellWorld~fromContext("AIX 7.3 with ksh."); x = .ShellExec~new(w)
call is "the system and its shell", w~system~name w~shell w~env["SHELL"], "AIX ksh /usr/bin/ksh"
call run "echo $0; uname; uname -a; oslevel; oslevel -s; oslevel -r", "ksh|AIX|AIX aix1 3 7 00F9C1964C00|7.3.0.0|7300-02-01-2346|7300-02", 0
call run "nosuch", "ksh: nosuch:  not found.", 127
call run "echo 'a\tb'; print -r 'c\td'; print -n x; print -u2 y", "a" || "09"x || "b|c\td|xy", 0
call run "sh -c 'echo $0'; ksh -c 'echo $0'", "ksh|ksh", 0
call run "x=Ab; echo ${x,,}", "ksh: ${x,,}: bad substitution", 1
call run "echo a |& cat", "ksh: -c: line 0: syntax error near unexpected token `&'", 2
call run "whence ls; whence -v print lssrc nosuch", "/usr/bin/ls|print is a shell builtin|lssrc is /usr/sbin/lssrc|nosuch not found", 1
call run "ls -ld /bin | cut -c1-10; ls /opt", "lrwxrwxrwx|freeware", 0
call run "systemctl status sshd", "ksh: systemctl:  not found.", 127
call run "apt install vim", "ksh: apt:  not found.", 127
call run "lssrc -s sshd | tail -1 | awk '{print $1, $2, $4}'", "sshd ssh active", 0
call run "stopsrc -s sshd", "0513-006 You must be root user to stop a subsystem.", 1
call run "sudo stopsrc -s sshd; lssrc -s sshd | tail -1 | awk '{print $1, $3}'", "0513-044 The sshd Subsystem was requested to stop.|sshd inoperative", 0
call run "sudo stopsrc -s sshd", "0513-004 The Subsystem or Group, sshd, is currently inoperative.", 1
call run "sudo startsrc -s sshd | cut -c1-44; lssrc -g ssh | wc -l", "0513-059 The sshd Subsystem has been started|2", 0
call run "lssrc -s nosuch", "0513-085 The nosuch Subsystem is not on file.", 1
call run "lssrc -a | wc -l", "12", 0
call run "lslpp -l bos.rte.shell | tail -1 | awk '{print $1, $2, $3}'; lslpp -l nosuch", "bos.rte.shell 7.3.2.0 COMMITTED|lslpp: 0504-132  Fileset nosuch not installed.", 1
call run "errpt", "errpt: not modelled here; nothing was done: errpt", 126
say "the program door"
call run "printf '#!/usr/bin/ksh\necho script $1 $0\n' > /tmp/s; /tmp/s a", "ksh: /tmp/s: cannot execute", 126
call run "chmod +x /tmp/s; /tmp/s a; cd /tmp; ./s b", "script a /tmp/s|script b ./s", 0
call run "/tmp/nowhere", "ksh: /tmp/nowhere:  not found.", 127
call run "/usr/bin/uname -s; /usr/bin/sh -c 'echo in sh'", "AIX|in sh", 0
call run "printf '#!/usr/bin/perl\nprint 1\n' > /tmp/p; chmod +x /tmp/p; /tmp/p", "ksh: /tmp/p: the interpreter perl is not modelled here; nothing was done", 126
w~file("/tmp/elf", "7F454C46"x || copies("00"x, 60), "0755"); w~file("/tmp/xcoff", "01F7"x || copies("00"x, 60), "0755")
call run "/tmp/elf", "ksh: /tmp/elf: a program for a processor (elf), and no processor is plugged into this machine; nothing was done", 126
call run "/tmp/xcoff", "ksh: /tmp/xcoff: a program for a processor (xcoff), and no processor is plugged into this machine; nothing was done", 126
call is "what was not done is noted", w~notes~items > 0, 1
c = w~copy; call is "a copy of the machine keeps its door and its shell", (c~programs == w~programs) c~shell, "1 ksh"
say "PASE for i"
w = .ShellWorld~fromContext("PASE on IBM i 7.5."); x = .ShellExec~new(w)
call is "the system and its shell", w~system~name w~shell w~env["SHELL"], "PASE ksh /QOpenSys/usr/bin/sh"
call run "uname -a; oslevel; ls /QOpenSys | head -3; ls -d /QSYS.LIB", "OS400 as400 5 7 00F9C1964C00|7.2.0.0|QIBM|etc|pkgs|/QSYS.LIB", 0
call run "lssrc -a", "ksh: lssrc:  not found.", 127
call run "whence system; system 'DSPLIBL'", "/QOpenSys/usr/bin/system|system: not modelled here; nothing was done: system DSPLIBL", 126
say "the other machines are as they were"
w = .ShellWorld~fromContext("Debian 12 with bash."); x = .ShellExec~new(w)
call is "Debian has bash and no door", w~shell (w~programs == .nil), "bash 1"
call run "nosuch; /tmp/x", "bash: nosuch: command not found|bash: /tmp/x: No such file or directory", 127
w = .ShellWorld~fromContext("macOS Sequoia, default shell."); x = .ShellExec~new(w); call is "the Mac has zsh", w~shell, "zsh"
do c over .array~of(.AIX, .PaseForI, .VirtualFsLayoutAix, .VirtualFsLayoutPase, .ShellProgramDoor, .CmdPrintKsh, .CmdWhence, .CmdOslevel, .CmdUnameAix, .CmdLslpp, .CmdLssrc, .CmdStartsrc, .CmdStopsrc)
  if c~module_version \== "0.1-dev65" | c~module_lastChanged == "" then do; failed += 1; say "FAILED module_version of" c~id; end; else passed += 1
end
say passed "passed," failed "failed"
exit failed > 0
run: r = x~run(arg(1)); t = (r~out || r~err)~strip("T", "0a"x)~makeArray("0a"x)~makeString("L", "|")
  if t == arg(2) & r~status = arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED $" arg(1); say "   got:" t "["r~status"]"; say "   not:" arg(2) "["arg(3)"]"; return
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2); say "   not:" arg(3); return
::requires "ShellExec.cls"
