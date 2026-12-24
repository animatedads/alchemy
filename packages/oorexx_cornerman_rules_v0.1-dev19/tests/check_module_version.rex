/* check_module_version.rex -- every class in the package answers
 * ~module_version and ~module_lastChanged (an Alchemy rule from Tom Dyer).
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
      /* a Cornerman surface answers by a class method, its value on the next line */
      if l == "::method module_version class" then if src[k + 1]~pos('"' || want || '"') > 0 then v = .true
      if l~pos("module_version") > 0 & l~pos('"' || want || '"') > 0 then v = .true
      if l~pos("module_lastchanged") > 0 then d = .true
    end
    if \v then do; fails = fails + 1; say "FAIL" name "has no module_version" want; end
    if \d then do; fails = fails + 1; say "FAIL" name "has no module_lastChanged"; end
  end
end
/* the core refuses a surface with a public instance method, and ::constant makes one. Twice this cost a morning */
surf = .stream~new(pkg || "/CmRulesSurface.cls")~arrayIn; inside = .false
do l over surf
  if l~strip~left(8)~lower == "::class " then inside = l~pos("CmRulesSurface") > 0
  if inside then if l~strip~left(11)~lower == "::constant " | (l~strip~left(9)~lower == "::method " & wordpos("protected", l) + wordpos("private", l) + wordpos("class", l) = 0) then do; fails = fails + 1; say "FAIL the surface has something public:" l; end
end
if classes = 0 then do; fails = fails + 1; say "FAIL no classes found"; end
if fails = 0 then say "PASS module version" want "on" classes "classes"
else say "FAIL module version:" fails "problem(s)"
exit (fails > 0)
