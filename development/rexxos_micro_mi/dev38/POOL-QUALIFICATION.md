# Four-guest native uMI pool — host evidence, 2026-12-15

Architecture: Tom Dyer. Native implementation and commissioning harness: ChatGPT.

Architect supplied successful host transcripts for pool harness commit `05e78f6a926e82e98e004d468380ceea94e92db5` on stock QEMU 11.1.3 (openSUSE Tumbleweed), KVM. Both waves reached the four-guest readiness barrier before dispatch. Wave 1: 49, 55, 3, 42, output abcXYZ. Wave 2: 121, 210, 5, 42, output uvwDEF. 8/8 PASS on original and profiled rerun. Original evidence `/tmp/umi-pool-euxrh_3t/build/mi-pool`; profiled evidence `/tmp/umi-pool-iz817pz2/build/mi-pool`. Profile guest ELF SHA256 `f6690e9732facaf2343daffe8e66fdc4820dbfd5daaf3503d2d473eba4a5e05b`.

## Memory baseline

Four independent QEMU processes, each configured with 128 MiB guest RAM, one vCPU, no NIC. Approximate peak simultaneous QEMU process RSS 889.4 MiB; PSS 775.8 MiB; total configured guest RAM 512 MiB. Average peak-pool PSS per guest 193.95 MiB. Individual sampled peak guest PSS (MiB): 193.4, 193.7, 193.2, 193.7, 194.4, 194.2, 193.7, 193.6. Individual peak RSS: 221.2, 222.1, 221.5, 221.8, 222.8, 222.6, 222.0, 222.0. First additional tracked process (26.3 RSS, 20.3 PSS) apparently version probe, not a guest. Sampling every 10 ms, sequential /proc status and smaps_rollup reads, not an atomic snapshot. Totals exclude parent, kernel-only KVM allocations, and unaccounted system costs. PSS less configured guest RAM is not exact emulator overhead. Raw artifacts not independently retrieved here; separate CODEX-PC qualification request REQ-00011849 outstanding unless superseded.

## Next density experiment

Hold all guests at readiness for a stable observation window; distinguish boot, idle, job and teardown; record PSS, private clean/dirty, shared clean/dirty, actual resident guest RAM where measurable, and host-side kernel/cgroup accounting. Test 1/2/4/8 guests on identical host and workload, then reduce configured guest RAM while maintaining explicit headroom and qualification. Compare stock QEMU with reduced provider at identical guest image, backend, RAM and job set. No production ABI2, security certification, or exact memory overhead claim.
