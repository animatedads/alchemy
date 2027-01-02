/* desk.rex - the workbench of oorexx_virtual_ad: one command for each step from
   the first try to the published release.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026.
     sh desk.sh VERB WORDS          sh desk.sh help
   Every step is written to $DESK/log/desk.log through oorexx_logging. */
parse arg verb words
if verb = "" then verb = "help"
desk = .Desk~new
signal on syntax
exit desk~run(verb~lower, words~strip)
syntax:
  c = condition("O"); say "DESK FAILED in" verb", line" sigl":" c~message; desk~step("ERROR", verb c~message); exit 9
::requires "LoggingCore.cls"
::requires "json.cls"
::options digits 20

/* writes each event of the logging framework as one line */
::class DeskLog public
::constant module_version "0.1-dev50"
::constant module_lastChanged "2026-12-31"
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose file name scope scopeObject enabled
  use strict arg file
  name = "file"; scopeObject = .Log~normalizeScope(.Log~INTERNAL); scope = scopeObject~disclosure; enabled = .true
::method accept
  expose file
  use strict arg event
  a = event~payload; t = .DateTime~new~isoDate~left(19); s = .stream~new(file); s~open("write append"); s~lineOut(t a[1]~left(6) a[2]); s~close
  return .true

::class Desk public inherit LogInstrumentationParticipant
::constant module_version "0.1-dev50"
::constant module_lastChanged "2027-01-02"
::constant VERBS "help check fetch pins next try test all stamp faults release submit receipt sphere state"
::method init
  expose home work repo send desk out
  home = value("DESK_HOME", , "ENVIRONMENT"); if home = "" then home = "/home/claude"
  work = home"/oorexx_virtual_ad"; repo = home"/alchemy"; send = home"/alchemy-send"; desk = home"/desk"; out = "/mnt/user-data/outputs"
  if \SysIsFileDirectory(out) then out = desk"/out"
  do d over .array~of(desk, desk"/log", desk"/bak", desk"/run", desk"/out"); call SysMkDir d; end
  s = .LogService~new("virtual-ad-desk"); s~addTarget(.DeskLog~new(desk"/log/desk.log")); s~registerMethod(self, "step", .Log~INTERNAL)
  s~addRule(.LogRule~new("steps", "desk", "Desk", "step", .Log~INTERNAL, .Log~INTERNAL, .Log~DEBUG, .LogConditionAlways~new, .array~of("file"), .array~of(.Log~ENTRY)))
/* one step of the work: on the screen, and in the log */
::method step unguarded
  use strict arg level, text
  say text; return .true                                  /* the logging wrapper wants an answer */
::method run
  use strict arg verb, words
  if wordpos(verb, self~VERBS) = 0 then do; say "There is no" verb". These are:" self~VERBS; return 2; end
  return self~send("DO_"verb, words)
/* ------------------------------------------------------------ helpers */
::method sh private                                   /* a command; answers its lines, the return code is in rc */
  expose rc
  use strict arg command
  lines = .array~new; address "sh" command "2>&1" with output using (lines); return lines
::method good private; expose rc; return rc = 0
::method read private; use strict arg f; s = .stream~new(f); if s~query("exists") = "" then raise syntax 93.900 array("there is no file" f); t = s~charIn(1, s~chars); s~close; return t
::method put private; use strict arg f, t; s = .stream~new(f); s~open("write replace"); s~charOut(t); s~close
::method count private; use strict arg t, piece; return t~countStr(piece)
::method version private; expose work; return self~read(work"/VERSION.txt")~makeArray[1]~strip
::method number private; v = self~version; p = v~lastPos("dev"); return v~substr(p + 3)
::method verdict private
  use strict arg ok, text
  if ok then self~step("INFO", "OK   " text); else self~step("ERROR", "WRONG" text); return ok
/* the line in run_tests.sh says which model a test needs */
::method modelOf private
  expose work
  use strict arg test
  do line over self~read(work"/run_tests.sh")~makeArray
    at = line~pos("tests/test_"test".rex"); if at = 0 then iterate
    m = line~pos("models/"); if m = 0 then return ""
    return line~substr(m + 7)~makeArray('"')[1]
  end
  raise syntax 93.900 array("run_tests.sh has no line for tests/test_"test".rex")
