/* build_measures.rex -- rexx tools/build_measures.rex DOWNLOADS DATA DAY : duties, prohibitions, licences and what they ask for.
 *  measures.tsv is in the order of the codes; measures.idx says for each sid at which byte its lines start and how many bytes they have.
 *  Texts that come again and again stand once: types.tsv, areas.tsv, certificates.tsv, footnotes.tsv, conditions.tsv, actions.tsv.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg from to day .; if day == "" then do; say "rexx tools/build_measures.rex DOWNLOADS DATA YYYY-MM-DD"; exit 1; end
tab = "09"x
/* types, and whether they are for import (0), export (1) or both (2) */
types = .StringTable~new; csv = .CsvReader~new(from"/measure-types.csv")
do while csv~next; types[csv["sid"]] = csv["trade_movement_code"] || tab || csv["description"]; end
/* areas: the description that began last; the members of today */
ids = .StringTable~new; csv = .CsvReader~new(from"/geo-areas.csv"); areaOf = .StringTable~new; kind = .StringTable~new
do while csv~next; ids[csv["trackedmodel_ptr_id"]] = csv["area_id"]; kind[csv["area_id"]] = csv["area_code"]; end
names = .StringTable~new; began = .StringTable~new; csv = .CsvReader~new(from"/geo-area-descriptions.csv")
do while csv~next
  k = csv["described_geographicalarea_id"]; s = csv["validity_start"]; if \ids~hasIndex(k) | s > day then iterate; k = ids[k]
  if began~hasIndex(k) then if began[k] >> s then iterate; began[k] = s; names[k] = csv["description"]~space
end
/* a membership has versions; of one member in one group the last line counts, also when that line ends it */
in_ = .StringTable~new; latest = .StringTable~new; csv = .CsvReader~new(from"/geo-area-memberships.csv")
do while csv~next
  g = csv["geo_group_id"]; m = csv["member_id"]; if \ids~hasIndex(g) | \ids~hasIndex(m) then iterate; k = ids[g] ids[m]; p = csv["trackedmodel_ptr_id"]
  if latest~hasIndex(k) then if latest[k]~word(1) > p then iterate; latest[k] = p csv["validity_start"] csv["validity_end"]
end
do k over latest~allIndexes
  parse value latest[k] with . s e .; if s >> day then iterate; if e \== "#NA" & e << day then iterate
  parse var k g m; if \in_~hasIndex(m) then in_[m] = .Set~new; in_[m]~put(g)
end
out = open(to"/areas.tsv", "area"tab"name"tab"group"tab"in"); do k over names~allIndexes~sort; g = ""; if in_~hasIndex(k) then g = in_[k]~allIndexes~sort~makeString("L", " "); out~lineOut(k || tab || names[k] || tab || (kind[k] == 1)tab || g); end; out~close
/* certificates and footnotes: the code is the letters of the type and the number */
certs = described(from"/certificate-types.csv", "sid", from"/certificates.csv", "sid", "certificate_type_id", from"/certificate-descriptions.csv", "described_certificate_id", day)
notes = described(from"/footnote-types.csv", "footnote_type_id", from"/footnotes.csv", "footnote_id", "footnote_type_id", from"/footnote-descriptions.csv", "described_footnote_id", day)
/* a quota that has ended gives nothing, also when its measures have no end of their own (the steel quota 058110 ended on 30 June 2026) */
quotaEnd = .StringTable~new; latest = .StringTable~new; csv = .CsvReader~new(from"/r_quota-order-numbers.csv")
do while csv~next; k = csv["order_number"]; key = csv["validity_start"] csv["trackedmodel_ptr_id"]~right(12, 0); if latest~hasIndex(k) then if latest[k] >> key then iterate; latest[k] = key; quotaEnd[k] = csv["validity_end"]; end
/* the measures */
csv = .CsvReader~new(from"/measures-as-defined.csv"); by = .StringTable~new; n = 0; conds = .StringTable~new; condList = .Array~new; useC = .Set~new; useF = .Set~new; useT = .Set~new
do while csv~next
  e = csv["measure__effective_end_date"]; if e == "#NA" then e = ""; e = sooner(e, csv["measure__quota__order_number"]); if e \== "" & e << day then iterate
  c = val("measure__conditions"); ci = ""
  if c \== "" then do; if \conds~hasIndex(c) then do; condList~append(c); conds[c] = condList~items; end; ci = conds[c]; do p over c~makeArray("|"); parse var p "certificate:" z ","; if z \== "" then useC~put(z); end; end
  f = val("measure__footnotes")~translate(" ", "|,")~space; do z over f~makeArray(" "); useF~put(z); end
  ty = csv["measure__type__id"]; useT~put(ty); u = csv["measure__regulation__url"]; if u == "#NA" then u = ""
  ad = val("measure__additional_code__code"); if ad \== "" then ad = ad":" val("measure__additional_code__description")~space
  l = .Array~of(csv["commodity__sid"], ty, csv["measure__geographical_area__id"], val("measure__excluded_geographical_areas__ids")~translate(" ", "|,")~space, val("measure__duty_expression")~space, csv["measure__effective_start_date"], e, val("measure__quota__order_number"), ci, f, ad, val("measure__regulation__id"), u)~makeString("L", tab)
  k = csv["commodity__sid"]; if \by~hasIndex(k) then by[k] = .Array~new; by[k]~append(l); n = n + 1
