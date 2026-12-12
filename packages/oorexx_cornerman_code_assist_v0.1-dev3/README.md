# Cornerman Code-Assist 0.1-dev3 — provenance qualification candidate

Architecture Tom Dyer; coding ChatGPT. Review seal REQ-00009613, Body Slam review request REQ-00009667. Local ooRexx 5.3.0 r13938: 28 regression assertions, direct and superclass fixtures, eight authority assertions passed. Native zone integration awaits Autobuild; no accepted or deployed claim. This proposed cut rejects unsigned SSC_ACCEPTED and copies header and each row on construction and access. Trusted in-process caller supplies flat scalar records; this is not a hostile Rexx object sandbox or SSC signature verification. Existing dev2 logs are historical evidence only. Autobuild must run all gates before acceptance. Body Slam blast and removal of legacy vendored dependencies are outstanding; no changes to accepted main.

# Cornerman Code-Assist 0.1-dev2

Read-only ooRexx code intelligence for coding LLMs. **Only ooRexx is qualified.** Architecture Tom Dyer, implementation ChatGPT. Revised in response to Claude's REQ-00008449.

Dev2 adds source-supported receiver-flow paths (factory return, constructor argument, exposed field, inheritance and explicit :super paths) and ranks them before speculative matches. Shared ApplicationAuthorization/StorageZoneBook adapter serves six protected read queries against immutable tenant+generation index digests.

- [Architecture and qualification boundary](CODE_ASSIST_SPEC.md)
- [Dev8 first customer: impact findings](examples/DEV8-IMPACT.md)
- Sealed fixture and targets: tests/precision/ (REQ-00008455); tests/zones/ (REQ-00008461); tests/super/ (REQ-00008479).
- Test transcripts: tests/LOCAL-RESULTS.txt, tests/zones/NATIVE-RESULTS.txt.
- The prior dev7 five-tree test is retained as a historical baseline, not the dev8 trial.

## Use (trusted local offline operator)
Requirements: ooRexx, POSIX shell, sha256sum. No provider key or network needed for scan.
    sh tests/run.sh
    bin/code-assist scan tests/precision Fixture Fixture-line 1 fixture:1 /tmp/ca-fixture-new.psv
    printf '%s\n' /tmp/ca-fixture-new.psv > /tmp/ca-fixture-manifest.txt
    bin/code-assist query /tmp/ca-fixture-manifest.txt impact Fixture.Target.dispatch 2 1

Other query kinds: lookup/outbound/entrypoints/dependencies/stats. COMPARE requires trusted old and candidate local trees and exact matching baseline. See bin/code-assist.rex for grammar. Use fresh private shard locations; source ID is supplied by trusted controller, not automatically a verified Git tree. Dev1 shards are incompatible.

The native zone test is a separate integration test using exact versions declared in integration.json; tested through the actual ApplicationAuthorization and shared StorageZoneBook. Execute through Autobuild or a correctly configured local estate environment. Production host integration and live MCP deployment are not included. Raw real-estate trees and raw derived shards are excluded from the publication.