/* one test, as it runs in the package at AD */
::method play private
  expose repo desk rc
  use strict arg ad, script, model, limit = 900
  room = desk"/run/"random(100000, 999999); call SysMkDir room; address "sh" "chmod 777" room
  what = "rexx '"ad"/"script"'"; if model <> "" then what = what "'"ad"/models/"model"' '"room"'"
  env = "unset REXX_PATH; export ALCHEMY_REPO_ROOT='"repo"' AD_HOME='"ad"'; "
  if model = "" then env = env || self~plainPath(ad); else env = env || ". $AD_HOME/bin/env.sh; . $CAGE_HOME/bin/env.sh; export REXX_PATH=$REXX_PATH:$AD_HOME/tests; "
  lines = self~sh("( cd '"ad"'; "env" export LD_LIBRARY_PATH=/opt/oorexx/lib:$LD_LIBRARY_PATH; timeout -s KILL" limit what "< /dev/null )")
  keep = rc; address "sh" "rm -rf" room; rc = keep; return lines
/* a test without a cage has the path of integration.json */
::method plainPath private
  expose repo
  use strict arg ad
  j = .json~fromJsonFile(ad"/integration.json"); e = j["environment"]; p = ""
  do d over e["rexx_path"]["entries"]; p = p":"d~changeStr("${REPO_ROOT}", repo)~changeStr("${PACKAGE_ROOT}", ad); end
  return "export REXX_PATH='"p~substr(2)"' LD_LIBRARY_PATH='"e["set"]["LD_LIBRARY_PATH"]~changeStr("${REPO_ROOT}", repo)"'; "
::method newest private; expose send; address "sh" "cd" send "&& git fetch -q --filter=blob:none --depth 1 origin main"
::method onMain private; expose send; use strict arg path; return self~sh("cd" send "&& git ls-tree --name-only origin/main" path)
/* ------------------------------------------------------------ the verbs */
::method DO_HELP
  do line over .array~of("check                 is everything there that the work needs?", "state                 which version is in work, and what is on main", -
    "next                  begin the next version: keep a copy of the last one, write the new number", "fetch NAME            bring a package from main, unchanged", "pins                  the packages in use, and newer ones on main", -
    "try MODEL FILE        play the lines of FILE in a cage: HQPC: ... or !power off SQL1", "test NAME             one test, for example  test deleg ; shows what is not ok", "all                   the whole suite in the working folder (15 minutes)", -
    "faults FILE           plant the faults of FILE one by one; each must be caught", "stamp                 the date in each class that changed since the last version", "release               manifest, copy, zip, and the tests as Autobuild runs them (15 minutes)", -
    "submit                send the release to Autobuild", "receipt ID            wait for the receipt", "sphere ID CHECKS      after the PASS: build, test and submit the sphere", "", "Verbs of 15 minutes: run them in the background, and look into the log $DESK_HOME/desk/log/desk.log")
    say line
  end
  return 0
::method DO_CHECK
  expose home work repo send rc
  all = .true
  v = self~sh("rexx -v")~toString; all = self~verdict(v~pos("Version") > 0, "ooRexx:" v~makeArray[1]) & all
  do d over .array~of(work, repo, send, home"/oorexx_virtual_ad_v"self~before, home"/oorexx_virtual_ad_gopher_sphere_v"self~before); all = self~verdict(SysIsFileDirectory(d), d) & all; end
  do p over self~read(work"/bin/first.txt")~makeArray; if p~strip <> "" then all = self~verdict(SysIsFileDirectory(repo"/packages/"p), "package" p) & all; end
  self~newest; all = self~verdict(self~good, "main can be fetched") & all
  all = self~verdict(self~sh("for p in zip unzip sha256sum python3 git timeout; do command -v $p > /dev/null || echo $p; done")~items = 0, "zip, unzip, sha256sum, python3, git, timeout") & all
  ignore = self~verdict(SysFileExists("/tmp/nu/csc2.sh"), "the C# compiler /tmp/nu/csc2.sh (only new .exe programs need it; without it: no new programs)")
  if all then do; self~step("INFO", "check: everything that is needed is there"); return 0; end
  self~step("ERROR", "check: something is missing; see desk/START.md, New container"); return 1
