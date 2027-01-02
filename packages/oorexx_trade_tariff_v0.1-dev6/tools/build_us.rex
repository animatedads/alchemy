/* build_us.rex -- rexx tools/build_us.rex HTS.JSON RELEASE UKDATA USDATA DAY : the US schedule (USITC, public domain) in the files that TariffBook reads.
 *  HTS.JSON: https://hts.usitc.gov/reststop/exportList?from=0101&to=9999&format=JSON&styles=false ; RELEASE: the name that /reststop/currentRelease gives.
 *  UKDATA gives chapter titles (the same in every country of the Harmonized System), country names and the everyday words of HMRC.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg src rel uk to day .; if day == "" then do; say "rexx tools/build_us.rex HTS.JSON RELEASE UKDATA USDATA DAY"; exit 1; end
tab = "09"x; nl = "0A"x; s = .Stream~new(src); x = s~open("read"); all = .json~new~fromJson(s~charIn(1, s~chars)); s~close
title = .StringTable~new; do z over lines(uk"/codes.tsv"); parse var z . (tab) c (tab) . (tab) p (tab) . (tab) t; if p = 0 & c~right(8) == "00000000" then title[c~left(2)] = t; end
/* countries */
name = .StringTable~new; do z over lines(uk"/areas.tsv"); parse var z k (tab) n (tab); if k~length = 2 & wordPos(k, "EU XI QP QQ QR QS QU QV QW QX QY QZ") = 0 then name[k] = n; end
member = .Directory~new; member["COL2"] = "CU KP RU BY"; member["USMCA"] = "CA MX"; member["CAFTA"] = "CR DO SV GT HN NI"; member["EU"] = "AT BE BG CY CZ DE DK EE ES FI FR GR HR HU IE IT LT LU LV MT NL PL PT RO SE SI SK"
groupName = .Directory~new; groupName["COL2"] = "the countries of column 2: Cuba, North Korea, Russia, Belarus"; groupName["USMCA"] = "Canada and Mexico"; groupName["CAFTA"] = "Costa Rica, Dominican Republic, El Salvador, Guatemala, Honduras, Nicaragua"; groupName["EU"] = "European Union"
/* programmes of the special column. Of those with many countries only the general note is named: the list of countries is there and changes */
prog = .Directory~new
call one "AU", "AU", "United States-Australia Free Trade Agreement (general note 28)"; call one "BH", "BH", "United States-Bahrain Free Trade Agreement (general note 30)"; call one "CL", "CL", "United States-Chile Free Trade Agreement (general note 26)"
call one "CO", "CO", "United States-Colombia Trade Promotion Agreement (general note 34)"; call one "IL", "IL", "United States-Israel Free Trade Area (general note 8)"; call one "JO", "JO", "United States-Jordan Free Trade Area (general note 18)"; call one "JP", "JP", "United States-Japan Trade Agreement (general note 36)"
call one "KR", "KR", "United States-Korea Free Trade Agreement (general note 33)"; call one "MA", "MA", "United States-Morocco Free Trade Agreement (general note 27)"; call one "OM", "OM", "United States-Oman Free Trade Agreement (general note 31)"; call one "PA", "PA", "United States-Panama Trade Promotion Agreement (general note 35)"
call one "PE", "PE", "United States-Peru Trade Promotion Agreement (general note 32)"; call one "SG", "SG", "United States-Singapore Free Trade Agreement (general note 25)"; call one "NP", "NP", "Nepal preference programme"; call one "CA", "CA", "goods of Canada"
call one "S", "USMCA", "United States-Mexico-Canada Agreement (general note 11)"; call one "S+", "USMCA", "United States-Mexico-Canada Agreement (general note 11)"; call one "P", "CAFTA", "Dominican Republic-Central America Free Trade Agreement (general note 29)"; call one "P+", "CAFTA", "Dominican Republic-Central America Free Trade Agreement (general note 29)"
call many "A", "GN4", "Generalized System of Preferences", "4"; call many "A*", "GN4", "Generalized System of Preferences, without some countries", "4"; call many "A+", "GN4", "Generalized System of Preferences, least-developed countries only", "4"
call many "D", "GN16", "African Growth and Opportunity Act", "16"; call many "E", "GN7", "Caribbean Basin Economic Recovery Act", "7"; call many "E*", "GN7", "Caribbean Basin Economic Recovery Act", "7"; call many "R", "GN17", "Caribbean Basin Trade Partnership Act", "17"; call many "J", "GNJ", "Andean Trade Preference Act", "about it"; call many "J*", "GNJ", "Andean Trade Preference Act", "about it"
call goods "B", "Automotive Products Trade Act", "5"; call goods "C", "Agreement on Trade in Civil Aircraft", "6"; call goods "K", "Agreement on Trade in Pharmaceutical Products", "13"; call goods "L", "Uruguay Round concessions on intermediate chemicals for dyes", "14"
/* the codes. A line without a number is a title; it takes the number of the next line that has one */
n = 0; codes = .Array~new; m = .StringTable~new; notes = .StringTable~new; stack = .Array~new; chapter = ""; strange = .StringTable~new; c99 = .StringTable~new
do z over all; if z["htsno"] \== .nil then if z["htsno"]~left(4) == "9903" | z["htsno"]~left(4) == "9904" then c99[z["htsno"]] = z; end
next = ""; num = .Array~new; do i = all~items to 1 by -1; h = text(all[i], "htsno"); if h \== "" then next = h; num[i] = next; end
do i = 1 to all~items
  z = all[i]; h = text(z, "htsno"); code = num[i]~changeStr(".", ""); if code == "" then iterate; code = code~left(10, "0"); ch = code~left(2); if ch == "99" then leave; if ch == "98" & h == "" then nop
  if ch \== chapter then do; chapter = ch; n = n + 1; t = "CHAPTER" ch; if title~hasIndex(ch) then t = title[ch]; if ch == "98" then t = "SPECIAL CLASSIFICATION PROVISIONS"; codes~append(n || tab || ch"00000000"tab"80"tab"0"tab || day || tab || t); top = n; stack = .Array~new; end
  n = n + 1; d = z["indent"] + 1; p = 0; do k = d - 1 to 1 by -1; if stack~hasIndex(k) then do; p = stack[k]; leave; end; end; if p = 0 then p = top
  stack[d] = n; do k = d + 1 to stack~size; if stack~hasIndex(k) then stack~remove(k); end
  suffix = "80"; if h == "" then suffix = "10"; codes~append(n || tab || code || tab || suffix || tab || p || tab || day || tab || clean(text(z, "description")))
  g = clean(text(z, "general")); if g \== "" then call put n, "103", "1011", "COL2", g, ""
  o = clean(text(z, "other")); if o \== "" then call put n, "106", "COL2", "", o, ""
  rest = clean(text(z, "special"))
  do while rest~pos("(") > 0
    parse var rest rate "(" list ")" rest; rate = rate~strip; if rate == "" then rate = "see the schedule"
    do q over list~translate(",", "(")~changeStr(" ", "")~makeArray(","); if q == "" then iterate
      if \prog~hasIndex(q) then do; strange[q] = 1; iterate; end; parse value prog[q] with area "|" ty "|" says; notes["SPI-"q] = says; call put n, ty, area, "", rate, "SPI-"q; end
  end
  if z["units"] \== .nil then if z["units"]~items > 0 then do; u = ""; do w over z["units"]; if w~string~strip \== "" & w~string~strip \== "X" then u = u "and" w~string~strip; end; if u \== "" then call put n, "109", "1011", "", u~subWord(2), ""; end
  /* lines of chapter 99 named at this code, and what else the footnotes say */
  if z["footnotes"] \== .nil then do f over z["footnotes"]
    v = clean(f["value"]~string); named = 0
    do while v~pos("99") > 0
      at = v~pos("99"); ref = v~substr(at, 10); v = v~substr(at + 2); if ref~translate("##########", "0123456789") \== "####.##.##" then iterate
      named = 1; if \c99~hasIndex(ref) then iterate; notes["C"ref] = ref":" clean(text(c99[ref], "description")); call put n, "695", areaOf(text(c99[ref], "description")), "", ratesOf(c99[ref]), "C"ref
    end
    if \named then do; w = clean(f["value"]~string); if w~pos("Excise") > 0 | w~left(3) == "See" then do; key = "F"fold(w); notes[key] = w; call put n, "697", "1011", "", "", key; end; end
  end
