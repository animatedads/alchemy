/* run_integration.rex -- run every test an integration.json lists, in order,
 *  from the package directory, logging each through the estate's
 *  oorexx_logging as it finishes.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/run_integration.rex PACKAGE_DIR [LOGFILE]
 *  The tests run with PACKAGE_DIR as the current directory: ooRexx looks in
 *  the current directory before REXX_PATH, so running a package's tests from
 *  anywhere else can load another copy of its classes.
 *  Exit 0 when every test exits 0.
 */
parse arg dir logFile .
if dir = "" then do; say "usage: rexx bin/run_integration.rex PACKAGE_DIR [LOGFILE]"; exit 2; end
logging = .SlamDecisionLogging~new(logFile, .true)
log = logging~loggerFor(.IntegrationRunner~new, "RUN")
fails = .IntegrationRunner~new~runAll(dir, log)
logging~close
exit fails > 0

::requires "SlamDecisionRun.cls"

::class IntegrationRunner public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-21"

::method runAll
  use strict arg dir, log
  j = .json~new
  s = .stream~new(dir || "/integration.json")
  if s~open("read") \= "READY:" then do; log~log(.Log~ERROR, "cannot read" dir || "/integration.json"); return 1; end
  text = s~charin(1, s~chars); s~close
  d = j~fromJson(.JsonText~utf8(text))
  saved = directory()
  call directory dir
  out = "/tmp/run_integration." || date("S") || time("S") || ".out"
  fails = 0; n = 0
  do t over d["tests"]
    n = n + 1
    call time "R"
    address system t["argv"]~makeString("L", " ") "> '" || out || "' 2>&1"
    code = rc
    last = self~lastLine(out)
    if code \= 0 then do
      fails = fails + 1
      log~log(.Log~ERROR, "FAIL" t["name"] format(time("E"),,1) "s |" last)
    end
    else log~log(.Log~INFO, "ok" t["name"] format(time("E"),,1) "s |" last)
  end
  call directory saved
  call SysFileDelete out
  log~log(.Log~INFO, "integration:" n "tests," fails "failed")
  return fails

::method lastLine
  use strict arg file
  last = ""
  s = .stream~new(file)
  if s~open("read") \= "READY:" then return ""
  do while s~lines > 0
    l = s~linein
    if l~strip \== "" then last = l~strip
  end
  s~close
  return last~left(90)
