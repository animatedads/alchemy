# IBM 4361 Safety30 preflight dev1 — unsealed evidence (2026-12-10)

Architecture: Tom Dyer. Preflight tooling and tests: ChatGPT GPT-6.

This is a status/evidence submission, NOT a Safety30 seal and NOT a replacement for candidate10. The sealed Safety24 source on main is unchanged.

## Source authority
- Candidate10 Library ZIP: `ibm_4361_oorexx_v0.3-recovery2-journal2-safety30-candidate10-review-mvs001-handover.zip`
- ZIP SHA256: `cdc17f2216a7362e7788113c9e8321518b9dd5724bb0dd4f5930b2bd5255e618`
- Published preflight tool+tests: Library `/ibm4361_safety30_preflight_dev1.zip`
- Preflight ZIP SHA256: `55f452416580c7567597f076f454e267b23e99bf66e5df2ce435f63a6dad30c1`

## Results
- 631/631 candidate10 manifest entries match SHA256 against the original recovered tree.
- Exact checkpoint `evidence/mvt_safety30_candidate9_ic650000.state` exists and hashes to `37dcd58f6960016243f34133fffc15eb238e4a1a5fbda24e770f47498c7dbb87`.
- Alchemy Objects v0.8 ZIP recovered, SHA256 `7683ed56ea99097226ea2f13f73305fb49919ba2ec822df2253ccfff59c6c073`, marker `src/AlchemyObject.cls` present.
- Four independent Python audit unit tests PASS (real manifest and checkpoint, absent dependencies fail closed, Alchemy marker, deliberate manifest tampering).
- Final preflight remains BLOCKED: native ooRexx r13196 was not available as an executable in this run; Crypto, msqlshim, runtime reference, Foreign Runtime native library, and exact Jay media are also not assembled.
- No guest execution, console prompt, interrupt or MVT boot is claimed.

## Boundaries
No source modifications to sealed Safety29/Safety24; no synthetic guest state; no promotion of Safety30. Grid emulator models MU/MI/RTO2 service topology and does not substitute for a real guest CPU instruction qualification. Follow up by recovering the exact deps, running the candidate10 native resume from 650K, capturing the first actual guest demand, then only reviewing the sealing gates.