/* the last version whose release folder stands here */
::method before private
  expose home
  n = self~number; do i = n to 1 by -1; if SysIsFileDirectory(home"/oorexx_virtual_ad_v0.1-dev"i) then return "0.1-dev"i; end
  return "0.1-dev"n
::method DO_STATE
  self~newest; last = 0
  do p over self~onMain("packages/"); if p~abbrev("packages/oorexx_virtual_ad_v0.1-dev") then last = max(last, p~substr(p~lastPos("dev") + 3)); end
  self~step("INFO", "in work:" self~version"; newest on main: 0.1-dev"last"; last release folder here:" self~before); return 0
::method DO_NEXT
  expose home work desk
  old = self~version; n = self~number; new = "0.1-dev"n + 1
  if \SysIsFileDirectory(home"/oorexx_virtual_ad_v"old) then do; self~step("ERROR", "next: there is no release of" old "yet. Finish it first: release"); return 1; end
  address "sh" "rm -rf '"desk"/bak/dev"n + 1"' && cp -r '"home"/oorexx_virtual_ad_v"old"' '"desk"/bak/dev"n + 1"'"
  files = self~sh("cd '"work"' && grep -rlF '"old"' . | grep -v MANIFEST")
  /* "since v0.1-dev31" is history, and stays what it was */
  do f over files; p = work || f~substr(2); t = self~read(p)
    do k over .array~of("ince ", "ntil ", "efore "); do v over .array~of("v", ""); t = t~changeStr(k || v || old, k || v"0.1-DEV"n); end; end
    self~put(p, t~changeStr(old, new)~changeStr("0.1-DEV"n, old))
  end
  self~step("INFO", "next:" new "is in work;" files~items "files have the new number; the copy of" old "is in" desk"/bak/dev"n + 1); return 0
::method DO_FETCH
  expose repo send desk rc
  use strict arg name
  if name~words <> 1 then do; say "fetch NAME, for example  fetch mssqlshim_v0.1-dev8"; return 2; end
  self~newest
  if self~onMain("packages/"name)~items = 0 then do; self~step("ERROR", "fetch: main has no packages/"name". Do not use what is not on main."); return 1; end
  if SysIsFileDirectory(repo"/packages/"name) then do; self~step("INFO", "fetch:" name "is here already"); return 0; end
  t = desk"/run/fetch"; address "sh" "rm -rf" t "&& mkdir" t "&& cd" send "&& git archive origin/main packages/"name "| tar -x -C" t "&& cp -r" t"/packages/"name repo"/packages/"
  ok = SysFileExists(repo"/packages/"name"/integration.json"); self~step(word("ERROR INFO", ok + 1), "fetch:" name word("failed done", ok + 1)); return \ok
::method DO_PINS
  expose work
  self~newest; names = self~onMain("packages/")
  do p over self~read(work"/bin/first.txt")~makeArray
    p = p~strip; if p = "" then iterate; parse var p folder "/" .; at = folder~lastPos("dev"); if at = 0 then iterate; head = folder~left(at + 2); mine = folder~substr(at + 3); if \mine~datatype("W") then iterate
    best = mine; do n over names; n = n~substr(10); if n~abbrev(head) then do; k = n~substr(head~length + 1); if k~datatype("W") then best = max(best, k); end; end
    t = folder; if best > mine then t = t "   newer on main: dev"best; self~step("INFO", t)
  end
  return 0
::method DO_TRY
  expose work desk
  use strict arg words
  parse var words model file; file = file~strip; if file = "" then do; say "try MODEL FILE, for example  try adsql /tmp/lines.txt"; return 2; end
  if \SysFileExists(work"/models/"model".cage") then do; say "There is no models/"model".cage"; return 2; end
  s = work"/tests/zz_try.rex"
  self~put(s, 'parse arg model root .'"0a"x'c = .SteelCage~fromFile(model, root); s = .stream~new("'file'"); s~open("read"); lines = s~arrayIn; s~close'"0a"x || -
    'do line over lines; if line~strip = "" then iterate; say ">>" line; if line~left(1) = "!" then line = line~substr(2); say c~do(line); end'"0a"x'::requires "Match.cls"'"0a"x)
  self~step("INFO", "try" model file)
  do line over self~play(work, "tests/zz_try.rex", model".cage"); say line; end
  call SysFileDelete s; return 0
