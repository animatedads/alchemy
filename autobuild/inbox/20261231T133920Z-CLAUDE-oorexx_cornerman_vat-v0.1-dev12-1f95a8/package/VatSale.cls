/* VatSale.cls -- a sale from end to end: tax point, who accounts for the VAT, rate, amount, period. The questions are the same in every country;
 *  the answers are rules. Here are the rules for a sale to a UK customer by a seller who is not established in the UK.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
::options digits 60
::requires "VatPack.cls"
::class VatSale public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-27"
::constant routes "SERVICES GOODS-GB GOODS-NI GOODS-EU"
::constant facts "sellerInBusiness supply customerIn deliveredTo goodsAt exciseOrGift value marketplace customerVatNumber customerIsBusiness serviceKind sellerBase sentFromHome distanceSales distanceSalesLastYear goldAtMetalValue customerEUVatNumber sellerRegistered customerUKOffice usedInUK"
::attribute pack get
::attribute gaps get
::attribute findings get
::method init
  expose desk pack gaps findings table rates lazy made whose known asks
  use strict arg desk, lazy = .false
  rates = .directory~new; known = .directory~new; asks = .directory~new; whose = .directory~new; made = .set~new; pack = .VatPack~new; table = pack~lines("uk_sale"); gaps = .array~new; findings = .array~new
  if lazy then do; pack~onto(desk); return; end
  z = pack~into(desk); if z~hasIndex("error") then raise syntax 93.900 array(z["detail"]); do n over .array~of("who", "rate", "au"); self~need(n); end
/* the rules for a question, when it comes: who, rate or au */
::method need
  expose desk pack gaps findings table made known asks
  use strict arg what
  if made~hasIndex(what) then return; made~put(what)
  yes = '"type":"BOOLEAN"'; one = '"type":"STRING","values":["'
  /* four small questions and not one big one: each asks only for its own facts, for the work to find what is missing doubles with every fact */
  if what == "who" then do; all_ = .json~new~fromJson('[{"name":"sellerInBusiness","title":"The seller sells in order to earn an income, also as a side gig. Not: private things of his own, or a pure hobby",' || yes || '},{"name":"supply",' || one || 'GOODS","SERVICES"]},{"name":"customerIn","title":"For services: where the one who buys belongs or usually lives",' || one || 'GB","NI","OUTSIDE_UK"]},{"name":"deliveredTo","title":"For goods: where they are delivered, whoever buys them. EU has a deliveredToCountry with it",' || one || 'GB","NI","EU","OUTSIDE_UK"]},{"name":"goodsAt","title":"Where the goods are when they are sold",' || one || 'GB","NI","EU","ELSEWHERE"]},' ||,
    '{"name":"exciseOrGift",' || yes || '},{"name":"value","title":"The value of the whole consignment in pounds, without transport, insurance and taxes that are shown apart","type":"NUMBER","min":0},{"name":"marketplace","title":"Sold through an online marketplace",' || yes || '},{"name":"customerVatNumber","title":"The customer gave a UK VAT number that is valid",' || yes || '},' ||,
    '{"name":"customerUKOffice","title":"The customer is a business outside the UK, and this was bought for an office of it in the UK that has staff of its own there permanently",' || yes || '},{"name":"usedInUK","title":"The people who really use it are in the UK. Who pays does not count",' || yes || '},{"name":"customerIsBusiness",' || yes || '},{"name":"sellerBase","title":"Where the seller is established. NI and GB are for goods from Northern Ireland to the EU only",' || one || 'EU","NI","GB","OTHER"]},{"name":"sentFromHome","title":"The seller is established in one EU country only, and the goods leave from that country",' || yes || '},{"name":"customerEUVatNumber","title":"The customer gave a valid VAT number of an EU country",' || yes || '},{"name":"sellerRegistered","title":"The seller is registered for UK VAT",' || yes || '},{"name":"distanceSales","title":"Sales by the seller of goods to consumers in other EU countries and Northern Ireland, sent from the country where he is established, in this calendar year, in pounds without VAT, with this sale","type":"NUMBER","min":0},{"name":"distanceSalesLastYear","title":"The same for the calendar year before","type":"NUMBER","min":0},{"name":"goldAtMetalValue","title":"The gold is sold for no more, or barely more, than the metal is worth, VAT left out. Always false for jewellery",' || yes || '},{"name":"serviceKind",' || one || 'GENERAL","DIGITAL","LAND","EVENT","RESTAURANT","OTHER"]}]')
    do x over all_; d = .directory~new; d["parameter"] = x["name"]; d["type"] = x["type"]; if x["type"]~string == "BOOLEAN" then d["allowed"] = "true, false"; else if x["values"] \== .nil then d["allowed"] = x["values"]~makeString("L", ", "); else d["allowed"] = "0 or more"; asks[x["name"]~string] = d; end
    do route over self~routes~makeArray(" ")
      mine = .array~new; used = .set~new; do t over table; x = self~onRoute(t, route); if x \== "" then mine~append(x); end
      do t over mine; parse var t "|" when_ "|"; do x over when_~makeArray(" "); used~put(x~left(x~verify("<>=", "match") - 1)); end; end
      ps = .array~new; known[route] = .array~new; do x over all_; if used~hasIndex(x["name"]~string) then do; ps~append(.RulesSay~json(x)~changeStr('"min":"0"', '"min":0')); known[route]~append(x["name"]~string); end; end; self~rulesOf(mine, "vat-" || route~lower)
      self~must(desk~putEndpoint('{"endpoint":"VatWho-' || route || '","title":"Who accounts for UK VAT","groups":["vat-' || route~lower || '"],"parameters":[' || ps~makeString("L", ",") || '],"returns":[{"name":"accounts","combine":"ANY",' || one || 'SELLER","CUSTOMER","MARKETPLACE","IMPORT","NO_UK_VAT","SELLER_ABROAD"]},{"name":"state","combine":"ANY",' || one || 'IN_FORCE","ANNOUNCED"]}]}', ""))
      z = self~released("VatWho-" || route); self~must(z); do k over .array~of("gaps", "findings"); if z[k] \== .nil then do x over z[k]; if k == "gaps" then gaps~append(x); else findings~append(x); end; end
    end
  end
  if what == "rate" then do
  names = .array~new
  do t over pack~lines("uk_rates")
    parse var t c "|" how "|" rate "|" src; names~append(c); r = .directory~new; r["id"] = "rate-" || c~changeStr("_", "-"); w = .directory~new; w["category"] = '= "' || c || '"'; r["when"] = w; y = .directory~new; y["treatment"] = how; y["rate"] = .RulesSay~num(rate); r["then"] = y; r["source"] = "GOV.UK, VAT rates:" src; self~must(desk~putRule("vat-gb-rate", "", .RulesSay~json(r), ""))
  end
  self~must(desk~putEndpoint('{"endpoint":"VatRate-GB","title":"The UK rate for a category","groups":["vat-gb-rate"],"parameters":[{"name":"category",' || one || names~makeString("L", '","') || '"]}],"returns":[{"name":"treatment","combine":"ANY",' || one || 'TAXED","EXEMPT"]},{"name":"rate","type":"NUMBER","combine":"ANY"}]}', "")); self~must(self~released("VatRate-GB"))
  end
  if what == "au" then do
  self~rulesOf(pack~lines("au_digital"), "gst-au-digital")
  self~must(desk~putEndpoint('{"endpoint":"VatWho-AU","title":"Who accounts for Australian GST on a digital product","groups":["gst-au-digital"],"parameters":[{"name":"sellerInBusiness",' || yes || '},{"name":"customerIn",' || one || 'AU","ELSEWHERE"]},{"name":"marketplace",' || yes || '},{"name":"customerIsBusiness",' || yes || '},{"name":"turnover","title":"Sales connected with Australia in 12 months, in A$","type":"NUMBER","min":0}],' ||,
    '"returns":[{"name":"accounts","combine":"ANY",' || one || 'SELLER","MARKETPLACE","NOT_REGISTERED","NO_GST"]},{"name":"state","combine":"ANY",' || one || 'IN_FORCE"]}]}', "")); self~must(self~released("VatWho-AU"))
  end
