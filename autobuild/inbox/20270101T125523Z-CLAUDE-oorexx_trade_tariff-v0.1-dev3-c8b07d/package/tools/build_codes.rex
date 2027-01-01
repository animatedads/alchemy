/* build_codes.rex -- rexx tools/build_codes.rex DOWNLOADS DATA DAY MADE : makes codes.tsv, words.tsv and notes.tsv from the files of the two services.
 *  DOWNLOADS has commodities-report.csv and commodity-indents.csv (Department for Business and Trade), refs.json, ch/NN.json (HMRC).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg from to day made .; if made == "" then do; say "rexx tools/build_codes.rex DOWNLOADS DATA DAY DAY-OF-THE-REPORT"; exit 1; end
tab = "09"x
/* the codes of DAY: those of the report that are still alive, and those that began since it was made (raw tables) */
all = .StringTable~new; told = .StringTable~new; dead = .StringTable~new
csv = .CsvReader~new(from"/commodities-report.csv")
do while csv~next
  k = csv["commodity__sid"]; e = csv["commodity__validity_end"]; told[k] = csv["parent__sid"]
  if e \== "#NA" & e \== "" then if e <<= day then do; dead[k] = 1; iterate; end   /* the report gives the first day on which the code is gone */
  if csv["commodity__validity_start"] >> day then iterate
  all[k] = .Array~of(k, csv["commodity__code"], csv["commodity__suffix"], csv["commodity__validity_start"], clean(csv["commodity__description"]))
end
was = all~items; last = .StringTable~new; csv = .CsvReader~new(from"/r_commodities.csv"); sidOf = .StringTable~new
do while csv~next
  k = csv["sid"]; p = csv["trackedmodel_ptr_id"]; sidOf[p] = k; if last~hasIndex(k) then if last[k][1] > p then iterate
  last[k] = .Array~of(p, csv["item_id"], csv["suffix"], csv["validity_start"], csv["validity_end"])
end
new = .StringTable~new
do k over last~allIndexes; z = last[k]; if all~hasIndex(k) | dead~hasIndex(k) | told~hasIndex(k) | z[4] >> day | z[4] <<= made then iterate; if z[5] \== "#NA" & z[5] << day then iterate; new[k] = z; end
began = .StringTable~new; csv = .CsvReader~new(from"/r_commodity-descriptions.csv")
do while csv~next
  g = csv["described_goods_nomenclature_id"]; if \sidOf~hasIndex(g) then iterate; k = sidOf[g]; if \new~hasIndex(k) then iterate; s = csv["validity_start"]; if s >> day then iterate
  if began~hasIndex(k) then if began[k] >> s then iterate; began[k] = s; z = new[k]; all[k] = .Array~of(k, z[2], z[3], z[4], clean(csv["description"]))
end
/* the way down: in the order of the codes, the parent is the nearest one before that is indented less */
deep = .StringTable~new; began = .StringTable~new; csv = .CsvReader~new(from"/commodity-indents.csv")
do while csv~next
  g = csv["indented_goods_nomenclature_id"]; s = csv["validity_start"]; if \sidOf~hasIndex(g) | s >> day then iterate; k = sidOf[g]
  key = s csv["trackedmodel_ptr_id"]~right(12, 0); if began~hasIndex(k) then if began[k] >> key then iterate; began[k] = key; deep[k] = csv["indent"]
end
order = .Array~new; do k over all~allIndexes; order~append(all[k][2] all[k][3] k); end
out = .Stream~new(to"/codes.tsv"); x = out~open("write replace"); n = 0; out~lineOut("sid"tab"code"tab"suffix"tab"parent"tab"from"tab"description"); stack = .Array~new; other = 0
do o over order~sort
  parse var o code suffix k; d = 0; if deep~hasIndex(k) then d = deep[k]; level = d + 3; if code~right(8) == "00000000" then level = 1; else if d = 0 & suffix \== "80" then level = 2   -- "I. CHEMICAL ELEMENTS" stands between chapter and heading
  p = 0; do i = level - 1 to 1 by -1; if stack~hasIndex(i) then do; p = stack[i]; leave; end; end
  stack[level] = k; do i = level + 1 to stack~size; if stack~hasIndex(i) then stack~remove(i); end
  /* the report's own parent stands when it is alive, unless a new code has come between */
  if told~hasIndex(k) then do; w = told[k]; if w == "#NA" then w = 0
    if w \== p then do; fresh = .false; if all~hasIndex(p) then fresh = all[p][4] >> made; if \fresh & (w = 0 | all~hasIndex(w)) then do; p = w; other = other + 1; end; end
  end
  z = all[k]; out~lineOut(k || tab || code || tab || suffix || tab || p || tab || z[4] || tab || z[5]); n = n + 1
end
out~close; say n "codes:" was "of the report," n - was "that began since;" other "where the indents gave another parent than the report, and the report was taken"
if other > n / 1000 then do; say "FAIL too many"; exit 1; end
out = .Stream~new(to"/words.tsv"); x = out~open("write replace"); n = 0; out~lineOut("words"tab"code"tab"suffix")
do s over .json~new~fromJson(slurp(from"/refs.json"))["data"]
  a = s["attributes"]; out~lineOut(clean(a["title"])tab || a["goods_nomenclature_item_id"]tab || a["productline_suffix"]); n = n + 1
end
out~close; say n "words"
out = .Stream~new(to"/notes.tsv"); x = out~open("write replace"); n = 0; out~lineOut("chapter"tab"note")
do i = 1 to 98
  i = i~right(2, 0); t = slurp(from"/ch/"i".json"); if t~pos('"data"') = 0 then iterate
  note = .json~new~fromJson(t)["data"]["attributes"]["chapter_note"]; if note == .nil then iterate
  out~lineOut(i || tab || note~changeStr("\", "\\")~changeStr("0D"x, "")~changeStr("0A"x, "\n")~changeStr(tab, " ")); n = n + 1
end
out~close; say n "notes"
exit 0
clean: procedure
  parse arg t
  return t~translate("   ", "09 0A 0D"x)~changeStr("<br>", " ")~changeStr("C2A0"x, " ")~space
slurp: procedure
  parse arg f; s = .Stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
::requires "json.cls"
::requires "CsvReader.cls"
