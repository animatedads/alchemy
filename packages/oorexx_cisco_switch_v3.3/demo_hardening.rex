/* demo_hardening.rex - telnet -> SSH workflow, v2.3.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026.
   Run: REXX_PATH=src rexx demo_hardening.rex
   Order matters: domain, keys, user, parachute, harden ALL vty
   ranges, prove SSH in a second session, clear lingering telnet,
   cancel parachute, save only after. */
sw = .CiscoSwitch~new
say "== fresh switch: telnet open by default (transport input all)"
say sw~hardeningAudit
tel = sw~connectTelnet("", "", "10.0.0.5")
say "telnet in on" tel~lineName":" tel~connectBanner
say ""
say "== parachute first: reload in 500 (ticks in this model)"
do l over sw~cli(.array~of("enable","reload in 500","show reload")); say l; end
say ""
say "== right order: domain, keys, ssh version, user"
do l over sw~cli(.array~of("configure terminal","hostname SW1", -
  "ip domain-name example.local","crypto key generate rsa modulus 2048", -
  "ip ssh version 2","username admin privilege 15 secret StrongPW")); say l; end
say ""
say "== the accidental hole: harden vty 0-4 only"
do l over sw~cli(.array~of("line vty 0 4","login local", -
  "transport input ssh","exec-timeout 10 0","exit","end", -
  "show running-config | section line","show security audit")); say l; end
t5 = sw~connectTelnet("admin","StrongPW","10.0.0.5",5)
say "telnet to vty5 still succeeds:" t5~lineName t5~connectBanner
say ""
say "== fix: harden 5-15 too (or line vty 0 15 in one go)"
do l over sw~cli(.array~of("configure terminal","line vty 5 15", -
  "login local","transport input ssh","exec-timeout 10 0","exit","end")); say l; end
say "active telnet on" t5~lineName "dropped?" t5~disconnected -
  "(transport input only refuses NEW sessions)"
say "new telnet:" sw~connectTelnet("admin","StrongPW","10.0.0.5",6)
say ""
say "== prove SSH in a second session before closing telnet/saving"
ssh = sw~connectSsh("admin","StrongPW","10.0.0.5")
say "ssh in on" ssh~lineName "privilege" ssh~privilege
say ssh~exec("show ip ssh")
say ""
say "== clear lingering telnet, verify only ssh remains"
ssh~exec("enable")
say ssh~exec("clear line vty0")
say ssh~exec("clear line vty5")
say ssh~exec("show users")
say sw~hardeningAudit
say ""
say "== cancel parachute, save only now"
do l over sw~cli(.array~of("reload cancel","show reload")); say l; end
say ssh~exec("write memory")
say "startup now contains transport input ssh:" -
  (sw~startupConfigText~pos("transport input ssh") > 0)
::requires "CiscoSwitch.cls"
