# Single Time Service LLM Gopher engineering sphere v0.3

Architecture: Tom Dyer. Documentation and qualification: ChatGPT GPT-6.2.

## Current accepted release — 11 December 2026
- `packages/single_time_service_v0.10.1` Git tree `64759a72d1acf055ee400e56728d89fa42e64b5b`.
- Autobuild receipt `20261211T114700Z-CHATGPT-single-time-service-v0101-d44ab0`: PASS for native core, Python contracts and snapshot tool.
- Local tested archive `single_time_service_v0.10.1.zip`, SHA-256 `d44ab0de83736966d93cbe213087b1fa29473e362fc535f3db4021a10f28f9ee`.
- Native r13938 ran 19 core programs and 4 examples. Optional connector, emulator integration and live credentials are not qualified. The v0.10.2 test-only submission has its own acceptance gate.
- Read `time.validity`, `time.qualification`, `time.continuation` and `time.source-map` before consuming the package. Historical issue #25 concerns earlier versions, not the availability of v0.10.1.

## Historical records below

# Single Time Service LLM Gopher engineering sphere v0.1

An independent knowledge sphere documenting Single Time Service semantics, source boundaries, provenance, and qualification.

## Authority and version
- Exact source distribution: `single_time_service_v0.9.zip`
- SHA-256: `914e99e944fcd2e6d4f20c47e0850ca207318d7641c5f432d2d4aa10bd172038`
- Originating source code is **not** included in this sphere distribution.
- Articles are evidence-qualified project notes, not an executable service and not an assertion that full v0.9 source is already published to GitHub.

## Fundamental invariants
A unique UTC/POSIX instant is not a civil wall-clock reading, a recurrent intention, or a contextual institution event. TZif rules are explicitly injected; DST gaps and folds must be represented. A rule version and an institutional authority revision are independent provenance axes. A change-impact projection is **not** a durable event.

## Read order
`time.domain`, `time.tzif`, `time.recurrence`, `time.events`, `time.ledger`, `time.impact`, `time.publication`, `time.connectors`, `time.qualification`, `time.continuation`.

Use LLM Gopher when installed: `gopher --profile single-time-service context single-time-service --full`.

## Qualification
The v0.9 manifest and Python tests were verified on 23 October 2026. The originating environment did **not** have an executable ooRexx interpreter, so v0.9 native tests are not qualified. Prior native test reports apply only to their precise historical releases. Integration dependencies are optional, pinned when tested.

## GitHub governance
Alchemy accepts package source and spheres through its managed autobuild sender; a submission branch is not a merge to `main` nor an acceptance receipt. The full source backfill remains tracked at https://github.com/animatedads/alchemy/issues/25 .

## 29 October 2026 — v0.10 source backfill
Full project-owned v0.10 code/fixtures/tests at `packages/single_time_service_v0.10`. TimeValidityWindow adds uncertainty-aware UTC validity predicate for HTTPS/LDAP/mail consumers, **not** certificate admission. Native v0.10 suite remains unqualified; ConnectSelector v0.1-dev8 and HTTPS server v0.4.8 observed but not integrated/qualified here.
