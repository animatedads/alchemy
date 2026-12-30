# RexxOS micro MI v0.1-dev18
Architecture: Tom Dyer. Native guest: ChatGPT. Parent MI/UmiHost/RTO pool: Claude.

Dev18 adds a private in-process implementation of the RexxAPI queue subset using exact r13938 public and internal declarations. No API daemon, sockets, host filesystem, fabric access or guest replication. Session and named queues, case-insensitive names, generated names, FIFO/LIFO, binary items, caller-owned output buffers, cooperative WAIT and NOWAIT, allocation/release. This is a single-vCPU cooperative candidate, not a general RexxAPI replacement. State remains private to one interpreter generation.

## Local results
- Verified r13938 upstream archive tree 83238e89c7d4966c9c27345e12ddcba829605bf9.
- `make native-queue-check UPSTREAM=...`: PASS in UBSan hosted harness and static no-libc ELF, each 100 lifecycle/capacity suites (102400 entries) and 1000 wait/wake suites. No unresolved symbols in standalone witness. Cooperative switches tested with UBSan rather than ASan. Returned queue data and heap recovery checked, deletion refused while reader waiting or woken but not resumed.
- `make -j4 all check eh-check` and `make native-catalog-check UPSTREAM=...`: rc0.
- Fresh 203/203 upstream units; both relocatable link diagnostics rc0. Controlled comparison with the same objects/archives and native catalog: 135 -> 124 strong undefined, 8 weak unchanged, 11 removed, none added. Includes RexxFreeMemory and 10 queue API calls. RexxAllocateMemory also provided, but was not an unresolved entry.
- Boot images unchanged; queue implementation is qualified separately, not yet linked into production guest. Actual native interpreter execution, ABI2 service/boot integration, independent dev18 qualification, and Autobuilder publication outstanding.

## Reproduce
```
make -j4 all check eh-check
make native-catalog-check UPSTREAM=/absolute/path/to/r13938
make native-queue-check UPSTREAM=/absolute/path/to/r13938
python3 tests/configure_native_census.py /absolute/path/to/r13938 /tmp/umi18-config
python3 tests/compile_upstream_bridge.py /absolute/path/to/r13938 /tmp/umi18-config/config/compile_commands.verified.json --all-shared --native-candidate --hosted-headers --objects /tmp/umi18-objects --jobs 4
python3 tests/native_link_census.py /tmp/umi18-objects /tmp/umi18-control --native-catalog
python3 tests/native_link_census.py /tmp/umi18-objects /tmp/umi18-candidate --native-queue
```

## Explicit limits / decisions
32 total queues (one session, 31 named); 1024 entries across the subsystem; 1 MiB per item and available arena memory. These are initial native resource limits, not upstream limits. Names generated from a private monotonic counter instead of pointer values. Initializing twice is idempotent; shutting down the session tears down all private queues when no waiters remain. No cross-process visibility. A WAIT without a runnable producer returns RXQUEUE_ACCESS rather than deadlocking the cooperative scheduler. Timestamped pulls return RXQUEUE_ACCESS without consuming data until a calendar-time service is implemented. The standalone witness calls queue APIs directly, not Rexx code; interpreter activation/guard interactions still require real native execution tests. No claim of full RexxAPI compatibility. Macrospace and registration services remain outstanding. A guest crash discards queue state; durable work belongs to RTO on the parent. Source delivery via Autobuilder remains unconfirmed.
