/* RsProgramTarget.cls - a program with 5250 screens as a product that Ringside's writer can use: it runs in the engine of the designer.
   Ringside (oorexx_ringside, lane ringside) is used unchanged; this is one more target beside its RsWebTarget and RsCageTarget.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.

   What a screen's source knows and its picture does not say, the writer is told: the keys that the screen has, also when no text on it
   names them; the values that a field takes; which field does not show what is typed.  The names of fields are for the program, not for
   the reader: they are in no label.  */
::requires "RsView.cls"
::requires "RpgEngine.cls"

/* the words for the reader.  A page can be printed without the program */
::class RsProgramSpeech public
::method init; expose names; use strict arg name = "", names = .nil
::method sentence
  use strict arg s
  below = ""; if s["near"] \== "" then below = "Below """s["near"]""", "
  select case s["verb"]
    when "open" then return "At the command line, type `CALL" s["value"]~upper"` and press **Enter**."
    when "press" then do; k = s["value"]; if k == "" then k = s["label"]; return "Press **"self~keyName(k)"**."; end
    when "type" then do
      if s["secret"] \== .nil then t = "type your password in **"s["label"]"**."; else if s["value"] == "" then t = "leave **"s["label"]"** empty."; else t = "type `"s["value"]"` in **"s["label"]"**."
      if below == "" then return t~left(1)~upper || t~substr(2); return below || t
    end
    otherwise return ""
  end
::method keyName class
  use strict arg k
  k = k~strip~upper; i = "ENTER PAGEDOWN PAGEUP"~wordPos(k); if i > 0 then return word("Enter Page_Down Page_Up", i)~translate(" ", "_"); return k
::method keyName; use strict arg k; return self~class~keyName(k)

::class RsProgramTarget public
::attribute name get
::constant VERBS "open type press"
::constant LIMIT 400000
::method init
  expose name plugin members view speech dds
  use strict arg name, plugin, members          -- plugin: the designer's plugin rpg; members: .Array of .Array(name, kind, text), programs and display files
  dds = .context~package~loadPackage(plugin~folder"/../screens/Dspf5250Target.cls")~findClass("Dspf5250Target")~new
  view = .nil; speech = .RsProgramSpeech~new(name); self~reset
::method reset; expose view ran typed; view = .nil; ran = .nil; typed = .array~new
::method sentence; expose speech; use strict arg s; return speech~sentence(s)
::method see; expose view; if view == .nil then .RsFault~raise("NOT_OPEN", "no program runs. Verb open, value: the name of the program"); return view
::method act
  expose plugin members view ran typed engine dds
  use strict arg verb, control = .nil, value = "", at = ""
  select case verb
    when "open" then do
      self~reset; m = .nil; files = .array~new; others = .array~new
      do x over members; if x[2] == "dspf" then files~append(.array~of(x[1], x[3])); if x[2] \== "dspf", x[1]~caselessEquals(value~strip) then m = x; end
      if m == .nil then .RsFault~raise("NOT_THERE", "there is no program" value~strip~upper)
      do x over members; if x \== m then others~append(x); end
      ws = plugin~workstation(files, .false); if ws~isA(.String) then .RsFault~raise("NOT_OPEN", ws)
      engine = plugin~engine(m[2]); ran = engine~run(.RpgUnit~new(m[1], m[2], m[3], others), self~LIMIT, ws)
    end
    when "type" then do                                                   -- the program hears it with the next key; the field says at once whether it can be typed
      if control == .nil then .RsFault~raise("INVALID", "label is missing"); if \control~kind~abbrev("field") then .RsFault~raise("INVALID", control~label "is a key: verb press")
      if value~pos(";") > 0 then .RsFault~raise("INVALID", "a semicolon cannot be typed here")
      f = ran~workstation~waiting~field(control~ref); v = value~strip; if \f~hasWord("CHECK", "LC") then v = v~upper                    /* a wrong value is refused now, so that no manual has it as a step */
      why = dds~mayType(f, v); if why == "" & v \== "" then do; if f~decimals \== "" then do; v = dds~numberFrom(f, v); if v~word(1) == "!" then why = v~subword(2); end; if why == "" then why = dds~mayBe(f, v); end
      if why \== "" then .RsFault~raise("NOT_TAKEN", self~forReader(why))
      do i = typed~items to 1 by -1; if typed[i][1] == control~ref then typed~delete(i); end
      typed~append(.array~of(control~ref, value)); view = self~screen; return view
    end
    when "press" then do
      if ran == .nil then .RsFault~raise("NOT_OPEN", "no program runs"); if ran~status \== "WAITING" then .RsFault~raise("NOT_OPEN", "the program has ended")
      if control \== .nil then value = control~ref
      l = ""; do t over typed; l = l || t[1]"="t[2]"; "; end
      why = ran~workstation~answer(l || value~strip~upper)
      if why \== "" then .RsFault~raise("NOT_TAKEN", self~forReader(why))
      typed = .array~new; ran = engine~resume(ran, self~LIMIT)
    end
    otherwise .RsFault~raise("INVALID", "a program knows:" self~VERBS)
  end
  view = self~screen; return view
/* the refusal names the field as the program does: here it gets the reader's word */
::method forReader private
  expose view
  use strict arg t
  do c over view~controls; if c~kind~abbrev("field") then if t~word(1) == c~ref then return """"c~label"""" t~subword(2); end
  return t
::method screen private
  expose ran typed dds
  select case ran~status
    when "WAITING" then nop
    when "RAN" then do; l = ran~output~copy; l~insert("The program has ended", .nil); return .RsView~new("the end of the program", "The program has ended", l, .array~new); end
    otherwise .RsFault~raise("BROKEN", "the program stopped:" ran~message ran~member ran~line)
  end
  ws = ran~workstation; r = ws~waiting; lines = ws~screen; now = .directory~new; do t over typed; now[t[1]] = t[2]; end
  cs = .array~new; plain = .array~new; do l over lines; plain~append(l); end
  do f over r~fields                                                       -- the reader's words must not have what stands in the fields
    if f~row > 0, \f~isConstant then do; w = dds~cells(f); plain[f~row] = plain[f~row]~overlay(copies("00"x, w), f~column); end
  end
  do f over r~fields
    if f~row = 0 | \f~inputCapable then iterate; if f~hasWord("DSPATR", "PR") then iterate
    label = self~before(plain, f~row, f~column); v = now[f~name]; if v == .nil then v = lines[f~row]~substr(f~column, dds~cells(f))~strip("T", "_")~strip
    else lines[f~row] = lines[f~row]~overlay(v, f~column, dds~cells(f))
    secret = f~hasWord("DSPATR", "ND"); if secret then do; lines[f~row] = lines[f~row]~overlay("", f~column, dds~cells(f)); v = ""; end
    cs~append(.RsControl~new(self~takes(f), label, f~row, f~name, v, secret))
  end
  keys = .array~of("ENTER"); do e over r~entries~copy~~appendAll(ws~file~entries); w = e~text~strip~upper; p = w~pos("("); if p > 0 then w = w~left(p - 1)
    if w~length = 4, wordPos(w~left(2), "CA CF") > 0, w~substr(3)~datatype("W") then keys~append("F"w~substr(3) + 0); else if wordPos(w, "PAGEDOWN ROLLUP") > 0 then keys~append("PAGEDOWN"); else if wordPos(w, "PAGEUP ROLLDOWN") > 0 then keys~append("PAGEUP"); end
  had = .set~new; do k over keys; if had~hasIndex(k) then iterate; had~put(k); kind = "key"; if k~left(1) == "F" & \self~says(lines, k) then kind = "key, and no text on the screen names it"; cs~append(.RsControl~new(kind, .RsProgramSpeech~keyName(k), lines~items, k)); end
  title = ""; do l over lines; if l~strip \== "" then do; title = l~translate(" ", "_")~space; leave; end; end
  return .RsView~new(r~name, title, lines, cs)
::method says private; use strict arg lines, k; do l over lines; p = l~pos(k); if p > 0 then if \l~substr(p + k~length, 1)~datatype("W") then return .true; end; return .false
/* a field is called by the words before it in its line; a column of a list by the words above it */
::method before private
  use strict arg plain, row, column
  l = plain[row]~left(column - 1); p = l~lastPos("00"x); if p > 0 then l = l~substr(p + 1); l = l~translate(" ", ".:_")~space
  if l \== "" then return l
  do r = row - 1 to 1 by -1
    above = plain[r]; if above~strip == "" | above~substr(column, 1) == "00"x then iterate
    p = column; if above~substr(p, 1) == " " then if above~substr(p + 1, 1) \== " " then p += 1; else iterate
    b = above~left(p)~lastPos("  ") + 1; e = above~pos("  ", p); if e = 0 then e = above~length + 1; w = above~substr(b, e - b)~translate(" ", "00"x || ".:_")~space
    if w \== "" then return w
  end
  return "the field in line" row
/* what it takes, from its source: for the writer */
::method takes private
  use strict arg f
  t = "field"; if f~decimals == "" then t = t", up to" f~digits word("characters character", 1 + (f~digits = 1)); else do; t = t", a number of up to" f~digits word("digits digit", 1 + (f~digits = 1)); if f~decimals > 0 then t = t"," f~decimals "of them behind the point"; end
  do w over .array~of("VALUES one_of", "RANGE from_and_to", "COMP must_be", "CMP must_be"); parse var w k say; if f~entry(k) \== .nil then t = t"," say~translate(" ", "_") f~valueOf(k); end
  if f~hasWord("CHECK", "ME") then t = t", must be typed"; if f~hasWord("CHECK", "MF") then t = t", must be full"
  return t
