/* build_au.rex -- rexx tools/build_au.rex ROWS UKDATA AUDATA DAY : the Australian Working Tariff in the files that TariffBook and TariffMeasures read.
 *  ROWS: the folder that tools/htm2tsv.py wrote from the pages of the Australian Border Force (Creative Commons Attribution 3.0 Australia).
 *  UKDATA gives chapter titles, country names and the everyday words of HMRC. What a rate that is not shown means stands under every schedule:
 *  Free for NZ, PG, FI, DC and LDC; the DCS rate for DCT; the general rate for CA, and for DCS; Free for an agreement whose schedule does not name the code.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg src uk to day .; if day == "" then do; say "rexx tools/build_au.rex ROWS UKDATA AUDATA DAY"; exit 1; end
tab = "09"x; nl = "0A"x; call SysMkDir to
title = .StringTable~new; do z over lines(uk"/codes.tsv", 1); parse var z . (tab) c (tab) . (tab) p (tab) . (tab) t; if p = 0 & c~right(8) == "00000000" then title[c~left(2)] = t; end
name = .StringTable~new; do z over lines(uk"/areas.tsv", 1); parse var z k (tab) n (tab); if k~length = 2 & wordPos(k, "EU XI QP QQ QR QS QU QV QW QX QY QZ") = 0 then name[k] = n; end
/* the agreements in force: schedule, group, page, name, the countries for which it is in force (pages of the Border Force, read on 1 January 2027) */
fta = .Array~new; parties = .Directory~new; fname = .Directory~new
call agreement "4a SAFTA singapore SG", "Singapore-Australia Free Trade Agreement"; call agreement "5 AUSFTA united-states US", "Australia-United States Free Trade Agreement"; call agreement "6 TAFTA thailand TH", "Thailand-Australia Free Trade Agreement"
call agreement "6a PAFTA peru PE", "Peru-Australia Free Trade Agreement"; call agreement "7 ACLFTA chile CL", "Australia-Chile Free Trade Agreement"; call agreement "8 AANZFTA asean BN KH ID LA MY MM NZ PH SG TH VN", "ASEAN-Australia-New Zealand Free Trade Agreement"
call agreement "8a PACER pacer-plus CK KI NZ NU WS SB TO TV VU", "Pacific Agreement on Closer Economic Relations Plus"; call agreement "8b CPTPP comprehensive-and-progressive-agreement-for-trans-pacific-partnership BN CA CL JP MY MX PE NZ SG VN GB", "Comprehensive and Progressive Agreement for Trans-Pacific Partnership"
call agreement "9 MAFTA malaysia MY", "Malaysia-Australia Free Trade Agreement"; call agreement "9a IACEPA indonesia ID", "Indonesia-Australia Comprehensive Economic Partnership Agreement"; call agreement "10 KAFTA korea KR", "Korea-Australia Free Trade Agreement"
call agreement "10a AIECTA india IN", "Australia-India Economic Cooperation and Trade Agreement"; call agreement "11 JAEPA japan JP", "Japan-Australia Economic Partnership Agreement"; call agreement "12 CHAFTA china CN", "China-Australia Free Trade Agreement"
call agreement "13 AHKFTA hong-kong HK", "Australia-Hong Kong Free Trade Agreement"; call agreement "14 RCEP regional-comprehensive-economic-partnership-agreement BN KH CN ID JP KR LA MY NZ PH SG TH VN", "Regional Comprehensive Economic Partnership Agreement"
call agreement "15 AUKFTA united-kingdom GB", "Australia-United Kingdom Free Trade Agreement"; call agreement "16 AUAECEPA uae AE", "Australia-United Arab Emirates Comprehensive Economic Partnership Agreement"
/* the rows by page; classes of countries of schedule 1, in the order of its tables */
page = .StringTable~new; do z over lines(src"/rows.tsv", 0); parse var z k (tab) rest; if \page~hasIndex(k) then page[k] = .Array~new; page[k]~append(rest); end
foot = .StringTable~new; do z over lines(src"/foot.tsv", 0); parse var z k (tab) rest; foot[k] = rest; end
class_ = .Directory~new; do q over .Array~of("GFI", "GLDC", "GDC", "GDCS", "GDCT"); class_[q] = ""; end; t = 0; order = .Array~of("GFI", "GLDC", "GLDC", "GDC", "GDC", "GDCS", "GDCS", "GDCT", "GDCT")
do z over page["sch-1"]; parse var z n (tab) k (tab) .; if k == "Abbreviation" then do; t = t + 1; iterate; end; if k~length \= 2 then iterate; k = k~upper; if \name~hasIndex(k) then name[k] = n; class_[order[t]] = class_[order[t]] k; end
if t \= 9 then do; say "schedule 1 has" t "tables, not 9: read it again"; exit 1; end
/* schedule 3 */
n = 0; codes = .Array~new; m = .StringTable~new; alias = .Array~new; notes = .StringTable~new; sidOf = .StringTable~new; general = .StringTable~new; odd = .Array~new
do ch_ = 1 to 97
  ch = ch_~right(2, 0); if \page~hasIndex(ch) then iterate; n = n + 1; top = n; t = "Chapter" ch_; if title~hasIndex(ch) then t = title[ch]; call code top, ch"00000000", "80", 0, t
  near = .StringTable~new; ua = foot[ch]~pos("if a DC rate is shown") > 0; cur = ""; dots = .Array~new; single = 0
  do z over page[ch]
    c = z~makeArray(tab); ref = c[1]~strip("T", "*")~strip("T", "#")~strip; if c[1]~left(9) == "Reference" then do; cur = ""; iterate; end
    if isRef(ref) then do
      digits = ref~changeStr(".", ""); stat = cell(c, 2); unit = cell(c, 3); says = cell(c, 4); rate = cell(c, 5); if rate~left(4) == "View" then rate = ""
      p = top; do l = digits~length - 1 to 4 by -1; if near~hasIndex(digits~left(l)) then do; p = near[digits~left(l)]; leave; end; end
      n = n + 1; near[digits] = n; sf = "80"; if digits~length = 5 | digits~length = 7 then sf = "10"; call code n, digits~left(10, "0"), sf, p, plain(says)
      cur = ""; if digits~length = 8 then do; cur = digits; curSid = n; dots = .Array~new; sidOf[digits] = n; if stat \== "" then do; call unitLine n, unit, stat; alias~append(digits || stat || tab || n); end; if rate == "" then do; odd~append(ref "has no rate"); call put n, "103", "1011", "", "the source shows no rate for this code", "", "", ""; end; else call rates n, digits, rate, ua; end
      iterate
    end
    if cur == "" then do; if z~changeStr(tab, "")~strip \== "" & ref~datatype("W") then odd~append(ch":" z~left(80)); iterate; end
    /* some lines keep the empty cell of the number in front */
    if ref == "" & c~items > 2 then do; w = cell(c, 2); if (w~length = 2 & w~datatype("W")) | (cell(c, 3) == "" & cell(c, 4) \== "") then do; c~delete(1); ref = c[1]~strip; end; else if w \== "" & cell(c, 3)~right(1) == ":" then c[2] = ""; end
    if ref~length = 2 & ref~datatype("W") then do; stat = ref; unit = cell(c, 2); says = cell(c, 3); end; else if ref == "" & cell(c, 2) == "" & cell(c, 3) \== "" then do; stat = ""; says = cell(c, 3); end; else do; if z~changeStr(tab, "")~strip \== "" then odd~append(ch":" z~left(80)); iterate; end
    d = says~verify(".") - 1; if d < 0 then d = 0; p = curSid; do l = d to 1 by -1; if dots~hasIndex(l) then do; p = dots[l]; leave; end; end
    n = n + 1; if stat == "" then do; call code n, cur || "00", "10", p, plain(says); dots[d + 1] = n; do l = d + 2 to dots~size; if dots~hasIndex(l) then dots~remove(l); end; end
    else do; if d = 0 & says~right(1) \== ":" then dots = .Array~new; call code n, cur || stat, "80", p, plain(says); call unitLine n, unit, stat; end
  end
