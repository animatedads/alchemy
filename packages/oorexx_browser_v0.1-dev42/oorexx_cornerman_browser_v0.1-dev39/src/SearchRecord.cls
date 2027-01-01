/* SearchRecord.cls - does a search hold the model's own guess?
   Wanted by Tom Dyer (26 Dec 2026, 16:52), after Dan Shapiro's report on "search
   smuggling": a model guesses a figure, puts it into its search, and then cites a real
   page that repeats it. Proposal: Claude (Opus 5.6), Cornerman chat, REQ-00015677.
   Code: Claude (Opus 5.6), 26 Dec 2026, lane cornerman-browser.

   It keeps, in order, the words that the model searched with, and which figures stood in
   what the model had been given until then. No page text is kept, only its figures. A
   figure of a search that stood nowhere before was brought in by the model, or by the
   person's question: the browser does not know the question, whoever knows it takes the
   question's figures away with SearchFigures~of.
   It is a flag and never a block. Figures written as words ("forty") are not seen.  */
::class SearchRecord public
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-28"
::constant MOST 200                    /* searches that are kept, the first ones */
::constant MOSTFIGURES 50000           /* figures of pages that are kept */

::method init
  expose searches seen brought links ended left
  searches = .array~new
  seen = .stringTable~new
  brought = .stringTable~new
  links = .stringTable~new
  ended = 0
  left = 0

/* the browser was closed: what was recorded can still be read, until new work begins */
::method finish
  expose ended
  ended = 1

::method search
  /* kind ADDRESS, FIELD or LOOK; where: a host, or a fetch id */
  expose searches seen brought ended left
  use strict arg kind, words, where
  if ended then self~init
  words = words~strip
  if words == "" then return
  own = .array~new
  do f over .SearchFigures~of(words)
    if f["kind"] == "year" then iterate             /* this year in a search is no guess */
    again = brought~hasIndex(f["key"])
    /* a page that repeats the search does not make the figure a found one */
    if \again then if .SearchFigures~stands(f, seen) then iterate
    d = .directory~new
    d["text"] = f["text"]
    d["key"] = f["key"]
    d["again"] = .JsonFlag~of(again)
    own~append(d)
    brought[f["key"]] = 1
  end
  if searches~items >= self~MOST then do
    left = left + 1
    return
  end
  s = .directory~new
  s["n"] = .JsonText~number(searches~items + 1)
  s["kind"] = kind
  s["words"] = .SearchRecord~cut(words, 500)
  s["where"] = where
  s["own"] = own
  searches~append(s)

::method given
  /* what the model is given now */
  expose seen links ended
  use strict arg answer
  if ended then return
  text = .MutableBuffer~new
  if answer~hasIndex("page") then text~append(answer["page"]["title"], "0a"x)
  if answer~hasIndex("screen") then do line over answer["screen"]~makeArray("0a"x)
    text~append(line~substr(line~pos(": ") + 1), "0a"x)          /* without our line number */
  end
  if answer~hasIndex("elements") then do e over answer["elements"]
    text~append(e["label"], "0a"x)
    if e~hasIndex("to") then if links~items < 20000 then links[e["to"]] = 1
  end
  do f over .SearchFigures~of(text~string)
    if seen~items >= self~MOSTFIGURES then leave
    .SearchFigures~put(f, seen)
  end

/* an address that a page gave is not the model's words */
::method wasGiven
  expose links ended
  use strict arg address
  return \ended & links~hasIndex(address)

::method report
  expose searches ended left
  d = .directory~new
  d["ok"] = .JsonFlag~true
  d["code"] = "OK"
  with = 0
  do s over searches
    if s["own"]~items > 0 then with = with + 1
  end
  d["searches"] = searches
  d["total"] = .JsonText~number(searches~items)
  d["with_own"] = .JsonText~number(with)
  d["not_kept"] = .JsonText~number(left)
  d["closed"] = .JsonFlag~of(ended)
  d["detail"] = with "of" searches~items "searches held a figure that no page had shown before. A figure from the person's question counts too: the browser does not know the question"
  d["untrusted"] = .JsonFlag~true
  return d

::method cut class
  use strict arg text, most
  if text~length <= most then return text
  text = text~left(most)
  do while text \== ""                                /* no half character at the end */
    c = text~right(1)
    if c < "80"x then leave
    text = text~left(text~length - 1)
    if c >= "c0"x then leave
  end
  return text || "..."

/* the words that an address searches with, "" when it has none */
::method wordsOf class
  use strict arg address
  parse var address "?" query "#"
  out = ""
  do pair over query~makeArray("&")
    parse var pair name "=" value
    text = .CleanText~clean(.CleanText~decode(value))~strip
    if text == "" then iterate
    if wordpos(name~lower, "q query search s keywords keyword k p wd text term terms search_query searchterm searchtext as_q") = 0 then ,
      if text~words < 2 then iterate                  /* an id, not words */
    out = out text
  end
  return out~strip

