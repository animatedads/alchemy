/* ComputeReader.cls -- quantities in computing text: Kubernetes 100m, cron
 *  lines, version ranges, subnets, MB against MiB, a timeout with no unit.
 *
 *  Architecture: Tom Dyer (Question, Clarify, Response, Answer; one tool;
 *  target 5). Code: Claude (Opus 5.6), 2026-12-22. Lists: compute_words.src.
 *
 *  .ComputeReader~new~clarify(text [, responses]) -> Directory
 *    hang_on    CONFLICT, CLARIFY or ""; why, for a conflict
 *    clarify    Array of term, question, choices (key, text)
 *    clarified, caveats
 *    quantities Array of text, type, meaning, value: what each one says
 *  Terms: byte unit, memory unit, cpu unit, config dialect, cron days, cron
 *  dialect, package manager, timeout unit, varchar2.
 *  Responses that are not questions: after (YYYY-MM-DD HH:MM) gives the next
 *  run of each cron line.
 *  Nothing is run and nothing is looked up.
 */
/* every method here: addresses and sizes pass nine digits, and numeric digits
   set in one method does not reach the next */
::options digits 40

::class ComputeReader public
::constant module_version "0.23"
::constant module_lastChanged "2026-12-22"

::method init
  expose list
  list = .directory~new
  list~setMethod("UNKNOWN", "return ''")
  s = .stream~new(filespec("location", .context~package~name) || "compute_words.src")
  if s~open("read") \== "READY:" then raise syntax 93.900 array("compute_words.src cannot be read")
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    parse var line name "|" words
    list[name] = words
  end
  s~close

::method clarify
  expose out resp toks
  use strict arg text, responses = (.directory~new)
  resp = responses
  out = .directory~new
  out["clarify"] = .array~new; out["clarified"] = ""; out["caveats"] = .array~new
  out["quantities"] = .array~new; out["why"] = ""; out["hang_on"] = ""
  toks = self~cut(text)
  self~cron
  self~subnets
  self~versions
  self~sizes
  self~timeouts
  self~columns(text)
  if out["hang_on"] == "" & out["clarify"]~items > 0 then out["hang_on"] = "CLARIFY"
  return out

/* tokens: w as written without quotes and closing marks, l in lower case,
   used once something has read it */
::method cut private
  use strict arg text
  a = .array~new
  text = text~translate("  ", "0A0D"x)~changeStr("09"x, " ")
  do line over text~makeArray(" ")
    w = line~strip
    if w == "" then iterate
    do while w \== "" & pos(w~left(1), '"`''([{') > 0; w = w~substr(2); end
    ends = .false
    do while w \== "" & pos(w~right(1), '"`'';:!)]},') > 0; ends = .true; w = w~left(w~length - 1); end
    if w~right(1) == "." | (w~right(1) == "?" & w \== "?") then do; ends = .true; w = w~left(w~length - 1); end
    do while w \== "" & pos(w~right(1), '"`'')]}') > 0; w = w~left(w~length - 1); end
    if w == "" then iterate
    d = .directory~new; d["w"] = w; d["l"] = w~lower; d["ends"] = ends; d["used"] = .false; d["raw"] = line
    a~append(d)
  end
  return a

::method has private
  expose toks list
  use strict arg name
  do t over toks
    if wordpos(t["l"], list[name]) > 0 then return .true
    l = t["l"]
    if l~right(2) == "'s" then if wordpos(l~left(l~length - 2), list[name]) > 0 then return .true
  end
  return .false

::method note private
  expose out
  use strict arg s
  if out["clarified"]~pos(s) = 0 then out["clarified"] = (out["clarified"] s)~strip

::method warn private
  expose out
  use strict arg s
  if \out["caveats"]~hasItem(s) then out["caveats"]~append(s)

::method conflict private
  expose out
  use strict arg s
  if out["hang_on"] == "CONFLICT" then return
  out["hang_on"] = "CONFLICT"; out["why"] = s

::method tell private
  expose out
  use strict arg text, type, meaning, value = ""
  d = .directory~new; d["text"] = text; d["type"] = type; d["meaning"] = meaning; d["value"] = value~string
  out["quantities"]~append(d)

/* the response to a term when it is one of the choices; "" asks it */
::method settle private
  expose out resp
  use strict arg term, question, pairs
  keys = ""
  do p over pairs; keys = keys p~makeArray("=")[1]; end
  if resp~hasIndex(term) then do
    r = resp[term]~string~strip~lower
    if wordpos(r, keys) > 0 then do; self~note(term "=" r || ";"); return r; end
  end
  do q over out["clarify"]; if q["term"] == term then return ""; end
  n = .directory~new
  n["term"] = term; n["question"] = question; n["choices"] = .array~new
  do p over pairs
    parse var p key "=" said
    c = .directory~new; c["key"] = key; c["text"] = said; n["choices"]~append(c)
  end
  out["clarify"]~append(n)
  return ""