end
/* lines of chapter 99 that name a country and add to the duty. 9903.01 to 9903.03 rested on IEEPA and section 122 and are no longer collected */
k99 = 0
do ref over c99~allIndexes~sort
  if ref~left(4) \== "9903" | wordPos(ref~substr(6, 2), "01 02 03") > 0 then iterate
  t = clean(text(c99[ref], "description")); a = areaOf(t); if a == "1011" then iterate; r = ratesOf(c99[ref]); if r~verify("0123456789", "M") = 0 then iterate
  notes["C"ref] = ref":" t; do q over a~makeArray(" "); call put "ALL", "696", q, "", r, "C"ref; end; k99 = k99 + 1
end
call write to"/codes.tsv", "sid"tab"code"tab"suffix"tab"parent"tab"from"tab"description", codes
out = .Stream~new(to"/measures.tsv"); x = out~open("write replace"); idx = .Array~new; at = 1; rows = 0
do k over m~allIndexes~sort; t = m[k]~makeString("L", nl) || nl; out~charOut(t); idx~append(k || tab || at || tab || t~length); at = at + t~length; rows = rows + m[k]~items; end; out~close
call write to"/measures.idx", "sid"tab"at"tab"bytes", idx
/* which countries a programme with many countries is for stands in its general note only; column 2 has none */
a = .Array~new; do k over name~allIndexes~sort; g = "1011"; do q over member~allIndexes~sort; if member[q]~wordPos(k) > 0 then g = g q; end; if member["COL2"]~wordPos(k) = 0 then g = g "GN4 GN7 GN16 GN17 GNJ PROD"; a~append(k || tab || name[k] || tab"0"tab || g); end
do q over groupName~allIndexes~sort; a~append(q || tab || groupName[q] || tab"1"tab); end; a~append("1011"tab"all countries"tab"1"tab); call write to"/areas.tsv", "area"tab"name"tab"group"tab"in", a
call write to"/types.tsv", "type"tab"way"tab"says", .Array~of("103"tab"0"tab"General rate of duty (column 1)", "106"tab"0"tab"Duty of column 2", "109"tab"0"tab"Unit of quantity", "141"tab"0"tab"Special rate for certain goods (column 1)", "142"tab"0"tab"Special rate (column 1)", "695"tab"0"tab"Line of chapter 99 that the schedule names at this code", "696"tab"0"tab"Line of chapter 99 that names the country", "697"tab"0"tab"Footnote of the schedule")
a = .Array~new; do k over notes~allIndexes~sort; a~append(k || tab || notes[k]); end; call write to"/footnotes.tsv", "footnote"tab"says", a
none = .Array~new; call write to"/conditions.tsv", "number"tab"conditions", none; call write to"/certificates.tsv", "certificate"tab"says", none; call write to"/actions.tsv", "action"tab"says", none; call write to"/notes.tsv", "chapter"tab"note", none
call write to"/laws.tsv", "number"tab"law"tab"address", .Array~of("1"tab"HTSUS" rel || tab"https://hts.usitc.gov/")
/* the everyday words point to the six digits that all countries share; the longest that the US has */
have = .StringTable~new; do z over codes; parse var z . (tab) c (tab) sf (tab); if sf == "80" then have[c] = 1; end
a = .Array~new; lost = 0; do z over lines(uk"/words.tsv"); parse var z w (tab) c (tab) .; do len over .Array~of(6, 4); k = c~left(len)~left(10, "0"); if have~hasIndex(k) then leave; end; if have~hasIndex(k) then a~append(w || tab || k || tab"80"); else lost = lost + 1; end
call write to"/words.tsv", "words"tab"code"tab"suffix", a
say codes~items "codes," rows "lines on" m~items "codes," k99 "lines of chapter 99 that name a country," a~items "everyday words," lost "without a place; programmes not known:" strange~allIndexes~sort~makeString("L", " ")
exit 0
one: parse arg k_, area_, says_; prog[k_] = area_"|142|Programme" k_":" says_". The goods must meet its rules of origin."; return
many: parse arg k_, area_, says_, n_; prog[k_] = area_"|142|Programme" k_":" says_". Only for the countries named in general note" n_", and only while the programme is in force: check both."; if \member~hasIndex(area_) then do; member[area_] = ""; groupName[area_] = "only the countries named in general note" n_; end; return
goods: parse arg k_, says_, n_; prog[k_] = "PROD|141|Programme" k_":" says_". Only for goods described in general note" n_"."; if \member~hasIndex("PROD") then do; member["PROD"] = ""; groupName["PROD"] = "countries that have the general rate, for the goods described"; end; return
put: parse arg s_, ty_, area_, no_, du_, fo_; if \m~hasIndex(s_) then m[s_] = .Array~new; do a_ over area_~makeArray(" "); m[s_]~append(.Array~of(s_, ty_, a_, no_, du_, "", "", "", "", fo_, "", 1)~makeString("L", tab)); end; return
text: procedure
  use arg z, k; if z[k] == .nil then return ""; return z[k]~string
