/* build_coming.rex -- rexx tools/build_coming.rex DOWNLOADS DAY : the measures that start after DAY, which the ready-made report leaves out.
 *  They are put together from the raw tables (r_*.csv, measures.csv, measure-components.csv) into DOWNLOADS/coming.tsv, in the columns of
 *  measures.tsv, with the conditions spelled out. DAY is the newest start in measures-as-defined.csv. A measure has several versions: the last counts,
 *  and when the last one is a deletion (update_type 2) there is no measure.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg from day .; if day == "" then do; say "rexx tools/build_coming.rex DOWNLOADS DAY"; exit 1; end
tab = "09"x; last = .StringTable~new; sidOf = .StringTable~new; line. = ""
s = .Stream~new(from"/measures.csv"); x = s~open("read"); x = s~lineIn
do while s~lines > 0
  z = s~lineIn; p = z~lastPos(","); q = z~lastPos(",", p - 1); if z~substr(q + 2, 10) <<= day then iterate; if z~subChar(q + 2) == "#" then iterate
  parse var z ptr "," sid ","; sidOf[ptr] = sid; if last~hasIndex(sid) then if last[sid] > ptr then iterate; last[sid] = ptr; line.sid = z
end
s~close; say last~items "measures start after" day
s = .Stream~new(from"/r_common-tracked-models.csv"); x = s~open("read"); x = s~lineIn; gone = 0; kindOf = .StringTable~new
do while s~lines > 0; parse value s~lineIn with ptr "," kind ","; if sidOf~hasIndex(ptr) then kindOf[ptr] = kind; end; s~close
do sid over last~allIndexes; if kindOf[last[sid]] == 2 then do; last~remove(sid); gone = gone + 1; end; end
say gone "of them were withdrawn"
areas = map("geo-areas.csv", "area_id"); types = map("measure-types.csv", "sid"); goods = map("r_commodities.csv", "sid"); quotas = map("r_quota-order-numbers.csv", "order_number")
acts = map("measure-actions.csv", "code"); letters = map("measure-condition-codes.csv", "code"); money = map("r_measure-monetary-units.csv", "code")
units = map("r_measure-measurements-units.csv", "abbreviation"); unitCode = map("r_measure-measurements-units.csv", "code"); quals = map("r_measure-measurement-qualifiers.csv", "abbreviation")
pairs = .StringTable~new; csv = .CsvReader~new(from"/r_measure-measurements.csv"); do while csv~next; pairs[csv["trackedmodel_ptr_id"]] = csv["measurement_unit_id"] csv["measurement_unit_qualifier_id"]; end
signs = .StringTable~new; csv = .CsvReader~new(from"/r_measure-duty-expressions.csv"); do while csv~next; signs[csv["trackedmodel_ptr_id"]] = csv["sid"]~right(2, 0) csv["duty_amount_applicability_code"] csv["prefix"]; end
certType = map("certificate-types.csv", "sid"); certs = .StringTable~new; csv = .CsvReader~new(from"/certificates.csv"); do while csv~next; certs[csv["trackedmodel_ptr_id"]] = certType[csv["certificate_type_id"]] || csv["sid"]; end
noteType = map("footnote-types.csv", "footnote_type_id"); notes = .StringTable~new; csv = .CsvReader~new(from"/footnotes.csv"); do while csv~next; notes[csv["trackedmodel_ptr_id"]] = noteType[csv["footnote_type_id"]] || csv["footnote_id"]; end
addType = map("r_additional-code-types.csv", "sid"); adds = .StringTable~new; csv = .CsvReader~new(from"/r_additional-codes.csv"); do while csv~next; adds[csv["trackedmodel_ptr_id"]] = addType[csv["type_id"]] || csv["code"]; end
addSays = .StringTable~new; csv = .CsvReader~new(from"/r_additional-code-descriptions.csv"); do while csv~next; addSays[csv["described_additionalcode_id"]] = csv["description"]~translate("   ", "090A0D"x)~space; end
laws = .StringTable~new; csv = .CsvReader~new(from"/r_regulations.csv"); do while csv~next; n = csv["public_identifier"]; if n == "#NA" then n = csv["regulation_id"]; laws[csv["trackedmodel_ptr_id"]] = n || tab || csv["url"]~changeStr("#NA", ""); end
/* what hangs on a measure may hang on any version of it; of two versions of the same thing the later counts */
duty = .StringTable~new
call hang "measure-components.csv", "component_measure_id", "duty"
without = .StringTable~new; call hang "r_measure-excluded-geo-areas.csv", "modified_measure_id", "without"
foot = .StringTable~new; call hang "r_measure-footnotes.csv", "footnoted_measure_id", "foot"
conds = .StringTable~new; call hang "r_measure-conditions.csv", "dependent_measure_id", "conds"
out = .Stream~new(from"/coming.tsv"); x = out~open("write replace"); n = 0; lost = 0
do sid over last~allIndexes~sort
  z = .CsvReader~fields(line.sid)
  if \goods~hasIndex(z[4]) then do; lost = lost + 1; iterate; end
  q = ""; if quotas~hasIndex(z[11]) then q = quotas[z[11]]; if q == "" then if z[14] \== "#NA" then q = z[14]
  a = ""; if adds~hasIndex(z[5]) then do; a = adds[z[5]]":"; if addSays~hasIndex(z[5]) then a = a addSays[z[5]]; end
  e = z[16]; if e == "#NA" then e = ""
  out~lineOut(.Array~of(goods[z[4]], types[z[3]], areas[z[10]], joined(without, sid), amount(sid), z[15], e, q, demands(sid), joined(foot, sid), a, laws[z[9]])~makeString("L", tab)); n = n + 1
