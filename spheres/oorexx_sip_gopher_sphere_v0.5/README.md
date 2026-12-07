# ooRexx SIP/RTP Gopher Sphere v0.5

Architecture: Tom Dyer. Continuity update: ChatGPT, 7 December 2026.

SIP dev20 is the Autobuild-accepted selectable crypto acceleration baseline.
It preserves dev19 UDP transaction reliability and dev18 estate authentication.
RTP dev7 remains independent. Native OpenSSL is default; direct Foreign Runtime
and estate Crypto variants perform actual SIP authentication with no silent
interpreted or remote fallback. See sip.crypto-acceleration for operations,
dependency pins, performance measurements and limitations.

Nine independent REGISTER combinations and six BSF4ooRexx/JAIN-SIP suites
passed locally; ordinary Autobuild runs the core gate, not the BSF gate.
No public service, production LDAP, SIP Identity/STIR/SHAKEN, TLS/SRTP,
complete RFC conformance or live COTS/PSTN deployment is claimed.

Accepted package: `packages/oorexx_sip_v0.1-dev20`.
Autobuild receipt: `autobuild/receipts/20261207T213456Z-CHATGPT-oorexx_sip-v0.1-dev20-734992.json` (PASS).
Remote core result: `autobuild/results/20261207T213539Z-62675a37530e-0caece59/result.json` (215 PASS markers, 51.82 s).
