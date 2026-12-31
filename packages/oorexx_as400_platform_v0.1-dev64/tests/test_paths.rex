/* test_paths.rex - the path helper for a first try.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
.local~checks = 0; .local~bad = 0
parse source . . me
here = filespec("L", me)
tool = qualify(here || "../tools/paths.rex")
lines = .array~new
address system 'rexx "' || tool || '"' with output using (lines)
call check "three lines", lines~items = 3, lines~items
call check "the first sets REXX_PATH", lines[1]~left(18) == 'export REXX_PATH="', lines[1]~left(30)
path = lines[1]~substr(19); path = path~left(path~length - 1)
folders = path~makeArray(":")
call check "it has the folders of integration.json (more than 20)", folders~items > 20, folders~items
call check "the first is this package's src", folders[1] == qualify(here || "../src"), folders[1]
call check "no ${...} is left in it", path~pos("${") = 0, path
/* what Autobuild set for this run must be the same list */
mine = value("REXX_PATH", , "ENVIRONMENT")~makeArray(":")
same = mine~items = folders~items
if same then do i = 1 to mine~items; if qualify(mine[i]) \== qualify(folders[i]) then same = .false; end
call check "the list is the one this test itself runs with, when Autobuild runs it", same | value("AUTOBUILD_RUN_ID", , "ENVIRONMENT") == "", mine~items folders~items
call check "the second sets ESTATE_PACKAGES", lines[2]~left(24) == 'export ESTATE_PACKAGES="', lines[2]
call check "the third sets LD_LIBRARY_PATH to the Foreign Runtime", lines[3]~pos("oorexx_foreign_runtime") > 0, lines[3]
out = .array~new
address system 'rexx "' || tool || '" check' with output using (out)
last = out[out~items]
call check "check counts the folders", last~word(2) == "folders," & last~word(4) == "missing", last
say .checks "checks," .bad "failed"
exit .bad > 0
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
