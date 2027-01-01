/* build_origin.rex -- rexx tools/build_origin.rex ROO DATA : schemes of preference and their product rules of origin, from HMRC's Trade Tariff service.
 *  ROO has schemes_uk.json and schemes_eu.json (each scheme as rules_of_origin_schemes answers it for one of its countries) and rules_SCHEME.json, made by
 *  tools/harvest_origin.py. Codes of a heading that were not asked get the rules of its first code: the harvest asked all where the first and the last differ.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
-- the files must hold their letters as they are (UTF-8), not as \u00e9: json.cls makes one byte of that
parse arg roo to .; if to == "" then do; say "rexx tools/build_origin.rex ROO DATA"; exit 1; end
tab = "09"x; a = .Array~new; have = .Set~new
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
    a~append(.Array~of(place, k, clean(t["title"]), c~space, u, p~substr(2), l~substr(2), o, h)~makeString("L", tab))
  end
end
call write to"/origin.tsv", "place"tab"scheme"tab"title"tab"countries"tab"oneSided"tab"proofs"tab"links"tab"document"tab"rules", a; say a~items "schemes"
six = .StringTable~new; do z over lines(to"/codes.tsv"); parse var z . (tab) c (tab) sf (tab); if sf == "80" & c~substr(3, 2) \== "00" & c~left(2) << "98" then do; h = c~left(4); if \six~hasIndex(h) then six[h] = .Set~new; if c~substr(5, 2) \== "00" then six[h]~put(c~left(6)); end; end
sets = .StringTable~new; setList = .Array~new; rows = .Array~new
do k over have~allIndexes~sort
  d = .json~new~fromJson(slurp(roo"/rules_"k".json")); asked = 0; filled = 0; none = 0
  do h over six~allIndexes~sort
    l = six[h]~allIndexes~sort; if l~items = 0 then l = .Array~of(h"00"); first = ""
    do c over l
      w = "="; x = d[c]; if x == .nil then do; x = first; w = "~"; filled = filled + 1; end; else asked = asked + 1
      if w == "=" then do; n = ""; do y over x; n = n number(y); end; if first == "" then first = n~strip; x = n~strip; end
      if x == "" then none = none + 1; rows~append(k || tab || c || tab || w || tab || x)
    end
  end
  say k":" asked "codes asked," filled "like the first of their heading," none "without a rule"
end
call write to"/origin_codes.tsv", "scheme"tab"code"tab"how"tab"sets", rows; call write to"/origin_sets.tsv", "number"tab"range"tab"part"tab"rules", setList; say setList~items "sets of rules"
exit 0
number: procedure expose sets setList tab
  use arg y; sub = y[2]; if sub == .nil then sub = ""; r = ""
  do z over y[3]; op = z[2]; if op == .nil then op = ""; f = ""; if z[3] \== .nil then do q over z[3]; f = f clean(q~string); end; t = clean(z[1]~string); if f \== "" then t = t "(Note:" f~strip")"; t = t~changeStr("|", "/")
    /* an alternative that ends on a day keeps that day: "... (until 31 December 2023)". Two rules can stand in one text */
    do forever; e = t~pos("(until "); if e = 0 then leave; h = t~pos(")", e); parse value t~substr(e + 7, h - e - 7) with dd mm yy .; if \dd~dataType("W") | \yy~dataType("W") then do; say "a day that cannot be read:" t; exit 1; end
      b = t~left(e - 1)~lastPos(". A maximum"); if b > 0 then do; r = r || "|@" || t~left(b); t = t~substr(b + 2); e = e - b - 1; h = h - b - 1; end
      r = r || "|" || date("I", dd mm~left(3) yy, "N") || "@" || t~left(e - 1)~strip; t = t~substr(h + 1)~strip("L", ".")~strip; end
    if t \== "" then r = r || "|@" || t; end
  t = clean(y[1]~string) || tab || clean(sub~string) || tab || r~substr(2); if \sets~hasIndex(t) then do; setList~append(setList~items + 1 || tab || t); sets[t] = setList~items; end; return sets[t]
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
