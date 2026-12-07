# Executed qualification, 7 December 2026

Exact inputs and digests: DEPENDENCIES.json. Git source reconciled against animatedads/alchemy main 285ce0e0b17af9ed818e6609c80a0c8e20fe2031. Rasen Falcon catalogue snapshot 199df47a3da7 (128 spheres). No estate changes or new deployment authority.

| Check | Evidence |
|---|---|
| Original November source | Native fails: test requires relative path and misplaced directive; presentation had unmatched END. Getter-only attributes were assigned by unavailable setters. Repaired. |
| POI projection, selection, no inferred identity/contact, duplicate rejection, collection/snapshot isolation, incomplete automation provenance | PASS: native tests test_projection, test_poi_scene, test_demo on r13196. |
| Wire3D native Maths adapter | PASS: test_maths3d_integration.rex, 50 digits, quaternion order, T*R*S, OpenGL column-major, clip-volume tests. |
| Renderer JS math and tracking | PASS: node tests/test_renderer_math.mjs. |
| Generated scene JSON | PASS: 3 nodes, 16-element matrices, exact Maths renderer contract, all 3 inspection IDs join, zero inferred edges. |
| Interactive browser/WebGL | BLOCKED: Playwright available, Chromium wrapper exists but /usr/lib/chromium/chromium missing; Playwright managed executable absent. browser_smoke.py included, not passed. |
| Keynote NOC native dev29.19/.20/.21/.22/.23 regression | PASS: test_dev29_19_instrumentation_noc, test_dev29_20_fresh_dynamic_noc, test_dev29_21_relationship_noc, test_dev29_22_event_noc, test_dev29_23_correlation_noc. Exact dev29.25 archive and bundled Instrumentation Mesh dev8. |
| dev29.24/.25 browser static import tests | PASS: test_dev29_24_import.py and test_dev29_25_collector_join.py; static test alone insufficient. |
| dev29.25 actual browser join function in Node | FAIL integrity: fixture returns SOURCE_OBSERVATIONS; newer partial metrics retain old cpuPct and queueDepth with new timestamp; unmatched observations silently discarded; browser Date.parse/Date.now is not estate Time Service authority. |
| Native fixture-only correction | PASS: test_keynote_fixture.rex, explicit fixture classification, exact refs, time authority marker, latest single record, retained unmatched/unobserved, no invented correlation. Not integrated into old browser. |
| Maths v0.21 compatibility probe | PASS native adapter + workbench, exact Git source blob identities and semantic scene equality against v0.8; production pin unchanged. See MATHS_V021_COMPATIBILITY.md. |
| Deployment/auth/live telemetry | NOT EXECUTED; exact production closure, admission, LDAP/mTLS/HTTPS, rendered-revision Wire actions, real resolver and live browser proof outstanding. |

NOC live integration must use Wire3DInstrumentationNoc over the authorized collector, not browser-side joining or freshness decisions. The fixture correction deliberately does not claim that its simplified schema is a replacement for actual Instrumentation producer exports. Neither test fixture nor source hashes authenticate a live producer.

### Executed NOC commands
With exact private REXX_PATH composed of Wire3D/src, bundled Maths/rexx, runtime/bin, and extracted Instrumentation Mesh dev8/src:
```
rexx tests/test_dev29_19_instrumentation_noc.rex
rexx tests/test_dev29_20_fresh_dynamic_noc.rex
rexx tests/test_dev29_21_relationship_noc.rex
rexx tests/test_dev29_22_event_noc.rex
rexx tests/test_dev29_23_correlation_noc.rex
python3 tests/test_dev29_24_import.py
python3 tests/test_dev29_25_collector_join.py
```
All exit 0. The actual join function extracted in Node reproduced the problems above. No complete device/estate suite claimed.
