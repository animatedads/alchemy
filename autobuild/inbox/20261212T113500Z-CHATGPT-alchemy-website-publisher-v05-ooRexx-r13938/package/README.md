# Alchemy Website Publisher v0.5-dev1 — ooRexx native

Architecture: Tom Dyer. The split-screen browser editor remains presentation.
The candidate admission, nine-page stage, private HTML preview, and digest
verification now run under **ooRexx 5.3.0 r13938** with Alchemy Crypto v0.8.6.
The independently owned Rasen Falcon website supplies its JSON content and
assets; its builder is not copied. No Python/PHP server or database path is used
by the candidate compiler.

Native commands:

~~~sh
rexx native/publisher_gate.rex validate candidate.json
rexx native/publisher_stage.rex stage-publisher candidate.json /opt/rasenfalcon-site /private/new-stage
rexx native/publisher_preview.rex --mode preview /private/new-stage /opt/rasenfalcon-site /private/new-preview
~~~

Run with the estate ooRexx interpreter and Crypto v0.8.6, setting REPO_ROOT
to the Alchemy repository:
~~~sh
bash tests/run_native.sh
bash tests/run_estate_emulator.sh
~~~

The local r13938 gate passed 18 strict input security checks, exact SHA
verification, nine private noindex preview pages, tamper/overwrite refusal,
forged approval denial, and local grid read-only service contract. The
**real Grid v0.1-dev17 emulator scenario has not been executed locally**,
and is an explicit Autobuild gate for residency/failover/US refusal.

No release approvals, native revision attestations, Connect Selector/LDAP
identity, live HTTPS server or public deployment are granted here.
The pre-existing NoSQLServer v0.90 candidate snapshot adapter is unchanged.
See docs/ESTATE_QUALIFICATION.md.
