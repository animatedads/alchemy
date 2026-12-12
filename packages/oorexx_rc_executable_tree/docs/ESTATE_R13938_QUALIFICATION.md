# Estate qualification — ooRexx 5.3.0 r13938

Test date: 2026-12-12. Runtime input: user-supplied `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb`, extracted under a temporary prefix; no interpreter substitution.

## Observed local execution
- `v9/test.rex`: PASS, exit 0 — duplicate-ID isolation, event mutation and serialization.
- `v9/test_append.rex`: PASS, exit 0 — append-child event mutation.
- `v9/test_reject.rex`: PASS, exit 0 — rejects untrusted executable mutation.
- `v10/test_projection.rex`: PASS, exit 0 — identical Windows/Wire semantic snapshots and dispatch.
- `v11/rc_to_json_v11.rex resource.rc output.json`: PASS, exit 0 — 10 resource declarations.
- v11 regenerated JSON differs from historical output **only in the `source` field**, because absolute fixture paths differ. This is a provenance difference, not a semantic parser difference.
- Full estate emulator integration: **NOT RUN**. Native Win32 and Wire UI presentation hosts: **NOT RUN**.
- Autobuilder: **not invoked from this chat**; requires authorised workstation executor or available build action.

## Exact historical source checksums (SHA-256)
- v9 `RcExecutableTree.cls`: `bbc45913a13da1f3af10a9fe53acd6a53d2e49a7519961abca143ea440d7df6b`.
- v10 `RcExecutableTree.cls`: `a8ca048723d6c8ec7e5b3dc55e3464ca29eb5e628b297ad5fc9d9e45eb1bfaf7`.
- v11 `rc_to_json_v11.rex`: `a808c2244e4463e9a8493fa4db4251677aa80da7ddd2f2e1535a4a433701ee0e`.

Source closure still blocked until the v10 `RcExecutableTree.cls` and v11 parser are imported in full. The `RcRendererProjection.cls` and `test_projection.rex` were imported verbatim from v10 to establish a real ooRexx code head. The test depends on the companion v10 class.

## Reproduce locally
```sh
dpkg-deb -x oorexx-5.3.0-13938.ubuntu2404.x86_64.deb runtime/
export LD_LIBRARY_PATH="$PWD/runtime/usr/local/lib"
export REXX_PATH="$PWD/runtime/usr/local/bin:$PWD/v10:$PWD/v9"
"$PWD/runtime/usr/local/bin/rexx" v10/test_projection.rex
```

The stage-D Windows resource compiler differential comparison and 26-original sample corpus remain required. Do not claim 100% coverage from these tests.
