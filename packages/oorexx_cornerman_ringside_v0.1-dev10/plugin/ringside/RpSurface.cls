/* RpSurface.cls - Ringside as a Cornerman plugin in the core (RP1 to RP10 in tests/expected.txt).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 30 December 2026.  Lane ringside.
 * The desk (RsWriter, RsBook, RsView, RsPrint, RsSpeech) is oorexx_ringside v0.1-dev8, copied unchanged into this folder.
 * The product is used only through tools of the browser plugin, by context~tool (core dev42). A pass that waits is thrown
 * away and run again, and a request has few passes. So RpTarget remembers every answer of the browser by its place in the
 * work: what was answered is never asked again, and a call that stops halfway goes on from there. */
::requires "CornermanPlugins.cls"
::requires "RpTools.cls"
::requires "RsWriter.cls"
::requires "RsPrint.cls"
::requires "RsSpeech.cls"
::requires "json.cls"
::class RpSurface public subclass CmPluginSurface
::method module_version class; return "0.1-dev10"
::method module_lastChanged class; return "2026-12-31"
::method tool_guide protected; return self~carry("guide", arg(1, "A"))
::method tool_open protected; return self~carry("open", arg(1, "A"))
::method tool_look protected; return self~carry("look", arg(1, "A"))
::method tool_try protected; return self~carry("try", arg(1, "A"))
::method tool_begin protected; return self~carry("begin", arg(1, "A"))
::method tool_step protected; return self~carry("step", arg(1, "A"))
::method tool_expect protected; return self~carry("expect", arg(1, "A"))
::method tool_end protected; return self~carry("end", arg(1, "A"))
::method tool_drop protected; return self~carry("drop", arg(1, "A"))
::method tool_undo protected; return self~carry("undo", arg(1, "A"))
::method tool_inorder protected; return self~carry("inorder", arg(1, "A"))
::method tool_check protected; return self~carry("check", arg(1, "A"))
::method tool_read protected; return self~carry("read", arg(1, "A"))
::method tool_voice protected; return self~carry("voice", arg(1, "A"))
::method tool_print protected; return self~carry("print", arg(1, "A"))
::method carry private
  use strict arg tool, values
  c = self~context(values); given = self~toolArgs("ringside."tool, values); a = .directory~new
  do k over given~allIndexes; v = given[k]~string; if v \== "" then a[k] = v; end
  st = c~store("books"); if st == .nil then return self~failed("PLUGIN_UNAVAILABLE", "no store for this account")
  r = .RpDesk~new(c, st)~run(tool, a)
  if r == .nil then return self~ok("waiting")                 /* the core runs this pass again when the browser has answered */
  if r["fail"] \== .nil then return self~failed(r["fail"], r["text"])
  if r["meter"] \== .nil then x = c~meter("ringside.checks", 1)
  o = .directory~new; o["state"] = .JsonString~new(r["state"]); t = r["text"]; if \.CmJson~utf8(t) then t = t~translate(, xrange("80"x, "FF"x), "?")
  if t~length > 200000 then t = t~left(200000) || "0a"x"(cut here: too long for one answer)"
  o["text"] = .JsonString~new(t); return self~ok(o, "DONE")

