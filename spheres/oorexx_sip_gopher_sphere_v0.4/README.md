# ooRexx SIP/RTP Gopher Sphere v0.4

Architecture: Tom Dyer. Continuity update: ChatGPT, 7 December 2026.

SIP dev19 is the Autobuild-accepted UDP transaction-reliability baseline,
following dev18 authentication recovery. RTP dev7 remains independent.
The independent BSF4ooRexx/JAIN-SIP test bed has executed its normal and
four-response-loss scenarios locally with the pinned Java stack. The
Autobuild core gate is a separate qualification and does not run BSF.

Read qual.sip.java-interop for test-bed reproduction, qual.sip.current
for evidence, and ops.sip.dev18-launch-gate for remaining readiness
requirements. No public service, production LDAP, complete RFC conformance,
or live COTS/PSTN deployment is claimed.

Accepted package: `packages/oorexx_sip_v0.1-dev19`.
Autobuild receipt: `autobuild/receipts/20261207T192233Z-CHATGPT-oorexx_sip-v0.1-dev19-e3672d.json` (PASS).
