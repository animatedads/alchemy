# RPC HTTPS Gateway changelog

## 0.1-dev2 — 2026-12-12

- Fix ooRexx **package-scope class dependency resolution**: the gateway module explicitly `::requires` the real RPC Service Core, JSON-RPC Fabric and HTTPS Server instead of relying on the caller's imports. The prior gateway failed at `.JsonRpcCodec~new` on ooRexx 5.3.0 r13938.
- Preserve the existing inbound JSON-RPC 2.0 envelope, registered-object dispatch, transport-originated HTTPS context, and fail-closed authority seam; no new implicit selection or codec library.
- Add 38 executable ooRexx gateway checks (including batch handling, authority exceptions, spoofed headers, stale peer/TLS evidence, frozen registration), plus the existing 27 RPC Core and 36 JSON-RPC regression checks.
- Declare exact dependency package versions, source roots and an r13938+ runtime check for Autobuild.
- Add source-only estate emulator qualification and negative test boundary documents. No installed TLS, LDAP or remote node test is claimed.
