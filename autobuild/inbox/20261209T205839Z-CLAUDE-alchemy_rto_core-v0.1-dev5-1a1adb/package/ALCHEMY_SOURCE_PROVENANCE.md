# Provenance: alchemy_rto_core v0.1-dev5

Base: `rexxos_rto2_grid_v0.1-dev15.zip` (supplied by Tom Dyer, 24 Nov 2026),
SHA-256 `e94ba156182567752e7e3b86e88b6a0e8a25fb8710648bb373a4c33271226543`.

| file | dev15 SHA-256 | dev4 |
|---|---|---|
| rto2/AlchemyRTO.cls | 34a185ae033085a069cbe6205006198b78a882a1833b1214a9266bdaa43128e9 | changed: checks, digest, seals, wire form |
| rto2/AlchemyClusteredApp.cls | 57bc927f5370cee059b3bcd29a5a6723d77c21b302875fdbe97738ec4fe3f946 | changed: rtoLifecycle records |
| rto2/RTO2CountJob.cls | d4674b1dca247d5a2b9c2e982e79d79a33b28637664347b7c894b498875a662d | unchanged |

dev4 changes: Claude (Opus 5.5).  Tests: Claude (Opus 5.5).

## dev5 (9 Dec 2026)

Base: `packages/alchemy_rto_core_v0.1-dev4` (Autobuild publication 3dda4fa5). `src/` is
byte-identical to dev4. Changed: `tests/send.rex`, `tests/recv.rex`, `tests/run_tests.sh`,
`integration.json`, `README.md`. New: `tests/RtoFastCrypto.cls`, `tests/negative.rex`.
Pins: `oorexx_crypto_v0.8.6`, `runtime_reference_v0.4`, `oorexx_foreign_runtime_v0.22.6`
(all read, none copied). dev5 tests: Claude (Opus 5.5).
