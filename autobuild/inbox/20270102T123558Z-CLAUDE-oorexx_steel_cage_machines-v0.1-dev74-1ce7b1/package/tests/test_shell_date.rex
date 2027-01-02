/* test_shell_date.rex -- date of a virtual Linux whose clock stands at one moment, against GNU date 9.4 with the same now
 * (tests/fixtures/sh_date.txt: NOW seconds; LINE the command in hex; OUT what was printed in hex, and the status).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/sh_date.txt"); l = s~arrayIn; s~close; bad = 0
w = .ShellWorld~fromContext("Debian 12 with bash."); w~programs = .ShellProgramDoor~new
if typed(w, "date")~pos("not modelled") = 0 then do; bad = bad + 1; say "FAIL date without a clock must be refused"; end
w~clock~set(l[1]~word(2))
do i = 2 to l~items by 2
  line = l[i]~substr(6)~x2c; want = l[i + 1]~word(2); st = l[i + 1]~word(3); if l[i + 1]~words = 2 then do; st = want; want = ""; end
  got = typed(w, line); if got == want~x2c || st then iterate
  bad = bad + 1; say "FAIL" line; say "   got " got~changeStr("0a"x, "~"); say "   want" want~x2c~changeStr("0a"x, "~") || st
end
if bad = 0 then do; say "PASS test_shell_date:" l~items % 2 "lines, as GNU date prints them"; exit 0; end
say "FAIL test_shell_date:" bad "of" l~items % 2; exit 1
::routine typed
  use strict arg w, line
  signal on syntax name no
  r = .ShellExec~new(w)~run(line); return r~out || r~err || r~status
no: return condition("O")~additional~makeString("L", " ")
::requires "ShellExec.cls"
