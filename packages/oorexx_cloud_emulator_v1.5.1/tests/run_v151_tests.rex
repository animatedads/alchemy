/* run_v151_tests.rex - two wrong verdicts, REQ-00016485.
   Architecture: Tom Dyer.
   1. VPN tunnel down must be down BOTH ways: home traffic must
      not still get in (new or established) while cloud->home is
      dropped.
   2. domainReplication must not say REPLICATION-OK when only the
      nine fixed AD ports are open: after endpoint mapper 135,
      replication moves to a dynamic RPC port (49152-65535), and
      controllers then fail with error 1722. */
bad = 0; total = 0

/* ---- 1. tunnel down both ways ---- */
c = build()
x = c~sgRule("dc", "in", "allow", "tcp", "192.168.1.0/24", "389")
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", 389), -
  "ALLOW"), "tunnel up: home gets in"
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "ALLOW"), "tunnel up: cloud opens back"
eph = c~ephemeralFor("10.0.2.10", "192.168.1.10", 389)
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", eph), -
  "established-return"), "tunnel up: established return in"
x = c~injectFault("vpn-tunnel-down", "vgw")
call check has(c~openConnection("dc2", "192.168.1.10", "tcp", 389), -
  "vpn-tunnel-down"), "tunnel down: cloud cannot reach home"
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", 389), -
  "DROP vpn-tunnel-down"), "tunnel down: home cannot get in (new)"
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", eph), -
  "DROP vpn-tunnel-down"), "tunnel down: established flow cut too"
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-BLOCKED"), "tunnel down: replication blocked"
x = c~clearFault("vpn-tunnel-down", "vgw")
call check has(c~evaluate("192.168.1.10", "10.0.2.10", "tcp", 389), -
  "ALLOW"), "tunnel restored: home gets in again"
/* trusted-network without a VPN is untouched by the tunnel check */
c = build()
x = c~sgRule("dc", "in", "allow", "tcp", "10.9.0.0/24", "389")
x = c~addTrustedNetwork("10.9.0.0/24")
call check has(c~evaluate("10.9.0.10", "10.0.2.10", "tcp", 389), -
  "ALLOW"), "trusted network (no vpn) still gets in"

/* ---- 2. dynamic RPC after 135 ---- */
c = nineOnly()
r = c~domainReplication("dc2", "192.168.1.10")
call check has(r, "rpc-dynamic-blocked"), "nine ports only: dynamic named"
call check has(r, "first-blocked-port 49152"), "nine only: first blocked 49152"
call check has(r, "error-1722"), "nine only: error 1722 named"
call check has(r, "REPLICATION-BLOCKED"), "nine only: not a false OK"
call check \has(r, "REPLICATION-OK"), "nine only: no REPLICATION-OK anywhere"
x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", "49152-65535")
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-OK"), "nine + full dynamic range: OK"
/* partial dynamic range: boundary probe must find the gap start */
c = nineOnly()
x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", "49152-50000")
r = c~domainReplication("dc2", "192.168.1.10")
call check has(r, "first-blocked-port 50001"), "partial range: gap at 50001"
call check has(r, "REPLICATION-BLOCKED"), "partial range: blocked"
/* one-port hole in the middle of the range */
c = nineOnly()
x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", "49152-60000")
x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", "60002-65535")
r = c~domainReplication("dc2", "192.168.1.10")
call check has(r, "first-blocked-port 60001"), "hole in range: 60001 found"
/* restricted/static NTDS RPC port, named by caller */
c = nineOnly()
x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", "50000")
call check has(c~domainReplication("dc2", "192.168.1.10", "50000"), -
  "REPLICATION-OK"), "static rpc port 50000 open: OK"
call check has(c~domainReplication("dc2", "192.168.1.10"), -
  "REPLICATION-BLOCKED"), "static port but default range asked: blocked"
/* legacy dynamic range */
c = nineOnly()
x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", "1024-5000")
call check has(c~domainReplication("dc2", "192.168.1.10", "1024-5000"), -
  "REPLICATION-OK"), "legacy rpc range open: OK"
call check has(c~domainReplication("dc2", "192.168.1.10", "banana"), -
  "bad-rpc-range"), "bad rpc range refused named"

say total "checks," bad "failed"
if bad > 0 then exit 1
say "ALL PASS"; exit 0
build: procedure
  c = .AwsCloud~new("acct", "eu-west-2", "tom")
  x = c~createVpc("prod", "10.0.0.0/16")
  x = c~createSubnet("priv", "prod", "10.0.2.0/24", "az-a", "private")
  x = c~createSg("dc", "prod")
  x = c~createInstance("dc2", "priv", "10.0.2.10", "dc", "az-a", "ec2")
  x = c~createRouteTable("priv-rt", "prod")
  x = c~associateRouteTable("priv", "priv-rt")
  x = c~createVpnGateway("vgw", "prod")
  x = c~createVpnConnection("vgw", "192.168.1.0/24")
  x = c~addRoute("priv-rt", "192.168.1.0/24", "vpn:vgw")
  return c
nineOnly: procedure
  c = build()
  x = c~sgDeleteRule("dc", "out", "all", "0.0.0.0/0", "0-65535")
  do p over "53 88 135 389 445 464 636 3268 3269"~makearray(" ")
    x = c~sgRule("dc", "out", "allow", "tcp", "192.168.1.0/24", p)
  end
  return c
check: procedure expose bad total
  parse arg cond, label
  total = total + 1
  if cond \= 1 then do; bad = bad + 1; say "FAIL" label; end
  return
has: procedure
  parse arg text, needle
  return text~pos(needle) > 0
::requires "Providers.cls"
