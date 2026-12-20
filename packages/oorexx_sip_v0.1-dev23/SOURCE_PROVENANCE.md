# Source provenance — ooRexx SIP v0.1-dev13

## dev10 shared socket inputs

- `oorexx_socket_provider_v0.1-dev8.zip` from Library was the authority baseline
  for `SocketProvider`, `SocketSelector`, `SocketAddress` and provider ownership.
- `oorexx_xtp_v0.1-dev13.zip` was reviewed for the current XTP shared socket
  contract and multipath/provider boundary.
- `oorexx_norm_v0.1-dev1.zip` was reviewed for the first-class NORM family and
  the rule that protocol/session mechanics remain below the provider binding.
- `oorexx_rtp_v0.1-dev1.zip` and `oorexx_sip_v0.1-dev9.zip` are the direct source
  baselines for this increment.

# Source provenance — ooRexx SIP v0.1-dev9

* ooRexx target/runtime: user-supplied `oorexx-5.3.0-13196.ubuntu1604debug.x86_64` package.
* SIP signalling: `rxsock` from that exact ooRexx package.
* Digest/OpenSSL conventions: Library Crypto v0.8.3; SIP links libcrypto for digest/random primitives.
* Native ABI/loading conventions: Library Foreign Runtime v0.22.6.
* Audio integration direction: current Library Audio V9 work; application-facing audio remains normalized frames rather than device ownership inside SIP.
* Logging: shared ooRexx Logging Framework v0.7 through the existing `recordEvent(Directory)` adapter boundary.
* Review gate: Library `oorexx_standards_enforcer.py`.

## dev9 shared transport inputs

The refactor was explicitly aligned to the Library transport work current on
2026-10-07:

* `oorexx_socket_provider_v0.1-dev2.zip`
  SHA-256 `a93f77ba001840e5fda32e4a71637975239b42b2f0b16faa406c166a7d64c7a7`
* `oorexx_xtp_v0.1-dev7.zip`
  SHA-256 `2d27f3f930a48f4072b4490821fa679f97a0a6e9a2364669057e510a879fedd4`

Those packages establish the shared selector/endpoint/capability direction and
the rule that application code does not own carrier-specific APIs.

RTP is now an external/shared dependency: `oorexx_rtp_v0.1-dev1`. SIP performs
SDP negotiation and supplies the chosen address/port/payload parameters to the
RTP objects. No third-party SIP or RTP stack source is vendored.

## Instrumentation Mesh dev3 integration

Reviewed `oorexx_instrumentation_mesh_v0.1-dev3` from Library on 2026-10-08.
The package establishes a separate bounded operational plane (health, counters,
gauges, progress, publication/history/query) while existing logging remains the
forensic event stream. SIP dev12 consumes that contract through a read-side
adapter and creates no second telemetry socket or service transport.


## dev17 LDAP Identity integration provenance

- `oorexx_ldap_identity_v0.1-dev22.zip` was read from Library for the current `IdentityDirectory`, `DirectoryCredential`, `LdapAuthenticator` and `SecretBrokerSimpleBindAuthenticator` contracts. SIP does not edit or embed LDAP Identity.
- Current estate Socket Provider authority is v0.1-dev16 (SHA-256 `fe2fa086bd4f1e072b8d455e6adb4475482b8db6a35118329f6b3f6e6253c8c2`); the dev17 environment runner now names dev16.
- Current SIP source derives from the sealed dev16 archive and adds only the optional credential-provider seam, LDAP/Secret Broker adapter, tests, docs and dependency reconciliation.
## dev18 recovery, 2026-12-07

Git baseline 9c4aa10363ca456f693aed3a429e752e33155444. The published
sip.cls was truncated at line 999 (40818 bytes). Its retained prefix
matched the Library dev17 archive (SHA-256
3fd4edc6b7fddbbd1aef4490a5168cf8092cb7665d9004f6a57bd4942a0be3a6),
whose complete sip.cls was 46862 bytes and 1147 lines. Restoration and
subsequent security changes were compiled/exercised with ooRexx 5.3.0 r13196
recovered from Library. No external SIP stack substituted.
