/* unit_rows.rex -- BK01 to BK07 of tests/expected.txt: baskets, rows with columns.
 *  rexx tests/unit_rows.rex SETS SEED. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
fail = 0; T0 = "2026-12-27T12:00:00Z"; parse arg sets seed .; if sets == "" then sets = 60; if seed == "" then seed = 2001
COLS = '{"name":"b","type":"ROWS","title":"The basket","columns":[{"name":"kind","type":"STRING"},{"name":"price","type":"NUMBER","min":0},{"name":"n","type":"NUMBER","min":0,"whole":true},{"name":"gift","type":"BOOLEAN"},{"name":"day","type":"DATE"}]}'
P = '"parameters":[' || COLS || ',{"name":"x","type":"NUMBER","min":0,"max":9,"whole":true}],"returns":[{"name":"ok","type":"STRING","values":["no","yes"]}]'
row_ = '{"kind":"wine","price":9.5,"n":2,"gift":false,"day":"2026-05-01"}'; r2 = '{"kind":"O''Neill","price":0.1,"n":1,"gift":true,"day":"2026-06-01"}'; r3 = '{"kind":"beer","price":0.2,"n":1,"gift":true,"day":"2026-07-01"}'
T = .array~of("[]", "[" || row_ || "]", "[" || r2"," || r3 || "]", "[" || row_"," || r2"," || r3 || "]"); l_ = ""
/* BK01, and sums that are exact */
do x over .array~of('count(b) > 1#0011', 'count(b) = 0#1000', 'sum(b.price * b.n) > 19#0001', 'sum(b.price*b.n) = 0.3#0010', 'sum(b.price) = 9.8#0001', 'sum(b.n where gift) = 2#0011', 'sum(b.n where not gift) = 2#0101', 'count(b where gift = true and price < 0.2) = 1#0011', 'count(b where kind in ("wine", "beer")) = 2#0001', "count(b where kind = 'O''Neill') = 1#0011", 'count(b where kind = "O''Neill") = 1#0011', 'count(b where kind != "wine") > 0#0011', 'count(b where day >= 2026-06-01) = 2#0011', 'count(b where b.price >= 0.2 and b.price <= 9.5) = 1#0110', 'count(b where not price > 5) = 2#0011', 'SUM(b.n) > 2 and count(b where kind = wine) = 1#0001', 'not (count(b) > 0) or sum(b.n) = 4#1001')
  parse var x r "#" want; k = many(P, .array~of('{"id":"r","rule":' || .RulesSay~quoted("if" r "then ok -> yes") || '}')); if k~isA(.String) then do; l_ = l_ r k; iterate; end; got = ""; do y over T; got = got || (k~call("e", '{"b":' || y || ',"x":1}', "", "dev")["status"] == "DECIDED"); end; if got \== want then l_ = l_ r got; end
do x over .array~of('{"id":"r","when":{"count(b where kind = \"wine\")":"> 0"},"then":{"ok":"yes"}}#0101', '{"id":"r","when":{"sum(b.price * b.n)":"[0.3..19]"},"then":{"ok":"yes"}}#0110', '{"id":"r","applies":{"count(b)":">= 2"},"rule":"ok -> yes"}#0011', '{"id":"r","language":"DECISION-TABLE","definition":"policy ANY\nsum(b.price * b.n) | x || ok\n> 19 | 1 || \"yes\""}#0001')
  parse var x r "#" want; k = many(P, .array~of(r)); if k~isA(.String) then do; l_ = l_ r k; iterate; end; got = ""; do y over T; got = got || (k~call("e", '{"b":' || y || ',"x":1}', "", "dev")["status"] == "DECIDED"); end; if got \== want then l_ = l_ r got; end
