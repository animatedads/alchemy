/* As400Form.cls - a screen to fill in: a frame, its fields, and what happens with them.  The session shows it and gives the answers.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Types.cls"

::class As400Form public inherit As400Module
::attribute frame get                      /* a word of As400Session~FRAMES */
::attribute title
::attribute values get                     /* .Directory: the fields as they are on the screen */
::attribute message
::attribute secret                         /* what is typed there must not stand in any history */
::attribute done                           /* .true: the screen goes */
::method init
  expose frame values
  use strict arg frame, title
  values = .directory~new; self~title = title; self~message = ""; self~done = .false; self~secret = .false
/* what was typed, laid over what stood there: a terminal gives back only what was changed */
::method take
  expose values
  use strict arg a
  do n over a~allIndexes; if n \== "AID" & n \== "CHANGED" then values[n] = a[n]; end
::method turn                              /* job, answer -> an outcome when a command was run, or .nil */
  use strict arg job, a
  self~message = ""
  if wordPos(a["AID"], "F3 F12") > 0 then do; self~done = .true; return .nil; end
  self~take(a); return self~key(job, a["AID"])
::method key abstract

/* the parameters of a command: F4 */
::class As400Prompt public subclass As400Form
::constant PAGE 16
::method init
  expose command given first
  use strict arg command, raw
  self~init:super("PROMPT", command~text "("command~name")"); given = .directory~new; first = 1
  do d over command~parameters; if raw[d~keyword] \== .nil then given[d~keyword] = raw[d~keyword]; end
  self~lay
::method lay private
  expose command given first
  v = self~values; v~empty; p = command~parameters
  do i = 1 to self~PAGE; n = i~right(2, "0"); d = p[first + i - 1]; v["P"n] = ""; v["V"n] = ""; if d == .nil then iterate
    t = d~help; if t~abbrev(d~keyword) then t = t~substr(d~keyword~length + 1)~strip("L", ":")~strip("L")
    v["P"n] = (d~keyword~left(10) t)~left(34)~strip("T"); if given[d~keyword] \== .nil then v["V"n] = given[d~keyword]; else if \d~required then v["V"n] = d~default
  end
  v["PLACE"] = "Parameters" first "to" min(first + self~PAGE - 1, p~items) "of" p~items; if p~items = 0 then v["PLACE"] = "It has no parameters: press Enter."
::method keep private                      /* what is on this page; what is a default, or blank, is not said */
  expose command given first
  do i = 1 to self~PAGE; d = command~parameters[first + i - 1]; if d == .nil then leave
    x = self~values["V"i~right(2, "0")]~strip; if x == "" | \d~required & x == d~default~string then given~remove(d~keyword); else given[d~keyword] = x; end
::method commandText
  expose command given
  t = command~name; do d over command~parameters; x = given[d~keyword]; if x == .nil then iterate
    if d~kind == "C" & x~left(1) \== "'" & (x~left(1) \== "*" | x~words > 1) then x = as400Quoted(x)             /* what is typed here is meant as it is typed */
    t = t d~keyword"(" || x")"; end
  return t
::method key
  expose command first
  use strict arg job, key
  self~keep
  select case key
    when "F7" then do; first = max(1, first - self~PAGE); self~lay; return .nil; end
    when "F8" then do; if first + self~PAGE <= command~parameters~items then first += self~PAGE; self~lay; return .nil; end
    otherwise nop
  end
  o = job~do(self~commandText); if o~ok then self~done = .true; else self~message = o~message~string~left(78)~strip
  return o

/* text, some lines at a time */
::class As400TextForm public subclass As400Form
::constant PAGE 17
::method init
  expose lines first save
  use strict arg title, lines, save        /* save: an object with keepText(job, lines) -> "" or why not */
  self~init:super("TEXT", title); first = 1; self~values["RULER"] = "....+....1....+....2....+....3....+....4....+....5....+....6....+....7....+..."
  lines = lines~section(1); self~lay
::method lay private
  expose lines first
  do i = 1 to self~PAGE; l = lines[first + i - 1]; if l == .nil then l = ""; self~values["T"i~right(2, "0")] = l~left(78)~strip("T"); end
  self~values["PLACE"] = "Lines" first "to" first + self~PAGE - 1 "of" lines~items
::method key
  expose lines first save
  use strict arg job, key
  do i = 1 to self~PAGE; l = lines[first + i - 1]; now = self~values["T"i~right(2, "0")]; if l == .nil then l = ""; if now \== l~left(78)~strip("T") then lines[first + i - 1] = now || l~substr(79); end      /* what stands beyond the screen stays */
  do i = 1 to lines~items + self~PAGE; if lines[i] == .nil then lines[i] = ""; end; do while lines~items > 0; if lines~lastItem \== "" then leave; lines~delete(lines~items); end
  select case key
    when "F7" then first = max(1, first - self~PAGE)
    when "F8" then first += self~PAGE
    when "F10" then do; why = save~keepText(job, lines); if why == "" then do; self~done = .true; self~message = lines~items "lines are saved."; return .nil; end; self~message = why; end
    otherwise nop
  end
  self~lay; return .nil
