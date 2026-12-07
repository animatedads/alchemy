# Dev19 recovery candidate
Read [the recovery qualification](docs/RECOVERY_2026-12-07.md) before using this package.
This is the current dev18-derived repair candidate, not the production release.
The existing README and QUALIFICATION preserve earlier lineage and are historical.

## dev20 addition (7 December 2026)

See README_SIGNING.md: detached Ed25519 evidence through native Crypto/Foreign Runtime, default native-required; production approval method remains closed pending authenticated attribution and durable atomic persistence.

## dev21 native signing hardening

Per-call foreign provider evidence required for Ed25519 and digest. See README_SIGNING.md.

## dev22 security hardening

In-process OpenSSL signing bypasses the broker's generic fallback chain to prevent private-key egress to TCP/provider fallbacks. Shared Foreign Runtime implementation, native completion evidence and fixed nonsecret provider probe retained. Not a production approval release.
