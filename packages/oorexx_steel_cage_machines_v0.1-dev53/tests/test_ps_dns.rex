/* test_ps_dns.rex -- Resolve-DnsName and record types (finding of lane virtual-ad, REQ-00017127).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. Needs oorexx_cisco_switch v3.6.2 (code: Muse).
 * The card of the switch asks DNS for an address only. Before v0.1-dev21, "Resolve-DnsName NAME -Type SRV" asked for an address
 * and said "DNS name does not exist" of a name that exists. Now: without a resolver it says that the type is not modelled;
 * with machine~resolver (an object with lookup(name, type), as a virtual Active Directory has) it asks with the type.
 * The table of SRV records is from general knowledge of Windows; not compared with a run.
 */
nl = "0a"x; passed = 0; failed = 0
net = .Network~new("ROOM"); sw = .CiscoSwitch~new
sw~cli(.array~of("enable", "configure terminal", "vlan 10", "exit", "interface range GigabitEthernet0/1-2", "switchport access vlan 10", "exit", "end"))
ha = .VirtualWindowsServer~new("HQPC", "0200.5749.0001", "", 10); ha~setStatic("10.0.10.30", "255.255.255.0", "10.0.10.1", "")
net~add(sw); net~add(ha); net~link(ha~port, sw~port(1), .NetworkConnector~fibre)
room = .MachineRoom~new; a = room~windows(ha, "Windows 11 with PowerShell 7.4."); .local~m = a
say "without a resolver"
call is 1, T("Resolve-DnsName _ldap._tcp.dc._msdcs.shop.example -Type SRV"), "virtual PowerShell: Resolve-DnsName -Type SRV on a machine without a resolver for record types is not modelled" || nl
call is 2, T("Resolve-DnsName shop.example -Type MX"), "virtual PowerShell: Resolve-DnsName -Type MX on a machine without a resolver for record types is not modelled" || nl
call is "3 an address is asked as before", T("Resolve-DnsName nobody.example"), "Resolve-DnsName: nobody.example : DNS name does not exist" || nl
call is "3b -Type A is the same question", T("Resolve-DnsName nobody.example -Type A"), "Resolve-DnsName: nobody.example : DNS name does not exist" || nl
call is 4, T("Resolve-DnsName shop.example -Server 10.0.10.5"), "virtual PowerShell: Resolve-DnsName -Server is not modelled" || nl
say "with a resolver"
r = .TestResolver~new; a~resolver = r
srv = "_ldap._tcp.dc._msdcs.shop.example"
call is "5 SRV: one table for all records", T("Resolve-DnsName" srv "-Type SRV"), nl || "Name                               Type   TTL   Section    NameTarget                     Priority Weight Port" || nl || "----                               ----   ---   -------    ----------                     -------- ------ ----" || nl || -
  srv " SRV    600   Answer     dc2.shop.example               0        100    389" || nl || srv " SRV    600   Answer     dc1.shop.example               0        100    389" || nl || nl
call is "5b the resolver was asked with the type", r~asked, srv "SRV"
call is "6 the records are objects", T("(Resolve-DnsName" srv "-Type srv).NameTarget"), "dc2.shop.example" || nl || "dc1.shop.example" || nl
call is 7, T("(Resolve-DnsName" srv "-Type SRV | Where-Object NameTarget -like 'dc1*').Port"), "389" || nl
call is "8 an address through the resolver", T("(Resolve-DnsName dc1.shop.example).IPAddress"), "10.0.10.5" || nl
call is 9, T("Resolve-DnsName gone.shop.example"), "Resolve-DnsName: gone.shop.example : DNS name does not exist" || nl
call is "10 no server answers", T("Resolve-DnsName dead.shop.example -Type SRV"), "Resolve-DnsName: dead.shop.example : This operation returned because the timeout period expired" || nl
call is "11 the server fails", T("Resolve-DnsName fail.shop.example -Type SRV"), "Resolve-DnsName: fail.shop.example : DNS server failure" || nl
call is "12 the name is there and has no record of that type", T("Resolve-DnsName dc1.shop.example -Type SRV"), "Resolve-DnsName: dc1.shop.example : DNS record does not exist" || nl
call is "13 a type that is not A or SRV", T("Resolve-DnsName shop.example -Type MX"), "virtual PowerShell: Resolve-DnsName -Type MX is not modelled" || nl
call is "14 with try", T("try { Resolve-DnsName gone.shop.example -ErrorAction Stop } catch { 'no such name' }"), "no such name" || nl
call is "version", .CageMachine~module_version, "0.1-dev53"
say passed "passed," failed "failed"
exit failed > 0
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2)~changeStr("0a"x, "|"); say "   not:" arg(3)~changeStr("0a"x, "|"); return
::class TestResolver
::attribute asked
::method lookup
  use strict arg name, type = "A"
  self~asked = name type
  select
    when name~abbrev("gone.") then return "NXDOMAIN"
    when name~abbrev("dead.") then return "NO-DNS"
    when name~abbrev("fail.") then return "SERVFAIL"
    when type == "SRV", name~abbrev("_ldap.") then return .array~of("0 100 389 dc2.shop.example.", "0 100 389 dc1.shop.example.")
    when type == "A", name == "dc1.shop.example" then return .array~of("10.0.10.5")
    otherwise return .array~new
  end
::routine T
  signal on syntax name said
  r = .local~m~run(arg(1)); return r~out || r~err
  said: return condition("O")~message
::requires "CageMachine.cls"
::requires "NetworkDevices.cls"