end
/* the agreements: what their schedule says of a code, else Free */
lost = 0; says_ = .StringTable~new
do a over fta
  parse var a sch g .; table = scheduleOf(sch)
  do k over table; if \sidOf~hasIndex(k) then lost = lost + 1; end
  do k over general~allIndexes~sort
    s = sidOf[k]; e = .nil; if table~hasIndex(k) then e = table[k]
    if e == .nil then do; do w over general[k]; parse var w f (tab) u; call put s, "142", "F"g, "", "Free", f, u, "SPI-"g; end; iterate; end
    do w over e; parse var w area (tab) without (tab) f (tab) u (tab) rate (tab) cond; fk = "SPI-"g; if cond \== "" then do; fk = "SPI-"g"-"fold(cond); notes[fk] = fname[g] "For:" cond; end; if area == "" then area = "F"g; if u == "" | u >> day | u == day then call put s, "142", area, without, rate, f, u, fk; end
  end
end
/* goods of Russia and Belarus */
notes["SPI-RUBY"] = "Section 18A of the Customs Tariff Act 1995: on top of the general rate, also where that is Free. Until 24 October 2027."
do k over .Array~of("RU", "BY"); call put "ALL", "695", k, "", "35% of the customs value", "", "2027-10-24", "SPI-RUBY"; end
notes["SPI-NZ"] = "Goods of New Zealand (ANZCERTA). The goods must meet its rules of origin."; notes["SPI-PG"] = "Goods of Papua New Guinea. The goods must meet the rules of origin."; notes["SPI-CA"] = "Goods of Canada (Canada rate). The goods must meet the rules of origin."
notes["SPI-FI"] = "Goods of a Forum Island Country. The goods must meet the rules of origin."; notes["SPI-LDC"] = "Goods of a Least Developed Country. The goods must meet the rules of origin."; notes["SPI-DC"] = "DC rate, for developing countries of part 3 of Schedule 1. The goods must meet the rules of origin."
notes["SPI-DCS"] = "DCS rate, for the countries and places of part 4 of Schedule 1. The goods must meet the rules of origin."; notes["SPI-DCT"] = "DCT rate, for Hong Kong, Korea, Singapore and Taiwan. The goods must meet the rules of origin."; notes["SPI-MY"] = "Goods of Malaysia. The goods must meet the rules of origin."
notes["SPI-UA"] = "Goods of Ukraine, section 18B of the Customs Tariff Act 1995. Until 3 July 2028."
do g over fname~allIndexes; notes["SPI-"g] = fname[g] "The goods must originate under it: trade.origin says where its rules are."; end
call write to"/codes.tsv", "sid"tab"code"tab"suffix"tab"parent"tab"from"tab"description", codes; call write to"/alias.tsv", "code"tab"sid", alias
out = .Stream~new(to"/measures.tsv"); x = out~open("write replace"); idx = .Array~new; at = 1; rows = 0
do k over m~allIndexes~sort; t = m[k]~makeString("L", nl) || nl; out~charOut(t); idx~append(k || tab || at || tab || t~length); at = at + t~length; rows = rows + m[k]~items; end; out~close
call write to"/measures.idx", "sid"tab"at"tab"bytes", idx
a = .Array~new; do k over name~allIndexes~sort; g = "1011"; do q over class_~allIndexes~sort; if class_[q]~wordPos(k) > 0 then g = g q; end; do q over parties~allIndexes~sort; if parties[q]~wordPos(k) > 0 then g = g "F"q; end; a~append(k || tab || name[k] || tab"0"tab || g); end
a~append("GFI"tab"Forum Island Countries"tab"1"tab); a~append("GLDC"tab"Least Developed Countries"tab"1"tab); a~append("GDC"tab"developing countries with the DC rate"tab"1"tab); a~append("GDCS"tab"developing countries and places with the DCS rate"tab"1"tab); a~append("GDCT"tab"Hong Kong, Korea, Singapore and Taiwan"tab"1"tab)
do q over parties~allIndexes~sort; a~append("F"q || tab"parties to the" fname[q]~strip("T", ".") || tab"1"tab); end; a~append("1011"tab"all countries"tab"1"tab); call write to"/areas.tsv", "area"tab"name"tab"group"tab"in", a
call write to"/types.tsv", "type"tab"way"tab"says", .Array~of("103"tab"0"tab"General rate of duty", "109"tab"0"tab"Unit of quantity", "142"tab"0"tab"Preference rate", "695"tab"0"tab"Additional duty")
a = .Array~new; do k over notes~allIndexes~sort; a~append(k || tab || notes[k]); end; call write to"/footnotes.tsv", "footnote"tab"says", a
none = .Array~new; call write to"/conditions.tsv", "number"tab"conditions", none; call write to"/certificates.tsv", "certificate"tab"says", none; call write to"/actions.tsv", "action"tab"says", none
call write to"/notes.tsv", "chapter"tab"note", lines(src"/notes.tsv", 0)
base = "https://www.abf.gov.au/importing-exporting-and-manufacturing/"; call write to"/laws.tsv", "number"tab"law"tab"address", .Array~of("1"tab"Customs Tariff Act 1995, Working Tariff"tab || base"tariff-classification/current-tariff")
/* the agreements as schemes for trade.origin */
a = .Array~new; do z over fta; parse var z sch g pg rest; a~append(.Array~of("AU", g~lower, fname[g]~strip("T", "."), rest, 0, "", fname[g]~strip("T", ".") "(Australian Border Force)@"base"fta/free-trade-agreements/"pg, "", "")~makeString("L", tab)); end
a~append(.Array~of("AU", "anzcerta", "Australia-New Zealand Closer Economic Relations Trade Agreement", "NZ", 0, "", "ANZCERTA (Australian Border Force)@"base"fta/free-trade-agreements/new-zealand", "", "")~makeString("L", tab))
other = ""; do q over .Array~of("GFI", "GLDC", "GDC", "GDCS", "GDCT"); do k over class_[q]~makeArray(" "); if k \== "" & other~wordPos(k) = 0 then other = other k; end; end; do k over .Array~of("PG", "CA", "UA"); if other~wordPos(k) = 0 then other = other k; end
a~append(.Array~of("AU", "other", "Other preferential arrangements of Australia (Forum Islands, least developed and developing countries, Papua New Guinea, Canada, Ukraine)", other~space, 1, "", "Other preferential arrangements (Australian Border Force)@"base"fta/other-preferential-arrangements", "", "")~makeString("L", tab))
call write to"/origin.tsv", "place"tab"scheme"tab"title"tab"countries"tab"oneSided"tab"proofs"tab"links"tab"document"tab"rules", a
have = .StringTable~new; do z over codes; parse var z . (tab) c (tab) sf (tab); if sf == "80" then have[c] = 1; end
a = .Array~new; gone = 0; do z over lines(uk"/words.tsv", 1); parse var z w (tab) c (tab) .; do len over .Array~of(6, 4); k = c~left(len)~left(10, "0"); if have~hasIndex(k) then leave; end; if have~hasIndex(k) then a~append(w || tab || k || tab"80"); else gone = gone + 1; end
call write to"/words.tsv", "words"tab"code"tab"suffix", a
say codes~items "codes," sidOf~items "of eight digits," general~items "of them with a duty;" rows "lines;" lost "codes of agreements that the schedule no longer has;" a~items "everyday words," gone "without a place"
say odd~items "odd rows:"; do z over odd; say "  " z; end
exit 0
agreement: parse arg sch_ g_ pg_ rest_, n_; fta~append(sch_ g_ pg_ rest_); parties[g_] = rest_; fname[g_] = n_ "(Schedule" sch_~upper")."; return
code: parse arg s_, c_, f_, p_, t_; codes~append(s_ || tab || c_ || tab || f_ || tab || p_ || tab || day || tab || t_); return
unitLine: parse arg s_, u_, st_; if u_ == "" | u_ == ".." then u_ = "no unit is asked"; call put s_, "109", "1011", "", u_, "", "", "STAT"st_; notes["STAT"st_] = "Statistical code" st_ || "."; return
put: parse arg s_, ty_, area_, no_, du_, fr_, to_, fo_; if \m~hasIndex(s_) then m[s_] = .Array~new; m[s_]~append(.Array~of(s_, ty_, area_, no_, du_, fr_, to_, "", "", fo_, "", 1)~makeString("L", tab)); return
/* one cell of schedule 3: "5% DCS:4% DCT:5% From 1 July 2027: 2% CA: Free" */
rates: procedure expose m tab notes general day
  parse arg s, k, t, ua
  parts = dated(t); duty = .Array~new
  do z over parts
    parse var z f (tab) u (tab) t; if u \== "" & u << day then iterate; r = labels(t); g = r[""]; call put s, "103", "1011", "", g, f, u, ""
    if g == "Free" then iterate; duty~append(f || tab || u)
    five = "Free"; if r["ALL"] \== .nil then five = r["ALL"]; dc = five; if r["DC"] \== .nil then dc = r["DC"]; ldc = five; if r["LDC"] \== .nil then ldc = r["LDC"]
    call put s, "142", "NZ", "", five, f, u, "SPI-NZ"; call put s, "142", "PG", "", five, f, u, "SPI-PG"; call put s, "142", "GFI", "", five, f, u, "SPI-FI"; call put s, "142", "GLDC", "", ldc, f, u, "SPI-LDC"; call put s, "142", "GDC", "", dc, f, u, "SPI-DC"
    /* Hong Kong, Korea, Singapore and Taiwan stand in both lists: for them the DCT rate comes before the DCS rate */
    dcs = r["DCS"]; if dcs \== .nil then call put s, "142", "GDCS", "GDCT", dcs, f, u, "SPI-DCS"; dct = r["DCT"]; if dct == .nil then dct = dcs; if dct \== .nil then call put s, "142", "GDCT", "", dct, f, u, "SPI-DCT"
    if r["CA"] \== .nil then call put s, "142", "CA", "", r["CA"], f, u, "SPI-CA"; if r["MY"] \== .nil then call put s, "142", "MY", "", r["MY"], f, u, "SPI-MY"
    uaRate = "Free"; if ua & (r["ALL"] \== .nil | r["DC"] \== .nil) then uaRate = dc; last = "2028-07-03"; if u \== "" & u << last then last = u; call put s, "142", "UA", "", uaRate, f, last, "SPI-UA"
  end
  if duty~items > 0 then general[k] = duty
  return
