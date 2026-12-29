/* step3.rex MODEL FOLDER - step 3 of Tom Dyer's test.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; c = .SteelCage~fromFile(model, root); q = "'"; my = "mysql -h 10.0.20.30 shop -N -e "
at0 = c~digest; k0 = c~steps~items
sale = 'BEGIN; UPDATE stock SET n = n - 10 WHERE id = 1; INSERT INTO sales (stock_id, n) VALUES (1, 10);'
x = c~do("PC: ssh 10.0.20.20"); call check "S1 the PC is on WEB, through the router", x~pos("Linux web") > 0, x
call says "S1 and WEB reads the stock", "PC: "my'"SELECT name, n FROM stock ORDER BY id"', "bolt" || "09"x || "500" || "0a"x || "nut" || "09"x || "40"; x = c~do("PC: exit")
x = c~do("PC: "my'"'sale 'COMMIT"'); call says "S2 a sale is seen by the other PC", "PC2: "my'"SELECT n FROM stock WHERE id = 1; SELECT COUNT(*) FROM sales"', "490" || "0a"x || "1"
x = c~do("PC: "my'"'sale'"'); call says "S2 without COMMIT nothing is left", "PC2: "my'"SELECT n FROM stock WHERE id = 1; SELECT COUNT(*) FROM sales"', "490" || "0a"x || "1"
x = c~do("PC: "my'"UPDATE stock SET n = n - 41 WHERE id = 2"'); call check "S3 more than there is", x~pos("ERROR 1264 (22003)") > 0, x
mid = c~digest; k1 = c~steps~items
a = open("PC"); call check "S4 a sale begins", a~query("BEGIN")["kind"] \== "error" & a~query("UPDATE stock SET n = n - 10 WHERE id = 1")["kind"] \== "error", a~error
x = c~do("cut DB"); r = a~query("COMMIT"); call check "S4 the cable is cut: the buyer hears it", r["kind"] == "error" & a~error~pos("2013") > 0, a~error
x = c~do("mend DB"); call says "S4 after mending, the old stock", "PC2: "my'"SELECT n FROM stock WHERE id = 1"', "490"
x = c~do("PC2: "my'"SET innodb_lock_wait_timeout = 1; UPDATE stock SET n = 1 WHERE id = 2"'); call check "S5 the lock of one who is gone", x~pos("ERROR 1205") > 0, x
who = ""; do l over c~do('PC2: 'my'"SHOW PROCESSLIST"')~makeArray("0a"x); l = l~translate(" ", "09"x); if l~word(2) == "clerk", l~wordPos("Sleep") > 0 then who = l~word(1); end
x = c~do("PC2: "my'"KILL 'who'"'); call check "S10 the operator finds the dead line and ends it:" who, x == "" & who \== "", x
call says "S10 and the next writer can write", "PC2: "my'"SET innodb_lock_wait_timeout = 1; UPDATE stock SET n = 40 WHERE id = 2; SELECT n FROM stock WHERE id = 1"', "490"
a = open("PC"); x = a~query("BEGIN"); x = a~query("UPDATE stock SET n = 0 WHERE id = 1")
x = c~do("power off DB"); x = c~do("PC2: "my'"SELECT 1"'); call check "S6 no power", x~pos("ERROR 2003") > 0, x
x = c~do("power on DB"); call says "S6 power again: the lock is gone and the confirmed sale is there", "PC2: "my'"UPDATE stock SET n = 39 WHERE id = 2; SELECT n FROM stock ORDER BY id; SELECT COUNT(*) FROM sales"', "490" || "0a"x || "39" || "0a"x || "1"
x = c~do("CORE: configure terminal; ip access-list extended SHUT; deny tcp any any eq 3306; permit ip any any; exit; interface GigabitEthernet0/23; ip access-group SHUT out; end"); note = x
x = c~do("PC: "my'"SELECT 1"'); call check "S7 port 3306 is forbidden at the switch", x~pos("ERROR 2003") > 0, note x; call check "S7 and ping answers", c~do("PC: ping -c 1 10.0.20.30")~pos(" 0% packet loss") > 0, ""
x = c~do("CORE: configure terminal; interface GigabitEthernet0/23; no ip access-group SHUT out; end"); call says "S7 allowed again", "PC: "my'"SELECT 1"', "1"
a = open("PC"); r = a~query("INSERT INTO stock (name, n) VALUES ('x\', 1), (\'free', 7)"); call check "S8 it is one row", r["kind"] \== "error", a~error; a~close
call says "S8 and the name is a name", 'PC: 'my'"SELECT COUNT(*) FROM stock"', "3"
x = c~do("PC: "my'"SELECT 1"'); x = c~rematch(c~steps~items - k0); call check "S9 back to the build", c~digest == at0, ""
b = .SteelCage~fromFile(model, root"/b"); x = b~do("PC: "my'"'sale 'COMMIT"'); y = b~digest; x = b~rematch(1); x = b~do("PC: "my'"'sale 'COMMIT"'); call check "S9 the same steps give the same rows and times", b~digest == y, ""
say n - bad "of" n "passed"; exit bad > 0
open: m = .MySqlClient~new(c~thing(arg(1))~machine); if \m~connect("10.0.20.30", 3306, "clerk", "shop") then say "   no line:" m~error; return m
says: got = c~do(arg(2)); call check arg(1), got == arg(3), got; return
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3)~string~left(300); end; return
::requires "SteelCage.cls"
::requires "CageMySql.cls"
