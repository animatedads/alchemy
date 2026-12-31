/* test_story.rex -- WT01 to WT13 (WT14 is the bill, in the WT06 check): plays the story as it is, reads what was sent, and plays a copy with a wrong rule, which must be noticed.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6); dev3: Claude (Sonnet 5.6), 2026-12-29.     rexx tests/test_story.rex */
exit .StoryTest~new~run
::requires "json.cls"
::class StoryTest public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-31"
::method init
  expose fails me base
  fails = 0; parse source . . f; me = f~left(f~lastPos("/tests/") - 1); out = .array~new; address system "mktemp -d /tmp/walk-test.XXXXXX" with output using (out); base = out[1]
::method ok private
  expose fails
  use strict arg name, good, saw = ""
  if good then say "PASS" name; else do; fails = fails + 1; say "FAIL" name saw; end; return good
/* plays the package in folder p; back come the exit code and what it said */
::method play private
  use strict arg p, w
  out = .array~new; address system 'sh "'p'/bin/walk.sh" "'w'"' with output using (out) error using (out); r = rc; return .array~of(r, out)
::method run
  expose fails me base
  t = time("E"); r = self~play(me, base"/one"); all = r[2]~makeString("L", "0A"x); self~ok("WT01 WT03 WT04 the story plays to its end", r[1] == 0 & all~pos("The story went as written.") > 0, r[1] all~right(1500)); self~ok("WT03 kept late", all~pos("KEPT_LATE") > 0); say "     " time("E")~format(, 0) "seconds"
  a = all~pos("the refund: REVIEW_REQUIRED"); self~ok("WT05 the refund waits, and then goes", a > 0 & all~pos("about the refund: ALLOW") > a); self~ok("WT06 WT14 the book", all~pos("-> cases.decisions: 4") > 0 & all~pos("-> effects.answers: 2") > 0 & all~pos("-> rules.decisions: 3") > 0 & all~pos("-> sheet.answers: 3") > 0 & all~pos("-> grounds.answers: 1") > 0)
  self~ok("WT09 WT10 the sheet, and the remedy from the rules", all~pos("a new kettle: STANDS") > 0 & all~pos("paying to the account: FALLS") > 0 & all~pos("the remedy: REPLACEMENT") > 0); self~ok("WT11 the news fells it and the rules decide again", all~pos("a new kettle now: FALLS") > 0 & all~pos("the remedy: REFUND") > 0)
  self~ok("WT12 no record, no change", all~pos("the account without a record is refused: 422") > 0 & all~pos("and nothing changed: FALLS") > 0 & all~pos("with the record: STANDS") > 0); self~ok("WT13 two readings of one photo", all~pos("as service reads it: STANDS") > 0 & all~pos("as complaints reads it: FALLS") > 0 & all~pos("it turns on: PHOTO") > 0)
  s = .stream~new(base"/one/sent.log"); sent = s~arrayIn; s~close; api = 0; mcp = 0; bad = ""
  do z over sent; parse var z path body; if path == "/mcp" then mcp = mcp + 1; else if path~left(5) == "/api/" then api = api + 1; else bad = bad path
    if body~pos("@") > 0 | body~lower~pos("kettle") > 0 then bad = bad z~left(80); do k over .array~of('"D-', '"E-'); do while body~pos(k) > 0; parse var body x (k) +27 y; body = x || y; end; end; n = 0; do i = 1 to body~length;   /* without the marks: hex can hold any digits */
      if body~substr(i, 1)~dataType("W") then n = n + 1; else n = 0; if n = 6 then bad = bad "digits:" body~substr(max(1, i - 20), 30); end; end
  self~ok("WT02 only the doors of a customer:" api "over /api," mcp "over MCP", api > 0 & mcp > 0 & sent~items = api + mcp, sent~items); self~ok("WT07 no mail address, no text of the customer, no number of six digits or more", bad == "", bad)
  p = base"/copy"; address system 'cp -r "'me'" "'p'"'; f = p"/story/rules.txt"; s = .stream~new(f); s~open("read"); x = s~charIn(1, s~chars); s~close; y = x~changeStr("callBack -> NEXT_WORKDAY", "callBack -> IN_TWO_WORKDAYS"); s = .stream~new(f); s~open("write replace"); s~charOut(y); s~close
  root = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT"); if root == "" then x = value("ALCHEMY_REPO_ROOT", me"/../..", "ENVIRONMENT")
  r = self~play(p, base"/two"); n = 0; which = ""; do z over r[2]; if z~pos("OTHERWISE THAN EXPECTED") > 0 then do; n = n + 1; which = which z~strip; end; end; self~ok("WT08 a wrong rule is noticed, only where it shows, and the end is 1", x \== y & r[1] == 1 & n = 1 & which~pos("call back") > 0, r[1] n which)
  say "NOT" fails "FAIL. The folders of both runs are in" base; return fails > 0
