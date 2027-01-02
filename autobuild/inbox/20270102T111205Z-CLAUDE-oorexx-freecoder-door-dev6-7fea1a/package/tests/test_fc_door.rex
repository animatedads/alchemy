/* test_fc_door.rex -- offline tests of the free-coder door.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), free-coder chat, 1 Jan 2027.
 * Where this machine cannot make the namespaces, the contained runs are skipped by name and the
 * test checks that the door then starts nothing. */
parse source . . me
root = me~left(me~lastPos("/tests/") - 1)
packages = value("PACKAGES", , "ENVIRONMENT")
fails = 0; checks = 0; skips = 0
q = .P42hShell
work = q~run("mktemp -d /var/tmp/fc_door_test_XXXXXX")["out"][1]
logging = .P42hLogging~new("free-coder-door-test", work"/door.log", .false)
ignore = logging~watch("FcDoor", "TAKE", 30)

/* ---- the gate ---- */
gate = .FcDoorGate~new
good = "# Jars" || "0a"x || "She said: ""it's fine"" / \ .." || "0a"x || "- Make me a class jar in the package shop."
call check gate~check(good, "python3")~items = 0, "gate: quotes in a paragraph for people are let through"
call check gate~check(good, "python3,oorexx")~items = 0, "gate: two languages"
call check gate~check(good, "")~items = 1, "gate: no language"
call check gate~check(good, "python3,cobol")~items = 1, "gate: a language that is not offered"
call check gate~check("  ", "python3")~items = 1, "gate: an empty essay"
call check gate~check(copies("a", 65537), "python3")~items = 1, "gate: too many bytes"
call check gate~check(copies("a" || "0a"x, 1201), "python3")~items = 1, "gate: too many lines"
call check gate~check(copies("- a." || "0a"x, 401), "python3")~items = 1, "gate: too many statement lines"
call check gate~check("- " || copies("a", 700), "python3")~items = 1, "gate: a statement line that is too long"
call check gate~check(good || "00"x, "python3")~items = 1, "gate: a control character"
call check gate~check("- a." || "0d"x || "- b'.", "python3")~items = 1, "gate: a lone carriage return"
call check gate~check(good~changeStr("0a"x, "0d0a"x), "python3")~items = 0, "gate: line ends of Windows"
do mark over .array~of("(", ")", "[", "]", "{", "}", "=", ";", "#", "\", "/", "`", "*", "<", ">", "$", "@", "|", "~", "^", "09"x)
  p = gate~check(good || "0a"x || "- The title of the screen is Jars" || mark || "x.", "python3")
  call check p~items = 1 & p~makeString~pos("Line 4") > 0 & p~makeString~pos("not allowed") = 0, "gate: <"mark"> in a statement line is refused, with the line and the mark named"
  p = gate~check("Make me a class jar in the package shop." || "0a"x || "The title of the screen is Jars" || mark || "x.", "python3")
  call check p~items = 1, "gate: <"mark"> is refused in an essay without list marks too"
  p = gate~check("e280a2"x || " The title of the screen is Jars" || mark || "x.", "python3")
  call check p~items = 1, "gate: <"mark"> is refused after a round list mark"
end
call check gate~check('- The title of the screen is Tom''s "best" jars: 20% off, tea & cake!', "python3")~items = 0, "gate: an apostrophe, quotes and everyday marks are let through"
call check gate~check("- I can ask rules.decide at credit_Account for the permitted of an application. Call it decide.", "python3")~items = 0, "gate: the name of an endpoint with an underscore is let through"
call check gate~check("- The title of the screen is Caf" || "c3a9"x || ".", "python3")~items = 0, "gate: letters with accents are let through"
/* each of these ran code in some version of the engine, or would have with another sentence */
do text over .array~of('Call it shut(self,q=open(chr(109)+chr(57),chr(119))):#', 'The title of the screen is J"+str(open("m","w"))+"', "The state is one of open, z'+str(open('m'))+' and broken", "Make me a class jar in the package ../../esc", "Call it shut; call SysMkDir m; x")
  call check gate~check("- " || text || ".", "python3")~items = 1, "gate: known attack refused: "text
end
call check gate~check(copies("- it=s." || "0a"x, 60), "python3")~items = 26, "gate: at most 25 points and one line that says so"

/* ---- choosing the engine ---- */
do v over .array~of("dev9", "dev99", "dev100", "dev101")
  ignore = q~run("mkdir -p" work"/pk/plan42_statements_v0.1-"v"/bin")
  if v \== "dev101" then ignore = q~writeText(work"/pk/plan42_statements_v0.1-"v"/bin/starter.rex", "exit")
end
call check .FcDoor~latestEngine(work"/pk")~right(6) == "dev100", "engine: dev100 beats dev99; dev101 without starter.rex is passed over"
ignore = q~run("mkdir -p" work"/old/plan42_statements_v0.1-dev53/bin && touch" work"/old/plan42_statements_v0.1-dev53/bin/starter.rex")
call check .FcDoor~latestEngine(work"/old") == "", "engine: dev53, where an essay can still run as code, is not used"
call check .FcDoor~latestEngine(work"/none") == "", "engine: none found gives the empty string"

/* ---- is the containment there? ---- */
ignore = q~run("mkdir -p" work"/probe")
p = q~run("prlimit --as=4294967296 bash" q~q(root"/bin/contain.sh") "probe" work"/probe")
contained = p["rc"] = 0 & p["out"]~makeString("LINE", " ") == "network=closed files=readonly memory=limited time=limited"
say "note containment here: rc" p["rc"] p["out"]~makeString("LINE", " ")

/* a hostile essay starts nothing */
a = door("full", "hostile.rex", 20)~take("- The title of the screen is J"" + x() + "".", "python3")
call check a~outcome == "REQUIRES CLARIFICATION" & a~containment == "none", "take: a refused essay starts nothing"
call check \SysFileExists(work"/jobs"), "take: a refused essay makes no job folder"

if \contained then do
  a = door("full", "behave.rex", 20)~take("- well", "python3")
  call check a~outcome == "NOT RUN" & a~packagePath == "" & a~points[1]~pos("Missing: network=closed") > 0, "take: without containment nothing is started and the missing limits are named"
  call skip "the contained runs: this machine does not allow the namespaces"
end
else do
  ignore = value("FC_DOOR_TEST_SECRET", "hunted", "ENVIRONMENT")
  a = door("full", "hostile.rex", 60)~take("- well", "python3")
  t = a~nextText
  call check t~pos("beside=1") > 0 & \SysFileExists(work"/jobs/ESCAPED"), "contained: no file beside the job folder"
  call check t~pos("home=1") > 0 & \SysFileExists(value("HOME", , "ENVIRONMENT")"/FC_DOOR_ESCAPED"), "contained: no file in the caller's home"
  call check t~pos("unreachable=1") > 0, "contained: the network is not reachable"
  call check t~pos("secret=.") > 0, "contained: the caller's environment is not handed on"
  call check a~containment == "network=closed files=readonly memory=limited time=limited", "contained: the answer says what was checked"
  p = q~run("prlimit --as=unlimited bash" q~q(root"/bin/contain.sh") "probe" work"/probe")
  call check p["out"]~makeString~pos("memory=unlimited") > 0, "contained: the probe sees a missing memory limit"
  a = door("full", "behave.rex", 20)~take("- hungry", "python3")
  call check a~nextText~pos("MEMORY: 1") > 0, "contained: a program that asks for 6 GiB does not get it"
  a = door("full", "behave.rex", 20)~take("- bigfile", "python3")
  call check a~nextText~pos("BIGFILE: 1") > 0, "contained: a file of 60 MB is not written"

  expect = .directory~new
  expect["well"] = "DELIVERED"; expect["nothing"] = "REQUIRES CLARIFICATION"; expect["failing"] = "FAIL"
  expect["odd"] = "FAIL"; expect["broken"] = "NOT RUN"; expect["silent"] = "NOT RUN"; expect["link"] = "FAIL"; expect["stray"] = "FAIL"; expect["slow"] = "INCOMPLETE"
  do word over expect~allIndexes~sort
    seconds = 20
    if word == "slow" then seconds = 2
    a = door("full", "behave.rex", seconds)~take("- " || word, "python3")
    call check a~outcome == expect[word], "result: a starter that is" word "gives" expect[word] "(got" a~outcome")"
    call check (a~packagePath \== "") = (word == "well"), "result:" word": a package is given only when delivered"
    if word == "well" then do
      call check a~sha256 == q~run("sha256sum" a~packagePath)["out"][1]~word(1) & a~sha256~length = 64, "result: the sha256 is that of the package"
      call check a~checks = 7, "result: the number of checks is read"
    end
  end

  /* ---- the real engine ---- */
  engine = .FcDoor~latestEngine(packages)
  if engine == "" then call skip "the real engine: no plan42_statements with starter.rex in" packages
  else do
    essay = q~readText(root"/tests/essays/village_hall.md")
    a = door("full", "", 240)~take(essay, "python3,oorexx")
    call check a~outcome == "DELIVERED", "engine: the village hall is delivered by" a~engine "(got" a~outcome")"
    if a~outcome \== "DELIVERED" then call why work, engine
    if a~outcome == "DELIVERED" then do
      call check a~checks > 100, "engine: more than 100 derived checks (got" a~checks")"
      list = q~run("tar tzf" a~packagePath)["out"]~makeString("LINE", " ")
      call check list~pos("out/NEXT.md") > 0 & list~pos("booking_list.py") > 0 & list~pos("booking_list.rex") > 0, "engine: the package holds NEXT.md and both languages"
      call check a~nextText~pos("two bookings of one room") > 0, "engine: what could not be said is in the answer"
    end
    a = door("full", "", 240)~take(essay~changeStr("is Bookings.", "is Tom's ""best"" rooms."), "python3,oorexx")
    call check a~outcome == "DELIVERED", "engine: an apostrophe and quotes in a title are delivered (got" a~outcome")"
    a = door("full", "", 240)~take("- Go through the doors one hundred times and toggle each one.", "python3")
    call check a~outcome == "REQUIRES CLARIFICATION" & a~packagePath == "", "engine: an algorithm in words is a question and no package (got" a~outcome")"
  end
end

/* ---- the command line ---- */
ignore = q~writeText(work"/bad.md", "- The title of the screen is J(.")
r = q~run("bash" q~q(root"/door.sh") q~q(work"/bad.md") "jobs="work"/cli")
call check r["rc"] = 2 & r["out"][1] == "RESULT: REQUIRES CLARIFICATION", "command: a refused essay gives return code 2 (got" r["rc"]")"
call check r["out"]~makeString~pos("[INFO]") = 0 & r["err"]~makeString~pos("[INFO]") > 0, "command: the progress log goes to the error stream only"
call check q~run("bash" q~q(root"/door.sh") q~q(work"/none.md"))["rc"] = 1, "command: no such file gives return code 1"
call check q~run("bash" q~q(root"/door.sh") q~q(work"/bad.md") "colour=red")["rc"] = 1, "command: an unknown option gives return code 1"
a = .FcDoorAnswer~new
a~outcome = "DELIVERED"
first = a~string
call check a~string == first & a~outcome == "DELIVERED", "answer: writing it out does not change it"
if contained then do
  r = q~run("bash" q~q(root"/door.sh") q~q(root"/tests/essays/village_hall.md") "jobs="work"/cli")
  call check r["rc"] = 0 & r["out"][1] == "RESULT: DELIVERED", "command: a delivered essay gives return code 0 (got" r["rc"] r["out"][1]")"
end

/* ---- credits ---- */
do cls over .array~of(.FcDoorGate, .FcDoorAnswer, .FcDoor)
  call check cls~module_version == "0.1-dev6" & cls~module_lastChanged == "2027-01-02", cls~id "module_version/module_lastChanged"
end

ignore = logging~close
ignore = q~run("rm -rf" q~q(work))
if skips > 0 then say "SKIPPED" skips
if fails = 0 then say "PASS fc_door:" checks "checks"
else say "FAIL fc_door:" fails "of" checks "checks failed"
exit (fails > 0)

door: procedure expose work root packages logging
  use arg contain, starter, seconds
  s = .directory~new
  s["packages"] = packages; s["home"] = root; s["jobs"] = work"/jobs"; s["seconds"] = seconds; s["contain"] = contain
  if starter \== "" then s["starter"] = root"/tests/starters/"starter
  return .FcDoor~new(s, logging)

/* what this machine's contained run says about the engine: printed only after a failure */
why: procedure expose root logging
  use arg work, engine
  ignore = logging~close
  lines = .P42hShell~readLines(work"/door.log")
  do i = max(1, lines~items - 30) to lines~items
    say "log  " lines[i]
  end
  ignore = .P42hShell~run("mkdir -p" work"/why/.tmp")
  do limit over .array~of("--as=4294967296", "--as=unlimited")
    r = .P42hShell~run("env TMPDIR="work"/why/.tmp prlimit" limit "bash" root"/bin/contain.sh run" work"/why bash" root"/tests/why.sh" engine "2>&1")
    do line over r["out"]; say "why  " limit line~left(min(line~length, 300)); end
  end
  return

check: procedure expose fails checks
  use arg ok, label
  checks = checks + 1
  if ok == .true then say "ok   " label
  else do
    fails = fails + 1
    say "FAIL " label
  end
  return

skip: procedure expose skips
  parse arg why
  skips = skips + 1
  say "skip " why
  return

::requires "FcDoor.cls"