/* a rule of the table as it stands in one question, without the facts that chose the question; "" when it does not belong there */
::method onRoute private
  expose whose
  use strict arg t, route
  parse var route kind "-" to; parse var t id "|" when_ "|" rest; b = ""; do x over when_~makeArray(" ")
    parse var x n "=" v; if n == "supply" then do; if v \== kind then return ""; iterate; end
    if n == "deliveredTo" then do; if \v~makeArray(",")~hasItem(to) then return ""; iterate; end; b = b x; end
  n = id || "-on-" || route~lower; whose[n] = id; return n || "|" || b~strip || "|" || rest
/* the full check, or for a door the short one */
::method released private
  expose desk lazy
  use strict arg name
  if lazy then return .VatPack~quick(desk, name); return desk~release(name, "", "")

/* a table as rules: one line, one rule */
::method rulesOf private
  expose desk
  use strict arg list, group
  do t over list
    parse var t id "|" when_ "|" who "|" state "|" from "|" until_ "|" src "|"; r = .directory~new; r["id"] = id; w = .directory~new
    do x over when_~makeArray(" ")
      a = x~verify("<>=", "match"); f = x~left(a - 1); v = x~substr(a); if v~left(1) \== "=" then do; w[f] = v; iterate; end; v = v~substr(2)
      if wordpos(v, "true false") > 0 then w[f] = .RulesSay~bool(v == "true"); else if v~pos(",") > 0 then w[f] = '"' || v~changeStr(",", '","') || '"'; else w[f] = '= "' || v || '"'
    end
    r["when"] = w; y = .directory~new; y["accounts"] = who; y["state"] = state; r["then"] = y; r["source"] = src; if from \== "" then r["from"] = from; if until_ \== "" then r["until"] = until_
    self~must(desk~putRule(group, "", .RulesSay~json(r), ""))
  end
::method must private
  use strict arg z
  if z~hasIndex("error") then raise syntax 93.900 array(z["detail"]); if z["released"] \== .nil then if .RulesSay~json(z["released"]) \== "true" then raise syntax 93.900 array(.RulesSay~json(z)~left(500)); return

/* ---- the tax point ---- */
/* given: supplied (the day the goods were sent or the service was done), invoiced, payments (list of day, amount), total. Answers a list of
   day, amount, why; or text that says what is wrong. VAT Act 1994 s 6(2) to 6(5): what is paid or invoiced before counts on that day, for that
   amount; the rest on the day of supply, or on the day of an invoice within 14 days after it */
