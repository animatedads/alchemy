/* TextPart.cls - what every class of the text extender answers (v0.1-dev3).                                   */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.                                             */
/* what every part of this file answers */
::class TextPart public
::method module_version class
  return "0.1-dev3"
::method module_lastChanged class
  return "2026-12-27"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged
/* a message for the caller: SQL shows it as the reason of a failed statement */
::method refuse class
  use strict arg text
  raise syntax 93.900 array(text)

