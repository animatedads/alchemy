# Small heap fault probe results — 2026-12-15
Architecture Tom Dyer; implementation ChatGPT; host qualification Codex,
transcript supplied by Architect.

Fixed 40 MiB guest RAM, stock QEMU KVM, separate diagnostic ELF:
- 16 MiB heap: 8/8 PASS, no recorded fault, /tmp/umi-pool-bgpq37gd/build/mi-pool.
- 8 MiB heap: all four fault during RexxStart, vector 13 (#GP), error 0,
  CR2 0, RIP 0x7dedc7, within MapBucket vtable object starting 0x7ded00.
  Evidence /tmp/umi-pool-xzfk2zgm/build/mi-pool. Bad control-flow target is
  suspected, not its cause. CR2 is not meaningful for #GP.
- 4 MiB heap: all four fault during RexxStart, vector 6 (#UD), error 0,
  RIP 0x52f633, deliberate ud2 in Interpreter::logicError(char const*).
  Evidence /tmp/umi-pool-e2nha110/build/mi-pool. QEMU exit 109.
  REXX_START free arena reported 0x3edfc0 = 4,120,512 bytes.
Both failures after completed constructors; neither reaches REXX_RETURN.
The original archive is unchanged. No OOM diagnosis yet. Fault addresses are
specific to these exact diagnostic builds, not production symbols or offsets.

## Boundary sweep
New mi-pool-test.py accepts each integer heap size 4..64 MiB (default 64).
At fixed RAM40, try heap12, then 10/14 as indicated by results; repeat near
transition, all four job classes both waves. Do not assume monotonic behaviour.
Keep --fault-probe --diagnostic-exit and raw evidence. No automatic escalation.

## Observe the exact failing image, not a replacement allocator
debug-small-heap.py uses the existing private build directory and one square
fixture. It starts QEMU with private Unix-domain GDB socket, no network.
GDB resolves exact symbol entries and explicit return sites from ELF/objdump.
Records observed Heap::allocate and resize null returns, segment requests,
logicError entry registers and bounded message candidates, and fault frame.
This is a diagnostic, not a proof of allocator coverage: inlining, tail calls,
stack changes and debugger support can limit observations. A zero-size resize
may legally return null. Do not infer OOM solely from a null return.
No source-level unwinding guaranteed. No ELF edits, no job data beyond fixture.
Host Python is commissioning-only.

```sh
python3 -m py_compile debug-small-heap.py small-heap-gdb.py
python3 debug-small-heap.py /tmp/umi-pool-bgpq37gd --accel tcg
python3 debug-small-heap.py /tmp/umi-pool-e2nha110 --accel tcg
python3 debug-small-heap.py /tmp/umi-pool-xzfk2zgm --accel tcg
```

Start with control, then failures. If exact KVM behaviour differs from TCG,
run explicit --accel kvm and report any GDB limitations. Record GDB log, sites,
fault log, ELF SHA256 and observed logicError message / null allocation sizes.
No fallback, no production changes. GDB may exit nonzero on normal remote
disconnect; job result and QEMU exit independently validated.
Candidate tools untested here; no acceptance claim.