call report "BK01", l_ == "", l_~left(1500)
/* BK02 */
k = many(P, .array~of('{"id":"r","rule":"if count(b) > 999 then ok -> yes"}', '{"id":"s","rule":"if count(b) <= 999 then ok -> no"}')); l_ = ""
do x over .array~of('[{"kind":"a"}]#row 1: has no price', '[' || row_ || ',7]#row 2: a row is an object', '[' || row_~changeStr("9.5", '"9.5"') || ']#row 1: price: a number', '[' || row_~changeStr("9.5", "-1") || ']#below 0', '[' || row_~changeStr('"n":2', '"n":1.5') || ']#not a whole', '[' || row_~changeStr("9.5", "null") || ']#has no price', '{"a":1}#also for one row', '[null]#row 1 has no value', '[' || row_~changeStr("2026-05-01", "2026-13-01") || ']#day'); parse var x g "#" w; z = k~call("e", '{"b":' || g || ',"x":1}', "", "dev"); if z["status"] \== "INVALID" | j(z["invalid"])~pos(w) = 0 then l_ = l_ g j(z)~left(300); end
w = many('"parameters":[{"name":"b","type":"ROWS","columns":[{"name":"n","type":"NUMBER"}]}],"returns":[{"name":"ok","type":"STRING"}]', .array~of('{"id":"r","rule":"if sum(b.n) = 100 and count(b) = 1000 then ok -> yes"}')); b = '{"n":0.1},'~copies(1000)~strip("T", ","); z = w~call("e", '{"b":[' || b || ']}', "", "dev"); if z["status"] \== "DECIDED" then l_ = l_ "1000" j(z)~left(300); z = w~call("e", '{"b":[' || b || ',{"n":1}]}', "", "dev"); if j(z["invalid"])~pos("more than 1000 rows") = 0 then l_ = l_ "1001" j(z)~left(200)
s1 = '{"kind":"a","price":1,"n":1,"gift":true,"day":"2026-05-01"}'; z = k~call("e", '{"b":[' || s1 || ',' || s1~changeStr('"n":1', '"n":1,"colour":"red","n2":3') || ']}', "", "dev"); if j(z["ignored"]) \== '["b.colour","b.n2"]' | z["status"] \== "DECIDED" then l_ = l_ "ignored" j(z)~left(400); z = k~call("e", '{"b":[' || s1 || ']}', "", "dev"); if z["ignored"]~items > 0 then l_ = l_ "ignored stays"
z = k~call("e", '{"x":1}', "", "dev"); if z["status"] \== "CLARIFY" | z["missing"]~items \= 1 | z["missing"][1]["parameter"] \== "b" then l_ = l_ j(z)~left(300); /* the limits follow the work: rows times numbers in a call, rows times steps in a chain, all rows in kept cases */
a = .array~new; do i = 1 to 40; a~append('{"id":"r'i'","rule":"if count(b where n = 'i') > 3 then ok -> yes"}'); end; w = many('"parameters":[{"name":"b","type":"ROWS","columns":[{"name":"n","type":"NUMBER"}]}],"returns":[{"name":"ok","type":"STRING"}]', a); do n over .array~of(500, 501); z = w~call("e", '{"b":[' || '{"n":0.1},'~copies(n)~strip("T", ",") || ']}', "", "dev"); if (j(z["invalid"])~pos("more than 500 rows") > 0) \== (n = 501) then l_ = l_ n j(z)~left(200); end; if j(w~describe("e", "dev"))~pos('"maxItems":500') = 0 then l_ = l_ "maxItems"
do i = 1 to 3; z = w~putCase("e", "c" || i, '{"b":[' || '{"n":1},'~copies(400)~strip("T", ",") || ']}', '{"ok":"yes"}'); if z~hasIndex("error") \== (i = 3) then l_ = l_ "case" i j(z)~left(200); end; if w~casesOf("e")["cases"]~items \= 2 then l_ = l_ "cases" j(w~casesOf("e"))~left(200)
call report "BK02", l_ == "", l_~left(1500)
/* BK05 */
l_ = ""; D = P || ',"data":{"about":"PEOPLE","effect":"SIGNIFICANT","law":["UK"],"basis":"CONTRACT","contact":"a at example.org","purpose":"p"},"gateway":{"read":{"b":"body.order.lines","x":"body.x"},"do":{"*":{"action":"ANSWER"}}}'
k = many(D, .array~of('{"id":"r","rule":"if sum(b.price * b.n) > 100 then ok -> no"}', '{"id":"s","rule":"if sum(b.price * b.n) <= 100 and count(b) > 0 then ok -> yes"}')); if k~isA(.String) then do; say k; exit 1; end
h = k~holes("e"); if h["says"]~pos("count(b) is 0") = 0 then l_ = l_ "holes" h["says"]; else do; f = k~fillHole("e", h["hole"]["id"], h["hole"]["choices"][1]["choice"]); if f~hasIndex("error") then l_ = l_ j(f); z = k~release("e", "", ""); if z["gaps"]~items > 0 | \isT(z["proved"]) then l_ = l_ "not settled" j(z["gaps"])~left(400); end
z = k~putCase("e", "one", '{"b":[' || row_ || ']}', '{"ok":"yes"}'); if \isT(z["holds"]) then l_ = l_ "case" j(z)~left(300)
z = k~call("e", '{"b":[' || row_ || ',' || r2 || ']}', "", "dev"); if \z~hasIndex("receipt") then l_ = l_ "no receipt" j(z)~left(300); else do; r = k~checkReceipt(j(z["receipt"])); if \isT(r["same"]) then l_ = l_ "receipt" j(r)~left(400); if z["notice"]~pos("The basket: (day 2026-05-01, gift no, kind wine, n 2, price 9.5), (day") = 0 then l_ = l_ "notice" z["notice"]; if j(z["receipt"]["parameters"])~pos("sum(") > 0 then l_ = l_ "inner name"; end
z = k~describe("e", "dev"); t = j(z); if t~pos('"required":["kind","price","n","gift","day"]') = 0 | t~pos('"columns":[{') = 0 | t~pos("sum(b") > 0 then l_ = l_ "describe" t~left(900)
do g over .array~of("python", "javascript", "php", "curl", "oorexx", "ai", "html"); z = k~snippet("e", g, "", "dev"); if z~hasIndex("error") then l_ = l_ g j(z); else if j(z)~pos("sum(b") > 0 then l_ = l_ g "inner"; else if g == "python" & z["code"]~pos('"kind": "text"') + z["code"]~pos('"kind":"text"') = 0 then l_ = l_ z["code"]; end
c = .directory~new; c["verb"] = "POST"; c["path"] = "/api/gateway/e"; c["query"] = ""; c["body"] = '{"order":{"lines":[' || row_ || ']},"x":1}'; c["headers"] = .array~of(.array~of("decision-stage", "dev")); z = k~gateway(c); if z["body"]~pos('"ok":"yes"') = 0 then l_ = l_ "gateway" j(z)~left(300)
z = k~putProcess('{"process":"p","parameters":[' || COLS || '],"steps":[{"id":"one","ask":"e","with":{"b":"input.b"},"go":["yes"]}]}', ""); if z~hasIndex("error") then l_ = l_ "process" j(z); else do; z = k~runProcess("p", '{"b":[' || row_ || ']}', "dev"); if z["status"] \== "DONE" | z~hasIndex("ignored") then l_ = l_ "run" j(z)~left(400); z = k~runProcess("p", '{"b":[' || row_~changeStr("}", ',"colour":1}') || ']}', "dev"); if z["status"] \== "DONE" | j(z["ignored"]) \== '["b.colour"]' then l_ = l_ "run ignored" j(z)~left(400); end
t = ""; do i = 1 to 10; t = t || ',{"id":"s'i'","ask":"e","with":{"b":"input.b"},"go":["yes"]}'; end; z = k~putProcess('{"process":"long","parameters":[' || COLS || '],"steps":[' || t~substr(2) || ']}', ""); if z~hasIndex("error") then l_ = l_ "long" j(z); do n over .array~of(40, 41); z = k~runProcess("long", '{"b":[' || (s1 || ",")~copies(n)~strip("T", ",") || ']}', "dev"); if (j(z)~pos("more than 40 rows") > 0) \== (n = 41) then l_ = l_ n j(z)~left(300); end
z = k~takeCase("e", "one", "it is over"); call must k~putRule("g", "", '{"id":"r","rule":"if sum(b.price * b.n) > 50 then ok -> no"}', ""); call must k~putRule("g", "", '{"id":"s","rule":"if sum(b.price * b.n) <= 50 and count(b) > 0 then ok -> yes"}', ""); z = k~release("e", "", ""); i1 = k~impact("e", "2", "3"); if i1~hasIndex("error") then l_ = l_ j(i1); else if i1["changes"]~items = 0 then l_ = l_ "impact" j(i1)~left(500); else do; e = j(i1["changes"][1]["example"]); if k~call("e", e, "", "", "2")["result"]["ok"] == k~call("e", e, "", "", "3")["result"]["ok"] then l_ = l_ "no change" e; end
do s over .array~of("live", "prod"); z = k~promote("e", s, .true, ""); end; z = k~putEndpoint('{"endpoint":"e","groups":["g"],' || D~changeStr('{"name":"gift","type":"BOOLEAN"}', '{"name":"gift","type":"BOOLEAN"},{"name":"colour","type":"STRING"}') || '}', ""); z = k~release("e", "", ""); z = k~promote("e", "live", .true, ""); z = k~promote("e", "prod", .false, ""); if j(z)~pos("needs the column colour") = 0 then l_ = l_ "column" j(z)~left(500)
call report "BK05", l_ == "", l_~left(2500)
/* BK06 */
l_ = ""; k = many(P, .array~of('{"id":"r","rule":"if sum(b.price * b.n) > 100 or count(b where kind = \"wine\") > 2 then ok -> no"}', '{"id":"s","rule":"if sum(b.price * b.n) <= 100 and count(b where kind = \"wine\") <= 2 then ok -> yes"}')); z = k~examples("e"); seen = .set~new
do x over z["examples"]; t = 0; w = 0; do r over x["parameters"]["b"]; t = t + r["price"]~string * r["n"]~string; if r["kind"] == "wine" then w = w + 1; end; seen~put("s" || t / 1); seen~put("w" || w); q = k~call("e", j(x["parameters"]), "", "dev"); if j(q["result"]) \== j(x["result"]) then l_ = l_ j(x); end
do i over .array~of("s100", "s100.01", "s99.99", "w2", "w3"); if \seen~hasIndex(i) then l_ = l_ "none with" i; end
tmp = "/tmp/rows" || SysQueryProcess("PID"); address system "mkdir -p" tmp; good = .directory~new; bad = .directory~new
good["python"] = 'return "no" if round(sum(r["price"] * r["n"] for r in p["b"]), 6) > 100 or sum(r["kind"] == "wine" for r in p["b"]) > 2 else "yes"'; good["javascript"] = 'return Math.round(p.b.reduce((t, r) => t + r.price * r.n, 0) * 1e6) / 1e6 > 100 || p.b.filter((r) => r.kind === "wine").length > 2 ? "no" : "yes";'; good["php"] = "return round(array_sum(array_map(fn($r) => $r['price'] * $r['n'], $p['b'])), 6) > 100 || count(array_filter($p['b'], fn($r) => $r['kind'] === 'wine')) > 2 ? 'no' : 'yes';"
good["oorexx"] = 't = 0; w = 0; do r over p["b"]; t += r["price"] * r["n"]; w += r["kind"] == "wine"; end; if t > 100 | w > 2 then return "no"; return "yes"'
do g over good~allIndexes~sort; bad[g] = good[g]~changeStr("> 100", ">= 100"); c = "python3 node php rexx"~word(wordpos(g, "python javascript php oorexx")); address system "command -v" c with output stem o. error stem e.; if rc \= 0 then do; say "BK06" g "SKIP: not on this machine"; iterate; end
  y = k~examples("e", "", "", "", g); do v over .array~of(.array~of(good[g], 0), .array~of(bad[g], 1)); a = y["code"]~makeArray("0A"x); do i = 1 to a~items; if a[i]~pos("put the old code here") > 0 then a[i] = a[i]~left(max(0, a[i]~verify(" ") - 1)) || v[1]; end; f = tmp || "/" || y["file"]; s = .stream~new(f); s~open("write replace"); s~charOut(a~makeString("L", "0A"x) || "0A"x); s~close; address system c f with output stem o. error stem e.; if rc \= v[2] | e.0 > 0 then l_ = l_ g v[2] rc o.1 e.1; end
