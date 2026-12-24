/* CalcSurface.cls -- a test plugin for Cornerman v0.1-dev33 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-23. */
::requires "CornermanPlugins.cls"

::class CalcSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-23"
::method WORK protected
  v = arg(1, "A")
  a = self~toolArgs("calc.work", v)
  ctx = self~context(v)
  d = .directory~new
  d["steps"] = ctx~meter("calc.steps", a["n"])
  d["runs"] = ctx~meter("calc.runs", 1)
  d["unrated"] = ctx~meter("calc.unrated", 7)
  return self~ok(d, "DONE")
::method FAIL protected
  v = arg(1, "A")
  x = self~context(v)~meter("calc.steps", 1000)
  return self~failed("CONFLICT", "it did not work")
::method ODD protected
  ctx = self~context(arg(1, "A"))
  d = .directory~new
  t = ""
  do q over .array~of("1.5", "-1", "x", "")
    t = t || ctx~meter("calc.steps", q)
  end
  d["answers"] = "a" || t || ctx~meter("not.mine", 1)
  return self~ok(d, "DONE")
::method BOTH protected
  ctx = self~context(arg(1, "A"))
  x = ctx~meter("calc.steps", 1000)
  d = .directory~new
  d["looked"] = ctx~call("prov.look")
  d["after"] = "a" || ctx~meter("prov.lookups", 5)
  return self~ok(d, "DONE")
