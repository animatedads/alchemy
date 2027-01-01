/* test_shell_input.rex -- standard input shared by the commands of a script, whole numbers of 64 bits, $0, printf, against real bash.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. The first fault was reported by lane as400-platform (REQ-00018629).
 * tests/fixtures/sh_script.txt holds each line and, in hex, what bash 5.2 printed for it. The lines are run in order in one machine.
 * Needs this package only; no real bash is needed to run it.
 */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/sh_script.txt"); lines = s~arrayIn; s~close
n = 0; fails = 0; script = ""
w = .ShellWorld~fromContext("Debian 12 with bash."); w~programs = .ShellProgramDoor~new; x = .ShellExec~new(w)
do line over lines
  if line~left(7) == "SCRIPT " then do; script = line~substr(8); iterate; end
  want = x2c(line~substr(5)~strip); n = n + 1
  got = shown(x, script)
  if got == want then iterate
  fails = fails + 1
  say "FAIL" n script; say "  got  [" || got~changestr("0a"x, "|") || "]"; say "  want [" || want~changestr("0a"x, "|") || "]"
end
/* what is not modelled is said, and not printed as if it were an answer */
do l over .array~of("awk '{print $1+1}' /tmp/i.txt", "awk '{print foo}' /tmp/i.txt", "awk '$1 > 2 {print}' /tmp/i.txt", "[[ 1 -lt 2 ]] && echo yes", "let i=1")
  n = n + 1; got = shown(x, l)
  if got~pos("is not modelled") > 0 then iterate
  fails = fails + 1; say "FAIL" n l "got" got
end
if fails = 0 then do; say "PASS test_shell_input:" n "lines, as bash 5.2 prints them or refused by name"; exit 0; end
say "FAIL test_shell_input:" fails "of" n; exit 1

::routine shown
  use strict arg x, script
  signal on syntax name refused
  return x~run(script)~out
refused:
  return "(" || condition("O")~message || ")"

::requires "ShellExec.cls"
::requires "ShellAix.cls"