/* ---- one call of a tool for one person ---- */
::class RpDesk public
::constant BUDGET 5              /* new answers of the browser in one request: each costs a pass, and a request has 8 (PT10) */
::constant MOST 60               /* calls of one task that are kept */
::method init; expose c st; use strict arg c, st
::method says private; use strict arg state, text; d = .directory~new; d["state"] = state; d["text"] = text; return d
::method fails private; use strict arg code, text; d = .directory~new; d["fail"] = code; d["text"] = text; return d
::method run
  expose c st
  use strict arg tool, a
  if tool == "guide" then do; here = ""; if c~hasTool("browser.fetch") then here = "a web site (url)"; if c~hasTool("cage.type") then here = (here "a Steel Cage (cage)")~strip~changeStr(") a", "), a"); if here == "" then here = "nothing: neither the browser nor the cage builder is installed"
    return self~says("OK", .RpTools~guide || "0a"x || "What can be documented here now:" here".")
  end
  name = a["book"]; if name~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-") > 0 then return self~fails("INVALID_ARGUMENT", "book is a name of letters, digits, _ and -")
  home = st~get("home:"name); text = st~get("book:"name)
  if tool == "open" then do
    u = self~of(a, "url"); g = self~of(a, "cage"); if (u == "") == (g == "") then return self~fails("INVALID_ARGUMENT", "give url (a web site) or cage (the id of a network that is switched on), one of them")
    if g \== "" then do      /* dev2 (RP12): a network of the cage builder */
      if g~length > 8 | g~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 then return self~fails("INVALID_ARGUMENT", "cage is the id of a network, such as d1")
      if \c~hasTool("cage.type") then return self~fails("PLUGIN_UNAVAILABLE", "the cage builder (plugin cage) is not installed here, so a cage cannot be documented")
      u = "cage:"g
    end
    else do
      if \(u~abbrev("https://") | u~abbrev("http://")) | u~verify(xrange("21"x, "7e"x)) > 0 then return self~fails("INVALID_ARGUMENT", "url is an address that begins with https://")
      if \c~hasTool("browser.fetch") then return self~fails("PLUGIN_UNAVAILABLE", "the browser (plugin browser) is not installed here, so a web site cannot be documented")
    end
    if text == .nil then do; b = .RsBook~new(a["product"], self~of(a, "title"), self~of(a, "reader")); if \st~put("book:"name, b~text) then return self~fails("INTERNAL", "the book could not be kept"); end
    if \st~put("home:"name, u) then return self~fails("INTERNAL", "the book could not be kept")
    where = u; if u~abbrev("cage:") then where = "the cage" u~substr(6)
    if text == .nil then return self~says("OK", "The book" name "is made. Its product is at" where". Go on with look, try and begin.")
    return self~says("OK", "The book" name "is open: it has" self~book(text)~topics~items "part(s). Its product is at" where".")
  end
  if home == .nil | text == .nil then return self~fails("NOT_FOUND", "there is no book" name": make it with ringside.open")
  book = self~book(text)
  if tool == "read" then return self~says("OK", book~text)
  if tool == "print" then do
    speech = .RsWebSpeech~new(book~product); if home~abbrev("cage:") then speech = .RsCageSpeech~new("", .directory~new)
    p = .RsPrint~new(book, speech); f = a["form"]~upper
    select case f; when "MD" then t = p~markdown; when "LLM" then t = p~howto; when "ODD" then t = p~odd; otherwise return self~fails("INVALID_ARGUMENT", "form is MD, LLM or ODD"); end
    return self~says("OK", t)
  end
  if tool == "voice" then return self~voice(name, book, home, a)
  /* the writer's tools: what was done for the open task is done again from what the browser answered then */
  s = self~state(st~get("state:"name)); calls = s["calls"]; recs = s["recs"]; part = s["part"]
  sig = tool; do k over a~allIndexes~sort; if k \== "book" then sig = sig || "0a"x || k"="a[k]; end
  if part \== .nil then if part["sig"] \== sig then part = .nil          /* another call: what waited is left */
  if part == .nil then do; part = .directory~new; part["sig"] = sig; part["seq"] = s["seq"] + 1; part["recs"] = .array~new; part["tries"] = 0; part["approval"] = ""; end
  if wordPos(tool, "check inorder") > 0, calls~items > 0 then return self~says("REFUSED", "REFUSED OPEN: a task is open or things were tried. Use end or drop, then" tool".")
  if calls~items >= self~MOST, wordPos(tool, "end drop") = 0 then return self~says("REFUSED", "REFUSED LONG: this task has" calls~items "calls. Use end or drop.")
  if home~abbrev("cage:") then do      /* dev2 (RP13, RP14): a cage; its password is the cage's own and is typed by the desk */
    target = .RpCageTarget~new(c, home, book~product); given = .directory~new; given["Password"] = "SESAME"; w = .RsWriter~new(target, book, "", given)
  end
  else do; target = .RpTarget~new(c, home, book~product); w = .RsWriter~new(target, book); end
  do i = 1 to calls~items; target~feed(recs[i]); x = w~call(calls[i]["tool"], calls[i]["args"]); end
  target~shelf = name; target~live(part, self~BUDGET)      /* dev6 (RC24): the key of each use names the book */
  signal on syntax name stopped
  out = w~call(tool, a)
  signal off syntax
  s["seq"] = part["seq"]; s["part"] = .nil
  if out~abbrev("REFUSED") then do; if \st~put("state:"name, self~text(s)) then return self~fails("INTERNAL", "the work could not be kept"); return self~says("REFUSED", out); end
  call = .directory~new; call["tool"] = tool; call["args"] = a; meter = .nil
  select
    when tool == "begin" then do; s["calls"] = .array~of(call); s["recs"] = .array~of(target~mine); end
    when wordPos(tool, "end drop check inorder") > 0 then do
      s["calls"] = .array~new; s["recs"] = .array~new
      if tool \== "drop" then if \st~put("book:"name, book~text) then return self~fails("INTERNAL", "the book could not be kept")
      if tool == "check" then meter = 1
    end
    otherwise calls~append(call); recs~append(target~mine)
  end
  if \st~put("state:"name, self~text(s)) then return self~fails("INTERNAL", "the work could not be kept")
  r = self~says("OK", out); r["meter"] = meter; return r
