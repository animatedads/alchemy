/* EnglishWords.cls -- what kinds of word a word can be, and its forms.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22.
 *  Data: word_classes.src (from WordNet 3.1, Princeton University),
 *  irregular.src.
 *
 *  .EnglishWords~shared  one copy for the process
 *  count(w, kind)   how often, kind noun, verb, adj or adv; -1 never
 *  verb(w)          base of a verb form, "" when w is no verb form
 *  form(w)          "base s ing past pp", those that w can be
 *  make(base, f)    that form of a verb
 */
::class EnglishWords public
::constant module_version "0.3"
::constant module_lastChanged "2026-12-23"

::method shared class
  expose one
  if \var("one") then one = self~new
  return one

::method init
  expose cls past pp backPast backPp
  cls = .stringTable~new; past = .stringTable~new; pp = .stringTable~new
  backPast = .stringTable~new; backPp = .stringTable~new
  here = filespec("location", .context~package~name)
  s = .stream~new(here || "word_classes.src")
  if s~open("read") \== "READY:" then raise syntax 93.900 array("word_classes.src cannot be read")
  do line over s~arrayIn
    if line~left(1) == "#" then iterate
    parse var line w rest
    cls[w] = rest
  end
  s~close
  s = .stream~new(here || "irregular.src"); s~open("read")
  do line over s~arrayIn
    if line~left(1) == "#" | line~strip == "" then iterate
    parse var line b p q .
    past[b] = p; pp[b] = q; backPast[p] = b; backPp[q] = b
  end
  s~close

::method count
  expose cls
  use strict arg w, kind
  if \cls~hasIndex(w) then return -1
  v = cls[w]~word(wordpos(kind, "noun verb adj adv"))
  if v == "-" then return -1
  return v

::method known
  expose cls
  use strict arg w
  return cls~hasIndex(w)

/* a noun, or the plural of one */
::method noun
  use strict arg w
  n = self~count(w, "noun"); if n >= 0 then return n
  do e over .array~of("ies y", "ches ch", "shes sh", "xes x", "sses ss", "s")
    parse var e tail head
    if w~length > tail~length + 1 & w~right(tail~length) == tail then do
      n = self~count(w~left(w~length - tail~length) || head, "noun")
      if n >= 0 then return n
    end
  end
  return -1

::method verb
  use strict arg w
  parse value self~parse(w) with b "|" .
  return b

::method form
  use strict arg w
  parse value self~parse(w) with "|" f
  return f

/* base|forms */
::method parse private
  expose backPast backPp past
  use strict arg w
  isBase = self~count(w, "verb") >= 0
  f = ""; b = ""
  /* found is the past of find far more often than it is found a company */
  if isBase & backPp~hasIndex(w) then if self~count(backPp[w], "verb") > self~count(w, "verb") then return backPp[w] || "|past pp"
  if isBase then do; f = "base"; b = w; end
  if backPast~hasIndex(w) then do; if b == "" then b = backPast[w]; if backPast[w] == b then f = f "past"; end
  if backPp~hasIndex(w) then do; if b == "" then b = backPp[w]; if backPp[w] == b then f = f "pp"; end
  /* found: the past of find before the base found (a company) */
  if f == "base" | f~strip == "base" then do
    if backPast~hasIndex(w) then f = f "past"
    if backPp~hasIndex(w) then f = f "pp"
  end
  if f \== "" & \(f == "base") then return b || "|" || f~strip
  c = ""
  select
    when w~right(3) == "ing" & w~length > 4 then do; c = self~stem(w~left(w~length - 3)); if c \== "" then return c || "|ing"; end
    when w~right(3) == "ied" then do; c = w~left(w~length - 3) || "y"; if self~count(c, "verb") >= 0 then return c || "|past pp"; end
    when w~right(2) == "ed" & w~length > 3 then do; c = self~stem(w~left(w~length - 2)); if c \== "" then if \past~hasIndex(c) then return c || "|past pp"; end
    when w~right(3) == "ies" then do; c = w~left(w~length - 3) || "y"; if self~count(c, "verb") >= 0 then return c || "|s"; end
    when w~right(2) == "es" then do
      c = w~left(w~length - 2)
      if wordpos(c~right(2), "ch sh ss zz") > 0 | wordpos(c~right(1), "x o s z") > 0 then if self~count(c, "verb") >= 0 then return c || "|s"
      c = w~left(w~length - 1); if self~count(c, "verb") >= 0 then return c || "|s"
    end
    when w~right(1) == "s" & w~right(2) \== "ss" then do; c = w~left(w~length - 1); if self~count(c, "verb") >= 0 then return c || "|s"; end
    otherwise nop
  end
  if isBase then return w || "|base"
  /* re-used, de-energized */
  if w~pos("-") > 1 & w~pos("-") < 5 then do
    parse var w pre "-" rest
    if wordpos(pre, "re de un dis pre") > 0 & rest~length > 2 then do
      parse value self~parse(rest) with b "|" f
      if b \== "" then return pre || "-" || b || "|" || f
    end
  end
  return "|"

