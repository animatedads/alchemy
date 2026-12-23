/* TechEnglish.cls -- controlled technical English: finds what breaks the
 *  writing rules, rewrites what can be rewritten without a change of
 *  meaning, and asks where only the writer knows.
 *
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22.
 *  v0.3 (2026-12-23), Claude (Opus 5.6): list of tools against the steps,
 *  questions for gently, slightly, firmly, "and tap gently".
 *  v0.2 (2026-12-23), Claude (Fable 5.2): fault guard, step titles, lists of
 *  commands, dash, "that", "use ... to", phrasal-verb hint; faults found on FAA
 *  maintenance text corrected. v0.1 was by Claude (Opus 5.6).
 *  Rule numbers are those of ASD-STE100 Issue 9, so that they can be looked
 *  up there. The rules were checked against that issue by reading it; no text
 *  or example of it, and no part of its dictionary, is in this package. This program is
 *  not approved by, or connected with, ASD or the STEMG, and what it writes
 *  must be read by the person who is responsible for the text.
 *
 *  .TechEnglish~new([dictionary])~work(text [, responses]) -> Directory
 *    text      the rewritten text
 *    edits     Array of rule, before, after, why, sentence, applied
 *    findings  Array of rule, said, why, sentence, sure: still open in text
 *    clarify   Array of term, question, choices, sentence
 *    not_checked  Array: what was not looked at, and why
 *    hang_on   CLARIFY while a question is open, or ""
 *  Warnings, cautions and dangers are never rewritten: their edits come back
 *  with applied .false. Code, tables and headings are left alone.
 */
::class TechEnglish public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-23"

::method init
  expose w list phrases verbs asks acts spell short why dict
  use strict arg dict = .nil
  w = .EnglishWords~shared
  list = .directory~new; phrases = .array~new; verbs = .stringTable~new; asks = .array~new
  acts = .stringTable~new; spell = .stringTable~new; short = .stringTable~new; why = .stringTable~new
  here = filespec("location", .context~package~name)
  s = .stream~new(here || "english.src")
  if s~open("read") \== "READY:" then raise syntax 93.900 array("english.src cannot be read")
  do line over s~arrayIn
    if line~left(1) == "#" | line~strip == "" then iterate
    parse var line kind "|" a "|" b "|" c
    select
      when kind == "phrase" then phrases~append(.array~of(a~makeArray(" "), b))
      when kind == "verb" then verbs[a] = b
      when kind == "ask" then asks~append(.array~of(a, b, c))
      when kind == "act" then acts[a] = b
      when kind == "spell" then spell[a] = b
      when kind == "short" then do p over a~makeArray(" "); parse var p x ":" y; short[x] = y~translate(" ", "_"); end
      otherwise do; t = .stringTable~new; do x over a~makeArray(" "); t[x~translate(" ", "_")] = 1; end; list[kind] = t; end
    end
  end
  s~close
  s = .stream~new(here || "rules.src"); s~open("read")
  do line over s~arrayIn; if line~left(1) == "#" then iterate; parse var line n "|" d "|"; why[n] = d; end
  s~close

::method work
  expose out resp seen dict
  use strict arg text, responses = (.directory~new)
  resp = responses; seen = .stringTable~new
  out = .directory~new
  do k over .array~of("edits", "findings", "clarify", "not_checked"); out[k] = .array~new; end
  if dict == .nil then out["not_checked"]~append("1.1 to 1.4: no dictionary is loaded, so the words were not checked against one")
  lines = text~changeStr("0D"x, "")~makeArray("0A"x)
  do i = 1 to lines~items; lines[i] = self~spaced(lines[i]); end
  made = .array~new; code = .false; i = 1; skipped = 0
  do while i <= lines~items
    line = lines[i]; b = line~strip
    if b~left(3) == "```" then do; code = \code; made~append(line); i = i + 1; iterate; end
    if code | self~leave(b) | (line~left(4) == "    " & \self~marked(b)) then do
      if b \== "" then skipped = skipped + 1
      made~append(line); i = i + 1; iterate
    end
    /* one paragraph or list item, joined over its lines */
    j = i
    do while j < lines~items
      n = lines[j + 1]~strip
      if n == "" | n~left(3) == "```" | self~leave(n) | self~marked(n) then leave
      /* a line that ends a sentence, or a title: the next line is new */
      if pos(lines[j]~strip~right(1), ".!?:") > 0 then leave
      j = j + 1
    end
    whole = lines[i]~strip("T")
    do k = i + 1 to j; whole = whole lines[k]~strip; end
    new = self~unit(whole)
    if new == whole then do k = i to j; made~append(lines[k]); end
    else made~append(new)
    i = j + 1
  end
  if skipped > 0 then out["not_checked"]~append(skipped "line(s) of code, tables, headings or addresses were left alone")
  self~kit(lines)
  out["text"] = made~makeString("L", "0A"x)
  if text~right(1) == "0A"x & out["text"]~right(1) \== "0A"x then out["text"] = out["text"] || "0A"x
  out["hang_on"] = ""; if out["clarify"]~items > 0 then out["hang_on"] = "CLARIFY"
  out["notice"] = "Checked and rewritten by rule, by a program. Not approved by ASD or the STEMG, and not a statement of compliance. The author is responsible for the text."
  return out

/* "1.Remove the pin:Protect the wires" -> "1. Remove the pin: Protect ..." */
::method spaced private
  expose out why
  use strict arg line
  b = line~strip("L"); if b == "" then return line
  ws = b~makeArray(" "); changed = .false
  do k = 1 to ws~items
    x = ws[k]; y = x
    if k = 1 then do
      n = x~verify("0123456789")
      if n > 1 & n <= 4 & n < x~length then if x~subchar(n) == "." & x~subchar(n + 1)~datatype("U") then y = x~left(n) x~substr(n + 1)
    end
    c = y~pos(":")
    if c > 1 & c < y~length - 1 then if y~subchar(c - 1)~datatype("L") & y~subchar(c + 1)~datatype("U") & y~subchar(c + 2)~datatype("L") then y = y~left(c) y~substr(c + 1)
    if y \== x then do
      d = .directory~new; d["rule"] = "FORM"; d["before"] = x; d["after"] = y; d["why"] = why["FORM"]; d["sentence"] = b; d["applied"] = .true
      out["edits"]~append(d); ws[k] = y; changed = .true
    end
  end
  if \changed then return line
  return line~left(line~length - b~length) || ws~makeString("L", " ")

/* The tools a procedure lists, against the tools its steps use. Only when the
   text has such a list; a new list starts a new procedure. */
::method kit private
  expose list
  use strict arg lines
  listed = .nil; open = .false; whole = ""
  do line over lines
    b = line~strip; if b == "" then iterate
    low = b~lower~strip("B", "#* ")
    head = 0
    do h over .array~of("you will need", "you need these", "tools needed", "tools required", "required tools", "tools and materials", "tools and equipment", "tools:", "equipment:")
      if low~pos(h) > 0 & head = 0 then if low~pos(h) = 1 | h~word(1) == "you" then head = low~pos(h)
    end
    if head > 0 & low~pos("you will need to ") = 0 then do
      self~unused(listed); listed = .array~new; whole = b
      self~tools(self~cut(low~substr(head)), listed, .true); open = listed~items = 0 | low~right(1) == ":"
      iterate
    end
    if listed == .nil then iterate
    if open then do
      if self~marked(b) & \(b~left(1)~datatype("W") & listed~items > 0) then do; self~tools(self~cut(b), listed, .true); iterate; end
      open = .false
    end
    if listed~items = 0 then iterate
    used = .array~new; self~tools(self~cut(b), used, .false)
    do u over used
      hit = .false
      do t over listed; if t["name"] == u["name"] then do; hit = .true; t["used"] = .true; end; end
      if \hit then do
        self~find("TOOLS", u["name"] "is used, but it is not in the list of tools", b, "good")
        u["used"] = .true; listed~append(u)
      end
    end
  end
  self~unused(listed)

::method unused private
  use strict arg listed
  if listed == .nil then return
  any = .false; do t over listed; if t["used"] then any = .true; end
  if \any then return
  do t over listed
    if t["used"] then iterate
    /* "a punch or screwdriver": one of the two is enough */
    if t["group"] > 0 then do; other = .false; do o over listed; if o["group"] = t["group"] & o["used"] then other = .true; end; if other then iterate; end
    self~find("TOOLS", t["name"] "is in the list of tools, but no step uses it", t["said"], "good")
  end

/* the tools named in these words; in a step, only where the word is a thing:
   "with a hammer", not "hammer the pin" */