/* ---- cron ------------------------------------------------------------- */

::method cron private
  expose toks
  macros = .directory~new
  macros["@yearly"] = "0 0 1 1 *"; macros["@annually"] = "0 0 1 1 *"; macros["@monthly"] = "0 0 1 * *"
  macros["@weekly"] = "0 0 * * 0"; macros["@daily"] = "0 0 * * *"; macros["@midnight"] = "0 0 * * *"; macros["@hourly"] = "0 * * * *"
  i = 1
  do while i <= toks~items
    if macros~hasIndex(toks[i]["l"]) then do
      toks[i]["used"] = .true
      self~cronLine(toks[i]["w"], macros[toks[i]["l"]]~makeArray(" "), "unix")
      i = i + 1; iterate
    end
    j = i; star = .false
    do while j <= toks~items & j < i + 7
      w = toks[j]["w"]; pre = .false
      if j = i & w~left(5)~lower == "cron(" then do; w = w~substr(6); toks[j]["w"] = w; toks[j]["aws"] = .true; end
      if \self~cronField(w) then leave
      if pos("*", w) > 0 | w == "?" then star = .true
      j = j + 1
      if toks[j - 1]["ends"] then leave
    end
    n = j - i
    if n >= 5 & star then if self~product(i, j - 1) then do; i = j; iterate; end
    if n >= 5 & star then do
      f = .array~new; said = ""
      do k = i to j - 1; f~append(toks[k]["w"]); said = said toks[k]["w"]; toks[k]["used"] = .true; end
      dialect = "unix"
      if n > 5 then do
        q = pos("?", said) > 0
        select
          when toks[i]~hasIndex("aws") | self~has("aws_cron") then dialect = "aws"
          when self~has("quartz") | n = 7 then dialect = "quartz"
          when self~has("spring") then dialect = "spring"
          /* a year can only stand last, and only AWS has six fields with one */
          when f[6]~datatype("W") & f[6]~length = 4 then dialect = "aws"
          otherwise do
            dialect = self~settle("cron dialect", "Six fields in the cron line" said~strip || ": which scheduler reads it?", .array~of("quartz=Quartz: seconds first, Sunday is 1", "spring=Spring or node-cron: seconds first, Sunday is 0 or 7", "aws=AWS EventBridge: minutes first, year last, Sunday is 1"))
            if dialect == "" then do; i = j; iterate; end
          end
        end
      end
      self~cronLine(said~strip, f, dialect)
      i = j; iterate
    end
    i = i + 1
  end

/* 5 * 3 * 2 is a sum to be worked out, unless the text speaks of cron */
::method product private
  expose toks
  use strict arg a, b
  if (b - a) // 2 \= 0 then return .false
  do k = a to b
    if (k - a) // 2 = 0 then do; if \toks[k]["w"]~datatype("W") then return .false; end
    else if toks[k]["w"] \== "*" then return .false
  end
  return \self~has("cron_words")

::method cronField private
  use strict arg w
  if w == "*" | w == "?" then return .true
  if pos(w~left(1), "/,-") > 0 | pos(w~right(1), "/,-") > 0 then return .false
  if w~verify("0123456789*/,-LW#ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz") > 0 then return .false
  if w~datatype("W") & w~length <= 4 & pos(w~left(1), "+-") = 0 then return .true
  names = "sun mon tue wed thu fri sat jan feb mar apr may jun jul aug sep oct nov dec l lw"
  do p over w~lower~translate("    ", ",-/#")~space(1)~makeArray(" ")
    if p~strip("B", "*") == "" then iterate
    if p~datatype("W") then iterate
    if p~right(1) == "l" | p~right(1) == "w" then if p~left(p~length - 1)~datatype("W") then iterate
    if wordpos(p, names) = 0 then return .false
  end
  return .true

