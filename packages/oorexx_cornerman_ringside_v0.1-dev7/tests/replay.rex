/* replay.rex - the plugin's desk alone, with a product that refuses on demand (RC22, RC24).  Architecture: Tom Dyer.  Claude (Opus 5.6), 31 December 2026
   The context plays the core and the plugin behind it: the same key with the same call gives the same answer, with another call it is a CONFLICT. */
bad = 0; n = 0; st = .Shelf~new; c = .Ctx~new; d = .RpDesk~new(c, st)
do b over .array~of("one", "two")
  x = go("open", "book", b, "url", "https://shop.example/", "product", "Shop")
  order = .array~of("Go", "Stay", "Sit"); if b == "two" then order = .array~of("Sit", "Go", "Stay")      -- other work under the same numbers
  do t over order
    call must go("begin", "book", b, "title", t, "goal", "G"); call must go("step", "book", b, "verb", "open"); call must go("step", "book", b, "verb", "click", "label", t); call must go("expect", "book", b, "words", "now" t); call must go("end", "book", b)
  end
end
call check "RC24 two books of one person, and no key is used for two calls", c~conflicts = 0, c~conflicts
x = go("check", "book", "one"); call check "a check in parts", x["text"] == "3 of 3 proven." & parts > 1, x["text"] parts
do k over .array~of("Go", "Stay", "Sit")
  c~deny = k; x = go("check", "book", "one"); call check "RC22 check:" k "is refused, the others are not" , x["text"]~pos("2 of 3 proven.") = 1 & x["text"]~pos("step 2 of """k""": the page has gone") > 0 & parts > 1, x["text"] parts
  x = go("inorder", "book", "one"); call check "RC22 inorder leaves out what has failed, and does the rest", x["text"]~pos("2 of 2 can be done") = 1, x["text"]; c~deny = ""; x = go("check", "book", "one"); call check "and it is proven again when the product is well", x["text"] == "3 of 3 proven.", x["text"]
  c~deny = k; x = go("inorder", "book", "one"); call check "RC22 inorder:" k "is named" , x["text"]~pos("2 of 3 can be done") = 1 & x["text"]~pos("step 2 of """k""": the page has gone") > 0 & parts > 1, x["text"] parts; c~deny = ""
end
c~away = 1; x = go("check", "book", "two"); call check "RC22 a browser that is away for a moment: what it did not do is refused, and nothing else", x["text"]~pos("2 of 3 proven.") = 1 & x["text"]~pos("cannot be used now") > 0, x["text"]
call check "and still no key for two calls", c~conflicts = 0, c~conflicts
/* RP20: Brand is played by the context: it keeps every text it was given */
call long "long1", 45000, ""; x = voiced("long1"); call check "RP20a three parts, each named", x["state"] == "OK" & c~texts~items = 3 & x["text"]~pos("Part 1 of 3:") > 0 & x["text"]~pos("Part 3 of 3:") > 0 & x["text"]~pos("NOT CHECKED") = 0, x["state"] c~texts~items x["text"]~left(200)
call check "RP20a no part is too long, and nothing is lost", most() <= 20000 & joined() == printed("long1"), most() joined()~length printed("long1")~length
k = c~asked; x = voiced("long1"); call check "RP20d a pass that waits asks nobody twice, a later call has new keys", x["state"] == "OK" & c~asked - k = 3 & c~conflicts = 0, c~asked - k c~conflicts
call long "long2", 130000, ""; x = voiced("long2"); left = printed("long2")~length - joined()~length; parse value x["text"] with "NOT CHECKED: the last" more "characters"; call check "RP20b five parts, and the rest is named", c~texts~items = 5 & left > 0 & abs(left - more~strip) <= 1 & printed("long2")~abbrev(joined()), c~texts~items left more
call long "long3", 45000, "C3A9"x; x = voiced("long3"); broken = 0; do v over c~texts; if \.CmJson~utf8(v) then broken += 1; end; call check "RP20c no letter is cut in two", x["state"] == "OK" & broken = 0 & joined()~changeStr("0a"x, "") == printed("long3")~changeStr("0a"x, ""), x["state"] broken "of" c~texts~items
c~brandNo = 2; x = voiced("long1"); call check "RP20d a refusal is Brand's, with the part", x["state"] == "FAIL" & x["fail"] == "RATE_LIMITED" & x["text"]~pos("art 2 of 3") > 0, x["state"] x["fail"] x["text"]; c~brandNo = 0
say n - bad "of" n "passed"; exit bad > 0
long: b = .RsBook~new("Shop", "The long manual", "For all"); u = "a"; if arg(3) \== "" then u = arg(3)
  if arg(3) \== "" then do; q = concept("One long line", "x" || copies(u, arg(2) % 2)); b~put(q); end; else do i = 1 to arg(2) % 100; b~put(concept("Part" i, copies("word" i" ", 110 % length("word" i" ")))); end
  st~put("book:"arg(1), b~text); st~put("home:"arg(1), "https://shop.example/"); return
concept: q = .directory~new; q["kind"] = "concept"; q["title"] = arg(1); q["text"] = arg(2); q["state"] = "PROVEN"; q["proof"] = .array~of("x"); q["why"] = ""; return q
voiced: c~texts = .array~new; a = .directory~new; a["book"] = arg(1); a["brand"] = "b1"; do 20; r = d~run("voice", a); if r \== .nil then leave; end; if r["fail"] \== .nil then r["state"] = "FAIL"; return r
printed: x_ = go("print", "book", arg(1), "form", "MD"); return x_["text"]
joined: j = ""; do v over c~texts; j = j || v; end; return j
most: m = 0; do v over c~texts; m = max(m, v~length); end; return m
go: a = .directory~new; do i = 2 to arg() by 2; a[arg(i)] = arg(i + 1); end; parts = 0
  do 60; parts += 1; r = d~run(arg(1), a); if r["state"] \== "MORE" then leave; end; if r["fail"] \== .nil then do; r["state"] = "FAIL"; end; return r
must: use arg r; if r["state"] \== "OK" then call check "a call that must be OK", .false, r["state"] r["text"]; return
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3)~string~left(300)~strip; end; return
::requires "RpSurface.cls"
::class Shelf
::method init; expose d; d = .directory~new
::method get; expose d; use strict arg k; return d[k]
::method put; expose d; use strict arg k, v; d[k] = v; return .true
::class Ctx
::attribute deny
::attribute away
::attribute conflicts get
::attribute texts
::attribute asked get
::attribute brandNo
::method init; expose deny away conflicts kept at texts asked brandNo waiting; texts = .array~new; asked = 0; brandNo = 0; waiting = .directory~new; deny = ""; away = 0; conflicts = 0; kept = .directory~new; at = ""
::method hasTool; use strict arg name; return name~abbrev("browser.") | name == "brand.check"
::method tool
  expose deny away conflicts kept at texts asked brandNo waiting
  use strict arg name, args, key
  call = name; do k over args~allIndexes~sort; call = call k"="args[k]; end
  if kept[key] \== .nil then do; if kept[key][1] == call then return kept[key][2]; conflicts += 1; return self~out(.false, "CONFLICT", "this requestId was used for another call"); end
  if name == "brand.check" then do
    if waiting[key] == .nil then do; waiting[key] = 1; r = self~out(.false, "", ""); r["state"] = "WAIT"; return r; end      -- the core runs the pass again
    asked += 1; texts~append(args["text"]); if texts~items = brandNo then r = self~out(.false, "RATE_LIMITED", "enough for now"); else do; r = self~out(.true, "", ""); v = .directory~new; v["said"] = "fine"; r["value"] = v; end
    kept[key] = .array~of(call, r); return r
  end
  if name == "browser.click" then if away > 0 then do; away -= 1; r = self~out(.false, "", ""); r["state"] = "NONE"; r["why"] = "PLUGIN_UNAVAILABLE"; r["detail"] = "busy"; end
    else if args["ref"] == deny then r = self~out(.false, "GONE", "the page has gone"); else do; at = args["ref"]; r = self~page(at); end
  else if name == "browser.fetch" then do; at = ""; r = self~page(at); end
  else r = self~page(at)
  kept[key] = .array~of(call, r); return r
::method out private; use strict arg ok, code, detail; r = .directory~new; r["state"] = "ANSWERED"; r["ok"] = ok; r["code"] = code; r["detail"] = detail; r["why"] = ""; return r
::method page private
  use strict arg at; v = .directory~new; p = .directory~new; p["url"] = "https://shop.example/" || at; p["title"] = "Shop"; v["page"] = p; v["screen"] = .array~of("1: Shop", "2: now" at); e = .array~new
  do l over .array~of("Go", "Stay", "Sit"); f = .directory~new; f["line"] = "1"; f["kind"] = "link"; f["label"] = l; f["ref"] = l; e~append(f); end; v["elements"] = e; r = self~out(.true, "", ""); r["value"] = v; return r
