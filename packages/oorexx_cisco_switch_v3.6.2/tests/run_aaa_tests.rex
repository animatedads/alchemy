/* v1.9 AAA/RADIUS overloadable + provider disconnect/duplicate */
sw=.CiscoSwitch~new
call check sw~cli(.array~of("enable","configure terminal","aaa new-model"))~makeString("L")~pos("module not loaded")>0, "core without AAA refused"
aaa=.AaaService~new; sw~registerAaa(aaa)
prov=.RadiusProvider~new("RAD1","0011.aaaa.0001","10.0.0.53","secret1")
prov~addUser("alice","wonder")
conn=.NetworkConnector~new
call check conn~connect(sw~port(1),prov,.NetworkConnector~copper)~pos("Connected")>0, "provider via connector to switch port"
aaa~addServer(prov)
sw~cli(.array~of("end","configure terminal","aaa new-model"))
call check aaa~authenticate("alice","wonder",sw,"secret1")~pos("priv-lvl=15")>0, "radius accept priv-lvl av-pair"
call check aaa~authenticate("alice","wrong",sw,"secret1")~pos("no fallback")>0, "access-reject no fallback"
call check aaa~testAaa("alice","wonder",sw)~pos("accept")>0, "test aaa"
call check aaa~dot1xAuthenticate("0011.bbbb.0001","alice","wonder",sw,"Gi0/2",20)~pos("vlan 20")>0, "802.1x vlan assignment"
call check aaa~providerDisconnectedDuringSession(prov)~pos("accidental disconnect")>0, "accidental disconnect during dot1x named"
call check aaa~showAaa~pos("DEAD")>0, "show aaa servers DEAD"
call check aaa~authenticate("alice","wonder",sw,"secret1")~pos("lockout")>0, "dead server lockout no local fallback"
aaa~setFallbackLocal(.true); aaa~setDeadtime(10); aaa~setTimeout(5)
call check aaa~authenticate("alice","wonder",sw,"secret1")~pos("fallback-local after 15 ticks")>0, "fallback only unreachable deadtime hang"
prov~reconnect
call check aaa~showAaa~pos("ALIVE")>0, "reconnect heals ALIVE"
aaa~setSource("Vlan1","10.0.0.2","10.0.0.1")
call check aaa~authenticate("alice","wonder",sw,"secret1")~pos("nas-mismatch")>0, "source-interface NAS mismatch silent drop"
aaa~setSource("Vlan1","10.0.0.1","10.0.0.1")
dup=.RadiusProvider~new("RAD1","0011.aaaa.0001","10.0.0.53","wrongsecret")
dup~addUser("alice","wonder")
aaa~addServer(dup)
call check aaa~showAaa~pos("duplicate RADIUS provider")>0, "duplicate detection named arp flap"
verdicts=""
do i=1 to 4; verdicts=verdicts aaa~authenticate("alice","wonder",sw,"secret1"); end
call check verdicts~pos("wrong shared secret")>0, "duplicate wrong secret reject race"
call check verdicts~pos("accept")>0, "seeded race sometimes real provider"
call check aaa~tacacsCommand("alice","reload")~pos("not configured")>0, "tacacs contrast named"
aaa~setTacacs(.true)
call check aaa~tacacsCommand("alice","reload")~pos("command denied")>0, "tacacs per-command subset"
say "ALL PASS aaa"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::requires "CiscoSwitch.cls"
::requires "Aaa.cls"
