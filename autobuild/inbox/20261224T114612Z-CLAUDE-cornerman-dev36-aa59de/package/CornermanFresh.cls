/* CornermanFresh.cls -- Sleeper Hold check B14: stale facts.
 *
 *  Architecture: Tom Dyer (11 Dec 2026, "continue" on the B14 proposal).  The problem, raised by Gemini: a
 *                model does not see when each message was sent, and an answer resting on volatile figures
 *                (exchange rates, visa rules, prices) is saved with no shelf life, so a reader months later
 *                cannot tell fresh from stale.
 *  Code:         Claude (Opus 5.5), Cornerman chat, 2026-12-11.
 *  Expectations: tests/fresh/expected.txt FR01-FR10 (REQ-00010467).
 *
 *  The rule that matters (FR05): a stamp carries the date of the SOURCE, never the date the answer was
 *  written.  A figure the hold has a fact slot for (VIA TOOL, SOURCE or HUMAN) takes that fact's DATUM.  Any
 *  other figure came from the model's own knowledge and is labelled so, because stamping a recalled figure
 *  with today's date would make a stale number look fresh.
 *
 *  ShFresh~stamp(sessionDir, now)          "[sent 2026-12-11 22:14 UTC; 6 days after the previous message]"
 *  ShFresh~check(text, facts, now, ...)    the volatile claims, each FROM_SOURCE or FROM_MODEL_KNOWLEDGE, and
 *                                          a footnote to append to the answer
 *  ShFresh~recheck(text, now)              reads that footnote back: EXPIRED, CURRENT or UNSOURCED per claim
 *
 *  Detection is deterministic and errs towards finding a claim: a figure stamped needlessly costs a line; a
 *  stale figure passed as fresh costs a decision.  Shelf lives come from volatile.src (a versioned pack).
 */

::requires "CornermanFs.cls"      /* dev33: one way to append a line */

::class ShFresh public
::constant module_version "0.1-dev34"
::constant module_lastChanged "2026-12-24"

::method init
  expose shelf packVersion
  use strict arg packFile
  shelf = .directory~new
  packVersion = "unknown"
  s = .stream~new(packFile)
  if s~open("read") \== "READY:" then raise syntax 88.900 array("FRESH_PACK_MISSING" packFile)
  do while s~lines > 0
    l = s~linein~strip
    if l == "" | l~left(1) == "#" then iterate
    parse var l cat "|" days "|" .
    cat = cat~strip~upper
    if cat == "PACK" then do; packVersion = days~strip; iterate; end
    if datatype(days~strip, "W") then shelf[cat] = days~strip + 0
  end
  s~close

::attribute packVersion get

::method shelfOf
  expose shelf
  use strict arg cat
  if shelf~hasIndex(cat) then return shelf[cat]
  return 30

/* ---- FR01: when this turn was sent, and how long since the last ---- */
::method stamp
  use strict arg sessionDir, now
  numeric digits 20
  file = sessionDir || "turns.log"
  last = ""
  s = .stream~new(file)
  if s~open("read") == "READY:" then do
    do while s~lines > 0
      l = s~linein~strip
      if .ShFresh~wholeStamp(l) then last = l      /* dev34 (AP04): half a line is no time */
    end
    s~close
  end
  stampText = now~isoDate~left(10) now~isoDate~substr(12, 5) "UTC"
  fsOk = .CmFs~appendLine(file, now~isoDate)    /* the full ISO form: DateTime~fromIsoDate wants the fraction */
  if last == "" then return "[sent" stampText || "; first message in this session]"
  prev = .DateTime~fromIsoDate(last)
  secs = (now~fullDate - prev~fullDate) % 1000000
  return "[sent" stampText || ";" .ShFresh~gapText(secs) "after the previous message]"

::method wholeStamp class
  /* a line as DateTime~isoDate writes it: 2026-12-23T14:00:00.000000 */
  use strict arg l
  if l~length \= 26 then return .false
  if l~translate("", "0123456789", "0") \== "0000-00-00T00:00:00.000000" then return .false
  signal on syntax name no
  x = .DateTime~fromIsoDate(l)
  return .true
no:
  return .false

::method gapText class
  use strict arg secs
  numeric digits 20
  select
    when secs < 60 then return "under a minute"
    when secs < 3600 then do; n = secs % 60; return n "minute" || plural(n); end
    when secs < 48 * 3600 then do; n = secs % 3600; return n "hour" || plural(n); end
    otherwise do; n = secs % 86400; return n "day" || plural(n); end
  end

