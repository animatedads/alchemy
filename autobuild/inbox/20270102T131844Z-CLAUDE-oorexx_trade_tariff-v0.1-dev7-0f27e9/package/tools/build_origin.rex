/* build_origin.rex -- rexx tools/build_origin.rex ROO DATA : schemes of preference and their product rules of origin, from HMRC's Trade Tariff service.
 *  ROO has schemes_uk.json and schemes_eu.json (each scheme as rules_of_origin_schemes answers it for one of its countries) and rules_SCHEME.json, made by
 *  tools/harvest_origin.py. Codes of a heading that were not asked get the rules of its first code: the harvest asked all where the first and the last differ.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
-- the files must hold their letters as they are (UTF-8), not as \u00e9: json.cls makes one byte of that
parse arg roo to .; if to == "" then do; say "rexx tools/build_origin.rex ROO DATA"; exit 1; end
tab = "09"x; a = .Array~new; have = .Set~new; hand = .StringTable~new; order = .Array~new
/* what was settled by hand: which list a scheme has and where that is from, its countries, schemes that HMRC does not list, and why a list is not here */
do z over lines(.File~new(.context~package~name)~absoluteFile~parentFile~string"/origin_by_hand.tsv"); parse var z p (tab) k (tab) rest; if p == "" then iterate; hand[p"/"k] = rest; order~append(p"/"k); end
do f over files(roo"/rules_*.json"); parse value f~substr(f~lastPos("/") + 1) with "rules_" k ".json"; have~put(k); end
do place over .Array~of("UK", "EU")
  d = .json~new~fromJson(slurp(roo"/schemes_"place~lower".json"))
  do k over d~allIndexes~sort
    v = d[k]; s = v["full"]; if s == .nil then s = v["s"]; inc = .StringTable~new; do x over v["inc"]; inc[x["type"] || "/" || x["id"]] = x["attributes"]; end
    t = s["attributes"]; r = s["relationships"]; c = ""; do x over t["countries"]; if x~length = 2 then c = c x; end; c = c~changeStr("XS", "XS RS")
    /* the agreement of the UK and the EU, seen from the EU: the other side is the UK */
    if place == "EU" & k == "eu" then c = "GB"
    p = ""; do x over list(r, "proofs"); y = inc["rules_of_origin_proof/" || x["id"]]; if y == .nil then iterate; u = y["url"]; if u == .nil then u = ""; p = p || "|" || clean(y["summary"]) || "@" || u; end
    l = ""; do x over list(r, "links"); y = inc["rules_of_origin_link/" || x["id"]]; if y == .nil then iterate; if y["source"] \== "scheme" then iterate; l = l || "|" || clean(y["text"]) || "@" || y["url"]; end
    o = ""; if r["origin_reference_document"] \== .nil then do; y = inc["rules_of_origin_origin_reference_document/"r["origin_reference_document"]["data"]["id"]]; if y \== .nil then if y["ord_title"] \== .nil then o = clean(y["ord_title"])", version" y["ord_version"]"," y["ord_date"]; end
    u = 0; if t["unilateral"] \== .nil then u = 1; h = ""; if have~hasIndex(k) & (place == "UK" | k == "eu") then h = k   -- one annex for both sides
    title = clean(t["title"]); source = ""; if h \== "" then source = "hmrc-uk"; why = ""
    if hand~hasIndex(place"/"k) then do; parse value hand[place"/"k] with h2 (tab) source (tab) c2 (tab) t2 (tab) l2 (tab) why; hand~remove(place"/"k); h = h2; if h == "-" then h = ""; if c2 \== "" then c = c2; if t2 \== "" then title = t2; if l2 \== "" then l = l"|"l2; end
    if h \== "" & \have~hasIndex(h) then do; say place k": no rules_"h".json"; exit 1; end
    a~append(.Array~of(place, k, title, c~space, u, p~substr(2), l~substr(2), o, h, source, why)~makeString("L", tab))
  end
end
do z over order; if \hand~hasIndex(z) then iterate; parse var z place "/" k; parse value hand[z] with h (tab) source (tab) c (tab) title (tab) l (tab) why; if title == "" then do; say z "is not in the source and has no title"; exit 1; end; if h == "-" then h = ""; else if \have~hasIndex(h) then do; say z": no rules_"h".json"; exit 1; end
  a~append(.Array~of(place, k, title, c~space, (k == "gsp-eba") | (k == "united-states") | (k == "armenia") , "", l, "", h, source, why)~makeString("L", tab)); end
