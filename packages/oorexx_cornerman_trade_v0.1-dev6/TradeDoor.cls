/* TradeDoor.cls -- commodity codes, duties and controls for importers and exporters. Text in, status and text out.
 *  The list, the search and the measures are those of oorexx_trade_tariff; this class only asks them and puts the answer into words.
 *  It never makes the book of the list: that takes most of a minute, and a caller is waiting. The operator makes it.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::requires "TradeWords.cls"
::requires "RulesSay.cls"
::requires "RulesText.cls"
::requires "json.cls"
::requires "TariffBook.cls"
::requires "TariffMeasures.cls"
::requires "TariffOrigin.cls"
::class TradeDoor public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2027-01-01"
::constant operations "find below details note origin"
::constant maxBytes 65536
::constant maxFound 10
::constant oldAfter 30

/* Tom Dyer, 29 December 2026, 09:31: "No charge for no decision": only the details of a code that can be declared count */
::method decided class
  use strict arg o
  return o["status"] = 200 & o["counts"] == 1
::method answer class private
  use strict arg status, d, counts = 0
  o = .directory~new; o["status"] = status; o["body"] = .RulesSay~json(d); o["headers"] = .array~new; o["said"] = d; o["counts"] = counts
  return o
::method refuse class private
  use strict arg status, code, why
  d = .directory~new; d["error"] = code; d["detail"] = why; return self~answer(status, d)
/* the request was understood and cannot be answered so */
::method no class private
  use strict arg code, why
  d = .directory~new; d["status"] = code; d["why"] = why; return self~answer(200, d)
::method words class
  d = .directory~new; d["status"] = "DONE"; d["fields"] = .TradeWords~fields; d["examples"] = .TradeWords~examples; d["limits"] = .TradeWords~limits; d["answers"] = .TradeWords~answers
  return self~answer(200, d)

/* one book for each place, opened at the first question to it; a book of another list is opened again. book and measures are those of the question
   that is being answered: the host gives one question at a time (atonce=1), and the method is guarded besides */
::method ready class private
  expose book measures of books
  use strict arg place
  /* without a book of this list the codes, duties and schemes are still there; only the search is not */
  now = "CODES ONLY"; if .TariffBook~ready(.TariffBook~home(place), .TariffBook~data(place)) then do; s = .Stream~new(.TariffBook~home(place)".ready"); x = s~open("read"); now = s~lineIn; s~close; end
  if \var("BOOKS") then do; books = .directory~new; of = .directory~new; end
  if books~hasIndex(place) then if of[place] \== now then books~remove(place)
  if \books~hasIndex(place) then do; b = .TariffBook~ofPlace(place, now \== "CODES ONLY"); books[place] = .Array~of(b, .TariffMeasures~new(b)); of[place] = now; end
  book = books[place][1]; measures = books[place][2]
  return book~searchable

/* fields: a directory of texts. now: the clock of the core, RFC 3339 */
::method ask class
  expose book measures
  use strict arg now, op, g
  signal on syntax name stopped
  place = self~field(g, "place")~strip~upper; if place == "" then place = "UK"; if place == "GB" then place = "UK"
  if wordPos(place, .TariffBook~places) = 0 then return self~no("INVALID", "place is UK, EU, US or AU: whose list of codes is asked. Left out, it is UK")
  if \self~ready(place) & op == "find" then return self~no("NOT_READY", "the list of codes for" place " has not been prepared on this node, or a newer one waits. The operator runs tools/make_book.rex of oorexx_trade_tariff. Every tool but trade.find works without it. Nothing was looked up and nothing is counted")
  select case op
    when "find" then o = self~find(g)
    when "below" then o = self~below(g)
    when "details" then o = self~details(g, now~left(10))
    when "note" then o = self~note(g)
    when "origin" then o = self~origin(g)
    otherwise return self~refuse(404, "NOT_FOUND", self~addresses)
  end
  d = o["said"]; if \d~hasIndex("error") then do; d["list"] = self~listSaid; d["place"] = place; d["covers"] = .TradeWords~covers(place); end
  age = self~days(now~left(10)) - self~days(book~day)
  if d~hasIndex("day") then age = self~days(d["day"]) - self~days(book~day)
  if age > self~oldAfter & \d~hasIndex("error") then d["first"] = "The list is" age "days older than the day asked for. Duties, controls and codes may have changed. Ask the operator for a newer list, or check at the official place:" .TradeWords~official(place)
  o["body"] = .RulesSay~json(d); return o