/* remov -> remove, stopp -> stop, turn -> turn */
::method stem private
  use strict arg s
  if s~length < 2 then return ""
  if s~verify("aeiouy", "match") = 0 then return ""
  whole = self~count(s, "verb"); e = self~count(s || "e", "verb")
  if s~right(1) == s~substr(s~length - 1, 1) & pos(s~right(1), "lsz") = 0 then if self~count(s~left(s~length - 1), "verb") >= 0 then return s~left(s~length - 1)
  if whole >= 0 & e >= 0 then do
    /* "swaging" is from swage: swag would give "swagging". Then the more
       common word: "routed" is from route, not rout */
    n = s~length
    if n >= 3 then if pos(s~right(1), "aeiouwxy") = 0 & pos(s~substr(n - 1, 1), "aeiou") > 0 & pos(s~substr(n - 2, 1), "aeiou") = 0 then return s || "e"
    if max(0, self~noun(s || "e")) + e > max(0, self~noun(s)) + whole then return s || "e"
    return s
  end
  if whole >= 0 then return s
  if e >= 0 then return s || "e"
  if s~right(1) == s~substr(s~length - 1, 1) then if self~count(s~left(s~length - 1), "verb") >= 0 then return s~left(s~length - 1)
  return ""

::method make
  expose past pp
  use strict arg b, f
  parse var b b more
  if more \== "" then more = " " || more
  v = b~right(1); two = b~right(2)
  select
    when f == "base" then x = b
    when f == "s" then do
      if b == "be" then x = "is"; else if b == "have" then x = "has"
      else if wordpos(two, "ch sh ss zz") > 0 | pos(v, "xoz") > 0 then x = b || "es"
      else if v == "y" & pos(b~substr(max(1, b~length - 1), 1), "aeiou") = 0 then x = b~left(b~length - 1) || "ies"
      else x = b || "s"
    end
    when f == "past" & past~hasIndex(b) then x = past[b]
    when f == "pp" & pp~hasIndex(b) then x = pp[b]
    otherwise do
      t = "ed"; if f == "ing" then t = "ing"
      select
        when v == "e" & two \== "ee" then x = b~left(b~length - 1) || t
        when v == "y" & t == "ed" & pos(b~substr(max(1, b~length - 1), 1), "aeiou") = 0 then x = b~left(b~length - 1) || "ied"
        when b~length <= 4 & b~length >= 3 & pos(v, "aeiouwxy") = 0 & pos(b~substr(max(1, b~length - 1), 1), "aeiou") > 0 & pos(b~substr(max(1, b~length - 2), 1), "aeiou") = 0 then x = b || v || t
        otherwise x = b || t
      end
    end
  end
  return x || more
