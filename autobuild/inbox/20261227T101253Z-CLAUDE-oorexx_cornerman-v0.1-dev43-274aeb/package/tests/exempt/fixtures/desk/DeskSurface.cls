/* DeskSurface.cls -- a test plugin for Cornerman v0.1-dev35 (tests only): tools inside and outside the allowance.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-24. */
::requires "CornermanPlugins.cls"

::class DeskSurface public subclass CmPluginSurface
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-24"
::method ran class
  expose n
  if \var("n") then n = 0
  if arg() > 0 then n = n + 1
  return n
::method PAID protected
  x = self~class~ran(1)
  x = self~context(arg(1, "A"))~meter("desk.work", 1)
  return self~ok("paid", "DONE")
::method REVIEW protected
  /* outside the allowance, and yet it reports facts that have a rate: its own, and those of a plugin that it calls */
  ctx = self~context(arg(1, "A"))
  x = ctx~meter("desk.work", 1)
  x = ctx~meter("desk.work", 1)
  if self~toolArgs("desk.review", arg(1, "A"))["deep"] == "yes" then x = ctx~call("prov.look")
  return self~ok("reviewed", "DONE")
::method doorPaid protected
  x = self~class~ran(1)
  x = self~context(arg(1, "A"))~meter("desk.work", 1)
  return self~answer('{"paid":true}')
::method doorReview protected
  x = self~context(arg(1, "A"))~meter("desk.work", 1)
  return self~answer('{"reviewed":true}')
::method answer private
  use strict arg text
  d = .directory~new
  d["status"] = 200
  d["body"] = text
  return self~ok(d, "ANSWERED")
