# rexxos_qemu_rto2_wan_failover v0.1-dev2 (patch over v0.1-dev1)

- Architecture: Tom Dyer.
- Coding: ChatGPT (v0.1-dev1: the ACTIVE/SPARE failover over Queue Fabric); this patch by Claude (Opus 5.5), 9 Dec 2026.
- Written by: Claude (Opus 5.5).

Apply over `rexxos_qemu_rto2_wan_failover_v0.1-dev1` (in Tom's alchemy-autobuild): copy these files over the
same paths. Everything else in dev1 is unchanged.

- `rto2/`: the RTO2 core from `alchemy_rto_core_v0.1-dev5` (dev1 carried the dev3 core, which checked nothing).
- `guest/rto2-count-job.rex`: DELTA and BASELINE carry a sealed RTO2 envelope (`captureReplay`) instead of
  raw state; the SPARE applies it with `applyReplayEnvelope` (identity, sequence, stale, epoch fence, digest,
  seal) and takes COMMIT notices with `acceptReplayCommitAt` (an older epoch is refused). A refused image is
  reported as `RTO2 SPARE REFUSED ...` and leaves the replica as it was. The seal key is derived from the pair
  key: SHA-512 of `alchemy.rto2.seal/1:` and the key, so it serves only this purpose.
- `tests/run_local_rto2_*.sh`: pass the listener's seventh argument (the promotion host allowlist), which the
  dev1 listener requires; without it both regressions stopped at "missing RTO2 ingress READY".

Evidence (ooRexx 5.3.0 r13196, FAST crypto foreign.openssl.crypto): `evidence/failover-dev5.log` (ACTIVE 1..5,
kill -9, PROMOTE epoch 2, SPARE 6..10: PASS) and `evidence/reform-dev5.log` (A 1..5, B 6..10, A rejoins from a
sealed baseline, A 11..15, two kills: PASS).

Next: the same pair on the grid, LIVE on an MI of MU-ED209M and SPARE on MN1-ED209A, over XTP by service
address with the commissioned pair keys, promotion from the dead-MU quorum.
