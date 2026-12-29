/* cloud.rex MODEL FOLDER - a real AlchemyOS4 in the cloud, behind the switch, a router, a private line and a security group.  Written before the code.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; b = .SteelCage~fromFile(model, root); in = "10.0.10.0/24"
x = b~do("PLANT: RUNSQL SQL('INSERT INTO CUSTOMER VALUES(10001,''Ann Reid'',100.00,500)')"); clean = b~digest; at = b~steps~items
x = b~do("PC1: connect PLANT"); call check "1 the real sign on display comes out of the cloud", x~pos("Sign On") > 0, x
x = b~do("PC1: ENTER 8 52 QSECOFR / 9 52 SESAME"); x = b~do("PC1: ENTER 20 7 DSPPFM SHOP/CUSTOMER"); call check "2 and shows what is on that machine", x~pos("Ann Reid") > 0, x
x = b~do("WEB: ping -c 1 10.3.1.10"); call check "3 bash can ping it", x~pos(" 0% packet loss") > 0, x
x = b~do("WEB: nc -z 10.3.1.10 23; nc -z 10.3.1.10 22"); call check "4 port 23 is open, and 22 is not in the group", x~pos("23 port succeeded") > 0 & x~pos("port 22: Connection timed out") > 0, x
x = b~do("OFFICE: Test-NetConnection 10.3.1.10 -Port 23"); call check "5 PowerShell sees port 23", x~pos("TcpTestSucceeded : True") > 0, x
x = b~do("PC1: connect PROD"); call check "6 the machine at home still answers", x~pos("Sign On") > 0, x
x = b~do("IBMC: sg-delete-rule plant in tcp" in "23"); x = b~do("PC1: connect PLANT"); call check "7 without the rule no 5250", x~abbrev("NO CONNECTION"), x
x = b~do("WEB: ping -c 1 10.3.1.10"); call check "8 while ping still works", x~pos(" 0% packet loss") > 0, x
x = b~do("IBMC: show"); call check "9 the console lists the rule that is left, and not the other", x~pos("sg-in plant allow icmp") > 0 & x~pos("sg-in plant allow tcp") = 0, x
x = b~do("IBMC: sg-rule plant in allow tcp" in "23"); x = b~do("PC1: connect PLANT"); call check "10 with the rule again it works", x~pos("Sign On") > 0, x
x = b~do("CORE: configure terminal; interface GigabitEthernet0/6; switchport access vlan 20; end"); x = b~do("PC1: connect PLANT"); call check "11 the line in the wrong VLAN: the cloud is gone", x~abbrev("NO CONNECTION"), x
x = b~do("PC1: connect PROD"); call check "12 and home is not", x~pos("Sign On") > 0, x
x = b~do("CORE: configure terminal; interface GigabitEthernet0/6; switchport access vlan 30; end"); x = b~do("cut IBMC"); x = b~do("WEB: ping -c 1 10.3.1.10"); call check "13 the private line is cut", x~pos("100% packet loss") > 0, x
x = b~do("mend IBMC"); x = b~do("spoil IBMC az-outage az-a"); x = b~do("PC1: connect PLANT"); call check "14 the provider's zone is down", x~abbrev("NO CONNECTION"), x
x = b~do("PLANT: RUNSQL SQL('SELECT * FROM CUSTOMER')"); call check "15 the machine itself still has its records", x~pos("Ann Reid") > 0, x
x = b~do("mend IBMC az-outage az-a"); x = b~do("PC1: connect PLANT"); call check "16 the zone is back", x~pos("Sign On") > 0, x
x = b~do("IBMC: stop-instance PLANT"); x = b~do("PC1: connect PLANT"); call check "17 a stopped machine does not answer", x~abbrev("NO CONNECTION"), x
h = b~thing("IBMC")~holds; call check "18 the state has changed", b~digest \== clean & h~pos("stopped") > 0, h
x = b~rematch(b~steps~items - at); h = b~thing("IBMC")~holds; call check "19 after a rematch it is what it was", b~digest == clean & h~pos("stopped") = 0 & h~pos("sg-in plant allow tcp") > 0, h
x = b~do("PC1: connect PLANT"); call check "20 and works", x~pos("Sign On") > 0, x
say n - bad "of" n "passed"; exit bad > 0
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3)~left(700); end; return
::requires "SteelCage.cls"
