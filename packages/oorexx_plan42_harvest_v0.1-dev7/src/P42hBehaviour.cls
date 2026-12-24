/* P42hBehaviour.cls -- does the python3 lowering behave as the source does?
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
 * 24 Dec 2026 (oorexx_plan42_harvest 0.1-dev6).  Gap G15 of sphere
 * plan42-harvest: the lower table was checked to compile, not to behave.
 *
 * For each Python target, at its pinned checkout:
 *   1. two copies: orig and lowered;
 *   2. in lowered, every library module (the scope entries that are not
 *      tests) is replaced by py2plan42 -> plan42c --target python3; a module
 *      that does not lift or lower stays as it is, and is reported;
 *   3. the target's own tests run on both copies (pytest, which also runs
 *      unittest cases);
 *   4. a test that passes on orig and not on lowered is a behaviour
 *      difference: a fault in Plan42's lift or lowering;
 *   5. attribution: for each lowered module, a third copy holds orig plus
 *      that one module, and only the differing tests run.
 * Nothing is sent anywhere; the report is outDir/behaviour.json.
 */
::class P42hBehaviour public

::method module_version class
  return "0.1-dev7"
::method module_lastChanged class
  return "2026-12-24"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose verified logging options support runner
  use strict arg verified, logging, options
  runner = "pytest"
  support = .directory~new
  if options~hasIndex("support") then do
    if SysFileExists(options["support"]) then support = .P42hJson~parseFile(options["support"])["targets"]
  end
  logging~watch("P42hBehaviour", "RUN")
  logging~watch("P42hBehaviour", "TARGET")

::method run public
  expose verified logging options
  log = logging~for(self, "RUN")
  report = .directory~new
  report["targets"] = .array~new
  todo = .array~new
  do v over verified["targets"]
    if v["language"] \= "python3" then iterate
    if v["tier"] > options["maxTier"] then iterate
    if options["only"] \== "" & wordpos(v["id"], options["only"]) = 0 then iterate
    if self~testScopes(v)~items = 0 then iterate
    todo~append(v)
  end
  log~log(.Log~INFO, "behaviour check:" todo~items "Python targets with tests; python" options["python"] || "; timeout" options["timeout"] "s")
  n = 0
  do v over todo
    n = n + 1
    log~log(.Log~INFO, "[" || n || "/" || todo~items || "]" v["id"] v["commit"]~left(12))
    report["targets"]~append(self~target(v))
  end
  return report

::method target private
  expose logging options support runner front
  use strict arg v
  log = logging~for(self, "TARGET")
  id = v["id"]
  r = .directory~new
  r["id"] = id
  r["commit"] = v["commit"]
  src = options["work"] || "/src_" || id
  if \SysFileExists(src) then do
    log~log(.Log~WARN, "    no checkout at" src "- skipped (run p42h_harvest first)")
    r["status"] = "no checkout"
    return r
  end
  extra = .directory~new
  if support~hasIndex(id) then extra = support[id]
  if extra~hasIndex("skip") then do
    log~log(.Log~INFO, "    skipped:" extra["skip"])
    r["status"] = "skipped"
    r["why"] = extra["skip"]
    return r
  end
  base = options["out"] || "/run/" || id
  .P42hShell~run("rm -rf" .P42hShell~q(base) "&& mkdir -p" .P42hShell~q(base))
  runner = "pytest"
  front = options["frontPython"]
  if extra~hasIndex("runner") then runner = extra["runner"]
  if runner == "cpython" then return self~cpythonTarget(v, extra, base, src, r)
  .P42hShell~run("cp -a" .P42hShell~q(src) .P42hShell~q(base || "/orig"))
  if extra~hasIndex("checkout") then do
    /* test data beside the scope, in the copies only */
    paths = ""
    do p over extra["checkout"]
      paths = paths .P42hShell~q(p)
    end
    res = .P42hShell~run("cd" .P42hShell~q(base || "/orig") "&& git sparse-checkout add" paths "2>&1")
    log~log(.Log~INFO, "    test data checked out:" paths~strip "(rc" res["rc"] || ")")
  end
  /* compiled files keep the file names of the copy they were made in */
  .P42hShell~run("find" .P42hShell~q(base || "/orig") "-name __pycache__ -type d -prune -exec rm -rf {} +")
  .P42hShell~run("cp -a" .P42hShell~q(base || "/orig") .P42hShell~q(base || "/lowered"))
  self~pytestArgs = .array~new
  if extra~hasIndex("pytest_args") then self~pytestArgs = extra["pytest_args"]
  r["pytest_args"] = self~pytestArgs
  r["pythonpath"] = self~pythonPath(v, src)
  r["tests"] = self~testScopes(v)
  return self~compare(v, base, r)

