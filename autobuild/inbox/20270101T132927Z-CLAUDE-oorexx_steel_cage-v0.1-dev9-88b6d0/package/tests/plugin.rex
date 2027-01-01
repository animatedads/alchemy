/* plugin.rex MODEL FOLDER - machines of another package, and servers that are started while the match runs.  Written before the code.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; b = .SteelCage~fromFile(model, root); at = b~steps~items; clean = b~digest
x = b~do("BOX1: hello"); call check "1 a machine of another package answers", x == "BOX1 says hello", x
x = b~do("WEB: ping -c 1 10.0.10.60"); call check "2 and is on the network", x~pos(" 0% packet loss") > 0, x
x = b~do("WEB: nc -z 10.0.10.60 7777; nc -z 10.0.10.60 7778"); call check "3 with its open port, and the closed one", x~pos("7777 port succeeded") > 0 & x~pos("7778: Connection refused") > 0, x
x = b~do("BOX2: hello"); call check "4 the same class inside a cloud", x == "BOX2 says hello", x
x = b~do("WEB: ping -c 1 10.3.1.20"); call check "5 and it can be reached there", x~pos(" 0% packet loss") > 0, x
x = b~do("WEB: nc -z 10.3.1.20 7777"); call check "6 but only as far as the cloud's rules go", x~pos("timed out") > 0, x
x = b~do("WEB: ping -c 1 10.3.1.30"); call check "7 nobody is at 10.3.1.30 yet", x~pos("100% packet loss") > 0, x
x = b~do("IBMC: create-instance NEW1 back 10.3.1.30 plant az-a vsi"); call check "8 a server is started", x~abbrev("OK instance NEW1"), x
x = b~do("NEW1: hostname; pwd"); call check "9 it is a machine with a shell", x~pos("NEW1") > 0 & x~pos("/home/user") > 0, x
x = b~do("WEB: ping -c 1 10.3.1.30"); call check "10 that answers over the private line", x~pos(" 0% packet loss") > 0, x
x = b~do("NEW1: ping -c 1 10.3.1.20"); call check "11 it reaches its neighbour in the cloud", x~pos(" 0% packet loss") > 0, x
x = b~do("NEW1: ping -c 1 10.0.10.40"); call check "12 but the cloud lets nothing out that has no route", x~pos("100% packet loss") > 0, x
x = b~do("NEW1: echo data > f.txt"); h = b~digest; call check "13 what it holds counts", h~pos("NEW1") > 0 & h \== clean, ""
x = b~do("IBMC: stop-instance NEW1"); x = b~do("WEB: ping -c 1 10.3.1.30"); call check "14 stopped, it is silent", x~pos("100% packet loss") > 0, x
x = b~do("IBMC: create-instance WEB back 10.3.1.31 plant az-a vsi"); y = b~do("WEB: hostname"); call check "15 a server with a name that is taken does not push the other one out", y~strip == "WEB", x y
say "    " b~rematch(b~steps~items - at); call check "16 after a rematch it was never started", b~digest == clean & \b~has("NEW1"), ""
signal on syntax name yes; x = .SteelCage~new(.array~of("switch CORE", "uses ../Evil.cls"), root"/x"); call check "17 a model cannot name a file by a path", .false, ""; signal over
yes: call check "17 a model cannot name a file by a path", condition("O")~message~pos("a class file is one plain name") > 0, condition("O")~message
over: say n - bad "of" n "passed"; exit bad > 0
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3)~left(700); end; return
::requires "SteelCage.cls"
