/* VatPack.cls -- the table of data/rounding.txt as rules of the Cornerman rules plugin, one rule for each state and use, with source and
 *  dates; and the two ways to use them: ask what holds, and check an invoice.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. Rules plugin: Claude, unchanged. Rule engine: ChatGPT, unchanged. */
::requires "VatMoney.cls"
::requires "VatTables.cls"
::requires "VatUk.cls"
::requires "RulesDesk.cls"
::class VatPack public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-27"
::constant uses "INVOICE EINVOICE RETURN_VAT OSS_RETURN CASH"
::constant mostLines 200
::attribute states get
::attribute rates get
::attribute rules get
::method init
  expose states rates rules desk
  states = .array~new; rates = .directory~new; rules = .array~new; desk = .nil
  do t over self~lines("rates"); parse var t c "|" cur "|" std "|" more; states~append(c); d = .directory~new; d["currency"] = cur; d["standard"] = std; d["others"] = more~makeArray(" "); d["all"] = .array~of(std)~~appendAll(more~makeArray(" ")); rates[c] = d; end
  do t over self~lines("rounding")
    parse var t c "|" use_ "|" from "|" until_ "|" level "|" dir "|" unit "|" ev "|" src
    r = .directory~new; r["id"] = (c || "-" || use_)~changeStr("*", "EU")~changeStr("_", "-"); w = .directory~new; if c \== "*" then w["country"] = "=" .RulesSay~quoted(c); w["use"] = "=" .RulesSay~quoted(use_); r["when"] = w
    y = .directory~new; y["level"] = level; y["direction"] = dir; y["unit"] = .RulesSay~num(unit); y["evidence"] = ev; r["then"] = y; r["source"] = src; if from \== "" then r["from"] = from; if until_ \== "" then r["until"] = until_; rules~append(r)
  end
::method isState
  expose states
  use strict arg c
  return states~hasItem(c)
::method ratesOf
  expose rates
  use strict arg c
  return rates[c]
::method lines
  use strict arg name
  a = .array~new; do t over .VatTables~lines(name); if t~strip == "" | t~left(1) == "#" then iterate; a~append(t); end; return a
::method endpoint
  expose states
  return '{"endpoint":"VatRounding","title":"How VAT is rounded","groups":["vat-eu"],"parameters":[{"name":"country","type":"STRING","title":"The state whose VAT it is","values":["' || states~makeString("L", '","') || '"]},{"name":"use","type":"STRING","title":"What the amount is for","values":["' || self~uses~changeStr(" ", '","') || '"]}],"returns":[' ||,
    '{"name":"level","type":"STRING","values":["LINE_OR_RATE","RATE","NOT_SAID"],"combine":"ANY"},{"name":"direction","type":"STRING","values":["NEAREST","DOWN","UP","OWN_FAVOUR","NOT_SAID"],"combine":"ANY"},{"name":"unit","type":"NUMBER","combine":"ANY"},{"name":"evidence","type":"STRING","values":["LAW","AUTHORITY","SECONDARY","STANDARD"],"combine":"ANY"}]}'
/* into a desk: the rules, the endpoint, and a release with the gaps that are known. Answers the release */
::method into
  expose rules desk made
  use strict arg d
  desk = d; made = .nil; do r over rules; z = desk~putRule("vat-eu", "", .RulesSay~json(r), ""); if z~hasIndex("error") then return z; end
  z = desk~putEndpoint(self~endpoint, ""); if z~hasIndex("error") then return z
  do r over self~ukRules; z = desk~putRule("vat-uk", "", .RulesSay~json(r), ""); if z~hasIndex("error") then return z; end
  z = desk~putEndpoint(self~ukEndpoint, ""); if z~hasIndex("error") then return z; z = desk~release("VatRoundingUK", "", "a retailer by unit, and a scheme by line, are not in the notice"); if z~hasIndex("error") then return z
  return desk~release("VatRounding", "", "states and uses for which no rule was found")
/* for a door: only the rules that a question needs, and only when it comes. The proof that they fit together is in the tests of the package */
::method onto
  expose desk made
  use strict arg d
  desk = d; made = .set~new
::method quick class                 /* a release with a short check: what a call may do is not touched */
  use strict arg d, name
  e = d~effort; d~effort = 50; z = d~release(name, "", ""); d~effort = e; return z
/* the endpoint for a state: one for all, or one of its own */
::method needState private
  expose desk made rules states
  use strict arg c
  if made == .nil then return "VatRounding"; if \states~hasItem(c) then c = states[1]; n = "VatRounding-" || c; if made~hasIndex(c) then return n
  do r over rules; x = r["when"]["country"]; if x \== .nil then if x \== "=" .RulesSay~quoted(c) then iterate; z = desk~putRule("vat-" || c, "", .RulesSay~json(r), ""); end
  z = desk~putEndpoint(self~endpoint~changeStr('"VatRounding"', '"' || n || '"')~changeStr('"vat-eu"', '"vat-' || c || '"'), ""); z = .VatPack~quick(desk, n); made~put(c); return n
