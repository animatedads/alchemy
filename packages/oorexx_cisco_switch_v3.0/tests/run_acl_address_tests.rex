/* run_acl_address_tests.rex - v3.0 Claude REQ-00016211.
   1) extended ACL lines with addresses must not crash (93.907):
      deny tcp any host 10.0.10.10 eq 23 and friends.
   2) no ip access-group NAME in/out and
      no ip access-list extended|standard NAME accepted.
   Architecture: Tom Dyer. Code: Muse. */
fails = 0; total = 0

sw = .CiscoSwitch~new
outs = sw~cli(.array~of("enable","configure terminal", -
  "ip access-list extended EDGE", -
  "deny tcp any host 10.0.10.10 eq 23", -
  "permit tcp host 10.0.10.5 host 10.0.10.10 eq 22", -
  "permit tcp 10.0.10.0 0.0.0.255 host 10.0.10.10 eq 443", -
  "permit udp any 10.0.20.0 0.0.0.255 eq 53", -
  "permit tcp host 10.0.10.5 eq 1024 host 10.0.10.10 established", -
  "10 deny ip host 10.0.10.99 any", -
  "deny ip any any","end"))
joined = outs~makeString("L")
call ck joined~pos("% Invalid"), 0, "extended acl address lines accepted"
call ck sw~acls~hasIndex("EDGE"), 1, "EDGE acl exists"
call ck sw~acls["EDGE"]["rules"]~items, 7, "all seven rules stored"
r = sw~acls["EDGE"]["rules"]
/* find rules by their text; sequence order is the switch's business */
byText = .directory~new
do rule over r; byText[rule["text"]] = rule; end
call ck byText["deny ip host 10.0.10.99 any"]["src"], -
  "host 10.0.10.99", "seq10 src host parsed"
call ck byText["deny ip host 10.0.10.99 any"]["dst"], "any", -
  "seq10 dst any parsed"
t = byText["deny tcp any host 10.0.10.10 eq 23"]
call ck t["action"], "deny", "telnet deny action"
call ck t["src"], "any", "telnet deny src any"
call ck t["dst"], "host 10.0.10.10", "telnet deny dst host parsed"
call ck t["port"], 23, "telnet deny port 23"
t = byText["permit tcp host 10.0.10.5 host 10.0.10.10 eq 22"]
call ck t["src"], "host 10.0.10.5", "ssh permit src host"
call ck t["dst"], "host 10.0.10.10", "ssh permit dst host"
call ck t["port"], 22, "ssh permit port 22"
t = byText["permit tcp 10.0.10.0 0.0.0.255 host 10.0.10.10 eq 443"]
call ck t["src"], "10.0.10.0 0.0.0.255", "subnet src with wildcard"
call ck t["port"], 443, "https port after host dst"
t = byText["permit udp any 10.0.20.0 0.0.0.255 eq 53"]
call ck t["dst"], "10.0.20.0 0.0.0.255", "subnet dst with wildcard"
call ck t["port"], 53, "dns port"
t = byText["permit tcp host 10.0.10.5 eq 1024 host 10.0.10.10 established"]
call ck t["srcPort"], 1024, "src eq port parsed"
call ck t["dst"], "host 10.0.10.10", "dst after src port"
call ck t["established"], 1, "established flag"

/* numbered extended ACL with addresses (same aclRule path) */
outs = sw~cli(.array~of("enable","configure terminal", -
  "access-list 110 deny tcp any host 10.0.10.10 eq 23", -
  "access-list 110 permit ip any any","end"))
call ck outs~makeString("L")~pos("% Invalid"), 0, -
  "numbered extended acl address accepted"
call ck sw~acls[110]["rules"]~items, 2, "numbered rules stored"
call ck sw~acls[110]["rules"][1]["dst"], "host 10.0.10.10", -
  "numbered dst host parsed"

/* evaluation: apply EDGE in on Gi0/1, telnet to host dropped,
   ssh from the permitted host passes the ACL */
sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "ip access-group EDGE in","end"))
call ck sw~ifaceByName("Gi0/1")["aclIn"], "EDGE", "acl applied in"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",1, -
  "tcp","10.0.10.7","10.0.10.10",23)
call ckin d, "DROP acl-in EDGE", "telnet to host dropped by acl"
d = sw~injectFrame("AAAA.AAAA.AAAA","BBBB.BBBB.BBBB","Gi0/1",1, -
  "tcp","10.0.10.5","10.0.10.10",22)
call ck d~pos("DROP acl-in"), 0, "ssh from permitted host passes acl"

/* no ip access-group NAME in/out */
outs = sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "no ip access-group EDGE in","end"))
call ck outs~makeString("L")~pos("% Invalid"), 0, -
  "no ip access-group EDGE in accepted"
call ck sw~ifaceByName("Gi0/1")["aclIn"], "", "aclIn cleared by named no"
sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "ip access-group EDGE out","no ip access-group EDGE out","end"))
call ck sw~ifaceByName("Gi0/1")["aclOut"], "", "aclOut cleared by named no"
/* unnamed form still works */
sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "ip access-group EDGE in","no ip access-group in","end"))
call ck sw~ifaceByName("Gi0/1")["aclIn"], "", "unnamed no still works"
/* wrong name is refused by name, applied acl stays */
sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "ip access-group EDGE in","end"))
outs = sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "no ip access-group OTHER in","end"))
call ckin outs~makeString("L"), "%", "wrong-name no refused named"
call ck sw~ifaceByName("Gi0/1")["aclIn"], "EDGE", -
  "wrong-name no leaves acl applied"
sw~cli(.array~of("enable","configure terminal","interface Gi0/1", -
  "no ip access-group EDGE in","end"))

/* no ip access-list extended|standard NAME */
outs = sw~cli(.array~of("enable","configure terminal", -
  "no ip access-list extended EDGE","end"))
call ck outs~makeString("L")~pos("% Invalid"), 0, -
  "no ip access-list extended EDGE accepted"
call ck sw~acls~hasIndex("EDGE"), 0, "EDGE deleted whole"
sw~cli(.array~of("enable","configure terminal", -
  "ip access-list standard MGMT","permit host 10.0.10.5","exit", -
  "no ip access-list standard MGMT","end"))
call ck sw~acls~hasIndex("MGMT"), 0, "standard acl deleted by named no"
/* deleting a missing acl is refused by name, not silent */
outs = sw~cli(.array~of("enable","configure terminal", -
  "no ip access-list extended NOSUCH","end"))
call ckin outs~makeString("L"), "%", "missing acl delete refused named"
/* kind mismatch refused: extended name via standard form */
sw~cli(.array~of("enable","configure terminal", -
  "ip access-list extended KEEP","permit ip any any","exit", -
  "no ip access-list standard KEEP","end"))
call ck sw~acls~hasIndex("KEEP"), 1, "kind-mismatch delete refused, acl kept"

/* journal replay of the whole session still digests identical */
store = .CiscoStateStore~new
rep = store~replay(sw~journal)
call ck rep[3], sw~stateDigest, "journal replay digest identical"

say "TESTS" total "FAILS" fails
if fails = 0 then say "ALL PASS"
exit fails
ck: procedure expose fails total
  parse arg got, want, name; total = total + 1
  if got = want then say "PASS" name
  else do; fails = fails + 1; say "FAIL" name "got ["got"] want ["want"]"; end
  return
ckin: procedure expose fails total
  parse arg got, want, name; total = total + 1
  if got~pos(want) > 0 then say "PASS" name
  else do; fails = fails + 1; say "FAIL" name "missing ["want"] in ["got~left(300)"]"; end
  return
::requires "NetworkDevices.cls"
