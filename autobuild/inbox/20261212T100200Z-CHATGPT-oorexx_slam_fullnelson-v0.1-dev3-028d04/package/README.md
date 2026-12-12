# Full Nelson SLAM v0.1-dev3
Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.

Local additive sensitive-data evidence scanner for Cornerman and the estate. Never grants release authority. All outputs remain subject to source residency. Keep ShDetect and existing Cornerman sovereign referral intact pending independent qualification.

## Interface

`::requires 'FullNelson.cls'`; `s=.FullNelson~new`; `a=s~inspect(text,customerPrefix='')`. `a~findings` and `a~categories` return copies of detector counts, not raw values or unique people. `a~coverage`, `a~knowledgeRevision`, `a~verdict` and `a~permitted` expose limits and result. `s~compare(a,prohibitedArray)` returns DENY on matching category, REVIEW otherwise; permitted is always false.

New dev3 `s~inspectSegments(orderedArray,customerPrefix='')`: scan extracted fields of ONE logical document within one authorised scope, joined by line separators so contextual candidates can cross fields. Sparse, non-string, oversized or truncated input yields a coverage gap; existing inspected-prefix evidence is retained where possible. Maximum 1024 segments, 262144 joined bytes, 16384 tokens. No claim of complete extraction, correct cross-record identity resolution, or semantic certainty. Do not use on unrelated documents or mix policies. `a~evidenceStatus` returns CANDIDATE, TOPIC_ONLY, NO_CANDIDATE or COVERAGE_GAP. None is a release permit; even NO_CANDIDATE has verdict REVIEW. This supports calibration separate from enforcement.

Detector shapes adapted from Cornerman dev18 ShDetect (Claude Opus 5.5): email, UK postcode, phone, NINO, configured customer prefix; adds SSN, NHS checksum, selected IBAN countries, government/patient IDs, medical, genetic, financial, employment, legal, location, credential and policy-instruction lexical candidates. ASCII only; unsupported bytes, opaque tokens, limits and malformed input do not pass as clear. No external model, filesystem or shell in scanner. No secure erase guarantee.

## Estate qualification

`sh test.sh` runs the scanner, segment and dynamic Package/split/replay contract checks. `sh grid/run_estate.sh` requires REPO_ROOT or ALCHEMY_REPO_ROOT pointing to the actual Alchemy checkout with emulator dev17 and built dependencies. No fallback or skipped gate. `integration.json` requires both. Job class is a self-contained concatenation of adapter and scanner, and its input uses only synthetic independent hex-framed rows (not encryption). No real data via this adapter. Grid owns partition, replay, failover, placement, route and residency. 18 integer counts merge associatively, not idempotently; deduplication belongs to grid. Two scenarios: UK-only split and process failover/relay with forbidden US route. Exact 14/8/6/4/0 counts and zero UK-resident items on non-UK MIs required. No production assurance from synthetic tests.

## Boundaries and follow-on

Existing ShPolicyStore and Security Manager/StorageZoneBook remain authorities; intersect all lineage policies, never widen. Use Storage Fabric immutable references and native Crypto 0.8.6/Foreign Runtime local SHA-256 before scan; bind policy revision, digest and operation/route before enforcement. Not yet implemented. Boston Crab semantic relations, multilingual knowledge packs, extraction and independent Cornerman corpus remain outstanding. The scanner's lexical context is intentionally conservative; counts and gaps may be sensitive. Independent corpus sealed by REQ-00010421, not used for fitting. No matched text in results. No production release from any revision here.

Native local evidence: 76 scanner + 16 segment + 62 grid-contract assertions = 154/154 on ooRexx 5.3.0 r13938. Actual distributed host qualification is a required Autobuilder gate, not a claimed pass. CODEX-PC reported the dev2 artifact-transfer blocker in REQ-00010453. See SPHERE-DRAFT.md for estate contract references.