end; address system "rm -rf" tmp; call report "BK06", l_ == "", l_~left(1500)
/* BK07 */
l_ = ""; do x over .array~of('if b has "x" then ok -> yes#count(b where', 'if b = 3 then ok -> yes#count(b)', 'if sum(b.colour) > 1 then ok -> yes#no column colour', 'if sum(b.kind) > 1 then ok -> yes#cannot be added', 'if sum(b) > 1 then ok -> yes#needs a column', 'if count(b where colour = 1) > 1 then ok -> yes#no column', 'if count(b where kind > "a") > 1 then ok -> yes#cannot be compared', 'if count(b where price = "a") > 1 then ok -> yes#number', 'if count(b where kind = "a" or gift) > 1 then ok -> yes#joined with and', 'if sum(x.price) > 1 then ok -> yes#has no rows', 'if sum(zz.price) > 1 then ok -> yes#not a parameter', 'if sum(b.price * x.n) > 1 then ok -> yes#one basket', 'if count(b where price > 3 then ok -> yes#bracket', 'if count(b) > "a" then ok -> yes#', 'if x * 2 > 3 then ok -> yes#comparison')
  parse var x r "#" w; k = many(P, .array~of('{"id":"r","rule":' || .RulesSay~quoted(r) || '}')); if \k~isA(.String) then l_ = l_ "TAKEN" r; else if w \== "" & k~pos(w) = 0 then l_ = l_ r k; end
