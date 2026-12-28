/* with_engine.rex NAME -- runs a test of oorexx_slam_decision v0.23 with these catalogues.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
 * NAME is test_distros or test_mac. Without catalogues those tests skip the cases that need package data; here a skip is a failure.
 */
parse arg name .
root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")
pkg = .File~new(filespec("location", .context~package~name) || "..")~absolutePath
engine = root || "/packages/oorexx_slam_decision_v0.23"
if root == "" | \SysFileExists(engine || "/VERSION.txt") then do; say "FAIL with_engine: no oorexx_slam_decision_v0.23 under ALCHEMY_REPO_ROOT"; exit 1; end
call value "SLAM_PKGDB", pkg, "ENVIRONMENT"
out = .array~new
address system 'rexx "' || engine || '/tests/' || name || '.rex" 2>&1' with output using (out)
code = rc; skipped = .false
do l over out; say l; if l~lower~pos("skipped") > 0 then skipped = .true; end
if code = 0 & \skipped then say "PASS with_engine" name; else say "FAIL with_engine" name "code" code "skipped" skipped
exit (code \= 0 | skipped)