stopped:
  o = condition("O"); stop = .nil; ad = o["ADDITIONAL"]; if ad~isA(.array) then do x over ad; if x~isA(.RpStop) then stop = x; end
  if stop == .nil then raise propagate
  if stop~kind == "WAIT" then return .nil
  part["recs"] = target~mine; s["seq"] = part["seq"]; s["part"] = part
  if stop~kind == "PERSON" then do; part["tries"] = part["tries"] + 1; part["approval"] = stop~text~word(1); end
  if \st~put("state:"name, self~text(s)) then return self~fails("INTERNAL", "the work could not be kept")
  if stop~kind == "PERSON" then return self~says("WAITS_FOR_PERSON", "WAITS_FOR_PERSON: this would send data to" stop~text~subword(2)". Nothing is sent and nothing is written yet. The person says yes or no on Cornerman's approvals page. Then make the same call again. No tool can say yes.")
  return self~says("MORE", "MORE: under way," target~mine~items "answer(s) of the product so far. Make the same call again.")
/* dev5 (RC20, RC21, RP20): the manual as MD goes to Brand, and Brand's answer comes back as it is.  The number in the key is kept,
   so a pass that waits uses the same key again and a later call a new one. */
::method voice private
  expose c st
  use strict arg name, book, home, a
  if \c~hasTool("brand.check") then return self~fails("PLUGIN_UNAVAILABLE", "the brand plugin (brand) is not installed here, so a manual cannot be checked against a brand")
  speech = .RsWebSpeech~new(book~product); if home~abbrev("cage:") then speech = .RsCageSpeech~new("", .directory~new)
  rest = .RsPrint~new(book, speech)~markdown; parts = .array~new
  do while rest \== "", parts~items < 5
    if rest~length <= 20000 then do; parts~append(rest); rest = ""; end
    else do; at = rest~left(20000)~lastPos("0a"x); if at < 1 then do; at = 20000; do while at > 1, rest~subchar(at + 1) >>= "80"x, rest~subchar(at + 1) << "C0"x; at -= 1; end; end; parts~append(rest~left(at)); rest = rest~substr(at + 1); end
  end
  s = self~state(st~get("state:"name)); s["seq"] = s["seq"] + 1; out = .array~new
  do i = 1 to parts~items
    d = .directory~new; d["brand"] = a["brand"]; d["text"] = parts[i]; if a["channel"] \== .nil then d["channel"] = a["channel"]
    r = c~tool("brand.check", d, name"/voice"s["seq"]"."i)
    if r["state"] == "WAIT" then return .nil
    if r["state"] \== "ANSWERED" then return self~fails("PLUGIN_UNAVAILABLE", "brand.check cannot be used now:" r["why"] r["detail"])
    if \r["ok"] then return self~fails(r["code"], copies("part" i "of" parts~items": ", parts~items > 1) || r["detail"])
    if parts~items > 1 then out~append("Part" i "of" parts~items":")
    out~append(.RpJson~text(r["value"]))
  end
  if rest \== "" then out~append("NOT CHECKED: the last" rest~length "characters of the book.")
  if \st~put("state:"name, self~text(s)) then return self~fails("INTERNAL", "the work could not be kept")
  return self~says("OK", "What Brand says (brand.check of the plugin brand, on the book printed as MD; Ringside adds nothing and changes nothing):" || "0a"x || out~makeString("L", "0a"x))
