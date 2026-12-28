/* check_catalogues.rex -- every catalogue is whole and has the number of packages that README.md states.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
 * Checks per catalogue: the header, 7 fields or fewer in a line, a name and a version in every line, the count.
 */
pkg = filespec("location", .context~package~name) || "../"
fails = 0; done = 0
do line over .stream~new(pkg || "README.md")~arrayIn
  parse var line "| " file ".pkgdb | " count " |" .
  if file == "" | count == "" then iterate
  want = count~changeStr(",", ""); done = done + 1; n = 0; bad = 0
  s = .stream~new(pkg || file || ".pkgdb")
  if s~open("read") \== "READY:" then do; say "FAIL cannot read" file; fails = fails + 1; iterate; end
  if s~linein~word(1) \== "#pkgdb" then do; say "FAIL" file "has no header"; fails = fails + 1; end
  do l over s~arrayIn
    if l == "" then iterate
    n = n + 1; parse var l name "09"x version "09"x .
    if name == "" | version == "" | l~countStr("09"x) > 6 then do; bad = bad + 1; if bad < 4 then say "  " file~left(18) l~left(80); end
  end
  s~close
  if n \= want | bad > 0 then do; fails = fails + 1; say "FAIL" file": " n "packages, README says" want", " bad "damaged lines"; end
  else say "ok" file n "packages"
end
if done \= 7 then do; fails = fails + 1; say "FAIL" done "catalogues in README.md, 7 expected"; end
if fails = 0 then say "PASS check_catalogues:" done "catalogues"; else say "FAIL check_catalogues:" fails "problem(s)"
exit (fails > 0)
