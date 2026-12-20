# SIP dev23 source and qualification provenance

Architecture: Tom Dyer. Implementation: ChatGPT.
Source baseline: accepted SIP dev22 on estate Git main at
adf3c6efd438f8e1958741f2da41c5df5b0566fc, tree-verified against the Library
dev22 archive. RTP remains v0.1-dev8; Foreign Runtime remains v0.22.6;
Runtime Reference remains v0.4. Current estate Crypto is v0.8.6, so dev23
updates the old dev22 manifest and qualification search paths from 0.8.5.

The supplied ooRexx 5.3.0 r13938 Debian package was extracted without installing
system-wide. SIP native C++ compiled with g++ against its headers. The focused
crypto acceleration probe passed for native, foreign and crypto modes. Each mode
checked MD5, SHA-256, SHA-512/256, binary SHA-256, constant-time equality,
secure-token generation and Ed25519 known-answer signing and verification for
the accelerated modes. Exact timings and limits are recorded in qualification/DEV23.txt.

Not claimed: complete SIP Autobuild gate, BSF4ooRexx/JAIN-SIP matrix, live LDAP
provisioning, SIP/TLS or SRTP, or SIP service execution on a multi-instance Grid
emulator. Grid dev62 part B separately failed its qgraph2 stream.scn check
(rc 213) under AlchemyTest's r13762 runtime; that result does not qualify SIP.
