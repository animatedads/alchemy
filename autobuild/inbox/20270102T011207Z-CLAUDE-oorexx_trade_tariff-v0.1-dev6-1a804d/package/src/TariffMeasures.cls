/* TariffMeasures.cls -- what the UK list says about one code, for one country and one way: duties, prohibitions, licences and what they ask for.
 *  m = .TariffMeasures~new(BOOK, DATA);  d = m~details("8516797090", "IMPORT", "CN")
 *  A measure stands at a code or above it, for a country, for a group the country is in, or for all with some left out.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::class TariffMeasures public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2027-01-01"
::constant DEFENCE "551 552 553 554 564 565 566 695 696"
::method init
  expose book file at types areas certs notes conds acts chapters laws
  use strict arg book, data = (.TariffBook~data(book~place))
  file = data"/measures.tsv"; tab = "09"x
  at = .StringTable~new; do z over self~lines(data"/measures.idx"); parse var z sid (tab) rest; at[sid] = rest; end
  types = self~table(data"/types.tsv"); areas = self~table(data"/areas.tsv"); certs = self~table(data"/certificates.tsv"); notes = self~table(data"/footnotes.tsv")
  conds = self~table(data"/conditions.tsv"); acts = self~table(data"/actions.tsv"); chapters = self~table(data"/notes.tsv"); laws = self~table(data"/laws.tsv")
::method lines private
  use strict arg f
  s = .Stream~new(f); if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" f)
  a = s~makeArray; s~close; a~delete(1); return a
::method table private
  use strict arg f
  t = .StringTable~new; do z over self~lines(f); parse var z k "09"x v; t[k] = v; end; return t
::method isDay class
  use strict arg day
  parse var day y "-" m "-" d; if \(y || m || d)~dataType("W") | y~length \= 4 | m~length \= 2 | d~length \= 2 | day~length \= 10 then return .false
  if (y || m || d)~verify("0123456789") > 0 | y < 1 | m < 1 | m > 12 | d < 1 then return .false
  last = word("31 28 31 30 31 30 31 31 30 31 30 31", m); if m = 2 then if (y // 4 = 0 & y // 100 > 0) | y // 400 = 0 then last = 29
  return d <= last
/* a country by its two letters or its name; .nil when it is not one */
::method country
  expose areas
  use strict arg text
  text = text~strip; if text~length = 2 then if areas~hasIndex(text~upper) then return text~upper
  do k over areas~allIndexes; if k~length = 2 then do; parse value areas[k] with name "09"x .; if name~caselessEquals(text) then return k; end; end
  return .nil
::method nameOf
  expose areas
  use strict arg k
  if \areas~hasIndex(k) then return k; parse value areas[k] with name "09"x .; if k == "1011" then return "all countries"; return name