::method ukRules
  a = .array~new; do t over .VatUk~table; parse var t s "|" b "|" m "|" src; r = .directory~new; r["id"] = "GB-" || s~changeStr("_", "-") || "-" || m~changeStr("_", "-"); w = .directory~new; w["seller"] = "=" .RulesSay~quoted(s); w["basis"] = "=" .RulesSay~quoted(b); r["when"] = w; y = .directory~new; y["method"] = m; r["then"] = y; r["source"] = src; a~append(r); end; return a
::method ukEndpoint
  all = .array~new; do t over .VatUk~table; parse var t "|" "|" m "|"; if \all~hasItem(m) then all~append(m); end
  return '{"endpoint":"VatRoundingUK","title":"How VAT may be rounded in the United Kingdom","groups":["vat-uk"],"parameters":[{"name":"seller","type":"STRING","values":["' || .VatUk~sellers~changeStr(" ", '","') || '"]},{"name":"basis","type":"STRING","title":"What VAT is worked out on","values":["' || .VatUk~bases~changeStr(" ", '","') || '"]}],"returns":[{"name":"method","type":"STRING","combine":"COLLECT","values":["' || all~makeString("L", '","') || '"]}]}'
/* the permitted methods: basis "" for all */
::method ukMethods
  expose desk made
  use strict arg seller, basis = ""
  if made \== .nil then do       /* for a door: the same table, read at once. UK01 shows that the rules give the same */
    if wordpos(seller, .VatUk~sellers) = 0 then return "seller: it is one of" .VatUk~sellers; if basis \== "" then if wordpos(basis, .VatUk~bases) = 0 then return "basis: it is one of" .VatUk~bases
    a = .array~new; do t over .VatUk~table; parse var t s "|" b "|" m "|"; if s == seller & (basis == "" | b == basis) then a~append(m); end; return a
  end
  a = .array~new; bs = .VatUk~bases~makeArray(" "); if basis \== "" then bs = .array~of(basis)
  do b over bs; z = desk~call("VatRoundingUK", '{"seller":' || .RulesSay~quoted(seller) || ',"basis":' || .RulesSay~quoted(b) || '}', "", "dev"); if z["status"] == "INVALID" then return z["invalid"][1]["field"] || ":" z["invalid"][1]["why"]; if z["status"] == "DECIDED" then do m over z["result"]["method"]; a~append(m~string); end; end
  return a
::method uk private
  use strict arg given, prices, s
  seller = "INVOICE_TRADER"; if given["seller"] \== .nil then seller = given["seller"]~string; basis = ""; if given["basis"] \== .nil then basis = given["basis"]~string
  ms = self~ukMethods(seller, basis); if ms~isA(.String) then return self~no(ms); if ms~items = 0 then return self~no("the notice has no method for" seller "by" basis)
  if ms[1] == "USE_THE_SCHEME" then return self~no("who uses a retail scheme follows the scheme and not these rules (Notice 700, 17.6)")
  d = .directory~new; d["status"] = "DONE"; d["currency"] = "GBP"; d["source"] = "VAT Notice 700, 17.5 to 17.6"; d["warnings"] = .array~new
  if seller == "RETAILER" then d["warnings"]~append("Where a retailer really sets prices without VAT, HMRC can accept the rules of invoice traders (VATREC12020)")
  d["permitted"] = .array~new; do m over ms; x = .directory~new; x["method"] = m; x["vat"] = .array~new; do t over .VatUk~totals(m, given["lines"], seller, prices); x["vat"]~append(.VatMoney~said(t)); end; d["permitted"]~append(x); end
  all_ = ""; do x over d["permitted"]; do v over x["vat"]; if wordpos(v, all_) = 0 then all_ = strip(all_ v); end; end
  if all_~words = 1 then d["says"] = "The VAT is" all_ || ". Every permitted method gives it"; else if d["permitted"]~items > 0 then do; one = d["permitted"][1]; do x over d["permitted"]; if x["method"] == "TOTAL_NEAREST" then one = x; end; d["says"] = "Each of these is permitted:" all_~changeStr(" ", ", ") || ". Somebody without a method of his own can take" one["vat"]~makeString("L", ", ") "(" || one["method"] || "), and keeps to it"; end
  if s \== .nil then do; if s["net"] \== .nil & s["gross"] \== .nil then if s["net"]~string + s["vat"]~string \= s["gross"]~string then do; d["verdict"] = "WRONG"; d["fault"] = "DOES_NOT_ADD"; d["says"] = "net and VAT do not make the gross amount"; return d; end
    z = .VatUk~check(ms, given["lines"], s, seller, prices); do k over .array~of("verdict", "fault", "says", "methods"); d[k] = z[k]; end; end
  return d