/* dev7: a CPython standard-library target.  Its tests are CPython's own,
 * run by an interpreter built from the same pinned commit (option cpython=),
 * with unittest.  The two copies hold only the scope's library files, at
 * their paths in the tree (Lib/csv.py, Lib/json/...); Lib of a copy goes on
 * PYTHONPATH, which comes before the standard library on sys.path.  The
 * source run uses a copy of the original files too, so the overlay itself
 * is under test. */
::method cpythonTarget private
  expose logging options cpyModules front
  use strict arg v, extra, base, src, r
  log = logging~for(self, "TARGET")
  if \options~hasIndex("cpython") then do
    log~log(.Log~INFO, "    skipped: no CPython built from the pinned commit (option cpython=)")
    r["status"] = "skipped"
    r["why"] = "no cpython= interpreter"
    return r
  end
  ver = .P42hShell~run(options["cpython"] "-c" .P42hShell~q("import sys; print(sys.version.split()[0])"))
  r["cpython"] = ver["out"]~makeString("L", " ")~strip
  /* the front end reads the module with the grammar of its own commit
     (3.15's lazy import is a syntax error to 3.13) */
  front = options["cpython"]
  .P42hShell~run("mkdir -p" .P42hShell~q(base || "/orig"))
  do s over v["scope"]
    if self~isTestPath(s) then iterate
    .P42hShell~run("mkdir -p" .P42hShell~q(base || "/orig/" || self~parentOf(s)) "&& cp -a" .P42hShell~q(src || "/" || s) .P42hShell~q(base || "/orig/" || s))
  end
  .P42hShell~run("find" .P42hShell~q(base || "/orig") "-name __pycache__ -type d -prune -exec rm -rf {} +")
  .P42hShell~run("cp -a" .P42hShell~q(base || "/orig") .P42hShell~q(base || "/lowered"))
  self~pytestArgs = .array~new
  r["runner"] = "cpython unittest" r["cpython"]
  r["pythonpath"] = "Lib"
  r["tests"] = extra["unittest"]
  cpyModules = extra["unittest"]
  log~log(.Log~INFO, "    CPython" r["cpython"] || "; unittest" extra["unittest"]~makeString("L", " "))
  return self~compare(v, base, r)

