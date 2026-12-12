# KL10 512K restart / integrity qualification v0.1-dev3

**Source frontier, not observed here:** Rasen Falcon `kl10.current-continuation` (v0.1-dev3) describes 256K configured NXM at 071724 and 071730, an explicit 512K profile, 10,848 additional authentic instructions to 041342, fault word 001000,,041342, vector 044414, architectural ICOUNT 1253190, and an older event-convergent but full-state-divergent `pre_041342` checkpoint. APR and AC left-half values disagree. These are source-reported historical results; this standalone package does not replay the guest.

**Implemented and locally tested:** Native ooRexx `src/KL10StateGate.cls` reads current known `KL10_STATE/1` schema `e99f958c...`, checks CPU/AC/APR/PI/PAG fields and device attachments, parses canonical 512-word PAGE spans and hashes the exact concatenated PAGE/WORD lines with external sha256sum. A missing/reordered/mutated word or wrong declared MEMSHA256 is a hard refusal. `test_512k_profile.rex` writes and verifies all 1024 synthetic pages (524288 words); verifies capacity distinction between 256K and 512K.

### Acceptance gates

1. **Obtain genuine media and source:** accepted KL10 revision and authentic TOPS-20 V7 `BB-H137F-BM` tape identified by external, separately verified SHA-256; no original media bundled.
2. **Profile explicitly:** preserve the 256K default for machines which only install 256K, qualify 1024 pages for an intentional 512K KL10B target through both EXB and raw tape. Never materialize non-installed pages to suppress NXM.
3. **Replay authentically:** from last approved checkpoint (per KL10 sphere, historically `f8a304b`) to the instant before the `041342` fetch; instrument program counter/section, instruction, all AC blocks, APR/PI/PAG, page-table state, and ICOUNT.
4. **Freeze and load:** produce fresh cold `KL10_STATE/1` state, verify its device/tape identity and schema with authentic `KL10State~load`, and independently hash canonical PAGE/WORD bytes with this gate.
5. **Compare actual machine states:** require full equality of architectural CPU/AC/APR/PI/PAG, DTE/RH20/Massbus state where attached, verified memory hash and page set. An event-only comparison (PC and fault vector alone) is insufficient. Inspect UPT/TLB/CST state and page-fault frame from the real CPU path if not serialized.
6. **Advance the next fault:** do not edit guest registers or fabricate new UPT/CST pages. Trace the failing reference and exact source label, then add the smallest architectural regression and replay from a clean qualified start.
7. **Estate qualification:** verify with supplied ooRexx r13938 and within a correctly admitted estate MI, then require an autobuilder PASS receipt for exact source. Local tests do not stand in for guest qualification.

### Failure matrix

| Event | Required behavior |
|---|---|
| Changed WORD text with copied MEMSHA256 | Refuse as `KL10 memory SHA-256 mismatch` |
| Different valid memory images | `DIVERGED`, `MISMATCH MEMSHA256` |
| Different APR/AC, same PC and page-fault event | `DIVERGED`, exact per-key diagnostic |
| Missing or duplicate AC, PAG fields, device BUS, malformed DTE | Refuse |
| Missing PAGE/WORD, reordered WORD, duplicate PAGE | Refuse |
| Recorded page 1023 checked under 256K (512 pages) | `OUT_OF_PROFILE` |
| Complete 1024-page synthetic 512K image | `WITHIN_PROFILE_ONLY` under explicit 1024-page profile |
| Identical verified checkpoints | `INTEGRITY_VERIFIED_CANDIDATE`, `qualified=0` |

### Explicit nonclaims

No fresh TOPS-20 monitor boot, no live ed209 guest emulation, no guest oracle trace equivalence, no validation of real media or tape position, no new CPU paging semantics. The included full-profile stress is synthetic. `sha256sum` verifies integrity of the snapshot's serialized memory bytes only, not the authenticity of its history. No KL10 original source files were overwritten.
