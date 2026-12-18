# Virtual USB estate inventory audit v0.1-dev2

Architecture: Tom Dyer. Implementation and tests: ChatGPT, 18 December 2026.

A read-only offline qualification workload for synthetic expected/observed USB interface-class inventories. It compares multisets (including duplicate counts), rejects malformed class lists, and reports the number of rejected snapshots. Each record is two whitespace-separated comma-delimited class-byte lists, or `-` for an empty inventory. Empty input lines are ignored. No hardware, USB I/O, credentials, host commands or deployment operations are used by the job. A matching class inventory is not whole-device trust or authentication evidence.

The job uses the existing grid JOB contract and is deterministic, replayable and partition-additive. The scenario requires UK-RESIDENT placement, live loss/promotion and zero UK-resident items on non-UK MIs. The emulator owns placement, recovery and settlement. The Linux presenter and its native hardware gates remain separate and unchanged.

Local gate: `REXX_BIN=/path/to/rexx bash tests/run.sh`. Estate gate: `REPO_ROOT=/path/to/alchemy bash tests/run_emulator.sh`, with real grid emulator dev17 and its dependencies. Missing emulator is nonzero NOT_RUN. Autobuilder requires both gates; no direct main publication.

## Evidence

- Real ooRexx 5.3.0 r13938 (user-provided Ubuntu 24.04 amd64 deb): 24 synthetic records, 6 individually checked rejections, deterministic replay, reverse aggregation, dynamic Package loader PASS.
- Separately, existing dev11 archive SHA-256 d052144c13e965fa7bc4e6bfbf1c0feed1cb7804eda6d11555e28f48661a33e3 verified its manifest; core, Chapter 9, profile and configuration-state tests passed on r13938 using Event Runtime dev1.
- CODEX-PC REQ-00002539 blocked by host SSH configuration, no test evidence.
- Real estate scenario NOT_RUN locally. No live USB, FIDO, or relying-party evidence; no claim that the sidecar qualifies the full Virtual USB provider.

Dev2 accepts CRLF input and ignores whitespace-only separator lines. The r13938 local regression covers both. Estate emulator remains a mandatory separate gate.
