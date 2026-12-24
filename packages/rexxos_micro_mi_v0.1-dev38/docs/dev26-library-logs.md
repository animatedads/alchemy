# Dev26 — library-specific timestamped console logs

Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI: Claude.

Every admitted native library has its own logical diagnostic slot `logs/library/<manifest-name>`, separate from `logs/umi` and `logs/job`. These are private append-only buffers, not ordinary file slots. The immutable library manifest and the log catalogue must use the same library identity/order. Library name, artifact digest/version, parent MI, residency, generation and job/attempt association belong to the parent's collection metadata. The adapter does not authenticate native code or establish an isolation boundary within one guest.

## Console contract

An approved call wrapper obtains a `LibraryLogContext` for the library and current invocation and passes the callback `umi_library_console(context, fd, bytes, length)` to the library (C ABI, 1 on success, 0 on rejection). `fd=1` stdout; `fd=2` stderr. Each chunk is recorded immediately, including binary NULs and partial lines. No global current-library variable, no host file or terminal. The context must remain valid for the call. Generation/invocation mismatches are rejected. Native code is trusted; this is attribution for cooperative modules, not protection from malicious native code. The two ROM1 fixture libraries receive the sink as an explicit parameter, so they have no unresolved imports. General `printf`, `fprintf`, libc stdout, OpenSSL BIO and database diagnostic callbacks require their own integration with this sink; they are not intercepted automatically.

## Record format

Each little-endian record has a 32-byte fixed header followed by exactly `length` bytes (not NUL-terminated):

| offset | type | meaning |
|---:|---|---|
| 0 | u64 | monotonic microseconds since generation clock origin |
| 8 | u64 | invocation, or zero outside an active attempt |
| 16 | u64 | strictly increasing per-library record sequence |
| 24 | u32 | console stream (1 or 2) |
| 28 | u32 | payload length |

The log writer calls the supplied clock for every accepted record. Missing/failed or backwards time is not silently replaced with a made-up timestamp: the chunk is dropped and counted. Equal microsecond values are allowed. The parent should capture an authoritative UTC/monotonic anchor per generation, retain the raw clock values, and label derived UTC times accordingly. There is not yet a production clock/UTC-anchor integration. Tests use a deterministic clock callback; no calendar-time accuracy claim. Per-library sequence disambiguates records sharing a timestamp in that library; no total ordering across libraries is promised for equal timestamps.

## Collection and retention

32 library slots maximum, 16 KiB per slot including record headers (512 KiB total fixed payload storage if adapter linked). No automatic overwrites or silent truncation. A dropped whole chunk increments saturating per-slot dropped-record and dropped-payload-byte counters. A full slot does not stop other slots. View is unavailable while an invocation is active. The parent/guest export path must quiesce relevant producers, make a stable private copy, validate record lengths, identity and ordering, then acknowledge explicit clear with the last sequence. Clearing wipes the buffer and drop counters, not the sequence/time history. Logs may contain multiple invocations until cleared; starting a new job does not reset library logs. Existing job and runtime log slots are unchanged, and do not yet use this timestamped format. The same clock convention should eventually apply across all log families.

No shared log memory offset or new wire ABI is assigned here. Live/after-crash export, parent persistence and parent-defined retention remain future work. No raw log payload is automatically transmitted beyond the guest. Parent applies the same residency and authorization policy as job data; do not log secrets or raw key material. A crashed guest may lose uncollected logs; parent-side snapshots must be treated as partial diagnostics, never committed work results.

## Reproduction

`make native-rom-check UPSTREAM=/path/to/verified-r13938`

Two real PIC ELF fixtures export console emitters. Both ASan/UBSan and standalone no-libc harnesses exercise 100 attempts with 100 records per library per attempt (20,000 timestamped records in each environment), startup records, two additional attempts testing retention without collection, binary payload, stdout/stderr, monotonically increasing timestamps, stale contexts, clock failure, exact-capacity and overflow accounting, and clearing. Original file hashes verified unchanged. No QEMU mapping, real interpreter, Foreign Runtime or ordinary library stdio integration. `make -j4 all check` and `make eh-check` passed; native kernel and previous link census unchanged (74 strong undefined in dev24). See evidence/dev26.