::method tools private
  expose w list
  use strict arg toks, into, isList
  group = 0; last = 0; do t over into; if t["group"] > group then group = t["group"]; end
  do i = 1 to toks~items
    x = self~l(toks, i); if x == "" then iterate
    y = x; if \list["tool"]~hasIndex(y) & y~right(1) == "s" then y = y~left(y~length - 1)
    if \list["tool"]~hasIndex(y) then iterate
    if \isList then do
      /* the head of its group: not "the drill bit", "the brush holder" */
      if toks[i]["post"] == "" & i < toks~items then do; n = self~l(toks, i + 1); if \self~fn(n) & w~noun(n) >= 0 & w~form(n)~wordpos("base") = 0 then iterate; end
      if list["tool2"]~hasIndex(y) then do
        thing = .false
        do k = i - 1 to max(1, i - 4) by -1 while \thing
          z = self~l(toks, k)
          if list["determiner"]~hasIndex(z) | wordpos(z, "with use") > 0 then thing = .true
          if toks[k]["post"] \== "" | wordpos(z, "to and or then") > 0 then leave
        end
        if \thing then iterate
      end
    end
    d = .directory~new; d["name"] = y; d["used"] = .false; d["group"] = 0; d["said"] = self~say(toks)
    if isList & last > 0 then do
      alt = .false; do k = last + 1 to i - 1; if self~l(toks, k) == "or" then alt = .true; if self~l(toks, k) == "and" then alt = .false; end
      if alt then do; p = into[into~items]; if p["group"] = 0 then do; group = group + 1; p["group"] = group; end; d["group"] = p["group"]; end
    end
    last = i
    dup = .false; do t over into; if t["name"] == y then dup = .true; end
    if \dup then into~append(d)
  end

/* a heading, a table row, a rule, a picture, a comment */
::method leave private
  use strict arg b
  if b == "" then return .true
  if pos(b~left(1), "#|<>=") > 0 then return .true
  if b~verify("-=*_ ") = 0 then return .true
  /* "Key Rules Before You Start": a title on its own line */
  if pos(b~right(1), ".!?:;,") = 0 & b~words <= 10 & b~words > 1 & \self~marked(b) then do
    caps = 0; do k = 2 to b~words; if b~word(k)~left(1)~datatype("U") then caps = caps + 1; end
    return caps >= 2
  end
  return .false

::method marked private
  use strict arg b
  parse var b a rest
  if rest == "" then return .false
  if wordpos(a~strip("B", "*"), "WARNING: CAUTION: DANGER: NOTE: Warning: Caution: Danger: Note:") > 0 then return .true
  if wordpos(a, "- * +") > 0 then return .true
  if pos(a~right(1), ".)") > 0 & a~length <= 5 then do; n = a~left(a~length - 1)~strip("L", "("); return n~datatype("W") | (n~length = 1 & n~datatype("M")); end
  return .false

/* ---- one paragraph or list item ---------------------------------------- */

::method unit private
  expose out list risk note
  use strict arg text
  lead = text~left(max(0, text~verify(" ") - 1)); body = text~substr(lead~length + 1)
  if self~marked(body) & body~word(1)~pos(":") = 0 then do; parse var body m body; lead = lead || m || " "; body = body~strip("L"); end
  risk = .false; note = .false
  parse var body first rest
  tag = first~strip("B", "*")~strip("T", ":")~strip("B", "*")
  if (first~pos(":") > 0 | tag == tag~upper) & tag \== "" then do
    if list["risk"]~hasIndex(tag~lower) then do; risk = .true; lead = lead || first || " "; body = rest~strip("L"); end
    else if tag~lower == "note" then do; note = .true; lead = lead || first || " "; body = rest~strip("L"); end
  end
  sents = self~sentences(self~cut(body)); new = .array~new; n = 0
  do s over sents
    n = n + 1
    /* "Remove the old pin: Pull the pin out." The title of a step is not
       changed and is not a sentence to check */
    if n = 1 & sents~items > 1 & s~items <= 10 then if s[s~items]["post"]~right(1) == ":" then do; new~append(self~say(s)); iterate; end
    do x over self~guarded(s, n = 1); new~append(self~say(x)); end
  end
  if risk & new~items = 1 then self~find("7.3", new~items "sentence", self~say(sents[1]), "hint")
  if new~items > 6 then self~find("6.6", new~items "sentences", new[1], "exact")
  if risk then return text
  return lead || new~makeString("L", " ")

/* a fault in this program must not stop the document: the sentence stays as
   it was, and the result says so */
::method guarded private
  expose out
  use strict arg toks, isFirst
  held = .array~new; do t over toks; held~append(t~copy); end
  mark = out["edits"]~items
  signal on syntax name broke
  return self~sentence(toks, isFirst)
broke:
  do while out["edits"]~items > mark; out["edits"]~delete(out["edits"]~items); end
  self~find("FAULT", condition("O")~message~string, self~say(held), "exact")
  return .array~of(held)

