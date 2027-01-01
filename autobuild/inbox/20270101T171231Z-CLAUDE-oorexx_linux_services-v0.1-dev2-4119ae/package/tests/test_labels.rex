/* test_labels.rex -- the label of 1240 paths by the genuine file_contexts: the same as matchpathcon of Rocky Linux 9 gave
 * (tests/real/matchpathcon.txt). Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; p = .SelinuxPolicy~for(.GenuineConfigs~for("rocky9")); good = 0; bad = 0
do l over .GenuineConfigs~read(filespec("location", me) || "real/matchpathcon.txt")~makeArray("0a"x)
  if l~left(1) == "#" | l == "" then iterate
  parse var l path ("09"x) want; got = p~labelOf(path, "f"); if got == "" then got = "<<none>>"
  if got == want then good = good + 1; else do; bad = bad + 1; if bad < 15 then say "  differs:" path "model" got "real" want; end
end
if bad = 0 & good > 1200 then do; say "PASS test_labels:" good "paths have the label of the real matchpathcon"; exit 0; end
say "FAIL test_labels:" bad "of" good + bad "differ"; exit 1
::requires "LinuxLab.cls"