::method taxPoints class
  use strict arg given, total
  b = given["supplied"]; if b == .nil then return "supplied is missing: the day the goods were sent or the service was done"; b = self~day(b); if b == "" then return "supplied is not a day YYYY-MM-DD"
  inv = ""; if given["invoiced"] \== .nil then do; inv = self~day(given["invoiced"]); if inv == "" then return "invoiced is not a day YYYY-MM-DD"; end
  a = .array~new; if given["payments"] \== .nil then do; if \given["payments"]~isA(.Array) then return "payments is a list"
    do p over given["payments"]; if \p~isA(.Directory) then return "a payment has day and amount"; if p["day"] == .nil | p["amount"] == .nil then return "a payment has day and amount"; d = self~day(p["day"]); if d == "" then return "the day of a payment is not a day YYYY-MM-DD"; if \p["amount"]~string~datatype("N") then return "the amount of a payment is a number"; if p["amount"]~string <= 0 then return "the amount of a payment is above 0"; if d < b then a~append(d .VatMoney~said(p["amount"]~string)~right(30)); end; end
  out = .array~new; left = total
  do x over a~sort; parse var x d amount; if inv \== "" then if inv < b & inv <= d then leave; amount = min(amount, left); if amount <= 0 then leave; out~append(self~point(d, amount, "paid before the supply")); left = left - amount; end
  if left > 0 | total = 0 then select
    when inv \== "" & inv < b then out~append(self~point(inv, left, "invoiced before the supply"))
    when self~within14(b, inv) then out~append(self~point(inv, left, "invoiced within 14 days after the supply"))
    otherwise out~append(self~point(b, left, "the day of the supply"))
  end
  return out
::method within14 class private
  use strict arg b, inv
  if inv == "" then return .false; if inv < b then return .false; return date("B", inv, "S") - date("B", b, "S") <= 14
::method point class private
  use strict arg d, amount, why
  x = .directory~new; x["day"] = self~pretty(d); x["amount"] = .VatMoney~plain(amount); x["why"] = why; return x
::method day class
  use strict arg v
  return .RulesField~date(v~string)
::method pretty class
  use strict arg d
  return d~left(4) || "-" || d~substr(5, 2) || "-" || d~right(2)

/* ---- the period ---- */
/* how: MONTHLY, QUARTERLY with ends 1, 2 or 3 (the first month that a quarter ends in: 3 is March, June ...), YEARLY with ends 1 to 12 */
::method period class
  use strict arg day, how, ends = ""
  y = day~left(4); m = day~substr(5, 2) + 0; if day~pos("-") > 0 then m = day~substr(6, 2) + 0
  select
    when how == "MONTHLY" then n = 1
    when how == "QUARTERLY" then do; n = 3; if wordpos(ends, "1 2 3") = 0 then return "ends is 1, 2 or 3 for quarters: the first month of the year that one of your quarters ends in"; end
    when how == "YEARLY" then do; n = 12; if \ends~datatype("W") then return "ends is the last month of your VAT year, 1 to 12"; if ends < 1 | ends > 12 then return "ends is the last month of your VAT year, 1 to 12"; end
    otherwise return "periods is MONTHLY, QUARTERLY or YEARLY"
  end
  e = m; if n > 1 then e = m + (ends - m) // n; if e < m then e = e + n
  d = .directory~new; d["from"] = self~first(y, e - n + 1); d["to"] = self~before(self~first(y, e + 1))
  /* one month and seven days; a yearly return: two months */
  if n = 12 then d["due"] = self~before(self~first(y, e + 3)); else d["due"] = self~first(y, e + 2)~left(8) || "07"; return d
::method first class private
  use strict arg y, m
  do while m > 12; m = m - 12; y = y + 1; end; do while m < 1; m = m + 12; y = y - 1; end; return y || "-" || m~right(2, 0) || "-01"
::method before class
  use strict arg d, n = (-1)
  return self~pretty(date("S", date("B", d~changeStr("-", ""), "S") + n, "B"))