call write to"/origin.tsv", "place"tab"scheme"tab"title"tab"countries"tab"oneSided"tab"proofs"tab"links"tab"document"tab"rules"tab"source"tab"why", a; say a~items "schemes"
call write to"/origin_gaps.tsv", "place"tab"country"tab"lines with a lower rate", gaps()
six = .StringTable~new; do z over lines(to"/codes.tsv"); parse var z . (tab) c (tab) sf (tab); if sf == "80" & c~substr(3, 2) \== "00" & c~left(2) << "98" then do; h = c~left(4); if \six~hasIndex(h) then six[h] = .Set~new; if c~substr(5, 2) \== "00" then six[h]~put(c~left(6)); end; end
/* one file for each scheme, read only when somebody asks for that scheme: lines T (a text: number, words), S (a set: number, range,
   part, rules as last day@text+notes) and H (a heading: its sets, and the codes
   that have others). "=" : every code of the heading was asked; "~" : the codes between the first and the last were not. */
address system 'mkdir -p "'to'/origin" && rm -f "'to'"/origin/*.tsv'; total = 0
do k over have~allIndexes~sort
  sets = .StringTable~new; setList = .Array~new; texts = .StringTable~new; textList = .Array~new; heads = .Array~new
  d = .json~new~fromJson(slurp(roo"/rules_"k".json")); asked = 0; filled = 0; none = 0
  do h over six~allIndexes~sort
    l = six[h]~allIndexes~sort; if l~items = 0 then l = .Array~of(h"00"); first = .nil; of = .StringTable~new; count = .StringTable~new; how = "="; best = ""
    do c over l
      x = d[c]; if x == .nil then do; if first == .nil then do; say k h "was not asked"; exit 1; end; n = first; how = "~"; filled = filled + 1; end
      else do; asked = asked + 1; n = ""; do y over x; n = n number(y); end; n = n~strip; if first == .nil then first = n; end
      if n == "" then none = none + 1; of[c] = n; q = "s"n; if count~hasIndex(q) then count[q] = count[q] + 1; else count[q] = 1
    end
    top = 0; do q over count~allIndexes~sort; if count[q] > top then do; top = count[q]; best = q~substr(2); end; end
    e = ""; do c over l; if of[c] \== best then e = e || ";" || c || "=" || of[c]; end
    heads~append("H"tab || h || tab || how || tab || best || tab || e~substr(2))
  end
  out = .Array~new; do i = 1 to textList~items; out~append("T"tab || i || tab || textList[i]); end; do z over setList; out~append("S"tab || z); end; out~appendAll(heads); call write to"/origin/"k".tsv", "line"tab"number or heading"tab"range or how"tab"part or sets"tab"rules or codes with others", out; total = total + setList~items
  say k":" asked "codes asked," filled "like the first of their heading," none "without a rule," setList~items "sets"
end
say total "sets of rules"
exit 0
/* countries for which the tariff list has lower rates and no scheme here: then it must not be said that origin gives nothing */
gaps: procedure expose a to tab
  out = .Array~new
  do q over .Array~of("UK|", "EU|/eu"); parse var q place "|" d; n = .StringTable~new; seen = .Set~new
    do r over a; parse var r p (tab) . (tab) . (tab) c (tab); if p == place then do k over c~makeArray(" "); seen~put(k); end; end
    s = .Stream~new(to || d"/measures.tsv"); x = s~open("read")
    do while s~lines > 0; z = s~lineIn; parse var z . (tab) type (tab) area (tab); if wordPos(type, "142 143 145 146") = 0 then iterate; if n~hasIndex(area) then n[area] = n[area] + 1; else n[area] = 1; end; s~close
    do z over lines(to || d"/areas.tsv"); parse var z k (tab) . (tab) . (tab) g; if k~length \= 2 | seen~hasIndex(k) | wordPos(k, "GB XI EU") > 0 then iterate; t = 0; do x over (k g)~space~makeArray(" "); if n~hasIndex(x) then t = t + n[x]; end; if t > 0 then out~append(place || tab || k || tab || t); end
  end
  return out
