/* test_ps_time.rex -- lengths of time and dates less dates, against PowerShell 7.4.6 (tests/fixtures/ps_time.txt: a line after >>>, then what
 * the real one shows). Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02. */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/ps_time.txt"); l = s~arrayIn; s~close; bad = 0; n = 0; line = ""; want = ""
do x over l
  if \x~abbrev(">>> ") then do; want = want || x || "0a"x; iterate; end
  if line \== "" then do
    n = n + 1; r = .PsShell~new(.WinPC~new)~run(line); got = r~out || r~err
    if got \== want then do; bad = bad + 1; say "FAIL" line; say "--- got"; say got; say "--- want"; say want; end
  end
  line = x~substr(5); want = ""; if line == "end" then leave
end
if bad = 0 then do; say "PASS test_ps_time:" n "lines, as PowerShell 7.4.6 shows them"; exit 0; end
say "FAIL test_ps_time:" bad "of" n; exit 1
::requires "PsShell.cls"