/* ---- the whole chain ---- */
::method who
  expose desk whose known asks
  use strict arg given, day = ""
  self~need("who"); f = .directory~new; do k over self~facts~makeArray(" "); if given[k] == .nil then iterate; f[k] = given[k]; if \given[k]~isA(.JsonString) & given[k]~isA(.String) then if given[k]~datatype("N") then f[k] = .RulesSay~num(given[k]); end
  /* a value that cannot be is refused at once, also when other facts are missing */
  do n over f~allIndexes~sort; d = asks[n]; v = .RulesSay~json(f[n])~strip("B", '"'); ok = .true
    select; when d["type"]~string == "BOOLEAN" then ok = wordpos(v, "true false 1 0") > 0; when d["type"]~string == "NUMBER" then do; ok = v~datatype("N"); if ok then ok = v >= 0; end; otherwise ok = d["allowed"]~string~changeStr(",", "")~makeArray(" ")~hasItem(v); end
    if \ok then return self~plain("INVALID", n, "it is" d["allowed"]); end
  /* what kind of sale it is chooses the question */
  ask = .array~new; if f["sellerInBusiness"] == .nil then ask~append("sellerInBusiness|BOOLEAN|true, false"); route = ""
  if f["supply"] == .nil then ask~append("supply|STRING|GOODS, SERVICES"); else if wordpos(f["supply"]~string, "GOODS SERVICES") = 0 then return self~plain("INVALID", "supply", "it is GOODS or SERVICES")
  else if f["supply"]~string == "SERVICES" then route = "SERVICES"
  else if f["deliveredTo"] == .nil then ask~append("deliveredTo|STRING|GB, NI, EU, OUTSIDE_UK"); else if wordpos(f["deliveredTo"]~string, "GB NI EU OUTSIDE_UK") = 0 then return self~plain("INVALID", "deliveredTo", "it is GB, NI, EU or OUTSIDE_UK"); else route = "GOODS-" || f["deliveredTo"]~string
  if route == "" then do; z = self~plain("CLARIFY"); do t over ask; parse var t n "|" y "|" v; x = .directory~new; x["parameter"] = n; x["type"] = y; x["allowed"] = v; z["missing"]~append(x); end; return z; end
  if route == "GOODS-OUTSIDE_UK" then return self~plain("GAP")
  /* facts are missing when no rule holds yet and some can still hold: the table says which. The desk would find the same with far more work */
  may = self~matters(f, day); if may \== .nil then if may~items > 0 then do; z = self~plain("CLARIFY"); if may~hasItem("sellerInBusiness") then z["missing"]~append(asks["sellerInBusiness"]); do x over may~sort; if x \== "sellerInBusiness" then z["missing"]~append(asks[x]); end; return z; end
  g = .directory~new; do x over known[route]; if f[x] \== .nil then g[x] = f[x]; end
  z = desk~call("VatWho-" || route, .RulesSay~json(g), "", "dev", "", "", day)
  if z["status"] == "DECIDED" then do y over z["because"]; if y["rule"] \== .nil then if whose[y["rule"]~string] \== .nil then y["rule"] = whose[y["rule"]~string]; end; return z
/* an answer that needs no rule */
::method plain private
  use strict arg status, field = "", why = ""
  z = .directory~new; z["status"] = status; z["missing"] = .array~new; z["invalid"] = .array~new; z["because"] = .array~new; if field \== "" then do; x = .directory~new; x["field"] = field; x["why"] = why; z["invalid"]~append(x); end; return z
/* what a rule has to say with its answer */
::method noteOf private
  expose table
  use strict arg z
  do t over table; parse var t id "|" . "|" . "|" . "|" . "|" . "|" . "|" note; do y over z["because"]; if y["rule"] \== .nil then if y["rule"]~string == id then return note; end; end
  return ""
/* the facts that a rule still wants which the known facts leave possible; .nil when a rule holds already */
::method matters private
  expose table
  use strict arg f, day
  out = .array~new; d = day
  do t over table
    parse var t . "|" when_ "|" . "|" . "|" from "|" until_ "|"; if d \== "" then do; if from \== "" & d < from then iterate; if until_ \== "" & d > until_ then iterate; end
    ok = .true; mine = .array~new
    do x over when_~makeArray(" ")
      n = x~left(x~verify("<>=", "match") - 1); mine~append(n); if f[n] == .nil then iterate; v = .RulesSay~json(f[n])~strip("B", '"')
      select; when x~pos("<=") > 0 then do; parse var x "<=" y; if v~datatype("N") then if v > y then ok = .false; end; when x~pos(">") > 0 then do; parse var x ">" y; if v~datatype("N") then if v <= y then ok = .false; end; otherwise do; parse var x "=" y; if \y~makeArray(",")~hasItem(v) then ok = .false; end; end
    end
    if ok then do; full = .true; do n over mine; if f[n] == .nil then full = .false; end; if full then return .nil; end
    if ok then do n over mine; if f[n] == .nil then if \out~hasItem(n) then out~append(n); end
  end
  return out
/* a digital thing that delivers itself (a card, a download), sold by somebody established in neither country. given: buyerIn (GB, NI or a country by its
   two letters), viewerIn, buyerIsBusiness, buyerVatNumber, marketplace, turnoverAU, day. Who opens it does not count: the consumer is the one who buys */
