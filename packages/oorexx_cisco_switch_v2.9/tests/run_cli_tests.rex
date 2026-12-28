/* run_cli_tests.rex - v0.9 CLI fidelity (IOS cheat sheet gaps).
   Architecture: Tom Dyer. Code: Muse, 28 Dec 2026. */
fails = 0; total = 0
sw = .CiscoSwitch~new
s = .CiscoSession~new(sw)
call run "enable"
call run "configure terminal"
call run "hostname CORE9"
call run "vlan 10"; call run "name USERS"; call run "exit"
call run "vlan 20"; call run "exit"
call run "interface GigabitEthernet0/1"
call run "description uplink to core"
call run "switchport mode trunk"
call run "switchport trunk allowed vlan 10,20"
call ck sw~ifaceByName("Gi0/1")["trunk"], "10,20", "trunk allowed set"
/* trap: plain list replaces, does not add */
call run "switchport trunk allowed vlan 30"
call ck sw~ifaceByName("Gi0/1")["trunk"], "30", "trunk allowed plain replaces (trap)"
call run "switchport trunk allowed vlan add 10,20"
call ck sw~ifaceByName("Gi0/1")["trunk"], "10,20,30", "trunk allowed add keeps"
call run "switchport trunk allowed vlan remove 20"
call ck sw~ifaceByName("Gi0/1")["trunk"], "10,30", "trunk allowed remove"
call run "switchport trunk allowed vlan except 10"
call ckin sw~ifaceByName("Gi0/1")["trunk"], "1-9,11-4094", "trunk allowed except"
call run "switchport trunk allowed vlan none"
call ck sw~ifaceByName("Gi0/1")["trunk"], "none", "trunk allowed none"
call ckin s~exec("switchport trunk allowed vlan 9999"), "% Invalid VLAN", -
  "trunk allowed bad vlan named"
call run "no switchport trunk allowed vlan"
call ck sw~ifaceByName("Gi0/1")["trunk"], "all", "no trunk allowed resets all"
/* do prefix in config-if */
out = s~exec("do show vlan brief")
call ckin out, "USERS", "do show in config-if"
call ck s~prompt, "CORE9(config-if)#", "do stays in config-if"
out = s~exec("do write memory")
call ckin out, "[OK]", "do write memory in config"
call ckin s~exec("do show startup-config"), "hostname CORE9", "show startup-config saved"
/* pipes */
out = s~exec("do show running-config | include hostname")
call ck out, "hostname CORE9", "pipe include"
out = s~exec("do show running-config | exclude interface")
if out~pos("interface Gigabit") = 0 then call ck "ex","ex","pipe exclude"
else call ck out, "no interfaces", "pipe exclude"
out = s~exec("do show running-config | section interface GigabitEthernet0/1")
call ckin out, "description uplink", "pipe section includes body"
if out~pos("GigabitEthernet0/2") = 0 then call ck "sec","sec","pipe section excludes next"
else call ck out, "only Gi0/1 section", "pipe section excludes next"
out = s~exec("do show running-config | begin interface GigabitEthernet0/2")
call ckin out, "GigabitEthernet0/24", "pipe begin to end"
if out~pos("hostname CORE9") = 0 then call ck "beg","beg","pipe begin skips head"
else call ck out, "no hostname", "pipe begin skips head"
call ckin s~exec("do show version | frobnicate x"), "% Invalid pipe", "pipe unknown named"
call run "exit"
/* interface range bulk */
out = s~exec("interface range Gi0/1-20")
call ckin out, "20 interfaces", "interface range count"
call ck s~prompt, "CORE9(config-if-range)#", "range prompt"
call run "switchport mode access"
call run "switchport access vlan 10"
call run "description bulk"
call ck sw~ifaceByName("Gi0/20")["vlan"], 10, "range bulk vlan last"
call ck sw~ifaceByName("Gi0/7")["desc"], "bulk", "range bulk description"
call ck sw~ifaceByName("Gi0/21")["vlan"], 1, "range bulk stops at 20"
call ckin s~exec("do show interfaces status | include Gi0/20"), "Gi0/20", -
  "do pipe in range mode"
call run "shutdown"
call ck sw~ifaceByName("Gi0/20")["up"], 0, "range bulk shutdown"
call run "no shutdown"
call ck sw~ifaceByName("Gi0/20")["up"], 1, "range bulk no shutdown"
out = s~exec("^Z")
call ck s~prompt, "CORE9#", "ctrl-z token ends config"
call ckin s~exec("interface range Gi0/30-40"), "% Invalid arguments for interface", -
  "range outside config refused"
