/* NumberReader.cls -- how a number is written: what 1.234, a billion, 5MM,
 *  "up by 2%" and "between 1 and 10" say, and which of them must be asked.
 *
 *  Architecture: Tom Dyer (Question, Clarify, Response, Answer; one tool).
 *  Code: Claude (Opus 5.6), 2026-12-22. Word lists: number_words.src.
 *
 *  .NumberReader~new~clarify(text [, responses]) -> Directory
 *    hang_on    CONFLICT, CLARIFY or ""; why, for a conflict
 *    clarify    Array of term, question, choices (key, text)
 *    clarified, caveats
 *    numbers    Array of text, value (plain digits, point as decimal sign)
 *    plain      the text with its numbers in plain form, for other readers
 *  Terms: number style, billion, percent change, between, times more, mb, gb,
 *  mbtu.
 *  Rules:
 *   - 1.234 is asked only where a comma may be the decimal sign: a euro sign
 *     or a place in comma_places, and nothing in the text that shows which.
 *   - A money amount has two decimals, so three digits after the sign are
 *     thousands; a price per litre or per kWh may have three.
 *   - Things that come whole (people, votes) cannot be 1.234.
 *   - "N times more than" is asked. Of 59 GSM8K development problems with
 *     those words most mean N times, and three (282, 5285, 7072) mean N+1.
 */
::class NumberReader public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"

::method init
  expose list map
  list = .directory~new; map = .directory~new
  list~setMethod("UNKNOWN", "return ''"); map~setMethod("UNKNOWN", "return ''")
  s = .stream~new(filespec("location", .context~package~name) || "number_words.src")
  if s~open("read") \== "READY:" then raise syntax 93.900 array("number_words.src cannot be read")
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line name "|" words
    list[name] = words
    if words~pos(":") > 0 then do pair over words~makeArray(" ")
      parse var pair w ":" v
      map[name || "/" || w] = v
    end
  end
  s~close

::method clarify
  expose list map out resp
  use strict arg text, responses = (.directory~new)
  numeric digits 30
  resp = responses
  out = .directory~new
  out["clarify"] = .array~new; out["clarified"] = ""; out["caveats"] = .array~new
  out["numbers"] = .array~new; out["why"] = ""; out["hang_on"] = ""
  /* the euro and pound signs as one byte each, two that UTF-8 never uses */
  work = text~changeStr("E282AC"x, "FF"x)~changeStr("C2A3"x, "FE"x)
  toks = .DateReader~tokens(work)
  lits = self~literals(work)
  style = self~styleOf(work, toks, lits)
  self~values(work, toks, lits, style)
  self~percent(toks)
  self~between(toks)
  plain = self~timesMore(self~rewrite(work, lits), toks)
  out["plain"] = plain~changeStr("FF"x, "E282AC"x)~changeStr("FE"x, "C2A3"x)
  if out["hang_on"] == "" & out["clarify"]~items > 0 then out["hang_on"] = "CLARIFY"
  return out

/* every number written with a point, comma or apostrophe, and plain ones:
   at, len, raw, sep groups, money, after (the text that follows) */