/* what holds: level, direction, unit, evidence, source, or status GAP */
::method ask
  expose desk
  use strict arg country, use_, day = ""
  return desk~call(self~needState(country), '{"country":' || .RulesSay~quoted(country) || ',"use":' || .RulesSay~quoted(use_) || '}', "", "dev", "", "", day)
/* an invoice: country, use (INVOICE), day, prices (NET), lines, and stated to check it */
::method invoice
  expose rates desk
  use strict arg given, today = ""
  c = given["country"]; if c == .nil then return self~no("country is missing"); c = c~string; u = "INVOICE"; if given["use"] \== .nil then u = given["use"]~string; day = today; if given["day"] \== .nil then day = given["day"]~string; prices = "NET"; if given["prices"] \== .nil then prices = given["prices"]~string~upper
  if wordpos(u, "INVOICE EINVOICE") = 0 then return self~no("an invoice is INVOICE or EINVOICE"); if wordpos(prices, "NET GROSS") = 0 then return self~no("prices is NET or GROSS")
  if given["lines"]~isA(.Array) then if given["lines"]~items > self~mostLines then return self~no("more than" self~mostLines "lines"); t = .VatMoney~problem(given["lines"]); if t \== "" then return self~no(t); s = given["stated"]
  if s \== .nil then do; if \s~isA(.Directory) then return self~no("stated is an object"); if s["vat"] == .nil then return self~no("stated has no vat"); do k over .array~of("vat", "net", "gross"); if s[k] \== .nil then if \s[k]~string~datatype("N") then return self~no("stated" k "is not a number"); end
    if s["rates"] \== .nil then do; if \s["rates"]~isA(.Array) then return self~no("stated rates is a list"); do x over s["rates"]; if \x~isA(.Directory) then return self~no("a stated rate has rate and vat"); do k over .array~of("rate", "vat"); if x[k] == .nil then return self~no("a stated rate has no" k); if \x[k]~string~datatype("N") then return self~no("a stated" k "is not a number"); end; end; end; end
  if c == "GB" then return self~uk(given, prices, s)
  a = self~ask(c, u, day); if a["status"] \== "DECIDED" then do; d = self~no("no rule holds for" c u day); d["status"] = a["status"]; if a~hasIndex("error") then do; d["status"] = "INVALID"; d["why"] = a["detail"]; end; else if a["invalid"]~items > 0 then d["why"] = a["invalid"][1]["field"] || ":" a["invalid"][1]["why"]; return d; end
  r = a["result"]; rule = .directory~new; do k over .array~of("level", "direction", "evidence"); rule[k] = r[k]; end; rule["unit"] = r["unit"]~string
  d = .directory~new; d["status"] = "DONE"; d["rule"] = r; d["source"] = a["because"][1]["source"]; d["currency"] = rates[c]["currency"]; d["warnings"] = .array~new
  if r["evidence"] == "STANDARD" & u == "INVOICE" then d["warnings"]~append("No national rule was found for" c || ". The method of EN 16931 was used. Ask the tax authority")
  if r["direction"] == "NOT_SAID" then d["warnings"]~append("The source does not say which way to round. The nearest was used")
  seen = .set~new; do l over given["lines"]; q = .VatMoney~plain(l["rate"]~string); if seen~hasIndex(q) then iterate; seen~put(q); hit = q = 0; do x over rates[c]["all"]; if x = q then hit = .true; end; if \hit then d["warnings"]~append(q || "% was not a rate of" c "on 13 July 2026"); end
  if s == .nil then d["amounts"] = self~shown(.VatMoney~amounts(given["lines"], "RATE", rule["unit"], rule["direction"], prices), rule["unit"])
  else do; z = .VatMoney~check(given["lines"], s, rule, prices); do k over .array~of("verdict", "fault", "says"); d[k] = z[k]; end; d["difference"] = .VatMoney~said(z["difference"], rule["unit"]); d["expected"] = self~shown(z["expected"], rule["unit"]); end
  return d
::method shown private
  use strict arg a, u
  d = .directory~new; do k over .array~of("net", "vat", "gross"); d[k] = .VatMoney~said(a[k], u); end; d["rates"] = .array~new
  do x over a["rates"]; y = .directory~new; y["rate"] = x["rate"]; do k over .array~of("net", "vat", "gross"); y[k] = .VatMoney~said(x[k], u); end; d["rates"]~append(y); end; return d
::method no private
  use strict arg t
  d = .directory~new; d["status"] = "INVALID"; d["why"] = t; return d