clean: procedure
  parse arg t; do forever; q = t~pos("<"); if q = 0 then leave; e = t~pos(">", q); if e = 0 then leave; t = t~left(q - 1) || t~substr(e + 1); end; return t~translate("    ", "090A0D00"x)~changeStr("C2A0"x, " ")~space
fold: procedure
  parse arg t; k = 0; do i = 1 to t~length; k = (k * 31 + t~subChar(i)~c2d) // 999983; end; return k~right(6, 0)
ratesOf: procedure
  use arg z; r = clean(text(z, "general")); if r == "" then r = clean(text(z, "other")); return r~changeStr("The duty provided in the applicable subheading", "the normal duty")
/* the countries that a description of chapter 99 says the goods are of */
areaOf: procedure expose name
  parse arg t; out = .Set~new; rest = t
  do forever
    p = 0; do w over .Array~of("product of ", "products of ", "product of the ", "products of the "); q = rest~pos(w); if q > 0 then if p = 0 | q + w~length > p then p = q + w~length; end
    if p = 0 then leave; rest = rest~substr(p); seg = rest~left(160); e = seg~pos(","); do stop over .Array~of(" as provided", " that ", " which ", " classified", ";", " described", " other than", " not ", " or where"); q = seg~pos(stop); if q > 0 & (e = 0 | q < e) then e = q; end; if e = 0 then e = seg~length + 1; seg = " "seg~left(e - 1)" "; seg = seg~translate("   ", ",.()")
    if seg~pos(" any country ") > 0 then return "1011"
    do k over name~allIndexes; if seg~pos(" "name[k]" ") > 0 then out~put(k); end
    if seg~pos(" Korea ") > 0 & seg~pos("North Korea") = 0 then out~put("KR"); if seg~pos("Russian Federation") > 0 then out~put("RU"); if seg~pos("European Union") > 0 then out~put("EU"); if seg~pos("Türkiye") > 0 | seg~pos("Turkey") > 0 then out~put("TR"); if seg~pos("Burma") > 0 then out~put("MM"); if seg~pos("Taiwan") > 0 then out~put("TW")
    if seg~pos("Kingdom") > 0 then out~put("GB"); if seg~pos("Viet") > 0 then out~put("VN")
  end
  if out~items = 0 then return "1011"; return out~allIndexes~sort~makeString("L", " ")
lines: procedure
  parse arg f; s = .Stream~new(f); if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" f); a = s~makeArray; s~close; a~delete(1); return a
write: procedure
  use arg f, head, rows; s = .Stream~new(f); x = s~open("write replace"); s~lineOut(head); do r over rows; s~lineOut(r); end; s~close; return
::requires "json.cls"
