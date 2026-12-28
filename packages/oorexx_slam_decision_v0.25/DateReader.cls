/* DateReader.cls -- dates and times: ask first, then calculate exactly.
 *
 *  Architecture: Tom Dyer (22 December 2026: "Question, Clarify, Response,
 *  Answer"; only what is still open is asked). Code: Claude (Opus 5.6),
 *  2026-12-22.
 *
 *  .DateReader~new~clarify(text [, responses]) -> Directory
 *    hang_on    "CLARIFY", "CONFLICT" (a date that does not exist, or that
 *               is not the weekday written beside it), or ""
 *    clarify    Array of Directory term, question, choices (key, text)
 *    clarified  what was settled, and how
 *    caveats    Array: what the answer does not take into account
 *    dates      Array of Directory text, date (ISO): the dates read
 *    computed   ISO date, weekday, number of days or clock time, or ""
 *    computed_by, why
 *  responses: Directory term -> choice key. The terms "today" (ISO date) and
 *    "holidays" (ISO dates, blanks between) take values.
 *
 *  SLAM never supplies today's date: it asks for it, and only when the text
 *  does not state it and something needs it.
 *
 *  An answer is computed only when the whole question was read, every date
 *  in the story was tied to today, yesterday or tomorrow, and no word casts
 *  doubt ("thinks", "if", "not"). Otherwise computed is "".
 */
::class DateReader public
::constant module_version "0.25"
::constant module_lastChanged "2026-12-22"

::method init
  expose concepts
  concepts = .directory~new
  s = .stream~new(filespec("location", .context~package~name) || "when_concepts.src")
  if s~open("read") \== "READY:" then return
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line phrase "|" kind "|" value
    concepts[phrase~strip] = .array~of(kind~strip, value~strip)
  end
  s~close

::method item
  use strict arg term, question, choices = ""
  d = .directory~new
  d["term"] = term; d["question"] = question
  a = .array~new
  if choices \== "" then do pair over choices~makeArray(";")
    parse var pair key "=" text
    c = .directory~new; c["key"] = key; c["text"] = text; a~append(c)
  end
  d["choices"] = a
  return d

/* the response to a term, when it is one of the choices; else "" */
::method given
  use strict arg responses, term, choices
  if \responses~hasIndex(term) then return ""
  r = responses[term]~string~strip~lower
  do pair over choices~makeArray(";")
    parse var pair key "="
    if key == r then return r
  end
  return ""

/* words, lower case, with what followed them */
::method tokens class
  use strict arg text
  out = .array~new; dayMark = "E697A5"x
  text = text~changeStr("09"x, " ")~changeStr("0A"x, " ")~changeStr("0D"x, " ")~changeStr("E28099"x, "'")
  do raw over text~space(1)~makeArray(" ")
    t = .directory~new
    t["comma"] = .false; t["stop"] = .false
    do while raw~length > 0
      c = raw~right(1)
      if pos(c, '.,;:?!)"]') = 0 then leave
      if c == "," | c == ";" then t["comma"] = .true
      if pos(c, ".?!") > 0 then t["stop"] = .true
      raw = raw~left(raw~length - 1)
    end
    raw = raw~strip("L", "(")~strip("L", '"')~strip("L", "[")
    if raw == "" then iterate
    /* 2026-nen 12-gatsu 27-nichi, and Reiwa, Heisei, Showa in kanji */
    if raw~pos("E5B9B4"x) > 0 & raw~pos("E69C88"x) > 0 then do
      raw = raw~changeStr("E4BBA4E5928C"x, "R")~changeStr("E5B9B3E68890"x, "H")~changeStr("E698ADE5928C"x, "S")~changeStr("E58583"x, "1")
      raw = raw~changeStr("E5B9B4"x, "-")~changeStr("E69C88"x, "-")
      parse var raw raw (dayMark) .
    end
    if t["stop"] & monthNo(raw~lower) > 0 & raw~length < 5 & raw~lower \== "may" then t["stop"] = .false
    t["raw"] = raw; t["w"] = raw~lower
    out~append(t)
  end
  return out

/* a date starting at token i, or .nil. Fields: n (tokens), text, y m d; or
   a b y with open .true when the order is not known; short: a two-digit year */
::method dateAt
  use strict arg toks, i
  w = toks[i]["w"]
  d = .directory~new
  d["open"] = .false; d["short"] = .false; d["n"] = 1; d["text"] = toks[i]["raw"]; d["yearless"] = .false
  g = self~dtgAt(toks, i)
  if g \== .nil then return g
  /* a Japanese era year says so itself: R8.12.27, H28/12/27 */
  if w~length > 5 & pos(w~left(1), "rhs") > 0 then do sep over .array~of(".", "/", "-")
    if w~countStr(sep) \= 2 then iterate
    parse var w era +1 p1 (sep) p2 (sep) p3
    if \whole(p1) then iterate
    if \whole(p2) then iterate
    if \whole(p3) then iterate
    if p1 < 1 | p1 > 64 then return .nil
    d["y"] = eraYear(era~upper, p1); d["m"] = p2 + 0; d["d"] = p3 + 0; d["era"] = era~upper
    return d
  end
  do sep over .array~of("/", "-", ".")
    if w~countStr(sep) \= 2 then iterate
    parse var w p1 (sep) p2 (sep) p3
    if sep == "-" & p3~pos("t") > 0 then parse var p3 p3 "t" .
    if \whole(p1) then iterate
    if \whole(p2) then iterate
    if \whole(p3) then iterate
    if p2~length > 2 then return .nil
    if p1~length = 4 & p3~length <= 2 then do
      d["y"] = p1 + 0; d["m"] = p2 + 0; d["d"] = p3 + 0
      return d
    end
    if p1~length > 2 then return .nil
    if p3~length \= 4 & (p3~length \= 2 | sep == ".") then return .nil
    d["a"] = p1 + 0; d["b"] = p2 + 0; d["y"] = p3 + 0; d["open"] = .true
    d["short"] = (p3~length = 2)
    return d
  end
  if w~countStr("/") = 1 & i > 1 then do
    parse var w p1 "/" p2
    if whole(p1) then if whole(p2) then if p1 <= 31 & p2 <= 31 & p1 > 0 & p2 > 0 & (p1 <= 12 | p2 <= 12) then
      if wordpos(toks[i - 1]["w"], "on by until till before after since from") > 0 & \self~fraction(toks, i) then do
        d["a"] = p1 + 0; d["b"] = p2 + 0; d["y"] = ""; d["open"] = .true; d["yearless"] = .true
        return d
      end
    return .nil
  end
  words = .array~new
  do k = i to min(i + 9, toks~items); words~append(toks[k]["w"]); end
  g = wordAt(words, 1); h = wordAt(words, 2); j = wordAt(words, 3)
  /* May 9th, 2017 */
  m = monthNo(g)
  if m > 0 then do
    dn = dayNo(h)
    if dn > 0 & isYear(j) then return self~fill(d, toks, i, 3, j, m, dn)
    return .nil
  end
  p = 1
  if g == "the" then p = 2
  one = wordAt(words, p)
  /* 9 May 2017, the 9th of May 2017 */
  dn = dayNo(one)
  if dn > 0 then do
    q = p + 1
    if wordAt(words, q) == "of" then q = q + 1
    m = monthNo(wordAt(words, q))
    if m > 0 then do
      q = q + 1
      if wordpos(wordAt(words, q), "of in") > 0 then q = q + 1
      if isYear(wordAt(words, q)) then return self~fill(d, toks, i, q, wordAt(words, q), m, dn)
    end
  end
  /* the last day of January 2012, the second day of the third month of 1966 */
  if (dn > 0 | one == "last") & wordAt(words, p + 1) == "day" & wordAt(words, p + 2) == "of" then do
    q = p + 3
    if wordAt(words, q) == "the" then q = q + 1
    if isYear(wordAt(words, q)) then do
      yy = wordAt(words, q)
      if one == "last" then return self~fill(d, toks, i, q, yy, 12, 31)
      if dn = 1 then return self~fill(d, toks, i, q, yy, 1, 1)
      return .nil
    end
    m = monthNo(wordAt(words, q))
    if m = 0 then if dayNo(wordAt(words, q)) > 0 & dayNo(wordAt(words, q)) <= 12 & wordAt(words, q + 1) == "month" then do
      m = dayNo(wordAt(words, q)); q = q + 1
    end
    if m > 0 then do
      q = q + 1
      if wordpos(wordAt(words, q), "of in") > 0 then q = q + 1
      if isYear(wordAt(words, q)) then do
        yy = wordAt(words, q)
        if one == "last" then dn = monthDays(yy, m)
        return self~fill(d, toks, i, q, yy, m, dn)
      end
    end
  end
  m = 0; q = 0
  if g == "christmas" then do
    m = 12; dn = 25; q = 2
    if h == "eve" then dn = 24
    if wordpos(h, "eve day") > 0 then q = 3
  end
  if g == "new" & wordpos(h, "year's years") > 0 & wordpos(j, "eve day") > 0 then do
    q = 4
    if j == "eve" then do; m = 12; dn = 31; end
    else do; m = 1; dn = 1; end
  end
  if m > 0 then do
    if wordpos(wordAt(words, q), "of in") > 0 then q = q + 1
    if isYear(wordAt(words, q)) then return self~fill(d, toks, i, q, wordAt(words, q), m, dn)
  end
  return .nil