::method of private; use strict arg a, k; if a[k] == .nil then return ""; return a[k]
::method book private
  use strict arg text
  d = .json~new~fromJSON(text); b = .RsBook~new(d["product"], d["title"], d["reader"]); b~checked = d["checked"]; do t over d["topics"]; b~put(t); end; return b
/* the work between calls: seq, the calls of the open task, the browser's answers for each, and a call that is under way */
::method state private
  use strict arg text
  if text == .nil then do; s = .directory~new; s["seq"] = 0; s["calls"] = .array~new; s["recs"] = .array~new; s["part"] = .nil; return s; end
  s = .json~new~fromJSON(text); if s["part"] == "" then s["part"] = .nil; return s
::method text private
  use strict arg s
  d = .directory~new; d["seq"] = s["seq"]; d["calls"] = s["calls"]; d["recs"] = s["recs"]; d["part"] = s["part"]; if d["part"] == .nil then d["part"] = ""
  return .RpJson~text(d)

/* why the work stops in the middle of a call: WAIT (the core runs the pass again), MORE, PERSON */
::class RpStop public
::attribute kind get
::attribute text get
::method init; expose kind text; use strict arg kind, text = ""
::method now class; use strict arg kind, text = ""; raise syntax 93.900 array (self~new(kind, text))

/* JSON of texts only: a text that looks like a number stays a text */
::class RpJson public
::method text class
  use strict arg v
  if v~isA(.array) then do; o = ""; do x over v; o = o","self~text(x); end; return "["o~substr(2)"]"; end
  if v~isA(.directory) then do; o = ""; do k over v~allIndexes~sort; o = o","self~text(k)":"self~text(v[k]); end; return "{"o~substr(2)"}"; end
  t = v~string; o = '"'
  do i = 1 to t~length
    ch = t~subchar(i)
    select
      when ch == '"' then o = o'\"'; when ch == "\" then o = o"\\"; when ch == "0a"x then o = o"\n"; when ch == "0d"x then o = o"\r"; when ch == "09"x then o = o"\t"
      when ch << " " then o = o"\u00"ch~c2x~lower; otherwise o = o || ch
    end
  end
  return o'"'

/* ---- the product, as the desk wants it: reset, see, act, sentence. Every use is a tool of the browser plugin. ---- */
::class RpTarget public
::attribute shelf
::method init
  expose c home name view isLive past n
  use strict arg c, home, name
  view = .nil; isLive = .false; past = .array~new; n = 0
