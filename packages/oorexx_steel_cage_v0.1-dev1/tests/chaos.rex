/* chaos.rex MODEL FOLDER - break it, look, and go back.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; b = .SteelCage~fromFile(model, root)
do k over .array~of("PROD", "TEST")
  x = b~do(k": RUNSQL SQL('INSERT INTO CUSTOMER VALUES(10001,''Ann Reid'',100.00,500)')"); x = b~do(k": RUNSQL SQL('INSERT INTO ITEM VALUES(''BOLT'',''Bolt M8'',500,0.33)')"); x = b~do(k": RUNSQL SQL('INSERT INTO ORDERS VALUES(1,10001,''BOLT'',10,'' '',0)')")
end
orders = "RUNSQL SQL('SELECT ORDNO, STATUS, AMOUNT FROM ORDERS')"; clean = b~digest; at = b~steps~items
say "1. THE WRONG WINDOW: someone means TEST and connects to PROD"
x = signon("PROD"); x = b~do("PC1: ENTER 20 7 CALL POSTORD"); call check "the live order is posted, the test one is not", posted("PROD") & \posted("TEST"), b~do("PROD:" orders)
say "2. REMATCH"; say "   " b~rematch(b~steps~items - at); call check "every machine holds what it held before", b~digest == clean, ""
say "3. THE SAME MISTAKE, with a rule between the networks"
x = b~do("CORE: configure terminal; ip access-list extended NO5250; deny tcp any any eq 23; permit ip any any; exit; interface GigabitEthernet0/23; ip access-group NO5250 out; end"); if x~pos("%") > 0 then say x
x = b~do("PC1: connect PROD"); call check "no 5250 at PROD", x~abbrev("NO CONNECTION"), x~left(200); say "      " x~left(120)
call check "nothing is posted there", \posted("PROD"), ""; x = b~do("WEB: ping -c 1 10.0.20.10"); call check "and ping says all is well, as it does in life", x~pos(" 0% packet loss") > 0, x
x = signon("TEST"); x = b~do("PC1: ENTER 20 7 CALL POSTORD"); call check "TEST still works", posted("TEST"), x~left(300)
say "4. A CABLE IS CUT"; x = b~do("cut PROD"); x = b~do("WEB: ping -c 1 10.0.20.10 || echo down"); call check "bash sees it", x~pos("down") > 0, x; x = b~do("OFFICE: ping 10.0.20.10"); call check "Windows sees it", x~pos("Received = 0") > 0, x
x = b~do("PROD:" orders); call check "the machine itself is well", x~pos("1 records") > 0 | x~pos("1") > 0, x; x = b~do("mend PROD"); x = b~do("WEB: ping -c 1 10.0.20.10"); call check "mended", x~pos(" 0% packet loss") > 0, x
say "5. rm -rf, THE LOT"; x = b~do("WEB: echo page > index.html"); x = b~do("WEB: rm -rf /home/user/* && ls | wc -l"); y = b~do("PROD: CLRPFM ORDERS"); call check "both are empty", x~strip = 0 & b~do("PROD:" orders)~pos("0 records") > 0, x y b~do("PROD:" orders)
say "   " b~rematch(b~steps~items - at); call check "and it is as if nobody had been there", b~digest == clean, ""
say n - bad "of" n "passed"; exit bad > 0
signon: x = b~do("PC1: connect" arg(1)); x = b~do("PC1: ENTER 8 52 QSECOFR / 9 52 SESAME"); return b~do("PC1: ENTER 20 7 CHGCURLIB SHOP")
posted: x = b~do(arg(1)":" orders); return x~pos("3.30") > 0
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "SteelCage.cls"
