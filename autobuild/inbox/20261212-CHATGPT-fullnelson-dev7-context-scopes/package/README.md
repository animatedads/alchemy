# Full Nelson SLAM v0.1-dev7
Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.

Local additive sensitive-data evidence scanner for Cornerman and the estate. Never grants release authority. All outputs remain subject to source residency. Keep ShDetect and existing Cornerman sovereign referral intact pending independent qualification.

## Interface

`::requires 'FullNelson.cls'`; `s=.FullNelson~new`; `a=s~inspect(text,customerPrefix='')`. `a~findings` and `a~categories` return copies of detector counts, not raw values or unique people. `a~coverage`, `a~knowledgeRevision`, `a~verdict` and `a~permitted` expose limits and result. `s~compare(a,prohibitedArray)` returns DENY on matching category, REVIEW otherwise; permitted is always false.

New dev3 `s~inspectSegments(orderedArray,customerPrefix='')`: scan extracted fields of ONE logical document within one authorised scope, joined by line separators so contextual candidates can cross fields. Sparse, non-string, oversized or truncated input yields a coverage gap; existing inspected-prefix evidence is retained where possible. Maximum 1024 segments, 262144 joined bytes, 16384 tokens. No claim of complete extraction, correct cross-record identity resolution, or semantic certainty. Do not use on unrelated documents or mix policies. `a~evidenceStatus` returns CANDIDATE, TOPIC_ONLY, NO_CANDIDATE or COVERAGE_GAP. None is a release permit; even NO_CANDIDATE has verdict REVIEW. This supports calibration separate from enforcement.

Detector shapes adapted from Cornerman dev18 ShDetect (Claude Opus 5.5): email, UK postcode, phone, NINO, configured customer prefix; adds SSN, NHS checksum, selected IBAN countries, government/patient IDs, medical, genetic, financial, employment, legal, location, credential and policy-instruction lexical candidates. ASCII only; unsupported bytes, opaque tokens, limits and malformed input do not pass as clear. No external model, filesystem or shell in scanner. No secure erase guarantee.

## Estate qualification

`sh test.sh` runs the scanner, segment and dynamic Package/split/replay contract checks. `sh grid/run_estate.sh` requires REPO_ROOT or ALCHEMY_REPO_ROOT pointing to the actual Alchemy checkout with emulator dev18 (default) or dev17 (explicit argument 17) and built dependencies. No fallback or skipped gate. `integration.json` requires native and both emulator revisions. Job class is a self-contained concatenation of adapter and scanner, and its input uses only synthetic independent hex-framed rows (not encryption). No real data via this adapter. Grid owns partition, replay, failover, placement, route and residency. 21 integer counts merge associatively, not idempotently; deduplication belongs to grid. Two scenarios: UK-only split and process failover/relay with forbidden US route. Exact 14/8/6/4/0 counts and zero UK-resident items on non-UK MIs required. No production assurance from synthetic tests.

## Boundaries and follow-on

Existing ShPolicyStore and Security Manager/StorageZoneBook remain authorities; intersect all lineage policies, never widen. Use Storage Fabric immutable references and native Crypto 0.8.6/Foreign Runtime local SHA-256 before scan; bind policy revision, digest and operation/route before enforcement. Not yet implemented. Boston Crab semantic relations, multilingual knowledge packs, extraction and independent Cornerman corpus remain outstanding. The scanner's lexical context is intentionally conservative; counts and gaps may be sensitive. Independent corpus sealed by REQ-00010421, not used for fitting. No matched text in results. No production release from any revision here.

Native local evidence: 76 scanner + 16 segment + 62 grid-contract assertions = 154/154 on ooRexx 5.3.0 r13938. Actual distributed host qualification is a required Autobuilder gate, not a claimed pass. CODEX-PC reported the dev2 artifact-transfer blocker in REQ-00010453. See SPHERE-DRAFT.md for estate contract references.

## Dev4 build recovery
Dev3 host receipt FAIL: all MIs saw 0 of 0 voting MUs. Grid~miNames in dev17 and dev18 admits only names beginning MI. Both scenarios now use MI-prefixed names, including the US probe target. Native topology checks reject the old names and check voting MU counts; actual emulator gates remain mandatory. Scanner and knowledge revision remain unchanged from dev3. No quorum bypass. Independent corpus diagnostic REQ-00010935: 16/30 restricted cases detected, 3/21 false DENY, 51/51 withheld; semantic qualification remains incomplete.

