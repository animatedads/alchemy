# IMAP 0.1-dev16 qualification — 7 December 2026

Architecture: Tom Dyer; implementation and qualification: ChatGPT.
Starting estate origin/main 79209dc557ad172039f7e3370e36f2ba11daac56.
Runtime: supplied Linux x86-64 ooRexx 5.3.0 r13196 debug build.

- Core: 23 scripts; estate: 8 scripts; separate local client TLS: 4 cases.
- ApplicationAuthorization dev4 (not direct SessionDispatcher use):
  actual LDAP/SecretBroker, RF Auth Roles, Access Roles, Alchemy Security
  Manager, resource surface, Access Control and PermissionAuthority. Live
  mutation group loss, compiled role loss, read group loss, account suspension,
  identity spoof, cross-mailbox denial, TLS-only login and SASL, disconnect.
- Mandatory native startup: 10 completed provider operations across SHA256,
  SHA512, HMAC-SHA512, SipHash-128, Ed25519 (keypair, sign, valid/tampered verify),
  RSA (raw arithmetic sign/verify, not an approved signature scheme).
- Final authentication regression: 276 native completions (206 SHA256, 70
  SipHash128), zero failed/fallback. Native outage regression: four isolated
  fail-closed guard scenarios (absent/unrestricted, missing, consumer-rejected
  result, substituted broker) and actual connected session closes on missing
  token hashing; new credentials denied. Three expected failed broker attempts
  and zero reference fallback.
- Native test fixture 30 timed protected STATUS commands after 3 warm-ups:
  40.046 ms/request. Previous dev15 reference-only fixture, same workload,
  same debug runtime and dev4 dispatcher: 7618.402 ms/request (190x ratio).
  This compares old and new service paths, not a controlled identical code
  microbenchmark. Both are local synthetic fixture runs; some independent
  tests shared the host. No production SLO is inferred.
- Identical 259-byte input, ten timed operations each:
  SHA256 0.336 ms native versus 340.316 ms reference; SipHash128 0.473 ms native
  versus 50.011 ms reference. Both produce identical outputs. Native Ed25519
  sign 0.979 ms; verify 0.673 ms. No reference Ed25519 timing claimed. Reproduce
  with tests/benchmark_crypto.rex native 10 and reference 10 in separate
  processes; tests/with_crypto_provider.rex tests/test_rasenfalcon_auth.rex
  benchmark measures the native protected request.
- TLS client tests use verified local disposable certificate, native
  Foreign Runtime/OpenSSL API Client. No cert/key or live credential packaged.
  Production TLS listener, persistent per-principal provider, distributed
  authority/storage fencing and external IMAP interop are still gates.
- Optional socket isolation telemetry remains unavailable in checked estate.
  Core Preferred Packager qualification is independent of full RF profile.
  Autobuilder integration.json requires core, native auth, native failure suite,
  and estate adapters. Receiver acceptance must be evidenced separately.

## Final repin after newly accepted estate publication

Origin/main 22eb6b39a17b9120bd2315f841438312e993978a added Secured Dispatch
dev5 during this work. Final package pins dev5, Access Roles dev3, and the
exact StorageZoning.cls dependency from accepted Memory Fabric XTP candidate7
(SHA-256 9a8aeae2be69ad8ec617edecc2b023dc838ce71ff296692f8d735d2a129e1e16).
The prior measurements/counts above document the intermediate dev4 build.

Final dev5 zonal bootstrap is mandatory; no legacyUnzoned configuration accepted.
The representative test fixture has its own disposable attested local routes
and exact digest-bound object policy, *not* evidence of a real deployment.
Foreign footprint, missing data evidence and mismatching digest deny the
protected mailbox request; restored evidence permits it. The core and TLS
runs above are unchanged; the estate adapter test was re-run on final pins
(8/8 PASS). Authentication and outage were re-run:
340 completed native calls (266 SHA256, 74 SipHash128), zero failed/fallback.
Four isolated failure tests PASS; real SHA256 outage closes the connection
and denies fresh login (3 expected failed broker attempts).
Final zonal benchmark 30 requests / 3 warm-ups: 49.073 ms/request,
670 total native completions across the entire test with 0 failures.
This is about 155x faster than the older reference-only fixture even with
the additional zonal proof chain. Native sign/hash primitive benchmarks
remain on the same Crypto and Foreign Runtime versions.

## Autobuilder publication repair
Independent estate run 20261207T195458Z-f534656809b5-4a44f136 passed all four test suites, total test + publication wall time 7.29 s. Publication alone failed because packages/oorexx_imap is occupied by the historical dev13 package. This resubmission changes only the versioned destination, this documentary note and manifests; no source/test bytes changed.