stopped:
  c = condition("O"); o = self~refuse(500, "INTERNAL", "this could not be done; that is a fault here, not in the request")
  p = c~program; if p == .nil then p = "-"; o["fault"] = c~code "at" filespec("N", p~string)":"c~position
  return o
::method listSaid class private
  expose book
  parse value book~list with . "tariff " version " "; d = .directory~new; d["day"] = book~day; d["version"] = version; d["source"] = .TradeWords~source(book~place); return d
::method days class private
  use strict arg day
  parse var day y "-" m "-" d; return Date("B", y || m || d, "S")

/* ---- the four questions ---- */
::method find class private
  expose book
  use strict arg g
  goods = self~field(g, "goods"); if goods~strip == "" then return self~no("INVALID", "goods says what the thing is, in plain words: electric kettle")
  n = self~field(g, "limit"); if n == "" then n = 5; if \n~dataType("W") then return self~no("INVALID", "limit is a whole number from 1 to" self~maxFound); if n < 1 | n > self~maxFound then return self~no("INVALID", "limit is a whole number from 1 to" self~maxFound)
  r = book~find(goods, n~format); d = .directory~new; d["question"] = "find"
  if r~items = 0 then do; d["status"] = "NOTHING_FOUND"; d["why"] = .TradeWords~nothing; return self~answer(200, d); end
  d["status"] = "CANDIDATES"; d["how"] = r[1]["how"]; d["note"] = .TradeWords~candidates(book~place); if d["how"] == "ALIKE" then d["note"] = .TradeWords~alike d["note"]
  out = .array~new
  do x over r
    e = .directory~new; e["code"] = x["code"]"000000"; e["says"] = self~says(x["title"]); e["near"] = .RulesNumber~new(x["score"]~format(, 2)); e["because"] = x["words"]
    way = .array~new; if x["deep"] \== "" & x["deep"] \== e["code"] then do; w = book~path(x["deep"]); if w \== .nil then do y over w; if y~code~left(4) == x["code"] & y~code \== e["code"] then way~append(self~step(y)); end; end
    if way~items > 0 then e["leadsTo"] = way
    out~append(e)
  end
  d["candidates"] = out; return self~answer(200, d)
::method below class private
  expose book
  use strict arg g
  c = self~known(g); if c~isA(.Directory) then return c
  d = .directory~new; d["question"] = "below"; d["status"] = "DONE"; d["path"] = self~steps(book~path(c~code)); d["below"] = self~steps(book~below(c~code))
  if d["below"]~items = 0 then d["note"] = "This code can be declared. Ask trade.details for it."; else d["note"] = .TradeWords~choose
  return self~answer(200, d)