/* "x From D Month YYYY: y From ..." -> lines from, to, text */
dated: procedure expose tab
  parse arg t; out = .Array~new; f = ""
  do forever
    p = 0; q = 1; do forever; q = t~pos("From", q); if q = 0 then leave; if t~substr(q + 4)~strip("L")~left(1)~datatype("W") then do; p = q; leave; end; q = q + 4; end
    if p = 0 then do; if t~strip \== "" then out~append(f || tab || tab || t~strip); leave; end
    head = t~left(p - 1)~strip; parse value t~substr(p + 4)~strip("L") with d mo y rest; y = y~strip("T", ":"); if y~length > 4 then do; rest = y~substr(5)~strip("L", ":") rest; y = y~left(4); end; next = date("I", d mo~left(3) y, "N")
    if head \== "" then out~append(f || tab || date("I", date("B", next, "I") - 1, "B") || tab || head); else if f \== "" then raise syntax 93.900 array("a day without a rate:" t); f = next; t = rest
  end
  return out
/* the general rate at "", the others at their name */
labels: procedure
  parse arg t; t = t~changeStr("NZ /", "NZ/")~changeStr("DC/ LDC", "DC/LDC")~changeStr("/SG/SG", "/SG")~changeStr("NZ/PG/FI/DC/LDC/SG", "|@ALL")~changeStr("NZ/PG/FI/DC/LDC", "|@ALL")
  t = t~changeStr("DCS", "|@d1")~changeStr("DCT", "|@d2")~changeStr("DTC", "|@d2")~changeStr("LDC:", "|@d3")~changeStr("DC:", "|@d4")~changeStr("CA:", "|@CA")~changeStr("MY:", "|@MY"); r = .Directory~new; names = .Directory~new; names["d1"] = "DCS"; names["d2"] = "DCT"; names["d3"] = "LDC"; names["d4"] = "DC"; names["CA"] = "CA"; names["MY"] = "MY"; names["ALL"] = "ALL"
  r[""] = t~makeArray("|")[1]~space
  do i = 2 to t~makeArray("|")~items; z = t~makeArray("|")[i]; if z~left(4) == "@ALL" then l = 4; else l = 3; r[names[z~substr(2, l - 1)]] = z~substr(l + 1)~strip~strip("L", ":")~strip("L", ";")~space; end
  return r
