/* check_pitfalls.rex -- run Boston Crab's ooRexx pitfall checker (P1 to P6)
 * over every .cls and .rex file of this package.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5, Opus 5.6), 2026-12-24.
 * The checker is Boston Crab's (oorexx_slam_bostoncrab_v0.59/tests/
 * rexx_pitfalls.rex), found through ALCHEMY_REPO_ROOT; it is not copied.
 * A missing checker is a failure, never a skip.
 */
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
if root = "" then do; say "FAIL ALCHEMY_REPO_ROOT is not set"; exit 1; end
checker = root || "/packages/oorexx_slam_bostoncrab_v0.59/tests/rexx_pitfalls.rex"
if \SysFileExists(checker) then do; say "FAIL pitfall checker not found:" checker; exit 1; end
here = filespec("location", .context~package~name)
pkg = here || ".."
files = ""
call SysFileTree pkg || "/*", "f.", "FOS"
do i = 1 to f.0
  ext = f.i~substr(f.i~lastPos(".") + 1)
  if wordpos(ext, "cls rex") > 0 then files = files f.i
end
"rexx" checker files
rc0 = rc
if rc0 = 0 then say "PASS check_pitfalls"
else say "FAIL check_pitfalls: rc" rc0
exit (rc0 <> 0)
