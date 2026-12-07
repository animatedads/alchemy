# POI spatial evidence / Keynote compatibility checkpoint — dev3
**7 December 2026 | local native qualification; not an estate deployment.**

This is the current development candidate, replacing the earlier unexecuted dev1/dev2 implementation. The old contract documents the intended application; the qualification ledger below is the authority for what has actually run.

## Offline demonstrator
Build a synthetic, read-only three-marker scene (Glasgow Central Station, Glasgow Airport, Râmnicu Vâlcea; 1–3 December 2028). Locations are schematic, not asserted coordinates or person tracks. Photo/video/audio references are unlinked placeholders. Select markers in the scene or accessible date buttons, inspect independent evidence dimensions, and hide/show the reference panel without mutating evidence. No real-person ingestion, identity matching, inferred co-presence/contact, media fetch, remote API, or deployment operation is implemented. The ledger and projection reject duplicate IDs and do not expose mutable record arrays. A legacy matching time label is insufficient to produce an overlap.

The server-side ooRexx generator uses the **unchanged** Wire3D core and Maths adapter; the browser only renders the generated scene and controls local presentation. No independent browser time calculations. It is an offline preview, not a second production Wire application/runtime.

## Reproduce
Extract the exact dev29.25 archive and the r13196 Debian runtime into separate private directories. The runtime path is the extracted `usr/local`. See `qualification/DEPENDENCIES.json` for digests. The supplied archive includes the exact Maths v0.8 source; no fallback to current Maths.

```sh
export OOREXX_RUNTIME_ROOT=/absolute/private/runtime/usr/local
export WIRE3D_ROOT=/absolute/private/oorexx_wire3d_v0.1-dev29.25-collector-join
sh run_tests.sh
sh build_preview.sh /absolute/private/new-preview-directory
# Synthetic preview only, bind loopback:
python3 -m http.server --bind 127.0.0.1 --directory /absolute/private/new-preview-directory 8080
```

Optional interactive qualification: `python3 tests/browser_smoke.py /absolute/private/new-preview-directory` (Playwright + working Chromium). Browser test was blocked by a missing Chromium binary, not passed. The JS module syntax, ooRexx JSON serialization and renderer Maths contract passed.

## Estate architecture / production gate
- Wire UI runtime v0.4 sphere: exact release definitions, server authority, semantic actions carrying exact rendered revision. Static browser preview is not that production integration.
- Maths: the recovered Wire3D renderer explicitly requires `OOREXX_MATHS_V0.8`; Git contains Maths v0.21. Exact v0.21 source passed the native Maths adapter and synthetic POI subset; generated scene was semantically identical. Full renderer conformance and explicit provider-version contract migration are still open. See qualification/MATHS_V021_COMPATIBILITY.md.
- Time Service v0.10 source is now present in Git (sphere v0.2 references v0.9). Keep event, observation, publication and knowledge-time distinct. No civil-date-to-UTC without pinned rules/zone and resolution evidence. Current synthetic dates deliberately unresolved.
- Librarian v2 dev11 and provenance ledger are source authorities; no direct media URI exposure or fabricated evidence. Production requires an authorised resolver, version/digest, actual frame/sample spans, corrections, conflicts/retractions and independent review. No automation probability or identity inference is made.
- Observation v0.5 and Instrumentation Mesh remain distinct source authorities; no control/mutation via NOC. The native dev29.23 projection regressions pass on the recovered dev29.25 archive. The dev29.25 browser import has a demonstrated integrity defect. The new `KeynoteCollectorFixtureProjection` is native fixture-only remediation; it is **not** wired into the original archive, and `Wire3DInstrumentationNoc` remains the live projection path. Do not enable the legacy browser importer on private NOC.
- Private noc.rasenfalcon.com: dedicated owned HTTPS endpoint, active attributed LDAP principal, explicit HTTPS_LOGIN domain admission, exact method permission via Alchemy Security Manager, private-CA device mTLS. No alternate local identity database, auth bypass, or public static publishing. Verify current LDAP and HTTPS releases with the owners; the older wire-runtime sphere's source/admission state is not proof of current deployment.
- Deployment must use a qualified, sealed SSC exact dependency closure and deterministic namespace, then compose before start, fresh live probe, and release evidence. This source candidate has no sealed release receipt, runtime registry admission, installed role, or public access point. No deployed service changed.

## Qualification
See [qualification/QUALIFICATION.md](qualification/QUALIFICATION.md), [qualification/DEPENDENCIES.json](qualification/DEPENDENCIES.json) and [qualification/native-run.txt](qualification/native-run.txt).
