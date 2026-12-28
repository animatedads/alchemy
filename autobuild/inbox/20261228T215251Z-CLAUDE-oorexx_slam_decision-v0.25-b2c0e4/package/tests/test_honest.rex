/* test_honest.rex -- HO01 to HO08 of tests/honest_expected.txt: what the virtual computer does not model, it says.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. Asked for by Steel Cage, REQ-00016237.
 * Usage: rexx tests/test_honest.rex [none]   none: without package data, whatever SLAM_PKGDB says
 * With SLAM_PKGDB set, the commands said to be on every Linux are looked up in the RPM lists as well.
 */
parse arg mode .; if mode == "none" then call value "SLAM_PKGDB", "", "ENVIRONMENT"
fails = 0; n = 0; lf = "0a"x; deb = "Debian 12 with bash."; fed = "Fedora 43 with bash."; suse = "openSUSE Leap 15.6 with bash."; arch = "Arch Linux with bash."; mac = "macOS 15 with zsh."; db = value("SLAM_PKGDB", , "ENVIRONMENT") \== ""
c = .array~new          /* context, command, status, stdout ("*": any), text in stderr ("" : stderr empty) */
c~append(.array~of(deb, "whoami", 0, "user" || lf, ""))
c~append(.array~of(deb, "sudo whoami; whoami", 0, "root" || lf || "user" || lf, ""))
c~append(.array~of(deb, "sudo cat nosuch; sudo -u bob ls; whoami", 0, "user" || lf, "sudo: not modelled here"))
c~append(.array~of(deb, "whoami x", 1, "", "extra operand"))
c~append(.array~of(deb, "which ls", 0, "/usr/bin/ls" || lf, ""))
c~append(.array~of(deb, "which nosuch", 1, "", ""))
c~append(.array~of(deb, "which cd", 1, "", ""))
c~append(.array~of(deb, "which echo ls", 0, "/usr/bin/echo" || lf || "/usr/bin/ls" || lf, ""))
c~append(.array~of(fed, "which cd nosuch", 1, "/usr/bin/cd" || lf, "which: no nosuch in (/usr/local/bin:/usr/bin:/bin)"))
c~append(.array~of(suse, "which cd", 1, "", "which: no cd in ("))
c~append(.array~of(mac, "which ls nosuch cd", 1, "/bin/ls" || lf || "nosuch not found" || lf || "cd: shell built-in command" || lf, ""))
c~append(.array~of("macOS 15. Shell is bash 3.2.", "which nosuch", 1, "", ""))
c~append(.array~of(deb, "df | wc -l", 0, "2" || lf, ""))
c~append(.array~of(deb, "df -h / /tmp | wc -l", 0, "3" || lf, ""))
c~append(.array~of(deb, "df /nosuch", 1, "", "df: /nosuch: No such file or directory"))
c~append(.array~of(deb, "df -i", 126, "", "not modelled here"))
do x over .array~of("vi x", "ps aux", "date", "ping -c 1 host", "free", "top", "ssh host", "ip addr", "hostname", "id")
  c~append(.array~of(deb, x || "; echo next", 0, "next" || lf, x~word(1) || ": not modelled here; nothing was done:" x)); c~append(.array~of(deb, x, 126, "", "not modelled here"))
end
do x over .array~of("foo", "zypper lr", "sw_vers", "tree"); c~append(.array~of(deb, x, 127, "", x~word(1) || ": command not found")); end
c~append(.array~of(mac, "free", 127, "", "command not found")); c~append(.array~of(mac, "vm_stat", 127, "", "command not found")); c~append(.array~of(mac, "date", 126, "", "not modelled here"))
c~append(.array~of(deb, "command -v ps", 0, "/usr/bin/ps" || lf, "")); c~append(.array~of(deb, "type ps", 0, "ps is /usr/bin/ps" || lf, ""))
c~append(.array~of(deb, "command -v nosuch", 1, "", "")); c~append(.array~of(deb, "command -v vi", 126, "", "not modelled here")); c~append(.array~of(deb, "which vi", 126, "", "not modelled here"))
c~append(.array~of("Ubuntu 24.04 with bash.", "ufw allow 22", 126, "", "ufw: not modelled here")); c~append(.array~of(deb, "nft list ruleset", 126, "", "not modelled here")); c~append(.array~of(suse, "snapper list", 126, "", "not modelled here"))
c~append(.array~of(deb, "python3 x.py", 126, "", "not modelled here")); c~append(.array~of(deb, "gcc x.c", 126, "", "not modelled here"))
if \db then do
  do x over .array~of("sudo apt-get install -y nginx", "apt install nginx", "apt list", "apt-cache policy nginx", "dpkg -l", "apt-get update", "python3 --version", "gcc --version"); c~append(.array~of(deb, x, 126, "", "no package data here")); end
  c~append(.array~of(suse, "zypper in nginx", 126, "", "no package data here")); c~append(.array~of(suse, "rpm -q bash", 126, "", "no package data here")); c~append(.array~of(fed, "dnf install nginx", 126, "", "no package data here"))
  c~append(.array~of(arch, "pacman -S nginx", 126, "", "no package data here")); c~append(.array~of(mac, "brew install wget", 126, "", "no package data here"))