/* the notes of a chapter, or "" */
::method chapterNote
  expose chapters
  use strict arg chapter
  if \chapters~hasIndex(chapter) then return ""
  return chapters[chapter]~changeStr("\n", "0A"x)~changeStr("\\", "\")
::method details
  expose book types
  use strict arg code, way, country, day
  out = .Directory~new; out["day"] = day
  /* what ended before the day of the list is not in it */
  if \.TariffMeasures~isDay(day) then do; out["status"] = "INVALID_DAY"; return out; end; if day << book~day then do; out["status"] = "DAY_BEFORE_THE_LIST"; return out; end
  c = book~code(code); if c == .nil then do; out["status"] = "NOT_FOUND"; return out; end
  out["code"] = c~code; out["path"] = book~path(code); out["final"] = book~isFinal(c); out["country"] = country; out["way"] = way
  out["status"] = "FOUND"; if \out["final"] then out["status"] = "NOT_FINAL"
  do k over .Array~of("duties", "lower", "extra", "toCheck", "controls", "units", "coming"); out[k] = .Array~new; end
  /* the measures as they are on the day asked for; what starts later stands apart, under "coming" */
  if way == "EXPORT" then other = 0; else other = 1
  /* "ALL": lines that stand at no code but name a country, such as those of chapter 99 in the US */
  places = out["path"]~copy; places~append(.nil)
  do p over places
    if p == .nil then do; sid = "ALL"; where = "no code of its own"; end; else do; sid = p~sid; where = p~code; end
    do z over self~of(sid)
      if z["way"] = other | \self~applies(z, country) then iterate
      if z["to"] \== "" & z["to"] << day then iterate
      z["at"] = where; t = z["type"]; if z["from"] >> day then do; out["coming"]~append(z); iterate; end
      select
        when wordPos(t, "103 105 106 107") > 0 then out["duties"]~append(z)
        when wordPos(t, "112 115 117 119 122 123 141 142 143 145 146 147") > 0 then out["lower"]~append(z)
        when wordPos(t, "696 697") > 0 & book~place == "US" then out["toCheck"]~append(z)
        when t == "695" & book~place == "US" then out["toCheck"]~append(z)
        when wordPos(t, self~DEFENCE) > 0 then out["extra"]~append(z)
        when wordPos(t, "109 110 111") > 0 then out["units"]~append(z)
        otherwise out["controls"]~append(z)
      end
    end
  end
  return out
/* the lines of one code */
::method of private
  expose file at types laws
  use strict arg sid
  out = .Array~new; if \at~hasIndex(sid) then return out
  parse value at[sid] with from "09"x bytes; s = .Stream~new(file); x = s~open("read"); text = s~charIn(from, bytes); s~close
  do z over text~makeArray("0A"x)
    if z == "" then iterate
    parse var z . "09"x type "09"x area "09"x without "09"x duty "09"x begins "09"x ends "09"x quota "09"x cond "09"x foot "09"x extra "09"x law "09"x only; parse value laws[law] with law "09"x url
    parse value types[type] with move "09"x says
    d = .Directory~new; d["type"] = type; d["says"] = says; if only \== "" then move = only; d["way"] = move; d["area"] = area; d["without"] = without; d["duty"] = duty; d["from"] = begins; d["to"] = ends; d["quota"] = quota
    d["conditions"] = self~conditions(cond); d["footnotes"] = foot; d["additional"] = extra; d["law"] = law; d["url"] = url; out~append(d)
  end
  return out
::method applies private
  expose areas
  use strict arg z, country
  groups = ""; if areas~hasIndex(country) then parse value areas[country] with . "09"x . "09"x groups
  do x over z["without"]~makeArray(" "); if x == country | wordPos(x, groups) > 0 then return .false; end
  return z["area"] == country | z["area"] == "1011" | wordPos(z["area"], groups) > 0
/* each letter is one demand; the lines under it are the ways to meet it, and the line without a certificate says what follows when none is met */
::method conditions private
  expose conds certs acts
  use strict arg n
  out = .Array~new; if n == "" then return out
  by = .Directory~new; order = .Array~new
  do z over conds[n]~makeArray("|")
    parse var z "condition:" letter "," rest; cert = ""; act = ""; more = ""; pays = ""
    do f over rest~makeArray(","); parse var f name ":" v; select; when name == "certificate" then cert = v; when name == "action" then act = v; when name == "pays" then pays = v; when name == "limit" then more = more v; otherwise more = more f; end; end
    if \by~hasIndex(letter) then do; g = .Directory~new; g["letter"] = letter; g["ways"] = .Array~new; g["otherwise"] = ""; by[letter] = g; order~append(g); end; g = by[letter]
    w = .Directory~new; w["certificate"] = cert; w["says"] = ""; if certs~hasIndex(cert) then w["says"] = certs[cert]; w["then"] = act; if acts~hasIndex(act) then w["then"] = acts[act]; if pays \== "" then w["then"] = "duty" pays; w["limit"] = more~strip
    if cert == "" & more == "" then g["otherwise"] = w["then"]; else g["ways"]~append(w)
  end
  return order
::method footnote
  expose notes
  use strict arg k
  if notes~hasIndex(k) then return notes[k]; return ""
::requires "TariffBook.cls"
