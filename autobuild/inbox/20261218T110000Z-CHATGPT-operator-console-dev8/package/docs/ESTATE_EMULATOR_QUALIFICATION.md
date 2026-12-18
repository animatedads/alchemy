# Operator Desk dev8 — estate emulator qualification

## Run boundary

Use the **actual** Alchemy estate/emulator host and actual ooRexx 5.3.0 r13938, not Python, Node, or detached rexx source evaluation.
This package is read-only fixture by default. The UI has separate backend identity roles and may not call live authorisation operations without a human certificate session.

## Source/test sequence

1. Resolve exact native HTTPS Server, Foreign Runtime and JSON class providers through the estate SSC/Deployment authority. Record qualified deployment IDs and manifest hashes. Never append arbitrary ambient REXX_PATH directories.
2. Materialize the sealed dependency namespace through Deployment; verify every `::requires` closure and interpreter ABI before starting the web host.
3. Run these native qualification steps inside one estate emulator MI, using the exact namespace: `rexx tests/test_mailbox.rex`, `rexx tests/test_knowledge.rex`, `rexx tests/test_ssc_deployment_page.rex`, `rexx tests/test_sphere_index_gap.rex`, `rexx tests/test_web_ui.rex`, `rexx tests/test_ssc_web_deployment.rex`, `rexx tests/test_ssc_package_reply.rex`.
4. Native HTTPS tests require `https_server.cls` from the same qualified dependency namespace. Do not substitute a test stub for the runtime qualification.
5. Start `rexx bin/serve_fixture.rex CERT KEY 8447` using localhost/private CA test certificates. Check GET `/`, `/spheres`, `/ssc`, post to `/ssc/deployment` under a valid session/CSRF, reject missing CSRF and wrong Origin. No data or job writes.
6. Repeat with two emulator MUs and a forced MI/site loss. Keep SSC authority read-only and lawful zonal paths only; verify no replay of human confirmation and no browsing into an unauthorized principal.
7. Preserve per-gate logs, exact source tree hash, release provenance, source revision/deployment id, r13938 version and emulator run ID. Autobuild PASS only establishes candidate integration; it is not live activation.

## Current qualification

- Native mailbox/SSC projector tests can run with core r13938 and fixture transport.
- Browser HTTP tests and emulator/site-loss tests: NOT_RUN in this ChatGPT tool container unless full native provider/emulator is available.
- Live Rasen Falcon/SSC authenticated authority operations: NOT_RUN.
