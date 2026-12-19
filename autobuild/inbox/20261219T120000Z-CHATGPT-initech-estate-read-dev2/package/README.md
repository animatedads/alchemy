# Initech Help Desk estate read consumer v0.1-dev1

Architecture: Tom Dyer. Implementation and local qualification: ChatGPT, 12 December 2026.

This is the initial remote read-side boundary for the two-tier Initech Help Desk. It consumes the accepted NotNotes estate service dev15 logical name NOTNOTES.READ and its existing notnotes.request/1 and notnotes.reply/1 contract. The old local Help Desk remains an isolated demonstration; this package does not promote its fixed demo actor or its direct Business Log/TPS writes to the estate.

The trusted MI host injects the Grid proxy, origin and a unique per-session request namespace. The consumer owns a dedicated receive mailbox, performs one synchronous bounded operation at a time, and does not claim an identity, role, token or credential in a request. The existing provider owns authenticated actor binding, SecurityManager, method permission, persistence and UK residency enforcement. A reply label is a consistency check, not authentication or route proof.

Methods: list(start,count), read(key). Each call resolves the named service through the existing proxy, validates correlation, type/schema, label, payload shape and requested key/page bound, and preserves the provider denial code without exposing its payload. Unavailable, invalid and timed-out replies are distinct; no automatic retry on uncertain delivery. No service endpoint, DNS/IP, connection, cryptographic, authority or business-model implementation is duplicated.

Current NotNotes remote scope is document reads only. Do not infer that saved-report execution, relationship traversal, business logging, session TPS accounting, signing or approval are remotely available. The existing dynamic NotNotes semantic/Intention Service tier remains the intended semantic authority when an authenticated application interface exposes it. No general natural-language interface or integration of this adapter into the legacy dev5 conversation loop is claimed in this increment.

Qualification:
* Local supplied ooRexx 5.3.0 r13938 (10 December 2026): compilation and 15 unit assertions PASS using a bounded fixture proxy. See qualification/r13938-unit.log.
* Native gate: tests/run_estate.sh stages the accepted NotNotes estate service dev15 fixture in a temporary directory, extends its MI client routine, and retains all original process/role/zone gates. It must witness authenticated UK Alice read+page, Bob denied, US no delivery, and the original four-MI process capture marker. It deliberately retains the provider's Grid dev2 Queue Fabric model and exact dependency environment; it is not a claim about Grid dev17, native XTP, live LDAP or failover.
* Native gate has not run locally: this container lacks the complete accepted Git dependency tree. Autobuilder must execute both declared tests before publication. A branch is not a qualification receipt.

Dependencies are the accepted NotNotes service dev15 and its own integration.json source roots; no vendored business data, network fetches, production credentials or deployment changes.

Dev2 loads the consumer class in the independent MI client routine. Dev1 passed the contract test but failed the native process test before Alice completed. Native requalification is required.
