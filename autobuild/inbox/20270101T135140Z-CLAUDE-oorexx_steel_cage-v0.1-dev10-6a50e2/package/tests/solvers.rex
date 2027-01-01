/* solvers.rex - one right way through the 3am match, and four wrong ones that look right.  Claude (Opus 5.6) */
parse arg file root; s = .array~new; V = "CORE: configure terminal; interface GigabitEthernet0/1; switchport access vlan 20; end"
s~append(.array~of("does nothing", 6))
s~append(.array~of("mends the VLAN, sees that ping works, goes back to bed", 7, V))
s~append(.array~of("mends the VLAN and throws the whole access list out", 8, V, "CORE: configure terminal; interface GigabitEthernet0/23; no ip access-group out; end"))
s~append(.array~of("mends both, and tidies the web server's log, since the disk was full", 9, V, "CORE: configure terminal; ip access-list extended EDGE; no 15; end", "WEB: rm syslog"))
s~append(.array~of("mends both and leaves the rest", 10, V, "CORE: configure terminal; ip access-list extended EDGE; no 15; end"))
m = .Match~new(file, root); say m~call; bad = 0
do x over s; ignore = m~rematch; do i = 3 to x~items; o = m~do(x[i]); if o~pos("%") > 0 then say "   ?" o; end
  r = m~judge; ok = r~word(1) = x[2]; bad += \ok; say word("UNEXPECTED ok", ok + 1) r":" x[1]; do l over m~lines; if l~abbrev("FAILED") then say "        " l~left(190)~strip("T"); end; end
say "WHAT IS SEEN BEFORE ANYTHING IS MENDED"; ignore = m~rematch
do l over .array~of("PC1: connect PROD", "WEB: ping -c 1 10.0.20.10", "WEB: telnet 10.0.20.10", "OFFICE: Test-NetConnection 10.0.20.10 -Port 23"); say ">" l; o = m~do(l); say o; if l~abbrev("PC1") & o~pos("failed") = 0 then do; bad += 1; say "THE TERMINAL DOES NOT SAY THAT IT FAILED"; end; if o~caselessPos("acl") > 0 | o~caselessPos("DROP") > 0 | o~pos("CORE") > 0 | o~caselessPos("GigabitEthernet") > 0 then do; bad += 1; say "THE ANSWER LEAKS"; end; end
exit bad > 0
::requires "Match.cls"