::method DO_TEST
  expose work desk
  use strict arg name
  model = self~modelOf(name); self~step("INFO", "test" name "begins" model); lines = self~play(work, "tests/test_"name".rex", model)
  ok = 0; last = ""; f = desk"/log/test_"name".txt"; self~put(f, lines~makeString("L", "0a"x) || "0a"x)
  do line over lines; if line~abbrev("ok") then do; ok = ok + 1; iterate; end; if line~strip = "" then iterate; say line~left(min(line~length, 600)); last = line; if line~abbrev("PASS") then pass = 1; end
  if \var("pass") then pass = 0
  self~step(word("ERROR INFO", pass + 1), "test" name word("FAILED PASSED", pass + 1)", all lines in" f); return \pass
::method DO_ALL
  expose work
  return self~suite(work, "all")
/* a suite of the package: run_tests.sh is the whole one, run_short.sh the one of Autobuild */
::method suite private
  expose repo desk rc
  use strict arg where, name, script = "run_tests.sh"
  f = desk"/log/"name".txt"; self~step("INFO", name":" script "begins; it writes to" f); call time "R"
  /* the tests run in a copy with the kind of name that Autobuild gives: a test
     that knows our folder by its name passes here and fails there (v0.1-dev49) */
  stage = desk"/run/run-stage"; address "sh" "rm -rf '"stage"' && cp -a '"where"' '"stage"'"; if rc <> 0 then do; self~step("ERROR", name": no copy for the test"); return 1; end
  address "sh" "( cd '"stage"'; "self~plainPath(stage)" export ALCHEMY_REPO_ROOT='"repo"' LD_LIBRARY_PATH=/opt/oorexx/lib:$LD_LIBRARY_PATH; sh "script" ) > '"f"' 2>&1 < /dev/null"; code = rc
  sum = 0; do line over self~read(f)~makeArray; if line~abbrev("PASS ") & line~word(4) = "checks" then sum = sum + line~word(3); if line~abbrev("FAIL") | line~abbrev("Error") then say line; end
  ok = code = 0; self~step(word("ERROR INFO", ok + 1), name":" word("FAILED PASSED", ok + 1)", return code" code"," sum "checks," time("E")~format(, 0) "seconds"); return \ok
::method DO_STAMP
  expose work desk
  use arg ignored
  bak = desk"/bak/dev"self~number; if \SysIsFileDirectory(bak) then do; self~step("ERROR", "stamp: there is no" bak". The version was not begun with next"); return 1; end
  today = .DateTime~new~isoDate~left(10); old = self~read(bak"/VERSION.txt")~makeArray[1]~strip; new = self~version; n = 0
  do spec over .array~of("src/*.cls", "tests/*.cls", "desk/*.rex"); parse var spec folder "/" .; call SysFileTree work"/"spec, "f.", "FO"
    do i = 1 to f.0
      name = filespec("name", f.i); before = .set~new; if SysFileExists(bak"/"folder"/"name) then do c over self~pieces(self~read(bak"/"folder"/"name)~changeStr(old, new)); before~put(c); end
      out = ""; do c over self~pieces(self~read(f.i))
        if \before~hasIndex(c) then do; k = 'module_lastChanged "'; p = c~pos(k); if p > 0 then if c~substr(p + k~length, 10) <> today then do; c = c~left(p + k~length - 1) || today || c~substr(p + k~length + 10); n = n + 1; end; end
        out = out || c
      end
      self~put(f.i, out)
    end
  end
  self~step("INFO", "stamp:" n "classes have the date" today); return 0
/* a file cut before each ::class */
::method pieces private
  use strict arg t
  a = .array~new; mark = "0a"x"::class "
  do forever; p = t~pos(mark, 2); if p = 0 then leave; a~append(t~left(p)); t = t~substr(p + 1); end
  a~append(t); return a
/* A file of faults. Lines:  TEST name | FILE src/X.cls | OLD | NEW | END ; the
   text stands on the lines between them */
