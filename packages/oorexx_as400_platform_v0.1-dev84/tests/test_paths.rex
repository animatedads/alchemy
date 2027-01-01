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
/* the Windows form: made here, never run on Windows */
win = .array~new
address system 'rexx "' || tool || '" cmd' with output using (win)
call check "cmd: three lines", win~items = 3, win~items
call check "cmd: the first sets REXX_PATH", win[1]~left(15) == 'set "REXX_PATH=' & win[1]~right(1) == '"', win[1]~left(30)
wpath = win[1]~substr(16); wpath = wpath~left(wpath~length - 1)
wfolders = wpath~makeArray(";")
call check "cmd: the same folders, parted by ;", wfolders~items = folders~items, wfolders~items folders~items
call check "cmd: backslashes only", wpath~pos("/") = 0, wpath~left(60)
call check "cmd: no ${...} is left in it", wpath~pos("${") = 0, wpath~left(60)
call check "cmd: ESTATE_PACKAGES", win[2]~left(21) == 'set "ESTATE_PACKAGES=', win[2]
call check "cmd: PATH keeps what was there", win[3]~left(10) == 'set "PATH=' & win[3]~pos(';%PATH%"') > 0, win[3]
say .checks "checks," .bad "failed"
exit .bad > 0
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)
  return
