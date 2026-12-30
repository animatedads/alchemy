/* RsWebTarget.cls - a web site through the ooRexx browser (lane cornerman-browser), by its public calls.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). Browser: Muse and Claude.
   The operator gives the sites and the way back to an empty product. The writer can change neither. */
::requires "RsView.cls"
::requires "RsSpeech.cls"
::requires "BrowserSession.cls"
::requires "SessionRules.cls"
::requires "JsonText.cls"
::class RsWebTarget public
::attribute name get
::constant VERBS "open type choose click answer"
::method init
  expose name home rules undo session view asked
  use strict arg name, home, rulesText, undo
  rules = .SessionRules~new(rulesText); session = .BrowserSession~new(rules); view = .nil; asked = .nil
/* an empty product, and a browser that remembers nothing */
::method reset
  expose session rules undo view
  x = session~perform("close"); session = .BrowserSession~new(rules); view = .nil; asked = .nil
  if undo \== "" then do; said = .array~new; wrong = .array~new; address system undo with output using (said) error using (wrong); if rc \= 0 then .RsFault~raise("OPERATOR", "the product could not be set back"); end
::method see; expose view; if view == .nil then .RsFault~raise("NOT_OPEN", "nothing is open yet"); return view
::method act
  expose session home view asked
  use strict arg verb, control = .nil, value = ""
  select case verb
    when "open" then a = self~ask("fetch", "url", home)
    when "type" then a = self~ask("type", "ref", control~ref, "text", value)
    when "choose" then a = self~ask("choose", "ref", control~ref, "option", value)
    when "click" then do
      before = session~browser~alertsList~items; a = self~ask("click", "ref", control~ref); question = ""
      all = session~browser~alertsList; if all~items > before then if all~lastItem~abbrev("(confirm) ") then question = all~lastItem~substr(11)
      if question \== "" then asked = .array~of(control~label, control~line, a["page"]["url"]~string)
      view = self~made(a); if question \== "" then view~question = question
      return view
    end
    /* The browser answers every question box with no (Browser.cls: there is nobody at the screen). For yes the page is
       opened again without its scripts and the same button is used. Asked for in lane cornerman-browser: a way to say yes. */
    when "answer" then do
      if asked == .nil then .RsFault~raise("NO_QUESTION", "nothing was asked")
      was = asked; asked = .nil
      if value~lower \== "yes" then return self~act("read")
      v = self~made(self~ask("fetch", "url", was[3], "scripts", .JsonFlag~new(0))); best = .nil
      do c over v~controls; if c~label == was[1] then if best == .nil then best = c; else if abs(c~line - was[2]) < abs(best~line - was[2]) then best = c; end
      a = self~ask("click", "ref", best~ref)
    end
    when "read" then a = self~ask("read")
    otherwise .RsFault~raise("INVALID", "a web page knows:" self~VERBS)
  end
  view = self~made(a); return view
::method ask private
  expose session
  use strict arg verb, ...
  d = .directory~new; do i = 2 to arg() by 2; d[arg(i)] = arg(i + 1); end
  a = session~perform(verb, d)
  if a["code"] \== "OK" then .RsFault~raise(a["code"], a["detail"])
  return a
::method made private
  expose home
  use strict arg a
  p = a["page"]; lines = .array~new; at = .directory~new
  do l over a["screen"]; parse var l n ": " t; if \n~datatype("W") then iterate; lines~append(t); at[n + 0] = lines~items; end
  cs = .array~new
  do e over a["elements"]
    n = e["line"]~string; i = 1; if at~hasIndex(n + 0) then i = at[n + 0]
    v = ""; if e~hasIndex("value") then v = e["value"]~string
    s = .false; if e~hasIndex("secret") then s = e["secret"]~string == "1"
    cs~append(.RsControl~new(e["kind"], self~spoken(e["label"]), i, e["ref"], v, s))
  end
  u = p["url"]~string; if u~pos("?") > 0 then u = u~left(u~pos("?") - 1)
  place = ""; do w over u~substr(home~length + 1)~makeArray("/"); if w~datatype("W") then w = "*"; place = place"/"w; end
  v = .RsView~new(place, p["title"]~string, lines, cs)
  if a~hasIndex("notices") then v~notices = a["notices"]
  return v
::method sentence; expose name; use strict arg s; return .RsWebSpeech~new(name)~sentence(s)
/* a label as a person says it: without a picture at its edges */
::method spoken private
  use strict arg t
  t = t~string~translate(" ", "0a09"x)~changeStr("C2A0"x, " ")~space
  do while t \== "", t~left(1) >> "7f"x; t = t~substr(2)~strip; end
  if t == "" then return "(no name)"
  return t
