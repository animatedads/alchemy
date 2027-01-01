/* tcp.rex MODEL FOLDER - the switch's own TCP between a machine at home and one in a cloud.  Written before it was run.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; b = .SteelCage~fromFile(model, root)
x = b~do("HOME: connect 10.3.1.40 23"); call check "1 a connection through switch, router, line and cloud", x~abbrev("ESTABLISHED"), x
x = b~do("HOME: read"); call check "2 the server speaks first", x~pos("This is FAR") > 0, x
x = b~do("HOME: send whoami"); x = b~do("HOME: read"); call check "3 and answers what is typed", x~pos("operator via tcp 10.0.10.61") > 0, x
x = b~do("FAR: connect 10.0.10.61 23"); call check "4 the other way round nothing was allowed", \x~abbrev("ESTABLISHED"), x
x = b~do("HOME: connect 10.3.1.40 24"); call check "5 a port that is not in the group", \x~abbrev("ESTABLISHED"), x
x = b~do("HOME: connect 10.3.1.40 23"); y = b~do("HOME: read"); x = b~do("IBMC: sg-delete-rule plant in tcp 10.0.10.0/24 23"); x = b~do("HOME: send whoami"); x = b~do("HOME: read"); call check "6 the rule goes while somebody is connected: no more answers", x == "" & y~pos("This is FAR") > 0, x"/"y
x = b~do("IBMC: sg-rule plant in allow tcp 10.0.10.0/24 23"); x = b~do("CORE: configure terminal; ip access-list extended E; deny tcp any host 10.3.1.40 eq 23; permit ip any any; exit; interface GigabitEthernet0/9; ip access-group E in; end")
x = b~do("HOME: connect 10.3.1.40 23"); call check "7 an access list on the switch stops it too", \x~abbrev("ESTABLISHED"), x
x = b~do("CORE: configure terminal; interface GigabitEthernet0/9; no ip access-group E in; end"); x = b~do("HOME: connect 10.3.1.40 23"); call check "8 and without it all is well", x~abbrev("ESTABLISHED"), x
x = b~do("HOME: ask 10.3.1.40 hello"); call check "9 a question over UDP that no rule lets in gets no answer", x == "no answer", x
x = b~do("IBMC: sg-rule plant in allow udp 10.0.10.0/24 53"); x = b~do("HOME: ask 10.3.1.40 hello"); call check "10 with one rule, for the question, the answer comes too", x == "FAR heard hello", x
x = b~do("FAR: ask 10.0.10.61 hello"); call check "11 and FAR may still ask nothing of its own", x == "no answer", x
x = b~do("HOME: ask 10.3.1.40 again"); call check "12 a second question", x == "FAR heard again", x
x = b~do("LATE: greeting"); call check "13 a machine may talk when the whole network is there: it was first in the model and spoke to the last", x~pos("This is FAR") > 0, x
b2 = b~rematch(b~steps~items); x = b~do("LATE: greeting"); call check "14 and again after a rematch", x~pos("This is FAR") > 0, x
say n - bad "of" n "passed"; exit bad > 0
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3)~left(500)~strip; end; return
::requires "SteelCage.cls"
