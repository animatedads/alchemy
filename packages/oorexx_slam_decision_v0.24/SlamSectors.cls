/* SlamSectors.cls -- sector dispatch for the SLAM decision engine.
 * Architecture: Tom Dyer (sector-specific SLAMs behind one API front end:
 *   the customer picks the decision classes it buys through the model name;
 *   each sector carries only its own vocabulary, and a question outside it
 *   is answered "outside this sector", never guessed).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * Model names:
 *   slam-decision              routes by the shape of the state (the board)
 *   slam-decision-<sector>     one sector; a state another sector reads gets
 *                              hang_on OUTSIDE, "Outside this sector: this is
 *                              a <sector> question"
 * A planned sector is listed but not served yet (UNAVAILABLE at the door).
 */

::class SlamSectors public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

/* model name -> Directory: skill, sectors (engineering sectors), status; .nil if unknown */
::method lookup class
  use strict arg model
  m = model~string~strip~lower
  t = self~table
  if \t~hasIndex(m) then return .nil
  return t[m]

::method names class
  return self~table~allIndexes~sort

::method table class
  t = .directory~new
  call add t, "slam-decision", "auto", "", "served"
  call add t, "slam-decision-home", "home", "", "served"
  call add t, "slam-decision-tools", "tool", "", "served"
  call add t, "slam-decision-causal", "causal", "", "served"
  call add t, "slam-decision-chess", "chess", "", "served"
  call add t, "slam-decision-python", "python", "", "served"
  call add t, "slam-decision-measures", "word", "", "served"
  call add t, "slam-decision-dates", "date", "", "served"
  call add t, "slam-decision-engineering", "eng", "", "served"
  call add t, "slam-decision-physics", "eng", "physics", "served"
  call add t, "slam-decision-materials", "eng", "materials", "served"
  call add t, "slam-decision-electronics", "eng", "electronics", "served"
  call add t, "slam-decision-bash", "shell", "", "served"
  call add t, "slam-decision-suse", "shell", "suse", "served"
  call add t, "slam-decision-debian", "shell", "debian", "served"
  call add t, "slam-decision-mac", "shell", "macos", "served"
  call add t, "slam-decision-powershell", "shell", "windows", "served"
  call add t, "slam-decision-route", "route", "", "served"
  call add t, "slam-decision-repair", "repair", "", "served"
  call add t, "slam-decision-cpp", "cpp", "", "planned"
  call add t, "slam-decision-warehouse", "warehouse", "", "planned"
  return t

add: procedure
  use arg t, name, skill, sectors, status
  d = .directory~new
  d["name"] = name; d["skill"] = skill; d["sectors"] = sectors; d["status"] = status
  t[name] = d
  return

/* a plain name for a skill key, for "this is a ... question" */
::method title class
  use strict arg key
  select
    when key == "home" then return "home appliance"
    when key == "tool" then return "tool-choice"
    when key == "causal" then return "causal-reasoning"
    when key == "chess" then return "chess"
    when key == "python" then return "Python"
    when key == "eng" then return "engineering"
    when key == "date" then return "dates and times"
    when key == "word" then return "measures and word-problem"
    when key == "shell" then return "shell"
    when key == "route" then return "request-routing"
    when key == "repair" then return "repair"
    otherwise return key
  end
