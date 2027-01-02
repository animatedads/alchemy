/* test_shell_text.rex -- cat, head, tail, wc, grep, sort, uniq, cut, tr and sed of the virtual shells against GNU.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
 * tests/fixtures/sh_text.txt holds each script and what bash with GNU coreutils 9.4, grep 3.11 and sed 4.9 printed for it, both in hex. Each line has a machine of its own.
 * Needs this package only; no real bash is needed to run it.
 */
parse source . . me; nl = "0a"x
lines = .array~new
do f over .array~of("sh_text.txt", "sh_find.txt", "sh_small.txt", "sh_vars.txt", "sh_rights.txt")          /* the text tools; find and xargs (findutils 4.9.0); ShellSmall.cls; exports, scripts, getopts, trap ... (bash 5.2.21) */
  s = .stream~new(filespec("location", me) || "fixtures/" || f); lines~appendAll(s~arrayIn); s~close
end
n = 0; fails = 0; script = ""; who = ""
do line over lines
  if line~left(5) == "USER " then do; who = line~substr(6); iterate; end                 /* from here on an ordinary user types, and the files of the system are guarded */
  if line~left(7) == "SCRIPT " then do; script = line~substr(8)~x2c; iterate; end
  want = x2c(line~substr(5)~strip); n = n + 1
  w = .ShellWorld~fromContext("Debian 12 with bash."); w~programs = .ShellProgramDoor~new; x = .ShellExec~new(w)
  w~file("/tmp/p.txt", "Ann 30 x" || nl || "Bob 25 y" || nl || "Cyd 41 z" || nl); w~file("/tmp/m.txt", "k v" || nl)
  if who \== "" then do
    nl2 = "0a"x; w~file("/etc/passwd", "root:x:0:0:root:/root:/bin/bash" || nl2 || who || ":x:1001:1001::/home/" || who || ":/bin/bash" || nl2); w~file("/etc/group", "root:x:0:" || nl2 || who || ":x:1001:" || nl2)
    w~file("/etc/hostname", "box" || nl2); w~file("/etc/shadow", "", "0640"); w~mkdir("/opt"); w~file("/tmp/zz_r", ""); w~mkdir("/tmp/zz_d"); w~fs["/tmp/zz_r"]["owner"] = "root"; w~fs["/tmp/zz_d"]["owner"] = "root"; w~guard; w~user = who; w~env["USER"] = who
    parse var script "cd " dir ";"; w~mkdir(dir); w~env["HOME"] = dir
  end
  got = shown(x, script)
  if got == want then iterate
  fails = fails + 1
  say "FAIL" n script; say "  got  [" || got~changestr("0a"x, "|") || "]"; say "  want [" || want~changestr("0a"x, "|") || "]"
end
/* what is not modelled is said, and not printed as if it were an answer */
do l over .array~of("grep -P a /tmp/p.txt", "sort --parallel=2 /tmp/p.txt", "sed -n l /tmp/p.txt", "head --zero /tmp/p.txt", "echo a | sed 's/a/b/e'", "cut -z -f1 /tmp/p.txt", "find /tmp -newer /tmp/p.txt", "find /tmp -ls", "find /tmp -printf %T@", "echo a | xargs -p echo", "diff -y /tmp/p.txt /tmp/m.txt", "od -t f4 /tmp/p.txt", "nl -d x /tmp/p.txt", "seq -f %e 3", "ulimit -n", "exec ls", "time ls", "trap x DEBUG", "export -f x", "cat >(cat)")
  n = n + 1; got = shown(x, l)
  if got~pos("is not modelled") > 0 | got == "" then iterate
  fails = fails + 1; say "FAIL" n l "got" got
end
if fails = 0 then do; say "PASS test_shell_text:" n "scripts, as the GNU tools print them or refused by name"; exit 0; end
say "FAIL test_shell_text:" fails "of" n; exit 1

::routine shown
  use strict arg x, script
  signal on syntax name refused
  return x~run(script)~out
refused:
  return "(" || condition("O")~message || ")"

::requires "ShellExec.cls"
::requires "ShellAix.cls"