end
/* those that start later, when build_coming.rex made them */
if SysFileExists(from"/coming.tsv") then do z over .Stream~new(from"/coming.tsv")~makeArray
  f = z~makeArray(tab); c = f[9]; f[7] = sooner(f[7], f[8]); if f[7] \== "" & f[7] << day then iterate
  if c \== "" then do; if \conds~hasIndex(c) then do; condList~append(c); conds[c] = condList~items; end; f[9] = conds[c]; do p over c~makeArray("|"); parse var p "certificate:" q ","; if q \== "" then useC~put(q); end; end
  do q over f[10]~makeArray(" "); useF~put(q); end; useT~put(f[2]); k = f[1]; if \by~hasIndex(k) then by[k] = .Array~new; by[k]~append(f~makeString("L", tab)); n = n + 1
end
out = .Stream~new(to"/measures.tsv"); x = out~open("write replace"); idx = open(to"/measures.idx", "sid"tab"at"tab"bytes"); at = 1
/* the law stands once, by number */
laws = .StringTable~new; lawList = .Array~new
do k over by~allIndexes; short = .Array~new
  do z over by[k]; p = z~lastPos(tab); q = z~lastPos(tab, p - 1); w = z~substr(q + 1); if \laws~hasIndex(w) then do; lawList~append(w); laws[w] = lawList~items; end; short~append(z~left(q) || laws[w]); end
  by[k] = short
end
law = open(to"/laws.tsv", "number"tab"law"tab"address"); do i = 1 to lawList~items; law~lineOut(i || tab || lawList[i]); end; law~close
do k over by~allIndexes~sort; t = by[k]~makeString("L", "0A"x) || "0A"x; out~charOut(t); idx~lineOut(k || tab || at || tab || t~length); at = at + t~length; end
out~close; idx~close
out = open(to"/types.tsv", "type"tab"way"tab"says"); do k over useT~allIndexes~sort; out~lineOut(k || tab || types[k]); end; out~close
out = open(to"/conditions.tsv", "number"tab"conditions"); do i = 1 to condList~items; out~lineOut(i || tab || condList[i]); end; out~close
out = open(to"/certificates.tsv", "certificate"tab"says"); lost = 0; do k over useC~allIndexes~sort; if certs~hasIndex(k) then out~lineOut(k || tab || certs[k]); else lost = lost + 1; end; out~close
out = open(to"/footnotes.tsv", "footnote"tab"says"); lostF = 0; do k over useF~allIndexes~sort; if notes~hasIndex(k) then out~lineOut(k || tab || notes[k]); else lostF = lostF + 1; end; out~close
out = open(to"/actions.tsv", "action"tab"says"); csv = .CsvReader~new(from"/measure-actions.csv"); do while csv~next; out~lineOut(csv["code"] || tab || csv["description"]); end; out~close
say n "measures on" by~items "codes;" condList~items "sets of conditions;" useC~items "certificates," lost "without words;" useF~items "footnotes," lostF "without words"
exit 0
sooner: procedure expose quotaEnd
  parse arg e, q; if \quotaEnd~hasIndex(q) then return e; x = quotaEnd[q]; if x == "#NA" then return e; if e == "" | e >> x then return x; return e
val: procedure expose csv
  parse arg name; v = csv[name]; if v == "#NA" then return ""; return v~translate("  ", "090A"x)
open: procedure
  parse arg f, head; s = .Stream~new(f); x = s~open("write replace"); s~lineOut(head); return s
described: procedure
  parse arg tf, tc, cf, cc, ct, df, dc, day
  types = .StringTable~new; csv = .CsvReader~new(tf); do while csv~next; types[csv["trackedmodel_ptr_id"]] = csv[tc]; end
  code = .StringTable~new; csv = .CsvReader~new(cf); do while csv~next; code[csv["trackedmodel_ptr_id"]] = types[csv[ct]] || csv[cc]; end
  out = .StringTable~new; began = .StringTable~new; csv = .CsvReader~new(df)
  do while csv~next; if \code~hasIndex(csv[dc]) then iterate; k = code[csv[dc]]; s = csv["validity_start"]; if s >> day then iterate; if began~hasIndex(k) then if began[k] >> s then iterate; began[k] = s; out[k] = csv["description"]~translate("   ", "090A0D"x)~changeStr("<br>", " ")~space; end
  return out
::requires "CsvReader.cls"