/* "2/5 times less", "cut by 1/4": a fraction, not a day and a month */
::method fraction private
  use strict arg toks, i
  if i < toks~items & \toks[i]["comma"] & \toks[i]["stop"] then
    if wordpos(toks[i + 1]["w"], "at in for and or to until till before after with if when so then because please") = 0 then return .true
  do k = max(1, i - 12) to min(toks~items, i + 6)
    if wordpos(toks[k]["w"], "reduced reduce increased increase decreased decrease less more times cut grew grow multiply multiplied divide divided fraction percent % off smaller larger bigger discount dropped rose fell") > 0 then return .true
  end
  return .false

/* a military date-time group (NATO): 221610ZDEC26, 221610Z DEC 26,
   22 1610Z DEC 26, and the date alone, 22 DEC 26 or 22DEC26. In capitals.
   Fields as dateAt, with yy (two digits), and for a time: min, letter.
   221610Z alone has no month: month "". With seconds: 22161745ZDEC26. The
   month may be in small letters after a time; the zone letter may not. */
::method dtgAt
  use strict arg toks, i
  s = ""; n = 0; hit = ""
  do k = i to min(i + 3, toks~items)
    s = s || toks[k]["raw"]; n = n + 1
    if s~length > 14 then leave
    if self~dtgShape(s) then do; hit = s; hn = n; end
    if toks[k]["comma"] | toks[k]["stop"] then leave
  end
  if hit == "" then return .nil
  d = .directory~new
  d["open"] = .false; d["short"] = .false; d["yearless"] = .false; d["n"] = hn
  t = ""
  do k = i to i + hn - 1; t = t toks[k]["raw"]; end
  d["text"] = t~strip; d["yy"] = ""; d["letter"] = ""; d["m"] = ""; d["y"] = ""
  if hit~length >= 12 | hit~length = 7 & hit~right(1)~dataType("U") then do
    ss = "00"
    if hit~length = 14 then parse var hit dd +2 hh +2 mi +2 ss +2 z +1 mon +3 yy
    else parse var hit dd +2 hh +2 mi +2 z +1 mon +3 yy
    d["sec"] = ""; if hit~length = 14 then d["sec"] = ":" || ss
    d["letter"] = z; d["min"] = hh * 60 + mi; d["bad"] = (hh > 23 | mi > 59 | ss > 59)
  end
  else parse var hit dd +2 mon +3 yy
  d["d"] = dd + 0
  if mon \== "" then d["m"] = monthNo(mon~lower)
  d["yy"] = yy
  return d

::method dtgShape
  use strict arg s
  mons = "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC"
  select
    when s~length = 7 then do
      if whole(s~left(6)) & s~right(1)~dataType("U") then do      /* 221610Z */
        parse var s dd +2 hh +2 mi +2
        return dd >= 1 & dd <= 31 & hh <= 23 & mi <= 59 & s~right(1) == "Z"
      end
      return whole(s~left(2)) & whole(s~right(2)) & wordpos(s~substr(3, 3), mons) > 0
    end
    when s~length = 12 | s~length = 14 then do
      k = s~length - 5
      return whole(s~left(k - 1)) & s~substr(k, 1)~dataType("U") & wordpos(s~substr(k + 1, 3)~upper, mons) > 0 & whole(s~right(2))
    end
    otherwise return .false
  end

::method fill private
  use strict arg d, toks, i, n, y, m, dn
  d["n"] = n; d["y"] = y + 0; d["m"] = m; d["d"] = dn
  s = ""
  do k = i to i + n - 1; s = s toks[k]["raw"]; end
  d["text"] = s~strip
  return d

/* year month day, for a date read day, month or year first */
::method readAs
  use strict arg d, way, cc
  y = d["y"]
  if way == "E" then return eraYear("R", d["a"]) d["b"] d["y"]
  if way == "Y" then return cc || d["a"]~right(2, "0") d["b"] d["y"]
  if d["short"] then y = cc || y~right(2, "0")
  if y == "" then y = 2000          /* no year: a leap year, so 29 February stands */
  if way == "D" then return y d["b"] d["a"]
  return y d["a"] d["b"]

/* the ways a date can be read: those that exist, D and M once when equal */
::method ways
  expose japan
  use strict arg d, cc
  w = ""
  do k over .array~of("D", "M", "Y", "E")
    if k == "E" then do
      if \japan | \d["short"] then iterate
      if d["a"] < 1 | d["a"] > 18 then iterate
    end
    if k == "Y" then do
      if \d["short"] then iterate
      if abs(d["a"] - d["y"]) > 10 & d["a"] <= 31 & d["a"] > 0 then iterate
    end
    if k == "M" & d["a"] = d["b"] then iterate
    parse value self~readAs(d, k, cc) with y m dd
    if exists(y, m, dd) then w = w k
  end
  return w~strip