/* The figures of a text. Each has key (the same figure written in another way has the
   same key), text (as it stands), kind: percent, amount, date, year or number, and
   value and step for the ones that can be compared as rounded.                      */
::class SearchFigures public
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-28"
::constant DIGITS "0123456789"
::constant MONTHS "january february march april may june july august september october november december"

::method of class
  use strict arg text
  numeric digits 30
  out = .array~new
  text = text~translate(" ", "090a0d"x)~changeStr("c2a0"x, " ")~changeStr("e280af"x, " ")~changeStr("e28092"x, "-")~changeStr("e28093"x, "-")~changeStr("e28091"x, "-")
  p = text~verify(self~DIGITS, "M")
  do while p > 0
    e = text~verify(self~DIGITS || ".,", , p)
    if e = 0 then e = text~length + 1
    raw = text~substr(p, e - p)~strip("T", ".")~strip("T", ",")~strip("T", ".")
    e = p + raw~length
    before = ""
    if p > 1 then before = text~substr(max(1, p - 4), p - max(1, p - 4))
    after = text~substr(e, min(24, max(0, text~length - e + 1)))
    f = self~one(raw, before, after, text, p, e)
    next = e
    if f~identityHash \== .nil~identityHash then do
      if f~hasIndex("end") then next = max(e, f["end"])
      out~append(f)
    end
    p = text~verify(self~DIGITS, "M", next)
  end
  return out

::method one class private
  use strict arg raw, before, after, text, p, e
  numeric digits 30
  /* B2, r14252 and x86: names */
  last = before~right(1)
  if last~datatype("M") | last == "_" then return .nil
  /* 2026-12-26 */
  if raw~length = 4 & raw~datatype("W") then do
    d = text~substr(p, min(10, text~length - p + 1))
    parse var d y "-" m "-" n
    if d~length = 10 & m~length = 2 & n~length = 2 & m~datatype("W") & n~datatype("W") then do
      if m >= 1 & m <= 12 & n >= 1 & n <= 31 then return self~date(y, m, n, d, p + 10)
    end
  end
  /* 26 December 2026, December 26, 2026, December 2026, 26 December */
  low = after~lower
  if raw~datatype("W") & raw~length <= 2 then do
    rest = low
    if wordpos(rest~left(2), "st nd rd th") > 0 then rest = rest~substr(3)
    if rest~left(1) == " " then do
      parse var rest w1 w2 .
      if w1 == "of" then parse var rest . w1 w2 .
      m = self~month(w1)
      if m > 0 & raw >= 1 & raw <= 31 then do
        y = w2~left(4)
        if y~verify(self~DIGITS) = 0 then do           /* "26 December 12 people": no year */
          stop = text~pos(y, e) + 4
          return self~date(y, m, raw, text~substr(p, stop - p), stop)
        end
        return self~date("", m, raw, raw w1, e)
      end
    end
    m = self~month(self~wordBefore(text, p))
    if m > 0 & raw >= 1 & raw <= 31 & last == " " then do
      rest = after~strip("L", ",")~strip("L")
      y = rest~left(4)
      if after~left(1) == "," | after~left(1) == " " then ,
        if y~verify(self~DIGITS) = 0 & \rest~substr(5, 1)~datatype("W") then do
          stop = text~pos(y, e) + 4
          return self~date(y, m, raw, self~monthName(m) text~substr(p, stop - p), stop)
        end
      return self~date("", m, raw, self~monthName(m) raw, e)
    end
  end
  if raw~length = 4 & raw~datatype("W") & raw >= 1500 & raw <= 2199 then do
    m = self~month(self~wordBefore(text, p))
    if m > 0 then return self~date(raw, m, "", self~monthName(m) raw, e)
  end
  /* 5.3.0 and 10.209.4.2 stay as they are */
  if raw~countStr(".") > 1 then return self~make("version", "V" || raw, raw)
  value = self~plain(raw)
  if value == "" then return self~make("number", "T" || raw, raw)
  decimals = 0
  if value~pos(".") > 0 then decimals = value~length - value~pos(".")
  kind = "number"
  scale = 1
  shown = raw
  word = low~strip("L")
  gap = low~length - word~length
  parse var word w1 .
  w1 = w1~translate(" ", ".,;:!?)]}/""'")~strip
  if w1~words > 1 then w1 = w1~word(1)
  attached = gap = 0
  select
    when word~left(1) == "%" & gap <= 1 then do
      kind = "percent"
      shown = raw || "%"
    end
    when w1 == "percent" | w1 == "pct" then kind = "percent"
    when word~left(8) == "per cent" then kind = "percent"
    when wordpos(w1, "thousand million billion trillion") > 0 then scale = word("1000 1000000 1000000000 1000000000000", wordpos(w1, "thousand million billion trillion"))
    when wordpos(w1, "m mn bn b tn k") > 0 & (attached | wordpos(w1, "bn mn tn") > 0) then scale = word("1000000 1000000 1000000000 1000000000 1000000000000 1000", wordpos(w1, "m mn bn b tn k"))
    otherwise nop
  end
  if scale > 1 then shown = raw || copies(" ", gap) || w1
  money = last == "$" | last == "a3"x & before~right(2) == "c2a3"x | before~right(3) == "e282ac"x
  if money then do
    kind = "amount"
    if last == "$" then shown = "$" || shown
    else if last == "a3"x then shown = "c2a3"x || shown
    else shown = "e282ac"x || shown
  end
  else if kind == "number" & wordpos(w1, "pounds dollars euros euro gbp usd eur pence cents") > 0 then kind = "amount"
  value = value * scale
  if value~pos(".") > 0 then value = value~strip("T", "0")~strip("T", ".")
  if kind == "number" & scale = 1 & raw~datatype("W") then do
    if raw~length = 4 & raw >= 1900 & raw <= 2099 then kind = "year"
    else if raw~length = 1 then return .nil          /* "3 best", "2 bedrooms": says nothing */
  end
  f = self~make(kind, self~letter(kind) || value, shown)
  f["value"] = value
  f["step"] = 0
  if scale > 1 then f["step"] = scale / (10 ** decimals)
  return f

