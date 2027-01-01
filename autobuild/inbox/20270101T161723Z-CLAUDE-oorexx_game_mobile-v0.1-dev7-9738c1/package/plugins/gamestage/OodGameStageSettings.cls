/* OodGameStageSettings.cls -- the builder's values, checked.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  CPL 1.0. */
::requires "OodComponents.cls"
::class OodGameStageSettings public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-01"
::method apply class                     -- "" when taken, else why not
  use strict arg design, name, values
  text = design~getProp(name, "settings")
  now = oodSettings(text)
  do key over .array~of("GAME", "FILE", "START")
    if values~hasIndex(key) then now[key] = values[key]~strip
  end
  if \now["GAME"]~datatype("S") | now["GAME"]~pos(".") > 0 then return "The game's class is one ooRexx name, not '"now["GAME"]"'"
  file = now["FILE"]
  if file == "" | file~pos("..") > 0 | file~verify('/\:', "M") > 0 then return "The game's file is a name beside the program, not '"file"'"
  do key over .array~of("GAME", "FILE", "START")
    text = oodSettingsAdd(text, key~lower, now[key])
  end
  design~setProp(name, "settings", text)
  return ""
