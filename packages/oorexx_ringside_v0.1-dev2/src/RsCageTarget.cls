/* RsCageTarget.cls - machines and terminals of a Steel Cage: a shell, a console, a 5250 screen, and what can go wrong with them.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). Used unchanged: Steel Cage, AlchemyOS4 and all that stands in it. */
::requires "RsView.cls"
::requires "RsSpeech.cls"
::requires "SteelCage.cls"
::class RsCageTarget public
::attribute name get
::constant VERBS "open type press line happen"
::method init
  expose name cage seat typed view begin names screens
  use strict arg name, model, folder, words = (.directory~new)   /* words: what the reader calls a machine, by its name in the cage */
  names = words; screens = .directory~new
  cage = .SteelCage~fromFile(model, folder); begin = cage~steps~items; seat = ""; typed = .array~new; view = .nil
::method reset; expose cage begin seat typed view screens; screens = .directory~new; if cage~steps~items > begin then ignore = cage~rematch(cage~steps~items - begin); seat = ""; typed = .array~new; view = .nil
::method see; expose view; if view == .nil then .RsFault~raise("NOT_OPEN", "nothing is open yet"); return view
/* a machine by its name; .nil when it is not one of this cage */
::method machine private; expose cage; use strict arg n; signal on syntax; return cage~thing(n~upper); syntax: return .nil
::method needs private                      /* the right kind of thing for the verb, or a sentence that helps */
  use strict arg at, terminal
  m = .nil; if at \== "" then m = self~machine(at); if m == .nil then .RsFault~raise("NOT_THERE", "say with at which machine; there is no machine """at"""")
  is = m~hasMethod("SCREEN")
  if terminal, \is then .RsFault~raise("INVALID", at "is not a terminal. Give it a command line: verb line, at" at", value = the command")
  if \terminal, is then .RsFault~raise("INVALID", at "is a terminal. Use open, then type into a field, then press ENTER")
/* the terminal that is meant, with its last screen, after another machine was used */
::method turnTo; expose seat screens view; use strict arg at; at = at~upper; if screens[at] \== .nil then do; seat = at; view = screens[at]; end
::method act
  expose cage seat typed view screens
  use strict arg verb, control = .nil, value = "", at = ""
  select case verb
    when "open" then do                      /* a terminal and where it connects to */
      self~needs(at, .true); if value == "" then .RsFault~raise("INVALID", "say with value the address to connect to")
      seat = at~upper; typed = .array~new; o = cage~do(seat": connect" value); view = self~screen(o); screens[seat] = view
    end
    when "type" then do                      /* it is only typed: the machine hears it with the next key */
      typed~append(control~ref value); if \control~secret then control~value = value; return view
    end
    when "press" then do
      if seat == "" then .RsFault~raise("NOT_OPEN", "no terminal is open yet: open, at a terminal, value = the address")
      l = ""; do t over typed; l = l "/" t; end; typed = .array~new
      o = cage~do(seat":" value~upper l~substr(4)); view = self~screen(o); screens[seat] = view
    end
    when "line" then do
      self~needs(at, .false); if value == "" then .RsFault~raise("INVALID", "say with value the command")
      o = cage~do(at": "value); view = .RsView~new(at~upper, at~upper, o~makeArray("0a"x), .array~new)
    end
    when "happen" then do                    /* only these three: they are what a data centre does by itself */
      if wordPos(value~word(1)~lower, "cut mend power") = 0 then .RsFault~raise("INVALID", "what can happen is: cut CABLE, mend CABLE, power off NAME, power on NAME")
      o = cage~do(value); view = .RsView~new("-", "-", o~makeArray("0a"x), .array~new)
    end
    otherwise .RsFault~raise("INVALID", "a cage knows:" self~VERBS)
  end
  return view
/* a 5250 screen: a field is called by the words before it */
::method screen private
  expose cage seat
  use strict arg said
  p = cage~thing(seat)~screen
  if p == .nil then return .RsView~new(seat, seat, said~makeArray("0a"x), .array~new)
  rows = p["ROWS"]; cs = .array~new
  do f over p["FIELDS"]
    r = f["ROW"]; before = rows[r]~left(max(0, f["COL"] - 1)); do g over p["FIELDS"]; if g["ROW"] = r, g["COL"] < f["COL"] then before = " "before~substr(g["COL"] + g["LENGTH"]); end
    l = before~translate(" ", ".:")~space; if l == "" & r > 1 then l = rows[r - 1]~translate(" ", ".:")~space
    if l == "===>" | l == "" then l = "the command line"
    cs~append(.RsControl~new("field", l, r, r f["COL"], f["TEXT"]~strip, f["HIDDEN"]))
  end
  t = ""; do x over rows; if x~strip \== "" then do; t = x~space; leave; end; end
  return .RsView~new(t, t, rows, cs)
::method sentence; expose names; use strict arg s; return .RsCageSpeech~new("", names)~sentence(s)
