/* v2.3 hardening workflow: telnet -> SSH, accidental telnet hole.
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
checks = 0

/* --- default: transport input all, telnet open, audit flags it --- */
sw = .CiscoSwitch~new
call ckin sw~hardeningAudit, "FAIL telnet open on line vty 0-4 (default transport input all", "audit flags default telnet 0-4"
call ckin sw~hardeningAudit, "FAIL telnet open on line vty 5-15 (default transport input all", "audit flags default telnet 5-15"
call ckin sw~hardeningAudit, "AUDIT FAIL", "audit fails fresh switch"
t0 = sw~connectTelnet("", "", "10.0.0.5")
call ck t0~lineName, "vty0", "default telnet lands vty0"
call ck t0~protocol, "telnet", "telnet session protocol named"
call ckin t0~connectBanner, "no login local", "default telnet unauthenticated named"
call ckin sw~cli(.array~of("enable","show users"))~makeString("L"), "telnet", "show users names telnet session"
call ckin sw~hardeningAudit, "lingering telnet session vty0", "audit flags lingering telnet"

/* --- wrong order: crypto before domain, ssh version before keys --- */
call cfg sw, .array~of("hostname SW1")
out = cfg1(sw, "crypto key generate rsa modulus 2048")
call ckin out, "define a domain-name first", "crypto before domain refused named"
call ck sw~rsaKeys, 0, "no keys without domain"
out = cfg1(sw, "ip ssh version 2")
call ckin out, "SSH has not been enabled", "ssh version before keys refused"
call ck sw~sshVersion, 0, "ssh version not set before keys"
call ckin sw~showIpSsh, "SSH Disabled", "show ip ssh disabled no keys"

/* --- accidental hole: harden 0-4 only, 5-15 telnet still open --- */
call cfg sw, .array~of("ip domain-name example.local", -
  "crypto key generate rsa modulus 2048", "ip ssh version 2", -
  "username admin privilege 15 secret StrongPW", -
  "line vty 0 4", "login local", "transport input ssh", -
  "exec-timeout 10 0", "exit")
call ckin sw~showIpSsh, "SSH Enabled - version 2", "show ip ssh enabled v2"
call ckin sw~showIpSsh, "RSA modulus 2048", "show ip ssh modulus"
section = sw~cli(.array~of("show running-config | section line"))~makeString("L")
call ckin section, "line vty 0 4", "show run section line shows 0-4"
call ckin section, "transport input ssh", "show run section line looks done"
if section~pos("5 15") = 0 then call ck "hidden","hidden","show run section line hides 5-15 hole"
else call ck section, "no 5 15", "show run section line hides 5-15 hole"
sw~cli(.array~of("end","clear line vty0"))
call ck t0~disconnected, 1, "first telnet cleared by admin"
call ckin sw~connectTelnet("admin","StrongPW","10.0.0.5",0), -
  "telnet not permitted on line vty0", "telnet refused on hardened vty0"
call ckin sw~connectTelnet("admin","StrongPW","10.0.0.5",0), -
  "Connection refused", "telnet refusal named Connection refused"
t5 = sw~connectTelnet("admin","StrongPW","10.0.0.5",5)
call ck t5~lineName, "vty5", "telnet to vty5 succeeds through hole"
call ckin t5~connectBanner, "line vty 5-15 has no login local", "vty5 telnet unauthenticated named"
call ckin sw~hardeningAudit, "FAIL telnet open on line vty 5-15", "audit flags 5-15 hole"
call ckin sw~cli(.array~of("show hardening audit"))~makeString("L"), -
  "FAIL telnet open on line vty 5-15", "show hardening audit flags hole"
ssh = sw~connectSsh("admin","StrongPW","10.0.0.5")
call ck ssh~lineName, "vty0", "ssh lands lowest free vty"
call ck ssh~privilege, 15, "ssh login local privilege 15"
call ckin sw~connectSsh("admin","wrong","10.0.0.5"), -
  "Authentication failed", "ssh wrong password refused named"

/* transport change does not drop active telnet, only new */
call ck t5~disconnected, 0, "active telnet survives transport ssh on 0-4"
call cfg sw, .array~of("line vty 5 15","login local", -
  "transport input ssh","exec-timeout 10 0","exit")
call ck t5~disconnected, 0, "active telnet survives transport ssh on its own range"
call ckin t5~exec("show version"), "Cisco IOS emulator", "lingering telnet still executes"
call ckin sw~connectTelnet("admin","StrongPW","10.0.0.5",6), -
  "telnet not permitted on line vty6", "new telnet refused after 5-15 hardened"
call ckin sw~hardeningAudit, "lingering telnet session vty5", "audit still flags lingering telnet"
ssh~exec("enable")
out = ssh~exec("clear line vty5")
call ckin out, "booted", "clear line boots lingering telnet"
call ck t5~disconnected, 1, "lingering telnet disconnected by clear line"
call ckin ssh~exec("show users"), "ssh", "show users names ssh session"
call ckin sw~hardeningAudit, "AUDIT PASS", "audit passes fully hardened"

