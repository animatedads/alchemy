# RexxOS Python µMI v0.1-dev11 — CPython calls real external ROM1 libraries
Architecture: Tom Dyer. Native Python port and typed ROM1 adapter: ChatGPT. BIOS3/QEMU and WAITING parking diagnosis: Muse. Maintained common parent: Claude. 15 December 2026.

## Milestone
Dev10's genuine source-built CPython 3.13.5 under BIOS3/QEMU now calls two independently compiled, separately mapped, immutable native ELF libraries. The original estate dev37 ROM1 validator is reused verbatim, pinned by Git blob. The core has no dynamic section and zero final unresolved symbols. A stock Linux .so/wheel or raw job-supplied code is not accepted. This is a narrow external native engine binding, not a general CPython C-extension loader.

The typed built-in module `_umi_rom1` exposes sum, product, accumulate and catalogue. The computation functions are in external ROM1 pc-dimms, not compiled into the CPython ELF. The two fixture libraries are separate identities and have no unresolved imports or mutable segments; private state stays in the guest caller's memory. See docs/ROM1-CPYTHON-DEV11.md for exact mapping and contract.

## Execution evidence
Frozen QEMU 42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9; BIOS3 724353a403d442e34a33e93f0f4526c07c6a2b5022336a687ab25868c1777260; guest BIN SHA256 52f12a6b26583059c55aa25271439453f2fedaaf887c32fe4061c6c81fe81eb3. TCG -cpu max, one vCPU per guest. Two four-guest waves per suite and standard DOWN/UP UMIWIRE1 framing.

| ROM1 job | Expected and observed |
|---|---|
| sum | 123 |
| product | 323 |
| private accumulation | (16, 109, 0) |
| catalogue | elf/math-a.so, elf/math-b.so |
| unsigned modular arithmetic | (0, 0) |
| 10,000 operations of each of three routines | 30000 calls |
| typed negative integer and sequence budget | typed refusal |
| expected Python exception after output write | status 1, no exports |

8/8 ROM1 bank jobs passed in normal affinity and again restricted to one host CPU. All eight original dev10 job cases also passed under single-CPU affinity with the ROM1-enabled guest. Every successful bank transaction including the expected exception completed ACK and clean interpreter retirement. The immutable template and both ROM backings stayed byte-identical.

4/4 malformed bank refusals (generation, final marker, unbound library slot, wrong ACK); wrong ELF architecture and missing required export each refused before READY; CPU without RDRAND refused before READY; parent manifest digest tamper refused before boot. Explicit intentional architecture/export corruption is confined to the negative fixture. The native guest retains its existing clock and entropy checks.

## Pool parking
Muse demonstrated that concurrent polling waiters starved new guests calibrating the clock on a contended host. The dev11 independent fixture now staggers and parks guests after READY, then dispatches and parks at ACK-held before validating, resumes for retirement. No loosening of the clock threshold. With all eight ROM1 jobs passing on a single host CPU, the two four-worker waiting PSS totals were 158.27 and 158.09 MiB, ACK-held 168.23 and 168.34 MiB. Parked 250 ms checks observed zero additional worker CPU ticks in both waves. This is not a production parent qualification.

## Reproduction

    sha256sum -c SHA256SUMS
    make source-core-check CPY_SOURCE_ARCHIVE=/path/Python-3.13.5.tar.xz CPY_SOURCE_WORKDIR=/path/fresh-workdir
    port/link-dev11.sh /path/fresh-workdir
    python3 tests/python_rom1_bios3_check.py /path/qemu-umi /path/umi-bios.bin build/dev11/python-guest.bin --rom-dir build/dev11/rom1

Or use the saved commissioning/dev11/python-guest.bin and commissioning/dev11/rom1 as paths. The fixture accepts --core, --negative, --fault architecture, --fault export, --no-entropy --cpu qemu64, and --accel kvm (dev11 KVM not tested here). Linux taskset can restrict the full fixture to one allowed CPU. Original source tarball hash: 93e583f243454e6e9e4588ca2c2662206ad961659863277afcdb96801647d640. See README.dev10.md for existing core port and source build details. New source and exact final ELF/BIN, both independently compiled libraries and the pins are included. Prior commissioning packages and evidence retained.

## Outstanding
General ROM2 native dependency binding and CPython extension loading; library console log integration; authenticated/admitted personality catalogue and mapping attestation; direct hardware page fault tests; maintained UmiNativeHost qualification, Git/Autobuild. The previous dev10 independently passed KVM, but that qualification does not transfer to this new image. The fixture uses Linux SIGSTOP/SIGCONT and known fixed addresses; neither a new common ABI nor a production parent is asserted.