::method digital
  expose desk
  use strict arg g, today = ""
  self~need("au")
  if g["buyerIn"] == .nil then return self~no("buyerIn is missing: the country where the one who pays usually lives"); b = g["buyerIn"]~string~upper; if b == "UK" then b = "GB"; if b~length \= 2 then return self~no("buyerIn is a country by its two letters"); day = today; if g["day"] \== .nil then day = g["day"]~string
  a = .directory~new; a["status"] = "DONE"; a["buyerIn"] = b; a["countries"] = .array~new; a["warnings"] = .array~new
  f = .directory~new; f["supply"] = "SERVICES"; f["serviceKind"] = "DIGITAL"; if g["sellerInBusiness"] \== .nil then f["sellerInBusiness"] = g["sellerInBusiness"]; if wordpos(b, "GB NI") > 0 then f["customerIn"] = b; else f["customerIn"] = "OUTSIDE_UK"; if g["buyerIsBusiness"] \== .nil then f["customerIsBusiness"] = g["buyerIsBusiness"]; if g["buyerVatNumber"] \== .nil then f["customerVatNumber"] = g["buyerVatNumber"]; if g["marketplace"] \== .nil then f["marketplace"] = g["marketplace"]
  if g["buyerUKOffice"] \== .nil then f["customerUKOffice"] = g["buyerUKOffice"]; if g["viewerIn"] \== .nil then do; v = g["viewerIn"]~string~upper; f["usedInUK"] = .RulesSay~bool(wordpos(v, "GB UK NI") > 0); end
  private = .false; if g["buyerIsBusiness"] \== .nil then private = wordpos(.RulesSay~json(g["buyerIsBusiness"]), "false 0") > 0
  a["countries"]~append(self~country("GB", "UK VAT", self~who(f, day), "20"))
  q = .directory~new; if g["sellerInBusiness"] \== .nil then q["sellerInBusiness"] = g["sellerInBusiness"]; if b == "AU" then q["customerIn"] = "AU"; else q["customerIn"] = "ELSEWHERE"; if g["buyerIsBusiness"] \== .nil then q["customerIsBusiness"] = g["buyerIsBusiness"]; if g["marketplace"] \== .nil then q["marketplace"] = g["marketplace"]; if g["turnoverAU"] \== .nil then q["turnover"] = .RulesSay~num(g["turnoverAU"]~string)
  a["countries"]~append(self~country("AU", "Australian GST", desk~call("VatWho-AU", .RulesSay~json(q), "", "dev", "", "", day), "10"))
  if wordpos(b, "GB NI AU") = 0 then do; a["status"] = "NOT_CHECKED"; a["warnings"]~append("There is no table for" b || ". Its own tax can be due"); end
  do c over a["countries"]; if c["answer"] == "NEEDS" then a["status"] = "NEEDS"; else if c["answer"] == "GAP" & a["status"] == "DONE" then a["status"] = "GAP"; end
  if private & g["viewerIn"] \== .nil then a["warnings"]~append("Where it is opened (" || g["viewerIn"]~string || ") does not count for a private buyer: the rule of use and enjoyment is for business customers (HMRC manual VATPOSS15500). For a business it counts")
  a["warnings"]~append("Keep what shows where the buyer lives, such as the billing address and the IP address"); return a
::method country private
  use strict arg c, tax, z, rate
  d = .directory~new; d["country"] = c; d["tax"] = tax; d["charge"] = .RulesSay~bool(.false)
  select
    when z["status"] == "DECIDED" then do; d["answer"] = z["result"]["accounts"]~string; d["source"] = z["because"][1]["source"]; d["state"] = z["result"]["state"]; if d["answer"] == "SELLER" then do; d["charge"] = .RulesSay~bool(.true); d["rate"] = .RulesSay~num(rate); end; end
    when z["status"] == "CLARIFY" then do; d["answer"] = "NEEDS"; d["missing"] = z["missing"]; end
    otherwise do; d["answer"] = "GAP"; if z~hasIndex("error") then d["why"] = z["detail"]; else if z["invalid"]~items > 0 then do; d["answer"] = "INVALID"; d["why"] = z["invalid"][1]["field"] || ":" z["invalid"][1]["why"]; end; else d["why"] = "the sources that were read do not say"; end
  end
  return d
/* the text of a request to the text of an answer: what a door calls */
::method answer
  use strict arg text
  signal on syntax name bad
  g = .json~new~fromJson(text); signal off syntax
  if \g~isA(.Directory) then return .RulesSay~json(self~no("the request is a JSON object")); if g["buyerIn"] \== .nil then return .RulesSay~json(self~digital(g)); return .RulesSay~json(self~sale(g))
bad:
  return .RulesSay~json(self~no("the request is not JSON"))
/* a sale, and what the answer hangs on: an agent that fills in a fact which the seller did not give shall see what it does */
::method sale
  expose taken
  use strict arg g
  taken = .directory~new; a = self~sold(g); u = .array~new; do k over g~allIndexes~sort; if wordpos(k, self~facts self~others) = 0 then u~append(k); end; if u~items > 0 then a["notKnown"] = u
  if taken~items > 0 then do; h = .directory~new; do k over g~allIndexes; h[k] = g[k]; end; do k over taken~allIndexes; h[k] = taken[k]; end; g = h; if a["status"]~string \== "INVALID" then a["taken"] = self~class~told(taken); end
  if a["status"]~string == "DONE" & a["accounts"] \== .nil then do; l = self~rests(g, a["accounts"]~string, a["parts"][1]["taxPoint"]~string); if l~items > 0 then do; a["restsOn"] = l; a["confirm"] = self~class~confirm; end; end; return a
::constant others "lines prices supplied invoiced payments registeredFrom periods ends method deliveredToCountry sellerEstablishedInUK"
/* what followed from the other facts, so that nobody has to ask for it */
::method told class
  use strict arg taken
  l = .array~new; if taken["customerVatNumber"] \== .nil then l~append("customerVatNumber false: the customer is no business"); if taken["value"] \== .nil then l~append("value" taken["value"]~string || ": the lines without VAT. When other goods travel in the same consignment, give the value of all"); return l