number: procedure expose sets setList texts textList tab
  use arg y; sub = y[2]; if sub == .nil then sub = ""; r = ""
  /* the source cuts a list into pieces: "not less than: - a) 30% ..." and then "- b) 40% ...". A piece belongs to the rule before it */
  whole = .Array~new; do z over y[3]; t = clean(z[1]~string); t = days(t); if whole~items > 0 & (t~left(2) == "- " | t~left(1)~matchChar(1, xrange("lower"))) then whole[whole~last][1] = whole[whole~last][1] t; else whole~append(.Array~of(t, z[3])); end
  do z over whole; f = ""; if z[2] \== .nil then do q over z[2]; w = clean(q~string); if w \== "" then f = f"+"textOf(w); end; t = z[1]~changeStr("|", "/")
    /* an alternative that ends on a day keeps that day: "... (until 31 December 2023)". Two rules can stand in one text */
    do forever; e = t~pos("(until "); if e = 0 then leave; h = t~pos(")", e); parse value t~substr(e + 7, h - e - 7) with dd mm yy .; if \dd~dataType("W") | \yy~dataType("W") then do; say "a day that cannot be read:" t; exit 1; end
      b = t~left(e - 1)~lastPos(". A maximum"); if b > 0 then do; r = r || "|@" || textOf(t~left(b)) || f; t = t~substr(b + 2); e = e - b - 1; h = h - b - 1; end
      r = r || "|" || date("I", dd mm~left(3) yy, "N") || "@" || textOf(t~left(e - 1)~strip) || f; t = t~substr(h + 1)~strip("L", ".")~strip; end
    if t \== "" then r = r || "|@" || textOf(t) || f; end
  t = clean(y[1]~string) || tab || clean(sub~string) || tab || r~substr(2); if \sets~hasIndex(t) then do; setList~append(setList~items + 1 || tab || t); sets[t] = setList~items; end; return sets[t]
/* other ways in which the source writes a last day; one that is not known stops the build */
days: procedure
  parse arg t
  do forever; p = t~pos("(*for the period from "); if p = 0 then leave; e = t~pos(")", p); u = t~pos("until ", p); if u = 0 | u > e then leave; t = t~left(p - 1) || "("t~substr(u, e - u)~strip("T", "*") || t~substr(e); end
  p = t~pos(" This rule shall apply until "); if p > 0 then do; d = t~substr(p + 29)~changeStr(".", ""); if d~words = 3 then do; t = t~left(p - 1) "(until" d")"; return t; end; if d~length \= 8 | \d~dataType("W") then do; say "a day that cannot be read:" t; exit 1; end; t = t~left(p - 1) "(until" d~left(2)+0 word("January February March April May June July August September October November December", d~substr(3, 2)) d~right(4)")"; end
  w = t~changeStr("(until ", ""); do i = 1 to w~words; if w~word(i)~lower == "until" & w~word(i + 1)~left(1)~datatype("W") then do; say "a day that cannot be read:" t; exit 1; end; end
  return t
textOf: procedure expose texts textList
  parse arg t; if \texts~hasIndex(t) then do; textList~append(t); texts[t] = textList~items; end; return texts[t]
list: procedure
  use arg r, k; if r[k] == .nil then return .Array~new; if r[k]["data"] == .nil then return .Array~new; return r[k]["data"]
/* in front of the @ the last day of an alternative, or nothing. How alternatives join ("or") is not kept: the source has no other way */
/* markdown to plain words: [heading 8507](/headings/8507), **45%**, {{EXW}} */
clean: procedure
  parse arg t; t = t~changeStr("&nbsp;", " ")~changeStr("**", "")
  do forever; q = t~pos("]("); if q = 0 then leave; b = t~lastPos("[", q); e = t~pos(")", q); if b = 0 | e = 0 then leave; t = t~left(b - 1) || t~substr(b + 1, q - b - 1) || t~substr(e + 1); end
  do forever; q = t~pos("{{"); if q = 0 then leave; e = t~pos("}}", q); if e = 0 then leave; t = t~left(q - 1) || t~substr(e + 2); end
  do forever; q = t~pos("<"); if q = 0 then leave; e = t~pos(">", q); if e = 0 then leave; t = t~left(q - 1) t~substr(e + 1); end
  return t~translate("    ", "090A0D00"x)~changeStr("C2A0"x, " ")~changeStr("E280AF"x, " ")~space
slurp: procedure
  parse arg f; s = .Stream~new(f); x = s~open("read"); t = s~charIn(1, s~chars); s~close; return t
files: procedure
  parse arg mask; call SysFileTree mask, "f.", "FO"; a = .Array~new; do i = 1 to f.0; a~append(f.i); end; return a
lines: procedure
  parse arg f; s = .Stream~new(f); x = s~open("read"); a = s~makeArray; s~close; a~delete(1); return a
write: procedure
  use arg f, head, rows; s = .Stream~new(f); x = s~open("write replace"); s~lineOut(head); do r over rows; s~lineOut(r); end; s~close; return
::requires "json.cls"
