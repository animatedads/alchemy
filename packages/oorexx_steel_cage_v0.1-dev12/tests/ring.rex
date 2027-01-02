/* ring.rex MODEL FOLDER - several switches, cables between them, power.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; c = .SteelCage~fromFile(model, root)
call check "SW1 a machine at one switch pings one at another", ping("A", 2) & ping("A", 3), ""
x = c~do("cut CORE1-CORE2"); call check "SW3 a ring: one cable is cut and ping still works", ping("B", 3), ""
x = c~do("cut ACCESS-CORE2"); call check "SW2 now the last way is cut", \ping("B", 3), ""; x = c~do("mend ACCESS-CORE2"); call check "SW2 mended", ping("B", 3), ""; x = c~do("mend CORE1-CORE2")
x = c~do("power off CORE2"); call check "SW4 a switch without power: its machine is not reached", \ping("A", 3), ""; call check "SW4 the others work", ping("A", 2), ""
call check "SW4 nobody can type at it", c~do("CORE2: show version") == "CORE2 is off.", c~do("CORE2: show version"); x = c~do("mend CORE1-CORE2"); call check "SW4 a cable without power at one end cannot be mended", x~left(1) == "%", x
x = c~do("power on CORE2"); call check "SW4 with power again all is as before", ping("A", 3) & ping("B", 3), ""
x = c~do("power off A"); call check "SW4 a machine without power", c~do("A: ls") == "A is off." & \ping("B", 1), ""; x = c~do("power on A"); call check "SW4 and on again", ping("B", 1), ""
call refused "SW5 a port that is taken", "switch S|vlan 10 X|linux ONE 10.0.10.1 vlan 10 port 1|linux TWO 10.0.10.2 vlan 10 port 1", "cable of ONE"
call refused "SW5 a cable into a port that is taken", "switch S|switch T|vlan 10 X|linux ONE 10.0.10.1 vlan 10 port T:1|cable S:1 T:1", "cable of ONE"
call refused "a switch that is not there", "switch S|vlan 10 X|linux ONE 10.0.10.1 vlan 10 port Q:1", "no switch Q"; call refused "port 25", "switch S|vlan 10 X|linux ONE 10.0.10.1 vlan 10 port 25", "1 to 24"
call refused "a pair of two that cannot", "switch S|vlan 10 X|linux ONE 10.0.10.1 vlan 10 port 1|linux TWO 10.0.10.2 vlan 10 port 2|pair ONE TWO 10.0.10.3", "cannot be a pair"
at = c~digest; k = c~steps~items; x = c~do("A: echo hello > note"); x = c~do("power off CORE1"); x = c~rematch(2); call check "a rematch brings power and files back", c~digest == at & \c~isOff("CORE1"), ""
d = .SteelCage~new("switch S|vlan 10 X|linux ONE 10.0.10.1 vlan 10 port 1|at ONE: echo set > a.txt"~makeArray("|"), root"/x"); call check "a line that is typed before anybody comes", d~do("ONE: cat a.txt") == "set", d~do("ONE: cat a.txt")
call check "a machine by its name", d~do("ONE: ping -c 1 one")~pos("10.0.10.1") > 0 & c~do("A: ping -c 1 B")~pos(" 0% packet loss") > 0, c~do("A: ping -c 1 B")
call check "a name that nobody has", c~do("A: ping -c 1 NOBODY")~pos(" 0% packet loss") = 0, ""
e = .SteelCage~new("switch S|vlan 10 X|vlan 20 Y|router R 10.0.10.1 vlan 10 port 24 10.0.20.1 vlan 20 port 23|linux ONE 10.0.10.5 vlan 10 port 1"~makeArray("|"), root"/z")
call check "the router can be read, and says what it is not", e~do("R: show ip route")~pos("10.0.20.0/24") > 0 & e~do("R: configure terminal")~left(1) == "%", e~do("R: show ip route")
say n - bad "of" n "passed"; exit bad > 0
ping: return c~do(arg(1)": ping -c 1 10.0.10."arg(2))~pos(" 0% packet loss") > 0
refused: signal on syntax name no; x = .SteelCage~new(arg(2)~makeArray("|"), root"/y"); call check arg(1), .false, "it stands"; return
no: t = condition("O")~message; call check arg(1), t~pos(arg(3)) > 0, t; return
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "SteelCage.cls"