::constant confirm "This holds only when the seller said each fact in restsOn himself. If you filled one in, you have no answer yet: do not give him the amount, say what is open and ask him."
::method rests private
  use strict arg g, who, day
  out = .array~new; f = .directory~new; do k over self~facts~makeArray(" "); if g[k] \== .nil then f[k] = g[k]; end
  do t over .array~of("sellerInBusiness", "marketplace", "exciseOrGift", "customerVatNumber", "customerIsBusiness", "goldAtMetalValue", "sentFromHome", "sellerRegistered", "customerUKOffice", "usedInUK", "goodsAt GB NI EU ELSEWHERE", "serviceKind GENERAL DIGITAL LAND EVENT RESTAURANT OTHER", "value")
    n = t~word(1); if f[n] == .nil then iterate; now = .RulesSay~json(f[n])~strip("B", '"'); if now == "1" & n \== "value" then now = "true"; if now == "0" & n \== "value" then now = "false"; others = t~subWord(2)
    if n == "value" then do; if \now~datatype("N") then iterate; if now > 135 then others = "135"; else others = "135.01"; end; else if others == "" then others = word("true false", 1 + (now == "true"))
    o = .array~new; do v over others~makeArray(" "); if v == now then iterate; h = f~copy; if n == "value" then h[n] = .RulesSay~num(v); else if wordpos(v, "true false") > 0 then h[n] = .RulesSay~bool(v == "true"); else h[n] = v
      z = self~who(h, day); w = z["status"]~string; if w == "DECIDED" then w = z["result"]["accounts"]~string; else if w == "CLARIFY" then w = "MORE_FACTS_NEEDED"; else if w == "INVALID" then iterate; else w = "NOT_COVERED"; if w == who then iterate
      if n == "value" then v = word("above up-to", 1 + (now > 135)) || "-135"; x = .directory~new; x["if"] = v; x["accounts"] = w; o~append(x); end
    if o~items > 0 then do; x = .directory~new; x["fact"] = n; x["used"] = f[n]; x["otherwise"] = o; out~append(x); end; end
  return out
