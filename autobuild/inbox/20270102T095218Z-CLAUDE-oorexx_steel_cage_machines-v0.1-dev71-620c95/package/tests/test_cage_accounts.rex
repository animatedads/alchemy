/* test_cage_accounts.rex -- useradd, userdel, usermod, groupadd, groupdel, groupmod against the real programs of shadow-utils 4.13
 * (tests/fixtures/sh_accounts.txt: each "$ line", what was printed, and "= status"; recorded with -P in an empty folder on 2027-01-02),
 * and ps, pgrep, pkill and sudo by what they must say. Of a help text only its first line is compared.
 * (With -P the tools cut the name of a mail spool short, which is a fault of theirs: these lines are left out.)
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/sh_accounts.txt"); lines = s~arrayIn; s~close
nl = "0a"x; n = 0; bad = 0; w = world(nl); cmd = ""; want = ""
do l over lines~~append("$ end")
  if l~left(2) \== "$ " then do; want = want || l || nl; iterate; end
  if cmd \== "" then do
    n = n + 1
    if cmd == "show" then got = typed(w, "tail -n +4 /etc/passwd; tail -n +2 /etc/group; ls /home")
    else got = typed(w, cmd "2>&1; echo = $?")
    got = got~changeStr("userdel: bob mail spool (/var/mail/bob) not found" || nl, "")~changeStr("userdel: nell mail spool (/var/mail/nell) not found" || nl, "")
    if got \== want then do; bad = bad + 1; say "FAIL" cmd; say "  got " got~changeStr(nl, "|"); say "  want" want~changeStr(nl, "|"); end
  end
  cmd = l~substr(3); want = ""
end
/* who may not, and the processes */
w = world(nl); w~user = "admin"; w~env["USER"] = "admin"
do x over .array~of("useradd zed|useradd: Permission denied./useradd: cannot lock /etc/passwd; try again later./1", "groupadd zed|groupadd: Permission denied./groupadd: cannot lock /etc/group; try again later./10", "userdel zed|userdel: user 'zed' does not exist/6", -
     "sudo -u nosuch ls|sudo: unknown user nosuch/sudo: error initializing audit plugin sudoers_audit/1", "sudo useradd zed; sudo -u zed whoami|zed/0", "sudo gpasswd -a zed user|Adding user zed to group user/0", "sudo gpasswd -d zed sudo|Removing user zed from group sudo/gpasswd: user 'zed' is not a member of 'sudo'/3", -
     "pgrep nosuch|1", "pgrep -l bash|4242 bash/0", "pgrep -c bash|1/0", "pgrep -u root|1/0", "pgrep|pgrep: no matching criteria specified/Try 'pgrep --help' for more information./2", "kill 1|bash: kill: (1) - Operation not permitted/1", "kill -0 77|bash: kill: (77) - No such process/1", -
     "ps -p 1 -o user,comm,args|USER     COMMAND         COMMAND/root     systemd         /sbin/init/0", "ps -o pid= -C bash|   4242/0", "ps -p 99|    PID TTY          TIME CMD/1", "sudo su -c whoami zed|zed/0")
  parse var x line "|" want; n = n + 1; got = typed(w, line "2>&1; echo $?")
  if got~strip("T", nl)~changeStr(nl, "|") \== marks(want) then do; bad = bad + 1; say "FAIL" line; say "  got " got~changeStr(nl, "|"); say "  want" marks(want); end
end
if bad = 0 then do; say "PASS test_cage_accounts:" n "lines, as the real programs print them"; exit 0; end
say "FAIL test_cage_accounts:" bad "of" n; exit 1
/* "/" between two lines; a path keeps its own */
::routine marks
  use strict arg t
  do p over .array~of("/etc/passwd", "/etc/group", "/sbin/init"); t = t~changeStr(p, p~changeStr("/", "01"x)); end
  return t~changeStr("/", "|")~changeStr("01"x, "/")
::routine world
  use strict arg nl
  w = .ShellWorld~fromContext("Debian 12 with bash."); w~programs = .ShellProgramDoor~new; w~mkdir("/home")
  do c over w~children("/home"); w~remove("/home/" || c); end
  w~file("/etc/passwd", "root:x:0:0:root:/root:/bin/bash" || nl || "user:x:1000:1000::/home/user:/bin/bash" || nl || "admin:x:1001:1001::/home/admin:/bin/bash" || nl)
  w~file("/etc/group", "root:x:0:" || nl || "sudo:x:27:user,admin" || nl || "user:x:1000:" || nl || "admin:x:1001:" || nl)
  .CageAccounts~install(w); w~guard; w~user = "root"; return w
::routine typed
  use strict arg w, line
  signal on syntax name no
  r = .ShellExec~new(w)~run(line); return r~out || r~err
no: return condition("O")~additional[1]~string || "0a"x
::requires "ShellExec.cls"
::requires "CageAccounts.cls"
