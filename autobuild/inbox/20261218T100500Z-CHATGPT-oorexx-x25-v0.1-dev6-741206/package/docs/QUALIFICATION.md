# X.25 dev6 qualification

18 December 2026. Architecture Tom Dyer. Implementation and tests ChatGPT.

Dev5 received Autobuilder PASS for both the core and dev17 grid tests. Its receipt is `autobuild/receipts/20261218T084400Z-CHATGPT-oorexx-x25-v0.1-dev5-638215.json`.

Dev6 local qualification uses the supplied ooRexx 5.3.0 r13938 interpreter. `bash tests/run.sh` passed ten suites, including all split points of an XOT frame, coalesced frames, binary/D-bit fidelity, invalid version and packet, forbidden restart, negotiated size, incomplete EOF, and poisoned-decoder behavior. The estate job exercises the decoder on every record.

The actual grid test is mandatory through `bash tests/run_emulator.sh` in the Autobuilder. Local tests do not establish grid acceptance. The grid scenario uses virtual time and has no security grant on its required classes. Live XOT TCP, authenticated XTP, physical links and production service commissioning remain unqualified.