/* schedule 4A to 16: code -> lines area, without, from, to, rate, for what */
scheduleOf: procedure expose page tab day
  parse arg sch; out = .StringTable~new; raw = .Array~new; keys = .Array~of(sch); if sch == "14" then keys = .Array~of("14", "14-2", "14-3"); cur = ""; cond = ""; open = .false; joined = .false
  do k over keys; do z over page["sch-"k]
    c = z~makeArray(tab); if cell(c, 1) == "Item" then iterate; ref = cell(c, 2); mid = cell(c, 3); rate = cell(c, 4); if k~pos("-") > 0 then do; rate = mid; mid = ""; end
    star = ref~right(1) == "*"; ref = ref~strip("T", "*")~strip
    if isRef(ref) then do; cur = ref~changeStr(".", ""); cond = ""; open = .true; joined = .false; end
    else if ref \== "" then do; w = noRate(ref); if w \== "" then do; if open & cond \== "" then cond = cond w; else cond = w; open = .true; end; end
    if mid \== "" then do; w = noRate(mid); if w~left(5) == "From " then rate = w rate; else if w \== "" then do; if open & cond \== "" then cond = cond w; else cond = w; open = .true; end; end
    if rate == "" | cur == "" then iterate
    open = .false; if joined then do; l = raw[raw~last]; raw[raw~last] = l rate; end; else raw~append(cur || tab || cond || tab || rate)
    joined = rate~right(5) == " plus"
  end; end
  /* the lines of one code and condition, in order of their days */
  by = .StringTable~new; order = .Array~new
  do z over raw; parse var z c (tab) w (tab) rate; key = c || tab || w; if \by~hasIndex(key) then do; by[key] = rate; order~append(key); end; else by[key] = by[key] rate; end
  do key over order
    parse var key c (tab) w; area = ""; without = ""; if w~left(14) == "United Kingdom" then do; area = "GB"; w = w~substr(15)~strip("L", ":")~strip; end; else if w~left(5) == "Other" & by~hasIndex(c || tab"United Kingdom:") then do; without = "GB"; w = ""; end
    if \out~hasIndex(c) then out[c] = .Array~new
    do x over dated(by[key]); parse var x f (tab) u (tab) rate; out[c]~append(area || tab || without || tab || f || tab || u || tab || rate~space || tab || w); end
  end
  return out
noRate: procedure
  parse arg t; do forever; p = t~pos("(Rate No"); if p = 0 then leave; e = t~pos(")", p); if e = 0 then e = t~length; t = t~left(p - 1) || t~substr(e + 1); end; return t~strip
isRef: procedure
  parse arg t; return t~length >= 4 & t~verify("0123456789.") = 0 & t~left(4)~datatype("W") & t~pos(".") \= 4
cell: procedure
  use arg c, i; if \c~hasIndex(i) then return ""; return c[i]~strip
plain: procedure
  parse arg t; t = t~strip("L", ".")~strip; do while t~left(1) == "-"; t = t~substr(2)~strip("L"); end; if t~verify(xrange("lower"), "M") = 0 then t = t~left(1) || t~substr(2)~lower; return t
fold: procedure
  parse arg t; k = 0; do i = 1 to t~length; k = (k * 31 + t~subChar(i)~c2d) // 999983; end; return k~right(6, 0)
lines: procedure
  parse arg f, head; s = .Stream~new(f); if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" f); a = s~makeArray; s~close; if head then a~delete(1); return a
write: procedure
  use arg f, head, rows; s = .Stream~new(f); x = s~open("write replace"); s~lineOut(head); do r over rows; s~lineOut(r); end; s~close; return