/* one line, its fields named by the dialect */
::method cronLine private
  expose resp
  use strict arg said, f, dialect
  sec = "0"; year = "*"
  select
    when dialect == "unix" then do; mi = f[1]; ho = f[2]; dm = f[3]; mo = f[4]; dw = f[5]; end
    when dialect == "aws" then do; mi = f[1]; ho = f[2]; dm = f[3]; mo = f[4]; dw = f[5]; year = f[6]; end
    otherwise do; sec = f[1]; mi = f[2]; ho = f[3]; dm = f[4]; mo = f[5]; dw = f[6]; if f~items = 7 then year = f[7]; end
  end
  sundayOne = (dialect == "quartz" | dialect == "aws")
  special = pos("L", dm || dw) > 0 | pos("W", dm) > 0 | pos("#", dw) > 0
  sets = .array~new; bad = ""
  sets~append(self~cronSet(sec, 0, 59, "")); sets~append(self~cronSet(mi, 0, 59, "")); sets~append(self~cronSet(ho, 0, 23, ""))
  if special then do; sets~append("*"); sets~append(self~cronSet(mo, 1, 12, "m")); sets~append("*"); end
  else do
    sets~append(self~cronSet(dm, 1, 31, "")); sets~append(self~cronSet(mo, 1, 12, "m"))
    if sundayOne then d = self~cronSet(dw, 1, 7, "D"); else d = self~cronSet(dw, 0, 7, "d")
    /* to 0 Sunday to 6 Saturday */
    x = ""
    if d \== "?" then do n over d~makeArray(" ")
      if sundayOne then n = n - 1
      n = n // 7
      if wordpos(n, x) = 0 then x = x n
    end
    else x = "?"
    sets~append(x~strip)
  end
  names = "second minute hour day-of-month month day-of-week"
  do k = 1 to 6
    if sets[k] == "?" then do
      self~conflict("the cron line '" || said || "' has its" names~word(k) "outside its range")
      self~tell(said, "cron", "not a valid line:" names~word(k) "outside its range")
      return
    end
  end
  domFree = (dm~left(1) == "*" | dm == "?"); dowFree = (dw~left(1) == "*" | dw == "?")
  rule = "and"
  if \domFree & \dowFree then do
    if sundayOne then do
      self~conflict("the cron line '" || said || "' names both a day of the month and a day of the week;" dialect "wants ? in one of them")
      return
    end
    if dialect == "unix" then do
      dayWords = self~dayWords(sets[4], sets[6])
      r = self~settle("cron days", "Is '" || said || "' meant to run on" dayWords[1] "or on" dayWords[2] || ", or only when both hold?", .array~of("either=on either: this is what cron does with the line as written", "both=only when both hold: cron cannot say that, so the job must check the other day itself"))
      if r == "" then return
      rule = "or"
      if r == "both" then do; self~warn("'" || said || "' as written runs when either day matches; to run only when both do, test one of them in the job"); rule = "and"; end
    end
  end
  /* a day that no chosen month has */
  if \special & rule == "and" & \domFree then do
    lens = "31 29 31 30 31 30 31 31 30 31 30 31"; ok = .false
    do m over sets[5]~makeArray(" "); do n over sets[4]~makeArray(" "); if n <= lens~word(m) then ok = .true; end; end
    if \ok then do
      self~conflict("the cron line '" || said || "' never runs: no such day in the month")
      self~tell(said, "cron", "never runs: no such day in the month")
      return
    end
  end
  do pair over .array~of("minute" mi 60, "hour" ho 24)
    parse var pair unit fld whole
    if fld~pos("*/") = 1 then do
      parse var fld "*/" n
      if n~datatype("W") then if n > 0 then if whole // n \= 0 then self~warn("'" || said || "':" fld "in the" unit "field is not every" n unit || "s; the count starts again each" word("hour day", (unit == "hour") + 1))
    end
  end
  if dm~pos("*/") = 1 then self~warn("'" || said || "':" dm "in the day-of-month field starts again on the 1st of each month")
  if self~has("utc_cron") then self~note("cron zone = UTC (GitHub Actions);")
  else if dialect == "aws" then self~note("cron zone = UTC (EventBridge rules);")
  else self~warn("a cron line runs in the scheduler's own time zone, which the text does not give")
  meaning = self~cronWords(sets, dm, dw, rule, special)
  value = ""
  if resp~hasIndex("after") then do
    if special | year \== "*" then self~warn("the next run of '" || said || "' is not worked out: it uses L, W, # or a year")
    else do
      value = self~cronNext(sets, dm, dw, rule, resp["after"]~string~strip)
      if value \== "" then meaning = meaning || "; next after" resp["after"]~strip || ":" value
    end
  end
  self~tell(said, "cron", meaning, value)

/* a field as the numbers it holds, in order; "?" when it cannot be */
::method cronSet private
  use strict arg fld, lo, hi, kind
  mon = "jan feb mar apr may jun jul aug sep oct nov dec"; day = "sun mon tue wed thu fri sat"
  if fld == "?" | fld == "*" then fld = "*"
  got. = 0
  do part over fld~lower~makeArray(",")
    if part == "" then return "?"
    parse var part r "/" step
    if part~pos("/") = 0 then step = 1
    if \step~datatype("W") then return "?"
    if step < 1 then return "?"
    if r == "*" then do; a = lo; b = hi; if kind == "d" then b = 6; end
    else do
      parse var r a "-" b
      a = num(a); b2 = b
      if b == "" then do; b = a; if part~pos("/") > 0 then do; b = hi; if kind == "d" then b = 6; end; end
      else b = num(b)
      if a == "?" | b == "?" then return "?"
      /* fri-sun with Sunday as 0 */
      if kind == "d" & b = 0 & a > 0 & b2 \== "" then b = 7
    end
    if a < lo | b > hi | a > b then return "?"
    do n = a to b by step; got.n = 1; end
  end
  x = ""
  do n = lo to hi; if got.n then x = x n; end
  return x~strip
