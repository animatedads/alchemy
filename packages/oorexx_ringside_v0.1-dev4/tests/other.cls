/* other.cls - a target from elsewhere: a lamp with one switch.  Claude (Opus 5.6) */
::requires "RsView.cls"
::class Lamp public
::attribute name get
::method init; expose name on word; use strict arg d; name = d["name"]; word = d["with"]["GLOW"]; on = 0
::method reset; expose on; on = 0
::method see; expose on word; return .RsView~new("lamp", "Lamp", .array~of("The lamp is" word("off" word, on + 1)), .array~of(.RsControl~new("key", "F6", 1, "F6")))
::method act; expose on; use strict arg verb, control = .nil, value = "", at = ""; if value == "F9" then x = .nil~nothing; if verb == "press" then on = 1 - on; return self~see
::method sentence; use strict arg s; return .LampSpeech~new(.nil)~sentence(s)
::class LampSpeech public
::method init; use strict arg d
::method sentence; use strict arg s; return "Push **"s["value"]"**."