## Dev5 contextual and protective evidence
- Personal event predicates and topic separation, UK sort-code/account pairs, AU BSB/account pairs, ambiguous compact pairs, ISIN checksum evidence (not by itself personal financial information).
- Claimed classification banners and caveats: representative Five Eyes, NATO, EU and selected national ASCII markings, including legacy labels. Not a complete multilingual registry or clearance authority. `countryCeiling` returns a candidate geographic upper bound for recognised caveats, intersected across one logical document; empty means no eligible countries established, never unrestricted. Unknown/REL TO/NOFORN/ORCON or coverage gaps block geographic eligibility. Geographic scope is not nationality, clearance, or need-to-know. No release authorisation.
- Public institutional vocabulary: CIC-A and selected Australian, US, UK, Canadian and NZ agency aliases; ambiguous acronyms require context. INTELLIGENCE_TOPIC is not a security marking or proof of origin. Further multilingual and institutional coverage required.
- Sources: https://www.intelligence.gov.au/agencies ; https://archive.dni.gov/index.php/what-we-do/members-of-the-ic ; https://www.minister.defence.gov.au/statements/2023-07-29/joint-statement-australia-united-states-ministerial-consultations-ausmin-2023 ; https://www.minister.defence.gov.au/statements/2024-12-17/statement-australia-uk-ministerial-consultations-aukmin. 
- Independent corpus is unchanged. Dev4 host PASS REQ-00011007; dev5 native 548/548 assertion checks; dev5 host and blind consumer scoring remain pending. Existing safety controls must stay in place. No deployment claim.

## Dev6 — independently versioned institutional vocabulary

`src/FullNelsonCore.cls` and `knowledge/InstitutionalKnowledge.cls` are the authoritative source components. The concatenated `FullNelson.cls` and the self-contained grid job are checked for exact parity by `test.sh`. No file lookup at scan time or in an MI. The institutional vocabulary revision `nelson-institutions-20261212-r1` is separate from `fullnelson-text-dev6`.

`assessment~institutionCandidates` returns a detached sorted array of public institutional candidate IDs, not input excerpts. `assessment~institutionalRevision` identifies the compiled vocabulary. `NelsonInstitutionalKnowledge~records` returns detached pipe-delimited records (stable ID, institutional country hint, full-name alias, case-sensitive alias, context-required alias). Ambiguous bare acronyms remain unresolved; CIC with a qualifying context is `UNRESOLVED.CIC`, not automatically CIC-A. An institution's country hint never grants location, clearance, citizenship or release. Existing marking intersections and no-release rules are unchanged. The initial 26-row vocabulary is a refactoring of dev5's public lexical candidates, with limited UK/US additions; not a verified current agency register. Statutory mandates, effective dates, sources and parent graph require a separately sourced successor. No claims about new Canadian statutory powers are encoded.

129 additional native checks; mandatory dev17 and dev18 estate gates retained. Independent classification rescore requested for dev5; dev6 does not claim an improved measured recall on the sealed corpus.


## Dev7 — sentence-local contextual evidence

Contextual person/event association now operates within bounded sentence or semicolon scopes rather than the entire document. Decimal points and common abbreviated titles/initials are preserved; newlines remain within a scope for extracted fields. Document-wide identifier shapes, agency evidence, markings and policy instructions remain additive. Expanded local predicates cover lab tests, clinical procedures, employment actions, legal proceedings, membership and indirect identity. General topics no longer borrow a person mention from an unrelated sentence. This is a surface grammar, not identity or coreference resolution; cross-sentence facts may be missed and all outputs remain non-release. No independent corpus labels were used to create the new 28 synthetic development examples.

On identical development examples, dev6 detected 1/15 target positives and falsely detected 9/13 target negatives; dev7 detects 15/15 and 0/13 respectively. These intentionally targeted, non-blind examples are regression evidence only, not population accuracy. Native total 737/737 on supplied ooRexx r13938. Actual dev17/dev18 qualification and the sealed independent corpus rescore are required; no release or deployment claim. Knowledge component revision remains r1.