::method clarify
  expose concepts today japan
  use strict arg text, responses = (.directory~new)
  numeric digits 20
  out = .directory~new
  out["hang_on"] = ""; out["clarify"] = .array~new; out["clarified"] = ""; out["caveats"] = .array~new
  out["dates"] = .array~new; out["computed"] = ""; out["computed_by"] = ""; out["why"] = ""
  toks = .DateReader~tokens(text)
  if toks~items = 0 then do; out["why"] = "no words"; return out; end
  need = .array~new; taken = ""
  found = .array~new                 /* Array of token index, date */
  i = 1
  do while i <= toks~items
    d = self~dateAt(toks, i)
    if d == .nil then i = i + 1
    else do
      found~append(.array~of(i, d))
      i = i + d["n"]
    end
  end
  /* ---- the order of day, month and year ----
     Each date is tried day first (D), month first (M) and, when its year has
     two digits, year first (Y). Tom Dyer, 22 December 2026: "it's only needs
     clarification with dates such as problem with 28/12/27 where you could
     have japanese yy/mm/dd". Year first counts when the two years it could
     be are at most 10 apart (28 and 27; not 7 and 26). */
  low = " " || text~lower || " "
  /* Tom Dyer, 22 December 2026, on era years (Reiwa 8 for 2026): "when the
     text mentions japan" */
  japan = .false
  do t over toks
    if wordpos(t["w"]~changeStr("'s", ""), "japan japanese tokyo osaka kyoto reiwa heisei showa yen jpy jst") > 0 then japan = .true
  end
  century = self~given(responses, "century", "19=;20=")
  if century \== "" then taken = taken "century =" century || ";"
  cc = century; if cc == "" then cc = "20"
  allowed = "D M Y E"; note = ""
  r = self~given(responses, "date order", "day_month=;month_day=;year_month=;era_year=")
  select
    when r \== "" then allowed = translate(r~left(1), "DMYE", "dmye")
    when low~pos("mm/dd/y") > 0 & low~pos("dd/mm/y") = 0 then do; allowed = "M"; note = "MM/DD is written"; end
    when low~pos("dd/mm/y") > 0 & low~pos("mm/dd/y") = 0 then do; allowed = "D"; note = "DD/MM is written"; end
    otherwise do
      seen = ""
      do e over found
        if \e[2]["open"] then iterate
        ways = self~ways(e[2], cc)
        if ways~words = 1 then if wordpos(ways, seen) = 0 then seen = seen ways
      end
      if seen~words = 1 then do; allowed = seen~strip; note = "another date here can only be read so"; end
      else do e over found
        /* a year of four digits, written last: this writer puts years last */
        if e[2]["open"] & \e[2]["short"] & \e[2]["yearless"] then allowed = "D M"
      end
    end
  end
  names = "D=day_month M=month_day Y=year_month E=era_year"
  asks = .nil; settled = .false; again = .nil
  do e over found
    d = e[2]
    if \d["open"] then iterate
    ways = self~ways(d, cc)
    if ways == "" then do; d["way"] = "D"; if d["b"] > 12 then d["way"] = "M"; iterate; end
    left = ""
    do w over ways~makeArray(" "); if wordpos(w, allowed) > 0 then left = left w; end
    left = left~strip
    if left == "" then do
      if ways~words > 1 & r \== "" then again = d
      left = ways
    end
    else if ways~words > 1 & left~words = 1 then settled = .true
    d["way"] = left~word(1)
    if left~words > 1 then if asks == .nil then asks = .array~of(d, left)
    else if left~words > asks[2]~words then asks = .array~of(d, left)
  end
  if settled then do
    parse value names with (allowed~word(1)) "=" full .
    taken = taken "date order =" full
    if note \== "" then taken = taken "(" || note || ")"
    taken = taken || ";"
  end
  if again \== .nil then asks = .array~of(again, self~ways(again, cc))
  if asks \== .nil then do
    d = asks[1]; ch = ""
    do w over asks[2]~makeArray(" ")
      parse value names with (w) "=" full .
      parse value self~readAs(d, w, cc) with yy mm dd
      ch = ch || ";" || full || "=" || word("day month year era-year", pos(w, "DMYE")) "first:" dd monthName(mm)
      if \d["yearless"] then ch = ch yy
      if w == "E" then ch = ch "(Reiwa" d["a"] || ")"
    end
    term = "date order"; if again \== .nil then term = "day or month"
    g = self~given(responses, term, ch~strip("L", ";"))
    if again \== .nil & g \== "" then do; d["way"] = translate(g~left(1), "DMYE", "dmye"); taken = taken "day or month =" g || ";"; end
    else need~append(self~item(term, "What comes first in" d["text"] || "?", ch~strip("L", ";")))
  end
  /* ---- military date-time groups ---- */
  dtgMonth = ""; local = ""
  do e over found
    d = e[2]
    if \d~hasIndex("letter") then iterate
    if d["m"] == "" & dtgMonth == "" then do
      if responses~hasIndex("dtg month") then if isIso(responses["dtg month"]~string || "-01") then dtgMonth = responses["dtg month"]~string
      if dtgMonth == "" then do
        need~append(self~item("dtg month", d["text"] "gives a day and a time but no month. Which month (YYYY-MM)?"))
        dtgMonth = "?"
      end
      else taken = taken "dtg month =" dtgMonth || ";"
    end
    if d["letter"] == "J" & local == "" then do
      if responses~hasIndex("zone j") then local = self~offset(responses["zone j"]~string)
      if local == "" then do
        need~append(self~item("zone j", "J in" d["text"] "means local time. What is its offset from UTC (such as +01:00)?"))
        local = "?"
      end
      else taken = taken "zone j =" responses["zone j"]~string || ";"
    end
  end

  /* ---- words that mean more than one thing ---- */
  hasClock = .false
  do i = 1 to toks~items
    if self~clockAt(toks, i) \== .nil then hasClock = .true
  end
  half = ""
  do p over concepts~allIndexes
    kind = concepts[p][1]
    if kind == "south" | kind == "north" then do t over toks
      if t["w"] == p then half = kind || "ern"
    end
  end
  asked = .set~new
  i = 0
  do while i < toks~items
    i = i + 1
    p = ""; n = 0
    do k = 4 to 1 by -1
      if i + k - 1 > toks~items then iterate
      s = ""
      do z = i to i + k - 1; s = s toks[z]["w"]; end
      s = s~strip
      if concepts~hasIndex(s) then do; p = s; n = k; leave; end
    end
    if p == "" then do
      p = self~twelve(toks, i)
      if p \== "" then do
        if \asked~hasIndex(p) then do
          asked~put(p)
          ch = "noon=noon;midnight=midnight"
          g = self~given(responses, p, ch)
          if g == "" then need~append(self~item(p, "Is" p "noon or midnight?", ch)); else taken = taken p "=" g || ";"
        end
      end
      iterate
    end
    c = concepts[p]
    nx = ""; if i + n <= toks~items then nx = toks[i + n]["w"]
    pv = ""; if i > 1 then pv = toks[i - 1]["w"]
    i = i + n - 1
    if asked~hasIndex(p) then iterate
    select
      when c[1] == "which" then nop
      when c[1] == "zone" then do
        if \hasClock then iterate
        if toks[i]["raw"] \== toks[i]["raw"]~upper then iterate
      end
      when c[1] == "hemi" then do
        lead = pv
        if pv == "the" & i > 2 then lead = toks[i - 2]["w"]
        if wordpos(lead, "in by this next last until before after during early late mid since") = 0 then iterate
        if p == "fall" & wordpos(pv, "the this next last early late") = 0 then iterate
        if half \== "" then do
          asked~put(p); taken = taken p "=" half "(a place is named);"
          iterate
        end
      end
      otherwise iterate
    end
    asked~put(p)
    g = self~given(responses, p, c[2])
    if g \== "" then do; taken = taken p "=" g || ";"; iterate; end
    label = p
    if c[1] == "zone" | p~length = 2 | p == "eod" then label = p~upper
    question = "What does '" || label || "' mean here?"
    if c[1] == "zone" then question = "Which" label || "?"
    if c[1] == "hemi" then question = "Which hemisphere's" p || "?"
    need~append(self~item(p, question, c[2]))
  end
  /* midnight on a named day: which end of it */
  do i = 1 to toks~items
    if toks[i]["w"] \== "midnight" then iterate
    k = i + 1; dayNamed = .false
    if k <= toks~items then do
      if wordpos(toks[k]["w"], "on of") > 0 then k = k + 1
      if k <= toks~items then dayNamed = (weekdayNo(toks[k]["w"]) >= 0 | self~dateAt(toks, k) \== .nil | self~looseDay(toks, k))
    end
    if \dayNamed & i > 1 then dayNamed = (weekdayNo(toks[i - 1]["w"]) >= 0)
    if \dayNamed then iterate
    ch = "start=the start of that day (00:00);end=the end of that day (24:00)"
    g = self~given(responses, "midnight", ch)
    if g == "" then need~append(self~item("midnight", "Midnight at the start of that day, or at its end?", ch))
    else taken = taken "midnight =" g || ";"
    leave
  end
  /* half seven: 7:30 in Britain, 6:30 in German and Dutch use */
  do i = 1 to toks~items - 1
    if toks[i]["w"] \== "half" then iterate
    hn = wordNo(toks[i + 1]["w"])
    if hn < 1 | hn > 12 then iterate
    if i = 1 then iterate
    if wordpos(toks[i - 1]["w"], "at by until till before after around about from") = 0 then iterate
    if i + 2 <= toks~items & \toks[i + 1]["stop"] & \toks[i + 1]["comma"] then if wordpos(toks[i + 2]["w"], "on in tomorrow today tonight at and") = 0 then iterate
    term = "half" toks[i + 1]["w"]
    be = hn - 1; if be = 0 then be = 12
    ch = "past=" || hn || ":30 (British);before=" || be || ":30 (German, Dutch)"
    g = self~given(responses, term, ch)
    if g == "" then need~append(self~item(term, "What time is '" || term || "'?", ch)); else taken = taken term "=" g || ";"
  end
  /* the dates cannot be read until their order is known; any
     other question is kept and asked together with those that follow */
  do nd over need
    if nd["term"] == "date order" | nd["term"] == "day or month" then return self~ask(out, need, taken)
  end

  /* ---- the dates as they now stand ---- */
  do e over found
    d = e[2]
    if d["open"] then do
      parse value self~readAs(d, d["way"], cc) with yy mm dd
      if d["way"] == "E" then out["caveats"]~append(d["text"] "is read as Reiwa" d["a"] || "," yy)
      else if d["short"] & century == "" then do
        /* Tom Dyer, 22 December 2026: "assume 2026": not asked, but said */
        c = "the year" yy~right(2) "is taken as" yy
        if \out["caveats"]~hasItem(c) then out["caveats"]~append(c)
      end
      d["y"] = yy; d["m"] = mm; d["d"] = dd
    end
    if d~hasIndex("yy") then do
      if d["m"] == "" then do
        if dtgMonth == "?" then do; d["iso"] = ""; iterate; end
        parse var dtgMonth yy "-" mm
        d["y"] = yy + 0; d["m"] = mm + 0
      end
      else do
        d["y"] = cc || d["yy"]
        c = "the year" d["yy"] "is taken as" d["y"]
        if century == "" then if \out["caveats"]~hasItem(c) then out["caveats"]~append(c)
      end
      if d["letter"] \== "" then if d["bad"] then do
        out["hang_on"] = "CONFLICT"; out["clarified"] = taken~strip
        out["why"] = "there is no such time:" d["text"]
        return out
      end
    end
    if d["yearless"] then do; d["iso"] = ""; iterate; end
    if \exists(d["y"], d["m"], d["d"]) then do
      out["hang_on"] = "CONFLICT"; out["clarified"] = taken~strip
      out["why"] = "there is no such date:" d["text"]
      if d["m"] >= 1 & d["m"] <= 12 then out["why"] = out["why"] "(" || monthName(d["m"]) d["y"] "has" monthDays(d["y"], d["m"]) "days)"
      return out
    end
    d["iso"] = d["y"]~right(4, "0") || "-" || d["m"]~right(2, "0") || "-" || d["d"]~right(2, "0")
    if d~hasIndex("era") then if \inEra(d["era"], d["iso"]) then do
      out["hang_on"] = "CONFLICT"; out["clarified"] = taken~strip
      out["why"] = d["text"] "would be" d["iso"] || ", outside that Japanese era"
      return out
    end
    x = .directory~new; x["text"] = d["text"]; x["date"] = d["iso"]
    if d~hasIndex("letter") then if d["letter"] \== "" then do
      off = letterOffset(d["letter"], local)
      if off \== "?" then do
        d["utc"] = stamp(baseDay(d["iso"]) * 1440 + d["min"] - off)
        x["utc"] = d["utc"] || d["sec"] || "Z"
      end
    end
    out["dates"]~append(x)
  end

  /* ---- today, as the text states it ---- */
  today = ""; tied = .set~new; clash = .false
  do e over found
    d = e[2]
    if d["iso"] == "" then iterate
    b = baseDay(d["iso"]); at = e[1]; after = at + d["n"]
    /* "Wednesday 23 December 2026": the day must be right */
    if at > 1 then if weekdayNo(toks[at - 1]["w"]) >= 0 & \toks[at - 1]["stop"] then do
      if weekdayNo(toks[at - 1]["w"]) \= b // 7 then do
        out["hang_on"] = "CONFLICT"; out["clarified"] = taken~strip
        out["why"] = d["text"] "is a" weekdayName(b) || ", not a" toks[at - 1]["raw"]
        return out
      end
      at = at - 1
    end
    pv = ""; if at > 1 then pv = toks[at - 1]["w"]
    pp = ""; if at > 2 then pp = toks[at - 2]["w"]
    nx = ""; if after <= toks~items then nx = toks[after]["w"]
    t = ""
    if wordpos(pv, "is was") > 0 & wordpos(pp, "today yesterday tomorrow") > 0 then t = b - shiftOf(pp)
    if t == "" & wordpos(pv, "today yesterday tomorrow") > 0 then if toks[at - 1]["comma"] then t = b - shiftOf(pv)
    if t == "" & nx == "today" & pv == "is" & pp == "it" then t = b
    if t == "" & pp == "it" & pv == "was" & after <= toks~items then do
      o = self~offsetAt(toks, after)
      if o \== .nil then if o["sign"] = -1 & o["base"] == "today" then do
        back = self~move(d["iso"], 1, o["count"], o["unit"], responses)
        if back["date"] \== "" then do
          t = baseDay(back["date"])
          tied~put("offset" after)
        end
      end
    end
    if t == "" then iterate
    tied~put(e[1])
    if today \== "" then if today \= t then clash = .true
    today = t
  end
  if clash then do; out["why"] = "the text gives two different dates for today"; out["clarified"] = taken~strip; return out; end
  stated = (today \== "")
  if stated then taken = taken "today =" isoOf(today) "(as written);"
  else if responses~hasIndex("today") then do
    g = responses["today"]~string~strip
    if isIso(g) then do; today = baseDay(g); taken = taken "today =" g || ";"; end
  end

  /* ---- next Friday, this Friday, last Friday ---- */
  days = .directory~new
  do i = 1 to toks~items - 1
    lead = toks[i]["w"]
    if wordpos(lead, "next this last") = 0 then iterate
    wd = weekdayNo(toks[i + 1]["w"])
    if wd < 0 then iterate
    term = lead toks[i + 1]["w"]
    if days~hasIndex(term) then iterate
    if today == "" then do
      need~append(self~item("today", "What is today's date (YYYY-MM-DD)? '" || term || "' depends on it."))
      leave
    end
    monday = today - today // 7
    select
      when lead == "next" then do; c1 = today + 1 + (wd - (today + 1) // 7 + 7) // 7; c2 = monday + 7 + wd; k1 = "coming"; k2 = "week_after"; end
      when lead == "last" then do; c1 = today - 1 - ((today - 1) // 7 - wd + 7) // 7; c2 = monday - 7 + wd; k1 = "most_recent"; k2 = "week_before"; end
      otherwise do
        c1 = monday + wd; c2 = c1; k1 = "this_week"; k2 = "coming"
        if c1 < today then c2 = c1 + 7
      end
    end
    if c1 = c2 then do; days[term] = c1; taken = taken term "=" isoOf(c1) || ";"; end
    else do
      ch = k1 || "=" || say(c1) || ";" || k2 || "=" || say(c2)
      g = self~given(responses, term, ch)
      if g == "" then need~append(self~item(term, "Which" toks[i + 1]["raw"] "is '" || term || "'?", ch))
      else do
        if g == k1 then days[term] = c1; else days[term] = c2
        taken = taken term "=" isoOf(days[term]) || ";"
      end
    end
    if days~hasIndex(term) then do; x = .directory~new; x["text"] = term; x["date"] = isoOf(days[term]); out["dates"]~append(x); end
  end
  if need~items > 0 then return self~ask(out, need, taken)
  out["clarified"] = taken~strip
  self~work(out, toks, found, tied, responses, need, taken, stated)
  return out

::method ask private
  use strict arg out, need, taken
  out["hang_on"] = "CLARIFY"; out["clarify"] = need; out["clarified"] = taken~strip
  out["why"] = "to be clarified first:" need[1]["question"]
  return out

/* "12 pm", "12:00am": noon or midnight */
::method twelve
  use strict arg toks, i
  w = toks[i]["w"]~changeStr(".", "")
  if wordpos(w, "12am 12:00am") > 0 then return "12 am"
  if wordpos(w, "12pm 12:00pm") > 0 then return "12 pm"
  if wordpos(w, "12 12:00") > 0 & i < toks~items then do
    nx = toks[i + 1]["w"]~changeStr(".", "")
    if nx == "am" | nx == "pm" then return "12" nx
  end
  return ""

/* "the 5th", "5 July": a day without its year */
::method looseDay
  use strict arg toks, i
  if toks[i]["w"] == "the" & i < toks~items then return dayNo(toks[i + 1]["w"]) > 0
  if monthNo(toks[i]["w"]) > 0 then return .true
  if i < toks~items then return dayNo(toks[i]["w"]) > 0 & monthNo(toks[i + 1]["w"]) > 0
  return .false

/* a clock time at token i: Directory min (minutes after midnight), n, or .nil */
::method clockAt
  use strict arg toks, i
  w = toks[i]["w"]~changeStr(".", ""); n = 1; half = ""
  if w == "noon" then do; c = .directory~new; c["min"] = 720; c["n"] = 1; return c; end
  if w~length > 2 & wordpos(w~right(2), "am pm") > 0 then do; half = w~right(2); w = w~left(w~length - 2); end
  else if i < toks~items then do
    nx = toks[i + 1]["w"]~changeStr(".", "")
    if nx == "am" | nx == "pm" then do; half = nx; n = 2; end
  end
  mm = 0; hh = w
  if w~pos(":") > 0 then parse var w hh ":" mm
  else if half == "" then return .nil
  if \whole(hh) then return .nil
  if \whole(mm) then return .nil
  if hh > 24 | mm > 59 then return .nil
  if half \== "" then do
    if hh > 12 | hh < 1 then return .nil
    if hh = 12 then hh = 0
    if half == "pm" then hh = hh + 12
  end
  c = .directory~new; c["min"] = hh * 60 + mm; c["n"] = n
  return c

/* "10 days ago", "a week from today", "in 3 months", "24 hours later",
   "2 weeks after <date>": sign, count, unit, base ("today" or "after") */
::method offsetAt
  use strict arg toks, i
  o = .directory~new; o["business"] = .false; o["base"] = "today"
  k = i; o["sign"] = 0
  if toks[k]["w"] == "in" then do; o["sign"] = 1; k = k + 1; end
  if k + 1 > toks~items then return .nil
  c = toks[k]["w"]
  if \whole(c) then c = wordNo(c)
  if c < 0 then return .nil
  k = k + 1
  u = toks[k]["w"]
  if wordpos(u, "business working") > 0 & k < toks~items then do; o["business"] = .true; k = k + 1; u = toks[k]["w"]; end
  if u~right(1) == "s" then u = u~left(u~length - 1)
  if wordpos(u, "day week fortnight month year hour") = 0 then return .nil
  if o["business"] & u \== "day" then return .nil
  if u == "hour" then do
    if c // 24 \= 0 then return .nil
    c = c / 24; u = "day"
  end
  if u == "fortnight" then do; c = c * 14; u = "day"; end
  o["count"] = c + 0; o["unit"] = u
  r = ""; if k < toks~items then r = toks[k + 1]["w"]
  select
    when o["sign"] = 1 then nop
    when wordpos(r, "ago earlier") > 0 then do; o["sign"] = -1; k = k + 1; end
    when wordpos(r, "later hence") > 0 then do; o["sign"] = 1; k = k + 1; end
    when r == "before" then do; o["sign"] = -1; k = k + 1; o["base"] = "after"; end
    when r == "after" | r == "from" then do; o["sign"] = 1; k = k + 1; o["base"] = "after"; end
    otherwise return .nil
  end
  /* "one week ago from today" */
  if o["base"] == "today" & k + 2 <= toks~items then if toks[k + 1]["w"] == "from" & wordpos(toks[k + 2]["w"], "today now") > 0 then k = k + 2
  o["n"] = k - i + 1
  return o

/* a date moved: Directory date (ISO or ""), need (an item, or .nil) */
::method move
  use strict arg iso, sign, count, unit, responses
  o = .directory~new; o["date"] = ""; o["need"] = .nil
  if unit == "day" then do; o["date"] = isoOf(baseDay(iso) + sign * count); return o; end
  if unit == "week" then do; o["date"] = isoOf(baseDay(iso) + sign * count * 7); return o; end
  parse var iso y "-" m "-" d
  if unit == "year" then months = count * 12; else months = count
  z = y * 12 + (m - 1) + sign * months
  y2 = z % 12; m2 = z // 12 + 1
  if y2 < 1 | y2 > 9999 then return o
  if d <= monthDays(y2, m2) then do
    o["date"] = y2~right(4, "0") || "-" || m2~right(2, "0") || "-" || d~right(2, "0")
    return o
  end
  lastB = baseDay(y2~right(4, "0") || "-" || m2~right(2, "0") || "-" || monthDays(y2, m2))
  overB = lastB + d - monthDays(y2, m2)
  ch = "last_day=" || say(lastB) "(the last day of that month);run_over=" || say(overB) "(the extra days run on)"
  g = self~given(responses, "month end", ch)
  if g == "last_day" then o["date"] = isoOf(lastB)
  else if g == "run_over" then o["date"] = isoOf(overB)
  else o["need"] = self~item("month end", monthName(m2) y2 "has no day" (d + 0) || ". Which date is meant?", ch)
  return o

/* the question, read whole or not at all */
::method work private
  expose today concepts
  use strict arg out, toks, found, tied, responses, need, taken, stated
  /* the last sentence that asks */
  s = 1; from = 0; upto = 0
  do i = 1 to toks~items
    if toks[i]["stop"] | i = toks~items then do
      do k = s to i
        if wordpos(toks[k]["w"], "what what's when which how convert") > 0 then do; from = s; upto = i; leave; end
      end
      s = i + 1
    end
  end
  if from = 0 then do; out["why"] = "nothing is asked"; return; end
  if upto < toks~items then do; out["why"] = "words after the question"; return; end
  dateOn = .directory~new
  do e over found; dateOn[e[1]] = e[2]; end
  q = " "
  do i = from to upto; q = q || toks[i]["w"] || " "; end

  /* the story: every date tied to today, nothing that casts doubt */
  doubt = "thinks think thought believes if not couldn't wasn't isn't could would should maybe perhaps wrong actually except unless"
  units = "day days week weeks month months year years fortnight night nights hour hours decade anniversary birthday"
  i = 1
  do while i < from
    if dateOn~hasIndex(i) then do
      if \tied~hasIndex(i) then do; out["why"] = "a date in the story is not tied to today:" dateOn[i]["text"]; return; end
      i = i + dateOn[i]["n"]
      if tied~hasIndex("offset" i) then i = i + self~offsetAt(toks, i)["n"]
      iterate
    end
    w = toks[i]["w"]
    if wordpos(w, doubt) > 0 then do; out["why"] = "the story casts doubt:" w; return; end
    if wordpos(w, units) > 0 | w~pos("-year") > 0 | w~pos("-day") > 0 | w~pos("-month") > 0 | w~pos("-week") > 0 then do; out["why"] = "a length of time in the story was not read:" w; return; end
    i = i + 1
  end

  /* clock time from one zone to another */
  if q~pos(" what time ") > 0 | q~pos(" convert ") > 0 then do
    self~zones(out, toks, from, upto, responses, dateOn)
    return
  end
  /* how many days between two dates */
  if q~pos(" how many ") > 0 then do
    self~count(out, toks, from, upto, responses, dateOn, taken)
    return
  end

  allowed = "what what's is was will be would the date day of week weekday on it that which when falls fall does did do in as format answer give exactly calendar mm/dd/yyyy dd/mm/yyyy yyyy-mm-dd"
  target = ""; how = ""; i = from; nMoved = 0
  do while i <= upto
    w = toks[i]["w"]
    if dateOn~hasIndex(i) then do
      if target \== "" then do; out["why"] = "two dates in the question"; return; end
      target = dateOn[i]["iso"]; how = dateOn[i]["text"]
      if target == "" then do; out["why"] = "a date without its year"; return; end
      i = i + dateOn[i]["n"]
      iterate
    end
    o = self~offsetAt(toks, i)
    if o \== .nil & target == "" then do
      k = i + o["n"]; base = ""; bn = 0
      if o["base"] == "after" then do
        if k > upto then do; out["why"] = "nothing to count from"; return; end
        if dateOn~hasIndex(k) then do; base = dateOn[k]["iso"]; bn = dateOn[k]["n"]; end
        else if wordpos(toks[k]["w"], "today now tomorrow yesterday") > 0 then do
          bn = 1
          if today \== "" then base = isoOf(today + shiftOf(toks[k]["w"]))
          else base = "?"
        end
        if base == "" then do; out["why"] = "not read:" toks[k]["w"]; return; end
      end
      else if today == "" then base = "?"; else base = isoOf(today)
      if base == "?" then do
        need~append(self~item("today", "What is today's date (YYYY-MM-DD)?"))
        self~ask(out, need, taken); return
      end
      if o["business"] then do
        r = self~workdays(base, o["sign"], o["count"], responses, out)
        if r == "" then do; self~ask(out, .array~of(self~weekendItem), taken); return; end
        target = r
      end
      else do
        mv = self~move(base, o["sign"], o["count"], o["unit"], responses)
        if mv["need"] \== .nil then do; self~ask(out, .array~of(mv["need"]), taken); return; end
        target = mv["date"]
        if target == "" then do; out["why"] = "outside the calendar"; return; end
      end
      sg = "+"; if o["sign"] < 0 then sg = "-"
      how = base sg o["count"] o["unit"] || copies("s", o["count"] \= 1)
      i = k + bn
      iterate
    end
    if wordpos(w, "today tomorrow yesterday") > 0 & target == "" then do
      if today == "" then do
        need~append(self~item("today", "What is today's date (YYYY-MM-DD)?"))
        self~ask(out, need, taken); return
      end
      target = isoOf(today + shiftOf(w)); how = w "when today is" isoOf(today)
      i = i + 1
      iterate
    end
    if wordpos(w, "next this last") > 0 & i < upto & target == "" then if weekdayNo(toks[i + 1]["w"]) >= 0 then do
      do x over out["dates"]
        if x["text"] == w toks[i + 1]["w"] then target = x["date"]
      end
      how = w toks[i + 1]["w"]
      i = i + 2
      iterate
    end
    if wordpos(w, allowed) = 0 then do; out["why"] = "not read in the question:" w; return; end
    i = i + 1
  end
  if target == "" then do; out["why"] = "no date in the question"; return; end
  if q~pos(" day of the week ") > 0 | q~pos(" weekday ") > 0 | (q~pos(" what day ") > 0 & q~pos(" date ") = 0) then do
    out["computed"] = weekdayName(baseDay(target))
    out["computed_by"] = how "=" target
    return
  end
  out["computed"] = target
  out["computed_by"] = how
  return

::method weekendItem
  return self~item("days off", "Which days of the week are not worked?", "sat_sun=Saturday and Sunday;fri_sat=Friday and Saturday;sunday=Sunday only")

/* which weekdays are off, Monday 0; "" when not settled */
::method offDays
  use strict arg responses
  g = self~given(responses, "days off", "sat_sun=;fri_sat=;sunday=")
  if g == "sat_sun" then return "5 6"
  if g == "fri_sat" then return "4 5"
  if g == "sunday" then return "6"
  return ""

::method holidays
  use strict arg responses, out
  h = .set~new
  if responses~hasIndex("holidays") then do x over responses["holidays"]~string~translate(" ", ",")~space(1)~makeArray(" ")
    if isIso(x) then h~put(x)
  end
  if h~items = 0 then c = "public holidays are not taken into account: none were given"
  else c = "public holidays taken into account:" h~items "as given by the caller"
  if \out["caveats"]~hasItem(c) then out["caveats"]~append(c)
  return h

::method workdays
  use strict arg base, sign, count, responses, out
  off = self~offDays(responses)
  if off == "" then return ""
  h = self~holidays(responses, out)
  b = baseDay(base); left = count
  do while left > 0
    b = b + sign
    if wordpos(b // 7, off) > 0 then iterate
    if h~hasIndex(isoOf(b)) then iterate
    left = left - 1
  end
  return isoOf(b)

::method count private
  expose today
  use strict arg out, toks, from, upto, responses, dateOn, taken
  ends = .array~new; business = .false; both = .false; nights = .false
  allowed = "how many days nights are is there were was from to between and until till through the in it inclusive business working both ends included day"
  unit = ""
  i = from
  do while i <= upto
    w = toks[i]["w"]
    if dateOn~hasIndex(i) then do
      if dateOn[i]["iso"] == "" then do; out["why"] = "a date without its year"; return; end
      ends~append(dateOn[i]["iso"]); i = i + dateOn[i]["n"]; iterate
    end
    if wordpos(w, "today now") > 0 then do
      if today == "" then do; self~ask(out, .array~of(self~item("today", "What is today's date (YYYY-MM-DD)?")), taken); return; end
      ends~append(isoOf(today)); i = i + 1; iterate
    end
    if w == "days" | w == "nights" then unit = w
    if wordpos(w, "business working") > 0 then business = .true
    if wordpos(w, "inclusive included through") > 0 then both = .true
    if wordpos(w, allowed) = 0 then do; out["why"] = "not read in the question:" w; return; end
    i = i + 1
  end
  if unit == "" then do; out["why"] = "days are not what is asked"; return; end
  if ends~items = 1 then do
    if today == "" then do; self~ask(out, .array~of(self~item("today", "What is today's date (YYYY-MM-DD)?")), taken); return; end
    ends = .array~of(isoOf(today), ends[1])
  end
  if ends~items \= 2 then do; out["why"] = "two dates are needed"; return; end
  a = baseDay(ends[1]); b = baseDay(ends[2])
  if b < a then do; t = a; a = b; b = t; end
  need = .array~new
  if business then if self~offDays(responses) == "" then need~append(self~weekendItem)
  if unit == "nights" then both = .false
  else if \both then do
    if business then n1 = "leave out the first day"; else n1 = "from one to the other:" (b - a)
    if business then n2 = "count both the first and the last day"; else n2 = "both the first and the last day counted:" (b - a + 1)
    ch = "difference=" || n1 || ";both=" || n2
    g = self~given(responses, "day count", ch)
    if g == "" then need~append(self~item("day count", "Is the first day counted too?", ch))
    else do; both = (g == "both"); out["clarified"] = (out["clarified"] "day count =" g || ";")~strip; end
  end
  if need~items > 0 then do; self~ask(out, need, out["clarified"]); return; end
  if \both then a = a + 1
  if business then do
    off = self~offDays(responses); h = self~holidays(responses, out); c = 0
    do x = a to b
      if wordpos(x // 7, off) > 0 then iterate
      if h~hasIndex(isoOf(x)) then iterate
      c = c + 1
    end
  end
  else c = b - a + 1
  out["computed"] = c
  how = "the difference"; if both then how = "both ends counted"
  out["computed_by"] = ends[1] "to" ends[2] || "," how
  return

/* "what time is 3pm CST in UTC", "convert 15:00 IST to GMT" */
::method zones private
  expose concepts
  use strict arg out, toks, from, upto, responses, dateOn
  numeric digits 20               /* minutes since the year 1 have ten digits */
  allowed = "what time is it when be in to convert the at would will"
  clock = .nil; zs = .array~new; group = .nil
  i = from
  do while i <= upto
    if dateOn~hasIndex(i) then do
      if dateOn[i]~hasIndex("utc") & group == .nil then do
        group = dateOn[i]; i = i + group["n"]; iterate
      end
      out["why"] = "a date with a clock time is not read yet"; return
    end
    t = self~twelve(toks, i)
    c = self~clockAt(toks, i)
    if c \== .nil then do
      if clock \== .nil then do; out["why"] = "two clock times"; return; end
      clock = c["min"]
      if t \== "" then do; clock = 720; if responses[t]~string~lower == "midnight" then clock = 0; end
      i = i + c["n"]; iterate
    end
    w = toks[i]["w"]
    if concepts~hasIndex(w) then do
      k = concepts[w]
      if k[1] == "fixed" then do; zs~append(.array~of(w~upper, k[2])); i = i + 1; iterate; end
      if k[1] == "zone" then do
        g = self~given(responses, w, k[2])
        if g \== "" then if concepts~hasIndex("=" || w || ":" || g) then do
          zs~append(.array~of(w~upper "(" || g || ")", concepts["=" || w || ":" || g][2])); i = i + 1; iterate
        end
      end
    end
    if wordpos(w, allowed) = 0 then do; out["why"] = "not read in the question:" w; return; end
    i = i + 1
  end
  /* a date-time group in one named zone */
  if group \== .nil & clock == .nil & zs~items = 1 then do
    parse value group["utc"] with day "T" hh ":" mi
    out["computed"] = stamp(baseDay(day) * 1440 + hh * 60 + mi + zs[1][2]) || group["sec"]
    out["computed_by"] = group["text"] "is" group["utc"] || group["sec"] || "Z;" zs[1][1] "is UTC" || signed(zs[1][2])
    return
  end
  if clock == .nil | zs~items \= 2 then do; out["why"] = "one clock time and two zones are needed"; return; end
  m = clock - zs[1][2] + zs[2][2]
  day = ""
  if m < 0 then do; m = m + 1440; day = " the day before"; end
  if m >= 1440 then do; m = m - 1440; day = " the next day"; end
  out["computed"] = (m % 60)~right(2, "0") || ":" || (m // 60)~right(2, "0") || day
  out["computed_by"] = zs[1][1] "is UTC" || signed(zs[1][2]) || "," zs[2][1] "is UTC" || signed(zs[2][2])
  return

/* the options as dates, weekdays or numbers, against the computed value */
::method choose
  use strict arg text, options, responses = (.directory~new)
  d = self~clarify(text, responses)
  d["pick"] = 0
  if d["hang_on"] \== "" | d["computed"] == "" then return d
  want = d["computed"]~string~lower
  /* options are read in the order the question names or the caller gave */
  low = text~lower; order = ""
  if low~pos("mm/dd") > 0 then order = "month_day"
  if low~pos("dd/mm") > 0 then order = "day_month"
  if order == "" & responses~hasIndex("date order") then order = responses["date order"]~string
  hits = .array~new
  do i = 1 to options~items
    o = options[i]~string~strip
    v = o~lower
    t = .DateReader~tokens(o)
    if t~items > 0 then do
      x = self~dateAt(t, 1)
      if x \== .nil then do
        v = ""
        if x["open"] & \x["short"] then do
          if order == "" then do; x["d"] = x["a"]; x["m"] = x["b"]; if x["a"] <= 12 & x["b"] <= 12 & x["a"] \= x["b"] then x["d"] = 0; else if x["b"] > 12 then do; x["d"] = x["b"]; x["m"] = x["a"]; end; end
          else if order == "month_day" then do; x["m"] = x["a"]; x["d"] = x["b"]; end
          else do; x["d"] = x["a"]; x["m"] = x["b"]; end
        end
        if \x["short"] then if exists(x["y"], x["m"], x["d"]) then v = x["y"]~right(4, "0") || "-" || x["m"]~right(2, "0") || "-" || x["d"]~right(2, "0")
      end
    end
    if v == want then hits~append(i)
  end
  if hits~items = 1 then d["pick"] = hits[1]
  return d

/* "+01:00", "+1", "-0330", "0": minutes east of UTC, or "" */
::method offset
  use strict arg v
  v = v~strip~upper; s = 1
  if v~left(3) == "UTC" | v~left(3) == "GMT" then v = v~substr(4)~strip
  if v == "" then return 0
  if v~left(1) == "-" then s = -1
  v = v~strip("L", "+")~strip("L", "-")
  mm = 0; hh = v
  if v~pos(":") > 0 then parse var v hh ":" mm
  else if v~length = 4 then parse var v hh +2 mm
  if \whole(hh) then return ""
  if \whole(mm) then return ""
  if hh > 14 | mm > 59 then return ""
  return s * (hh * 60 + mm)

/* does the question ask for a date, a weekday, days between dates or a zone? */
::method applies
  expose concepts
  use strict arg text
  low = " " || text~lower~translate(" ", "?.,") || " "
  low = low~space(1); low = " " || low || " "
  if low~pos(" what is the date ") > 0 | low~pos(" what date ") > 0 | low~pos(" day of the week ") > 0 then return .true
  toks = .DateReader~tokens(text)
  if low~pos(" how many ") > 0 & (low~pos(" days ") > 0 | low~pos(" nights ") > 0) then do i = 1 to toks~items
    if self~dateAt(toks, i) \== .nil then return .true
  end
  if low~pos(" what time ") > 0 then do t over toks
    if concepts~hasIndex(t["w"]) then if wordpos(concepts[t["w"]][1], "zone fixed") > 0 & t["raw"] == t["raw"]~upper then return .true
  end
  return .false

/* ---- calendar arithmetic; base days count from 1 January 0001, a Monday ---- */
::routine baseDay
  use strict arg iso
  return date("B", iso~changeStr("-", ""), "S")
::routine isoOf
  use strict arg b
  parse value date("S", b, "B") with y +4 m +2 d
  return y || "-" || m || "-" || d
/* minutes since the first base day -> YYYY-MM-DDTHH:MM */
::routine stamp
  use strict arg t
  numeric digits 20               /* minutes since the year 1 have ten digits */
  d = t % 1440; m = t // 1440
  return isoOf(d) || "T" || (m % 60)~right(2, "0") || ":" || (m // 60)~right(2, "0")
/* military zone letters: Z 0, A to M (no J) east, N to Y west, J local */
::routine letterOffset
  use strict arg l, local
  if l == "J" then do
    if local == "" then return "?"
    return local
  end
  if l == "Z" then return 0
  p = pos(l, "ABCDEFGHIKLM")
  if p > 0 then return p * 60
  return -60 * pos(l, "NOPQRSTUVWXY")
/* Reiwa 1 is 2019, Heisei 1 is 1989, Showa 1 is 1926 */
::routine eraYear
  use strict arg era, n
  return word("2018 1988 1925", pos(era, "RHS")) + n
::routine inEra
  use strict arg era, iso
  parse value word("2019-05-01:9999-12-31 1989-01-08:2019-04-30 1926-12-25:1989-01-07", pos(era, "RHS")) with a ":" b
  return iso >> a~left(9) & iso <<= b & iso >>= a
::routine say
  use strict arg b
  parse value isoOf(b) with y "-" m "-" d
  return weekdayName(b) (d + 0) monthName(m) (y + 0)
::routine weekdayName
  use strict arg b
  return word("Monday Tuesday Wednesday Thursday Friday Saturday Sunday", b // 7 + 1)
::routine weekdayNo
  use strict arg w
  p = wordpos(w, "monday tuesday wednesday thursday friday saturday sunday")
  if p = 0 then p = wordpos(w, "mon tue wed thu fri sat sun")
  return p - 1
::routine monthName
  use strict arg m
  if \whole(m) then return "?"
  if m < 1 | m > 12 then return "?"
  return word("January February March April May June July August September October November December", m)
::routine monthNo
  use strict arg w
  w = w~strip("T", ".")
  p = wordpos(w, "january february march april may june july august september october november december")
  if p = 0 then p = wordpos(w, "jan feb mar apr may jun jul aug sep oct nov dec")
  if p = 0 & w == "sept" then p = 9
  if p = 0 & w == "feburary" then p = 2
  return p
::routine monthDays
  use strict arg y, m
  if m = 2 then return 28 + ((y // 4 = 0 & y // 100 \= 0) | y // 400 = 0)
  return word("31 28 31 30 31 30 31 31 30 31 30 31", m)
::routine exists
  use strict arg y, m, d
  if y < 1 | y > 9999 | m < 1 | m > 12 | d < 1 then return .false
  return d <= monthDays(y, m)
::routine isIso
  use strict arg v
  if v~length \= 10 | v~countStr("-") \= 2 then return .false
  parse var v y "-" m "-" d
  if \whole(y) then return .false
  if \whole(m) then return .false
  if \whole(d) then return .false
  return exists(y, m, d)
::routine whole
  use strict arg v
  if v == "" then return .false
  return v~verify("0123456789") = 0
::routine isYear
  use strict arg v
  if \whole(v) then return .false
  return v~length = 4
::routine wordAt
  use strict arg words, k
  if k > words~items then return ""
  return words[k]
/* 9, 9th, ninth: a day of the month, or 0 */
::routine dayNo
  use strict arg w
  if w~length > 2 then if wordpos(w~right(2), "st nd rd th") > 0 & whole(w~left(w~length - 2)) then w = w~left(w~length - 2)
  if whole(w) then do
    if w >= 1 & w <= 31 then return w + 0
    return 0
  end
  return wordpos(w, "first second third fourth fifth sixth seventh eighth ninth tenth eleventh twelfth")
/* a, one .. twelve, 1 ..: a count, or -1 */
::routine wordNo
  use strict arg w
  if whole(w) then return w + 0
  if w == "a" | w == "an" then return 1
  p = wordpos(w, "one two three four five six seven eight nine ten eleven twelve")
  if p = 0 then return -1
  return p
::routine shiftOf
  use strict arg w
  if w == "tomorrow" then return 1
  if w == "yesterday" then return -1
  return 0
::routine signed
  use strict arg m
  s = "+"; if m < 0 then s = "-"
  m = abs(m)
  r = s || (m % 60)
  if m // 60 \= 0 then r = r || ":" || (m // 60)~right(2, "0")
  return r
