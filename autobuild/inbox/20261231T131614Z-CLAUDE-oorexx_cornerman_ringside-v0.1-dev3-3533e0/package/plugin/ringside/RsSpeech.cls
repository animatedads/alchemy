/* RsSpeech.cls - the words of a step for the reader. It needs no product and no cage, so that a page can be printed anywhere.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::class RsWebSpeech public
::method init; expose name; use strict arg name, names = .nil
/* the words of a step for the reader */
::method sentence
  expose name
  use strict arg s
  below = ""; if s["near"] \== "" then below = "Below """s["near"]""", "
  select case s["verb"]
    when "open" then return "Open" name "in your web browser."
    when "type" then if s["secret"] \== .nil then t = "type your password in **"s["label"]"**."; else if s["value"] == "" then t = "empty **"s["label"]"**."; else if s["over"] \== .nil then t = "replace what is in **"s["label"]"** with `"s["value"]"`."; else t = "type `"s["value"]"` in **"s["label"]"**."
    when "choose" then t = "choose **"s["value"]"** in **"s["label"]"**."
    when "click" then t = "select **"s["label"]"**."
    when "answer" then return "Answer" word("OK Cancel", 1 + (s["value"]~lower \== "yes")) "to the question."
  end
  if below == "" then return t~left(1)~upper || t~substr(2)
  return below || t
::class RsCageSpeech public
::method init; expose names; use strict arg name, names
::method sentence
  expose names
  use strict arg s
  who = s["at"]; if names[who~upper] \== .nil then who = names[who~upper]
  select case s["verb"]
    when "open" then return "At" who", connect to `"s["value"]"`."
    when "type" then if s["secret"] \== .nil then return "Type your password in **"s["label"]"**."; else if s["value"] == "" then return "Empty **"s["label"]"**: put the cursor at its start and press **Field Exit**."; else if s["over"] \== .nil then return "Type `"s["value"]"` at the start of **"s["label"]"**, over what is there, and press **Field Exit**."; else return "Type `"s["value"]"` in **"s["label"]"**."
    when "press" then return "Press **"s["value"]"**."
    when "line" then return "At" who", type: `"s["value"]"`"
    when "happen" then do
      w = s["value"]; if w~word(1)~lower == "power" then do; h = w~word(2)~lower; m = w~word(3)~upper; if wordPos(h, "on off") = 0 then do; m = w~word(2)~upper; h = w~word(3)~lower; end; if h == "on" then return m "has power again."; return m "has no power any more."; end
      return "The cable" w~word(2)~upper "is" word("cut mended", 1 + (w~word(1)~lower == "mend"))"."
    end
  end