num: procedure expose kind mon day
  parse arg v
  if v~datatype("W") then return v + 0
  if kind == "m" & wordpos(v, mon) > 0 then return wordpos(v, mon)
  if kind == "d" & wordpos(v, day) > 0 then return wordpos(v, day) - 1
  if kind == "D" & wordpos(v, day) > 0 then return wordpos(v, day)
  return "?"

::method dayWords private
  use strict arg doms, dows
  names = "Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
  a = "day" doms~changeStr(" ", ", ") "of the month"
  b = ""
  do n over dows~makeArray(" "); b = b || ", " || names~word(n + 1); end
  return .array~of(a, b~substr(3))

::method cronWords private
  use strict arg sets, dm, dw, rule, special
  mi = sets[2]; ho = sets[3]
  select
    when mi~words = 60 & ho~words = 24 then t = "every minute"
    when mi~words = 60 then t = "every minute in the hours" ho~changeStr(" ", ", ")
    when ho~words = 24 then t = "at minute" mi~changeStr(" ", ", ") "of every hour"
    when mi~words * ho~words <= 12 then do
      t = ""
      do h over ho~makeArray(" "); do m over mi~makeArray(" "); t = t || ", " || h~right(2, 0) || ":" || m~right(2, 0); end; end
      t = "at" t~substr(3)
    end
    otherwise t = "at minutes" mi~changeStr(" ", ", ") "of the hours" ho~changeStr(" ", ", ")
  end
  if sets[1] \== "0" then t = t || ", at seconds" sets[1]~changeStr(" ", ", ")
  if special then return t || ", on the days written" dm dw
  w = self~dayWords(sets[4], sets[6])
  freeM = sets[4]~words = 31; freeW = sets[6]~words = 7
  link = " or on "; if rule == "and" then link = ", only when that is a "
  select
    when freeM & freeW then t = t || ", every day"
    when freeW then t = t || ", on" w[1]
    when freeM then t = t || ", on" w[2]
    otherwise t = t || ", on" w[1] || link || w[2]
  end
  if sets[5]~words < 12 then do
    mon = "January February March April May June July August September October November December"; x = ""
    do m over sets[5]~makeArray(" "); x = x || ", " || mon~word(m); end
    t = t || ", in" x~substr(3)
  end
  return t

