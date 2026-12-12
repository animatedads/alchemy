# KL10 512K arrival: qualification and estate handoff

## Directly observed current boundary

Source: Rasen Falcon sphere `kl10.current-continuation` (v0.1-dev3). The 256K configured core ended in NXM at 071724 and 071730. An explicit 1024-page/512K installed profile reached 041342 following 10,848 additional instructions, with CST_AGE_ZERO event, fault word `001000,,041342`, vector 044414, ICOUNT 1253190. APR was reported as zero in the authentic arrival. The older pre_041342 fixture agrees on *event* but APR `002000` and AC0/AC2/AC17 left halves differ.

## New source and evidence

`src/KL10StateGate.cls` is an independent checker. No KL10 emulator production instruction, physical DMA or machine profile semantics were modified. The class uses no external dependencies or native libraries. `tests/test_gate.rex` generates synthetic current-schema freezes with a complete 512-word memory PAGE, all 128 ACs, BUS, APR, PI and PAG. It verifies conservative candidate equality, APR/AC/memory-digest/page differences, a 512K boundary page and rejection of truncated memory.

The test fixtures are synthetic and are NOT guest qualifications. No valid authentic 512K cold checkpoint was available in this workspace. No remote ED209 execution or live ESTATE emulator qualification has been performed at packaging time. GitHub source is older than the sphere's latest 512K run; no code is copied from an unverified private rev.

## Reproduction and next gated work

1. Use the accepted emulator baseline and an authenticated `BB-H137F-BM` tape with explicit 512K installed physical memory. Do NOT increase the global default for 256K installations. 
2. From the authentic memory-profile replay, freeze immediately before the 041342 fetch, preserving exactly the architectural snapshot schema, memory digest and media attachments.
3. Use the source's `KL10State~load` on both snapshots for digest/schema/attachment validation. Run this state gate as an additional read-only semantic diff; no candidate may be promoted based on its `CANDIDATE_ONLY` alone.
4. Inspect complete AC blocks (particularly AC0/AC2/AC17), PC/FLAGS/APR/PI/PAG, UPT/TLB, CST memory words, page-fail word and vector; if an element is not in freeze, instrument it from the real execution rather than inserting a synthetic value.
5. Replay a verified next instruction from the authentic state, and only then extend the source implementation and the estate Gopher sphere. Receive acceptance through Alchemy autobuilder and estate emulator qualification.

## Safety and scope

No direct access to ED209 hosts, no network device attachment, no secret or historical media redistribution, and no power controls. All tests are safe for nonprivileged Linux and sandboxed estate MIs. Any output containing `CANDIDATE_ONLY` is explicitly unqualified.
