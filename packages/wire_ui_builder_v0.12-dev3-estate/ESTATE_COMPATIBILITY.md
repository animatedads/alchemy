# Estate reconciliation — 2026-12-07
Status: local isolated integration PASS on the stated closure; estate deployment and Crypto 0.8.5 NOT QUALIFIED.

## Provenance and failure recovered
The exact dev2 ZIP SHA-256 was 1660178dc73674de9968f3372c2d3a7ead1cfb1a325c7a22e0f5af0651738623.
Autobuild receipt 20261111T175000Z-CHATGPT-wire-ui-builder-v012-dev2-r2-166017 is FAIL:
prepare stderr says "error: corrupt patch at ../source.patch:1010"; subsequent tests were not meaningful.
The prior workstation request REQ-00003491 was NOT_RUN; no remote estate services changed.

## Compatibility correction
The first local live run with current Server 0.17.1 and web dev6 reached FLOW.SELECT and RESIZE but SOURCE navigation timed out.
The renderer emitted COMMITTED_VIEW_DEAUTHORISED at revision 3, manifest wui-manifest-0D85DA79.
The Builder instantiated all Studio panels at startup but removed their definition authority on perspective changes.
The Studio authoring fixture now explicitly PREFETCHes the inactive complement in all six states; ACTIVE and compositions are unchanged.
A newly sealed Studio release is supplied, with all 23 exact definitions authorised in each perspective.
No target-project journey, renderer, gateway, Queue Fabric, Server or HTTP-front authority is modified.
The readiness controller uses ordered Comms handlers, manifest authority, snapshot/patch barriers, committed revision and a nonzero composition match, never arbitrary DOM mutations.

## Dependency closure actually used for tests
| Dependency | Archive SHA-256 |
|---|---|
| ooRexx 5.3.0 r13196 Linux | 8add57fd2463403c9e91f3f49856e3f61b34753938abab3a617fc8063d2df4ae |
| alchemy_objects_v0.8 | 7683ed56ea99097226ea2f13f73305fb49919ba2ec822df2253ccfff59c6c073 |
| oorexx_crypto_v0.8.3 | 5ebcab81493287499719f98920cb190d37afc79992cb34c7772d5392f63b9b49 |
| wire_ui_server_v0.17.1 (integration evidence) | 5a20d6da1866cecad9c452915616cb6926d3291c74a82c0dc69252963a96fb33 |
| oorexx_queue_fabric_v0.9-dev6 | 4477733b121dc540b3325a834cd99a2665b07dc468e09181dd7aa8f01b728d40 |
| oorexx_queue_fabric_web_gateway_v0.2 | 83118442d7c734e4a194598b0709311de7a055ae33fb4e094cccf3686b7ffcf8 |
| alchemy_wire_ui_js_v0.4-dev6 | 67cc8fd08172e3efa45f9eb6bbecadaa576b3c713508b7f5d5c902208f40ebcc |

The Git estate catalog reports Queue Fabric dev6 and Crypto 0.8.5. The runtime sphere identifies Server 0.17.1 and JS dev6 integration evidence, distinct from older main Git trees and the separately qualified JS dev7 lineage.
Crypto 0.8.5 was not recoverable as a local archive in this turn. The launcher targets it by default; the explicitly tested fallback is WUIB_CRYPTO_PACKAGE=oorexx_crypto_v0.8.3.
Server 0.17.1 has two same-filename archives; the digest above is the selected integration edition, not the 70e4897... resource transport edition. A local directory must be provisioned with the intended bytes.
No arbitrary latest-version selection or protocol change is intended. WIRE-UI-DESIGN/0.7 and WIRE-UI/0.1 are unchanged.

## Evidence
- Shared JS dev6: 50/50 tests PASS.
- Builder: 40 Rexx tests PASS before the final Studio definition-authority change. The targeted affected tests and final live transcript are recorded separately.
- Actual dev6 Comms/runtime capture fixture: cold definition barrier, qualified DESIGN state, committed revision, manifest deauthorisation PASS.
- Studio adapter: 23 renderable definitions, six compositions, 23 authorised definitions in each perspective without overlap PASS.
- Isolated real loopback stack PASS: FLOW.SELECT, RESIZE 3->4, SOURCE window/selection/filter, target revision 24->25, return DESIGN plan WIRE-UI-BUILDER:DESIGN:3, runtime revision 8.
- No deployed workstation browser or HTTPS/TLS, Crypto 0.8.5, Swing/GTK/Android cross-renderer qualification is claimed.

## Reproduction
Provision the exact dependency closure above. In particular use the tested Crypto fallback deliberately if 0.8.5 is unavailable:
```sh
WUIB_CRYPTO_PACKAGE=oorexx_crypto_v0.8.3 ./run_builder_studio.sh --runtime-dir /path/to/dependencies --oorexx-home /path/to/oorexx --port 0 --json
```
For detailed qualification run run_tests.sh with the required explicit dependency source roots and WUIB_GATEWAY_ROOT, WUIB_JS_ROOT, WUIB_REXX; see its environment checks.
The live test starts only a private in-memory fixture on loopback; do not apply it to a production session.
