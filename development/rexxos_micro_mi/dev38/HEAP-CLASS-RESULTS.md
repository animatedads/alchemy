# Heap class evidence — 2026-12-15
Architecture Tom Dyer; implementation ChatGPT; host test Codex, transcript supplied by Architect.
Stock QEMU 11.1.3 openSUSE, KVM, serial commissioning (no pc-dimm banks).
4/32 MiB: WAITING 4/4, exit 0 at dispatch, no reply; /tmp/umi-pool-qxxxt3zo/build/mi-pool.
8/32 MiB: same, /tmp/umi-pool-e4r9nsal/build/mi-pool; ELF 3dfa0815b1810dfd152e81423f7befdb6334b2ce53fbb8c84b4e9a0e654688e0.
16/32 MiB: exit45, ELF end 0x24ef0d8 (~36.94 MiB); insufficient configured RAM.
32/32 MiB: exit45, ELF end 0x34ef0d8 (~52.94 MiB); insufficient configured RAM.
16/40 MiB: PASS 8/8, two waves; results 49/55/3/42 abcXYZ and 121/210/5/42 uvwDEF.
Evidence /tmp/umi-pool-5z0lturj/build/mi-pool, ELF 421dabc370e50ebfc14b40d7b111fccc3ae1f36bb9e8b53783dea7076fcfebb3.
Reported elapsed 1.66s includes harness operations, not a job latency benchmark.
Standard is demonstrated for these fixtures only; no memory high-water or PSS result.
4/8 MiB exit0 is not a classified OOM. The native boundary contains trap paths; reset/triple fault is a hypothesis, not observed evidence.
Next: same 40 MiB RAM for 4/8/16 heaps, with optional QEMU -d int,cpu_reset per guest; if needed compare TCG explicitly. ELF load-end guard added in ed042f42cb9c08fbf03d58f773ee27ff23e7eb4e. No automatic memory escalation.
No independent raw evidence retrieval, no Autobuilder acceptance, no production ABI2 claim.
