/* build_eu.rex -- rexx tools/build_eu.rex EU UKDOWNLOADS EUDATA DAY [LAW] : the EU tariff in the files that TariffBook reads.
 *  EU: the monthly TARIC files of the European Commission (CIRCABC, "TARIC data"), made into .tsv with tools/xl2tsv.py: imp exp excl mfoot foot geoc geod
 *  addc box44 nom; and of HMRC's service for Northern Ireland (trade-tariff.service.gov.uk/xi/api/v2), which has the EU tariff of the day:
 *  xi/NN.json (goods_nomenclatures/chapter/NN), ch/NN.json (chapters/NN), refs.json (search_references), new/CODE.json (commodities/CODE) for each code
 *  that can be declared and is not in nom.tsv. UKDOWNLOADS gives units, qualifiers and actions: the codes are the same.
 *  LAW: a law whose lines in the files are out of date, such as Regulation 1457/26: the steel quotas were given out anew on 17 December 2026 for
 *  1 January, after the files of December. Its lines are left out, but for its quotas, which HMRC does not list and which get a note, and new/ must have every final code that it was for.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg eu uk to day gone; if day == "" then do; say "rexx tools/build_eu.rex EU UKDOWNLOADS EUDATA DAY"; exit 1; end
tab = "09"x; nl = "0A"x
/* codes of the day */
codes = .Array~new; sidOf = .StringTable~new; up = .StringTable~new
do i = 1 to 98
  f = eu"/xi/"i~right(2, 0)".json"; if \SysFileExists(f) then iterate; t = slurp(f); if t~pos('"data"') = 0 then iterate
  do z over .json~new~fromJson(t)["data"]
    a = z["attributes"]; p = z["relationships"]["parent"]["data"]; if p == .nil then p = 0; else p = p["id"]; s = a["validity_start_date"]; if s == .nil then s = ""; s = s~left(10); if s >> day then iterate
    k = z["id"]; codes~append(k || tab || a["goods_nomenclature_item_id"] || tab || a["producline_suffix"] || tab || p || tab || s || tab || clean(a["description"]~string)); up[k] = p; if a["producline_suffix"] == "80" then sidOf[a["goods_nomenclature_item_id"]] = k
  end