do x over .array~of('"columns":[]#1 to 16', '"columns":[{"name":"a b","type":"STRING"}]#one word', '"columns":[{"name":"a","type":"ROWS","columns":[{"name":"c","type":"DATE"}]}]#not one value', '"columns":[{"name":"a","type":"DATE"},{"name":"a","type":"DATE"}]#twice', '"title":"x"#needs columns'); parse var x t "#" w; k = many('"parameters":[{"name":"b","type":"ROWS",' || t || '}],"returns":[{"name":"ok","type":"STRING"}]', .array~of('{"id":"r","rule":"ok -> yes"}')); if \k~isA(.String) then l_ = l_ "TAKEN" t; else if k~pos(w) = 0 then l_ = l_ t k; end
k = many(P || ',"gateway":{"read":{"b":"query.b"},"do":{"*":{"action":"ANSWER"}}}', .array~of('{"id":"r","rule":"if count(b) > 1 then ok -> yes"}')); if \k~isA(.String) then l_ = l_ "rows from an address"
call report "BK07", l_ == "", l_~left(2500)
/* BK03, BK04: small baskets, every one of them: up to 3 rows of 6 kinds of rows, and x 0 or 1 */
x = random(1, 9, seed); kinds = .array~new; do a over .array~of("w", "z"); do p_ over .array~of(1, 2, 5); kinds~append(.array~of(a, p_)); end; end; all = .array~of(.array~new)
do i = 1 to 6; all~append(.array~of(i)); do m = i to 6; all~append(.array~of(i, m)); do o = m to 6; all~append(.array~of(i, m, o)); end; end; end
wrong = 0; calls = 0; proved = 0; done = 0; shown = 0; gaps = 0; clash = 0; silent_ = 0; maybe = 0; false_ = 0; sure = 0
do s = 1 to sets
  how = word("ANY SEVEREST", random(1, 2)); rs = .array~new; a = .array~new; do i = 1 to random(2, 4); r = rule(); rs~append(r); a~append('{"id":"r'i'","rule":' || .RulesSay~quoted(r[1]) || '}'); end
  k = many('"parameters":[{"name":"b","type":"ROWS","columns":[{"name":"kind","type":"STRING","values":["w","z"]},{"name":"p","type":"NUMBER","values":[1,2,5]}]}],"returns":[{"name":"ok","type":"STRING","values":["no","refer","yes"],"combine":"' || how || '"}]', a); if k~isA(.String) then do; wrong = wrong + 1; say "SET" k~left(400); iterate; end; done = done + 1
  gap = .false; con = .false
  do g over all; v = truth(rs, g, kinds, how); if v == "GAP" then gap = .true; if v == "CONFLICT" then con = .true; if random(1, 6) = 1 then do; calls = calls + 1; z = k~call("e", '{"b":' || text(g, kinds) || '}', "", "dev"); u = z["status"]; if u == "DECIDED" then u = z["result"]["ok"]; if u \== v then do; wrong = wrong + 1; if wrong < 5 then say "DIFFERS" text(g, kinds) v j(z)~left(300); end; end; end
  z = k~found; g2 = z["gaps"]~items > 0; c2 = .false; m1 = .false; m2 = .false
  do f over z["findings"]; if f["code"] == "MAYBE_GAP" then m1 = .true; if f["code"] == "MAYBE_CONFLICT" then m2 = .true
    if f["code"] == "CONFLICT" then do; c2 = .true; shown = shown + 1; q = k~call("e", j(f["region"]["example"]), "", "dev"); if q["status"] \== "CONFLICT" then do; wrong = wrong + 1; say "EXAMPLE" j(f)~left(500) q["status"]; end; end; end
  do f over z["gaps"]; shown = shown + 1; q = k~call("e", j(f["example"]), "", "dev"); if q["status"] \== "GAP" then do; wrong = wrong + 1; say "EXAMPLE" j(f)~left(500) q["status"]; end; end
  if gap then gaps = gaps + 1; if con then clash = clash + 1; if gap & \g2 & \m1 | con & \c2 & \m2 then do; silent_ = silent_ + 1; say "SILENT" gap g2 m1 con c2 m2 a~makeString("L", " ")~left(600); end
  if gap & \g2 & m1 | con & \c2 & m2 then maybe = maybe + 1; if \gap & m1 | \con & m2 then false_ = false_ + 1
  if isT(z["proved"]) then do; proved = proved + 1; if m1 | m2 then do; wrong = wrong + 1; say "PROVED with a maybe"; end; end
