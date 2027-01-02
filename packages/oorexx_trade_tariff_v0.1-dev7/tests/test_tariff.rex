/* test_tariff.rex -- TT01 to TT14 of tests/expected.txt. Makes the book in a folder of its own. No network.
 *  rexx tests/test_tariff.rex          for Autobuild: the book of six chapters, the whole lists without books (about 25 s here)
 *  rexx tests/test_tariff.rex whole    before a version is sent: the three whole books, and how often the right heading is found (about 2 minutes here)
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg whole .; whole = (whole == "whole"); parse source . . me; base = me~left(me~lastPos("/tests/") - 1); fails = 0; w = "/tmp/tariff-test."SysQueryProcess("PID"); address system 'mkdir -p "'w'"'; D = "2027-01-01"
/* TT03: what is left of a book of another list */
s = .Stream~new(w"/book.ready"); x = s~open("write replace"); s~lineOut("another list"); s~close; s = .Stream~new(w"/book"); x = s~open("write replace"); s~lineOut("rubbish"); s~close
from = base"/data"; if \whole then do; from = w"/little"; address system 'rexx "'base'/tools/little.rex" "'base'/data" "'from'" 04 42 61 84 85 87'; end
b = .TariffBook~open(w"/book", from); call ok "TT01 the book is made, and its day is known", b~made & b~day == D, b~day
b2 = .TariffBook~open(w"/book", from); call ok "TT03 a book of another list is made again", b~made & b~find("honey")~items > 0, ""
call ok "TT02 the second opening makes nothing", \b2~made, ""
all = 0; first = 0; five = 0
if whole then do
do g over .Array~of("goods_dev", "goods_test", "goods_test2", "goods_test3"); do z over .Stream~new(base"/tests/"g".txt")~makeArray
  if z~left(1) == "#" then iterate; parse var z ask "|" want; all = all + 1; r = b~find(ask, 5); at = 0; do i = 1 to r~items; if want~wordPos(r[i]["code"]) > 0 then do; at = i; leave; end; end
  first = first + (at = 1); five = five + (at > 0); end; end
