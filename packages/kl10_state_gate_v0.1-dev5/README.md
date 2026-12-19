# KL10 State Gate v0.1-dev5 — integrity-verified checkpoint candidate

A read-only **native ooRexx 5.3.0 r13938** checkpoint analyser supporting the ongoing authentic KL10B / TOPS-20 V7 bootstrap. It does **not** execute guest code or promote a historical event-only fixture.

## Development increment

Dev5 adds end-to-end command-line regression tests for all four exit statuses, including the field-level divergence explanation. The fixtures are synthetic.

Dev4 adds deterministic, field-level explanations for CPU, APR, PI, PAG and DTE differences, and exact values for other mismatched or missing records. The existing comparison verdict and exit codes remain unchanged. Memory differences identify the verified digest, not individual differing words.

Dev2 was successfully accepted through Alchemy Autobuilder (`20261212T110620Z-CHATGPT-kl10-state-gate-06f607e9`; receipt `PASS`). Dev3 closes an acceptance hole: identical unverified `MEMSHA256` declarations could conceal different actual memory `WORD` records. The gate now **streams each canonical `PAGE` and `WORD` record into a temporary file, checks its SHA-256 using the same host `sha256sum` utility as upstream `KL10State`, and rejects tampered/truncated/reordered memory**. This uses bounded sequential IO; a 512K-word full-profile synthetic image consumes 1024 512-word pages.

It also checks required APR, PI, PAG and DTE freeze-state fields, required BUS schemas, bus/attached DTE/RH20 agreement and no orphan Massbus tape. `META` is recorded provenance, not architectural equality; memory bytes are compared by verified cryptographic digest. The CLI's successful comparison status is `INTEGRITY_VERIFIED_CANDIDATE`, **never** `QUALIFIED`.

## Reproduce locally or inside an estate MI

```sh
rexx -v                    # supplied development baseline: ooRexx 5.3.0 r13938
bash run_tests.sh          # compiles all ooRexx files and runs unit + full 512K stress
rexx bin/kl10-compare.rex /path/authentic.kl10state /path/candidate.kl10state
```

Requires `rexx`, `rexxc`, `sha256sum`, `bash`, `mktemp` and standard ooRexx `RexxUtil`. No Python, network, root, queue, XTP, LDAP, HTTPS, keys or binary guest media. `SysTempFileName` creates scratch under the current ooRexx temporary directory; no source checkpoint is modified. A scratch path with shell metacharacters is rejected. Temp memory and hash files are deleted on success and rejection. Tests create fixtures in their own `mktemp -d` working directory.

The CLI exits 0 for verified structural and memory agreement as **a candidate**, 1 for recorded differences, 2 for usage error, and 3 for malformed/tampered input. Neither 0 nor `digestVerified=1` qualifies the physical machine profile, provenance, unrecorded guest state or tape media.

## Current authentic KL10 replay frontier

The Rasen Falcon sphere `kl10.current-continuation` documents the legitimate 256K NXM at physical `071724`/`071730` and a 512K explicit-profile run which reaches virtual fetch `041342` after 10,848 additional instructions, fault word `001000,,041342`, vector `044414`, ICOUNT `1253190`. An older `pre_041342` fixture matches the **event**, not the full machine state (APR `002000` and different AC left halves). **Do not restart from or promote that fixture.** The last qualified source baseline remains `f8a304b` as recorded by the KL10 sphere unless a new qualified package supersedes it. The GitHub source reviewed here is `packages/kl10_ipl_oorexx_v0.31-dev5-journal1`; the Library has a later dev6 checksum record but its source was not verified in this work.

Use a new **authentic** frozen checkpoint taken immediately before `041342` from a verified 512K replay. First validate with the upstream `KL10State~load` loader, then run this independent gate and inspect APR/PI/PAG, 128 ACs, full memory hash and UPT/CST/page-fault details. No new guest boot is claimed here.

## Qualified limits

This component is **not** a replacement KL10 CPU, memory-profile manager or machine-state loader. It cannot authenticate the original execution trace, disk/tape images, physical core size, or any state absent from `KL10_STATE/1` (including microarchitectural TLB effects or all guest frame details). It deliberately returns `qualified=0` after successful comparison and refuses unknown schema digests, device metadata or unrecognized BUS attachments. Do not couple this work to Virtual UPS, host shutdown or TOPS-20 `MX` mail warnings.

Details: `docs/QUALIFICATION.md`, `docs/ESTATE_EMULATOR.md`, and the bundled `sphere/packs/kl10-state-gate`. Architecture: Tom Dyer. Incremental native ooRexx coding: ChatGPT GPT-6.