::method feed; expose past n isLive; use strict arg past; n = 0; isLive = .false
::method live; expose part budget isLive n fresh; use strict arg part, budget; isLive = .true; n = 0; fresh = 0
::method mine; expose part; return part["recs"]
::method reset; expose view; view = .nil; x = self~op("browser.close", .directory~new, .true)
::method see; expose view; if view == .nil then .RsFault~raise("NOT_OPEN", "nothing is open yet: use the verb open"); return view
::method sentence; expose name; use strict arg s; return .RsWebSpeech~new(name)~sentence(s)
::method act
  expose home view
  use strict arg verb, control = .nil, value = "", at = ""
  d = .directory~new; d["max_tokens"] = 6000
  select case verb
    when "open" then do; d["url"] = home; a = self~op("browser.fetch", d); end
    when "type" then do; d["ref"] = control~ref; d["text"] = value; a = self~op("browser.type", d); end
    when "choose" then do; d["ref"] = control~ref; d["option"] = value; a = self~op("browser.choose", d); end
    when "click" then do; d["ref"] = control~ref; a = self~op("browser.click", d); end
    when "read" then a = self~op("browser.read", d)
    otherwise .RsFault~raise("INVALID", "a web page knows: open type choose click read")
  end
  view = self~made(a); return view
/* one use of the browser, by its place in the work */
::method op      /* not private: RpCageTarget uses it */
  expose c isLive past n part budget fresh
  use strict arg tool, args, lenient = .false
  n += 1
  if \isLive then do; if n > past~items then .RsFault~raise("INTERNAL", "what was done before cannot be done again: use drop"); return self~again(past[n]); end
  mine = part["recs"]; if n <= mine~items then return self~again(mine[n])
  if fresh >= budget then .RpStop~now("MORE")
  key = self~shelf"/s"part["seq"]"."n; asked = part["approval"]
  if asked \== "" then do; tool = "browser.read"; args = .directory~new; args["max_tokens"] = 6000; key = key".r"part["tries"]; end     /* a step waited for the person: was it sent? */
  r = c~tool(tool, args, key)
  if r["state"] == "WAIT" then .RpStop~now("WAIT")
  if r["state"] \== "ANSWERED" then self~refused("BROWSER", "the browser cannot be used now:" r["why"] r["detail"])
  if \r["ok"] then self~refused(r["code"], r["detail"])
  v = r["value"]; code = "OK"; if v~isA(.directory) then if v["code"] \== .nil then code = v["code"]~string
  if asked \== "" then do
    sent = .false; bad = ""
    if v["notices"] \== .nil then do x over v["notices"]; x = x~string; if x~abbrev("approved:") then do; if x~pos("was sent") > 0 then sent = .true; else bad = x; end; end
    if bad \== "" then do; part["approval"] = ""; self~refused("FAILED", "the person said yes," bad~substr(10)); end
    if \sent then .RpStop~now("PERSON", asked self~where(v))
    part["approval"] = ""
  end
  else if code == "NEEDS_APPROVAL" then do
    id = "?"; to = "the site"; ap = v["approval"]
    if ap \== .nil then do; if ap["id"] \== .nil then id = ap["id"]~string~word(1); if ap["to"] \== .nil then to = ap["to"]~string~left(200); end
    .RpStop~now("PERSON", id to)
  end
  else if code \== "OK", \lenient then do; t = ""; if v["detail"] \== .nil then t = v["detail"]~string; self~refused(code, t); end
  mine~append(.CmPluginAnswer~encode(v)); fresh += 1
  return v
/* dev6 (RC22): a refusal keeps its place among the answers, or a later pass would take the next answer for it */
::method refused private
  expose part fresh
  use strict arg code, text
  d = .directory~new; d["refused"] = code~string; d["detail"] = text~string; part["recs"]~append(.RpJson~text(d)~insert("REFUSED ")); fresh += 1
  .RsFault~raise(code, text)
::method again private
  use strict arg kept
  if kept~abbrev("REFUSED ") then do; d = .json~new~fromJSON(kept~substr(9)); .RsFault~raise(d["refused"], d["detail"]); end
  return .CmPluginAnswer~decode(kept)
