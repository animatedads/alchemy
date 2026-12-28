/* DeskFault.cls -- Cornerman desktop: an error that a handler took is announced, never swallowed (Tom Dyer's rule for "signal on"; SH01-SH04,
 * REQ-00016373). One line: the place, rc, sigl, the condition, the number of the error, and where it was raised. The text of the
 * error is left out, because it can hold what the person typed: "Nonnumeric value ("...")". Of condition("D") only the length is written.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
::requires "LoggingCore.cls"
::class DeskFault public
::constant module_version "0.1-dev21"
::constant module_lastChanged "2026-12-28"
::constant MOST 20                       -- lines of one place, then it says that it stops
::attribute log class                    -- a DeskLog, or .nil: then the error stream
::method init class
  expose counts
  counts = .stringTable~new; self~log = .nil; forward class (super)
/* in a handler: .DeskFault~announce("DeskX~method", rc, sigl, condition("O")). Without a condition nothing happened, and nothing is said */
::method announce class unguarded
  expose counts
  use strict arg place, code, line, c, d = ""
  signal on any name lost
  if c == .nil then return
  n = counts[place]; if n == .nil then n = 0
  n = n + 1; counts[place] = n; if n > self~MOST then return
  t = "handled in" place": rc" code", sigl" line", condition" c~condition
  if c~hasIndex("CODE") then t = t || ", error" c~code
  if c~hasIndex("PROGRAM") then t = t || ", raised in" filespec("name", c~program~string) "line" c~position
  if d~string \== "" then t = t || ", D of" d~string~length "characters"
  if n = self~MOST then t = t || ". No more of this place is written"
  if self~log == .nil then .error~lineout("cornerman-desktop" t); else self~log~note(t, .Log~WARN)
  return
lost:                                    -- the last resort: it can have no other handler
  .error~lineout("cornerman-desktop: a fault could not be announced: rc" rc "sigl" sigl condition("C"))