::method sold private
  expose desk pack rates taken
  use strict arg g
  self~need("rate"); if g["customerIsBusiness"] \== .nil & g["customerVatNumber"] == .nil then if wordpos(.RulesSay~json(g["customerIsBusiness"]), "false 0") > 0 then do; taken["customerVatNumber"] = .RulesSay~bool(.false); h = .directory~new; do k over g~allIndexes; h[k] = g[k]; end; g = h; g["customerVatNumber"] = taken["customerVatNumber"]; end
  if g["lines"] == .nil then return self~no("lines is missing"); if \g["lines"]~isA(.Array) then return self~no("lines is a list"); if g["lines"]~items > .VatPack~mostLines then return self~no("more than" .VatPack~mostLines "lines")
  prices = "NET"; if g["prices"] \== .nil then prices = g["prices"]~string; if wordpos(prices, "NET GROSS") = 0 then return self~no("prices is NET or GROSS"); if g["sellerEstablishedInUK"] \== .nil then if .RulesSay~json(g["sellerEstablishedInUK"]) \== "false" & g["sellerEstablishedInUK"]~string \== "0" then return self~no("these rules are for a seller who is not established in the UK")
  to = ""; if g["deliveredTo"] \== .nil then to = g["deliveredTo"]~string; base = ""; if g["sellerBase"] \== .nil then base = g["sellerBase"]~string
  if wordpos(base, "NI GB") > 0 & to \== "EU" then return self~no("sellerBase NI and GB are for goods that go from Northern Ireland to the EU. The other rules are for a seller who is not established in the UK")
  land = ""; if to == "EU" & g["deliveredToCountry"] \== .nil then do; land = g["deliveredToCountry"]~string~upper; if land == "GR" then land = "EL"; if \pack~isState(land) then return self~no("deliveredToCountry is an EU country by its two letters"); end
  a = .directory~new; a["status"] = "DONE"; a["sources"] = .array~new; a["warnings"] = .array~new; lines = .array~new; a["rates"] = .array~new; taxed = .array~new; exempt = .array~new
  do i = 1 to g["lines"]~items
    l = g["lines"][i]; if \l~isA(.Directory) then return self~no("line" i "is an object with price, quantity and category"); if l["category"] == .nil then return self~no("line" i "has no category")
    c = l["category"]~string; if rates~hasIndex(c) then z = rates[c]; else z = desk~call("VatRate-GB", '{"category":' || .RulesSay~quoted(c) || '}', "", "dev"); if z["status"] == "DECIDED" then rates[c] = z; if z["status"] \== "DECIDED" then return self~no("line" i || ": the category is not known:" l["category"]~string)
    x = .directory~new; x["price"] = l["price"]; if l["quantity"] \== .nil then x["quantity"] = l["quantity"]; x["rate"] = z["result"]["rate"]; if z["result"]["treatment"]~string == "EXEMPT" then exempt~append(x); else taxed~append(x); lines~append(x); y = .directory~new; y["category"] = l["category"]; y["treatment"] = z["result"]["treatment"]; y["rate"] = z["result"]["rate"]; a["rates"]~append(y); self~cite(a, z)
  end
  /* gold for its metal value has a scheme of its own, so such a sale holds nothing else. Without gold nobody is asked */
  gold = 0; do l over g["lines"]; if l["category"]~string == "GOLD" then gold = gold + 1; end; melt = .false; if g["goldAtMetalValue"] \== .nil then melt = .RulesSay~json(g["goldAtMetalValue"]) == "true" | g["goldAtMetalValue"]~string == "1"
  if melt & gold = 0 then return self~no("goldAtMetalValue is for lines of the category GOLD, and there is none"); if melt & gold < g["lines"]~items then return self~no("gold that is sold for its metal value goes on a sale of its own: the other lines follow other rules")
  plain = gold = 0; if g["goldAtMetalValue"] == .nil & g["customerVatNumber"] \== .nil then if .RulesSay~json(g["customerVatNumber"]) == "false" then plain = .true
  if plain then do; h = .directory~new; do k over g~allIndexes; h[k] = g[k]; end; g = h; g["goldAtMetalValue"] = .RulesSay~bool(.false); end
  t = .VatMoney~problem(lines); if t \== "" then return self~no(t)
  total = 0; do l over lines; q = 1; if l["quantity"] \== .nil then q = l["quantity"]~string; if q <= 0 | l["price"]~string < 0 then return self~no("a sale has prices and quantities that are not below 0. A credit note is not there yet"); total = total + .VatMoney~to(l["price"]~string * q, 0.01); end
  /* the VAT that would be due, to know what a payment covers */
  seller = "INVOICE_TRADER"; if prices == "GROSS" then seller = "RETAILER"; method = "TOTAL_NEAREST"; if g["method"] \== .nil then method = g["method"]~string; ok = pack~ukMethods(seller); if \ok~hasItem(method) then return self~no("the method" method "is not permitted for" seller || ". Permitted:" ok~makeString("L", ", "))
  vat = 0; if taxed~items > 0 then vat = .VatUk~totals(method, taxed, seller, prices)[1]
  gross = total; if prices == "NET" then gross = total + vat; if gross = 0 then return self~no("the sale is 0")
  if g["value"] == .nil & g["supply"]~string == "GOODS" then do; taken["value"] = .RulesSay~num(.VatMoney~said(gross - vat)); h = .directory~new; do k over g~allIndexes; h[k] = g[k]; end; g = h; g["value"] = taken["value"]; end
  /* goods outside the UK up to 135 pounds, and sales of a marketplace, count at the point of sale */
  when_ = g; scheme = .false; if melt & g["customerVatNumber"] \== .nil & g["sellerInBusiness"] \== .nil then scheme = .RulesSay~json(g["customerVatNumber"]) == "true" & .RulesSay~json(g["sellerInBusiness"]) == "true" & wordpos(g["goodsAt"]~string, "GB NI") > 0 & wordpos(to, "GB NI") > 0
  if scheme then do; when_ = .directory~new; when_["supplied"] = g["supplied"]; end   /* VAT Act 1994 s 55(4): only the day of the supply counts */
  if g["supplied"] == .nil then do; z = self~who(g); d = .directory~new; d["status"] = "NEEDS"; x = .directory~new; x["parameter"] = "supplied"; x["type"] = "DATE"; x["allowed"] = "YYYY-MM-DD"; x["title"] = "The day the goods were sent or the service was done"; d["missing"] = .array~of(x)
    if z["status"] == "CLARIFY" then do y over z["missing"]; d["missing"]~append(y); end; d["why"] = "the answer depends on these facts. Ask the seller, and do not assume them"; return d; end
  points = self~class~taxPoints(when_, gross); if points~isA(.String) then return self~no(points)
  a["parts"] = .array~new; note = ""; who = ""; state = "IN_FORCE"
  do p over points
    z = self~who(g, p["day"]); if z["status"] == "CLARIFY" then do; d = .directory~new; d["status"] = "NEEDS"; d["missing"] = z["missing"]; d["why"] = "the answer depends on these facts. Ask the seller, and do not assume them"; return d; end
    if z["status"] \== "DECIDED" then do; if z~hasIndex("error") then return self~no(z["detail"]); d = self~no("the rules that were read do not say who accounts for the VAT here. Ask an adviser or HMRC"); d["status"] = z["status"]; if z["invalid"]~items > 0 then d["why"] = z["invalid"][1]["field"] || ":" z["invalid"][1]["why"]; return d; end
    w = z["result"]["accounts"]~string; if who == "" then who = w; if w \== who then return self~no("the law changes between the tax points of this sale (" || who "and then" w || "). Rules for a sale that spans the change were not published yet"); if z["result"]["state"]~string == "ANNOUNCED" then state = "ANNOUNCED"; self~cite(a, z); note = self~noteOf(z)
  end
  a["accounts"] = who; a["charge"] = .RulesSay~bool(who == "SELLER"); a["state"] = state; if state == "ANNOUNCED" then a["warnings"]~append("This rests on a change that was announced and was not law on 27 December 2026")
  if note \== "" then a["note"] = note
  if \(g["supply"]~string == "SERVICES") & wordpos(g["goodsAt"]~string, "EU ELSEWHERE") > 0 & who == "SELLER" then a["warnings"]~append("VAT on these goods is due at the point of sale. Give the day the order was accepted and paid as supplied")
  if who == "SELLER_ABROAD" then return self~abroad(a, g, land, prices, points)
  if who \== "SELLER" & who \== "NO_UK_VAT" & taxed~items = 0 then do; a["vat"] = "0.00"; a["says"] = "everything here is exempt: no VAT, also when it is imported"; do p over points; x = .directory~new; x["taxPoint"] = p["day"]; x["why"] = p["why"]; a["parts"]~append(x); end; return a; end
  if scheme & who == "CUSTOMER" then do; a["customerVat"] = .VatMoney~said(vat); if g["registeredFrom"] == .nil then a["register"] = "YES"; end
  if who \== "SELLER" then do
    a["vat"] = "0.00"; if prices == "GROSS" & who \== "NO_UK_VAT" then a["warnings"]~append("The prices were given with VAT in them, and this seller charges none")
    select; when who == "CUSTOMER" then do; a["says"] = "charge no VAT: the customer accounts for it"; if note == "" then a["invoiceNote"] = "Reverse charge: customer to account for VAT to HMRC"; end; when who == "MARKETPLACE" then a["says"] = "charge no VAT: the marketplace accounts for it"; when who == "IMPORT" then a["says"] = "charge no VAT on this sale: import VAT is due when the goods come in. Who imports them pays it"; when note \== "" then a["says"] = "no UK VAT is due"; otherwise a["says"] = "no UK VAT is due: the service is supplied where the seller belongs. Another country can want its own"; end
    do p over points; x = .directory~new; x["taxPoint"] = p["day"]; x["why"] = p["why"]; a["parts"]~append(x); end; return a
  end
  if taxed~items = 0 then do; a["says"] = "everything here is exempt: no VAT, and exempt sales alone give no duty to register"; a["charge"] = .RulesSay~bool(.false); end; else if vat = 0 then a["says"] = "the rate is 0: charge nothing, and put the sale into the return"; else a["says"] = "charge VAT and account for it"
  a["method"] = method; a["vat"] = .VatMoney~said(vat); a["gross"] = .VatMoney~said(gross); a["net"] = .VatMoney~said(gross - vat)
  amounts = .array~new; do p over points; amounts~append(p["amount"]); end; shares = .VatMoney~share(vat, amounts); from = ""; if g["registeredFrom"] \== .nil then do; from = self~class~day(g["registeredFrom"]); if from == "" then return self~no("registeredFrom is not a day YYYY-MM-DD"); from = self~class~pretty(from); end
  do i = 1 to points~items
    p = points[i]; x = .directory~new; x["taxPoint"] = p["day"]; x["why"] = p["why"]; x["gross"] = .VatMoney~said(p["amount"]); x["vat"] = .VatMoney~said(shares[i])
    if from \== "" & from <= p["day"] & g["periods"] \== .nil then do; e = ""; if g["ends"] \== .nil then e = g["ends"]~string; y = self~class~period(p["day"], g["periods"]~string, e); if y~isA(.String) then return self~no(y); if y["from"] < from then y["from"] = from; x["period"] = y; end
    a["parts"]~append(x)
  end
  first = points[1]["day"]
  if taxed~items > 0 then do
    if from == "" & base == "NI" then a["register"] = "DONE"
    else if from == "" then do; a["register"] = "YES"; a["registerBy"] = self~class~before(first, 30); a["warnings"]~append("A seller without an establishment in the UK has no threshold: he must register within 30 days of the first taxable sale. If all his sales are at 0% he can ask for an exemption"); if \a["sources"]~hasItem("HMRC manual VATREG37050") then a["sources"]~append("HMRC manual VATREG37050"); end
    else if from > first then do; a["register"] = "TOO_LATE"; a["warnings"]~append("The tax point" first "is before the registration of" from || ". Tell HMRC: the registration has to begin with the first taxable sale"); end
    else do; a["register"] = "DONE"; if g["periods"] == .nil then a["warnings"]~append("Give periods (MONTHLY, QUARTERLY or YEARLY) and ends to get the VAT period. They are on the registration certificate"); end
  end
  return a