end
call write to"/codes.tsv", "sid"tab"code"tab"suffix"tab"parent"tab"from"tab"description", codes
have = .StringTable~new; do z over lines(eu"/nom.tsv"); have[z~word(1)] = 1; end
/* names of units and qualifiers, and actions */
unit = .StringTable~new; csv = .CsvReader~new(uk"/r_measure-measurements-units.csv"); do while csv~next; u = csv["abbreviation"]; if u == "" then u = csv["description"]; unit[csv["code"]] = u; end
qual = .StringTable~new; csv = .CsvReader~new(uk"/r_measure-measurement-qualifiers.csv"); do while csv~next; u = csv["abbreviation"]; if u == "" then u = csv["description"]; qual[csv["code"]] = u; end
unit["DTN"] = "100 kg"; qual["X"] = "hl"
a = .Array~new; csv = .CsvReader~new(uk"/measure-actions.csv"); do while csv~next; a~append(csv["code"] || tab || csv["description"]); end; call write to"/actions.tsv", "action"tab"says", a
/* places */
name = .StringTable~new; began = .StringTable~new
do z over lines(eu"/geod.tsv"); parse var z k (tab) l (tab) . (tab) d (tab) . (tab) s (tab) .; if l \== "EN" then iterate; s = iso(s); if s >> day then iterate; if began~hasIndex(k) then if began[k] >> s then iterate; began[k] = s; name[k] = d~space; end
in_ = .StringTable~new; group = .StringTable~new
do z over lines(eu"/geoc.tsv"); r = z~makeArray(tab); if r[3] \== "EN" then iterate; group[r[1]] = 1; if r[9] \== .nil then if iso(r[9]) >> day then iterate; if r[10] \== .nil then if r[10] \== "" & iso(r[10]) << day then iterate; if r[6] == .nil then iterate; if \in_~hasIndex(r[6]) then in_[r[6]] = .Set~new; in_[r[6]]~put(r[1]); end
a = .Array~new; do k over name~allIndexes~sort; g = ""; if in_~hasIndex(k) then g = in_[k]~allIndexes~sort~makeString("L", " "); if \in_~hasIndex(k) & \group~hasIndex(k) & k~length = 2 then g = ""; a~append(k || tab || name[k] || tab || group~hasIndex(k) || tab || g); end; call write to"/areas.tsv", "area"tab"name"tab"group"tab"in", a
/* texts */
certs = newest(eu"/box44.tsv", "-"); notes = newest(eu"/foot.tsv", ""); adds = newest(eu"/addc.tsv", "")
if gone \== "" then notes["NOTE01"] = "Not a footnote of TARIC: these quotas were given out anew after the file of the list was made ("gone~strip"). Check the order number and the country shares in TARIC."
without = .StringTable~new; do z over lines(eu"/excl.tsv"); r = z~makeArray(tab); k = key(r[1], r[2], r[3], r[4], r[9], r[10]); call hang without, k, r[11]; end
foot = .StringTable~new; do z over lines(eu"/mfoot.tsv"); r = z~makeArray(tab); k = key(r[1], r[2], r[3], r[5], r[4], r[7]); call hang foot, k, r[10]; end
/* the measures: both files; a line that is in both counts for both ways */
types = .StringTable~new; seen = .StringTable~new; order = .Array~new; dead = 0; ended = 0; old = 0
do w over .Array~of("imp 0", "exp 1")
  parse var w f way
  do z over lines(eu"/"f".tsv")
    r = z~makeArray(tab); if gone \== "" & r[9] == gone~strip & r[12] \== "122" then do; old = old + 1; iterate; end; if \sidOf~hasIndex(r[1]) then do; dead = dead + 1; iterate; end; e = ""; if r[5] \== "" then e = iso(r[5]); if e \== "" & e << day then do; ended = ended + 1; iterate; end
    types[r[12]] = r[8]; k = key(r[1], r[2], r[3], r[4], r[11], r[12]); if seen~hasIndex(k) then do; if seen[k][1] \== way then seen[k][1] = 2; iterate; end
    seen[k] = .Array~of(way, r, e); order~append(k)
  end
end
m = .StringTable~new; conds = .StringTable~new; condList = .Array~new; laws = .StringTable~new; lawList = .Array~new; useC = .Set~new; useF = .Set~new; rows = 0
do k over order
  parse value "" with n no; r = seen[k][2]; duty = r[10]; c = ""; p = duty~pos("Cond:"); if p > 0 then do; c = terms(duty~substr(p + 5)); duty = duty~left(p - 1); end
  a = r[2]; if a \== "" then do; if adds~hasIndex(a) then a = a": "adds[a]; else a = a":"; end
  more = listed(foot, k); if gone \== "" & r[9] == gone~strip then more = (more "NOTE01")~space; call row sidOf[r[1]], r[12], r[11], listed(without, k), price(duty), iso(r[4]), seen[k][3], r[3], c, more, a, r[9], "", seen[k][1]