::method details class private
  expose origins book measures
  use strict arg g, today
  c = self~known(g); if c~isA(.Directory) then return c
  way = self~field(g, "way")~strip~upper; if wordPos(way, "IMPORT EXPORT") = 0 then return self~no("INVALID", "way is IMPORT or EXPORT")
  place = self~field(g, "country")~strip; say_ = "the country of origin, where the goods were made"; if way == "EXPORT" then say_ = "the country of destination"
  if place == "" then return self~no("COUNTRY_NEEDED", "country is" say_ || ", as two letters or its English name. Duties and controls differ by country, so nothing was assumed")
  k = measures~country(place); if k == .nil then return self~no("COUNTRY_UNKNOWN", "the list has no country of that name. Give two letters (CN) or the English name; for" way~lower "it is" say_)
  if book~place == "US" & way == "EXPORT" then return self~no("NOT_COVERED", "for the US there are only imports here. An export needs a Schedule B number of the Census Bureau and the export control lists of the Departments of Commerce and State; neither is here")
  if book~place == "US" & k == "US" then return self~no("NOT_FOREIGN", "goods made in the United States that come back have rules of their own, in chapter 98 of the schedule; they are not worked out here")
  if book~place == "AU" & way == "EXPORT" then return self~no("NOT_COVERED", "for Australia there are only imports here. An export needs a code of the Australian Harmonized Export Commodity Classification (AHECC) of the Bureau of Statistics, and the export controls of the departments; neither is here")
  if book~place == "AU" & k == "AU" then return self~no("NOT_FOREIGN", "goods made in Australia that come back have rules of their own, in Schedule 4 of the Customs Tariff Act; they are not worked out here")
  if book~place == "EU" then if self~inEU(k) then return self~no("NOT_FOREIGN", measures~nameOf(k) "is in the European Union: goods that move between its countries are in free circulation, without customs duty or a customs declaration. Excise goods, VAT and some special territories have rules of their own, which are not here")
  if book~place == "UK" & k == "GB" then return self~no("NOT_FOREIGN", "the United Kingdom does not import from or export to itself. For Northern Ireland ask with XI")
  day = self~field(g, "day")~strip; if day == "" then day = today
  r = measures~details(c~code, way, k, day)
  if r["status"] == "INVALID_DAY" then return self~no("INVALID", "day is a date like 2027-01-31, or is left out for today")
  if r["status"] == "DAY_BEFORE_THE_LIST" then return self~no("DAY_BEFORE_THE_LIST", "the list begins on" book~day || "; what held before is not in it")
  d = .directory~new; d["question"] = "details"; d["status"] = r["status"]; d["code"] = c~code; d["path"] = self~steps(r["path"]); d["way"] = way; d["country"] = k; d["countryName"] = measures~nameOf(k); d["day"] = day
  n = ""; do z over r["duties"]; if z["type"] == "103" then n = z["duty"]; if z["type"] == "106" & book~place == "US" then n = z["duty"]; end; if way == "IMPORT" & n \== "" then d["normalDuty"] = n
  do f over .array~of("duties", "lower", "extra", "toCheck", "controls", "units", "coming"); if f == "toCheck" & book~place \== "US" then iterate; d[f] = .array~new; do z over r[f]; d[f]~append(self~measure(z)); end; end
  if r["final"] then d["note"] = .TradeWords~read(r["controls"]~items, r["lower"]~items, way, book~place); else do; d["below"] = self~steps(book~below(c~code)); d["note"] = "This code cannot be declared: choose one below. What stands here already holds for all of them; more may stand below."; end
  if book~place == "US" then do; d["warning"] = .TradeWords~usWarning(r["toCheck"]~items); if r["duties"]~items > 0 then if r["duties"][1]["type"] == "106" then d["column2"] = .TradeWords~column2(measures~nameOf(k)); end
  if book~place == "AU" & way == "IMPORT" then d["warning"] = .TradeWords~auWarning(n)
  if measures~chapterNote(c~code~left(2)) \== "" then d["chapterNote"] = "Chapter" c~code~left(2) "has notes that can send goods elsewhere: read them with trade.note."
  if book~place \== "US" then if self~schemesOf(book~place, k)~items > 0 | origins~linesWithout(book~place, k) > 0 then d["origin"] = "There is a scheme of preference with" d["countryName"] || ": trade.origin gives its rules of origin and proofs. A rate under lower that is for" d["countryName"] "or its group holds only when they are met."
  if r["final"] then return self~answer(200, d, 1); return self~answer(200, d)
::method note class private
  expose book measures
  use strict arg g
  c = self~field(g, "chapter")~strip; if c~length = 1 then c = "0"c; if c~length \= 2 | c~verify("0123456789") > 0 then return self~no("INVALID", "chapter is the first two digits of the code: 61")
  t = measures~chapterNote(c); if t == "" then do; if book~place == "US" then return self~no("NOT_COVERED", "the notes of the US chapters are not here. Read them at hts.usitc.gov; the notes for the UK or the EU are close to them, because most come from the Harmonized System, but they are not the same"); return self~no("NOT_FOUND", "the list has no notes for chapter" c); end
  d = .directory~new; d["question"] = "note"; d["status"] = "DONE"; d["chapter"] = c; d["notes"] = t; return self~answer(200, d)

/* which scheme, which proof, which rule; never whether the goods meet it */
::method schemesOf class private
  expose origins
  use strict arg place, k
  if \var("ORIGINS") then origins = .TariffOrigin~new
  return origins~schemes(place, k)