end
out~close; say n "measures written," lost "on codes that are not known"
exit 0
map: procedure expose from
  parse arg f, c; t = .StringTable~new; csv = .CsvReader~new(from"/"f); do while csv~next; t[csv["trackedmodel_ptr_id"]] = csv[c]; end; return t
hang:
  parse arg hf, hc, what; s = .Stream~new(from"/"hf); x = s~open("read"); head = s~lineIn~changeStr('"', "")~makeArray(","); do hi = 1 to head~items; if head[hi] == hc then at = hi; end
  do while s~lines > 0
    z = s~lineIn; c = z~makeArray(","); m = c[at]; if \sidOf~hasIndex(m) then iterate; m = sidOf[m]; z = z~changeStr('"', "")~makeArray(",")
    select
      when what == "duty" then do; k = signs[z[4]]~word(1); v = z; end
      when what == "without" then do; k = areas[z[3]]; v = k; end
      when what == "foot" then do; k = notes[z[2]]; v = k; end
      otherwise do; k = letters[z[6]]~left(2) || z[3]~right(4, 0); v = z; end
    end
    if what == "duty" then t = duty; if what == "without" then t = without; if what == "foot" then t = foot; if what == "conds" then t = conds
    if \t~hasIndex(m) then t[m] = .StringTable~new; t[m][k] = v
  end
  s~close; return
joined: procedure
  parse arg , sid; use arg t; if \t~hasIndex(sid) then return ""; return t[sid]~allIndexes~sort~makeString("L", " ")
amount: procedure expose duty signs units unitCode quals pairs money
  parse arg sid; if \duty~hasIndex(sid) then return ""; out = ""
  /* the raw table writes an amount of zero as #NA; where the expression must have an amount (1) it is zero */
  do k over duty[sid]~allIndexes~sort; z = duty[sid][k]; n = z[5]; if n == "#NA" & signs[z[4]]~word(2) == 1 then n = 0; out = out signs[z[4]]~subWord(3) price(n, z[6], z[3]); end
  return out~space
price: procedure expose units unitCode quals pairs money
  parse arg n, m, u; out = ""
  if n \== "#NA" then do; if n~pos(".") > 0 then n = n~strip("T", "0")~strip("T", "."); if m == "#NA" then out = n"%"; else out = n money[m]; end
  if u \== "#NA" then do; parse value pairs[u] with a b; t = units[a]; if t == "" then t = unitCode[a]; if out \== "" then out = out "/" t; else out = t; if b \== "#NA" then if quals[b] \== "" then out = out "/" quals[b]; end
  return out
demands: procedure expose conds letters acts certs units unitCode quals pairs money
  parse arg sid; if \conds~hasIndex(sid) then return ""; out = .Array~new
  do k over conds[sid]~allIndexes~sort
    z = conds[sid][k]; t = "condition:"letters[z[6]]
    if z[10] \== "#NA" then t = t",certificate:"certs[z[10]]; else if z[4] \== "#NA" | z[7] \== "#NA" then t = t",limit:"price(z[4], z[9], z[7]); t = t",action:"acts[z[5]]; out~append(t)
  end
  return out~makeString("L", "|")
::requires "CsvReader.cls"
