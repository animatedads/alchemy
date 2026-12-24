/* UmiPolicy.cls - what the session's rules leave of the network's policy inside a
   µMI: one word, effects. The sites, the limits and the private addresses are kept
   by the MI, which does not tell them here. In the bundle this takes the place of
   the transport package's WebPolicy. Architecture: Tom Dyer. Code: Claude (Opus
   5.6), 24 Dec 2026, lane cornerman-browser.                               */
::class WebPolicy public
::constant module_version "0.1-dev9"
::constant module_lastChanged "2026-12-24"
::attribute effects get
::method init
  expose effects
  use strict arg controlled = 1
  effects = "HOLD"
::method setting
  expose effects
  use strict arg key, value
  if key \== "effects" then return -1
  value = value~upper
  if wordpos(value, "HOLD NEVER ALLOW") = 0 then return 0
  effects = value
  return 1
