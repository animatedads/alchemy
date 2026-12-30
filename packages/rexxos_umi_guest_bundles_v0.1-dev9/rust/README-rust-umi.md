# rust-umi — freestanding Rust µMI personality

Architecture follows the frozen uMI baseline (BIOS 3 + directional banks).
Transport matches `bank-entry.cpp` at commit 94a8b8e.
Workload is native Rust (FNV-1a over the request frame), not a Java interpreter.

## Layout

- `src/boot.S` — 32-bit entry at 0x400010, long mode, map 4 GiB banks (same pattern as Java uMI)
- `src/bank.rs` — UMIBNK01 / UMIBRD01 / UMIIN001 / UMIOUT01 / UMIWIRE1 transport
- `src/work.rs` — native job; result text + job log in parent envelope
- `src/stubs.c` — freestanding memcpy/memset/bcmp
- `link.ld` — load 0x400000, entry 0x400010
- `guest.elf64` — prebuilt guest (rebuild with `./build.sh`)

## Response envelope (UP + 2 MiB)

```
UMIOUT01
gen, inv
status=0, program_rc=0
result_len, count, outlen(=log length), errlen=0
reserved 16 bytes
result_text || log || export
```

Parent collect reads result then log at `body[64..]`.

## Build (crate + rustc only, no rustup)

```sh
./build.sh
```

Produces `guest.elf64` with entry 0x400010.

## Smoke evidence (this tree)

QEMU exit 33, status/program_rc 0, result = FNV-1a of frame,
log starts with `JOB LOG` and includes source/gen/inv/fnv, wire length matches.