call run "configure terminal"
call ckin s~exec("interface range Gi0/20-10"), "% Invalid interface range", -
  "range reversed refused named"
call ckin s~exec("interface range Gi0/1-99"), "% Invalid interface range", -
  "range too big refused named"
/* no-forms */
call run "interface GigabitEthernet0/3"
call run "description temp"
call run "switchport access vlan 20"
call run "no description"
call ck sw~ifaceByName("Gi0/3")["desc"], "", "no description"
call run "no switchport access vlan"
call ck sw~ifaceByName("Gi0/3")["vlan"], 1, "no access vlan resets 1"
call run "exit"
call run "interface Vlan10"
call run "ip address 10.0.10.1 255.255.255.0"
call run "no ip address"
call ck sw~ifaceByName("Vlan10")["ip"], "", "no ip address"
call run "ip address 10.0.10.1 255.255.255.0"
call run "exit"
call run "ip default-gateway 10.0.10.254"
out = s~exec("do show ip route")
call ckin out, "Gateway of last resort is 10.0.10.254", "show ip route default"
call ckin out, "C    10.0.10.0/24 is directly connected, Vlan10", "show ip route connected"
call ckin out, "S*   0.0.0.0/0", "show ip route candidate default"
out = s~exec("do show ip int br")
call ckin out, "Interface              IP-Address      OK? Method Status", -
  "show ip int br wording"
call ckin out, "Vlan10", "show ip int br svi"
call run "no ip default-gateway"
call ckin s~exec("do show ip route"), "Gateway of last resort is not set", -
  "no default-gateway"
call run "no hostname"
call ck sw~hostname, "Switch", "no hostname resets"
call run "hostname CORE9"
/* logging buffered link flaps */
call run "interface GigabitEthernet0/4"
call run "shutdown"; call run "no shutdown"; call run "exit"; call run "end"
out = s~exec("show logging buffered")
call ckin out, "%LINK-5-CHANGED: Interface GigabitEthernet0/4", "logging buffered shutdown"
call ckin out, "%LINK-3-UPDOWN: Interface GigabitEthernet0/4 changed state to up", -
  "logging buffered up"
call ckin out, "*tick", "logging tick timestamps"
/* tab completion + ? at argument */
tab = "09"x
call ck s~exec("sh"tab), "show ", "tab completes unambiguous"
call ck s~exec("show run"tab), "show running-config ", "tab completes argument word"
call ckin s~exec("show i"tab), "% Ambiguous completion:", "tab ambiguous named"
call ckin s~exec("show ip i"tab), "interface", "tab completes ip interface"
out = s~exec("show ?")
call ckin out, "running-config", "? at argument lists"
out = s~exec("configure terminal")
out = s~exec("interface ?")
call ckin out, "GigabitEthernet0/1-24", "? interface argument"
out = s~exec("ip default-gateway ?")
call ckin out, "A.B.C.D", "? gateway argument"
call run "interface GigabitEthernet0/1"
out = s~exec("switchport trunk allowed vlan ?")
call ckin out, "add", "? trunk allowed options"
call ckin out, "plain list replaces", "? trunk trap named"
call run "end"
/* do outside config refused */
call ckin s~exec("do show version"), "% do is only valid in configuration mode", -
  "do in exec refused named"
/* startup vs running divergence */
call run "configure terminal"; call run "hostname UNSAVED"; call run "end"
call ckin s~exec("show startup-config"), "hostname CORE9", "startup unchanged unsaved"
call ckin s~exec("show running-config | include hostname"), "hostname UNSAVED", -
  "running diverged"

say "TESTS" total "FAILS" fails
if fails > 0 then exit 1
say "ALL PASS"
exit 0
run: procedure expose s
  parse arg line
  out = s~exec(line)
  if out~left(1) = "%" then say "UNEXPECTED" line "->" out
  return
ck: procedure expose fails total
  parse arg got, want, name
  total = total + 1
  if got \== want then do; fails = fails + 1; say "FAIL" name "got ["got"] want ["want"]"; end
  else say "PASS" name
  return
ckin: procedure expose fails total
  parse arg got, needle, name
  total = total + 1
  if got~pos(needle) = 0 then do; fails = fails + 1; say "FAIL" name "missing ["needle"] in ["got"]"; end
  else say "PASS" name
  return
::requires "CiscoSwitch.cls"
