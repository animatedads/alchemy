/* oodchecks.rex: the checks that must pass before a version goes out, on the
   stand-in, one after another with a running line for each.
   usage: rexx oodchecks.rex ANDROID_DIR NOTNOTES_APP_DIR
     ANDROID_DIR       the work folder (holds pkg/, appsim/, out/)
     NOTNOTES_APP_DIR  samples/notNotes.rxa unpacked
   It copies the package's classes, tests and samples into appsim/files first.
   Full output of each check: /tmp/oodchecks-NAME.log.  Last line: CHECKS ok|FAILED.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                               */
parse arg base notnotes
if notnotes == "" then do
  say "usage: rexx oodchecks.rex ANDROID_DIR NOTNOTES_APP_DIR"
  return 2
end
sim = base"/appsim"
files = sim"/files"
pkg = base"/pkg/oorexx_android"
address system "cp" pkg"/assets/rexx/*.cls" pkg"/assets/rexx/*.rex" pkg"/tests/*.rex" pkg"/samples/*.rex" pkg"/samples/oodcheck.expect" files"/"
run = "OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH="sim"/lib timeout 120" base"/out/x86_64/hosttest" files
bad = 0
do name over .array~of("androidcheck", "androidextra", "oodgdicheck", "oodnativecheck", "oodeditcheck", "oodcalcheck", "oodbmpcheck", "oodrebarcheck", "oodfocuscheck", "oodopscheck", "oodmulticheck", "oodlabelcheck", "oodkeycheck", "oodlongcheck", "oodviewcheck", "ooddatecheck", "oodtextcheck", "oodstylecheck", "oodinnercheck", "oodrevealcheck", "oodroomcheck", "oodkeyboardcheck", "oodentercheck", "oodtabcheck", "oodbarcheck", "oodrescheck", "oodpictcheck", "ooddragcheck", "winnamescheck", "phonetestcheck", "oodcheck", "notnotesdrive")
  if name == "notnotesdrive" then do
    data = SysTempFileName("/tmp/nnd?????")
    command = "mkdir" data "&& cd" notnotes "&&" run files"/notnotesdrive.rex --dir" notnotes "--arg" data
  end
  else command = "cd" files "&&" run name".rex"
  lines = .array~new
  address system command "2>&1" with output using (lines)
  code = rc
  log = .stream~new("/tmp/oodchecks-"name".log")
  log~open("write replace"); log~arrayOut(lines); log~close
  fails = 0; summary = ""
  saved = 0; synced = 0; closed = 0; missing = 0
  do line over lines
    if line~left(4) \== "OUT|" then iterate
    text = line~substr(5)
    if text~pos("FAIL") == 1 then fails = fails + 1
    if text~caselessPos("passed") > 0 then summary = text
    if text~pos("Saved PHONE/DOC/3 revision 1") > 0 then saved = 1
    if text~pos("4 created, 3 unchanged") > 0 then synced = 1
    if text~pos("NOTNOTESDRIVE passed") > 0 then closed = closed + 1
    if text~pos("not made yet") > 0 then missing = missing + 1
  end
  ok = (code == 0 & fails == 0 & summary \== "")
  if name == "notnotesdrive" then ok = (code == 0 & saved & synced & closed > 0 & missing == 0)
  if \ok then bad = bad + 1
  say (ok~?("PASS", "FAIL"))~left(5) name~left(16) "rc" code "fails" fails "|" summary~left(100)
end
say "CHECKS" (bad == 0)~?("ok", "FAILED:" bad)
return (bad > 0)