/* save only after SSH proven: startup untouched until write memory */
call ckin sw~startupConfigText, "not present", "startup untouched before save"
call cfg sw, .array~of("end")
out = ssh~exec("write memory")
call ckin out, "[OK]", "write memory after ssh proven"
call ckin sw~startupConfigText, "transport input ssh", "startup has transport ssh after save"
call ckin sw~startupConfigText, "line vty 5 15", "startup has 5-15 section after save"
call ckin sw~startupConfigText, "ip ssh version 2", "startup has ssh version 2"
if sw~startupConfigText~pos("StrongPW") = 0 then call ck "hashed","hashed","startup secret hashed not plaintext"
else call ck "plaintext","hashed","startup secret hashed not plaintext"

/* reload from saved hardening: telnet still refused, ssh works */
sw~reload("")
call ckin sw~connectTelnet("admin","StrongPW"), "Connection refused", "telnet refused after reload saved"
ssh2 = sw~connectSsh("admin","StrongPW")
call ck ssh2~privilege, 15, "ssh works after reload saved"
call ckin sw~hardeningAudit, "AUDIT PASS", "audit passes after reload"

/* --- lockout: transport ssh everywhere before keys/user --- */
sw2 = .CiscoSwitch~new
call cfg sw2, .array~of("hostname LOCKED","line vty 0 15", -
  "login local","transport input ssh","exit")
call ckin sw2~connectTelnet("admin","x"), "telnet not permitted", "lockout telnet refused"
call ckin sw2~connectSsh("admin","x"), "no RSA keys", "lockout ssh refused no keys"
call ckin sw2~cli(.array~of("show version"))~makeString("L"), -
  "Cisco IOS emulator", "console recovery still works in lockout"
call cfg sw2, .array~of("ip domain-name example.local", -
  "crypto key generate rsa modulus 2048","ip ssh version 2")
call ckin sw2~connectSsh("admin","x"), "no local username", "lockout ssh refused no user"
call cfg sw2, .array~of("username admin privilege 15 secret StrongPW")
ssh3 = sw2~connectSsh("admin","StrongPW")
call ck ssh3~privilege, 15, "console recovery restores ssh"

/* close telnet before SSH proven = lockout (no console in scenario) */
sw3 = .CiscoSwitch~new
tel = sw3~connectTelnet("","","10.0.0.5")
call cfg sw3, .array~of("hostname RUSHED","line vty 0 15", -
  "transport input ssh","exit")
call ck tel~disconnected, 0, "existing telnet not dropped by transport change"
out = tel~disconnectSession /* admin closes telnet window */
call ck tel~disconnected, 1, "admin clears own telnet before proving ssh"
call ckin sw3~connectTelnet("",""), "Connection refused", "rushed telnet back refused"
call ckin sw3~connectSsh("admin","x"), "Connection refused", "rushed ssh not proven refused"

/* --- reload in 5 parachute, show reload, cancel --- */
sw4 = .CiscoSwitch~new
call cfg sw4, .array~of("hostname SAVED","end")
sw4~cli(.array~of("write memory"))
call cfg sw4, .array~of("hostname UNSAVED","line vty 0 15", -
  "transport input ssh","exit","end")
out = sw4~cli(.array~of("reload in 5"))~makeString("L")
call ckin out, "parachute", "reload in 5 parachute named"
call ckin sw4~cli(.array~of("show reload"))~makeString("L"), -
  "Reload scheduled", "show reload scheduled"
out = sw4~cli(.array~of("reload cancel"))~makeString("L")
call ckin out, "SHUTDOWN ABORTED", "reload cancel SHUTDOWN ABORTED"
do 6; sw4~advanceTick; end
call ck sw4~hostname, "UNSAVED", "cancelled parachute does not fire"
/* parachute fires: unsaved lockout rescued by reload to startup */
sw4~cli(.array~of("reload in 5"))
do 5; sw4~advanceTick; end
call ck sw4~hostname, "SAVED", "parachute reload restores saved hostname"
t4 = sw4~connectTelnet("","","10.0.0.5")
call ck t4~protocol, "telnet", "parachute reload rescues telnet access"

say "ALL PASS hardening ("checks" checks)"
exit 0

cfg: procedure
  use arg sw, lines
  sw~cli(.array~of("enable","configure terminal"))
  do l over lines; sw~cli(.array~of(l)); end
  return ""
cfg1: procedure
  use arg sw, line
  return sw~cli(.array~of(line))~makeString("L")
ck: procedure expose checks
  parse arg got, want, label
  checks = checks + 1
  if got \= want then do; say "FAIL" label "got" got "want" want; exit 1; end
  say "ok" label; return
ckin: procedure expose checks
  parse arg hay, needle, label
  checks = checks + 1
  if hay~pos(needle) = 0 then do
    say "FAIL" label "missing:" needle; say " in:" hay; exit 1
  end
  say "ok" label; return
::requires "CiscoSwitch.cls"
