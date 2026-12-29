/* design.rex CARDS - the design by itself: nothing runs.  Claude (Opus 5.6) */
parse arg folder; n = 0; bad = 0; cards = .CageCards~new(folder); d = .CageDesign~new(cards)
call check "an empty design does not stand", stops(d)~pos("There is no switch") > 0, stops(d)
x = d~place("linux"); call check "B1 a machine without a switch: it waits for a cable", stops(d)~pos("LINUX1 has no cable") > 0, stops(d)
x = d~place("switch"); call check "B1 the switch takes it", stops(d) == "", stops(d); x = d~place("windows", "OFFICE", 300, 200); t = d~text
call check "B1 name, address and port are found", t~pos("linux LINUX1 10.0.10.10 vlan 10 port SW1:1") > 0 & t~pos("windows OFFICE 10.0.10.11 vlan 10 port SW1:2") > 0, t
x = d~place("switch", "", 600, 0); call check "a second switch is joined to the first", d~text~pos("cable SW1:24 SW2:24") > 0, d~text; x = d~place("as400", "", 0, 300, "{shop}", , , .true); t = d~text
call check "a pair stands at two switches", t~pos("as400 OS41 10.0.10.12 vlan 10 port SW1:3 {shop}") > 0 & t~pos("as400 OS42 10.0.10.13 vlan 10 port SW2:1") > 0 & t~pos("pair OS41 OS42 10.0.10.100") > 0, t
x = d~place("terminal", "", , , , 20); call check "another VLAN: a hint, and it may start", stops(d) == "" & hints(d)~pos("no router") > 0, hints(d); x = d~place("router"); call check "a router has a leg in each", d~text~pos("router EDGE1 10.0.10.1 vlan 10 port SW") > 0 & d~text~pos("10.0.20.1 vlan 20") > 0 & hints(d) == "", d~text hints(d)
x = d~place("cloud"); x = d~place("linux", "WEB", , , , , "CLOUD1"); t = d~text; call check "a cloud with its line and its rules, and a machine in it", t~pos("cloud CLOUD1 ibm 10.0.99.2 vlan 99") > 0 & t~pos("in CLOUD1 create-instance WEB front 10.100.1.10 open az-a vsi") > 0 & t~pos("linux WEB 10.100.1.10 cloud CLOUD1") > 0, t
call refused "a domain PC without a controller", "place", "adpc", "domain controller first"; x = d~place("dc"); x = d~place("dc"); x = d~place("adpc"); r = d~text(.true, "/x/shop"); call check "the controllers' addresses are filled in when it starts", r~pos("dns 10.0.10.14,10.0.10.15") > 0 & r~pos("SW1:3 /x/shop") > 0 & d~text~pos("{dc}") > 0, r
e = .CageDesign~new(cards, d~text); call check "B3 the text read again is the same design", e~text == d~text, differs(e~text, d~text); call check "and it stands", stops(d) == "", stops(d)
x = d~change("OFFICE", "address", "10.0.10.10"); call check "B2 two with one address: named", stops(d)~pos("OFFICE and LINUX1") + stops(d)~pos("LINUX1 and OFFICE") > 0, stops(d); x = d~change("OFFICE", "address", "10.0.10.77"); x = d~change("SW1", "name", "CORE"); call check "a new name goes along the cables", d~text~pos("port SW1:") = 0 & d~text~pos("cable CORE:24") > 0 & stops(d) == "", d~text
x = d~wire("OFFICE", "SW2:9"); call check "a cable to a port", d~text~pos("OFFICE 10.0.10.77 vlan 10 port SW2:9") > 0, d~text; call refused "a port that is taken", "wire", "LINUX1", "has the cable of OFFICE", "SW2:9"
x = d~change("OFFICE", "vlan", 20); call check "another VLAN, another address", d~text~pos("OFFICE 10.0.20.11 vlan 20") > 0, d~text; d~remove("SW2"); call check "without the switch its machines have no cable", stops(d)~pos("OFFICE has no cable") > 0, stops(d); d~remove("CLOUD1"); call check "a cloud takes its machines along", d~text~pos("WEB") = 0 & d~text~pos("CLOUD1") = 0, d~text
d~remove("OS41"); call check "a pair is gone with one of the two", d~text~pos("pair") = 0, d~text; call refused "a mainframe is not ready, with the reason", "place", "os3xx", "TK5"; call refused "a name that a model cannot have", "place", "linux", "begins with a letter", "9 lives"; call refused "a file of the host", "place", "linux", "no slash", "L9", , , "Debian /etc/passwd"
do m over .array~of("switch A|uses ../../x.cls", "switch A|as400 P 10.0.10.1 vlan 10 port 1 /etc", "bomb X", "switch A|vlan 10 X|linux L 10.0.10.999 vlan 10 port 1", "switch A|linux L 10.0.10.9 vlan x port 1", "switch A|linux L 10.0.10.9 vlan 10 port 99"); call text m; end
do f over .array~of("hybrid", "pair", "ring", "terminals"); m = cageRead(value("CAGE_HOME", , "ENVIRONMENT")"/models/"f".cage"); if f == "hybrid" then m = m~changeStr("./shop", "{shop}"); g = .CageDesign~new(cards, m); call check "a model written by hand is read:" f, stops(g) == "", stops(g); end
say n - bad "of" n "passed"; exit bad > 0
stops: s = ""; do p over arg(1)~problems; if p[3] = 1 then s = s p[2]; end; return s~strip
hints: s = ""; do p over arg(1)~problems; if p[3] = 0 then s = s p[2]; end; return s~strip
refused: signal on syntax name no; w = arg(2); a = .array~of(arg(3)); do i = 5 to arg(); if arg(i, "E") then a[i - 3] = arg(i); end; before = d~text; x = d~sendWith(w, a); call check arg(1), .false, "it was done"; return
no: y = cageWhy(condition("O")); call check arg(1), y~detail~pos(arg(4)) > 0 & d~text == before, y y~where; return
text: signal on syntax name no2; x = .CageDesign~new(cards, arg(1)~changeStr("|", "0A"x)); call check "refused:" arg(1), .false, "read"; return
no2: y = cageWhy(condition("O")); call check "refused:" arg(1), y~code == "INVALID_ARGUMENT", y y~where; return
differs: a = arg(1)~makeArray("0A"x); z = arg(2)~makeArray("0A"x); do i = 1 to max(a~items, z~items); if a[i] \== z[i] then return a[i] "<>" z[i]; end; return ""
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "CageDesign.cls"