::method DO_FAULTS
  expose work desk
  use strict arg words
  parse var words file only; list = self~faultsIn(file); if list~items = 0 then do; say "No faults in" file; return 2; end
  bad = 0; i = 0
  do d over list                                  /* the texts first: a typing error is no fault */
    i = i + 1; n = self~count(self~read(work"/"d["file"]), d["old"]); if n <> 1 then do; bad = bad + 1; self~step("ERROR", "fault" i": the OLD text stands" n "times in" d["file"]); end
  end
  if bad > 0 then return 2
  seen = .set~new                                  /* a test that fails already "catches" everything */
  do d over list; if seen~hasIndex(d["test"]) then iterate; seen~put(d["test"]); good = .false
    do line over self~play(work, "tests/test_"d["test"]".rex", self~modelOf(d["test"])); if line~abbrev("PASS" d["test"]) then good = .true; end
    if \good then do; self~step("ERROR", "faults: the test" d["test"] "fails without a fault. Mend it first"); return 2; end
  end
  missed = 0; i = 0
  do d over list
    i = i + 1; if only <> "", wordpos(i, only) = 0 then iterate
    ad = desk"/run/fault"; address "sh" "rm -rf '"ad"' && cp -r '"work"' '"ad"'"; p = ad"/"d["file"]; self~put(p, self~read(p)~changeStr(d["old"], d["new"]))
    say "fault" i"," d["test"]"..."; caught = .true; why = ""
    do line over self~play(ad, "tests/test_"d["test"]".rex", self~modelOf(d["test"])); if line~abbrev("PASS" d["test"]) then caught = .false; if why = "", line~abbrev("FAIL") | line~abbrev("Error") then why = line~left(min(line~length, 120)); end
    if caught, why = "" then why = "the test did not end"
    if caught then self~step("INFO", "fault" i "caught:" why); else do; missed = missed + 1; self~step("ERROR", "fault" i "NOT CAUGHT:" d["file"] d["old"]~left(80)~strip); end
  end
  self~step(word("INFO ERROR", (missed > 0) + 1), "faults:" missed "not caught"); return missed > 0
::method faultsIn private
  use strict arg file
  list = .array~new; d = .directory~new; part = ""; text = .array~new; test = ""
  do line over self~read(file)~makeArray
    k = line~word(1)
    select
      when part = "", k == "TEST" then test = line~word(2)
      when part = "", k == "FILE" then do; d = .directory~new; d["file"] = line~word(2); d["test"] = test; end
      when part = "", line == "OLD" then do; part = "old"; text = .array~new; end
      when part = "old", line == "NEW" then do; d["old"] = text~makeString("L", "0a"x); part = "new"; text = .array~new; end
      when part = "new", line == "END" then do; d["new"] = text~makeString("L", "0a"x); part = ""; list~append(d); end
      when part <> "" then text~append(line)
      otherwise nop                                   /* a remark */
    end
  end
  if part <> "" then raise syntax 93.900 array(file": the last fault has no END")
  return list
::method DO_RELEASE
  expose home work desk out rc
  use arg ignored
  v = self~version; name = "oorexx_virtual_ad_v"v; r = home"/"name; self~step("INFO", "release" v "begins")
  if SysFileExists(work"/tests/zz_try.rex") then call SysFileDelete work"/tests/zz_try.rex"
  address "sh" "cd '"work"' && find . -type f ! -name MANIFEST.sha256 | sed 's|^\./||' | LC_ALL=C sort | tr '\n' '\0' | xargs -0 sha256sum > MANIFEST.sha256"
  address "sh" "rm -rf '"r"' && cp -r '"work"' '"r"' && chmod -R a+rX '"r"'"
  address "sh" "cd '"home"' && rm -f '"out"/"name".zip' && zip -qr '"out"/"name".zip'" name; self~step("INFO", "release: zip" out"/"name".zip")
  clean = desk"/run/clean"; address "sh" "rm -rf '"clean"' && mkdir '"clean"' && cd '"clean"' && unzip -q '"out"/"name".zip'"
  address "sh" "cd '"clean"/"name"' && sha256sum -c --quiet MANIFEST.sha256"; if rc <> 0 then do; self~step("ERROR", "release: the manifest is wrong"); return 1; end
  /* the short one is what Autobuild runs; the whole one is for us, and decides too */
  bad = self~suite(clean"/"name, "short", "run_short.sh"); if \bad then bad = self~suite(clean"/"name, "release"); if bad then self~step("ERROR", "release" v "FAILED: do not submit it"); else do; self~put(desk"/log/release_ok", v); self~step("INFO", "release" v "PASSED: submit it"); end
  return bad
