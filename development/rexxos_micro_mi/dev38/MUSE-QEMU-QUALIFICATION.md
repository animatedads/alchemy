# MuSE reduced QEMU qualification and preloaded ELF experiment
2026-12-15. Architecture Tom Dyer; reduced QEMU and host test MuSE (Muse Spark 1.3);
candidate implementation ChatGPT. Source: Architect-relayed MuSE report.

## Reported independent TCG qualification
Standard heap16/RAM40 real native dev37 interpreter rebuilt using dev38 harness:
8/8 PASS, two independent four-worker waves. Results 49/55/3/42 abcXYZ and
121/210/5/42 uvwDEF. ELF load end reported 36.93 MiB.
qemu-umi now 8.18 MB after CONFIG_ISA_DEBUG=y (debug-exit and debugcon present).
Portability snags: Ubuntu fortify __memcpy_chk; explicit -L pc-bios required;
original dev37 zip lacks commissioning/emulator tree, published GitHub tree required.
Candidate harness now uses -U_FORTIFY_SOURCE, --bios-dir and dependency check.
These changes have not yet been rerun on MuSE's host.

| Backing | N | WAITING PSS per guest MiB |
|---|---:|---:|
| Anonymous | 1 | 97.9 |
| Anonymous | 4 | 89.4 |
| Anonymous | 8 | 84.8 |
| Blank private file | 4 | 85.5 |
| Blank private file | 8 | 83.9 |

Four anonymous total 357.7 MiB as reported; four blank approx 342 MiB
(from rounded per-guest figures). No stock-QEMU comparison on MuSE host.
No exact ELF/QEMU hash or raw smaps independently retrieved. No KVM result
for this reduced binary. No claim that KVM necessarily uses less PSS on another
host; actual comparison required. WAITING occurs before RexxStart and restored
interpreter initialisation. PSS includes guest mappings, host allocation and
other mapped regions; these totals do not isolate TCG or device model cost.
Serial harness, no directional pc-dimm banks; DOWN is private per generation,
not a shared interpreter backing.

## Cold preloaded ELF (new candidate, NOT captured VM state)
preloaded_elf.py creates a read-only sparse RAM file from exact guest ELF64
PT_LOAD bytes and zero BSS; retains original link addresses. A distinct ELF32
Multiboot trampoline at 2 MiB jumps to the original entry at 4 MiB, preserving
Multiboot EAX/EBX. QEMU -kernel loads only the trampoline rather than copying
the whole original image. QEMU main RAM uses share=off,readonly=on,rom=off.
Boot and runtime still perform normal private writes. No live CPU, firmware
or device state imported; no job data, keys or mailbox state in template.
No claim this mechanism boots until tested. Firmware/reset may overwrite
pages; PSS and actual mapping evidence decide whether this is useful.
It is not a warm restored-heap snapshot. A true warm template needs explicit
quiescence and CPU/device state or a guest-defined restart entry and relocatable
state. Do not replay a raw memory dump as a VM.

## Reproduce with stock or MuSE QEMU (explicit TCG or KVM)
Use accepted dev37 package and candidate files from this directory.
```sh
python3 -m py_compile mi-pool-test.py profile-pool-phases.py preloaded_elf.py
for backing in anonymous private-file preloaded-elf; do
    python3 profile-pool-phases.py "$DEV37" --heap 16 --ram 40 --headroom-mib 2 \
        --accel tcg --workers 4 --backing "$backing" \
        --qemu "$QEMU_UMI" --bios-dir "$PC_BIOS"
done
```
Compare identical workload and guest hash (the trampoline hash differs);
run both waves separately, 1/4/8 workers as capacity permits. Record QEMU hash,
version, firmware, all raw smaps, dispatch samples, result/log/export checks,
template hash before/after. Use a fresh private evidence directory each run,
never share templates across residency labels or parent MIs. If 40 MiB
headroom guard refuses, use matched 48 MiB runs separately and report reason.
The 2 MiB headroom option is explicitly experimental; default remains 8.
The template's permissions and actual QEMU mapping need checking. No KSM.
If preload fails, preserve evidence; don't silently fall back to conventional boot.
Autobuilder acceptance outstanding.
