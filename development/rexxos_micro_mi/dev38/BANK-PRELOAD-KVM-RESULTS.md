# Integrated bank preload KVM result — 2026-12-15
Architecture Tom Dyer. Implementation ChatGPT. Real host qualification Codex.
Architect supplied host transcript. Original parent had two CALL s~close
errors (fixed d636efcd3e9ca79cc69b851745cbb5490ae078bb), then literal "$"
PID file caused failure after four WAITING. Source editing replacement
processing collapsed "$$" into "$". Correct literal "$$" verified on Git blob
650ca3ce0210b63b76d87aa8fc00644060fd741e,
commit 266d34b8202996d3067e9a7c70e9ee82eebdc30d.

Codex temporary copy with both fixes: Standard 16/40, QEMU 11.1.3, explicit
KVM, cold preloaded bank bundle, real ooRexx parent, four per wave:
| Wave | Waiting PSS MiB | Completed held PSS MiB | Results |
|---|---:|---:|---|
| 1 | 111.14 | 150.62 | 49,55,3,42 |
| 2 | 109.12 | 148.60 | 121,210,5,42 |
PASS 8/8 including known result/log/export checks and bundle digest checks
before/after both waves. Evidence /tmp/umi-bank-preload-fixed2; build root
/tmp/umi-bank-build-qsnreo04. Exact ELF and mapping evidence not independently
retrieved. Per-worker pool average waiting 27.53 MiB, completed 37.40 MiB
averaged across waves. QEMU PSS only, no parent/kernel overhead or peak claim.

Sparse backing sampled generations 1 and 8: DOWN 16 MiB logical, 40 x 512
bytes allocated = 20 KiB, mode 0600; UP 16 MiB logical, 32 x 512 bytes
allocated = 16 KiB, mode 0600. Combined 36 KiB allocated out of 32 MiB logical
per sampled generation (0.110%). Disk allocation is not resident memory.
Main 40 MiB template 29920 x 512 bytes = 14.609375 MiB allocated, mode 0400.
Bank profile mode 0400. This supports demand provisioning of mailbox files.

Local verification using Architect-supplied Ubuntu 24.04 amd64 Debian package:
extracted package, executed ooRexx 5.3.0 r13938 (Dec 10 2026, 64-bit) on Debian 13.
Exact Git blob 650ca3ce0210b63b76d87aa8fc00644060fd741e verified locally using
git hash-object; rexxc passed. Real ooRexx parent executed two waves against
a synthetic local bank peer (mock-qemu, not QEMU or interpreter guest),
8/8 parent fixture checks passed. Mock PSS is meaningless for guest density.
The generic driver PASS banner refers to real jobs only with actual QEMU;
the local mock result must not be reported as real native job execution.
Previous statement that runtime unavailable was incorrect: supplied deb runs
without system-wide installation. Future Rexx changes must at least pass
rexxc and relevant local driver tests before submission.

Remaining gates: exact committed version real host repeat, matched anonymous
KVM control, reduced QEMU integrated banks, emulator backend convergence,
production ABI2 and Autobuilder acceptance. No acceptance claimed.