::method where private; use strict arg v; if v["page"] \== .nil then if v["page"]["url"] \== .nil then return v["page"]["url"]~string~left(200); return "the site"
/* a page of the browser as a screen of the desk: after RsWebTarget~made of oorexx_ringside */
::method made private
  expose home
  use strict arg a
  p = a["page"]; lines = .array~new; at = .directory~new
  if a["screen"] \== .nil then do l over a["screen"]; l = l~string; parse var l m ": " t; if \m~datatype("W") then iterate; lines~append(t); at[m + 0] = lines~items; end
  cs = .array~new
  if a["elements"] \== .nil then do e over a["elements"]
    m = e["line"]~string; i = 1; if m~datatype("W") then if at~hasIndex(m + 0) then i = at[m + 0]
    v = ""; if e["value"] \== .nil then v = e["value"]~string
    s = .false; if e["secret"] \== .nil then s = wordPos(e["secret"]~string, "1 true") > 0
    cs~append(.RsControl~new(e["kind"]~string, self~spoken(e["label"]), i, e["ref"]~string, v, s))
  end
  u = ""; title = ""; if p \== .nil then do; u = p["url"]~string; title = p["title"]~string; end
  if u~pos("?") > 0 then u = u~left(u~pos("?") - 1)
  place = ""; if u~abbrev(home) then do w over u~substr(home~length + 1)~makeArray("/"); if w~datatype("W") then w = "*"; place = place"/"w; end; else place = u
  v = .RsView~new(place, title, lines, cs)
  if a["notices"] \== .nil then do; ns = .array~new; do x over a["notices"]; ns~append(x~string); end; v~notices = ns; end
  return v
::method spoken private
  use strict arg t
  t = t~string~translate(" ", "0a09"x)~changeStr("C2A0"x, " ")~space
  do while t \== "", t~left(1) >> "7f"x; t = t~substr(2)~strip; end
  if t == "" then return "(no name)"
  return t

/* ---- dev2: a system in a Steel Cage, through the tools of the cage builder.  After RsCageTarget of oorexx_ringside. ---- */
::class RpCageTarget public subclass RpTarget
::method init
  expose design seat typed screens view consoles
  use strict arg c, home, name
  self~init:super(c, home, name); design = home~substr(6); seat = ""; typed = .array~new; screens = .directory~new; view = .nil; consoles = .nil
::method reset
  expose seat typed screens view
  seat = ""; typed = .array~new; screens = .directory~new; view = .nil; x = self~op("cage.rewind", self~ask, .true)
::method see; expose view; if view == .nil then .RsFault~raise("NOT_OPEN", "nothing is open yet: use open at a terminal, or line at a machine"); return view
::method sentence; use strict arg s; return .RsCageSpeech~new("", .directory~new)~sentence(s)
::method turnTo; expose seat screens view; use strict arg at; at = at~upper; if screens[at] \== .nil then do; seat = at; view = screens[at]; end
::method ask private; expose design; d = .directory~new; d["design"] = design; return d
::method act
  expose seat typed screens view
  use strict arg verb, control = .nil, value = "", at = ""
  d = self~ask
  select case verb
    when "open" then do
      if at == "" | value == "" then .RsFault~raise("INVALID", "open needs at = a terminal and value = the address or name to connect to")
      self~needs(at, .true)
      seat = at~upper; typed = .array~new; d["machine"] = seat; d["connect"] = value; view = self~screen(self~op("cage.screen", d)); screens[seat] = view
    end
    when "type" then do      /* it is only typed: the machine hears it with the next key */
      typed~append(.array~of(control~ref, value)); if \control~secret then control~value = value; return view
    end
    when "press" then do
      if seat == "" then .RsFault~raise("NOT_OPEN", "no terminal is open yet: open, at a terminal, value = the address")
      f = ""; do t over typed; f = f',{"row":'t[1]~word(1)',"col":'t[1]~word(2)',"text":'.RpJson~text(t[2])'}'; end; typed = .array~new
      d["machine"] = seat; d["key"] = value~upper; if f \== "" then d["fields"] = "["f~substr(2)"]"
      view = self~screen(self~op("cage.key", d)); screens[seat] = view
    end
    when "line" then do
      if at == "" | value == "" then .RsFault~raise("INVALID", "line needs at = a machine and value = the command")
      self~needs(at, .false)
      d["machine"] = at~upper; d["lines"] = value; a = self~op("cage.type", d); view = .RsView~new(at~upper, at~upper, self~said(a), .array~new)
    end
    when "happen" then do      /* what a data centre does by itself */
      w = value~space~lower; what = value~space~subword(value~words)~upper
      select
        when w~abbrev("cut ") & value~words = 2 then d["action"] = "cut"
        when w~abbrev("mend ") & value~words = 2 then d["action"] = "mend"
        when w~abbrev("power off ") & value~words = 3 then d["action"] = "off"
        when w~abbrev("power on ") & value~words = 3 then d["action"] = "on"
        otherwise .RsFault~raise("INVALID", "what can happen is: cut CABLE, mend CABLE, power off NAME, power on NAME")
      end
      d["what"] = what; a = self~op("cage.break", d); l = self~said(a); if l~items = 0 then l = .array~of("It happened:" value~space".")
      view = .RsView~new("-", "-", l, .array~new)
    end
    otherwise .RsFault~raise("INVALID", "a cage knows: open type press line happen")
  end
  return view