/* the first run strictly after a minute, or "" */
::method cronNext private
  use strict arg sets, dm, dw, rule, after
  parse var after d t
  if t == "" then t = "00:00"
  parse var t h ":" m ":" .
  signal on syntax name bad
  parse var d yy "-" mm0 "-" dd
  if h < 0 | h > 23 | m < 0 | m > 59 then signal bad
  day = .DateTime~new(yy, mm0, dd); now = h * 60 + m
  do k = 0 to 366 * 8 + 3
    x = day~addDays(k)
    if wordpos(x~month, sets[5]) = 0 then iterate
    inM = wordpos(x~day, sets[4]) > 0; inW = wordpos(x~weekDay // 7, sets[6]) > 0
    if rule == "or" then ok = inM | inW; else ok = inM & inW
    if \ok then iterate
    do hh over sets[3]~makeArray(" "); do mm over sets[2]~makeArray(" ")
      if k = 0 & hh * 60 + mm <= now then iterate
      return x~isoDate~left(10) hh~right(2, 0) || ":" || mm~right(2, 0)
    end; end
  end
  return ""
bad:
  self~warn("after is not a date and time (YYYY-MM-DD HH:MM):" after)
  return ""

/* ---- subnets ---------------------------------------------------------- */

::method ip private
  use strict arg w
  p = w~makeArray(".")
  if p~items \= 4 then return ""
  n = 0; over = .false
  do x over p
    if \x~datatype("W") | x~length > 3 | x == "" then return ""
    if pos(x~left(1), "+-") > 0 then return ""
    if x > 255 then over = .true
    n = n * 256 + x
  end
  if over then return "?"
  return n

::method dotted private
  use strict arg n
  return n % 16777216 || "." || n % 65536 // 256 || "." || n % 256 // 256 || "." || n // 256

::method subnets private
  expose toks
  nets = .array~new; ips = .array~new
  do t over toks
    if t["used"] then iterate
    parse value t["w"] with a "/" len
    n = self~ip(a)
    if n == "" then iterate
    t["used"] = .true
    if len == "" then do
      if t["w"]~pos("/") > 0 then iterate
      /* 1.2.3.400 may be a version; it is an address only beside a subnet */
      if n \== "?" then ips~append(.array~of(t["w"], n))
      iterate
    end
    if \len~datatype("W") then iterate
    if n == "?" | len > 32 | len < 0 then do; self~conflict(t["w"] "is not a subnet: each part is 0 to 255 and the length 0 to 32"); iterate; end
    size = 2 ** (32 - len); base = n - n // size
    first = self~dotted(base); last = self~dotted(base + size - 1)
    if base \= n then self~warn(t["w"] "is an address inside" first || "/" || len || ", not the name of a network; many tools refuse it")
    usable = size - 2
    if len = 31 then usable = 2
    if len = 32 then usable = 1
    kept = "2 kept for the network and broadcast addresses"
    if len >= 31 then kept = "none kept"
    if len < 31 then do
      cloud = ""
      if self~has("aws") then do
        cloud = "AWS 5"
        if len > 28 | len < 16 then self~warn("AWS subnets are /16 to /28;" t["w"] "is refused")
      end
      if self~has("azure") then cloud = "Azure 5"
      if self~has("gcp") & cloud == "" then cloud = "Google Cloud 4"
      if cloud \== "" then do; usable = max(0, size - cloud~word(cloud~words)); kept = cloud~word(cloud~words) "kept by" cloud~subword(1, cloud~words - 1); end
    end
    self~tell(t["w"], "subnet", first "to" last || "," size "addresses," usable "usable (" || kept || ")", usable)
    nets~append(.array~of(t["w"], base, base + size - 1))
  end
  do a over ips; do s over nets
    if a[2] >= s[2] & a[2] <= s[3] then self~tell(a[1], "address", "inside" s[1], "inside")
    else self~tell(a[1], "address", "outside" s[1], "outside")
  end; end
  do i = 1 to nets~items - 1; do j = i + 1 to nets~items
    a = nets[i]; b = nets[j]
    if a[2] <= b[3] & b[2] <= a[3] then self~tell(a[1] "and" b[1], "subnets", "overlap", "overlap")
    else self~tell(a[1] "and" b[1], "subnets", "do not overlap", "apart")
  end; end

/* ---- versions ---------------------------------------------------------- */

/* the parts of 1.2.3, or .nil; x, X and * end the list and set wild */
::method parts private
  use strict arg v
  if v~left(1)~lower == "v" then v = v~substr(2)
  if v == "" then return .nil
  p = v~makeArray("."); a = .array~new; wild = .false
  if p~items > 4 then return .nil
  do x over p
    if x~lower == "x" | x == "*" then do; wild = .true; iterate; end
    if wild then return .nil
    if \x~datatype("W") | x~length > 9 | pos(x~left(1), "+-") > 0 then return .nil
    a~append(x + 0)
  end
  if a~items = 0 then return .nil
  d = .directory~new; d["n"] = a; d["wild"] = wild
  return d

::method versions private
  expose toks
  tool = ""
  do n over "composer poetry cargo ruby npm pip"~makeArray(" "); if self~has(n) then tool = tool n; end
  context = tool \== "" | self~has("version")
  ranges = .array~new; plain = .array~new
  do i = 1 to toks~items
    t = toks[i]; if t["used"] then iterate
    w = t["w"]
    /* name@^1.2.3 and name~=1.4 and "name": "^1.2.3" */
    if w~pos("@") > 1 then parse var w . "@" w
    if w~pos("~=") > 1 then w = w~substr(w~pos("~="))
    op = ""
    do o over .array~of("~>", "~=", "^", "~"); if w~left(o~length) == o then do; op = o; leave; end; end
    v = w~substr(op~length + 1)
    said = w
    if op \== "" & v == "" then do
      if i = toks~items then iterate
      v = toks[i + 1]["w"]; said = op v
      if self~parts(v) \== .nil then toks[i + 1]["used"] = .true
    end
    p = self~parts(v)
    if p == .nil then iterate
    n = p["n"]
    if op == "" & \p["wild"] then do
      if n~items >= 2 then if context | n~items = 3 then plain~append(.array~of(w, n))
      iterate
    end
    /* "~200 people", "~1.5 km" and "x.5" are not versions */
    if \context & n~items < 3 then iterate
    if op == "" & n~items < 1 then iterate
    t["used"] = .true
    if p["wild"] & op \== "" & op \== "^" & op \== "~" then iterate
    top = .array~new; do x over n; top~append(x); end
    k = 0
    select
      when op == "^" then do
        do j = 1 to n~items; if n[j] > 0 then do; k = j; leave; end; end
        if k = 0 then k = n~items
      end
      when op == "" then k = n~items
      when op == "~=" then do
        if n~items = 1 then do; self~conflict(said "is not a valid Python version specifier: ~= needs at least two parts"); iterate; end
        k = n~items - 1
      end
      when op == "~>" then k = max(1, n~items - 1)
      otherwise do
        k = min(2, n~items)
        if n~items = 2 then do
          who = ""
          if wordpos("composer", tool) > 0 then who = "composer"
          else if tool \== "" then who = "npm"
          if who == "" then do
            who = self~settle("package manager", "Which tool reads" said || "? They differ.", .array~of("npm=npm, yarn, pnpm, Cargo or Poetry:" n[1] || "." || n[2] "up to, not including," n[1] || "." || n[2] + 1, "composer=Composer:" n[1] || "." || n[2] "up to, not including," n[1] + 1 || ".0"))
            if who == "" then iterate
          end
          if who == "composer" then k = 1
        end
      end
    end
    low = self~full(n)
    top = .array~new; do j = 1 to k; top~append(n[j]); end; top[k] = top[k] + 1
    high = self~full(top)
    self~tell(said, "version range", ">=" || low "<" || high, ">=" || low "<" || high)
    ranges~append(.array~of(said, n, top))
  end
  do v over plain
    do r over ranges
      where = "outside"; if self~order(v[2], r[2]) >= 0 & self~order(v[2], r[3]) < 0 then where = "inside"
      self~tell(v[1], "version", where r[1], where)
    end
  end
  if ranges~items = 0 & plain~items = 2 & self~has("version") then do
    a = plain[1]; b = plain[2]; c = self~order(a[2], b[2])
    if c > 0 then self~tell(a[1] "and" b[1], "versions", a[1] "is newer than" b[1], a[1])
    if c < 0 then self~tell(a[1] "and" b[1], "versions", b[1] "is newer than" a[1], b[1])
    if c = 0 then self~tell(a[1] "and" b[1], "versions", "the same version", "same")
  end
  if wordpos("cargo", tool) > 0 & plain~items > 0 & ranges~items = 0 then self~warn("in Cargo.toml a bare version such as" plain[1][1] "means ^" || plain[1][1] || ", not that version alone")

::method full private
  use strict arg n
  s = ""
  do j = 1 to max(3, n~items)
    x = 0; if j <= n~items then x = n[j]
    s = s || "." || x
  end
  return s~substr(2)

::method order private
  use strict arg a, b
  do j = 1 to max(a~items, b~items)
    x = 0; if j <= a~items then x = a[j]
    y = 0; if j <= b~items then y = b[j]
    if x > y then return 1
    if x < y then return -1
  end
  return 0

/* ---- sizes ------------------------------------------------------------- */

/* number and suffix of "512Mi", "1.5GB", "100m"; .nil otherwise */
::method sized private
  use strict arg w
  k = w~verify("0123456789.") ; if k < 2 then return .nil
  num = w~left(k - 1); suf = w~substr(k)
  if \num~datatype("N") | suf~length > 5 | \suf~datatype("M") then return .nil
  return .array~of(num, suf)

::method power private
  use strict arg letter, base
  p = pos(letter~upper, "KMGTPE")
  if p = 0 then return ""
  return base ** p

/* is the exact number of bytes what the text wants? */
::method asksBytes private
  expose toks list
  if self~has("convert") then return .true
  do i = 1 to toks~items - 1
    a = toks[i]["l"]; b = toks[i + 1]["l"]
    /* "how many MB in 4 GB", but not "how many GB over" */
    if a == "how" & b == "many" & i + 2 <= toks~items then do
      c = toks[i + 2]["l"]
      if c == "bytes" then return .true
      if wordpos(c, "kb mb gb tb kib mib gib tib") > 0 then do t over toks
        if wordpos(t["l"], "kb mb gb tb kib mib gib tib") > 0 & t["l"] \== c then return .true
      end
    end
    if (a == "in" | a == "to" | a == "into") & b == "bytes" then return .true
  end
  return .false

::method sizes private
  expose toks
  k8s = self~has("kubernetes"); docker = self~has("docker"); ask = self~asksBytes; both = .false
  do t over toks; if wordpos(t["l"]~right(3), "kib mib gib tib pib") > 0 then both = .true; end
  do i = 1 to toks~items
    t = toks[i]; if t["used"] then iterate
    w = t["w"]; said = w; key = ""
    if i > 1 then key = toks[i - 1]["l"]
    if key == "=" & i > 2 then key = toks[i - 2]["l"]
    eq = w~lastPos("="); if eq > 1 then do; key = w~left(eq - 1)~lower; w = w~substr(eq + 1)~strip("L", '"'); end
    if w~lower~left(4) == "-xmx" | w~lower~left(4) == "-xms" then do
      s = self~sized(w~substr(5)); if s == .nil then iterate
      f = self~power(s[2], 1024); if f \== "" & s[2]~length = 1 then self~tell(said, "size", self~plain(s[1] * f) "bytes (the JVM counts in 1024s)", self~plain(s[1] * f))
      iterate
    end
    s = self~sized(w)
    bare = ""
    if s == .nil then do
      if w~datatype("N") then do
        if i < toks~items & \t["ends"] then if wordpos(toks[i + 1]["w"], "KB kB MB GB TB PB KiB MiB GiB TiB PiB") > 0 then do; s = .array~of(w, toks[i + 1]["w"]); said = w toks[i + 1]["w"]; end
        if s == .nil then bare = w
      end
      if s == .nil & bare == "" then iterate
    end
    key = key~strip("L", "-")~strip("T", ":")
    glued = eq > 1; if i > 1 then if toks[i - 1]["raw"]~right(1) == ":" | toks[i - 1]["raw"]~right(1) == "=" | toks[i - 1]["w"]~left(1) == "-" then glued = .true
    if i < toks~items then if said~words = 2 then glued = .false
    if \glued then key = ""
    memory = wordpos(key, "memory mem mem_limit m memory-swap ephemeral-storage storage") > 0
    if key == "m" then memory = docker
    cpu = wordpos(key, "cpu cpus") > 0
    if bare \== "" then do
      if cpu & k8s & bare >= 100 then do
        r = self~settle("cpu unit", "Is cpu:" bare "meant as" bare "thousandths of a core, or" bare "whole cores?", .array~of("milli=" || bare || "m," self~plain(bare / 1000) "of a core", "cores=" || bare "whole cores, as it is written"))
        if r == "milli" then self~tell(said, "cpu", self~plain(bare / 1000) "cores; it must be written" bare || "m", self~plain(bare / 1000))
        if r == "cores" then self~tell(said, "cpu", bare "cores", bare)
      end
      iterate
    end
    n = s[1]; u = s[2]; l = u~left(1)
    select
      when u~length = 3 & u~right(2) == "iB" then do
        f = self~power(l, 1024); if f == "" then iterate
        self~tell(said, "size", self~plain(n * f) "bytes", self~plain(n * f))
      end
      when u~length = 2 & u~right(1) == "i" & (memory | k8s) then do
        f = self~power(l, 1024); if f == "" then iterate
        self~tell(said, "size", self~plain(n * f) "bytes", self~plain(n * f))
      end
      when u~length = 2 & u~right(1) == "B" & \memory then do
        f = self~power(l, 1000); if f == "" then iterate
        r = ""
        if both then do; r = "decimal"; self~note("byte unit = decimal (the text also uses" l || "iB);"); end
        else if ask then r = self~settle("byte unit", "Does" u "here count in 1000s or in 1024s?", .array~of("decimal=1" u "is" self~plain(f) "bytes, the SI meaning, as on disks and networks", "binary=1" u "is" self~plain(self~power(l, 1024)) "bytes, properly" l || "iB, as for memory and in Windows"))
        if r == "" then iterate
        if r == "binary" then f = self~power(l, 1024)
        self~tell(said, "size", self~plain(n * f) "bytes", self~plain(n * f))
      end
      when cpu & (k8s | u == "m") then do
        if u == "m" then self~tell(said, "cpu", self~plain(n / 1000) "cores", self~plain(n / 1000))
        else if u == "M" then do
          r = self~settle("cpu unit", "Is cpu:" w "meant as" n || "m? As written it is" n "million cores.", .array~of("milli=" || n || "m," self~plain(n / 1000) "of a core", "cores=" || n "million cores, as it is written"))
          if r == "milli" then self~tell(said, "cpu", self~plain(n / 1000) "cores; it must be written" n || "m", self~plain(n / 1000))
          if r == "cores" then self~tell(said, "cpu", self~plain(n * 1000000) "cores", self~plain(n * 1000000))
        end
      end
      when memory & u~length <= 2 then do
        where = ""
        if k8s & \docker then where = "kubernetes"
        if docker & \k8s then where = "compose"
        if where == "" then do
          where = self~settle("config dialect", "What reads" key || ":" w || "? Kubernetes and Docker count it differently.", .array~of("kubernetes=Kubernetes: K, M, G are 1000s; Ki, Mi, Gi are 1024s; m is a thousandth", "compose=Docker or Compose: k, m, g are 1024s"))
          if where == "" then iterate
        end
        if where == "compose" then do
          f = self~power(l, 1024); if f \== "" then self~tell(said, "size", self~plain(n * f) "bytes (Docker counts in 1024s)", self~plain(n * f))
          iterate
        end
        if u == "m" then do
          r = self~settle("memory unit", "In Kubernetes" w "of memory is" n "thousandths of a byte. What was meant?", .array~of("mebi=" || n || "Mi," self~plain(n * 1048576) "bytes", "mega=" || n || "M," self~plain(n * 1000000) "bytes", "milli=" || self~plain(n / 1000) "bytes, as it is written"))
          if r == "mebi" then self~tell(said, "size", self~plain(n * 1048576) "bytes; it must be written" n || "Mi", self~plain(n * 1048576))
          if r == "mega" then self~tell(said, "size", self~plain(n * 1000000) "bytes; it must be written" n || "M", self~plain(n * 1000000))
          if r == "milli" then self~tell(said, "size", self~plain(n / 1000) "bytes", self~plain(n / 1000))
          iterate
        end
        if u == "K" | (u \== "k" & u~lower == u) | u~length = 2 then do; self~conflict(w "is not a Kubernetes quantity: the suffixes are m, k, M, G, T, P, E, Ki, Mi, Gi, Ti, Pi, Ei"); iterate; end
        f = self~power(l, 1000); if f \== "" then self~tell(said, "size", self~plain(n * f) "bytes", self~plain(n * f))
      end
      otherwise nop
    end
  end

::method plain private
  use strict arg n
  n = format(n, , , 0)
  if n~pos(".") > 0 then n = n~strip("T", "0")~strip("T", ".")
  return n~strip

/* ---- a time with no unit ------------------------------------------------ */

::method timeouts private
  expose toks list
  units = list["time_units"]
  do i = 1 to toks~items
    t = toks[i]; w = t["w"]; key = t["l"]; v = ""; at = i
    if key~pos("=") > 1 then do; parse var w key "=" v; key = key~lower; v = v~strip("B", '"'); end
    else if key~pos(":") > 1 then do; parse var w key ":" v; key = key~lower; end
    else do
      j = i + 1
      do while j <= toks~items & j <= i + 2; if wordpos(toks[j]["l"], "= : of to is") = 0 then leave; j = j + 1; end
      if j > toks~items then iterate
      if t["ends"] & t["raw"]~right(1) \== ":" then iterate
      v = toks[j]["w"]; at = j
    end
    if key~pos("(") > 0 then key = key~substr(key~lastPos("(") + 1)
    key = key~strip("B", '"')~strip("B", "'")~strip("L", "-")
    if \v~datatype("W") | v~length > 9 then iterate
    if pos(v~left(1), "+-") > 0 then iterate
    if v = 0 then iterate
    if wordpos(key, "max-age max_age expires_in s-maxage") > 0 then do; self~tell(key v, "time", v "seconds (by its standard)", v); iterate; end
    if key~translate(" ", "_-.")~words = 0 then iterate
    last = key~translate(" ", "_-.")~word(key~translate(" ", "_-.")~words)
    unitIn = wordpos(last, "ms millis milliseconds seconds secs sec minutes mins") > 0
    if unitIn & wordpos(key~translate(" ", "_-.")~word(1), list["timeout_keys"]) > 0 then do; self~tell(key v, "time", v last "(its name says so)", v); iterate; end
    if wordpos(last, list["timeout_keys"]) = 0 then iterate
    if at < toks~items & \toks[at]["ends"] then if wordpos(toks[at + 1]["l"], units) > 0 then iterate
    if at < toks~items then if toks[at + 1]["l"] == "%" | toks[at + 1]["l"] == "percent" | toks[at + 1]["l"] == "times" then iterate
    s = self~has("seconds"); m = self~has("milliseconds")
    select
      /* timeout 30 rsync ...: the command counts seconds */
      when key == "timeout" & at = i + 1 & t["w"] == "timeout" & at < toks~items & \t["ends"] & \toks[at]["ends"] then do; self~note("timeout unit = seconds (the timeout command);"); r = "seconds"; end
      when v~pos(".") > 0 then do; self~note("timeout unit = seconds (a fraction is written);"); r = "seconds"; end
      when s & \m then do; self~note("timeout unit = seconds (the tool named);"); r = "seconds"; end
      when m & \s then do; self~note("timeout unit = milliseconds (the tool named);"); r = "milliseconds"; end
      otherwise r = self~settle("timeout unit", key v || ": seconds or milliseconds?", .array~of("seconds=" || v "seconds", "milliseconds=" || v "milliseconds," self~plain(v / 1000) "of a second", "minutes=" || v "minutes"))
    end
    if r \== "" then self~tell(key v, "time", v r, v)
  end

/* Oracle's VARCHAR2(n) counts bytes or characters by a session setting */
::method columns private
  use strict arg text
  at = text~caselessPos("varchar2(")
  if at = 0 then return
  parse value text~substr(at + 9) with inside ")"
  if inside~strip~words > 1 then return
  if \inside~strip~datatype("W") then return
  r = self~settle("varchar2", "VARCHAR2(" || inside~strip || "): bytes or characters? Oracle takes it from a session setting when it is not said.", .array~of("byte=VARCHAR2(" || inside~strip "BYTE): fewer characters when they are not plain ASCII", "char=VARCHAR2(" || inside~strip "CHAR)"))
  if r \== "" then self~tell("VARCHAR2(" || inside~strip || ")", "column", inside~strip r || "s", inside~strip)