call ok "TT04 of 228 goods at least 188 first and 212 in the first five", all = 228 & first >= 188 & five >= 212, all first five
end
r = b~find("electric kettle"); call ok "TT05 an answer says what led to it", r[1]["code"] == "8516" & r[1]["words"][1] == "kettles, electric" & r[1]["how"] == "WORDS", ""
l = ""; do q over .Array~of("o'clock kettle", '" & NOT "', "%%%", "", "zzqqxx", copies("kettle ", 300), "'; DROP TABLE WORDS; --"); r = b~find(q); l = l r~items; end; r = b~find("kettles"); call ok "TT06 odd questions are answered and harm nothing", r~items > 0 & l~word(4) = 0, l
/* from here the whole list */
if \whole then b = .TariffBook~ofPlace("UK", .false); m = .TariffMeasures~new(b, base"/data")
p = b~path("6109 10 00 10"); call ok "TT07 the way down to a code", p~items = 4 & p[1]~code == "6100000000" & p[4]~says == "T-shirts" & b~isFinal(p[4]) & \b~isFinal(p[2]), p~items
k = b~below("6109"); call ok "TT08 what is below a code", k~items = 2 & k[1]~code == "6109100000" & b~below("9999") == .nil, k~items
a = m~details("8516797090", "IMPORT", "CN", D); call ok "TT09 a kettle from China: 2%, nothing forbidden", a["status"] == "FOUND" & a["duties"]~items = 1 & a["duties"][1]["duty"] == "2%" & a["controls"]~items = 0, a["status"]
a = m~details("6109100010", "EXPORT", "RU", D); call ok "TT10 T-shirts to Russia: one of two certificates or no export", a["controls"]~items = 1 & a["controls"][1]["conditions"][1]["ways"]~items >= 2 & a["controls"][1]["conditions"][1]["otherwise"] == "Export is not allowed", a["controls"]~items
c = m~details("6109100010", "EXPORT", "FR", D); call ok "TT11 to France nothing of the kind", c["controls"]~items = 0, c["controls"]~items
a = m~details("2903998020", "IMPORT", "TR", D); c = m~details("3907619020", "IMPORT", "CN", D); call ok "TT12 a code that ended on 31 December is gone, one that began on 1 January is there", a["status"] == "NOT_FOUND" & c["status"] == "FOUND" & c["duties"]~items > 0, a["status"] c["status"]
a = m~details("7208100000", "IMPORT", "KP", D); l = 0; do z over a["lower"]; l = l + (z["quota"] == "058110"); end; c = m~details("8516", "IMPORT", "CN", D)
call ok "TT13 an ended quota is not offered, and a heading is not final", l = 0 & c["status"] == "NOT_FINAL", l c["status"]
l = ""; do q over .Array~of("2026-12-31", "tomorrow", "2027-02-30"); a = m~details("8516797090", "IMPORT", "CN", q); l = l a["status"]; end; call ok "TT14 a day before the list, or no day, is refused; countries go by letters or name", l == " DAY_BEFORE_THE_LIST INVALID_DAY INVALID_DAY" & m~country("turkey") == "TR" & m~country("fr") == "FR" & m~country("Atlantis") == .nil, l
n = 0; found = 0; do z over b~below("6109"); a = m~details(z~code, "IMPORT", "VN", D); n = n + a["coming"]~items; end; call ok "TT15 what changes later stands apart, with its day", n >= 0 & lateOnly(m, D), n
call ok "TT16 ready says whether there is a book of this list, and makes none", .TariffBook~ready(w"/book", from) & \.TariffBook~ready(w"/none") & \SysFileExists(w"/none"), ""
/* the EU and the US */
x = value("TRADE_TARIFF_BOOK", w"/book", "ENVIRONMENT"); e = .TariffBook~ofPlace("EU", whole); u = .TariffBook~ofPlace("US", whole); call ok "TT17 a book for each place, with its own list", e~place == "EU" & u~place == "US" & b~place == "UK" & e~day == D & u~day == D, e~place u~place b~place
if whole then do
l = ""; do pair over .Array~of(b, e, u); r = pair~find("electric kettle"); l = l r[1]["code"]; end; r1 = u~find("car tires"); r2 = b~find("electric kettle"); call ok "TT18 each finds in its own list, also in turns", l == " 8516 8516 8516" & r1~items > 0 & r2[1]["words"][1] == "kettles, electric", l
do g over .Array~of("EU goods_eu 41 45", "US goods_us 31 45"); parse var g pl f n1 n5; bk = e; if pl == "US" then bk = u; first = 0; five = 0; do z over .Stream~new(base"/tests/"f".txt")~makeArray; if z~left(1) == "#" then iterate; parse var z ask "|" want; r = bk~find(ask, 5); at = 0; do i = 1 to r~items; if want~wordPos(r[i]["code"]) > 0 then do; at = i; leave; end; end; first = first + (at = 1); five = five + (at > 0); end
  call ok "TT19" pl": of 50 goods at least" n1 "first and" n5 "in the first five", first >= n1 & five >= n5, first five; end
