/* test_parser_view.rex -- passives, perfect and progressive forms, beside the
 *  view of another program (spaCy). It must stay close; it need not agree.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-22. */
here = filespec("location", .context~package~name); g = .TechEnglish~new
s = .stream~new(here || "fixtures/parser_view.txt"); s~open("read"); both = 0; mine = 0; his = 0; n = 0
do line over s~arrayIn
 if line~left(1) == "#" then iterate
 parse var line bits "|" text; n = n + 1; r = g~work(text); have = .array~of(.false, .false, .false)
 do e over r["edits"]; if e["rule"] == "3.6" | (e["rule"] == "5.3" & e["before"]~pos(" be ") > 0) then have[1] = .true; end
 do f over r["findings"]
  if f["rule"] == "3.6" then have[1] = .true
  if f["rule"] == "3.2" then if f["said"]~strip("T", ".")~strip("T", ",")~right(3) == "ing" then have[3] = .true; else if wordpos(f["said"]~word(1)~lower, "has have had") > 0 | f["said"]~pos(" have ") > 0 then have[2] = .true
 end
 do k = 1 to 3; w = bits~substr(k, 1) == "1"; if w & have[k] then both = both + 1; if have[k] & \w then mine = mine + 1; if w & \have[k] then his = his + 1; end
end
p = both / (both + mine); q = both / (both + his)
ok = n = 500 & p >= 0.93 & q >= 0.80
say word("FAIL PASS", ok + 1) "test_parser_view:" n "sentences; agreed" both || ", SLAM alone" mine || ", the parser alone" his "| precision" format(p, , 3) "recall" format(q, , 3)
exit (\ok)
::requires "TechEnglish.cls"
