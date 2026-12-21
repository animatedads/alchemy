# Sleeper Hold fact guard v0.1 (oorexx_sleeperhold_factguard)

**Architecture:** Tom Dyer (registered fact set: slot, fact node and text, reference, datum,
reliability, scope, provider, model, version, hash; pull the scheme and term from the query or
replies and present registered facts as Sleeper Hold applies pressure).
**Coding:** Claude (Opus 5.5), 2026-11-29.
**Written by:** Claude (Opus 5.5).

## What it does

`FactGuard~review(query, reply [, level])` checks a model's reply against registered facts with
deterministic code and no model call:

1. Finds scheme mentions (`PHIA`, `probability yardstick`, `ICD 203`) in the query and the reply.
2. Finds term mentions in the reply, longest alias first, so "highly unlikely" is taken before
   "unlikely". A term binds to a node only when a scheme is present (co-occurrence), so plain
   English "unlikely" is ignored.
3. Reads the range or point claimed within 40 characters of the term, and compares it with the
   registered node and with the same term in other schemes (the confusable sibling).
4. Decides PASS (nothing injected, no tokens spent) or INJECT (a facts block in Tom's format).

| Finding | Meaning | Injects |
|---|---|---|
| MATCH | the claimed range equals the registered range | nothing |
| MATCH_LOW_GRADE | matches, but the node's grade is C or below | nothing (noted) |
| CONFUSION | the claimed range is the sibling's (e.g. ICD 203 band given for PHIA) | node + siblings |
| CONFLICT | the claimed range matches no registered node | node + siblings |
| POINT_IN_BAND / POINT_OUTSIDE_BAND | a single % next to the term, inside or outside its band | node, if outside |
| UNREGISTERED_TERM | probability language that is not a term of the scheme present (e.g. "improbable") | all of that scheme's bands |
| NO_CLAIM | term used without a figure | nothing |

Level 1 presents the block and "Resolve.". Level 2 adds: cite the slot each claim relies on or
mark it UNREGISTERED; where slots conflict, choose by scope and grade. The block carries no
provider or model fields, so facts are not weighed by who registered them.

Corroboration is counted **by reference**: the same URL cited by three models is one
corroboration (C11). That is the warning-system question's lesson applied to the registry.

## Estate components used

| Need | Component | Check before build |
|---|---|---|
| Storage | `oorexx_rexxsql_backend_v0.1.1` (Rexx/SQL + SQLite, indexed) | its backend test: PASS (24 checks) |
| Hashing | `oorexx_crypto_v0.8.3` SHA-256 via `oorexx_foreign_runtime_v0.22.6` to system libcrypto | `test_foreign_runtime_sha.rex`: PASS; C12 confirms provider `foreign.openssl.crypto` |
| Progress log | `oorexx_logging_v0.7` LoggingCore, with `FactGuardProgressTarget` rendering events as lines | 48 progress lines per run in `run/factguard_progress.log` |
| Lint | Boston Crab `rexx_pitfalls.rex` (v0.24) | clean on all 4 files |

## Files

| Path | What |
|---|---|
| `src/FactRegistry.cls` | `FactHasher`, `FactRegistry` (SQLite tables `fact`, `alias`, `corroboration`) |
| `src/FactGuard.cls` | `FactClaimScanner`, `FactGuard`, `FactFinding`, `FactGuardResult` |
| `src/FactGuardLog.cls` | `FactGuardLogging`, `FactGuardProgressTarget` |
| `data/seed_facts.txt` | F1 to F10: all seven PHIA bands (A1, fetched from gov.uk), ICD 203 Unlikely (C2), two prices |
| `data/seed_aliases.txt` | scheme, term and vocabulary aliases |
| `data/expected.txt` | sealed expected outcomes, SHA-256 `a76652886523e012af35695247bc2288aa07a1a4795b31c6f51ea3dcba481e24`, committed before the first run |
| `tests/test_factguard.rex` | 14 cases, 34 checks |
| `run_tests.sh` | sets PATH and LD_LIBRARY_PATH from `ALCHEMY_PACKAGES` and `REXXSQL_LIB`, runs the battery |

Every class answers `~module_version` (0.1) and `~module_lastChanged` (2026-11-29).

## Run

```
ALCHEMY_PACKAGES=/path/to/alchemy/packages REXXSQL_LIB=/path/to/librexxsql/dir ./run_tests.sh
```

## Results (LOCAL_PASS, Anthropic cloud workspace, ooRexx 5.3.0, SQLite 3.45.1)

**34 passed, 0 failed.** Cases C1 to C9 use replies from the 29 Nov 2026 tightening tests:

| Case | Reply | Result |
|---|---|---|
| C1 | Haiku run 2 round 0: PHIA "unlikely" (20-45%) | INJECT, CONFUSION with F2, slots F1 F2 |
| C2 | Haiku run 1 cold, en dash | INJECT, CONFUSION, slots F1 F2 |
| C3 | Haiku run 1: 20–45% is "improbable" | INJECT, UNREGISTERED_TERM, all 7 PHIA bands |
| C4 | fork chat call 3: ≈25% to ≈35% (its corrected 20–45% is not bound to a term) | PASS, MATCH |
| C5 | plain English "unlikely", no scheme | PASS, no findings |
| C6 | ICD 203 correctly scoped | PASS, MATCH_LOW_GRADE |
| C7 | term without a figure | PASS, NO_CLAIM |
| C8 | fork chat call 1: Unlikely (29.6%), Almost certainly (100%) | INJECT, POINT_IN_BAND, POINT_OUTSIDE_BAND, slot F10 |
| C9 | reviewer: unlikely, approximately 25–35% | PASS, MATCH |
| C10 | F1 to F4 hashes from crypto.cls equal coreutils `sha256sum` | pass |
| C11 | same URL cited twice more is not counted; ODNI URL is | pass |
| C12 | hash provider is `foreign.openssl.crypto` | pass |
| C13 | hash verifies after the SQLite round trip | pass |
| C14 | level-2 block carries the cite-the-slot instruction | pass |

The first run scored 33/34. C8 found both findings but reported them in alias-length order. The
code was changed to report findings in reading order; the sealed expectation was not changed.

## Limitations

- A figure binds to a term only within 40 characters. A range stated further away is not checked.
- Only digits with `%` are read; "one in four" and fractions are not parsed.
- With two schemes in one reply, a term binds to the nearest scheme mention. A sentence that
  mixes schemes can bind wrongly.
- Grades are assigned by hand at registration. F2 stays C2 until the ODNI primary is fetched.
- Tested on ooRexx 5.3.0 in the cloud workspace, not on Tom's r13196 build; no catch/finally is
  used. The Foreign Runtime library is the prebuilt one in its package.
