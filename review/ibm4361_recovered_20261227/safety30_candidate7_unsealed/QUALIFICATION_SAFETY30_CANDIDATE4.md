# Safety30 candidate4 qualification record

Status: UNSEALED continuation candidate.

Runtime: Open Object Rexx 5.3.0 r13196 - Internal Test Version.

## Static / compile

- 202 `.cls` / `.rex` sources compile successfully (`evidence/safety30_candidate4_compile.log`).
- 10 top-level shell runners pass `bash -n` (`evidence/safety30_candidate4_shell_syntax.log`).
- No Alchemy Objects, Crypto, Journal Pointed State or Logging source is vendored.

## Runtime regressions

The 111-test runtime set was executed in three bounded batches.

First-pass batch accounting:
- batch 1: 35 PASS, 2 transient `SENDWITH` failures;
- batch 2: 35 PASS, 1 transient `SENDWITH` failure, 1 bounded timeout;
- batch 3: 37 PASS.

All three `SENDWITH` cases PASS standalone in candidate4 (`evidence/safety30_candidate4_standalone_reruns.log`). The STCK promotion case also PASSes untouched candidate3 standalone. They are therefore retained as batch-harness/transient observations rather than semantic regressions.

`test_ipl_channel_replay.rex` exceeds a 12-second bound while in the existing pure-ooRexx SHA-512 freeze digest. Untouched candidate3 reproduces the same bounded timeout (`evidence/safety30_candidate3_ipl_channel_replay_baseline_12s.log`).

Qualified total: 110/111 tests complete PASS; 1/111 baseline performance-bound / not completed inside the imposed 12-second test window.

## Safety30 focused qualification

Standalone PASS:
- `test_safety30_evidence_seam.rex`
- `test_safety30_logging_adapter.rex`
- `test_3215_request_attention.rex`
- `test_3215_console.rex`
- `test_cpu_tch.rex`
- `test_3330_search_key_semantics.rex`
- `test_3330_mt_read_count_file_mask.rex`

The Logging adapter test proves the external sink produces a genuine ooRexx Logging v0.7 `LogEvent` retaining the structured S/370 Directory payload.

The evidence-seam test proves a pending 3215 READ INQUIRY remains pending at the real CCW, repeated observation is de-duplicated, and operator input reaches guest storage only through normal CCW completion.

## Exact Jay short A/B

Candidate3 topology smoke and candidate4 Logging observer both stop at tick 1001 with:
- `IC=230332`
- `IA=000382`
- `PSW=0000000080000382`
- console output count `0`
- control-I/O attempts `75`

The four SIO/TIO variants and counts are also identical. See `evidence/safety30_candidate4_ab_equivalence.txt`.

Candidate4 raw structured evidence over that window additionally sees 85 CCW-completion events. The sparse Logging mux forwards first distinct variants/state changes rather than every repetition so instrumentation does not dominate execution.

## Authority media

Jay Maynard OS/360 MVT `mvtres.350` SHA-256:
`095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`

All seven supplied DASD member hashes are recorded in `evidence/mvt_safety30_logging_smoke_1000.log.prepare`.

## Non-claims

This qualification does not prove that MVT is waiting for a console read; no genuine console CCW has yet been seen in the long guest trajectory. It does not add operator autopilot, fabricate absent devices, or implement CPU-timer external-interrupt delivery. Candidate4 remains unsealed until the structured observer reaches the established later loop and exposes a reproducible behavioral cause/advance.