end
fromFile = rows
/* codes that began since the files were made: what HMRC's service has for them and their ancestors do not give */
say "reading what is new"; fresh = 0
do f over files(eu"/new/*.json")
  t = slurp(f); if t~pos('"included"') = 0 then iterate; d = .json~new~fromJson(t); code = d["data"]["attributes"]["goods_nomenclature_item_id"]; if \sidOf~hasIndex(code) then iterate; sid = sidOf[code]
  inc = .StringTable~new; do x over d["included"]; inc[x["type"] || "/" || x["id"]] = x; end
  known = .Set~new; q = sid; do while q \== 0 & q \== "0"; if m~hasIndex(q) then do y over m[q]; v = y~makeArray(tab); known~put(v[2] v[3] v[8] v[11]~left(5)); end; q = up[q]; end
  do x over d["included"]
    if x["type"] \== "measure" then iterate; rel = x["relationships"]; at = x["attributes"]; ty = rel["measure_type"]["data"]["id"]; if ty~verify("0123456789") > 0 | ty == "305" | ty == "306" then iterate
    area = rel["geographical_area"]["data"]["id"]; q = ""; if there(rel["order_number"]) then q = rel["order_number"]["data"]["id"]; ad = ""; if there(rel["additional_code"]) then do; y = inc["additional_code/"rel["additional_code"]["data"]["id"]]; if y \== .nil then ad = y["attributes"]["code"]":" clean(y["attributes"]["description"]~string); end
    if known~hasIndex(ty area q ad~left(5)) then iterate
    if \types~hasIndex(ty) then do; y = inc["measure_type/"ty]; types[ty] = "measure" ty; if y \== .nil then types[ty] = clean(y["attributes"]["description"]~string); end
    du = ""; if there(rel["duty_expression"]) then do; y = inc["duty_expression/"rel["duty_expression"]["data"]["id"]]; if y \== .nil then du = tidy(clean(y["attributes"]["base"]~string)); end
    ex = ""; do y over rel["excluded_countries"]["data"]; ex = ex y["id"]; end; fo = ""; do y over rel["footnotes"]["data"]; fo = fo y["id"]; y = inc["footnote/"y["id"]]; if y \== .nil then if \notes~hasIndex(y["attributes"]["code"]) then notes[y["attributes"]["code"]] = clean(y["attributes"]["description"]~string); end
    c = .Array~new
    do y over rel["measure_conditions"]["data"]; y = inc["measure_condition/"y["id"]]; if y == .nil then iterate; y = y["attributes"]; t = "condition:"y["condition_code"]; dc = y["document_code"]; if dc \== .nil then if dc \== "" then do; t = t",certificate:"dc; if \certs~hasIndex(dc) then certs[dc] = clean(y["certificate_description"]~string); end
      amount = y["condition_duty_amount"]; if amount \== .nil then if amount \== "" & amount \= 0 then t = t",limit:"clean(y["requirement"]~string)~changeStr(",", ";"); t = t",action:"y["action_code"]; z = clean(y["duty_expression"]~string); if z \== "" & z \== "The NIL object" then t = t",pays:"z~changeStr(",", ";"); c~append(t); end
    law = ""; url = ""; do y over rel["legal_acts"]["data"]; y = inc["legal_act/"y["id"]]; if y \== .nil then do; law = y["attributes"]["regulation_code"]~string; url = y["attributes"]["regulation_url"]~string; leave; end; end
    way = 2; if at["import"]~string \= 1 then way = 1; else if at["export"]~string \= 1 then way = 0
    e = at["effective_end_date"]; if e == .nil then e = ""; if e \== "" then e = e~left(10); call row sid, ty, area, ex~space, du, at["effective_start_date"]~string~left(10), e, q, c~makeString("L", "|"), fo~space, ad, law, url, way; fresh = fresh + 1
  end