::method dispatch private
  expose repo send
  use strict arg folder
  t = self~sh("cd" send "&& timeout 540 python3" repo"/tools/alchemy_submit.py --repo" send "--package '"folder"' --submitted-by CLAUDE --json")~toString
  p = t~pos('"submission_id"')
  if p = 0 then do                                 /* the tool did not come back: did the branch arrive all the same? */
    name = folder~substr(folder~lastPos("/") + 1); k = name~lastPos("_v"); if k > 0 then name = name~left(k - 1)"-"name~substr(k + 1)
    rows = self~sh("cd" send "&& timeout 60 git ls-remote origin 'refs/heads/autobuild-submit/*-CLAUDE-"name"-*'"); id = ""; do r over rows; k = r~pos("autobuild-submit/"); if k > 0 then if r~substr(k + 17) >> id then id = r~substr(k + 17); end
    if id <> "" then do; self~step("INFO", "submitted:" id "(the tool gave no answer; the branch is there)"); return id; end
    self~step("ERROR", "not submitted:" t~right(min(400, t~length))); return ""
  end
  parse value t~substr(p) with . ':' . '"' id '"' .; self~step("INFO", "submitted:" id); return id
::method DO_SUBMIT
  expose home desk send
  use arg ignored
  /* One release goes out once. The mark is moved before the sending begins, so a second submit beside the first finds none */
  v = self~version; gone = desk"/log/release_sent"
  if SysFileExists(gone) then if self~read(gone)~strip = v, \SysFileExists(desk"/log/release_ok") then do
    self~step("ERROR", "submit:" v "is sent already, or is going out now. Look: git ls-remote origin 'refs/heads/autobuild-submit/*virtual_ad*'. Only when it is not there: release again"); return 1
  end
  ok = ""; if SysFileExists(desk"/log/release_ok") then ok = self~read(desk"/log/release_ok")~strip
  if ok <> v then do; self~step("ERROR", "submit: the release of" v "did not pass. Run  release  first"); return 1; end
  self~newest; do f over self~sh("cd" send "&& git ls-tree -r --name-only origin/main autobuild/receipts"); if f~pos("-oorexx_virtual_ad-v"v"-") > 0 then do; self~step("ERROR", "submit: main has a receipt for" v "already:" f". The same content again tells nothing new"); return 1; end; end
  call SysFileDelete gone; if SysFileMove(desk"/log/release_ok", gone) <> 0 then do; self~step("ERROR", "submit: another submit has just begun"); return 1; end
  return self~dispatch(home"/oorexx_virtual_ad_v"v) = ""
/* waits up to nine minutes; call it again when it says that nothing is there */
::method DO_RECEIPT
  use strict arg id
  if id~words <> 1 then do; say "receipt ID"; return 2; end
  parse value self~receiptOf(id, 36) with state run; if state = "" then do; self~step("INFO", "receipt: none yet for" id". Call it again; go on with other work meanwhile"); return 3; end
  self~step(word("ERROR INFO", (state = "PASS") + 1), "receipt:" state run); return state <> "PASS"
::method receiptOf private
  expose send
  use strict arg id, times
  do i = 1 to times
    self~newest; do f over self~sh("cd" send "&& git ls-tree -r --name-only origin/main autobuild/receipts"); if f~pos(id) = 0 then iterate
      j = .json~fromJson(self~sh("cd" send "&& git show 'origin/main:"f"'")~toString); return j["status"] j["run_id"]
    end
    if i < times then call SysSleep 15
  end
  return ""
/* The sphere: the last one, with new numbers, new sums, and each article that
   stands as a .txt in desk/articles of the package */