::method compare private
  expose logging options
  use strict arg v, base, r
  log = logging~for(self, "TARGET")

  /* 2. lower the library modules */
  modules = self~libraryModules(base || "/lowered", v)
  lowered = .array~new
  liftFailed = .array~new
  lowerFailed = .array~new
  unresolved = .array~new
  do m over modules
    status = self~lowerOne(base || "/lowered/" || m)
    select
      when status == "lowered" then lowered~append(m)
      when status == "unresolved" then do
        lowered~append(m)
        unresolved~append(m)
      end
      when status == "lift" then liftFailed~append(m)
      otherwise lowerFailed~append(m)
    end
  end
  r["modules"] = modules~items
  r["lowered"] = lowered
  r["lift_failed"] = liftFailed
  r["lower_failed"] = lowerFailed
  r["unresolved"] = unresolved
  log~log(.Log~INFO, "    modules:" modules~items "lowered" lowered~items "lift failed" liftFailed~items "lower failed" lowerFailed~items "with unresolved calls" unresolved~items)

  /* 3. the target's tests on both copies */
  orig = self~pytest(base || "/orig", r["pythonpath"], r["tests"], base || "/orig.txt")
  low = self~pytest(base || "/lowered", r["pythonpath"], r["tests"], base || "/lowered.txt")
  r["orig_summary"] = orig["summary"]
  r["lowered_summary"] = low["summary"]
  r["orig_rc"] = orig["rc"]
  r["lowered_rc"] = low["rc"]
  log~log(.Log~INFO, "    orig:   " orig["summary"])
  log~log(.Log~INFO, "    lowered:" low["summary"])

  /* 4. differences */
  broken = .array~new
  passedOrig = 0
  do testId over orig["outcome"]~allIndexes
    if orig["outcome"][testId] \== "PASSED" then iterate
    passedOrig = passedOrig + 1
    if low["outcome"][testId] == "PASSED" then iterate
    b = .directory~new
    b["test"] = testId
    b["lowered"] = low["outcome"][testId]
    if b["lowered"] == .nil then b["lowered"] = "missing"
    b["message"] = low["message"][testId]
    if b["message"] == .nil then b["message"] = ""
    b["modules"] = .array~new
    broken~append(b)
  end
  /* dev6: a test that also fails on a second run of the original is
     unstable (a network timeout, a clock), not a Plan42 fault */
  unstable = .array~new
  if broken~items > 0 & broken~items <= options["maxAttributeIds"] then do
    ids = .array~new
    do b over broken
      ids~append(b["test"])
    end
    again = self~pytest(base || "/orig", r["pythonpath"], ids, base || "/orig_again.txt")
    kept = .array~new
    do b over broken
      if again["outcome"][b["test"]] == "PASSED" then kept~append(b)
      else unstable~append(b["test"])
    end
    broken = kept
    passedOrig = passedOrig - unstable~items
  end
  r["unstable"] = unstable
  if unstable~items > 0 then log~log(.Log~INFO, "    unstable on the original (dropped):" unstable~items)
  fixed = 0
  do testId over low["outcome"]~allIndexes
    if low["outcome"][testId] == "PASSED" & orig["outcome"][testId] \== "PASSED" then fixed = fixed + 1
  end
  r["passed_orig"] = passedOrig
  r["broken_count"] = broken~items
  r["passed_only_lowered"] = fixed
  r["collection_errors_lowered"] = low["errors"]
  log~log(.Log~INFO, "    passed on orig:" passedOrig "-- differ on lowered:" broken~items "-- pass only on lowered:" fixed)

  /* 5. attribution */
  if broken~items > 0 & options["attribute"] then do
    ids = .array~new
    do b over broken
      ids~append(b["test"])
    end
    if ids~items > options["maxAttributeIds"] then ids = ids~section(1, options["maxAttributeIds"])
    one = base || "/one"
    do m over lowered
      .P42hShell~run("rm -rf" .P42hShell~q(one) "&& cp -a" .P42hShell~q(base || "/orig") .P42hShell~q(one) "&& cp" .P42hShell~q(base || "/lowered/" || m) .P42hShell~q(one || "/" || m))
      res = self~pytest(one, r["pythonpath"], ids, base || "/one.txt")
      hits = 0
      do b over broken
        if ids~hasItem(b["test"]) & res["outcome"][b["test"]] \== "PASSED" then do
          b["modules"]~append(m)
          hits = hits + 1
        end
      end
      if hits > 0 then log~log(.Log~INFO, "    " || m || ":" hits "of the differing tests fail with this module alone lowered")
    end
    .P42hShell~run("rm -rf" .P42hShell~q(one))
  end
  r["broken"] = broken
  r["status"] = "checked"
  return r

/* py2plan42 then plan42c; the module is replaced only when both succeed */
::method lowerOne private
  expose options front
  use strict arg path
  tools = options["framework"] || "/tools"
  spec = options["out"] || "/.lower.json"
  out = options["out"] || "/.lower.py"
  r = .P42hShell~run(front "-I" .P42hShell~q(tools || "/py2plan42.py") .P42hShell~q(path) "-o" .P42hShell~q(spec))
  if r["rc"] \= 0 then return "lift"
  r = .P42hShell~run(front .P42hShell~q(tools || "/plan42c.py") .P42hShell~q(spec) "--target python3 -o" .P42hShell~q(out))
  if r["rc"] \= 0 then return "lower"
  .P42hShell~run("cp" .P42hShell~q(out) .P42hShell~q(path))
  /* dev6: kept lowered, so its tests show the cost, and reported, as the
     harvest's lower table does */
  body = .P42hShell~readLines(out)~makeString("L", "0a"x)
  if body~pos("_p42_unresolved") > 0 then return "unresolved"
  return "lowered"