end
out = .Stream~new(to"/measures.tsv"); x = out~open("write replace"); idx = .Array~new; at = 1
do k over m~allIndexes~sort; t = m[k]~makeString("L", nl) || nl; out~charOut(t); idx~append(k || tab || at || tab || t~length); at = at + t~length; end; out~close
call write to"/measures.idx", "sid"tab"at"tab"bytes", idx
a = .Array~new; do k over types~allIndexes~sort; a~append(k || tab"2"tab || types[k]); end; call write to"/types.tsv", "type"tab"way"tab"says", a
a = .Array~new; do i = 1 to condList~items; a~append(i || tab || condList[i]); end; call write to"/conditions.tsv", "number"tab"conditions", a
a = .Array~new; do i = 1 to lawList~items; a~append(i || tab || lawList[i]); end; call write to"/laws.tsv", "number"tab"law"tab"address", a
a = .Array~new; lostC = 0; do k over useC~allIndexes~sort; if certs~hasIndex(k) then a~append(k || tab || certs[k]); else lostC = lostC + 1; end; call write to"/certificates.tsv", "certificate"tab"says", a
a = .Array~new; lostF = 0; do k over useF~allIndexes~sort; if notes~hasIndex(k) then a~append(k || tab || notes[k]); else lostF = lostF + 1; end; call write to"/footnotes.tsv", "footnote"tab"says", a
a = .Array~new; do i = 1 to 97; f = eu"/ch/"i~right(2, 0)".json"; if \SysFileExists(f) then iterate; t = slurp(f); if t~pos('"data"') = 0 then iterate; n = .json~new~fromJson(t)["data"]["attributes"]["chapter_note"]; if n == .nil then iterate; a~append(i~right(2, 0) || tab || n~changeStr("\", "\\")~changeStr("0D"x, "")~changeStr("0A"x, "\n")~changeStr(tab, " ")); end; call write to"/notes.tsv", "chapter"tab"note", a; chapters = a~items
a = .Array~new; lostW = 0
do z over .json~new~fromJson(slurp(eu"/refs.json"))["data"]; v = z["attributes"]; c = v["goods_nomenclature_item_id"]; do len over .Array~of(10, 8, 6, 4); k = c~left(len)~left(10, "0"); if sidOf~hasIndex(k) then leave; end; if sidOf~hasIndex(k) then a~append(clean(v["title"])tab || k || tab"80"); else lostW = lostW + 1; end
call write to"/words.tsv", "words"tab"code"tab"suffix", a
say codes~items "codes;" fromFile "measures of the Commission's files," dead "on codes that have ended and" ended "that have ended and" old "of" gone "left out;" fresh "for new codes from HMRC;" condList~items "sets of conditions;" useC~items "certificates," lostC "without words;" useF~items "footnotes," lostF "without;" chapters "chapter notes;" a~items "everyday words," lostW "lost"
exit 0
row:
  parse value arg(9) with c_; n_ = ""; if c_ \== "" then do; if \conds~hasIndex(c_) then do; condList~append(c_); conds[c_] = condList~items; end; n_ = conds[c_]; do p_ over c_~makeArray("|"); parse var p_ "certificate:" q_ ","; if q_ \== "" then useC~put(q_); end; end
  do p_ over arg(10)~makeArray(" "); useF~put(p_); end; l_ = arg(12) || tab || arg(13); if \laws~hasIndex(l_) then do; lawList~append(l_); laws[l_] = lawList~items; end
  if \m~hasIndex(arg(1)) then m[arg(1)] = .Array~new; m[arg(1)]~append(.Array~of(arg(1), arg(2), arg(3), arg(4), arg(5), arg(6), arg(7), arg(8), n_, arg(10), arg(11), laws[l_], arg(14))~makeString("L", tab)); rows = rows + 1; return
/* "50.00 %" and "8.00 % + 3.50 EUR / DTN" */
tidy: procedure
  parse arg t; out = ""; do w over t~makeArray(" "); if w~dataType("N") & w~pos(".") > 0 then w = w~strip("T", "0")~strip("T", "."); if w == "" then w = 0; if w == "%" then out = out"%"; else out = out w; end; return out~strip~changeStr("/ DTN", "/ 100 kg")~changeStr("/ HLT", "/ hl")~changeStr("/ TNE", "/ 1,000 kg")
there: procedure
  use arg x; if x == .nil then return .false; return x["data"] \== .nil
key: procedure
  parse arg k1, k2, k3, k4, k5, k6; return .Array~of(k1, k2, k3, k4, k5, k6)~makeString("L", "|")
hang: procedure
  use arg t, k, v; if \t~hasIndex(k) then t[k] = v; else if wordPos(v, t[k]) = 0 then t[k] = t[k] v; return
listed: procedure
  use arg t, k; if t~hasIndex(k) then return t[k]; return ""
iso: procedure
  parse arg d "-" m "-" y; if y == "" then return ""; return y"-"m"-"d
newest: procedure expose day tab
  parse arg f, cut; out = .StringTable~new; began = .StringTable~new
  do z over lines(f); parse var z k (tab) l (tab) d (tab) . (tab) s (tab) .; if l \== "EN" then iterate; k = k~changeStr(cut, "")~space(0); s = iso(s); if s >> day then iterate; if began~hasIndex(k) then if began[k] >> s then iterate; began[k] = s; out[k] = clean(d); end; return out
/* "B cert: C-644 (29):; B (09):" and "V 62.600 EUR/DTN(01):0.000 %" */
terms: procedure expose unit qual
  parse arg t; out = .Array~new
  do z over t~makeArray(";"); z = z~space; if z == "" then iterate
    parse var z l rest; c = ""; if rest~left(5) == "cert:" then do; parse var rest . c rest; if c~pos("(") > 0 then do; parse var c c "(" x; rest = "(" || x rest; end; end
    parse var rest limit "(" act "):" pays; t_ = "condition:"l; if c \== "" then t_ = t_",certificate:"c~changeStr("-", ""); if limit~strip \== "" then t_ = t_",limit:"price(limit~changeStr("/", " ")); t_ = t_",action:"act~strip; if pays~strip \== "" then t_ = t_",pays:"price(pays); out~append(t_)
  end
  return out~makeString("L", "|")
/* "12.000 % + 3.500 EUR DTN E" as people write it */
price: procedure expose unit qual
  parse arg t; out = ""; after = ""
  do w over t~space~makeArray(" ")
    select
      when w~dataType("N") then do; if w~pos(".") > 0 then w = w~strip("T", "0")~strip("T", "."); if w == "" then w = 0; out = out w; after = "N"; end
      when w == "%" then do; out = out"%"; after = ""; end
      when w == "EUR" then do; out = out "EUR"; after = "M"; end
      when w~length = 3 & unit~hasIndex(w) then do; if after == "M" then out = out "/" unit[w]; else out = out unit[w]; after = "U"; end
      when w~length = 1 & qual~hasIndex(w) & after == "U" then out = out "/" qual[w]
      when w == "NIHIL" then out = out "nothing"
      otherwise do; out = out w; after = ""; end
    end
  end
  return out~strip~changeStr("+ADSZR", "+ reduced additional duty on sugar")~changeStr("+ADSZ", "+ additional duty on sugar")~changeStr("+ADFMR", "+ reduced additional duty on flour")~changeStr("+ADFM", "+ additional duty on flour")~changeStr("+ EAR", "+ reduced agricultural component")~changeStr("+ EA", "+ agricultural component")
clean: procedure
  parse arg t; do forever; q = t~pos("<"); if q = 0 then leave; e = t~pos(">", q); if e = 0 then leave; if \t~subChar(q + 1)~dataType("M") & t~subChar(q + 1) \== "/" then leave; t = t~left(q - 1) t~substr(e + 1); end; return t~translate("    ", "090A0D00"x)~changeStr("C2A0"x, " ")~space
slurp: procedure
  parse arg f; s = .Stream~new(f); x = s~open("read"); t = s~charIn(1, s~chars); s~close; return t
files: procedure
  parse arg mask; call SysFileTree mask, "f.", "FO"; a = .Array~new; do i = 1 to f.0; a~append(f.i); end; return a
lines: procedure
  parse arg f; s = .Stream~new(f); if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" f); a = .Array~new; x = s~lineIn; do while s~lines > 0; z = s~lineIn; a~append(z); end; s~close; return a
write: procedure
  use arg f, head, rows; s = .Stream~new(f); x = s~open("write replace"); s~lineOut(head); do r over rows; s~lineOut(r); end; s~close; return
::requires "json.cls"
::requires "CsvReader.cls"
