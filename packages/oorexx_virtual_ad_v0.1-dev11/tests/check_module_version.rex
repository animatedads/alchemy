/* check_module_version.rex -- every class in the package answers
 * ~module_version and ~module_lastChanged (an Alchemy rule from Tom Dyer).
 * Copied from oorexx_slam_decision v0.24, package name changed, 28 Dec 2026.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21, after
 * Boston Crab's check of the same name. Text check over the package's own
 * .cls and .rex files: each ::class defines both, with the package version.
 * Prints FAIL lines and one PASS or FAIL summary; exit 0 only if all pass.
 */
here = filespec("location", .context~package~name)
pkg = here || ".."
want = linein(pkg || "/VERSION.txt")~strip
fails = 0; classes = 0
call SysFileTree pkg || "/*", "f.", "FOS"
do i = 1 to f.0
  ext = f.i~substr(f.i~lastPos(".") + 1)
  if wordpos(ext, "cls rex") = 0 then iterate
  src = .stream~new(f.i)~arrayIn
  do n = 1 to src~items
    if src[n]~strip~left(8)~lower <> "::class " then iterate
    classes = classes + 1
    name = src[n]~strip~word(2)
    v = .false; d = .false
    do k = n + 1 to src~items
      l = src[k]~strip~lower
      if l~left(8) = "::class " then leave
      if l~pos("module_version") > 0 & l~pos('"' || want || '"') > 0 then v = .true
      if l~pos("module_lastchanged") > 0 then d = .true
    end
    if \v then do; fails = fails + 1; say "FAIL" name "has no module_version" want; end
    if \d then do; fails = fails + 1; say "FAIL" name "has no module_lastChanged"; end
  end
end
/* the place to publish carries the version: v0.4 to v0.22 named v0.3 and were not published. Claude (Opus 5.6), 2026-12-28 */
text = .stream~new(pkg || "/integration.json")~arrayIn~toString("L", " ")
if text~pos('"packages/oorexx_virtual_ad_v' || want || '"') = 0 | text~pos('"version": "' || want || '"') = 0 then do
  fails = fails + 1; say "FAIL integration.json does not publish version" want
end
if classes = 0 then do; fails = fails + 1; say "FAIL no classes found"; end
if fails = 0 then say "PASS module version" want "on" classes "classes"
else say "FAIL module version:" fails "problem(s)"
exit (fails > 0)
