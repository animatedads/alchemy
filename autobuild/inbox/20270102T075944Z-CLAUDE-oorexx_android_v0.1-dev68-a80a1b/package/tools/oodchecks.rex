/* oodchecks.rex: the checks that must pass before a version goes out, on the
   stand-in, one after another with a running line for each.
   usage: rexx oodchecks.rex ANDROID_DIR NOTNOTES_APP_DIR NOTNOTES_STEPS_DIR
     ANDROID_DIR       the work folder (holds pkg/, appsim/, out/)
     NOTNOTES_APP_DIR  samples/notNotes.rxa unpacked
     NOTNOTES_STEPS_DIR  the tests folder of notnotes_oodialog (its tNN.steps are played
                       unchanged, each on a fresh data folder, at a phone's size)
   It copies the package's classes, tests and samples into appsim/files first.
   Full output of each check: /tmp/oodchecks-NAME.log.  Last line: CHECKS ok|FAILED.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                               */
parse arg base notnotes steps
steps = steps~strip
if steps == "" then do
  say "usage: rexx oodchecks.rex ANDROID_DIR NOTNOTES_APP_DIR NOTNOTES_STEPS_DIR"
  return 2
end
sim = base"/appsim"
files = sim"/files"
pkg = base"/pkg/oorexx_android"
address system "cp" pkg"/assets/rexx/*.cls" pkg"/assets/rexx/*.rex" pkg"/tests/*.rex" pkg"/tests/*.cls" pkg"/samples/*.rex" pkg"/samples/oodcheck.expect" files"/"
address system "mkdir -p" files"/crypto && cp" pkg"/crypto/src/crypto.cls" files"/crypto/ && cp" pkg"/crypto/src/CryptoNative.cls" pkg"/crypto/src/RuntimeImplementationReference.cls" files"/ && cp" base"/out/x86_64/librxcryptonative.so" sim"/lib/"
run = "OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH="sim"/lib timeout 170" base"/out/x86_64/hosttest" files
bad = 0
do name over .array~of("androidcheck", "androidextra", "accesscheck", "oodgdicheck", "ooddrawcheck", "oodnativecheck", "oodeditcheck", "oodcalcheck", "oodbmpcheck", "oodrebarcheck", "oodfocuscheck", "oodopscheck", "oodmulticheck", "oodlabelcheck", "oodkeycheck", "oodlongcheck", "oodviewcheck", "ooddatecheck", "oodtextcheck", "oodstylecheck", "oodinnercheck", "oodrevealcheck", "oodroomcheck", "oodowncheck", "oodkeyboardcheck", "handcheck", "scancheck", "oodsoundcheck", "oodentercheck", "oodtabcheck", "oodbarcheck", "oodrescheck", "oodpictcheck", "ooddragcheck", "winnamescheck", "cryptocheck", "phonetestcheck", "oodcheck", "notNotes t02_ui", "notNotes t03_sites", "notNotes t05_signin", "notNotes t08_studio", "notNotes t13_devices", "notNotes t14_join", "notNotes t17_exchange")
  play = (name~word(1) == "notNotes")
  if play then do
    name = name~word(2)
    data = SysTempFileName("/tmp/nnd?????")
    address system "mkdir" data "&& [ -d" steps"/"name".files ] && cp -r" steps"/"name".files/." data"/"
    /* a second device, in a program of its own */
    if SysFileExists(steps"/"name".peer.rex") then
      address system "cd" notnotes "&& NOTNOTES_PEER="data"-peer LD_LIBRARY_PATH="base"/host/lib PATH="notnotes":"files":$PATH timeout 170" base"/host/bin/rexx" steps"/"name".peer.rex >/tmp/oodchecks-"name".peer.log 2>&1 </dev/null &"
    command = "cd" notnotes "&& ANDROIDFAKE_ROOT='824 1600' NOTNOTES_LAYOUT=PHONE" run files"/notnotesplay.rex --dir" notnotes "--arg '"steps"/"name".steps" data"'"
  end
  else command = "cd" files "&&" run name".rex"
  lines = .array~new
  address system command "2>&1" with output using (lines)
  code = rc
  log = .stream~new("/tmp/oodchecks-"name".log")
  log~open("write replace"); log~arrayOut(lines); log~close
  fails = 0; summary = ""
  played = 0; missing = 0
  do line over lines
    if line~left(4) \== "OUT|" then iterate
    text = line~substr(5)
    if text~pos("FAIL") == 1 then fails = fails + 1
    if text~caselessPos("passed") > 0 then summary = text
    if play & text~abbrev("PLAY ") then do
      summary = text
      if text~pos(", failed 0, faults 0") > 0 then played = 1
    end
    if text~pos("not made yet") > 0 then missing = missing + 1
  end
  ok = (code == 0 & fails == 0 & summary \== "")
  if play then ok = (code == 0 & played & missing == 0)
  if \ok then bad = bad + 1
  say (ok~?("PASS", "FAIL"))~left(5) name~left(16) "rc" code "fails" fails "|" summary~left(100)
end
say "CHECKS" (bad == 0)~?("ok", "FAILED:" bad)
return (bad > 0)