::method letter class private
  use strict arg kind
  if kind == "percent" then return "P"
  if kind == "amount" then return "A"
  return "N"

::method make class private
  use strict arg kind, key, shown
  f = .directory~new
  f["kind"] = kind
  f["key"] = key
  f["text"] = shown
  return f

::method date class private
  use strict arg y, m, d, shown, stop
  if d \== "" then d = right(d % 1, 2, 0)
  f = self~make("date", "D" || y || "-" || right(m % 1, 2, 0) || "-" || d, shown~strip)
  f["end"] = stop
  return f

::method wordBefore class private
  use strict arg text, p
  back = text~substr(max(1, p - 14), p - max(1, p - 14))~strip("T")~strip("T", ",")
  if back == "" then return ""
  return back~word(back~words)~lower
::method month class private
  use strict arg word
  word = word~translate(" ", ".,;:)")~strip
  if word~words = 0 then return 0
  word = word~word(1)
  if word~length < 3 then return 0
  n = 0
  do m over self~MONTHS~makeArray(" ")
    n = n + 1
    if m == word then return n
    if word~length <= 4 then if m~left(3) == word~left(3) & (word~length = 3 | word == "sept") then return n
  end
  return 0
::method monthName class private
  use strict arg n
  m = self~MONTHS~word(n)
  return m~left(1)~upper || m~substr(2)

::method plain class private
  /* 1,234.5 and 1.234,5 and 3,5 -> a number; "" when it is none of them */
  use strict arg raw
  commas = raw~countStr(",")
  points = raw~countStr(".")
  if commas = 0 then return self~short(raw)
  if points = 1 then do
    if raw~pos(".") < raw~lastPos(",") then raw = raw~changeStr(".", "")~changeStr(",", ".")
    else raw = raw~changeStr(",", "")
    if \raw~datatype("N") then return ""
    return self~short(raw)
  end
  parts = raw~makeArray(",")
  groups = 1
  do i = 2 to parts~items
    if parts[i]~length \= 3 & \(i < parts~items & parts[i]~length = 2) then groups = 0      /* 12,34,567 too */
  end
  if groups then return self~short(raw~changeStr(",", ""))
  if commas = 1 then return self~short(raw~changeStr(",", "."))
  return ""
::method short class private
  use strict arg n
  n = n~strip("L", "0")
  if n == "" then return "0"
  if n~left(1) == "." then n = "0" || n
  return n

/* what a page has shown */
::method put class
  use strict arg f, seen
  seen[f["key"]] = 1
  if f["kind"] == "date" then do
    parse value f["key"]~substr(2) with y "-" m "-" d
    if y \== "" & d \== "" then do
      seen["D" || y || "-" || m || "-"] = 1
      seen["D" || "-" || m || "-" || d] = 1
    end
    return
  end
  if f~hasIndex("value") then seen["N" || f["value"]] = 1

::method stands class
  /* 1 when a page has shown this figure. A percentage needs a percentage, and a small
     amount an amount: the bare number 42 is on every page */
  use strict arg f, seen
  numeric digits 30
  if seen~hasIndex(f["key"]) then return 1
  if \f~hasIndex("value") then return 0
  value = f["value"]
  if f["kind"] == "percent" then return value~pos(".") > 0 & seen~hasIndex("N" || value)
  if f["kind"] == "amount" & value < 1000 then return value~pos(".") > 0 & seen~hasIndex("N" || value)
  if seen~hasIndex("N" || value) then return 1
  if f["step"] = 0 then return 0
  /* "1.2 million" after a page that said 1,234,567 */
  do k over seen~allIndexes
    if k~left(1) \== "N" then iterate
    if abs(k~substr(2) - value) * 2 <= f["step"] then return 1
  end
  return 0
::requires "CleanText.cls"
::requires "JsonText.cls"
