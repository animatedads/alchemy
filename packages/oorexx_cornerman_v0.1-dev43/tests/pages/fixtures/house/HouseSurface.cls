/* HouseSurface.cls -- a test plugin for Cornerman v0.1-dev43 (tests only).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-27. */
::requires "CornermanPlugins.cls"

::class HouseSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-27"
::method NOTE class
  use arg ctx, args
  st = ctx~store("notes")
  x = st~put("k", args["text"])
  m = ctx~meter("house.work", 3)
  bad = ctx~meter("asker.work", 5)
  d = .directory~new
  d["id"] = ctx~pluginId
  d["account"] = ctx~account
  d["tenant"] = ctx~tenant
  d["request"] = ctx~requestId
  d["value"] = st~get("k")
  d["theirs"] = (ctx~store("asks") == .nil)
  d["metered"] = m
  d["badmeter"] = bad
  return .WireUIResult~success(d, "NOTED")
::method FAR class
  use arg ctx, args
  r = ctx~call("third.word")
  return .WireUIResult~success(r~code, "FAR")
::method BOOM class
  use arg ctx, args
  x = ctx~call("third.word")
  x = 1 / 0
::method ROUND class
  use arg ctx, args
  return ctx~call("house.round")
::method GETIT protected
  v = arg(1, "A")
  return self~ok(self~context(v)~store("notes")~get("k"), "GOT")
