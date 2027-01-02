/* unit.rex HOME ROOT - a program that was started by hand becomes a service that outlives a power failure (B68 to B71).  The keeper runs beside it.  Claude (Opus 5.6), 2 January 2027 */
parse arg home root; numeric digits 15; .local~n = 0; .local~bad = 0; .local~no = 0; nl = "0A"x; .local~labs = .CageLabs~new(root); .local~s = .CageService~new(.CageCards~new(home"/cards"), .CageFiles~new(root"/designs"), .labs, home); do 100 while \.labs~keeperIsThere; call SysSleep 0.1; end
.local~d = ok("open", "from", "service")["design"]; call up "B68 the network stands"; x = ok("state"); call check "B68 its setup ran without trouble", x["setupTroubles"]~items = 0, .json~new~toJSON(x["setupTroubles"])
t = ok("test"); call check "B68 the page is there, and three checks fail", t["passed"]~string = 1 & t["failed"]~string = 3 & t["results"][1]["result"] == "passed", came(t)
call power; call says "B69 before the work a power failure takes the page away", "refused the connection", web("open", "WEB:8080")
x = ok("stop"); call up "B68 and again from the start"
unit = "printf '[Unit]\nDescription=Stock\n\n[Service]\nWorkingDirectory=/srv/stock\nExecStart=/usr/bin/python3 -m http.server 8080\nRestart=on-failure\n\n[Install]\nWantedBy=multi-user.target\n' | sudo tee /etc/systemd/system/stock.service > /dev/null"
r = type("WEB", unit || nl"sudo systemctl daemon-reload"nl"sudo systemctl enable --now stock"); t = ok("test"); call check "B78 the old program still holds the port: three pass, and only the new check fails", t["passed"]~string = 3 & t["failed"]~string = 1 & t["results"][4]["result"] == "failed", came(t)
x = ok("stop"); call up "B78 and again from the start"
r = type("WEB", "pkill python3"nl || unit || nl"sudo systemctl daemon-reload"nl"sudo systemctl enable --now stock"); t = ok("test"); call check "B69 the work is done: every check passes", t["passed"]~string = 4 & t["failed"]~string = 0, came(t) r["text"]
call power; call says "B69 after a power failure the page is back by itself", "BOLT 500", web("open", "WEB:8080"); r = type("WEB", "sudo pkill -9 python3"); call says "B69 and when it was killed", "BOLT 500", web("open", "WEB:8080")
l = ok("keep", "look", 1); call check "B77 look says why: tests, browser, power", l["notKeptWhy"]~wordPos("tests,") > 0 & l["notKeptWhy"]~pos("in a browser") > 0 & l["notKeptWhy"]~pos("power and cables") > 0, l["notKeptWhy"]
k = ok("keep"); a = 0; do w over k["notKeptWhy"]~makeArray(","); a += w~word(1); end; call check "B77 the numbers add up", a = k["notKept"]~string & a > 0 & k["notKeptWhy"] == l["notKeptWhy"], a k["notKept"]~string k["notKeptWhy"]; say "         " k["notKeptWhy"]; x = ok("stop"); call up "B70 it stands again"; x = ok("state"); call check "B70 what was kept ran without trouble", x["setupTroubles"]~items = 0, .json~new~toJSON(x["setupTroubles"]); t = ok("test"); call check "B70 the checks pass after off and on", t["passed"]~string = 4, came(t); call power; call says "B70 and it outlives a power failure still", "BOLT 500", web("open", "WEB:8080")
call says "B71 port 22 is ssh, not a page", "does not speak HTTP at port 22", web("open", "WEB:22"); r = type("WEB", "sudo systemctl stop ssh"); call says "B71 ssh stopped: refused", "refused the connection", web("open", "WEB:22")
x = ok("stop"); say .n - .bad "of" .n "passed"; exit .bad > 0
power: x = ok("break", "action", "off", "what", "WEB"); x = ok("break", "action", "on", "what", "WEB"); return
up: x = ok("start"); do 300; x = ok("state"); if x["state"] \== "STARTING" then leave; call SysSleep 0.25; end; call check arg(1), x["state"] == "UP", x["why"]; return
::routine came; use strict arg t; if \t~hasIndex("results") then return ""; o = ""; do q over t["results"]; o = o q["result"] q["name"]":" q["came"]~space~left(200)~strip "|"; end; return o
::routine type; return .context~package~findRoutine("ok")~call("type", "machine", arg(1), "lines", arg(2))
::routine web; return .context~package~findRoutine("ok")~callWith(.array~of("web", "machine", "PCW")~~appendAll(arg(1, "A")))
::routine ok; a = .directory~new; if .local~hasIndex("D") then a["design"] = .d; do i = 2 to arg() by 2; a[arg(i)] = arg(i + 1); end; .local~no = .no + 1; q = .directory~new; q["tenant"] = "site"; q["requestId"] = "s".no; q["tool"] = arg(1); q["arguments"] = a; r = .s~call(q); if r["ok"] then return r["result"]
  call check arg(1), .false, r["error"]["code"] r["error"]["detail"]; d = .directory~new; d["text"] = "refused"; d["results"] = .array~new; d["setupTroubles"] = .array~new; return d
::routine says; use strict arg what, words, r; call check what, r["text"]~pos(words) > 0, r["text"]; return
::routine check; .local~n = .n + 1; if arg(2) then say "   ok   " arg(1); else do; .local~bad = .bad + 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "CageService.cls"
::requires "json.cls"
