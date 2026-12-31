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
say n - bad "of" n "passed"; exit bad > 0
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
::method init; expose deny away conflicts kept at; deny = ""; away = 0; conflicts = 0; kept = .directory~new; at = ""
::method hasTool; use strict arg name; return name~abbrev("browser.")
::method tool
  expose deny away conflicts kept at
  use strict arg name, args, key
  call = name; do k over args~allIndexes~sort; call = call k"="args[k]; end
  if kept[key] \== .nil then do; if kept[key][1] == call then return kept[key][2]; conflicts += 1; return self~out(.false, "CONFLICT", "this requestId was used for another call"); end
  if name == "browser.click" then if away > 0 then do; away -= 1; r = self~out(.false, "", ""); r["state"] = "NONE"; r["why"] = "PLUGIN_UNAVAILABLE"; r["detail"] = "busy"; end
    else if args["ref"] == deny then r = self~out(.false, "GONE", "the page has gone"); else do; at = args["ref"]; r = self~page(at); end
  else if name == "browser.fetch" then do; at = ""; r = self~page(at); end
  else r = self~page(at)
  kept[key] = .array~of(call, r); return r
::method out private; use strict arg ok, code, detail; r = .directory~new; r["state"] = "ANSWERED"; r["ok"] = ok; r["code"] = code; r["detail"] = detail; r["why"] = ""; return r
::method page private
  use strict arg at; v = .directory~new; p = .directory~new; p["url"] = "https://shop.example/" || at; p["title"] = "Shop"; v["page"] = p; v["screen"] = .array~of("1: Shop", "2: now" at); e = .array~new
  do l over .array~of("Go", "Stay", "Sit"); f = .directory~new; f["line"] = "1"; f["kind"] = "link"; f["label"] = l; f["ref"] = l; e~append(f); end; v["elements"] = e; r = self~out(.true, "", ""); r["value"] = v; return r
