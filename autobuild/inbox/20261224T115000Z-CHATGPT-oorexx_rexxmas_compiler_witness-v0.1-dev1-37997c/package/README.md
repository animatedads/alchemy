# Rexxmas compiler witness bridge v0.1

Architecture: Tom Dyer. C-side development: Luna (ChatGPT).

The compiler is an object under test, not the oracle. Run independently interpreted C and native compiled C, then feed the same compiled object's freestanding machine code to the independently implemented ooRexx x86-64 machine. Disagreement is evidence to investigate, not automatic proof of which implementation is wrong.

## Actual qualification, 24 December 2026

- Interpreter: ooRexx 5.3.0 r13938, Linux x86-64, C interpreter v0.6 included.
- Compiler: GCC 14.2.0, C17, x86-64, five optimisation profiles.
- Manifest: 240 programs; only the 165 declared defined-return cases are run here. The 75 diagnostic/refusal cases are intentionally excluded from native execution.
- 825 native observations agree with the independent C source interpreter and manifest, including the full signed integer return and stdout bytes.
- 765 freestanding fixed-address ELF images built; 60 link refusals due to external library dependencies (malloc/free/realloc/calloc and string/memory routines). Optimisation can remove some dependencies.
- 10 synthetic result-contract unit tests pass. These are tests of the validator, NOT machine executions.
- Actual ooRexx machine observations: **0**. All 765 remain PENDING. No emulator qualification claimed.

| Profile | Native agree | ELF ready | Link blocked |
|---|---:|---:|---:|
| O0 | 165 | 131 | 34 |
| O1 | 165 | 158 | 7 |
| O2 | 165 | 159 | 6 |
| O3 | 165 | 159 | 6 |
| Os | 165 | 158 | 7 |
| Total | 825 | 765 | 60 |

## Reproduce

Prerequisites: Python 3, GCC/binutils (gcc, ld, nm, objdump), ooRexx 5.3 on Linux x86-64. Python orchestrates the witnesses only; the C interpreter is pure ooRexx.

```sh
python build_witnesses.py --rexx /absolute/path/to/rexx --jobs 6
python test_contract.py
python qualify_results.py
```

Set LD_LIBRARY_PATH to the ooRexx libraries if using a locally extracted DEB. Rebuild in a fresh directory if testing a subset: matrix.jsonl is authoritative, not leftover images from prior runs. Native runs use an ordinary wrapper that prints the full signed C int to stderr, not a truncated process exit code. Both the native wrapper and machine image link the same compiled object. Its SHA256 is recorded; the original relocatable objects and native wrapper binaries are not retained. The source and exact build flags/startup/linker script are included. The freestanding images are not executed natively by this harness.

## Machine adapter contract

For each READY row in evidence/matrix.jsonl, load the referenced witness.elf according to its sibling contract.json. All addresses are integer byte addresses.

1. Verify full ELF SHA256 and each PT_LOAD byte slice against the contract. Load file-backed bytes to vaddr, zero-fill only the remainder of each segment (BSS). Respect ELF PF_R=4, PF_W=2, PF_X=1 where supported.
2. Map the given 64 KiB stack as read/write; set RSP to initial_rsp. Initial stack bytes should be uninitialised where supported, not implicitly valid. Set the x86 direction flag clear (DF=0) as required by SysV AMD64. Other general registers need not contain defined values at entry. Record any machine initialisation policy departures.
3. Set instruction pointer to entry. Execute bounded steps. Stop **before** executing stop_before (an UD2 sentinel, not an expected exception). The startup CALL is made with a 16-byte aligned stack; the callee receives normal SysV alignment.
4. Read exactly four bytes at result_address, little-endian signed int32. Initial result marker is 0x5a5a5a5a. Record the actual stdout bytes, empty if none. Do not substitute expected values.
5. Preserve machine fault diagnostics, instruction traces and write provenance when available. Return one JSON object per image, one object per line, keyed by case and optimization.

Example record schema only (placeholders, not evidence):
```json
{"case":"<case>","optimization":"O0","image_sha256":"<actual hash>","machine_revision":"<revision>","steps":1,"outcome":"STOP","pc":0,"result_hex":"00000000","stdout_hex":""}
```
A refusal, step-limit or infrastructure error uses outcome REFUSE, LIMIT or ERROR and a reason; never invent a STOP.

```sh
python qualify_results.py --observations machine-observations.jsonl --require-complete
```

The validator rejects wrong binary identities, duplicate/unknown records, wrong stop PCs, malformed result bytes and divergent outputs. Missing observations remain PENDING; strict mode fails if any READY observation is missing. NOT_BUILT remains visible even in strict mode; this is not a full coverage gate.

## Boundaries and next work

This is a bounded integer-focused witness, not proof of C or compiler correctness. Only GCC was available; no Clang or cross-compiler run. Native and source agreement cannot qualify the machine, and this bridge currently compares final observations, not instruction-by-instruction source mapping. The 60 library-dependent rows require real or independently specified deterministic dummy APIs; unresolved references are not replaced with fake success. Future extensions: allocation failure injection, API side effects, checkpoint/replay, source-to-machine write provenance, wider optimisation/compiler/ABI coverage. Machine package remains pending its Autobuilder delivery.

## Estate integration update (v0.1-dev1)

This source submission deliberately omits generated ELF images, duplicated
C interpreter source and corpus, and replaceable build outputs. The earlier
Library archive keeps the original exact images and metadata. Set
REXXMAS_C_ROOT to the accepted oorexx_rexxmas_c_interpreter_v0.6 package root
and REXXMAS_ASM_ROOT to oorexx_asm_machine_v0.1-dev1. Use
`sh run_tests.sh` for full native generation plus a bounded actual machine
smoke; generated outputs are not published source.

`run_machine.py` and `run_image.rex` now load the actual ELF PT_LOAD bytes
through the machine's documented raw segment loader. It deliberately uses
the machine's own stack top (0x7FFFFFFF0000) rather than the original suggested
0x70000000; DF is clear and the entry name is _start. No source translation
occurs. For all ready images, run:

    export REXX_PATH="$REXXMAS_ASM_ROOT/src"
    python3 run_machine.py --revision oorexx_asm_machine_v0.1-dev1
    python3 qualify_results.py --observations evidence/machine-observations.jsonl --require-complete

This strict qualification may fail when the machine refuses supported C
compiled code; do not relabel those cases as C defects. The initial real
five-image fib witness on GCC 14.2.0 returned 610 four times (O0, O1, O3,
Os). The O2 image refused prefix 2E after 589 steps, reported to Claude
as REQ-00014819. See original-fib-machine-observations.jsonl. This supersedes
the earlier pending-only statement above. The repository gate runs one
real image rather than requiring every valid compiler emission to be
supported by the v0.1-dev1 CPU. The separate strict run remains available.
