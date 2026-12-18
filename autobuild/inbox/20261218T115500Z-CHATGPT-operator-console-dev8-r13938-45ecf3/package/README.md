# Rasen Falcon Operator Desk — v0.1-dev8 (Gopher and sealed SSC deployment view)

The same localhost ooRexx operator console now has three navigable workspaces:

1. **Inbox** — existing Rasen Falcon request/approval/enquiry flow from dev4.
2. **Gopher spheres** — searchable sphere catalogue, counts and exact component-linked requests, inspect selected Gopher source/provenance via `sphere.check`.
3. **Semantic Source Control** — exact object revision history, source-unit membership, latest accepted dependency manifest, and text search of Rasen Falcon requests for that object ID.

All browser screens are served in ooRexx over Alchemy `HttpsServer`, with native HTML/CSS and no Python/Node/JS runtime. The original dev4 mailbox and explicit two-phase human confirmation model are retained. The new source authorities are injected; they are never emulated by browser data, and SSC operations are allowlisted read-only. Full semantics and exact cross-linking rules are in `docs/GOPHER_SSC_INTEGRATION.md`.

## Native fixture run

Requires ooRexx 5.3 r13196+, the installed Alchemy HTTPS Server + pinned Foreign Runtime/OpenSSL bridge, and TLS server certificate/key. Add this archive's `src` and the native HTTPS packages to `REXX_PATH`.

```sh
export RF_HTTPS_BRIDGE_DIR=/path/to/installed/oorexx_https_server/bridge
rexx bin/serve_fixture.rex /path/to/cert.pem /path/to/key.pem 8447
```

Open `https://127.0.0.1:8447/`, `/spheres`, and `/ssc`. The fixture serves illustrative sphere and SSC records and prevents Rasen Falcon writes. `preview/inbox.html`, `preview/request.html`, `preview/spheres.html`, `preview/sphere.html`, `preview/ssc.html` show the visual layout without needing ooRexx. **The fixture is not real Gopher or SSC authority.**

## Trusted live hosting

Existing `RFOperatorRuntime~serveCoHosted` now optionally accepts `sscOperations` as its last constructor/entry argument. `serveRemote` likewise accepts the optional SSC adapter after `routeRequirement`. That adapter must be the established, authenticated Semantic Source Store `SemanticSourceMcpOperations` or an equivalent tested SSC authority; Rasen Falcon MCP itself **does not** provide SSC revision operations. The existing native project transport handles `project.components.list` and `sphere.check` with verified human principal. HTTPS host requires loopback, client certificate admission, valid CA and real operator mapping, not demo principal substitution. No SSC accept/refuse/mutation was added.

## Tests and limits

Native r13938 scripts: `tests/test_mailbox.rex`, `tests/test_knowledge.rex`, `tests/test_ssc_deployment_page.rex`, `tests/test_sphere_index_gap.rex`, `tests/test_web_ui.rex`, and `tests/test_ssc_web_deployment.rex`. On 18 December 2026 these all passed with the supplied ooRexx 5.3.0 r13938 runtime; see `docs/LOCAL_R13938_NATIVE_QUALIFICATION_20261218.md` for command, source archive hash, and limits. The HTTP request/response stand-in is isolated to `tests/fixtures/http_unit_only` by the runner. This is a local native test result, not an estate-emulator or live-host qualification.

At authoring, the current Rasen Falcon endpoint returned zero published sphere components and `SPHERE_CHECKER_UNAVAILABLE` for Gopher resolution. This must be fixed at the owning service; it is surfaced by the desk, never silently fabricated. The UI is implemented but **live operator deployment and live Gopher/SSC qualification remain outstanding**.


## dev6 — live Gopher resolution now works (11 November 2026)

Rasen Falcon's checker has recovered: `sphere.check` returned `SPHERE_RESOLVED` for SSC dev4 and ten other actual sphere IDs. The separate project catalogue still lists *zero* sphere components. This release corrects the browser gap: **direct sphere-ID lookup works even if the catalogue is empty**; successful lookups create short-lived in-process links in the same browser session. They are clearly labelled as a subset, never a fake authoritative catalogue. The view also renders provider title/version/hash/articles when supplied and fixes related inbox links to use an exact component filter rather than loose text search. New regression `tests/test_sphere_index_gap.rex`; see `docs/GOPHER_LIVE_20261111.md`.

No active remote principal, live HTTPS deployment or native interpreter test has been claimed. The archival ZIP is source/fixture only. See Rasen Falcon lane for server-side sphere catalogue fix.


## Dev7: sealed SSC read-only and r13938 qualification

Native, server-rendered POST /ssc/deployment now accepts an exact qualified
deployment ID and projects only the sealed-deployment-exact-closure manifest.
It never exposes the files map, accepts a floating package, authorizes a source
revision or starts a job. Use the existing authenticated SSC dispatcher.

Fixes dev6 implicit RESULT clobbering in RFOperatorKnowledge and RFWebCodec,
and Linux /dev/urandom CSPRNG device reading on ooRexx r13938.

Run `sh tests/run_native.sh` with real r13938. Set `OO_REXX_BIN` to the
absolute path of the intended interpreter when more than one ooRexx is
installed; the script verifies that executable reports r13938 before running.
It tests the native ooRexx
domain/projector plus HTML with an **isolated test-only** HttpRequest/HttpResponse
stand-in under tests/fixtures/http_unit_only. Never use that fixture in an
estate production REXX_PATH. Live native HTTPS/mTLS and the estate emulator
site-loss scenario remain separately required as documented under docs/.

The 12 December dev7 Autobuilder receipt is FAIL: its environment selected
`/opt/oorexx-5.3.0-beta-17d0d8c/bin`, which does not report r13938. The test gate
intentionally rejects that runtime. Set `OO_REXX_BIN` in the runner environment
to the supplied r13938 executable before treating this as an Autobuilder
qualification. The current runner derives the corresponding ooRexx class
directory and appends it to `REXX_PATH` when no explicit path is supplied.