end
call report "BK03 BK04", wrong = 0 & silent_ = 0 & done = sets & calls > sets * 8 & shown > sets % 2, wrong silent_ done calls shown
say "ROWS" sets "rule sets," calls "calls against the separate judge," shown "examples sent back," gaps "sets with a gap in small baskets," clash "with a conflict," maybe "where it is only a maybe," false_ "with a maybe and none in small baskets," proved "proved," silent_ "left out in silence," wrong "wrong"
exit fail
text: procedure
  use arg g, kinds; t = .array~new; do i over g; t~append('{"kind":"' || kinds[i][1] || '","p":' || kinds[i][2] || '}'); end; if t~items = 0 then return "[]"; if random(1, 2) = 1 then do; u = .array~new; do i = t~items to 1 by -1; u~append(t[i]); end; t = u; end; return "[" || t~makeString("L", ",") || "]"
truth: procedure
  use arg rs, g, kinds, how; got = .array~new
  do r over rs; ok = .true
    do part over r[2]; parse var part what cond op lim; m = 0; do i over g; kd = kinds[i][1]; pr = kinds[i][2]; if cond == "w" & kd \== "w" then iterate; if cond == "z" & kd \== "z" then iterate; if cond == "2" & pr < 2 then iterate; if cond == "w5" & \(kd == "w" & pr = 5) then iterate; if what == "count" then m = m + 1; else m = m + pr; end
      select; when op == ">" then y = m > lim; when op == "<=" then y = m <= lim; otherwise y = m = lim; end; if \y then ok = .false; end
    if ok then if \got~hasItem(r[3]) then got~append(r[3]); end
  if got~items = 0 then return "GAP"; if got~items = 1 then return got[1]; if how == "ANY" then return "CONFLICT"; do v over .array~of("no", "refer", "yes"); if got~hasItem(v) then return v; end
