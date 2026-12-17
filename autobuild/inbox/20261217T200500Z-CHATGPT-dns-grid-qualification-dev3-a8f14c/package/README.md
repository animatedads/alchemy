# DNS grid qualification dev3

Architecture: Tom Dyer. Fixture, scenario and documentation: ChatGPT.

Qualification-only companion to accepted DNS dev7. Uses the existing grid dev17 SERVICE contract, DNS DnsSnapshot packet engine and exact independent lab.zone/wire_vectors.tsv baseline. No replacement resolver, authority, signer, scheduler, network listener or replication engine. SELECT-FIXTURE selects a precompiled synthetic view and is NOT DNS.REPOINT. Public synthetic records are labelled ANY; the emulator's two-label policy cannot prove UK/EU-only worker placement.

The process scenario kills the live site after request 4 is committed, then kills the current live after request 8 is committed. It requires journal duplicate responses, 12 ordered replies, and zero stale-epoch commits. All packet replies are checked against fixed bytes, including A before/after the fixture switch, AAAA, CNAME, MX, TXT, NODATA, NXDOMAIN and REFUSED. TCP/UDP designate packet-engine flags, NOT actual socket traffic. The grid provides state transfer; the service implements no recovery. Grants name the existing DNS packages. Host run_tests.sh requires both accepted packages and the actual emulator; no skip/fallback.

Local witness: supplied ooRexx 5.3.0 r13938, Debian 13, 12 fixture requests PASS and exact response after state restore at requests 4 and 8. DNS core source blobs match accepted dev7: DnsSnapshot 816fe90e957b8e6173b372d519f134f1dd57a8b8; DnsWire ab20222172e214934a6db8aa3e0f482124ba4769; DnsTypes 5a92308c8a616767e9c921659b72f9b0d41941e7. Existing wire vectors blob ebb991510c899863093c46db85fcee5e6e53ba99. Grid sphere emu.service, emu.witness, emu.residency and emu.run read; dev17 launcher and service examples checked. Full local grid run and estate-wide Body Slam unavailable (repository cannot be cloned locally and native dependency closure is absent). No existing production class modified. Mandatory Autobuild process gate remains unexecuted locally. DNSSEC, source geography, real socket gateway, actual authority/LDAP, Storage Fabric emergency generation, UK/EU-only placement and independent resolver remain separate gates. No production changes.

## dev2 (12 December 2026)

Dev1's Autobuild result was FAIL solely because `EXPECT-NOT UNCERTAIN` matched the successful `UNCERTAIN 0` summary. The actual dev17 process-mode witness on ooRexx r13762 had 12/12 correct replies and states, promoted MI2 at epoch 2 then MI3 at epoch 3, recovered requests r4 and r8 from the journal after 6.2 s and 7.3 s client waits, and reported zero stale-epoch commits. Source: autobuild/results/20261212T103105Z-aed993a057f4-abc661d8/logs/01-dns-resident-packet-engine-grid-process-failover.stdout.txt. These are emulated named-service recovery times, not DNS network outage times.

Dev2 requires the exact positive zero-error summary, both promotions and native crypto provider evidence instead of the false-positive negative substring. It uses the accepted emulator dev18, retaining the original scenario and adding a separate process-mode scenario in which the site is destroyed immediately after the pure fixture switch executes (r3), before it is committed. The surviving service must re-execute the switch and answer all 12 requests correctly; r8 must still be recovered from the journal. The two scenarios are mandatory. No fixture, DNS engine or other production class has been changed. The original 12-request direct witness was rerun with the supplied r13938 interpreter on Debian 13 and Git-blob-matching DNS core classes. Grid dev18 and Autobuild submit-git sphere articles consulted. Complete estate checkout and Body Slam remain unavailable in this sandbox; no class blast result claimed. Dev18 runtime qualification is the Autobuild gate, not a local simulation. Native listeners, DNSSEC, source propagation, residency authority and LDAP remain separate gates.

Autobuild result: 20261212T140247Z-bd56e5617a6b-8c12a79a PASS on
ooRexx 5.3.0. The job completed both mandatory process-mode scenarios and
published packages/oorexx_dns_grid_qualification_v0.1-dev2. The complete
stdout/stderr and result.json are under
autobuild/results/20261212T140247Z-bd56e5617a6b-8c12a79a/.

## dev3 (17 December 2026)

The test runner now invokes the accepted DNS dev7 default suite, with socket
and DNSSEC suites explicitly disabled, before the direct fixture probe and
both grid process scenarios. This makes the same Autobuild run exercise the
packet engine, geo table, generation/repoint path, and UDP response guard
alongside process recovery. It does not turn the service fixture into a
network listener or validate live LDAP, DNSSEC provider, sovereign placement,
or Storage Fabric emergency files. The dev3 result is pending submission.