::method DO_SPHERE
  expose home work desk
  use strict arg words
  parse var words id checks .; if \checks~datatype("W") then do; say "sphere ID CHECKS, for example  sphere 525952 1727"; return 2; end
  parse value self~receiptOf(id, 1) with state run; if state <> "PASS" then do; self~step("ERROR", "sphere: no PASS for" id "("state")"); return 1; end
  v = self~version; n = self~number; head = home"/oorexx_virtual_ad_gopher_sphere_v0.1-dev"; old = 0
  do i = n - 1 to 1 by -1; if SysIsFileDirectory(head || i) then do; old = i; leave; end; end; if old = 0 then do; self~step("ERROR", "sphere: there is no older one here"); return 1; end
  s = head || n; address "sh" "rm -rf '"s"' && cp -r '"head || old"' '"s"'"
  do f over self~sh("grep -rlF '0.1-dev"old"' '"s"'"); self~put(f, self~read(f)~changeStr("0.1-dev"old, v)); end
  pack = s"/packs/virtual-ad"; sphere = .json~fromJsonFile(pack"/00-sphere.json")
  call SysFileTree work"/desk/articles/*.txt", "t.", "FO"
  do i = 1 to t.0; a = self~article(t.i, v); self~put(pack"/articles/"a["id"]".json", .json~toJson(a)); if \sphere["start_here"]~hasItem(a["id"]) then sphere["start_here"]~insert(a["id"], sphere["start_here"]~items - 1); self~step("INFO", "sphere: article" a["id"]); end
  self~put(pack"/00-sphere.json", .json~toJson(sphere)); call SysFileTree pack"/articles/*.json", "t.", "FO"
  do i = 1 to t.0
    a = .json~fromJsonFile(t.i); a["qualification_boundaries"]["status"] = "Autobuild PASS" .DateTime~new~isoDate~left(10)", run" run":" checks "checks"
    do p over a["provenance"]
      f = p["artifact"]; f = f~substr(f~pos("/", 10) + 1); r = self~sh("sha256sum '"home"/oorexx_virtual_ad_v"v"/"f"'"); if \self~good then do; self~step("ERROR", "sphere: article" a["id"] "names" f", which is not there"); return 1; end
      p["sha256"] = r[1]~word(1)
    end
    self~put(t.i, .json~toJson(a))
  end
  jd = self~sh("dirname $(find /opt/oorexx /usr/local -name json.cls 2>/dev/null | head -1)")[1]
  r = self~sh("cd '"s"' && REXX_PATH="jd "rexx tests/test_sphere.rex"); last = r[r~items]; self~step("INFO", "sphere:" last); if last~pos(" 0 wrong") = 0 then do; self~step("ERROR", "sphere: not submitted"); return 1; end
  return self~dispatch(s) = ""
/* an article as text: a key, a colon and the words; - begins a line of a list */
::method article private
  use strict arg file, v
  a = .directory~new; a["kind"] = "article"; a["sphere"] = "virtual-ad"; a["version"] = v; a["invariants"] = .array~new; a["procedure"] = .array~new; a["provenance"] = .array~new; part = ""
  a["qualification_boundaries"] = .directory~new; a["qualification_boundaries"]["field"] = "Not compared with a Windows server. The behaviour and the messages are from general knowledge"
  do line over self~read(file)~makeArray
    if line~strip = "" then iterate
    if line~abbrev("- ") then do
      x = line~substr(3)~strip
      if part = "files" then do; parse var x f ":" claim; d = .directory~new; d["artifact"] = "packages/oorexx_virtual_ad_v"v"/"f~strip; d["sha256"] = ""; d["claim"] = claim~strip; a["provenance"]~append(d); end
      else if part = "rules" then a["invariants"]~append(x); else if part = "commands" then a["procedure"]~append(x); else raise syntax 93.900 array(file": a line with - before rules:, commands: or files:")
      iterate
    end
    parse var line k ":" x; k = k~strip~lower; x = x~strip
    if wordpos(k, "rules commands files") > 0 then part = k; else if wordpos(k, "id title section summary authority") > 0 then a[k] = x; else raise syntax 93.900 array(file": what is" k"?")
  end
  do k over .array~of("id", "title", "section", "summary", "authority"); if \a~hasIndex(k) then raise syntax 93.900 array(file": there is no" k":"); end
  if a["provenance"]~items = 0 then raise syntax 93.900 array(file": there are no files:")
  return a