/* pytest, with the target's own configuration but without its addopts
 * (coverage, doctest-modules, plugins this environment may not have) */
::attribute pytestArgs private

::method pytest private
  expose options runner cpyModules
  use strict arg dir, pythonPath, tests, outFile
  if runner == "cpython" then do
    /* a doctest has no name unittest takes: run the target's modules */
    do t over tests
      if t~left(8) == "doctest:" then tests = cpyModules
    end
    names = ""
    do t over tests
      names = names .P42hShell~q(t)
    end
    command = "cd" .P42hShell~q(dir) "&& PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=" || .P42hShell~q(dir || "/" || pythonPath) "timeout" options["timeout"] -
      options["cpython"] "-m unittest -v" names ">" .P42hShell~q(outFile) "2>&1"
    res = .P42hShell~run(command)
    return self~parseUnittest(.P42hShell~readLines(outFile), res["rc"])
  end
  args = ""
  do a over self~pytestArgs
    args = args .P42hShell~q(a)
  end
  do t over tests
    args = args .P42hShell~q(t~changeStr("<copy>", dir))
  end
  command = "cd" .P42hShell~q(dir) "&& PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=" || .P42hShell~q(pythonPath) "timeout" options["timeout"] options["python"] -
    "-m pytest -p no:cacheprovider -q -rA --no-header --continue-on-collection-errors -o addopts= -o console_output_style=classic" args ">" .P42hShell~q(outFile) "2>&1"
  res = .P42hShell~run(command)
  return self~parsePytest(.P42hShell~readLines(outFile), res["rc"], dir)

/* PASSED/FAILED/ERROR/XFAIL/XPASS lines of -rA, and the last summary line */
::method parsePytest public
  use strict arg lines, rc, dir = ""
  answer = .directory~new
  answer["rc"] = rc
  answer["outcome"] = .table~new
  answer["message"] = .table~new
  answer["errors"] = 0
  answer["summary"] = "no summary (rc" rc || ")"
  if lines == .nil then return answer
  do line over lines
    parse var line word rest
    /* dev6: a failed subtest, SUBFAILED(params) id - message.  The params
       may hold blanks, so the id starts at the blank before its "::". */
    if word~left(10) == "SUBFAILED(" & line~pos("::") > 0 then do
      rest = line~substr(line~lastPos(" ", line~pos("::")) + 1)
      word = "SUBFAILED"
    end
    if wordpos(word, "PASSED FAILED ERROR XFAIL XPASS SUBFAILED") = 0 then do
      if line~pos(" in ") > 0 & (line~pos(" passed") > 0 | line~pos(" failed") > 0 | line~pos(" error") > 0 | line~pos("no tests ran") > 0) then
        answer["summary"] = line~strip("B", "=")~strip
      iterate
    end
    testId = rest
    msg = ""
    cut = rest~pos(" - ")
    if cut > 0 then do
      testId = rest~left(cut - 1)
      msg = rest~substr(cut + 3)
    end
    testId = testId~strip
    /* dev6: a parametrised id can hold the copy's own path (requests:
       test_unzipped_paths_unchanged[<dir>/tests/test_utils.py]) */
    if dir \== "" then testId = testId~changeStr(dir, "<copy>")
    if testId == "" then iterate
    if word == "ERROR" & testId~pos("::") = 0 then answer["errors"] = answer["errors"] + 1
    /* a test reported twice (a FAILED call after a PASSED setup, subtests)
       keeps its worst outcome */
    old = answer["outcome"][testId]
    if old == .nil | old == "PASSED" then answer["outcome"][testId] = word
    if msg~length > 300 then msg = msg~left(300)      /* left() pads a short one */
    if msg \== "" then answer["message"][testId] = msg
  end
  return answer

/* dev7: unittest -v.  A result line is "name (module.Class.name) ... ok";
 * a test with a docstring puts the docstring and " ... ok" on the next line;
 * a test that prints puts its result word on a later line; a failed subtest
 * is "name (id) (params) ... FAIL" (or "  name (id) [msg] (params) ... FAIL").
 * Ids are module.Class.name, which unittest also takes as names to run. */
