/* test_network.rex - controllers on the virtual switch: DNS, logon, LDAP,
   replication, and each of them broken.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026. */
t = .AdTest~new("network")
s = .TwoSites~new; lab = s~lab
dc1 = lab~controllers["DC1"]; dc2 = lab~controllers["DC2"]; base = "DC=corp,DC=example"
t~is(lab~replicate~items, 0, "DC2 replicates through the router")
t~is(dc2~domain~idBySam("Administrator"), dc1~domain~idBySam("Administrator"), "both have the same Administrator")
t~is(s~pc1~net~lookup("dc2.corp.example")[1], "10.0.20.21", "DNS A record")
t~is(s~pc1~net~lookup("_ldap._tcp.BRANCH._sites.dc._msdcs.corp.example", "SRV")[1], "0 100 389 dc2.corp.example", "DNS SRV record of a site")
t~is(s~pc1~net~lookup("nobody.corp.example"), "NXDOMAIN", "DNS says no")
r = s~pc1~join("corp.example", "Administrator", "wrong"); t~is(r~code, "52e", "join with a bad password")
r = s~pc1~join("corp.example", "Administrator", "Lab-Admin-1"); t~is(r~code, "OK", "PC1 joins" r~text)
t~is(s~pc1~trusted, "OK", "PC1 is trusted")
t~is(s~pc1~controller, "DC1 10.0.10.11", "it found the controller of its own site")
r = s~pc2~join("corp.example", "CORP\Administrator", "Lab-Admin-1"); t~is(r~code, "OK", "PC2 joins" r~text)
t~is(s~pc2~controller, "DC2 10.0.20.21", "through its own controller")
t~is(lab~replicate~items, 0, "replication")
t~is(dc1~domain~idBySam("PC2$") <> "", 1, "DC1 has heard of PC2")
/* LDAP by the estate's own client and server, over the switch */
l = s~pc1~directory(389); t~is(l~isA(.LdapWireClient), 1, "LDAP bound on 389")
r = l~search(base, "SUB", "(&(objectCategory=x)(cn=y))"); t~is(r~ok, 1, "a filter that finds nothing"); t~is(r~value~items, 0, "nothing")
r = l~search(base, "SUB", "(objectClass=computer)", .array~of("sAMAccountName", "userAccountControl"))
t~is(r~value~items, 4, "four computers"); 
r = l~search(base, "SUB", "(userAccountControl:1.2.840.113556.1.4.803:=8192)"); t~is(r~value~items, 2, "bit filter finds the two controllers")
r = l~search("OU=Nowhere," || base); t~is(r~code, "LDAP_RESULT_32", "no such base")
a = .LdapAttributeSet~new; a~add("objectClass", "user"); a~put("sAMAccountName", "sam1"); a~put("unicodePwd", "Winter-2026x"); a~put("userAccountControl", 512)
r = l~add(.LdapEntry~new("CN=Sam One,CN=Users," || base, a)); t~has(r~detail, "SEALED", "no password over plain 389")
l~unbind
l = s~pc1~directory; r = l~add(.LdapEntry~new("CN=Sam One,CN=Users," || base, a)); t~is(r~ok, 1, "user made on 9389" r~detail)
g = .LdapAttributeSet~new; g~add("objectClass", "group"); r = l~add(.LdapEntry~new("CN=Inner,CN=Users," || base, g))
r = l~add(.LdapEntry~new("CN=Outer,CN=Users," || base, g)); t~is(r~ok, 1, "group made")
r = l~modify("CN=Inner,CN=Users," || base, .array~of(.LdapModification~new("ADD", "member", .array~of("CN=Sam One,CN=Users," || base)))); t~is(r~ok, 1, "member" r~detail)
r = l~modify("CN=Outer,CN=Users," || base, .array~of(.LdapModification~new("ADD", "member", .array~of("CN=Inner,CN=Users," || base)))); t~is(r~ok, 1, "nested" r~detail)
r = l~search(base, "SUB", "(memberOf=CN=Outer,CN=Users," || base || ")"); t~is(r~value~items, 1, "memberOf is direct only")
r = l~search(base, "SUB", "(memberOf:1.2.840.113556.1.4.1941:=CN=Outer,CN=Users," || base || ")"); t~is(r~value~items, 2, "the chain rule finds both")
r = l~search(base, "SUB", "(member:1.2.840.113556.1.4.1941:=CN=Sam One,CN=Users," || base || ")"); t~is(r~value~items, 2, "and works downwards")
l~unbind
r = s~pc1~logon("sam1", "Winter-2026x"); t~is(r~code, "OK", "sam1 logs on at DC1")
l = s~pc1~directory; r = l~delete("CN=Inner,CN=Users," || base); t~is(r~code, "LDAP_RESULT_50", "an ordinary user may not delete"); l~unbind
/* the PDC emulator knows a password first */
lab~replicate
s~pc1~logon("Administrator", "Lab-Admin-1")
l = s~pc1~directory; r = l~modify("CN=Sam One,CN=Users," || base, .array~of(.LdapModification~new("REPLACE", "unicodePwd", .array~of("Spring-2027x")))); l~unbind
r = s~pc2~logon("sam1", "Spring-2027x"); t~is(r~code, "OK", "DC2 asks the PDC about a password it does not know yet")
/* cut the line between the sites */
s~cut("br-router")
l = s~pc1~directory; r = l~modify("CN=Sam One,CN=Users," || base, .array~of(.LdapModification~new("REPLACE", "userAccountControl", .array~of(514)))); t~is(r~ok, 1, "sam1 disabled at head office"); l~unbind
t~is(s~pc1~logon("sam1", "Spring-2027x")~code, "533", "head office refuses him")
t~is(lab~replicate~items, 2, "both directions of replication fail"); t~is(dc2~links["DC1"]["result"], 1722, "with 1722")
t~is(s~pc2~logon("sam1", "Winter-2026x")~code, "OK", "the branch still lets him in, with the old password")
s~mend("br-router"); t~is(lab~replicate~items, 0, "the line is back")
t~is(s~pc2~logon("sam1", "Spring-2027x")~code, "533", "now the branch refuses him too")
/* a firewall that opens LDAP and forgets the rest */
s~cut("dc2"); s~router~addAcl("Gi0/1", "in", "deny", "tcp", "any", "10.0.10.11", 9389)
t~is(s~pc2~logon("Administrator", "Lab-Admin-1")~code, "CACHED", "its only DNS server was that controller: it cannot find the other one")
s~pc2~net~dnsServer = "10.0.20.21 10.0.10.11"
r = s~pc2~logon("Administrator", "Lab-Admin-1"); t~is(r~code, "OK", "with a second DNS server the branch can log on")
t~is(s~pc2~controller, "DC1 10.0.10.11", "at head office, after its own controller did not answer")
t~is(s~pc2~directory(9389), "NO-DC", "but AD PowerShell's port is closed")
l = s~pc2~directory(389); t~is(l~isA(.LdapWireClient), 1, "while plain LDAP works"); l~unbind
/* nobody answers at all */
s~cut("br-router"); t~is(s~pc2~logon("Administrator", "Lab-Admin-1")~code, "CACHED", "stored credentials")
t~is(s~pc2~directory, "NO-TICKET", "but no ticket"); t~is(s~pc2~logon("neverseen", "x")~code, "NO-DC", "nobody new can log on")
s~mend("br-router"); s~mend("dc2")
/* clocks */
s~pc1~skew = 400; t~is(s~pc1~logon("Administrator", "Lab-Admin-1")~code, "SKEW", "400 seconds is too much"); s~pc1~skew = 200
t~is(s~pc1~logon("Administrator", "Lab-Admin-1")~code, "OK", "200 is not")
s~pc1~skew = 0; s~pc1~logon("Administrator", "Lab-Admin-1"); lab~clock~advance(36001); t~is(s~pc1~directory, "TICKET-EXPIRED", "a ticket lasts ten hours")
s~pc1~logon("Administrator", "Lab-Admin-1")
/* the computer account goes */
l = s~pc1~directory; r = l~delete("CN=PC2,CN=Computers," || base); t~is(r~ok, 1, "PC2's account deleted" r~detail); l~unbind; lab~replicate
t~is(s~pc2~logon("Administrator", "Lab-Admin-1")~code, "TRUST", "PC2 has lost its trust")
/* somebody restores a snapshot of one controller */
held = lab~freeze
l = s~pc1~directory; do i = 1 to 3; l~add(.LdapEntry~new("CN=New" || i || ",CN=Users," || base, g)); end; l~unbind; lab~replicate
lab~thawOne("DC1", held); lab~replicate; t~is(dc2~links["DC1"]["result"], 8456, "USN rollback is seen")
t~is(dc1~quarantined, 1, "the restored controller is quarantined")
t~is(dc2~domain~idBySam("New1") <> "" & dc1~domain~idBySam("New1") = "", 1, "and the two copies differ")
lab~thaw(held); t~is(lab~replicate~items, 0, "the whole lab rewound: all is well again")
/* account numbers run out */
dc2~domain~ridNext = dc2~domain~ridEnd + 1; s~cut("hq-router")
s~pc2~machineKey = ""; s~pc2~logon("Administrator", "Lab-Admin-1"); l = s~pc2~directory; r = l~add(.LdapEntry~new("CN=Late,CN=Users," || base, g))
t~has(r~detail, "RID_POOL", "no new accounts without the RID master"); l~unbind
s~mend("hq-router"); l = s~pc2~directory; r = l~add(.LdapEntry~new("CN=Late,CN=Users," || base, g)); t~is(r~ok, 1, "a block comes when the line is back" r~detail); l~unbind
/* the service, not the machine */
dc2~stop; t~is(s~pc2~net~open("10.0.20.21", 389), "REFUSED", "a stopped service refuses"); dc2~start
dc2~varyOff; t~is(s~pc2~net~open("10.0.20.21", 389), "NO-ROUTE", "a machine that is switched off does not even answer ARP"); dc2~varyOn
t~is(s~pc2~net~open("10.0.20.21", 389)~isA(.AdStream), 1, "switched on again")
t~is(dc2~~varyOff~receiveFrame(.directory~of(.array~of("proto", "udp"), .array~of("dstPort", 53))), "DROP endpoint-varied-off DC2", "nor DNS"); dc2~varyOn
/* the queue of received frames is emptied now and then; who waits for an answer must still find it */
lost = 0; do 450; x = dc2~net~open(dc1~ipAddress, 389); if x~isA(.String) then lost += 1; else x~close; end; t~is(lost, 0, "450 calls from one controller to the other, none is lost")
lost = 0; do 450; if dc2~net~askDns(dc1~ipAddress, "0101"x || "01000001000000000000"x || .DnsWire~encodeName("dc1.corp.example.") || "00010001"x) == .nil then lost += 1; end; t~is(lost, 0, "nor one of 450 questions to DNS")
/* rewind */
marks = dc1~domain~digest dc2~domain~digest; held = lab~freeze
l = s~pc1~directory; l~delete("CN=Sam One,CN=Users," || base); l~unbind; lab~replicate
lab~thaw(held); t~is(dc1~domain~digest dc2~domain~digest, marks, "the whole lab rewinds exactly")
lab~close
exit t~finish
::requires "TwoSites.cls"
::requires "AdTest.cls"
