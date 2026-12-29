/* builder.rex CARDS ROOT HOME - the card in the cage builder: drawn, started in its sealed network, asked, wound back.  Claude (Opus 5.6) */
parse arg folders root home; .local~n = 0; .local~bad = 0; .local~no = 0; numeric digits 15
.local~s = .CageService~new(.CageCards~new(folders), .CageFiles~new(root"/designs"), .CageLabs~new(root), home, .TestLog~new); call SysSleep 1
d = ok("open")["design"]; x = ok("place", "design", d, "kind", "switch"); x = ok("place", "design", d, "kind", "ringer", "name", "DB"); x = ok("place", "design", d, "kind", "linux", "name", "PC")
x = ok("start", "design", d); do 240; x = ok("state", "design", d); if x["state"] \== "STARTING" then leave; call SysSleep 0.25; end; call check "a network with a database stands", x["state"] == "UP", x["state"] x["why"]
nl = "0a"x; at = 0; r = ok("read", "design", d); do t over r["things"]; if t["name"] == "DB" then at = t["address"]; end
r = ok("type", "design", d, "machine", "DB", "lines", "ringer sql - CREATE DATABASE shop" || nl || "ringer sql shop CREATE TABLE t (id INT AUTO_INCREMENT PRIMARY KEY, v VARCHAR(9))"); call check "typed at the database", r["text"]~pos("Query OK") > 0, r["text"]
r = ok("type", "design", d, "machine", "PC", "lines", 'mysql -h 'at' -e "INSERT INTO shop.t (v) VALUES (''a''),(''b''); SELECT * FROM shop.t"'); call check "and asked from another machine" at, r["text"]~pos("2" || "09"x || "b") > 0, r["text"]
r = ok("rewind", "design", d, "count", 1); r = ok("type", "design", d, "machine", "DB", "lines", "ringer dump"); call check "wound back: the rows are gone, the table is there", r["text"]~pos("-- shop.t") > 0 & r["text"]~pos("b") = 0, r["text"]
x = ok("stop", "design", d); say .n - .bad "of" .n "passed"; exit .bad > 0
::routine ok; .local~no = .no + 1; q = .directory~new; q["tenant"] = "ann"; q["requestId"] = "r".no; q["tool"] = arg(1); a = .directory~new; do i = 2 to arg() by 2; a[arg(i)] = arg(i + 1); end; q["arguments"] = a; r = .s~call(q); if r["ok"] then return r["result"]; call check arg(1), .false, r["error"]["code"] r["error"]["detail"]; d = .directory~new; d["text"] = "refused"; d["things"] = .array~new; d["state"] = "-"; return d
::routine check; .local~n = .n + 1; if arg(2) then say "   ok   " arg(1); else do; .local~bad = .bad + 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "CageService.cls"
::class TestLog
::method note; use strict arg l; if l~pos("INTERNAL") > 0 then say "      LOG" l