::method parseUnittest public
  use strict arg lines, rc
  answer = .directory~new
  answer["rc"] = rc
  answer["outcome"] = .table~new
  answer["message"] = .table~new
  answer["errors"] = 0
  answer["summary"] = "no summary (rc" rc || ")"
  if lines == .nil then return answer
  pending = ""
  ran = ""
  do line over lines
    l = line~strip
    if l~left(4) == "Ran " & l~pos(" test") > 0 then ran = l
    if ran \== "" & (l~left(2) == "OK" | l~left(6) == "FAILED") then answer["summary"] = ran || ";" l
    id = self~unittestId(l)
    if l~left(9) == "Doctest: " then do      /* a doctest: "Doctest: json.encoder ... ok" */
      parse var l "Doctest: " dname " " .
      id = "doctest:" || dname
    end
    if id \== "" then pending = id
    if pending == "" then iterate
    word = ""
    cut = l~lastPos(" ... ")
    if cut > 0 then word = l~substr(cut + 5)~strip
    else if wordpos(l, "ok FAIL ERROR") > 0 then word = l
    if word == "" then iterate
    sub = id \== "" & l~pos(") (") > 0 & l~pos(") (") < cut
    select
      when word == "ok" then outcome = "PASSED"
      when word == "FAIL" then outcome = "FAILED"
      when word == "ERROR" then outcome = "ERROR"
      when word~left(7) == "skipped" then outcome = "SKIPPED"
      when word == "expected failure" then outcome = "XFAIL"
      when word == "unexpected success" then outcome = "XPASS"
      otherwise outcome = ""
    end
    if outcome == "" then iterate
    if sub & outcome \== "PASSED" then outcome = "SUBFAILED"
    old = answer["outcome"][pending]
    if old == .nil | old == "PASSED" then answer["outcome"][pending] = outcome
    pending = ""
  end
  return answer

/* "name (module.Class.name)" at the start of a line gives module.Class.name */
::method unittestId private
  use strict arg l
  parse var l name " (" id ")" .
  if name == "" | name~pos(" ") > 0 | id == "" | id~pos(" ") > 0 then return ""
  if id~right(name~length + 1) \== "." || name then return ""
  return id

::method testScopes public
  use strict arg v
  out = .array~new
  do s over v["scope"]
    if self~isTestPath(s) then out~append(s)
  end
  return out

::method isTestPath private
  use strict arg s
  low = s~lower
  return low~pos("test") > 0

/* The directory to put on PYTHONPATH: above the first library scope entry,
 * walking up while the directory is a package (holds __init__.py), so that
 * frictionless/checks gives "." and src/click gives "src". */
::method pythonPath public
  use strict arg v, dir = ""
  do s over v["scope"]
    if self~isTestPath(s) then iterate
    pkg = s
    if pkg~right(3) == ".py" then return self~parentOf(pkg)    /* a module file: its directory */
    if \self~isPackage(dir, pkg) then return self~parentOf(pkg)
    do while self~parentOf(pkg) \== "." & self~isPackage(dir, self~parentOf(pkg))
      pkg = self~parentOf(pkg)
    end
    return self~parentOf(pkg)
  end
  return "."

::method parentOf private
  use strict arg path
  cut = path~lastPos("/")
  if cut = 0 then return "."
  return path~left(cut - 1)

::method isPackage private
  use strict arg dir, path
  if dir == "" then return .true
  return SysFileExists(dir || "/" || path || "/__init__.py")

::method libraryModules private
  use strict arg dir, v
  out = .array~new
  do s over v["scope"]
    if self~isTestPath(s) then iterate
    if s~right(3) == ".py" then do
      if SysFileExists(dir || "/" || s) then out~append(s)
      iterate
    end
    r = .P42hShell~run("cd" .P42hShell~q(dir) "&& find" .P42hShell~q(s) "-name '*.py' -type f | LC_ALL=C sort")
    do f over r["out"]
      if f \== "" then out~append(f)
    end
  end
  return out

::requires "P42hSupport.cls"