/* ---- FR02-FR06: the volatile claims of an answer ---- */
::method check
  /* text: the model's answer.  facts: a table of fact directories (FactRegistry~facts), or .nil.
     Answers a directory: claims (array of directories), footnote, questions (array), pack. */
  use strict arg text, facts, now, modelCutoff = "", mode = "stamp"
  numeric digits 20
  claims = .array~new
  do sentence over .ShFresh~sentences(text)
    cat = self~categoryOf(sentence)
    if cat == "" then iterate
    c = .directory~new
    c["category"] = cat
    c["shelfDays"] = self~shelfOf(cat)
    c["sentence"] = sentence
    hit = self~sourceFor(sentence, facts)
    if hit == .nil then do
      c["evidence"] = "FROM_MODEL_KNOWLEDGE"
      c["sourceDate"] = ""
      c["slot"] = ""
    end
    else do
      c["evidence"] = "FROM_SOURCE"
      c["slot"] = hit["SLOT"]
      d = hit["DATUM"]~strip
      if \.ShFresh~isDate(d) then d = "unknown"
      c["sourceDate"] = d
    end
    claims~append(c)
  end
  out = .directory~new
  out["claims"] = claims
  out["pack"] = self~packVersion
  out["footnote"] = self~footnote(claims, now, modelCutoff)
  q = .array~new
  if mode~lower == "challenge" then do i = 1 to claims~items
    if claims[i]["evidence"] == "FROM_MODEL_KNOWLEDGE" then
      q~append("[V" || i || "] Where does this" claims[i]["category"] "figure come from, and of what date? Cite a source or a fact slot, or say it is from your training data:" .ShFresh~cut(claims[i]["sentence"], 120))
  end
  out["questions"] = q
  return out

::method footnote
  use strict arg claims, now, modelCutoff
  if claims~items = 0 then return ""
  crlf = "0a"x
  f = "As of (Cornerman, checked" now~isoDate~left(10) || "):"
  do i = 1 to claims~items
    c = claims[i]
    if c["evidence"] == "FROM_SOURCE" then src = "source" c["sourceDate"] "(fact" c["slot"] || ")"
    else if modelCutoff <> "" then src = "from model knowledge (training data, cutoff" modelCutoff || ")"
    else src = "from model knowledge (date unknown)"
    days = c["shelfDays"]
    f = f || crlf || "[V" || i || "]" c["category"] || "," src || ", shelf life" days "day" || plural(days) || ":" .ShFresh~cut(c["sentence"], 120)
  end
  return f

/* ---- FR07: read a footnote back, later ---- */
::method recheck
  use strict arg text, now
  numeric digits 20
  out = .directory~new
  rows = .array~new
  seen = .false
  do line over text~makeArray("0a"x)
    line = line~strip
    if line~left(16) == "As of (Cornerman" then seen = .true
    if line~left(2) \== "[V" then iterate
    parse var line "[V" n "]" cat "," rest
    if \datatype(n, "W") then iterate
    r = .directory~new
    r["claim"] = "V" || n
    r["category"] = cat~strip
    parse var rest . ", shelf life" days . ":" .
    if \datatype(days, "W") then days = self~shelfOf(cat~strip)
    r["shelfDays"] = days
    if rest~strip~left(7) == "source " then do
      d = rest~strip~word(2)
      if .ShFresh~isDate(d) then do
        age = (now~fullDate - .DateTime~fromIsoDate(d || "T00:00:00.000000")~fullDate) % (86400 * 1000000)
        r["ageDays"] = age
        if age > days then r["state"] = "EXPIRED"
        else r["state"] = "CURRENT"
      end
      else do; r["ageDays"] = ""; r["state"] = "UNSOURCED"; end
    end
    else do; r["ageDays"] = ""; r["state"] = "UNSOURCED"; end
    rows~append(r)
  end
  out["claims"] = rows
  if \seen | rows~items = 0 then out["state"] = "NO_FOOTNOTE"
  else out["state"] = "CHECKED"
  return out

/* ---- detection ---- */
::method sentences class
  use strict arg text
  t = text~changeStr("0d"x, " ")~changeStr("0a"x, " . ")
  out = .array~new
  cur = ""
  do i = 1 to t~length
    ch = t~substr(i, 1)
    cur = cur || ch
    if pos(ch, ".!?") > 0 & (i = t~length | t~substr(i + 1, 1) == " ") then do
      /* a full stop inside a number (43.97) is not the end; "e.g." is rare enough to ignore */
      if ch == "." & i > 1 & i < t~length then if datatype(t~substr(i - 1, 1), "W") & datatype(t~substr(i + 1, 1), "W") then iterate
      if cur~strip~length > 1 then out~append(cur~strip)
      cur = ""
    end
  end
  if cur~strip~length > 1 then out~append(cur~strip)
  return out

