# IMAP 0.1-dev15 — qualification, 7 December 2026

Architecture: Tom Dyer. Implementation and evidence: ChatGPT.

- ooRexx 5.3.0 r13196 debug Linux x86_64, supplied release extracted in an
  isolated runtime. Baseline dev14 23/23 core scripts PASS.
- Dev15 core 23/23 scripts PASS, including IDLE/NOOP selected revocation,
  non-expunging UNSELECT, endpoint teardown and bounded literal rejection.
- Estate adapters 8/8 scripts PASS against Git: Socket Provider dev14,
  API Client v0.4.1, Storage Fabric dev21, Logging v0.7, Instrumentation
  Mesh dev8, NoSQLServer v0.92-dev1. Repaired pre-existing missing END in
  NoSQL index; added explicit term-budget incomplete-body regression.
- Authentication: real IdentityDirectory, SecretBrokerSimpleBindAuthenticator,
  RF Auth Roles dev2, Access Roles dev2, Secured Dispatch dev3, actual
  Alchemy Security Manager, Crypto v0.8.5 and Foreign Runtime v0.22.6.
  Test includes positive and negative roles, independent LDAP membership
  and role-binding revocation, mailbox destination denial, identity
  spoofing, account suspension, SASL-IR / continuation / cancellation,
  TLS/privacy refusal, EOF/logout and no credential echo. The provider
  evidence launcher verified 223 accelerated calls, 0 failures/fallback
  (161 SHA-256 and 62 SipHash-2-4-128); startup vectors separately PASS.
- Local TLS client fixtures 4/4 PASS; implicit TLS, STARTTLS, MOVE,
  MOVE fallback. Self-signed disposable local certificate was not packaged.
  This is a client TLS test, not a live secure IMAP server qualification.
- Optional Socket Isolation Telemetry test not rerun (SocketTelemetry.cls
  absent from verified Git estate).
- No live LDAP/IMAPS, persistent per-principal mailbox provider, production
  credentials, multi-node behavior or activation claimed. Method-by-method
  **admission** is protected; provider mutation is still the trusted core
  call and is not an atomic permission + storage transaction.

Raw qualification logs are included. Autobuilder acceptance is separate
and must be evidenced by the receiver's receipt. The integration contract
requires native provider success rather than silently allowing fallback.