rule: procedure
  a = .array~new; w = .array~new
  do random(1, 2); what = word("count sum", random(1, 2)); cond = word("all all w z 2 w5", random(1, 6)); op = word("> <= <= =", random(1, 4)); lim = random(0, 3); if what == "sum" then lim = random(0, 9); a~append(what cond op lim); t = "b"; if what == "sum" then t = "b.p"
    select; when cond == "w" then t = t 'where kind = "w"'; when cond == "z" then t = t 'where kind = "z"'; when cond == "2" then t = t "where p >= 2"; when cond == "w5" then t = t 'where kind = "w" and p = 5'; otherwise nop; end; w~append(what || "(" || t || ")" op lim); end
  o = word("no refer yes", random(1, 3)); return .array~of("if" w~makeString("L", " and ") "then ok ->" o, a, o)
many: procedure expose T0
  use arg d, rules; k = .Kept~new(.RulesMemoryStore~new, T0, "t")
  do r over rules; z = k~putRule("g", "", r, ""); if z~hasIndex("error") then return .RulesSay~json(z)~changeStr("\", ""); end
  z = k~putEndpoint('{"endpoint":"e","groups":["g"],' || d || '}', ""); if z~hasIndex("error") then return .RulesSay~json(z)~changeStr("\", ""); do f over z["findings"]; if f["severity"] == "ERROR" then return .RulesSay~json(z["findings"])~changeStr("\", ""); end
  z = k~release("e", "", ""); if z~hasIndex("error") then return .RulesSay~json(z); if \isT(z["released"]) then return .RulesSay~json(z)~changeStr("\", ""); k~found = z; return k
isT: procedure
  use arg v; if v == .nil then return .false; return .RulesSay~json(v) == "true"
j: procedure
  use arg v; return .RulesSay~json(v)
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
report: procedure expose fail
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::class Kept subclass RulesDesk
::constant module_version "0.1-dev21"
::constant module_lastChanged "2026-12-27"
::attribute found
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
