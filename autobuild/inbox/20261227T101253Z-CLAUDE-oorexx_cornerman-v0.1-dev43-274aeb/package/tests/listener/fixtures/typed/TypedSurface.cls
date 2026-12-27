/* TypedSurface.cls -- the test plugin "typed" for Cornerman v0.1-dev25 (tests only): answers
 * of every JSON type, a long one, and three the core must refuse (TV01, TV02).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-21. */
::requires "CornermanPlugins.cls"

::class TypedSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-21"

::method GIVE protected
  a = self~toolArgs("typed.give", arg(1, "A"))
  d = .directory~new
  select
    when a["what"] == "types" then do
      d["count"] = .CmJsonNum~new(42)
      d["ratio"] = .CmJsonNum~new("-2.5")
      d["yes"] = .CmJsonBool~true
      d["no"] = .CmJsonBool~false
      d["digits"] = "0042"
      d["none"] = .nil
      inner = .directory~new
      inner["n"] = .CmJsonNum~new(1)
      d["list"] = .array~of(.CmJsonNum~new(1), "1", .CmJsonBool~true, inner)
    end
    when a["what"] == "number" then return self~ok(.CmJsonNum~new(7))
    when a["what"] == "long" then do
      l = .array~new
      do i = 1 to 6000
        l~append(.CmJsonNum~new(i))
      end
      d["list"] = l
    end
    when a["what"] == "huge" then d["text"] = copies("x", 1048577)
    when a["what"] == "object" then d["thing"] = .File~new("/etc/hosts")
    when a["what"] == "raw" then d["raw"] = .CmJsonRaw~new("{broken")
    otherwise raise syntax 93.900 array("typed secret reason")
  end
  return self~ok(d)
