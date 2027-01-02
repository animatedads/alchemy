/* test_ps_format.rex -- what the virtual PowerShell prints for objects, against real PowerShell.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28.
 * tests/fixtures/ps_format.txt holds each script and, in hex, what real PowerShell 7.4.6
 * (Microsoft's release for Linux, run with -NoProfile, TERM=dumb) printed for it on 2026-12-28.
 * No real PowerShell is needed to run this test. Each FAIL names its script.
 */
parse source . . me
lines = .array~new
do f over .array~of("ps_format.txt", "ps_numbers.txt", "ps_words.txt", "ps_params.txt", "ps_json.txt", "ps_lists.txt")          /* numbers and file times, recorded on 2027-01-01 with TZ=UTC */
  s = .stream~new(filespec("location", me) || "fixtures/" || f); lines~appendAll(s~arrayIn); s~close
end
n = 0; fails = 0; script = ""
do line over lines
  if line~left(7) == "SCRIPT " then do; script = line~substr(8); iterate; end
  if line~left(3) \== "OUT" then iterate
  want = x2c(line~substr(5)~strip)
  n = n + 1
  got = shown(script)
  if got == want then iterate
  fails = fails + 1
  say "FAIL" n script; say "  got  [" || got~changestr("0a"x, "|") || "]"; say "  want [" || want~changestr("0a"x, "|") || "]"
end
if fails = 0 then do; say "PASS test_ps_format:" n "scripts agree with real PowerShell 7.4.6"; exit 0; end
say "FAIL test_ps_format:" fails "of" n; exit 1

::routine shown
  use strict arg script
  signal on syntax name refused
  pc = .WinPC~fromContext("Windows 11 with PowerShell 7.4.")
  r = .PsShell~new(pc)~run(script)
  return r~out
refused:
  return "(" || condition("O")~additional[1]~string || ")"

::requires "PsShell.cls"