::method literals private
  use strict arg text
  a = .array~new; i = 1; n = text~length
  do while i <= n
    if \text~subchar(i)~datatype("W") then do; i = i + 1; iterate; end
    j = i
    do while j <= n
      if text~subchar(j)~datatype("W") then do; j = j + 1; iterate; end
      if pos(text~subchar(j), ".,'") > 0 & j < n then if text~subchar(j + 1)~datatype("W") then do; j = j + 1; iterate; end
      leave
    end
    before = " "; if i > 1 then before = text~subchar(i - 1)
    d = .directory~new
    d["at"] = i; d["raw"] = text~substr(i, j - i); d["value"] = ""; d["money"] = ""
    if pos(before, "FFFE"x || "$") > 0 then d["money"] = before
    after = text~substr(j)
    d["glued"] = after~left(max(0, after~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz") - 1))
    if after~length > 0 & after~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz") = 0 then d["glued"] = after
    rest = after~substr(d["glued"]~length + 1)
    if d["glued"] == "" & rest~strip("L")~left(1) == "FF"x then d["money"] = "FF"x
    parse value rest~translate(" ", "FF"x || "(),;:?!") with w1 w2 w3 .
    d["next"] = w1~strip("T", ".")~lower; d["next2"] = w2~strip("T", ".")~lower
    if wordpos(d["next"], "euro euros eur") > 0 then d["money"] = "FF"x
    if d["next"]~left(1) == "/" then do; d["next2"] = d["next"]~substr(2)~strip("T", "."); d["next"] = "/"; end
    /* part of a name, a version, a path, a time or a date */
    d["skip"] = (before~datatype("M") | pos(before, "_#/:@") > 0 | (after~left(1) == "/" & after~substr(2, 1)~datatype("W")) | (after~left(1) == ":" & after~substr(2, 1)~datatype("W")) | after~left(1) == "_")
    if before == "-" & i > 2 then if text~subchar(i - 2)~datatype("A") then d["skip"] = .true
    d["shape"] = self~shape(d["raw"])
    a~append(d)
    i = j + d["glued"]~length
  end
  return a

/* PLAIN; ONE3 one sign then three digits (either reading); POINT, COMMA the
   decimal sign is certain; THOU_P, THOU_C thousands by point or by comma;
   INDIAN; SWISS; NONE not a number of these kinds */
::method shape private
  use strict arg raw
  if raw~datatype("W") then return "PLAIN"
  p = raw~countStr("."); c = raw~countStr(","); q = raw~countStr("'")
  g = raw~translate("   ", ".,'")~space(1)~makeArray(" ")
  three = .true
  do i = 2 to g~items; if g[i]~length \= 3 then three = .false; end
  first = g[1]~length <= 3
  select
    when q > 0 then do; if c = 0 & p <= 1 then return "SWISS"; return "NONE"; end
    when p + c = 1 then do
      if g[2]~length = 3 & first & g[1]~left(1) \== "0" then return "ONE3"
      if p = 1 then return "POINT"
      if g[1] == "0" | g[2]~length <= 2 then return "COMMA"
      return "NONE"
    end
    when p > 0 & c > 0 then do
      if p = 1 & raw~lastPos(".") > raw~lastPos(",") then return "POINT"
      if c = 1 & raw~lastPos(",") > raw~lastPos(".") then return "COMMA"
      return "NONE"
    end
    when three & first & c > 1 then return "THOU_C"
    when three & first & p > 1 then return "THOU_P"
    when c > 1 then do
      if g[g~items]~length \= 3 | g[1]~length > 2 then return "NONE"
      do i = 2 to g~items - 1; if g[i]~length \= 2 then return "NONE"; end
      return "INDIAN"
    end
    otherwise return "NONE"
  end

::method hasAny private
  expose list
  use strict arg toks, name
  do t over toks
    if wordpos(t["w"], list[name]) > 0 then return .true
    if t["w"]~right(2) == "'s" then if wordpos(t["w"]~left(t["w"]~length - 2), list[name]) > 0 then return .true
  end
  return .false

/* "point", "comma", "open" (must be asked) or "" (English use, nothing to
   suggest otherwise) */
::method styleOf private
  expose out resp
  use strict arg work, toks, lits
  st = self~styleFrom(work, toks, lits)
  /* "1,5" may be two items of a list, unless commas are the decimals here */
  do d over lits; if d~hasIndex("list") & st \== "comma" then d["skip"] = .true; end
  return st

/* four groups, none over 255: a network address */
::method address private
  use strict arg raw
  g = raw~makeArray(".")
  if g~items \= 4 then return .false
  do x over g; if x > 255 then return .false; end
  return .true

::method styleFrom private
  expose out resp
  use strict arg work, toks, lits
  points = .false; commas = .false; euro = work~pos("FF"x) > 0; ones = ""
  do d over lits
    if d["skip"] then iterate
    if d["shape"] == "THOU_P" & \(euro | self~hasAny(toks, "comma_places")) & self~address(d["raw"]) then do; d["skip"] = .true; iterate; end
    select
      when wordpos(d["shape"], "POINT THOU_C INDIAN") > 0 then points = .true
      /* 3,4 may be a list; 3,50 and a money amount or a percentage is not */
      when d["shape"] == "COMMA" then do
        parse value d["raw"] with . "," f
        if f~length = 2 | d["raw"]~left(2) == "0," | d["money"] \== "" | d["raw"]~pos(".") > 0 then commas = .true
        else d["list"] = .true
      end
      when d["shape"] == "THOU_P" then commas = .true
      when d["shape"] == "ONE3" then do; if ones == "" then ones = d; end
      otherwise nop
    end
  end
  do t over toks; if wordpos(t["w"], "euro euros eur") > 0 then euro = .true; end
  said = ""
  if resp~hasIndex("number style") then said = resp["number style"]~strip~lower
  if said == "decimal_point" then do; self~note("number style = decimal_point;"); return "point"; end
  if said == "decimal_comma" then do; self~note("number style = decimal_comma;"); return "comma"; end
  if points & \commas then return "point"
  if commas & \points then return "comma"
  if \points & \commas then do
    if \(euro | self~hasAny(toks, "comma_places")) then return ""
    if self~hasAny(toks, "point_places") & \self~hasAny(toks, "comma_places") then return "point"
  end
  return "open"

::method note private
  expose out
  use strict arg s
  out["clarified"] = (out["clarified"] s)~strip

::method ask private
  expose out
  use strict arg term, question, pairs
  do q over out["clarify"]; if q["term"] == term then return; end
  n = .directory~new
  n["term"] = term; n["question"] = question; n["choices"] = .array~new
  do p over pairs
    parse var p key "=" said
    c = .directory~new; c["key"] = key; c["text"] = said; n["choices"]~append(c)
  end
  out["clarify"]~append(n)

/* the value of each number, and the question where it has two */
::method values private
  expose list map out resp
  use strict arg work, toks, lits, style
  numeric digits 30
  /* a euro sign alone does not make an English billion doubtful */
  continental = self~hasAny(toks, "comma_places")
  bigM = .false
  do d over lits; if d["glued"] == "MM" then bigM = .true; end
  do d over lits
    if d["skip"] | d["shape"] == "NONE" then iterate
    raw = d["raw"]; v = ""
    asPoint = raw~changeStr(",", "")~changeStr("'", "")
    asComma = raw~changeStr(".", "")~changeStr(",", ".")
    scaled = map["scales/" || d["next"]] \== "" | wordpos(d["glued"], "k K m M MM bn b B tn") > 0
    perUnit = (wordpos(d["next"], list["unit_price"]) > 0 & wordpos(d["next2"], list["per_units"]) > 0)
    whole = wordpos(d["next"], list["whole_things"]) > 0
    select
      when d["shape"] == "PLAIN" then v = raw
      when wordpos(d["shape"], "POINT THOU_C INDIAN SWISS") > 0 then v = asPoint
      when wordpos(d["shape"], "COMMA THOU_P") > 0 then v = asComma
      when style == "point" then v = asPoint
      when style == "comma" then v = asComma
      when whole & \scaled then do
        v = raw~changeStr(".", "")~changeStr(",", "")
        if raw~pos(".") > 0 then self~note("number style:" raw "=" v "(" || d["next"] "come whole);")
      end
      when d["money"] \== "" & \scaled & \perUnit then do
        v = raw~changeStr(".", "")~changeStr(",", "")
        if raw~pos(".") > 0 | d["money"] == "FF"x then self~note("number style:" raw "=" v "(a money amount has two decimals);")
      end
      when d["money"] == "FF"x & perUnit then do
        v = raw~changeStr(",", ".")
        self~note("number style:" raw "=" v "(a price" (d["next"] d["next2"])~changeStr("/ ", "per ") || " may have three decimals);")
      end
      when style == "" then v = asPoint
      otherwise self~ask("number style", "Is" raw || self~said(raw, asPoint, asComma), .array~of("decimal_point=a point marks the decimals, so" raw "is" asPoint, "decimal_comma=a comma marks the decimals, so" raw "is" asComma))
    end
    d["value"] = v
    /* the scale that follows */
    k = map["scales/" || d["next"]]; name = d["next"]; g = d["glued"]
    if g \== "" then do
      k = ""; name = g
      select
        when d["money"] == "" & g \== "bn" & g \== "tn" & g \== "MM" then nop
        when g~lower == "k" then k = 1000
        when g == "MM" then k = 1000000
        when g == "M" & bigM then do; k = 1000; self~note("M = thousand (MM is used for million in the same text);"); end
        when g~lower == "m" then k = 1000000
        when g == "bn" | g~lower == "b" then k = 1000000000
        when g == "tn" then k = 1000000000000
        otherwise nop
      end
    end
    if wordpos(name, "billion trillion") > 0 then k = self~billion(toks, continental, name)
    if k == "?" then iterate
    self~small(d, toks)
    if v == "" then iterate
    if k \== "" & k \= 1 then v = v * k
    if g \== "" & k == "" then iterate
    v = v / 1
    if k \== "" | raw \== v~string then do
      r = .directory~new; r["text"] = raw || g; r["value"] = v~string
      if g == "" & k \== "" then r["text"] = raw name
      out["numbers"]~append(r)
    end
  end

::method said private
  use strict arg raw, a, b
  big = a; small = b
  if b > a then do; big = b; small = a; end
  return " meant as" big "or as" small || "? One answer settles every number in the text."

/* 10**9 in English since 1974; 10**12 in older British and in much
   continental use */
::method billion private
  expose out resp
  use strict arg toks, continental, name
  short = 1000000000; long = 1000000000000
  if name == "trillion" then do; short = 1000000000000; long = 1000000000000000000; end
  said = ""
  if resp~hasIndex("billion") then said = resp["billion"]~strip~lower
  if said == "short" | said == "long" then do
    if out["clarified"]~pos("billion =") = 0 then self~note("billion =" said || ";")
    if said == "short" then return short
    return long
  end
  old = .false
  do t over toks
    if t["w"]~datatype("W") & t["w"]~length = 4 then if t["w"] >= 1700 & t["w"] < 1974 then old = .true
  end
  if \continental & \(old & self~hasAny(toks, "british")) then return short
  if self~hasAny(toks, "point_places") & \old & \self~hasAny(toks, "comma_places") then return short
  self~ask("billion", "Is a billion here a thousand million, or a million million?", .array~of("short=a thousand million (1,000,000,000), the use in English today", "long=a million million (1,000,000,000,000), the use in much of continental Europe and in older British texts"))
  return "?"

/* mb, gb and MBtu */
::method small private
  expose list out resp
  use strict arg d, toks
  u = d["glued"]; if u == "" then u = d["next"]
  rawUnit = d["glued"]
  if rawUnit == "" then do t over toks; if t["w"] == u then do; rawUnit = t["raw"]; leave; end; end
  if rawUnit == "mb" | rawUnit == "gb" then do
    said = ""; if resp~hasIndex(u) then said = resp[u]~strip~lower
    select
      when wordpos(said, "bytes bits millibars") > 0 then self~note(u "=" said || ";")
      when u == "mb" & self~hasAny(toks, "pressure_words") then self~note("mb = millibars (as written);")
      when self~hasAny(toks, "byte_words") & \self~hasAny(toks, "bit_words") then self~note(u "= bytes (as written);")
      when self~hasAny(toks, "bit_words") & \self~hasAny(toks, "byte_words") then self~note(u "= bits (as written);")
      otherwise self~ask(u, "Does" u "here mean bytes or bits?", .array~of("bytes=" || u~upper~left(1) || "B, bytes, as for the size of a file", "bits=" || u~upper~left(1) || "bit, bits, as for the speed of a line; eight to a byte"))
    end
  end
  if u~lower == "mbtu" & rawUnit~left(2) \== "MM" then do
    said = ""; if resp~hasIndex("mbtu") then said = resp["mbtu"]~strip~lower
    if wordpos(said, "thousand million") > 0 then self~note("mbtu =" said || ";")
    else self~ask("mbtu", "Is MBtu here a thousand Btu or a million Btu?", .array~of("thousand=a thousand Btu, M as the Roman thousand", "million=a million Btu, often written MMBtu"))
  end

/* a rate that moves by N%: points, or a share of what it was */
::method percent private
  expose list out resp
  use strict arg toks
  start = 1
  do i = 1 to toks~items
    if \toks[i]["stop"] & i < toks~items then iterate
    self~percentIn(toks, start, i)
    start = i + 1
  end

::method percentIn private
  expose list out resp
  use strict arg toks, a, b
  numeric digits 20
  rate = ""; move = 0; by = ""; from = ""; to = ""; sign = 1
  do i = a to b
    w = toks[i]["w"]; prev = ""; if i > a then prev = toks[i - 1]["w"]
    if wordpos(w, "point points") > 0 then return
    if w~left(5) == "point" | w == "relative" | w == "pp" then return
    if (wordpos(w, list["rates"]) > 0 & wordpos(prev, list["not_rates"]) = 0) | (w == "share" & prev == "market") then if rate == "" then rate = w
    /* inflation "caused the price of fabric to increase by 5%": the price moved */
    if move = 0 & wordpos(w, "price prices cost costs value sales number amount wage wages salary") > 0 then rate = ""
    if wordpos(w, list["moves"]) > 0 then do
      move = i
      if wordpos(w, "fall falls fell fallen drop dropped decrease decreased cut lowered reduced reduce declined slipped down") > 0 then sign = -1
    end
    n = self~pct(toks, i)
    if n == "" then iterate
    select
      when prev == "from" then from = n
      when prev == "to" then to = n
      when (prev == "by" | prev == "up" | prev == "down") & move > 0 then by = n
      when prev == "of" & move > 0 & from \== "" then by = n
      otherwise nop
    end
  end
  if rate == "" | by == "" then return
  if resp~hasIndex("percent change") then do
    r = resp["percent change"]~strip~lower
    if wordpos(r, "points relative") > 0 then do; self~note("percent change =" r || ";"); return; end
  end
  if from \== "" & to \== "" then do
    pts = abs(abs(to - from) - by) < 0.051
    rel = .false; if from \= 0 then rel = abs(abs(to - from) / from * 100 - by) < 0.51
    if pts & \rel then do; self~note("percent change = points (from" from || "% to" to || "%);"); return; end
    if rel & \pts then do; self~note("percent change = relative (from" from || "% to" to || "%);"); return; end
    if \rel & \pts then do
      out["hang_on"] = "CONFLICT"
      out["why"] = "from" from || "% to" to || "% is not a change of" by || "%, in points or in proportion"
      return
    end
  end
  base = from; if base == "" then base = 10
  eg = ""; if from == "" then eg = "for example "
  p1 = (base + sign * by) / 1; p2 = base * (1 + sign * by / 100) / 1
  self~ask("percent change", "Is the change of" by || "% in percentage points, or in proportion to what the" rate "was?", .array~of("points=percentage points:" eg || base || "% becomes" p1 || "%", "relative=in proportion:" eg || base || "% becomes" p2 || "%"))

/* "2%", "2 percent", "2 per cent" at token i: the number, or "" */
::method pct private
  use strict arg toks, i
  w = toks[i]["w"]
  if w~right(1) == "%" then w = w~left(w~length - 1)
  else do
    if i = toks~items then return ""
    n = toks[i + 1]["w"]
    if n \== "percent" & n \== "%" & n \== "per" then return ""
    if n == "per" then do
      if i + 2 > toks~items then return ""
      if toks[i + 2]["w"] \== "cent" then return ""
    end
  end
  if w~datatype("N") then return w / 1
  return ""

/* "pick a number between 1 and 10": are the ends in? */
::method between private
  expose list out resp
  use strict arg toks
  do i = 1 to toks~items - 3
    if toks[i]["w"] \== "between" | toks[i + 2]["w"] \== "and" then iterate
    a = toks[i + 1]["w"]~changeStr(",", ""); b = toks[i + 3]["w"]~changeStr(",", "")
    if \a~datatype("W") | \b~datatype("W") then iterate
    if \self~hasAny(toks, "pickers") | self~hasAny(toks, "settled_between") then return
    /* a real number has no next-door neighbour to argue about */
    do t over toks; if wordpos(t["w"], "decimal real float") > 0 then return; end
    if resp~hasIndex("between") then do
      r = resp["between"]~strip~lower
      if wordpos(r, "inclusive exclusive half_open") > 0 then do; self~note("between =" r || ";"); return; end
    end
    self~ask("between", "Between" a "and" b || ": may the answer be" a "or" b "itself?", .array~of("inclusive=both ends count:" a "to" b, "exclusive=neither end counts:" a + 1 "to" b - 1, "half_open=" || a "counts and" b "does not:" a "to" b - 1))
    return
  end

/* "three times more than": N times, or N times on top? Asked, once for the
   text; the answer is written into the plain text as "N times as many as" */
::method timesMore private
  expose list map out resp
  use strict arg text, toks
  do i = 2 to toks~items - 1
    if toks[i]["w"] \== "times" then iterate
    n = toks[i - 1]["w"]; v = n
    if map["numbers/" || n] \== "" then v = map["numbers/" || n]
    if \v~datatype("N") then iterate
    c = toks[i + 1]["w"]
    up = wordpos(c, list["comparatives"]) > 0; down = wordpos(c, list["lessening"]) > 0
    if \up & \down then iterate
    than = .false
    do j = i + 2 to min(i + 12, toks~items)
      if toks[j]["w"] == "than" then than = .true
      if toks[j]["stop"] then leave
    end
    if \than then iterate
    phrase = toks[i - 1]["raw"] "times" toks[i + 1]["raw"]
    if down then do
      c = "'" || phrase "than' is read as one part in" v || ", the usual sense"
      if \out["caveats"]~hasItem(c) then out["caveats"]~append(c)
      iterate
    end
    r = ""; if resp~hasIndex("times more") then r = resp["times more"]~strip~lower
    if wordpos(r, "n_times n_plus_1") = 0 then do
      self~ask("times more", "Is '" || phrase "than'" v "times as much, or" v "times as much on top?", .array~of("n_times=" || v "times as much: 10 becomes" v * 10 || ", as most writers mean it", "n_plus_1=" || v "times more on top of it: 10 becomes" (v + 1) * 10))
      iterate
    end
    if out["clarified"]~pos("times more =") = 0 then self~note("times more =" r || ";")
    if r == "n_plus_1" then v = v + 1
    at = text~pos(phrase)
    if at = 0 then iterate
    th = text~pos(" than ", at)
    if th = 0 then iterate
    text = text~left(at - 1) || v "times as" map["plain_form/" || c] || text~substr(at + phrase~length, th - at - phrase~length) "as" text~substr(th + 6)
  end
  return text

/* numbers whose plain form differs from the English reading of what is
   written; the rest of the text is left exactly as it came */
::method rewrite private
  use strict arg work, lits
  do k = lits~items to 1 by -1
    d = lits[k]
    if d["skip"] | d["value"] == "" then iterate
    if d["raw"]~changeStr(",", "") == d["value"] then iterate
    work = work~left(d["at"] - 1) || d["value"] || work~substr(d["at"] + d["raw"]~length)
  end
  return work

::requires "DateReader.cls"