end
else call ok "TT22 a book without its words has every code, makes no file, and says that it cannot find", e~searchable = 0 & \e~made & \SysFileExists(w"/book.eu") & e~code("0409000000") \== .nil & refuses(e), ""
/* Australia: TA02 to TA07 */
v = .TariffBook~ofPlace("AU", whole); mv = .TariffMeasures~new(v); r = mv~details("0406100041", "IMPORT", "GB", "2027-06-01"); s = mv~details("0406100041", "IMPORT", "JP", "2027-06-01"); call ok "TT26 AU: cheese, two agreements with the UK, three with Japan", v~place == "AU" & r["lower"]~items = 2 & r["lower"][2]["duty"] == "$0.20/kg" & s["lower"]~items = 3 & s["lower"][1]["duty"] == "Free", r["lower"]~items s["lower"]~items
call ok "TT27 AU: a statistical code that stands alone is the code itself", v~code("0409000025")~code == "0409000000" & v~code("0409000026") == .nil & v~isFinal(v~code("04090000")), ""
r = mv~details("8516800000", "IMPORT", "RU", "2027-10-24"); s = mv~details("8516800000", "IMPORT", "RU", "2027-10-25"); call ok "TT28 AU: 35% on goods of Russia to its last day", r["extra"]~items = 1 & s["extra"]~items = 0, ""
l = 0; n = 0; do f over .Array~of("CN", "US", "TH", "AE", "DE", "FJ"); do c over .Array~of("6109100000", "8708999090", "9403200000"); k = v~code(c); if k == .nil then iterate; n = n + 1; l = l + mv~details(k~code, "IMPORT", f, "2027-01-01")["lower"]~items; end; end; call ok "TT29 AU: lower rates where there are agreements", n >= 6 & l >= n - 3, n l
if whole then do; do g over .Array~of("goods_au 38 45", "goods_au2 26 33"); parse var g f n1 n5; first = 0; five = 0; do z over .Stream~new(base"/tests/"f".txt")~makeArray; if z~left(1) == "#" then iterate; parse var z ask "|" want; r = v~find(ask, 5); at = 0; do i = 1 to r~items; if want~wordPos(r[i]["code"]) > 0 then do; at = i; leave; end; end; first = first + (at = 1); five = five + (at > 0); end; call ok "TT30" f "at least" n1 "first and" n5 "in the first five", first >= n1 & five >= n5, first five; end; end
/* product rules of every UK scheme: TO10, TO12 */
o = .TariffOrigin~new; n = 0; l = ""; do s over o~all; if s["place"] \== "UK" then iterate; n = n + 1; r = o~rules(s, "610910"); if r == .nil then l = l s["scheme"]; else if r~items = 0 then l = l s["scheme"]; end; call ok "TT31 each of the 43 UK schemes has a rule for T-shirts", n = 43 & l == "", n l
r = o~rules(o~schemes("UK", "TR")[1], "850760"); n = 0; l = 0; do z over r; n = n + z["ended"]~items; do y over z["rules"]; l = l + (y["says"]~pos("2026") > 0 | y["says"]~pos("70%") > 0); end; end; call ok "TT32 Turkey: the easier battery rules ended on 31 December 2026 and stand apart", n = 3 & l = 0, n l
r = o~rules(o~schemes("UK", "AU")[1], "271012"); n = 0; do z over r; do y over z["rules"]; n = n + y["notes"]~items; end; end; call ok "TT33 a long note stands beside its rule", r~items = 1 & n > 0, n
r = o~rules(o~schemes("UK", "KE")[1], "290544"); call ok "TT34 a special rule inside a heading: sorbitol of Kenya", r~items >= 1 & r[1]["range"]~pos("44") > 0, r~items
/* the EU's schemes, dev7 */
o = .TariffOrigin~new; n = 0; l = ""; do s over o~all; if s["place"] \== "EU" then iterate; n = n + 1; r = o~rules(s, "610910"); if r == .nil then do; if s["why"] == "" then l = l s["scheme"]; end; else if r~items = 0 | s["rulesFrom"] == .nil then l = l s["scheme"]; end; call ok "TT35 each EU scheme has a rule for T-shirts and its source, or says why it has no list", n = 51 & l == "", n l
a = o~rules(o~schemes("EU", "BD")[1], "620520"); c = o~rules(o~schemes("EU", "IN")[1], "620520"); call ok "TT36 a shirt: from fabric for Bangladesh, woven there for India", a[1]["rules"][1]["says"] == "Manufacture from fabric" & c[1]["rules"][1]["says"]~pos("Weaving") = 1, ""
a = o~rules(o~schemes("EU", "NO")[1], "870380"); call ok "TT37 the revised convention: 45% for cars", a~items = 1 & a[1]["rules"][1]["says"]~pos("45 %") > 0, a~items
call ok "TT38 a country with lower rates and no scheme is counted; China has none", o~linesWithout("UK", "US") > 0 & o~linesWithout("EU", "CN") = 0 & o~linesWithout("UK", "CN") = 0, ""
n = 0; do f over .Array~of("IN", "BD", "UA"); s = o~schemes("EU", f)[1]; do c over b~class~sixDigits(base"/data"); if o~rules(s, c)~items = 0 then n = n + 1; end; end; call ok "TT39 the lists of the Official Journal leave no code without a rule", n = 0, n
/* rules of origin: TO01 to TO04 */
o = .TariffOrigin~new; s = o~schemes("UK", "FR"); r = o~rules(s[1], "8703800010"); call ok "TT23 the scheme with France, two proofs, the rule for electric cars", s~items = 1 & s[1]["scheme"] == "eu" & s[1]["proofs"]~items = 2 & r~items >= 2 & r[1]["rules"][1]["says"]~pos("45%") > 0, s~items r~items
g = o~schemes("EU", "GB"); k = o~schemes("AU", "CN"); call ok "TT24 the EU's side has the same rules; rules that are not here are .nil; China has no scheme", g~items = 1 & o~rules(g[1], "870380")~items = r~items & k~items > 0 & o~rules(k[1], "870380") == .nil & o~schemes("UK", "CN")~items = 0 & o~schemes("EU", "CN")~items = 0, g~items k~items
n = 0; l = 0; do f over .Array~of("FR", "BD"); s = o~schemes("UK", f)[1]; do c over b~class~sixDigits(base"/data"); n = n + 1; if o~rules(s, c)~items = 0 then l = l + 1; end; end; call ok "TT25 a rule for all but a few of" n "codes", n > 9000 & l < n / 50, l "of" n "have none"
me_ = .TariffMeasures~new(e); mu = .TariffMeasures~new(u); a = me_~details("0201301031", "IMPORT", "AU", D); c = me_~details("2008939120", "IMPORT", "AU", D); call ok "TT20 EU: codes that began and ended at the turn of the year", a["status"] == "FOUND" & a["duties"]~items > 0 & c["status"] == "NOT_FOUND", a["status"] c["status"]
a = mu~details("8516790000", "IMPORT", "KP", D); c = mu~details("8516790000", "IMPORT", "KR", D); call ok "TT21 US: 8516.79 and 8516.79.00.00 share a number, and the final one answers", a["status"] == "FOUND" & a["duties"][1]["type"] == "106" & a["duties"][1]["duty"] == "40%" & a["duties"]~items = 1 & c["duties"][1]["duty"] == "2.7%", a["status"] a["duties"]~items
address system 'rm -rf "'w'"'; say "NOT" fails "FAIL"; exit fails > 0
ok: procedure expose fails
  use arg label, good, why; if good then say "PASS" label; else do; say "FAIL" label "|" why; fails = fails + 1; end; return
refuses: procedure
  use arg b; signal on syntax name yes; x = b~find("honey"); return .false
yes: return .true
lateOnly: procedure
  use arg m, D; k = 0
  do c over .Array~of("0303849000", "2009897930", "0702000007", "0805102200"); do l over .Array~of("VN", "ZA", "UA", "AU"); a = m~details(c, "IMPORT", l, D); if a["status"] == "NOT_FOUND" then iterate
    do g over .Array~of("duties", "lower", "extra", "controls"); do z over a[g]; if z["from"] >> D then return .false; end; end; do z over a["coming"]; k = k + 1; if z["from"] <<= D then return .false; end; end; end
  return k > 0
::requires "TariffBook.cls"
::requires "TariffMeasures.cls"
::requires "TariffOrigin.cls"