end
else do; c~append(.array~of(deb, "sudo apt-get install -y nginx", 0, "*", "")); c~append(.array~of(mac, "brew install wget", 0, "*", "")); end
do x over c
  n = n + 1; w = .ShellWorld~fromContext(x[1]); r = .ShellExec~new(w)~run(x[2]); ok = r~status = x[3]
  if x[4] \== "*" then ok = ok & r~out == x[4]
  if x[5] == "" then ok = ok & r~err == ""; else ok = ok & r~err~pos(x[5]) > 0
  if w~user \== "user" then ok = .false
  if \ok then do; fails = fails + 1; say "FAIL" x[1] "|" x[2] "|" r~status "|" r~out "|" r~err; end
end
/* df -h rounds as GNU does: KiB and the text that numfmt --to=iec --round=up gives */
do x over .array~of("4 4.0K", "999 999K", "1023 1023K", "1024 1.0M", "1025 1.1M", "10239 10M", "10240 10M", "10241 11M", "1048575 1.0G", "1048576 1.0G", "20971520 20G", "3355443 3.2G", "3355444 3.3G")
  n = n + 1; parse var x k want; w = .ShellWorld~fromContext(deb); w~fs~empty; w~mkdir("/"); do i = 1 to 1; w~file("/x", copies("x", 1)); end
  got = .DfProbe~new~say(k); if got \== want then do; fails = fails + 1; say "FAIL df -h" k got "want" want; end
end
/* the decision door does not answer from what is not modelled */
dec = .SlamDecider~new(filespec("location", .context~package~name) || "../home_concepts.src")
do x over .array~of("date; true#0#126", "vi x#126#0", "sudo apt-get install -y nginx#0#126", "nft list ruleset#0#126")
  if db, x~pos("apt-get") > 0 then iterate
  n = n + 1; parse var x cmd "#" a "#" b; q = .ShellSkill~new(filespec("location", .context~package~name) || "../shell_intents.src"); z = q~statusQuestion(.ShellWorld~fromContext(deb), cmd, .array~of(a, b))
  if z["pick"] \= 0 then do; fails = fails + 1; say "FAIL the door answers" cmd z["pick"] z["why"]; end
end
if db then do f over .array~of("fedora43", "leap156", "tumbleweed")
  have = .set~new; s = .stream~new(value("SLAM_PKGDB", , "ENVIRONMENT") || "/" || f || ".pkgdb"); s~open("read")
  do l over s~arrayIn
    p = l~left(l~pos("09"x)~max(1) - 1); if wordpos(p, "coreutils util-linux util-linux-core util-linux-systemd procps procps-ng iputils tar gzip bash") = 0 then iterate
    do q over l~substr(l~lastPos("09"x) + 1)~makeArray(","); if q~left(9) == "/usr/bin/" then have~put(q~substr(10)); end
  end
  s~close; do name over .ShellSystem~new~everywhere~makeArray(" "); n = n + 1; if \have~hasIndex(name) then do; fails = fails + 1; say "FAIL" f "has no /usr/bin/" || name; end; end
end
if fails = 0 then say "PASS test_honest:" n "checks"; else say "FAIL test_honest:" fails "of" n
exit (fails > 0)
::requires "ShellSkill.cls"
::requires "SlamDecision.cls"
::class DfProbe subclass CmdDf
::constant module_version "0.25"
::constant module_lastChanged "2026-12-28"
::method say
  use strict arg k
  return self~human(k)