/* the VAT of another country is due: its rates, and the request that works out the amount. No UK amount goes with it */
::method abroad private
  expose pack
  use strict arg a, g, land, prices, points
  if land == "" then do; d = .directory~new; d["status"] = "NEEDS"; x = .directory~new; x["parameter"] = "deliveredToCountry"; x["type"] = "STRING"; x["allowed"] = "an EU country by its two letters"; d["missing"] = .array~of(x); d["why"] = "the answer depends on these facts"; return d; end
  r = pack~ratesOf(land); a["charge"] = .RulesSay~bool(.true); a["country"] = land; a["currency"] = r["currency"]; a["standardRate"] = .RulesSay~num(r["standard"]); o = .array~new; do x over r["others"]; o~append(.RulesSay~num(x)); end; a["otherRates"] = o; a~remove("rates")
  a["says"] = "charge the VAT of" land || ", and no UK VAT"; a["sources"]~append("Your Europe (European Commission), VAT rates, 13 July 2026"); plain = .true; do l over g["lines"]; if l["category"]~string \== "STANDARD" then plain = .false; end
  if plain then do
    q = .directory~new; q["country"] = land; q["prices"] = prices; b = .array~new; do l over g["lines"]; x = .directory~new; x["price"] = l["price"]; if l["quantity"] \== .nil then x["quantity"] = l["quantity"]; x["rate"] = .RulesSay~num(r["standard"]); b~append(x); end; q["lines"] = b
    n = .directory~new; n["kind"] = "invoice"; n["request"] = q; a["next"] = n; a["warnings"]~append("The request in next gives the amount. Put the prices into it in" r["currency"])
  end; else a["warnings"]~append("Which goods have a lower rate is for" land "to say, and the UK categories do not hold there. Nothing was read about that")
  do p over points; x = .directory~new; x["taxPoint"] = p["day"]; x["why"] = p["why"]; a["parts"]~append(x); end; return a
::method cite private
  use strict arg a, z
  do y over z["because"]; if \a["sources"]~hasItem(y["source"]~string) then a["sources"]~append(y["source"]~string); end
::method no private
  use strict arg t
  d = .directory~new; d["status"] = "INVALID"; d["why"] = t; return d