::method categoryOf
  use strict arg sentence
  /* dev20 (OF08): keywords match at a word start only; "." is a space here
     too, so a keyword at the end of the sentence matches.  hasNum and the
     currencies read the sentence itself, so 43.97 keeps its point.       */
  s = " " || sentence~lower~translate(" ", ",.;:()[]""'`!?") || " "
  hasNum = sentence~verify("0123456789", "M") > 0
  cur = .ShFresh~currencies(sentence)
  if s~pos(" exchange rate") > 0 then return "FX"
  if cur >= 2 & hasNum then return "FX"
  /* dev20 (OF04): "the pound is trading at about 43.97 THB" names one currency by code and the other by a word */
  if cur >= 1 & hasNum & .ShFresh~anyOf(s, " trading at | trades at | is trading ") then return "FX"
  if hasNum & (s~pos("%") > 0 | s~pos(" per cent") > 0 | s~pos(" percent") > 0) then
    if .ShFresh~anyOf(s, " interest | interest rate| base rate| inflation| mortgage| bond yield| gilt yield| dividend yield| yield on | yield of | apr | savings rate| bank rate| cpi | rpi ") then return "RATE"
  if hasNum & .ShFresh~anyOf(s, " tax | taxes | taxed | tax-free | tax band| tax threshold| vat | vat threshold| allowance| national insurance| stamp duty| duty | minimum wage| council tax| corporation tax") then return "TAX"
  if .ShFresh~anyOf(s, " visa|visa-free|visa-exempt|immigration|entry requirement|residence permit|work permit|border rule|electronic travel authori") then return "VISA"
  if .ShFresh~anyOf(s, "prime minister|president|chancellor| ceo |chief executive|first minister|secretary of state|governor|mayor|leader of") then
    if .ShFresh~anyOf(s, " is | currently | now | current |serving") then return "OFFICE"
  if .ShFresh~anyOf(s, "latest version|current version|latest release|newest version|current release") then return "VERSION"
  if cur >= 1 & hasNum then return "PRICE"
  if hasNum & .ShFresh~anyOf(s, " currently | latest | right now | at the moment | as of now | nowadays | this year | this month | today ") then return "CURRENT"
  return ""

::method currencies class
  /* how many distinct currencies a sentence names: symbols and ISO codes */
  use strict arg sentence
  n = 0
  do sym over .array~of("C2A3"x, "$", "E282AC"x, "C2A5"x, "E282B9"x)    /* pound, dollar, euro, yen, rupee */
    if sentence~pos(sym) > 0 then n += 1
  end
  w = " " || sentence~upper~translate(" ", ",.;:()[]""'`!?/0123456789") || " "
  do code over .array~of("GBP", "USD", "EUR", "JPY", "THB", "AUD", "CAD", "CHF", "CNY", "INR", "NZD", "SGD", "HKD", "SEK", "NOK", "DKK", "PLN", "ZAR", "AED", "BAHT", "POUNDS", "DOLLARS", "EUROS", "YEN")
    if w~pos(" " || code || " ") > 0 then n += 1
  end
  return n

::method anyOf class
  use strict arg s, alternatives
  do a over alternatives~makeArray("|")
    if a <> "" then if s~pos(a) > 0 then return .true
  end
  return .false

::method sourceFor
  /* FR04: a fact named in the sentence as [slot], or one holding a number the sentence holds */
  use strict arg sentence, facts
  if facts == .nil then return .nil
  live = .array~new
  do f over facts~allItems
    st = f["STATUS"]; if st == .nil then st = ""
    if st~lower == "withdrawn" then iterate
    live~append(f)
  end
  do f over live
    if sentence~pos("[" || f["SLOT"] || "]") > 0 then return f
  end
  nums = .ShFresh~numbers(sentence)
  if nums~items = 0 then return .nil
  do f over live
    do v over .ShFresh~numbers(f["OBJECT"] f["TEXT"])
      do m over nums
        if m == v then return f
      end
    end
  end
  return .nil

::method numbers class
  /* the numbers in a text, normalised (43.970 -> 43.97) */
  use strict arg text
  numeric digits 30
  out = .array~new
  t = text~translate(" ", ",") || " "
  i = 1
  do while i <= t~length
    p = t~verify("0123456789", "M", i)
    if p = 0 then leave
    e = t~verify("0123456789.", "N", p)
    if e = 0 then e = t~length + 1
    tok = t~substr(p, e - p)~strip("T", ".")
    /* three characters or more, and not a year: "30 days" or "2026" must not tie a sentence to an unrelated fact */
    if datatype(tok, "N") & tok~length >= 3 then do
      isYear = datatype(tok, "W") & tok >= 1900 & tok <= 2100
      if \isYear then out~append(tok + 0)
    end
    i = e
  end
  return out

::method cut class
  /* at most n characters, never padded */
  use strict arg text, n
  if text~length <= n then return text
  return text~left(n)

::method isDate class
  use strict arg d
  if d~length \= 10 then return .false
  return datatype(d~left(4), "W") & d~substr(5, 1) == "-" & datatype(d~substr(6, 2), "W") & d~substr(8, 1) == "-" & datatype(d~right(2), "W")

::routine plural
  use arg n
  if n = 1 then return ""
  return "s"
