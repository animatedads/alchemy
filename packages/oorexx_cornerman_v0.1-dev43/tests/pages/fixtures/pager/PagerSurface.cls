/* PagerSurface.cls -- a test plugin for Cornerman v0.1-dev43 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-27. */
::requires "CornermanPlugins.cls"

::class PagerSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-27"
::method ran class
  expose n
  if \var("n") then n = 0
  if arg() > 0 then n = n + 1
  return n
::method hostStopping class
  /* its word to the world: a file whose name the test puts beside the host's place */
  f = value("CM_TEST_WORD", , "ENVIRONMENT")
  if f \== "" then call lineout f, "TOLD" self~ran
  if f \== "" then call lineout f
  how = value("CM_TEST_HOW", , "ENVIRONMENT")
  if how == "breaks" then x = 1 / 0
  if how == "hangs" then x = .EventSemaphore~new~wait(60)
::method LOOK protected
  v = arg(1, "A")
  a = self~toolArgs("pager.look", v)
  x = self~class~ran(1)
  d = .directory~new
  d["text"] = a["text"]
  d["account"] = self~context(v)~account
  d["whole"] = .CmJsonNum~new("42")
  return self~ok(d, "LOOKED")
::method KEEP protected
  v = arg(1, "A")
  a = self~toolArgs("pager.keep", v)
  x = self~class~ran(1)
  c = self~context(v)
  x = c~store("notes")~put("k", a["text"])
  x = c~meter("pager.work", 2)
  d = .directory~new
  d["kept"] = c~store("notes")~get("k")
  return self~ok(d, "KEPT")
::method SLOW protected
  x = self~class~ran(1)
  x = .EventSemaphore~new~wait(2)
  return self~ok("slept", "SLEPT")
::method REFUSE protected
  x = self~class~ran(1)
  return self~failed("CONFLICT", "the plugin says <no>")
::method HIDDEN protected
  x = self~class~ran(1)
  return self~ok("hidden", "HIDDEN")