/* tokens: pre and post are the marks around the word; op: left alone */
::method cut private
  use strict arg text
  a = .array~new; i = 1; n = text~length
  do while i <= n
    if text~subchar(i) == " " then do; i = i + 1; iterate; end
    j = text~pos(" ", i); if j = 0 then j = n + 1
    raw = text~substr(i, j - i)
    /* `code with blanks` and [text](address) stay whole */
    do mark over .array~of("`", "](")
      if mark == "`" & raw~countStr("`") // 2 = 1 then do; k = text~pos("`", j); if k > 0 then do; j = text~pos(" ", k); if j = 0 then j = n + 1; raw = text~substr(i, j - i); end; end
      if mark == "](" & raw~pos("[") > 0 & raw~pos("]") = 0 then do; k = text~pos("](", j); if k > 0 & k - j < 80 then do; j = text~pos(" ", k); if j = 0 then j = n + 1; raw = text~substr(i, j - i); end; end
    end
    t = .directory~new; t["op"] = raw~pos("`") > 0 | raw~pos("](") > 0 | raw~pos("://") > 0 | raw~pos("_") > 1 | raw~pos("\") > 0
    x = raw; pre = ""; post = ""
    if \t["op"] then do
      do while x \== "" & pos(x~left(1), '"''([*') > 0; pre = pre || x~left(1); x = x~substr(2); end
      do while x \== "" & pos(x~right(1), '"'')]*.,;:!?') > 0
        /* e.g. and etc. keep their point */
        if x~right(1) == "." then if wordpos(x~lower, "e.g. i.e. etc. viz. no. fig. figs. vs. approx. dr. mr. mrs. st.") > 0 then leave
        post = x~right(1) || post; x = x~left(x~length - 1)
      end
    end
    else do; do while pos(x~right(1), ".,;:!?") > 0; post = x~right(1) || post; x = x~left(x~length - 1); end; end
    if x~length > 2 then x = x~changeStr("E28099"x, "'")
    t["pre"] = pre; t["w"] = x; t["post"] = post; t["l"] = x~lower
    if t["op"] then t["l"] = ""
    a~append(t); i = j + 1
  end
  return a

::method sentences private
  use strict arg toks
  a = .array~new; cur = .array~new
  do i = 1 to toks~items
    t = toks[i]; cur~append(t)
    ends = t["post"]~verify(".!?", "match") > 0
    if t["l"] == "etc." & i < toks~items then if toks[i + 1]["w"]~left(1)~datatype("U") then ends = .true
    if ends & t["l"]~length = 1 & t["l"]~datatype("M") & t["w"]~datatype("U") & i < toks~items then ends = .false
    if \ends & t["post"]~right(1) == ":" & i < toks~items then if toks[i + 1]["w"]~left(1)~datatype("U") & toks[i + 1]["w"]~length > 1 & toks[i + 1]["pre"] == "" then ends = .true
    /* "the c.g. range": a full stop before a small letter ends nothing */
    if ends & i < toks~items & t["post"] == "." & t["w"]~pos(".") > 0 then if toks[i + 1]["w"]~left(1)~datatype("L") then ends = .false
    if ends then do; a~append(cur); cur = .array~new; end
  end
  if cur~items > 0 then a~append(cur)
  return a

::method say private
  use strict arg toks
  s = ""
  do t over toks; s = s t["pre"] || t["w"] || t["post"]; end
  return s~strip

/* ---- findings, edits and questions -------------------------------------- */

::method find private
  expose out why
  use strict arg rule, said, sentence, sure = "good"
  d = .directory~new; d["rule"] = rule; d["said"] = said; d["why"] = why[rule]; d["sentence"] = sentence; d["sure"] = sure
  out["findings"]~append(d)

::method edit private
  expose out why risk
  use strict arg rule, before, after, sentence
  d = .directory~new; d["rule"] = rule; d["before"] = before; d["after"] = after; d["why"] = why[rule]; d["sentence"] = sentence
  d["applied"] = \risk
  out["edits"]~append(d)

/* tokens i to j become these words; marks and a leading capital stay */
::method swap private
  use strict arg toks, i, j, words, rule
  before = self~say(toks~section(i, j - i + 1)); whole = self~say(toks)
  new = .array~new; ws = words~makeArray(" ")
  cap = toks[i]["w"]~left(1)~datatype("U") & (i = 1 | toks[i]["w"] \== toks[i]["w"]~upper)
  if i > 1 & cap then cap = .false
  do k = 1 to ws~items
    t = .directory~new; t["op"] = .false; t["pre"] = ""; t["post"] = ""; t["w"] = ws[k]
    if k = 1 then do; t["pre"] = toks[i]["pre"]; if cap then t["w"] = ws[k]~left(1)~upper || ws[k]~substr(2); end
    if k = ws~items then t["post"] = toks[j]["post"]
    t["l"] = t["w"]~lower; new~append(t)
  end
  do k = i to j; toks~delete(i); end
  do k = new~items to 1 by -1; if i > toks~items then toks~append(new[k]); else if i = 1 then toks~insert(new[k], .nil); else toks~insert(new[k], i - 1); end
  if i > toks~items - new~items + 1 then nop
  self~edit(rule, before, self~say(new), whole)

::method l private
  use strict arg toks, i
  if i < 1 | i > toks~items then return ""
  return toks[i]["l"]

::method fn private
  expose list
  use strict arg x
  return x == "" | list["function"]~hasIndex(x)

/* ---- one sentence -> one or more ---------------------------------------- */

::method sentence private
  expose w list out risk note resp
  use strict arg toks, isFirst
  if toks~items = 0 then return .array~new
  old = toks~copy; held = .array~new; do t over old; held~append(t~copy); end
  was = self~weight(held); edits = out["edits"]~items
  self~dash(toks)
  self~words(toks)
  self~questions(toks)
  asked = resp~items
  self~instruction(toks)
  self~useTo(toks)
  self~afterDoing(toks)
  self~nominal(toks)
  self~active(toks)
  self~conditionFirst(toks)
  parts = self~split(toks)
  /* the guard: every number, every not and every name must still be there */
  all = .array~new; do p over parts; all~appendAll(p); end
  if self~weight(all) \== was & asked = 0 then do
    do while out["edits"]~items > edits; out["edits"]~delete(out["edits"]~last); end
    out["not_checked"]~append("left as written, because a rewrite would have lost a number, a negative or a name:" self~say(held))
    parts = .array~of(held)
  end
  k = 0
  do p over parts; k = k + 1; self~check(p, isFirst & k = 1); end
  return parts

::method weight private
  use strict arg toks
  a = .array~new
  do t over toks
    x = t["l"]; y = t["w"]
    if x == "whether" | x == "or" then iterate
    if y~verify("0123456789", "match") > 0 | t["op"] then a~append(y)
    else if wordpos(x, "not no never without nothing none neither nor") > 0 | x~right(3) == "n't" then a~append("not")
    else if x == "cannot" then a~append("not")
    else if y~length > 1 & y~substr(2) \== y~substr(2)~lower then a~append(y)
  end
  a~sort
  return a~makeString("L", " ")

/* contractions, spelling, long phrases, long verbs */
::method words private
  expose w list phrases verbs spell short
  use strict arg toks
  i = 1
  do while i <= toks~items
    x = self~l(toks, i)
    if x == "" then do; i = i + 1; iterate; end
    if short~hasIndex(x) then do
      y = short[x]
      /* it's been, it's got */
      if y~word(2) == "is" then if wordpos(self~l(toks, i + 1), "been got had become") > 0 then y = y~word(1) "has"
      self~swap(toks, i, i, y, "4.2"); i = i + y~words; iterate
    end
    /* Document Design Centre: a name keeps its spelling */
    if i > 1 & toks[i]["w"]~left(1)~datatype("U") then do; i = i + 1; iterate; end
    if spell~hasIndex(x) then if spell[x] \== x then self~swap(toks, i, i, spell[x], "1.14")
    else nop
    else if x~length > 4 then do
      /* colours, organised */
      do e over .array~of("s", "d", "ed", "r", "ing")
        if x~right(e~length) \== e then iterate
        b = x~left(x~length - e~length); if e == "ing" & spell~hasIndex(b || "e") then b = b || "e"
        if \spell~hasIndex(b) then iterate
        a = spell[b]; if a == b then iterate
        if e == "ing" then a = a~strip("T", "e")
        self~swap(toks, i, i, a || e, "1.14"); leave
      end
    end
    x = self~l(toks, i)
    hit = .false
    /* "make sure the valve is open" -> "make sure that the valve is open" */
    if x == "make" & self~l(toks, i + 1) == "sure" & i + 2 <= toks~items then if toks[i + 1]["post"] == "" & self~l(toks, i + 2) \== "that" & self~statement(toks, i + 2) then do
      self~swap(toks, i + 1, i + 1, "sure that", "GR-1"); i = i + 3; iterate
    end
    /* "is capable of lifting" -> "can lift" */
    if wordpos(x, "is are") > 0 & self~l(toks, i + 1) == "capable" & self~l(toks, i + 2) == "of" & i + 3 <= toks~items then do
      v = self~l(toks, i + 3)
      if v~right(3) == "ing" & w~form(v) == "ing" & toks[i + 2]["post"] == "" then do; self~swap(toks, i, i + 3, "can" w~verb(v), "PLAIN"); i = i + 2; iterate; end
    end
    do p over phrases
      f = p[1]; n = f~items
      if f[1] \== x | i + n - 1 > toks~items then iterate
      same = .true
      do k = 1 to n
        if self~l(toks, i + k - 1) \== f[k] then same = .false
        else if k < n & toks[i + k - 1]["post"] \== "" then same = .false
      end
      if \same then iterate
      /* "the attachment is by means of glue" */
      if x == "by" & wordpos(self~l(toks, i - 1), "be is are was were") > 0 then iterate
      if x == "upon" & self~l(toks, i + 1) == "" then iterate
      if x == "due" & n = 1 then iterate
      /* (i.e.) on its own: the text is about the abbreviation */
      if x~pos(".") > 0 & toks[i]["pre"]~pos("(") > 0 & toks[i]["post"]~pos(")") > 0 then iterate
      r = "PLAIN"; if x~pos(".") > 0 then r = "GR-6"
      self~swap(toks, i, i + n - 1, p[2], r); hit = .true; i = i + p[2]~words; leave
    end
    if hit then iterate
    b = w~verb(x)
    if b \== "" then if verbs~hasIndex(b) then if self~isVerb(toks, i, b) then do
      f = w~form(x)
      /* "has been got", "find if you qualify": not English */
      if wordpos(b, "obtain acquire") > 0 & f~wordpos("pp") > 0 | self~l(toks, i - 1) == "as" & f~wordpos("pp") > 0 | b == "determine" & wordpos(self~l(toks, i + 1), "if whether that how what when which who they it there") > 0 then do; i = i + 1; iterate; end
      /* "this will determine the rate" is "decide", not "find" */
      if b == "determine" & i > 1 & f \== "ing" then if wordpos(self~l(toks, i - 1), "to and then or") = 0 then do; i = i + 1; iterate; end
      /* "is required to", "may require you to": an order, not a need */
      if b == "require" & (i = 1 | f == "ing" | f~wordpos("pp") > 0 | self~hasTo(toks, i)) | f~wordpos("pp") > 0 & \self~beBefore(toks, i) & \self~haveBefore(toks, i) & w~noun(self~l(toks, i + 1)) >= 0 | b == "determine" & self~beBefore(toks, i) then do; i = i + 1; iterate; end
      /* "altered or modified" would become "changed or changed" */
      twice = .false
      do k = max(1, i - 4) to min(toks~items, i + 4); if k \= i then if w~verb(self~l(toks, k)) == verbs[b]~word(1) then twice = .true; end
      if twice then do; i = i + 1; iterate; end
      if f~words > 1 then do; f = "past"; if self~beBefore(toks, i) | self~haveBefore(toks, i) then f = "pp"; end
      v = verbs[b]
      if v == "make sure" then do
        /* only before a statement: "ensure that ...", "ensure the valve is closed" */
        if self~l(toks, i + 1) \== "that" & \self~statement(toks, i + 1) then do; i = i + 1; iterate; end
        if self~l(toks, i + 1) \== "that" then v = v "that"
        if f == "pp" then do; i = i + 1; iterate; end
        v = w~make("make", f) v~subword(2)
      end
      else v = w~make(v, f)
      self~swap(toks, i, i, v, "PLAIN"); i = i + v~words; iterate
    end
    i = i + 1
  end

/* does a statement with its own verb follow? */
::method statement private
  use strict arg toks, i
  do k = i to min(i + 9, toks~items)
    if wordpos(self~l(toks, k), "is are can cannot must will has have") > 0 & k > i then return .true
    /* "ensure reliability by checking that ...": no statement follows */
    if wordpos(self~l(toks, k), "by that which when if and or") > 0 then return .false
    if toks[k]["post"] \== "" then return .false
  end
  return .false

::method hasTo private
  use strict arg toks, i
  do k = i + 1 to min(i + 6, toks~items); if self~l(toks, k) == "to" then return .true; if toks[k]["post"] \== "" then return .false; end
  return .false

::method beBefore private
  use strict arg toks, i
  do k = i - 1 to max(1, i - 3) by -1
    x = self~l(toks, k)
    if wordpos(x, "is are was were be been being") > 0 then return .true
    if x~right(2) \== "ly" & wordpos(x, "not then also always never") = 0 then return .false
  end
  return .false

::method haveBefore private
  use strict arg toks, i
  do k = i - 1 to max(1, i - 3) by -1
    x = self~l(toks, k)
    if wordpos(x, "has have had having") > 0 then return .true
    if x~right(2) \== "ly" & wordpos(x, "not already also always never been") = 0 then return .false
  end
  return .false

/* is the word at i used as a verb here? */
::method isVerb private
  expose w list
  use strict arg toks, i, b
  x = self~l(toks, i); f = w~form(x)
  if self~beBefore(toks, i) | self~haveBefore(toks, i) then return f \== "base"
  p = self~l(toks, i - 1)
  if list["determiner"]~hasIndex(p) then return .false
  if f == "base" then do
    if i = 1 then return self~command(toks, 1)
    if wordpos(p, "to must can cannot will shall should may you we they not then and or") > 0 then return p \== "and" & p \== "or" & p \== "to" | w~noun(x) < w~count(b, "verb")
    if toks[i - 1]["post"]~pos(",") > 0 then return self~command(toks, i)
    return .false
  end
  if f == "s" then do
    if w~noun(x) >= 0 & w~noun(x) >= w~count(b, "verb") then return .false
    return w~noun(p) >= 0 | wordpos(p, "it that which") > 0
  end
  if f == "ing" then return wordpos(p, "before after when while by for") > 0
  return .true

/* does a command start at i? */
::method command private
  expose w list
  use strict arg toks, i
  x = self~l(toks, i)
  if x == "" then return .false
  if wordpos(x, "do don't never always") > 0 then return i < toks~items & w~form(self~l(toks, i + 1 + (self~l(toks, i + 1) == "not")))~wordpos("base") > 0
  if x~right(2) == "ly" | wordpos(x, "then also first next now again finally") > 0 then return i < toks~items & self~command(toks, i + 1)
  if list["function"]~hasIndex(x) then return .false
  f = w~form(x)
  if f~wordpos("base") = 0 then return .false
  if toks[i]["w"]~length > 1 & toks[i]["w"] == toks[i]["w"]~upper then return .false
  n = self~l(toks, i + 1); v = w~count(x, "verb"); nn = w~noun(x)
  if wordpos(n, "is are was were has have had can cannot could will would must shall should may might and or of") > 0 then return .false
  if wordpos(toks[i]["post"], ": , ;") > 0 then return .false
  /* "State what the procedure does." */
  if wordpos(n, "what which who how whether why") > 0 then return v >= 0
  if list["determiner"]~hasIndex(n) | wordpos(n, "it them sure") > 0 then return nn < 0 | v >= 0
  if nn < 0 then return .true
  /* "Power supply output is low" */
  do k = i + 1 to min(i + 6, toks~items)
    if wordpos(self~l(toks, k), "is are was were has can will must") > 0 then return .false
    if toks[k]["post"] \== "" then leave
  end
  return v >= nn

/* where a main clause may start: 1, and after "If ...," or "When ...," */
::method mainStart private
  use strict arg toks
  if wordpos(self~l(toks, 1), "if when before after while until unless because for to during with once in on at as under from where") > 0 then do
    /* "To make a clear, short step, write ...": the comma before the command */
    depth = 0
    do i = 1 to toks~items - 1
      depth = depth + (toks[i]["pre"] || toks[i]["w"])~countStr("(") - (toks[i]["w"] || toks[i]["post"])~countStr(")")
      if depth <= 0 & toks[i]["post"]~right(1) == "," then if self~command(toks, i + 1) then return i + 1
    end
    do i = 1 to toks~items - 1
    if toks[i]["post"]~pos(",") > 0 then return i + 1
  end
  end
  return 1

/* ---- questions ----------------------------------------------------------- */

::method questions private
  expose asks w list out resp seen risk
  use strict arg toks
  do q over asks
    f = q[1]~makeArray(" "); n = f~items; i = 1
    do while i <= toks~items - n + 1
      same = .true
      do k = 1 to n; if self~l(toks, i + k - 1) \== f[k] then same = .false; end
      if \same then do; i = i + 1; iterate; end
      x = f[1]; use = .true
      if wordpos(x, "check secure replace service") > 0 then use = self~command(toks, i) & (i = 1 | i = self~mainStart(toks) | wordpos(self~l(toks, i - 1), "and then") > 0)
      if x == "check" & use then if wordpos(self~l(toks, i + 1), "that") > 0 then do; self~swap(toks, i, i, "make sure", "PLAIN"); use = .false; end
      if x == "replace" & use then do
        /* a damaged part is not put back; "replace it with a new one" */
        do t over toks; if wordpos(t["l"], "damaged worn broken defective unserviceable with new") > 0 then use = .false; end
      end
      /* "slightly larger" describes; "tap gently" tells the reader what to do */
      if wordpos(x, "gently slightly snugly firmly") > 0 then use = (self~command(toks, 1) | self~command(toks, self~mainStart(toks))) & wordpos(self~l(toks, i + 1), "larger smaller longer shorter higher lower greater less more thicker thinner wider flatter different") = 0
      /* "until the head sits firmly": a result, not an amount */
      if use & wordpos(x, "gently slightly snugly firmly") > 0 then do k = self~mainStart(toks) to i - 1; if wordpos(self~l(toks, k), "until so that which if when unless is are") > 0 then use = .false; end
      if x == "may" then use = toks[i]["w"] \== "May" & w~form(self~l(toks, i + 1 + (self~l(toks, i + 1) == "not")))\== ""
      if \use then do; i = i + 1; iterate; end
      if \seen~hasIndex(q[1]) then seen[q[1]] = 0
      seen[q[1]] = seen[q[1]] + 1
      term = q[1]; if seen[q[1]] > 1 then term = q[1] seen[q[1]]
      r = ""
      if resp~hasIndex(term) then r = resp[term]~string~strip
      else if resp~hasIndex(q[1] "all") then r = resp[q[1] "all"]~string~strip
      done = .false
      if r \== "" & \risk then done = self~settle(toks, i, n, x, r~lower, q[3], r)
      if \done then do
        d = .directory~new; d["term"] = term; d["question"] = q[2]; d["sentence"] = self~say(toks); d["choices"] = .array~new
        do c over q[3]~makeArray(";")
          if c == "" then iterate
          parse var c key "=" said
          e = .directory~new; e["key"] = key; e["text"] = said; d["choices"]~append(e)
        end
        out["clarify"]~append(d)
      end
      i = i + n
    end
  end

/* the writer's answer, written in; .false when it is no answer */
::method settle private
  use strict arg toks, i, n, x, r, choices, raw
  keys = ""; do c over choices~makeArray(";"); if c \== "" then keys = keys c~makeArray("=")[1]; end
  if keys \== "" & wordpos(r, keys) = 0 then return .false
  select
    when x == "should" & r == "must" then self~swap(toks, i, i, "must", "ASK")
    when x == "should" then do
      if i = 1 then return .false
      /* "you should clean it" -> "we recommend that you clean it" */
      if i \= 2 | wordpos(self~l(toks, 1), "you") = 0 then return .false
      self~swap(toks, 1, 2, "we recommend that you", "ASK")
    end
    when x == "may" & r == "can" then self~swap(toks, i, i, "can", "ASK")
    when x == "may" then do
      if i \= 2 | self~l(toks, 1) \== "you" then return .false
      self~swap(toks, 1, 2, "it is permitted to", "ASK")
    end
    when x == "check" & r == "do_check" then self~swap(toks, i, i, "do a check of", "ASK")
    when x == "check" & r == "examine" then self~swap(toks, i, i, "examine", "ASK")
    when x == "check" & r == "measure" then self~swap(toks, i, i, "measure", "ASK")
    when x == "check" then do; if \self~statement(toks, i + 1) then return .false; self~swap(toks, i, i, "make sure that", "ASK"); end
    when x == "secure" & r == "attach" then self~swap(toks, i, i, "attach", "ASK")
    when x == "secure" & r == "lock" then self~swap(toks, i, i, "lock", "ASK")
    when x == "service" & r \== "schedule" then self~swap(toks, i, i, r, "ASK")
    when x == "and/or" then do
      if r == "either" then return .false
      self~swap(toks, i, i, r, "ASK")
    end
    /* an open question: the writer's own words stand in its place */
    when keys == "" then self~swap(toks, i, i + n - 1, raw, "ASK")
    otherwise return .false
  end
  return .true

/* ---- commands ------------------------------------------------------------- */

/* a plain noun phrase from a to b: no comma, verb, "that" or "by" in it */
::method phraseOnly private
  expose w list
  use strict arg toks, a, b
  if a > b then return .false
  do k = a to b
    x = self~l(toks, k)
    if k < b & toks[k]["post"] \== "" then return .false
    if x == "" then iterate
    if wordpos(x, "that which who if when is are was were be has have must can will by it do does did not need there what this these those they he she you we i may might should could would shall cannot") > 0 & a < b then return .false
    if list["function"]~hasIndex(x) then iterate
    if k > a then if wordpos(w~form(x), "past ing") > 0 & w~noun(x) < 0 & w~count(x, "adj") < 0 & \list["adjective"]~hasIndex(x) then return .false
  end
  x = self~l(toks, a)
  if wordpos(x, "there what who which nothing nobody everything") > 0 then return .false
  return x == "" | list["determiner"]~hasIndex(x) | w~noun(x) >= 0 | wordpos(x, "it they them") > 0 | w~count(x, "adj") >= 0

/* "The valve must be closed." -> "Close the valve." and its relatives */
::method instruction private
  expose w list note
  use strict arg toks
  s = self~mainStart(toks)
  x = self~l(toks, s)
  /* please close; you must close; it is necessary to close */
  if x == "please" & s < toks~items then if self~command(toks, s + 1) then do; self~swap(toks, s, s + 1, self~l(toks, s + 1), "5.3"); return; end
  if x == "you" then do
    y = self~l(toks, s + 1); n = 0
    if y == "must" | y == "shall" then n = 2
    if (y == "need" | y == "have") & self~l(toks, s + 2) == "to" then n = 3
    if n > 0 & s + n <= toks~items then do
      v = self~l(toks, s + n)
      if v == "not" & s + n < toks~items then do; if w~form(self~l(toks, s + n + 1))~wordpos("base") > 0 then self~swap(toks, s, s + n, "do not", "5.3"); return; end
      if w~form(v)~wordpos("base") > 0 & wordpos(v, "be have") = 0 then do; self~swap(toks, s, s + n, v, "5.3"); return; end
    end
  end
  if x == "it" & self~l(toks, s + 1) == "is" & wordpos(self~l(toks, s + 2), "necessary essential mandatory required needed") > 0 & self~l(toks, s + 3) == "to" & s + 4 <= toks~items then do
    self~swap(toks, s, s + 4, self~l(toks, s + 4), "5.3"); return
  end
  /* subject, must be, participle */
  do i = s + 1 to toks~items - 2
    m = self~l(toks, i); len = 0
    if (m == "must" | m == "shall") then len = 1
    if wordpos(m, "has have needs need is are") > 0 & self~l(toks, i + 1) == "to" then len = 2
    if len = 0 then iterate
    neg = self~l(toks, i + len) == "not"; k = i + len + neg
    if self~l(toks, k) \== "be" then return
    k = k + 1; adv = ""
    do while self~l(toks, k)~right(2) == "ly" & k < toks~items; adv = adv self~l(toks, k); k = k + 1; end
    if k > toks~items then return
    v = self~l(toks, k); b = w~verb(v)
    if b == "" | w~form(v)~wordpos("pp") = 0 | b == "be" then return
    /* "the paragraph must be referred to for the repair" */
    if self~l(toks, k + 1) == "to" then if k + 1 = toks~items | toks[k + 1]["post"] \== "" | wordpos(self~l(toks, k + 2), "for by in on at with from as and or") > 0 then return
    /* "parts must be approved": somebody else does that, not the reader */
    if list["notreader"]~hasIndex(b) then return
    /* "After removal the steps must be followed": the subject is not first */
    if wordpos(self~l(toks, s), "if when before after while until unless because for to during with once in on at as under from where") > 0 then return
    lead = ""; if self~l(toks, s) == "then" & s < i - 1 then do; lead = "then "; s = s + 1; end
    if \self~phraseOnly(toks, s, i - 1) then return
    /* said to somebody, or done by something: not a command to the reader */
    do j = k + 1 to toks~items; if self~l(toks, j) == "by" then if w~form(self~l(toks, j + 1)) \== "ing" then return; end
    if toks[k]["post"]~pos(",") > 0 then return
    /* "it must be shown that"; "must be written here and contain" */
    if self~l(toks, k + 1) == "that" | self~l(toks, s) == "it" & self~l(toks, k + 1) == "to" then return
    do j = k + 1 to toks~items - 1
      if wordpos(self~l(toks, j), "and or but") = 0 then iterate
      y = self~l(toks, j + 1)
      if wordpos(y, "must shall should can may will is are has have not then") > 0 | (w~verb(y) \== "" & w~noun(y) < w~count(w~verb(y), "verb")) then return
    end
    subj = ""
    do j = s to i - 1
      y = toks[j]["w"]
      if j = s & \toks[j]["op"] & (s = 1) & list["determiner"]~hasIndex(y~lower) then y = y~lower
      else if j = s & s = 1 & \toks[j]["op"] & y \== y~upper & (w~known(y~lower) | w~noun(y~lower) >= 0) then y = y~lower
      subj = subj toks[j]["pre"] || y || toks[j]["post"]
    end
    subj = subj~strip
    if subj~lower == "they" then subj = "them"
    head = b; if adv \== "" then head = adv~strip b
    if neg then head = "do not" head
    if lead \== "" then s = s - 1
    self~swap(toks, s, k, lead || head subj, "5.3")
    return
  end

/* "Use pliers to pull the pin." -> "Pull the pin with pliers." The verb
   that says what to do comes first */
::method useTo private
  expose w list
  use strict arg toks
  n = toks~items
  if self~l(toks, 1) \== "use" | n < 5 then return
  if pos(toks[n]["post"], ".") = 0 & toks[n]["post"] \== "" then return
  at = 0
  do k = 2 to min(n - 2, 9) while at = 0
    x = self~l(toks, k)
    if wordpos(x, "that which who if when is are not only") > 0 then return
    if x == "to" & k > 2 then at = k
    else if toks[k]["post"] \== "" | toks[k]["pre"] \== "" then return
  end
  if at = 0 then return
  v = self~l(toks, at + 1); last = toks[at - 1]["w"]
  if w~form(v)~wordpos("base") = 0 | self~fn(v) | wordpos(v, "be have do make help") > 0 then return
  /* a thing: "the pliers", "pliers", "tool TS9867"; not "use care to" */
  if \list["determiner"]~hasIndex(self~l(toks, 2)) & last~right(1) \== "s" & last~verify("0123456789", "match") = 0 then return
  do k = at + 1 to n
    if toks[k]["pre"] \== "" | (k < n & toks[k]["post"] \== "") then return
    if k > at + 1 & wordpos(self~l(toks, k), "with and or then to so that which if when until while before after not") > 0 then return
  end
  if n - at < 2 then return
  words = ""; do k = at + 1 to n; words = words toks[k]["w"]; end
  words = words "with"; do k = 2 to at - 1; words = words toks[k]["w"]; end
  self~swap(toks, 1, n, words~strip, "GR-2")

/* Before removing -> Before you remove; before removal of -> before you remove */
::method afterDoing private
  expose w acts
  use strict arg toks
  /* only a command tells who "you" is: "the program checks it before running
     it" is not about the reader */
  if \self~command(toks, 1) & \self~command(toks, self~mainStart(toks)) then return
  /* "Restore validates it before ...", "Like the rules, ..." */
  if wordpos(self~l(toks, 1), "like") > 0 | (w~form(self~l(toks, 2)) == "s" & w~noun(self~l(toks, 2)) < 1) then return
  i = 1
  do while i < toks~items
    /* another subject has come in: "whether the rules will ... while" */
    if wordpos(self~l(toks, i), "whether that how which who") > 0 then return
    if wordpos(self~l(toks, i), "before after when while") > 0 & toks[i]["post"] == "" then do
      x = self~l(toks, i + 1)
      if x~right(3) == "ing" & w~form(x) == "ing" then do
        b = w~verb(x); n = self~l(toks, i + 2)
        /* "before bearing removal": a noun; "when operating pressure is" */
        if b \== "be" & b \== "have" & (w~noun(x) < 1 | wordpos(n, "the a an it them this these all any") > 0) & \self~nounUse(toks, i + 1) then do
          self~swap(toks, i, i + 1, self~l(toks, i) "you" b, "3.5"); i = i + 3; iterate
        end
      end
      j = i + 1; if x == "the" then j = i + 2
      if wordpos(self~l(toks, i), "before after") = 0 then j = toks~items
      if j < toks~items then if acts~hasIndex(self~l(toks, j)) & self~l(toks, j + 1) == "of" & j + 1 < toks~items then do
        self~swap(toks, i, j + 1, self~l(toks, i) "you" acts[self~l(toks, j)], "3.7"); i = i + 3; iterate
      end
    end
    i = i + 1
  end

/* "when operating pressure is high": the -ing word belongs to the noun */
::method nounUse private
  expose w
  use strict arg toks, i
  do k = i + 1 to min(i + 4, toks~items)
    x = self~l(toks, k)
    if wordpos(x, "is are was were has can will must") > 0 then return .true
    if k = i + 1 & self~fn(x) then return .false
    /* "when bonding jumpers carry current": the jumpers do something */
    if k > i + 1 & w~form(x) == "base" & w~count(x, "verb") > max(0, w~noun(x)) & self~l(toks, k - 1)~right(1) == "s" then return .true
    if toks[k]["post"] \== "" then return .false
  end
  return .false

/* perform an inspection of the pump -> inspect the pump */
::method nominal private
  expose w list acts
  use strict arg toks
  i = 1
  do while i <= toks~items - 2
    x = self~l(toks, i); b = w~verb(x); j = i + 1
    if x~left(4) == "carr" & self~l(toks, i + 1) == "out" then do; b = "carry out"; j = i + 2; end
    if b \== "" & list["light"]~hasIndex(b) then do
      if wordpos(self~l(toks, j), "a an the") > 0 then j = j + 1
      a = self~l(toks, j)
      /* perform an inspection -> do an inspection: the noun stays */
      do k = j to min(j + 2, toks~items)
        if list["doing"]~hasIndex(self~l(toks, k)) & b \== "do" & b \== "make" & \self~beBefore(toks, i) then do
          if wordpos(self~l(toks, k + 1), "of on for and in to with") > 0 | toks[k]["post"] \== "" then do
            f = w~form(x)~word(1); e = i; if b == "carry out" then e = i + 1
            self~swap(toks, i, e, w~make("do", f), "PLAIN"); leave
          end
        end
        if self~fn(self~l(toks, k)) then leave
      end
      if acts~hasIndex(a) & self~l(toks, j + 1) == "of" & j + 1 < toks~items & toks[j]["post"] == "" then do
        f = w~form(x)
        if b == "carry out" then f = w~form(x)
        if wordpos(f, "base s ing past") > 0 & \self~beBefore(toks, i) then self~swap(toks, i, j + 1, w~make(acts[a], f~word(1)), "3.7")
      end
    end
    i = i + 1
  end

/* The pump is driven by the motor. -> The motor drives the pump. */
::method active private
  expose w list
  use strict arg toks
  n = toks~items
  if \list["determiner"]~hasIndex(self~l(toks, 1)) | n > 16 then return
  do i = 2 to n - 3
    x = self~l(toks, i)
    modal = ""
    if wordpos(x, "will must can cannot shall") > 0 & self~l(toks, i + 1) == "be" then do; modal = x; if x == "shall" then modal = "must"; end
    else if wordpos(x, "is are was were") = 0 then iterate
    if \self~phraseOnly(toks, 1, i - 1) then return
    from = i; if modal \== "" then i = i + 1
    if i > n - 3 then return
    v = self~l(toks, i + 1); b = w~verb(v)
    if b == "" | w~form(v)~wordpos("pp") = 0 | self~l(toks, i + 2) \== "by" then return
    if \list["determiner"]~hasIndex(self~l(toks, i + 3)) then return
    if \self~phraseOnly(toks, i + 3, n) then return
    do k = i + 4 to n; if wordpos(self~l(toks, k), "in on at to of for from with when if and or") > 0 then return; end
    do k = 1 to from - 1; if self~l(toks, k) == "and" then return; end
    many = self~l(toks, n)~right(1) == "s" & w~count(self~l(toks, n), "noun") < 0
    f = "s"; if many then f = "base"
    if x == "was" | x == "were" then f = "past"
    agent = ""; do k = i + 3 to n; agent = agent toks[k]["pre"] || toks[k]["w"]; end
    subj = ""; do k = 1 to from - 1; y = toks[k]["w"]; if k = 1 then y = y~lower; subj = subj toks[k]["pre"] || y || toks[k]["post"]; end
    if modal \== "" then said = modal b; else said = w~make(b, f)
    self~swap(toks, 1, n, agent~strip said subj~strip, "3.6")
    return
  end

/* Stop the pump when the light comes on. -> When the light comes on, stop
   the pump. Left as a finding when "it" would then stand before its noun. */
::method conditionFirst private
  expose w list
  use strict arg toks
  if \self~command(toks, 1) then return
  at = 0
  do i = 3 to toks~items - 2
    if wordpos(self~l(toks, i), "when if") > 0 then do; at = i; leave; end
    if wordpos(self~l(toks, i), "that which who until unless while before after see find and or would could you worry") > 0 | toks[i]["w"]~pos("E28094"x) > 0 then return
  end
  if at = 0 then return
  if wordpos(self~l(toks, at - 1), "only even as and or see know find determine check verify ascertain decide ask tell show confirm establish test") > 0 then return
  do i = at + 1 to toks~items
    if wordpos(self~l(toks, i), "it they them this these its their when if and or but then") > 0 then return
    if i < toks~items & toks[i]["post"] \== "" | toks[i]["w"]~pos("E28094"x) > 0 then return
  end
  /* "wear gloves when you hold it to prevent marks": the purpose may belong to
     the command */
  do i = at + 1 to toks~items - 1; if self~l(toks, i) == "to" & self~l(toks, i + 1) \== "be" & w~form(self~l(toks, i + 1))~wordpos("base") > 0 then return; end
  verb = .false
  do i = at + 1 to toks~items; if wordpos(self~l(toks, i), "is are was were has have can cannot does do will must") > 0 | w~form(self~l(toks, i))~wordpos("s") > 0 then verb = .true; end
  if \verb then return
  z = toks[toks~items]["post"]
  if z \== "." & z \== "" then return
  a = ""; do i = at to toks~items; a = a toks[i]["pre"] || toks[i]["w"]; end
  b = ""; do i = 1 to at - 1
    y = toks[i]["w"]; if i = 1 then y = y~lower
    q = toks[i]["post"]; if i = at - 1 then q = q~strip("T", ",")
    b = b toks[i]["pre"] || y || q
  end
  self~swap(toks, 1, toks~items, a~strip || "," b~strip, "5.4")

::method dash private
  expose w list
  use strict arg toks
  whole = self~say(toks)
  /* "replace the nut if needed-do not loosen it", with a long dash: a dash
     before a command */
  ms = self~mainStart(toks); i = 1
  if self~command(toks, 1) | (ms > 1 & self~command(toks, ms)) then do while i <= toks~items
    t = toks[i]; x = t["w"]; c = x~pos("E28094"x)
    if c > 1 & c + 3 <= x~length then do
      rest = toks~section(i + 1); n = t~copy; n["pre"] = ""; n["w"] = x~substr(c + 3); n["l"] = n["w"]~lower
      if rest~items = 0 then rest~append(n); else rest~insert(n, .nil)
      if self~command(rest, 1) then do
        t["w"] = x~left(c - 1); t["l"] = t["w"]~lower; t["post"] = "."; t["cut"] = .true
        n["w"] = n["w"]~left(1)~upper || n["w"]~substr(2)
        toks~insert(n, i); self~edit("DASH", "E28094"x, ".", whole)
      end
    end
    i = i + 1
  end

/* two commands, or a semicolon: two sentences */
::method split private
  expose w list
  use strict arg toks
  parts = .array~new; whole = self~say(toks)
  /* semicolons */
  cur = .array~new; open = 0; quote = 0
  /* a list divided by semicolons, or a question, is not two sentences */
  semis = 0; colon = .false
  do i = 1 to toks~items - 1; if toks[i]["post"]~pos(";") > 0 then semis = semis + 1; if toks[i]["post"]~pos(":") > 0 & semis = 0 then colon = .true; end
  keep = semis > 1 | colon | toks[toks~items]["post"]~pos("?") > 0
  do i = 1 to toks~items
    t = toks[i]; cur~append(t)
    open = open + (t["pre"] || t["post"])~countStr("(") + t["w"]~countStr("(") - t["post"]~countStr(")") - t["w"]~countStr(")"); quote = quote + (t["pre"] || t["post"])~countStr('"')
    if t["cut"] == .true & i < toks~items then do; parts~append(cur); cur = .array~new; iterate; end
    if open > 0 | quote // 2 = 1 then iterate
    if keep | t["post"]~pos(";") = 0 | i = toks~items then iterate
    if \self~wholeClause(cur) | \self~wholeClause(toks~section(i + 1)) then iterate
    /* "wells, etc.; where fumes can collect": not a sentence of its own */
    if wordpos(toks[i + 1]["l"], "when if after before once unless until where as so") > 0 | t["post"]~pos(".") > 0 then iterate
    t["post"] = t["post"]~changeStr(";", ".")
    n = toks[i + 1]; if \n["op"] & n["w"]~verify("0123456789", "match") = 0 then n["w"] = n["w"]~left(1)~upper || n["w"]~substr(2)
    self~edit("8.1", ";", ".", whole)
    parts~append(cur); cur = .array~new
  end
  if cur~items > 0 then parts~append(cur)
  /* Remove the cover and disconnect the plug. */
  new = .array~new
  do p over parts
    do forever
      at = self~joint(p)
      if at = 0 then leave
      len = 1; if self~l(p, at) == "and" & self~l(p, at + 1) == "then" then len = 2
      before = self~say(p)
      a = p~section(1, at - 1); b = p~section(at + len)
      z = a[a~items]; z["post"] = z["post"]~strip("T", ",") || "."
      if b[1]["w"]~verify("0123456789", "match") = 0 then b[1]["w"] = b[1]["w"]~left(1)~upper || b[1]["w"]~substr(2)
      /* "Cut the sample, remove the coatings and ravel the edges": three */
      pieces = .array~new
      do forever
        at2 = 0; st = 1; if \self~command(a, 1) then st = self~mainStart(a)
        do k = st + 2 to a~items - 2 while at2 = 0
          if a[k]["post"] \== "," then iterate
          v = self~l(a, k + 1)
          if w~form(v)~wordpos("base") = 0 | self~fn(v) then iterate
          /* "the bolts, seal and nuts" is a list; "..., write short steps" is a step */
          if \list["determiner"]~hasIndex(self~l(a, k + 2)) then if \self~command(a, k + 1) | w~count(v, "verb") <= max(0, w~noun(v)) then iterate
          at2 = k
        end
        if at2 = 0 then leave
        first = a~section(1, at2); a = a~section(at2 + 1)
        first[at2]["post"] = "."; a[1]["w"] = a[1]["w"]~left(1)~upper || a[1]["w"]~substr(2)
        pieces~append(first)
      end
      text = ""; do f over pieces; text = text self~say(f); end
      self~edit("5.2", before, (text self~say(a) self~say(b))~strip, before)
      do f over pieces; new~append(f); end
      new~append(a); p = b
    end
    new~append(p)
  end
  return new

/* can this stand as a sentence? Not "When it is scratched, pitted or worn",
   not "and special rivets, which are ...", not "the method that is used" */
::method wholeClause private
  expose w
  use strict arg toks
  if toks~items < 2 then return .false
  x = toks[1]["l"]
  if wordpos(x, "and or but nor since because although though whereas while that which such i.e. e.g. e.g., i.e., especially namely including") > 0 then return .false
  from = 1
  if wordpos(x, "when if after before once unless until where as") > 0 then do
    from = 0
    do i = 1 to toks~items - 1 while from = 0; if toks[i]["post"]~pos(",") > 0 then from = i + 1; end
    if from = 0 then return .false
  end
  if self~command(toks, from) then return .true
  rel = .false
  do i = from to toks~items
    y = toks[i]["l"]
    if wordpos(y, "that which who whose where when if") > 0 then rel = .true
    else if \rel then do
      if wordpos(y, "is are was were can cannot must will has have does do did should may") > 0 then return .true
      if i > from then if w~form(y) == "s" & (w~noun(y) < 0 | wordpos(toks[i - 1]["l"], "it this") > 0) then return .true
    end
    if toks[i]["post"]~pos(",") > 0 then rel = .false
  end
  return .false

::method hasVerb private
  expose w
  use strict arg toks
  if self~command(toks, 1) then return .true
  do t over toks; if wordpos(t["l"], "is are was were can cannot must will has have does do did") > 0 then return .true; end
  do i = 2 to toks~items; if w~form(toks[i]["l"]) == "s" & (w~noun(toks[i]["l"]) < 0 | wordpos(toks[i - 1]["l"], "it that this") > 0) then return .true; end
  return .false

/* hold it and turn it: two actions together are one instruction */
::method sameTime private
  expose list
  use strict arg toks
  do i = 1 to toks~items
    if i <= 2 & list["together"]~hasIndex(self~l(toks, i)) then return .true
    if self~l(toks, i) == "same" & self~l(toks, i + 1) == "time" then return .true
    if self~l(toks, i) == "make" & self~l(toks, i + 1) == "sure" & wordpos(self~l(toks, i - 1), "and then") > 0 then return .true
  end
  return .false

/* the "and" or "then" that starts a second command, or 0 */
::method joint private
  expose w list
  use strict arg toks
  start = 1
  if \self~command(toks, 1) then do
    /* "To replace the pin, remove ... and bend ...": the purpose stays with
       the first step. After "if" or "when" the steps share the condition,
       so they are not divided */
    start = self~mainStart(toks)
    if self~l(toks, 1) \== "to" | start = 1 then return 0
    if \self~command(toks, start) then return 0
  end
  if self~sameTime(toks) then return 0
  do i = start + 2 to toks~items - 2
    x = self~l(toks, i); j = i + 1
    if x \== "and" & x \== "then" then iterate
    if x == "and" & self~l(toks, j) == "then" then j = j + 1
    v = self~l(toks, j)
    if wordpos(v, "do be") > 0 | self~fn(v) then iterate
    if w~form(v)~wordpos("base") = 0 then iterate
    /* "and identify hazards": a word that is only ever a verb */
    if \list["determiner"]~hasIndex(self~l(toks, j + 1)) & wordpos(self~l(toks, j + 1), "it them") = 0 then do
      /* "and tap gently", "and pull straight out" */
      how = self~l(toks, j + 1)~right(2) == "ly" | wordpos(self~l(toks, j + 1), "straight out off") > 0
      /* "wings and tail firmly attached": two things */
      if how then how = w~form(self~l(toks, j + 2))~wordpos("pp") = 0 & (self~l(toks, j + 1)~right(2) == "ly" | w~count(v, "verb") > max(0, w~count(v, "adj")))
      if \how then if w~noun(v) >= 0 | w~count(v, "adj") >= 0 | \self~command(toks, j) then iterate
      /* "splice and reinforce the webs" is one step; so is "to suit the
         area and give support" */
      thing = .false; do k = max(start, i - 4) to i - 2; if list["determiner"]~hasIndex(self~l(toks, k)) then thing = .true; end
      if w~form(self~l(toks, i - 1))~wordpos("base") > 0 & \(how & thing) then iterate
      governed = .false; do k = start to i - 1; if self~l(toks, k) == "to" then governed = .true; end
      if governed then iterate
    end
    /* an object must stand before it: "open and close the valve" is one */
    if toks[i - 1]["post"]~pos(")") = 0 then if self~fn(self~l(toks, i - 1)) | w~form(self~l(toks, i - 1)) == "base" & w~noun(self~l(toks, i - 1)) < 0 then iterate
    /* "carefully cut and remove it": one object for the two */
    if self~l(toks, i - 2)~right(2) == "ly" & w~form(self~l(toks, i - 1))~wordpos("base") > 0 then iterate
    held = .false
    do k = start to i - 1
      if wordpos(self~l(toks, k), "to if when until while can must will that which who you before after not never unless so is are was were has have") > 0 then do
        /* "connect it to the pump and": a place, not a verb */
        if self~l(toks, k) == "to" & w~form(self~l(toks, k + 1))~wordpos("base") = 0 then iterate
        if self~l(toks, k) == "to" & w~noun(self~l(toks, k + 1)) >= 0 & w~count(self~l(toks, k + 1), "verb") <= w~noun(self~l(toks, k + 1)) then iterate
        held = .true
      end
    end
    if held then iterate
    return i
  end
  return 0

/* ---- what is still wrong --------------------------------------------------- */

::method check private
  expose w list risk note dict out
  use strict arg toks, isFirst
  said = self~say(toks); n = toks~items; ms = self~mainStart(toks)
  cmd = self~command(toks, 1) | (ms > 1 & self~command(toks, ms))
  limit = 25; rule = "6.3"
  if (cmd & \note) | risk then do; limit = 20; rule = "5.1"; end
  count = self~length(toks)
  if count > limit then self~find(rule, count "words; the limit here is" limit, said, "exact")
  if n > 1 & \cmd & \risk & \note then nop
  if risk & isFirst then if \(cmd | wordpos(self~l(toks, 1), "if when do before after") > 0) then self~find("7.2", self~say(toks~section(1, min(4, n))), said)
  if note & cmd then self~find("5.5", self~say(toks~section(1, min(4, n))), said)
  if note & \cmd then do i = 1 to n; if self~l(toks, i) == "must" then self~find("5.5", self~say(toks~section(i, min(4, n - i + 1))), said); end
  if cmd & \risk then if \self~sameTime(toks) then if self~twoCommands(toks, ms) then self~find("5.2", "two commands", said)
  run = 0; ends = .false
  do i = 1 to n
    x = self~l(toks, i); t = toks[i]
    if x \== "" then do
      if list["person"]~hasIndex(x) then self~find("GR-3", t["w"], said, "exact")
      /* "line up", "sign off", "put out": perhaps a phrasal verb */
      if i > 1 & wordpos(x, "up off out down") > 0 then do
        p = self~l(toks, i - 1)
        if w~verb(p) \== "" & \self~fn(p) & toks[i - 1]["post"] == "" & \(x == "out" & self~l(toks, i + 1) == "of") & wordpos(w~verb(p), "be have do") = 0 then do
          if i < 3 then self~find("9.3", toks[i - 1]["w"] t["w"], said, "hint")
          else if \list["determiner"]~hasIndex(self~l(toks, i - 2)) then self~find("9.3", toks[i - 1]["w"] t["w"], said, "hint")
        end
      end
      if t["post"]~pos(";") > 0 then self~find("8.1", t["w"] || ";", said, "exact")
      f = w~form(x); b = w~verb(x)
      if f~wordpos("pp") > 0 & \list["determiner"]~hasIndex(self~l(toks, i - 1)) then do
        if self~haveBefore(toks, i) & \(self~beBefore(toks, i)) then self~find("3.2", self~pair(toks, i), said)
        else if self~beBefore(toks, i) then do
          by = self~l(toks, i + 1) == "by" & w~form(self~l(toks, i + 2)) \== "ing"
          /* "is closed" may be a state, which is permitted */
          state = list["adjective"]~hasIndex(x) | w~count(x, "adj") > w~count(b, "verb")
          modal = self~l(toks, i - 1) == "be" | self~l(toks, i - 1) == "being" | self~l(toks, i - 1) == "been"
          /* in a description with nobody named, only the writer knows
             whether the doer is known */
          if by | modal | \state then do
            sure = "good"; if \by & \cmd & \risk then sure = "hint"
            self~find("3.6", self~pair(toks, i), said, sure)
          end
        end
      end
      if x~right(3) == "ing" & f == "ing" then do
        if self~beBefore(toks, i) & (w~noun(x) < 1 | self~fn(self~l(toks, i + 1))) & w~count(x, "adj") <= w~count(b, "verb") & \list["determiner"]~hasIndex(self~l(toks, i - 1)) then self~find("3.2", self~pair(toks, i), said)
        else if self~ingVerb(toks, i) then self~find("3.5", t["w"], said)
      end
      if wordpos(x, "would could might") > 0 then self~find("3.2", t["w"], said)
      if list["light"]~hasIndex(b) & \list["determiner"]~hasIndex(self~l(toks, i - 1)) then do
        do k = i + 1 to min(i + 4, n); if self~l(toks, k) == "" then leave; if self~isAct(self~l(toks, k)) & wordpos(self~l(toks, k - 1), "a an the") + (w~count(self~l(toks, k - 1), "adj") > 0) > 0 then do; self~find("3.7", self~say(toks~section(i, k - i + 1)), said, "exact"); leave; end; end
      end
      if dict \== .nil then if \t["op"] then self~allowed(toks, i, said)
    end
    /* nouns in a row */
    isNoun = x \== "" & \self~fn(x)
    adj = isNoun & (\w~known(x) & x~datatype("M") & w~verb(x) == "" | w~count(x, "adj") >= 0 & w~count(x, "adj") > w~noun(x)) & x~right(2) \== "ly"
    if isNoun then isNoun = (w~noun(x) >= 0 | adj) & \(i = 1 & cmd) & \list["determiner"]~hasIndex(x) & \(x~datatype("W"))
    if isNoun & w~form(x)~wordpos("pp") > 0 & \adj then isNoun = .false
    /* "remains", "calls": more often a verb */
    if isNoun & \adj & w~form(x) \== "base" & w~verb(x) \== "" then if w~count(w~verb(x), "verb") > 3 * max(1, w~noun(x)) then isNoun = .false
    if t["pre"]~pos("(") > 0 then run = 0
    if isNoun & (self~beBefore(toks, i) & run = 0) then isNoun = .false
    if isNoun & w~verb(x) \== "" & wordpos(self~l(toks, i - 1), "to can must will not you") > 0 then isNoun = .false
    if isNoun then do; run = run + 1; ends = \adj; end
    if \isNoun | t["post"] \== "" | i = n then do
      last = i; if \isNoun then last = i - 1
      /* an official name is written in full */
      named = run > 0; do k = last - run + 1 to last while named; named = toks[k]["w"]~left(1)~datatype("U"); end
      if run > 3 & ends & \named then self~find("2.1", self~say(toks~section(last - run + 1, run)), said)
      run = 0
    end
  end
  self~article(toks, said, ms, cmd)

/* words as the standard counts them: what stands in parentheses or in
   quotation marks is one, so is a number with its unit, a name of several
   words, and words in capitals together */
::method length private
  expose list
  use strict arg toks
  count = 0; inside = .false; quoted = .false; last = ""
  do i = 1 to toks~items
    t = toks[i]; x = t["w"]; kind = "word"
    starts = t["pre"]~pos("(") > 0 & \inside; q = t["pre"]~pos('"') > 0 & \quoted
    if starts then do; inside = .true; count = count + 1; end
    else if q then do; quoted = .true; if \inside then count = count + 1; end
    else if \inside & \quoted then do
      select
        when x == "" | x~verify("-+/=&", "nomatch") = 0 then kind = last
        when list["unit"]~hasIndex(x~lower) & last == "number" then kind = "unit"
        when x~left(1)~datatype("W") then do; kind = "number"; count = count + 1; end
        when i > 1 & x~length > 1 & x == x~upper & x~datatype("M") then do; kind = "capitals"; if last \== kind then count = count + 1; end
        when i > 1 & x~left(1)~datatype("U") & x~length > 1 then do; kind = "name"; if last \== kind then count = count + 1; end
        otherwise count = count + 1
      end
      if t["post"]~pos(",") > 0 then kind = "word"
    end
    last = kind
    if t["post"]~pos(")") > 0 then inside = .false
    if t["post"]~pos('"') > 0 then quoted = .false
  end
  return count

::method isAct private
  expose acts
  use strict arg x
  return acts~hasIndex(x)

::method pair private
  use strict arg toks, i
  do k = i - 1 to max(1, i - 4) by -1
    if wordpos(self~l(toks, k), "is are was were be been being has have had") > 0 then do
      j = k; if wordpos(self~l(toks, k - 1), "has have had must can will should may be shall cannot could would") > 0 then j = k - 1
      return self~say(toks~section(j, i - j + 1))~strip("T", ".")~strip("T", ",")
    end
  end
  return toks[i]["w"]

/* "by turning the handle", ", causing damage": -ing doing the work of a verb */
::method ingVerb private
  expose w list
  use strict arg toks, i
  x = self~l(toks, i); p = self~l(toks, i - 1); n = self~l(toks, i + 1)
  if wordpos(x, "during something anything nothing everything according following including remaining") > 0 then return .false
  if list["determiner"]~hasIndex(p) then return .false
  object = wordpos(n, "the a an it them this these those all any your its their") > 0
  if wordpos(p, "by before after when while without for from of in on") > 0 & object then return .true
  if i > 1 then if toks[i - 1]["post"]~pos(",") > 0 then return object | w~noun(x) < 1
  return object

/* a second command that was not split */
::method twoCommands private
  expose w list
  use strict arg toks, ms
  do i = ms + 2 to toks~items - 1
    if wordpos(self~l(toks, i), "and then") = 0 then iterate
    j = i + 1; if self~l(toks, j) == "then" then j = j + 1
    v = self~l(toks, j)
    if self~fn(v) | w~form(v)~wordpos("base") = 0 then iterate
    if list["determiner"]~hasIndex(self~l(toks, j + 1)) & self~l(toks, i - 1) \== "" then do
      governed = .false
      do k = ms to i - 1; if self~l(toks, k) == "to" & w~form(self~l(toks, k + 1)) == "base" & w~noun(self~l(toks, k + 1)) < 0 then governed = .true; end
      if \governed then return .true
    end
  end
  return .false

/* "Remove cover.": a hint, never an edit: the or a is the writer's to say */
::method article private
  expose w list
  use strict arg toks, said, ms, cmd
  if \cmd then return
  i = ms
  do while i < toks~items & (self~l(toks, i)~right(2) == "ly" | wordpos(self~l(toks, i), "do not then also always never") > 0); i = i + 1; end
  if i >= toks~items | toks[i]["post"] \== "" then return
  k = i + 1; x = self~l(toks, k)
  if x == "" | self~fn(x) | toks[k]["w"]~left(1)~datatype("U") then return
  if wordpos(x, "one two three four five six seven eight nine ten each every both all any some no") > 0 then return
  do while k < toks~items & toks[k]["post"] == "" & \self~fn(self~l(toks, k + 1)) & self~l(toks, k + 1) \== "" & w~noun(self~l(toks, k + 1)) >= 0; k = k + 1; end
  h = self~l(toks, k)
  if w~count(h, "noun") < 1 | list["mass"]~hasIndex(h) | h~right(3) == "ing" | h~right(2) == "ly" | w~count(h, "adj") > w~count(h, "noun") | w~count(h, "adv") > w~count(h, "noun") then return
  if k < toks~items then if self~l(toks, k + 1)~left(1)~datatype("W") then return
  /* "Write short steps": more than one needs no article */
  if h~right(1) == "s" & h~right(2) \== "ss" then return
  self~find("4.5", self~say(toks~section(i, k - i + 1)), said, "hint")

/* the word against the user's own dictionary and term list */
::method allowed private
  expose w dict
  use strict arg toks, i, said
  x = self~l(toks, i)
  if x~verify("abcdefghijklmnopqrstuvwxyz-'") > 0 then return
  if i > 1 & toks[i]["w"]~left(1)~datatype("U") then return
  r = dict~look(x)
  if r == "" then return
  self~find("1.1", toks[i]["w"] || r, said, "exact")

::requires "EnglishWords.cls"
