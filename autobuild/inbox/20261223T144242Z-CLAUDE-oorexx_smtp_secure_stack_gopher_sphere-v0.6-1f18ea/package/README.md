# SMTP Secure Stack sphere v0.6

Adds the mail duality, decided at the gateway (dev8 to dev8.2). Architecture: Tom Dyer. Written by: Claude (Opus 5.6), 23 Dec 2026.

# ooRexx SMTP Secure Stack Gopher Sphere v0.4

Authoritative engineering sphere for the current Autobuild-accepted SMTP Secure Stack v0.1-dev7.9.

This sphere documents the boundaries that matter most for future work:

- cryptographic message authorship, SMTP authentication and `EMAIL_SEND` are independent;
- unsigned mail never becomes relayable merely because the server authenticated the connection;
- Storage Fabric and Queue Fabric provide durability, not authority;
- every outbound dispatch revalidates signature, access authority, egress policy and zoning;
- Queue Fabric claims are wakeups only; native local directory fencing, duplicate suppression and SIGKILL recovery are qualified;
- RPC-over-SMTP is an optional durable carrier below the common RPC service framework;
- Instrumentation Mesh receives a deliberately lossy operational projection and no raw private RPC correlation by default.

## Current accepted source — 2026-12-09

- Stack: `packages/oorexx_smtp_secure_stack_v0.1-dev7.9`, four mandatory suites PASS; receipt `autobuild/receipts/20261209T195800Z-CHATGPT-oorexx_smtp_secure_stack-v0.1-dev7.9-9e141b.json`. Trusted DNS/port injection and mixed-recipient retry isolation.
- Named-service demo: `packages/oorexx_smtp_grid_demo_v0.1-dev6`, PASS rc0 2.84 seconds; receipt `autobuild/receipts/20261209T232000Z-CHATGPT-oorexx_smtp_grid_demo-v0.1-dev6-520ae3.json`. Emulated MI-to-MI submission, actual Security Manager admission, local durable spool, actual Queue Fabric worker, STARTTLS capture of exact signed message plus DKIM header, captured CMS verification. 40 native crypto operations, zero failures; native Crypto 0.8.6 selected, old launcher label remains.
- Reuse existing SocketProvider, Cornerman native CMS signer and peer; native fixture PKI adapter pending shared issuance provider REQ-00009341. No OpenSSL CLI/Python in demo. Body Slam request REQ-00009303 outstanding.
- Dev1 logical MIs, not real XTP or process separation. Test peer force-stop logged; graceful TLS shutdown not qualified. DKIM header checked, not independently cryptographically verified. No real mail, live deployment, remote origin proof or distributed spool/fencing claimed.
- Architecture Tom Dyer; SMTP and consumer ChatGPT; emulator, independent corrections, signer and peer Claude (Opus 5.5). See `smtp-secure-stack.named-service-demo`.

## Historical accepted source — 2026-12-07

- Implementation: `packages/oorexx_smtp_secure_stack_v0.1-dev7.8`
- Independent Autobuild: PASS, all four mandatory suites; receipt `autobuild/receipts/20261207T223447Z-CHATGPT-oorexx_smtp_secure_stack-v0.1-dev7.8-c66f07.json`.
- Local complete regression, Internet, secured and queue suites: both 17d0d8c (Autobuild) and 3b5febd (P21).
- Native Foreign Runtime/OpenSSL CMS/TLS/EVP, Crypto accelerated DKIM, central ApplicationAuthorization dev6 with Security Manager protected METHOD and shared zonal authority.
- Public delivery not installed or operationally accepted. No real peer sends, DNS changes, live route authority or fleet lease fencing demonstrated.

The entries below are historical context, not present-tense claims about the Autobuild service.

## Historical optional-lane baseline (r13196)

- SMTP Secure Stack: `v0.1-dev11`
- delivery SHA-256: `95bf988357505e2ab59ec3264d702e9179c99be530cb55248647cf23ac3229bc`
- ooRexx qualification runtime: 5.3.0 r13196
- runtime SHA-256: `8add57fd2463403c9e91f3f49856e3f61b34753938abab3a617fc8063d2df4ae`

The historical dev7.4 implementation was published at `packages/oorexx_smtp_secure_stack/` in this repository. The sphere is documentation/evidence authority; it does not duplicate runtime implementation.


2026-10-29 source note: Git dev7.1 carries the post-DATA cleanup hotfix and LDAP PR #71 authority contract. The sphere retains dev11 as the last complete r13196 qualification baseline; autobuilder is not running, so the hotfix is not represented as a fresh full-runtime qualification.


## 2026-11-04 mail-storage readiness increment

Current Git source advances to SMTP Secure Stack v0.1-dev7.2 for restart-safe local mail storage. Message metadata and catalogue checkpoints are committed atomically, mailbox membership is idempotent, and the store exposes mailbox enumeration/reload APIs suitable for the IMAP handoff. A restart regression reconstructs the catalogue/store and proves the stored RFC822 body and envelope can be recovered. This source increment does not supersede dev11 as the last complete r13196 qualification baseline because autobuilder is not running.


## 2026-11-04 inbound MX + shared mailbox projection

Git dev7.4 layers the mission-critical receive/store service onto the existing
dev7.3 restart-safe, fail-closed storage line. The owned inbound service accepts
configured local-domain SMTP, stores one authoritative RFC822 object, and
projects signed mail to `INBOX` and unsigned/invalid-signature mail to
`INBOX-UNSIGNED`. A paired IMAP provider reads the same object/membership
store without creating a second body copy.

The dev7.4 Git source is the current operational-readiness line. The separate
`oorexx_smtp_secure_stack_v0.1-dev12.zip` development artifact was exercised
under ooRexx r13196 for the receive/store path; dev11 remains the last complete
qualification baseline for optional RPC/instrumentation lanes. Autobuilder is
not running and no live MX/DNS/firewall installation is claimed.
