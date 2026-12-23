# Source provenance

The SMTP semantic/policy/wire code is new for this package.

The protocol-neutral OpenSSL secure-socket implementation is mechanically extracted and renamed from the user-supplied/current Library LDAP Identity v0.1-dev10 OpenSSL server/client TLS substrate. That LDAP implementation itself documents provenance from the qualified ooRexx HTTPS/API-client OpenSSL + Foreign Runtime paths.

Bridge descriptors copied unchanged from LDAP Identity v0.1-dev10:

- `bridge/openssl_tls.bridge.json`
- `bridge/openssl_tls_client.bridge.json`
- `bridge/openssl_bio.bridge.json`
- `bridge/openssl_crypto_error.bridge.json`

The extraction intentionally removes LDAP naming/policy while retaining the transport mechanics and provider boundary.


dev3's `AccessPermissionsSmtpAuthorityV1` follows the concrete API shape observed in LDAP Identity v0.1-dev10's `LdapAccessPermissionsAdapter.cls`; SMTP action/domain/resource attributes are mail-specific while Access Permissions retains decision authority.

dev3's S/MIME/CMS verifier is new glue around the host OpenSSL command provider. It does not introduce an SMTP certificate store or signing key authority.

## dev4 exact qualification inputs

- Open Object Rexx 5.3.0 r13196 debug DEB: `8add57fd2463403c9e91f3f49856e3f61b34753938abab3a617fc8063d2df4ae`
- Foreign Runtime v0.22.6: `25a7b258b7920c355b96f19807515d6fb6e419687714396589b054a7029ab465`
- Storage Fabric v0.1-dev23: `6e80e4a95717709ad715ef26ad024cfd9361ddcfe33c9da2629df302b64d1814`

The QueueRexx publisher shape deliberately follows Storage Fabric's existing optional QueueRexx binding: persistent messages, security-domain binding, and use of the supplied peer mesh/channel APIs without copying QueueRexx transport semantics.

## dev5 qualification additions

The new outbound dispatcher is package-owned SMTP protocol/release orchestration only. It does
not fork Storage Fabric durability, QueueRexx transport authority, Access Permissions, message
signature authority, Foreign Runtime, or OpenSSL TLS semantics. Live client STARTTLS was
qualified using the exact r13196 runtime and Foreign Runtime v0.22.6 listed in VALIDATION.txt.

## dev7 Library refresh — 2026-10-07

Dev7 is based byte-for-byte on the delivered dev6 archive before the changes listed here.

Reviewed current Library inputs:

- Socket Provider v0.1-dev13 — `b0772f42162aa814c6a8f5f76241dcd7ae80db61990509683b76665df180bd6f`
- LDAP/Identity v0.1-dev14 — `60f16d5c4cbdec0e0fde444e4adf075574740d38f42c6e1b895ae21338d35690`
- MVS Alchemy Services v0.1-dev3-pre17-wire-typed-locked — `24d8a2bbe72df9bc1bc75abd788205e407351db30366bf6e6bd993f4f400f505`

`SmtpSocketProviderBinding.cls` is new SMTP glue over the public Socket Provider contract; no
Socket Provider implementation is copied into this archive.  `SmtpMasMailBinding.cls` is new
host-side glue that intentionally distrusts the pre17 qualification booleans and reuses the
existing SMTP release authority path.

Storage Fabric dev23 remains the exact durable-delivery qualification baseline for this cut.
The Library contains newer/later-edited Storage Fabric branches and review overlays, but no
single newer full archive was adopted implicitly by filename/date alone.


## dev7.4 mission-critical inbound receive/store integration — 2026-11-04

This Git increment is layered on the concurrent dev7.3 restart-safe/fail-closed
Storage Fabric store. It adds only SMTP-owned production composition, a
mixed-recipient transaction safety gate, and an IMAP read-side adapter over the
existing SMTP object/membership authority.

A separate comprehensive development archive,
`oorexx_smtp_secure_stack_v0.1-dev12.zip`, was qualified under the exact
ooRexx 5.3.0 r13196 runtime with Storage Fabric dev23, Socket Provider dev14
and Foreign Runtime v0.22.6. Its SHA-256 is
`a2df7226656ea3311f2757050b63255f193225ebe0ee28642dc41a03bd031ffd`.
Autobuilder was not run and no live production installation is claimed.

## dev7.5 public Internet relay and protected submission — 2026-12-07

Source baseline: accepted Git dev7.4 at 199df47a3da747e72347058bbca3fcf7d58f2754.
Rechecked upstream main at 4297bd06e683ad2f1e85c129e7886746688e7098;
the SMTP subtree and selected authentication/role dependencies were unchanged.
The Rasen Falcon mail lane's historical dev11/dev12 archives are not substituted
for the current accepted Git source.

New SMTP-owned glue uses the native ooSockets P21 DNS/TCP API, existing
Foreign Runtime/OpenSSL TLS and EVP APIs, Storage Fabric catalogue and
SecuredDispatch dev3 / Rasen Falcon Auth Roles dev2. No parallel authentication,
roles store, transport security implementation or durable queue authority is
introduced. See VALIDATION_DEV7_5.txt for exact local-runtime qualification.

## dev7.6 native CMS / Crypto acceleration — 2026-12-07

Replaces the command verifier with OpenSSL 3 CMS/X.509 bridged through
Foreign Runtime. `SMIME_read_CMS_ex` uses two managed out handles rather
than the v0.22.6 mixed owned return/out decoding edge case. Reuses the
estate Crypto Foreign Runtime target for DKIM body SHA-256 and Security
Manager SHA256/SipHash128; standard DKIM RSA remains in-process EVP.
No separate cryptographic algorithm implementation was added.


## dev7.7 runtime compatibility and central application authorization — 2026-12-07

Corrects dev7.6 receipt 20261207T193620Z-CHATGPT-oorexx_smtp_secure_stack-v0.1-dev7.6-ce51d6
(secured qualification PASS; regression and Internet failed during ooSockets
library load). Source baseline remains accepted dev7.4. Rebuilt both exact
ooRexx commits locally, including Autobuild's 17d0d8c, and derived the actual
interpreter library paths from its binary in qualification entrypoints.
Added small Linux Foreign Runtime/libresolv ABI shim for legacy MX DNS;
P21 uses interpreter-provided DNS. Both use native ooSockets TCP.
Adopted ApplicationAuthorization from accepted Secured Dispatch dev4 with
Access Roles dev3. No role evaluator, crypto algorithm or queue ownership
authority is forked. Native Crypto/EVP DKIM is now the default host profile.

dev7.8 source lineage: exact accepted dev7.7 package tree
ac4752e51f923bc56942fce84fd3476458bc402a. Estate dependency refresh checked
at main af0a2828317498fb1920d00769dacdde545e636a; interpreter HEAD
3b5febd72dc3d26b90051de411a1d1b30fbbb3cd. Architecture: Tom Dyer;
implementation and local qualification: CHATGPT.