/* dev4 (RC19): the right verb for the machine.  The kinds are asked once in a call, through op, so a later pass has the same answers. */
::method needs private
  expose consoles
  use strict arg at, terminal
  if consoles == .nil then do
    r = self~op("cage.read", self~ask); k = self~op("cage.kinds", .directory~new)
    console = .directory~new; do e over k["kinds"]; console[e["kind"]~string] = e["console"]~string; end
    consoles = .directory~new; do t over r["things"]; kind = t["kind"]~string; if console~hasIndex(kind) then consoles[t["name"]~string~upper] = console[kind]; end
  end
  c = consoles[at~upper]; if c == .nil then return      /* no such machine: the cage says so */
  is = wordPos(c, "5250 3270") > 0
  if terminal, \is then .RsFault~raise("INVALID", at "is not a terminal. Give it a command line: verb line, at" at", value = the command")
  if \terminal, is then .RsFault~raise("INVALID", at "is a terminal. Use open, then type into a field, then press ENTER")
::method said private; use strict arg a; o = .array~new; if a["text"] \== .nil then do l over a["text"]~string~makeArray("0a"x); o~append(l~strip("T", "0d"x)); end; return o
/* a 5250 screen: a field is called by the words before it */
::method screen private
  expose seat
  use strict arg a
  s = a["screen"]; if s == .nil then do; l = self~said(a); if a["lost"] \== .nil then if a["lost"]~string \== "" then l~append(a["lost"]~string); return .RsView~new(seat, seat, l, .array~new); end
  rows = .array~new; do r over s["rows"]; rows~append(r~string); end; cs = .array~new; fs = .array~new
  do f over s["fields"]; e = .directory~new; e["row"] = f["row"]~string + 0; e["col"] = f["col"]~string + 0; e["length"] = 0; if f["length"] \== .nil then e["length"] = f["length"]~string + 0; e["text"] = ""; if f["text"] \== .nil then e["text"] = f["text"]~string~strip
    e["hidden"] = .false; if f["hidden"] \== .nil then e["hidden"] = wordPos(f["hidden"]~string, "1 true") > 0; fs~append(e); end
  do f over fs
    r = f["row"]; if r < 1 | r > rows~items then iterate
    before = rows[r]~left(max(0, f["col"] - 1)); do g over fs; if g["row"] = r, g["col"] < f["col"] then before = " "before~substr(min(before~length + 1, g["col"] + g["length"])); end
    l = before~translate(" ", ".:")~space; if l == "" & r > 1 then l = rows[r - 1]~translate(" ", ".:")~space
    if l == "===>" | l == "" then l = "the command line"
    cs~append(.RsControl~new("field", l, r, r f["col"], f["text"], f["hidden"]))
  end
  t = ""; do x over rows; if x~strip \== "" then do; t = x~space; leave; end; end
  return .RsView~new(t, t, rows, cs)