::method origin class private
  expose book measures origins
  use strict arg g
  if book~place == "US" then return self~no("NOT_COVERED", "the rules of origin of the US programmes are not here. trade.details names each programme with its general note, where its rules stand")
  place = self~field(g, "country")~strip; if place == "" then return self~no("COUNTRY_NEEDED", "country is the other side of the trade, as two letters or its English name")
  k = measures~country(place); if k == .nil then return self~no("COUNTRY_UNKNOWN", "the list has no country of that name. Give two letters (JP) or the English name")
  if book~place == "EU" then if self~inEU(k) then return self~no("NOT_FOREIGN", measures~nameOf(k) "is in the European Union: there is no duty between its countries, so no proof of origin is needed for one")
  if book~place == "UK" & k == "GB" then return self~no("NOT_FOREIGN", "the United Kingdom does not import from or export to itself")
  if book~place == "AU" & k == "AU" then return self~no("NOT_FOREIGN", "Australia does not import from itself")
  c = .nil; if self~field(g, "code")~strip \== "" then do; c = self~known(g); if c~isA(.Directory) then return c; if c~code~substr(5, 2) == "00" then if book~below(c~code)~items > 0 then return self~no("INVALID", "rules of origin need at least six digits: go down with trade.below"); end
  s = self~schemesOf(book~place, k); d = .directory~new; d["question"] = "origin"; d["country"] = k; d["countryName"] = measures~nameOf(k)
  n = origins~linesWithout(book~place, k)
  if s~items = 0 & n > 0 then do; d["status"] = "SCHEME_NOT_HERE"; d["why"] = "the tariff list has" n "lines with a lower rate for" d["countryName"] "or a group it is in, but the scheme behind them is not here. Ask trade.details for the code and read the law it names; do not take it that origin gives nothing"; return self~answer(200, d); end
  if s~items = 0 then do; d["status"] = "NO_SCHEME"; d["why"] = "there is no scheme of preference between" book~place "and" d["countryName"] "here, and the tariff list has no lower rate for it. Then origin gives no lower duty; the normal duty of trade.details holds, and quotas open to all countries can still help"; return self~answer(200, d); end
  d["status"] = "FOUND"; d["note"] = .TradeWords~origin; out = .array~new
  do x over s
    e = .directory~new; e["scheme"] = x["scheme"]; e["title"] = x["title"]; e["oneSided"] = .RulesSay~bool(x["oneSided"] = 1); e["proofs"] = self~pointers(x["proofs"]); e["texts"] = self~pointers(x["links"]); if x["document"] \== "" then e["document"] = x["document"]
    if x["proofs"]~items = 0 then e["proofsNote"] = "The source does not list the proofs for this scheme; its text says which are taken."
    if c \== .nil then do
      r = origins~rules(x, c~code)
      if r == .nil then do; e["rulesStatus"] = "RULES_NOT_HERE"; w = x["why"]; if w == "" then w = "The product rules of this scheme are not in this version."; e["rulesWhy"] = w "Read them in its text, or at" .TradeWords~originAt(book~place, c~code) || "."; end
      else if r~items = 0 then do; e["rulesStatus"] = "NO_RULE_FOUND"; e["rulesWhy"] = "The source gives no product rule for" c~code~left(6) || ". Read the text of the scheme; do not take it that there is no condition."; end
      else do; e["rulesStatus"] = "RULES"; q = .array~new; seen = .Set~new; more = .array~new; do y over r; w = .directory~new; w["range"] = y["range"]; if y["part"] \== "" then w["part"] = y["part"]; z = .array~new; do v over y["rules"]; z~append(v["says"]); do n_ over v["notes"]; if \seen~hasIndex(n_) then do; seen~put(n_); more~append(n_); end; end; end; w["oneIsEnough"] = z
        if y["ended"]~items > 0 then do; z = .array~new; do v over y["ended"]; z~append(v["says"] "(ended; the source says" v["until"]")"); end; w["noLonger"] = z; end
        q~append(w); end; e["rules"] = q; if more~items > 0 then e["ruleNotes"] = more; end
      if r \== .nil then if x["rulesFrom"] \== .nil then do; w = .directory~new; w["says"] = x["rulesFrom"]["says"]; w["at"] = x["rulesFrom"]["at"]; e["rulesFrom"] = w; end
      z = .array~new; do v over origins~notes(x, c~code); w = .directory~new; w["says"] = v["says"]; w["at"] = v["at"]; z~append(w); end; if z~items > 0 then e["decided"] = z
    end
    out~append(e)
  end
  if c \== .nil then do; d["code"] = c~code; d["says"] = self~says(c~says); end
  d["schemes"] = out; return self~answer(200, d)
::method pointers class private
  use strict arg l
  out = .array~new; do x over l; e = .directory~new; e["says"] = x["says"]; if x["at"] \== "" then e["at"] = x["at"]; out~append(e); end; return out

