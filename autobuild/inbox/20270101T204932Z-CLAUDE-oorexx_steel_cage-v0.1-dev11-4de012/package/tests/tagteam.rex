/* tagteam.rex MODEL FOLDER - two switches share the way out.  Architecture: Tom Dyer.  Claude (Opus 5.6) */
parse arg model root; n = 0; bad = 0; c = .SteelCage~fromFile(model, root); at = c~digest
call check "T1 from VLAN to VLAN without a router", ping(), active("CORE1") active("CORE2"); call check "T1 one is Active, the other waits", active("CORE1") == "Active Active" & active("CORE2") == "Standby Standby", active("CORE1") active("CORE2")
x = c~do("power off CORE1"); call check "T2 the first loses its power: the second takes over", active("CORE2") == "Active Active", active("CORE2"); call check "T2 and the PC still reaches the server", ping(), ""
x = c~do("power on CORE1"); call check "T3 it is back, and Active again", active("CORE1") == "Active Active" & active("CORE2") == "Standby Standby", active("CORE1") active("CORE2"); call check "T3 the PC still reaches the server", ping(), ""
x = c~do("power off CORE1"); x = c~do("power off CORE2"); call check "T4 both off: nothing goes through", \ping(), ""
x = c~rematch(c~steps~items); call check "T4 rematch", ping(), ""
say n - bad "of" n "passed"; exit bad > 0
ping: return c~do("PC: ping -c 1 SRV")~pos(" 0% packet loss") > 0
active: r = ""; do l over c~thing(arg(1))~cli(.array~of("enable", "show standby brief"))~toString("L", "0A"x)~makeArray("0A"x); parse var l "Grp" g . "State" z .; if z \== "" then r = r z; end; return r~strip
check: n += 1; if arg(2) then say "   ok   " arg(1); else do; bad += 1; say "   FAILED" arg(1) "|" arg(3); end; return
::requires "SteelCage.cls"
