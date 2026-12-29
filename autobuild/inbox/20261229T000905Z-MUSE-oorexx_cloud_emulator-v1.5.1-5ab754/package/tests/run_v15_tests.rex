/* run_v15_tests.rex - return path to own network, REQ-00016447.
   Architecture: Tom Dyer. Second DC in cloud must open connections
   back to on-prem DC or it never gets its copy of the domain. */
bad = 0; total = 0
c = .AwsCloud~new("acct", "eu-west-2", "tom")
x = c~createVpc("prod", "10.0.0.0/16")
x = c~createSubnet("priv", "prod", "10.0.2.0/24", "az-a", "private")
x = c~createSg("dc", "prod")
x = c~createInstance("dc2", "priv", "10.0.2.10", "dc", "az-a", "ec2")
/* no route back: replication blocked, named */
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "no-route"), "no return route blocked"
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-BLOCKED"), "domain blocked named"
/* NAT default route cannot carry private destination back */
x = c~createSubnet("pub", "prod", "10.0.1.0/24", "az-a", "public")
x = c~createIgw("igw", "prod")
x = c~createNat("nat1", "pub")
x = c~createRouteTable("pub-rt", "prod")
x = c~addRoute("pub-rt", "0.0.0.0/0", "igw:igw")
x = c~associateRouteTable("pub", "pub-rt")
x = c~createRouteTable("priv-rt", "prod")
x = c~addRoute("priv-rt", "0.0.0.0/0", "nat:nat1")
x = c~associateRouteTable("priv", "priv-rt")
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "private-destination-via-nat"), "nat cannot carry own network"
call check has(c~openConnection("dc2", "203.0.113.1", "tcp", 443), -
  "ALLOW"), "nat internet still works"
/* stateful return: reply needs no SG ingress rule */
call check has(c~evaluate("203.0.113.1", "10.0.2.10", "tcp", c~ephemeralFor("10.0.2.10","203.0.113.1",443)), -
  "established-return"), "nat stateful return no ingress rule"
/* VPN gateway + connection + specific route (longest prefix wins) */
call check has(c~createVpnConnection("vgw", "192.168.1.0/24"), -
  "no-vpn-gateway"), "connection before gateway refused"
x = c~createVpnGateway("vgw", "")
call check has(c~createVpnConnection("vgw", "192.168.1.0/24"), -
  "vpn-gateway-detached"), "detached gateway refused"
x = c~attachVpnGateway("vgw", "prod")
call check has(c~createVpnConnection("vgw", "192.168.1.0/24"), -
  "tunnel up"), "vpn connection up"
x = c~addRoute("priv-rt", "192.168.1.0/24", "vpn:vgw")
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "via vpn:vgw"), "cloud opens back to own network"
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-OK"), "second DC gets domain copy"
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", c~ephemeralFor("10.0.2.10","192.168.1.10",389)), -
  "established-return"), "replication return stateful"
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", 3389), -
  "sg-ingress-deny"), "new inbound still SG-gated"
/* wrong remote / tunnel down named */
call check has(c~openConnection("dc2", "192.168.9.10", "tcp", 389), -
  "private-destination-via-nat"), "other private net not via vpn"
x = c~injectFault("vpn-tunnel-down", "vgw")
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "vpn-tunnel-down"), "tunnel down named"
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-BLOCKED"), "tunnel down blocks domain"
x = c~clearFault("vpn-tunnel-down", "vgw")
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-OK"), "tunnel restored"
/* SG egress restriction still applies outbound */
x = c~sgDeleteRule("dc", "out", "all", "0.0.0.0/0", "0-65535")
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "sg-egress-deny"), "egress deny still wins"
x = c~sgRule("dc", "out", "allow", "all", "0.0.0.0/0", "0-65535")
/* freeze/thaw replay keeps vpn */
f = c~freeze
c2 = .Cloud~thaw(f, .AwsCloud)
call check has(c2~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-OK"), "thawed vpn replication works"
say total "checks," bad "failed"
if bad > 0 then exit 1
say "ALL PASS"; exit 0
check: procedure expose bad total
  parse arg cond, label
  total = total + 1
  if cond \= 1 then do; bad = bad + 1; say "FAIL" label; end
  return
has: procedure
  parse arg text, needle
  return text~pos(needle) > 0
::requires "Providers.cls"