/* ---- helpers ---- */
/* the 27: fixed here, because the groups of TARIC also hold others */
::constant UNION "AT BE BG CY CZ DE DK EE ES FI FR GR HR HU IE IT LT LU LV MT NL PL PT RO SE SI SK EU"
::method inEU class private
  use strict arg k
  return wordPos(k, self~union) > 0
::method field class private
  use strict arg g, name
  v = g[name]; if v == .nil then return ""; if v~isA(.Collection) then return ""; return v~string
/* the code asked for, or the answer that says what is wrong with it */
::method known class private
  expose book
  use strict arg g
  t = self~field(g, "code"); digits = t~translate("", " .-")~space(0); if digits == "" | digits~verify("0123456789") > 0 | digits~length < 2 | digits~length > 10 then return self~no("INVALID", "code is 2 to 10 digits; spaces and dots do not matter")
  c = book~code(digits); if c == .nil then return self~no("NOT_FOUND", "the list of" book~day "has no code" digits~left(10, "0") || ". It may have ended, or a digit is wrong. trade.below for the first four digits shows what there is")
  return c
::method says class private
  use strict arg t
  return t~changeStr("|", " ")
::method step class private
  expose book
  use strict arg c
  e = .directory~new; e["code"] = c~code; e["says"] = self~says(c~says); e["canBeDeclared"] = .RulesSay~bool(book~isFinal(c)); if c~suffix \== "80" then e["headingOnly"] = .RulesSay~bool(.true); return e
::method steps class private
  use strict arg l
  out = .array~new; do c over l; out~append(self~step(c)); end; return out
::method measure class private
  expose book measures
  use strict arg z
  e = .directory~new; e["what"] = z["says"]; e["type"] = z["type"]; if z["duty"] \== "" then e["rate"] = z["duty"]; e["for"] = measures~nameOf(z["area"]); e["standsAt"] = z["at"]; e["from"] = z["from"]; if z["to"] \== "" then e["to"] = z["to"]
  if z["quota"] \== "" then e["quota"] = z["quota"]; if z["additional"] \== "" then e["onlyWithAdditionalCode"] = z["additional"]; if z["law"] \== "" then e["law"] = z["law"]; if z["url"] \== "" then e["lawAt"] = z["url"]
  if z["conditions"]~items > 0 then do
    l = .array~new
    do c over z["conditions"]
      x = .directory~new; ways = .array~new; do w over c["ways"]; y = .directory~new; if w["certificate"] \== "" then y["certificate"] = w["certificate"]; if w["says"] \== "" then y["says"] = w["says"]; if w["limit"] \== "" then y["limit"] = w["limit"]; y["then"] = w["then"]; ways~append(y); end
      x["oneIsEnough"] = ways; if c["otherwise"] \== "" then x["otherwise"] = c["otherwise"]; l~append(x)
    end
    e["needs"] = l
  end
  f = .array~new; do k over z["footnotes"]~makeArray(" "); t = measures~footnote(k); if t \== "" then do; if k~left(4) == "SPI-" | k~left(4) == "NOTE" | k~left(4) == "STAT" | book~place == "US" then f~append(t); else f~append(k":" t); end; end; if f~items > 0 then e["footnotes"] = f
  return e

/* ---- by program ---- */
::method addresses class
  return "there are /api/trade/find, /below, /details, /note, /origin and /words"
::method door class
  use strict arg now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/trade/" what
  if what == "words" then do; if verb \== "GET" then return self~refuse(405, "INVALID_ARGUMENT", "use GET"); return self~words; end
  ok = (what~words = 1); if ok then ok = wordPos(what, self~operations) > 0
  if \ok then return self~refuse(404, "NOT_FOUND", self~addresses)
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  if body~length > self~maxBytes then return self~refuse(422, "INVALID_ARGUMENT", "the body has more than" self~maxBytes "bytes")
  body = .RulesText~clean(body); why = .RulesText~twiceSaid(body); if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  signal on syntax name notJson
  g = .json~new~fromJson(body)
  signal off syntax
  ok = (g \== .nil); if ok then ok = g~isA(.Directory); if \ok then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  do k over g~allIndexes; if wordPos(k, "goods limit code way country day chapter place") = 0 then return self~refuse(422, "INVALID_ARGUMENT", "there is no field of that name; GET /api/trade/words gives them"); end
  return self~ask(now, what, g)
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
