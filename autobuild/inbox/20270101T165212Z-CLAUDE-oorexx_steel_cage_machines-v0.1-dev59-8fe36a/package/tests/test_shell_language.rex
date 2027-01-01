/* test_shell_language.rex -- the language of the shell against real bash: case, [[ ]], (( )), for (( )), break, shift, eval,
 * source, read by IFS, expr, tee, regular expressions.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
 * tests/fixtures/sh_language.txt holds each line and, in hex, what bash 5.2 printed for it. Each line has a machine of its own.
 * Needs this package only; no real bash is needed to run it.
 */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/sh_language.txt"); lines = s~arrayIn; s~close
n = 0; fails = 0; script = ""
do line over lines
  if line~left(7) == "SCRIPT " then do; script = line~substr(8); iterate; end
  want = x2c(line~substr(5)~strip); n = n + 1
  w = .ShellWorld~fromContext("Debian 12 with bash."); w~programs = .ShellProgramDoor~new; x = .ShellExec~new(w)
  got = shown(x, script)
  if got == want then iterate
  fails = fails + 1
  say "FAIL" n script; say "  got  [" || got~changestr("0a"x, "|") || "]"; say "  want [" || want~changestr("0a"x, "|") || "]"
end
/* what is not modelled is said, and not printed as if it were an answer */
do l over .array~of("[[ ab == @(ab|c) ]] && echo yes", "read -t 1 x", "echo a | sed 'y/a/b/'", "exec ls")
  n = n + 1; got = shown(x, l)
  if got~pos("is not modelled") > 0 then iterate
  fails = fails + 1; say "FAIL" n l "got" got
end
if fails = 0 then do; say "PASS test_shell_language:" n "lines, as bash 5.2 prints them or refused by name"; exit 0; end
say "FAIL test_shell_language:" fails "of" n; exit 1

::routine shown
  use strict arg x, script
  signal on syntax name refused
  return x~run(script)~out
refused:
  return "(" || condition("O")~message || ")"

::requires "ShellExec.cls"
::requires "ShellAix.cls"
