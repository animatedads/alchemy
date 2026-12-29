/* test_searches.rex - which figures of a search no page had shown before.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 Dec 2026, lane cornerman-browser. */
bad = 0
count = 0
/* one figure, many ways to write it */
call check "SF01", keys("42%, 42 % and 42 per cent, 42 percent."), "P42 P42 P42 P42"
call check "SF02", keys("$1,234.50 or " || "c2a3"x || "3m, " || "e282ac"x || "2.5 billion and 900 pounds"), "A1234.5 A3000000 A2500000000 A900"
call check "SF03", keys("26 December 2026; December 26, 2026; 2026-12-26; 26th of December 2026; Dec 26 2026"), "D2026-12-26 D2026-12-26 D2026-12-26 D2026-12-26 D2026-12-26"
call check "SF04", keys("in March 2025 and on 5 May"), "D2025-03- D-05-05"
call check "SF05", keys("the 3 best B2 and r14252 of 2026, version 5.3.0, 1.234,5 and 3,5"), "N2026 V5.3.0 N1234.5 N3.5"
call check "SF06", keys("1,234,567 people, 12 000 of them, 1.2 million"), "N1234567 N12 N0 N1200000"
call check "SF07", keys("") || keys("no figure, forty two") || keys("...,,%"), ""
call check "SF08", keys("Q3 10:30 (17) 17."), "N10 N30 N17 N17"
call check "SF09", keys("26 December 12 people"), "D-12-26 D-12-12"
call check "SF10", keys("on December 26, 12 a year; December 26 7 ab"), "D-12-26 N12 D-12-26"
/* the first search with a guess */
r = .SearchRecord~new
r~search("ADDRESS", "share of adults 42% 2026", "a.test")
call given "Results for share of adults 42% 2026", "The share was 37% in 2025, of 1,234,567 people"
r~search("ADDRESS", "share 37% of adults", "a.test")               /* found on a page */
r~search("ADDRESS", "adults 42% share", "b.test")                  /* the page only said it back */
r~search("LOOK", "1.2 million", "f1")                              /* rounded from the page */
r~search("LOOK", "1.3 million", "f1")
r~search("FIELD", "no figures here", "b.test")
r~search("FIELD", "37", "b.test")
r~search("FIELD", "$37", "b.test")
call check "SR01", owns(r), "42% - 42%+ - 1.3_million - - $37"
d = r~report
call check "SR02", d["total"]~string d["with_own"]~string d["searches"][1]["words"] "/" d["searches"][1]["kind"] d["searches"][1]["where"], "8 4 share of adults 42% 2026 / ADDRESS a.test"
/* our own line numbers are no figures of the page */
r = .SearchRecord~new
call given "one", "two"
r~search("LOOK", "15", "f1")
p = .directory~new; p["screen"] = "15: words" || "0a"x || "16: 88 words"; r~given(p)
r~search("LOOK", "15 16 88", "f1")
call check "SR03", owns(r), "15 15+,16"
/* after the end it can be read; new work begins anew */
r~finish
call check "SR04", r~report["total"]~string r~report["closed"]~value, "2 1"
r~search("LOOK", "15", "f1")
call check "SR05", r~report["total"]~string r~report["closed"]~value owns(r), "1 0 15"
/* addresses */
call check "SR06", .SearchRecord~wordsOf("https://a.test/s?q=uk+inflation+4.2%25&page=3&id=48211&lang=en#x"), "uk inflation 4.2%"
call check "SR07", .SearchRecord~wordsOf("https://a.test/s?title=two+words+77&q=") || "|" || .SearchRecord~wordsOf("https://a.test/s"), "two words 77|"
p = .directory~new; e = .directory~new; e["label"] = "Next"; e["to"] = "https://a.test/s?q=99"; p["elements"] = .array~of(e); r~given(p)
call check "SR08", r~wasGiven("https://a.test/s?q=99") r~wasGiven("https://a.test/s?q=98"), "1 0"
/* there is a limit, and it is said */
r = .SearchRecord~new
do i = 1 to 203; r~search("LOOK", "word" i + 1000, "f1"); end
call check "SR09", r~report["total"]~string r~report["not_kept"]~string, "200 3"
r = .SearchRecord~new; r~search("LOOK", copies("x", 499) || "c3a9"x || " 5%", "f1")
call check "SR10", .CleanText~isUtf8(r~report["searches"][1]["words"]) r~report["searches"][1]["words"]~length, "1 502"
/* a long page takes little time */
text = copies("In 2025 the 1,234 firms made $5.6 million, up 7.8%. ", 4000)
call time "R"
n = .SearchFigures~of(text)~items
t = time("E")
call check "SR11", n (t < 10), "16000 1"
if bad > 0 then do
  say "FAIL test_searches" bad "of" count
  exit 1
end
say "PASS test_searches (" || count "checks;" n "figures in" format(t, , 1) "s)"
exit 0
keys: procedure
  out = ""
  do f over .SearchFigures~of(arg(1)); out = out f["key"]; end
  return out~strip
given: procedure expose r
  use arg title, line
  d = .directory~new; p = .directory~new; p["title"] = title; d["page"] = p
  d["screen"] = "1:" title || "0a"x || "2:" line
  r~given(d)
  return
owns: procedure
  use arg r
  out = ""
  do s over r~report["searches"]
    w = ""
    do o over s["own"]
      w = w || "," || o["text"]~translate("_", " ")
      if o["again"]~value then w = w || "+"
    end
    if w == "" then w = ",-"
    out = out w~substr(2)
  end
  return out~strip
check: procedure expose bad count
  use arg name, got, want
  count = count + 1
  if got == want then return
  bad = bad + 1
  say "FAIL" name "got <" || got || "> wanted <" || want || ">"
  return
::requires "SearchRecord.cls"
::requires "CleanText.cls"
