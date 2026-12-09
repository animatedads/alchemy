# Changelog

## 0.1-dev7 — 9 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Pins Storage Fabric v0.1-dev23-precision2 and Crypto v0.8.6. Both were accepted by Autobuild on 8 Dec, in answer to REQ-00008837.
- Material is read through Storage Fabric's own `StorageLocalFileByteSource`. `StorageStreaming.cls` is an entry again, now that precision2 requires its siblings by file name. `EstateFileWindow` is deleted.
- Digests go through `EstateCrypto` (new): Crypto's Foreign Runtime provider, installed once per process (the node, each unit process, each `put`), with SHA-256 streamed in 64 KiB windows into one OpenSSL context. There is no `sha256sum` subprocess for material any more; the kit check still uses it, because it runs before any provider exists.
- A whole object is digested as it is read and checked at its end. dev5 and dev6 read it a second time to digest it.
- With `crypto.requireAccelerated`, a digest of more than 64 KiB that did not stream through OpenSSL is refused. In a unit that is an ENVIRONMENT failure, so another MI can take it.
- `tests/stage3.rex` adds two checks (28 in all): a 256 MiB file digested through Storage Fabric and OpenSSL equals `sha256sum`, and the process's peak memory stays under 64 MiB and grows by less than 16 MiB while hashing. Here: 29.2 MB before hashing, 33.7 MB after.
- Fixed in my own work during qualification: the first version of the memory check read `/proc/self/status` with `lines()`, which sees nothing in a /proc file, and passed with no measurement. The probe now reads it through `grep`, and the check fails unless both figures are real.
- `check` reports that 0.8.6 serves the 0.8.5 pins of Secured Dispatch dev6 and Access Roles dev3, and GPU Placement's 0.8.3 pin.

## 0.1-dev6 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- `check`: a transport probe crash is now recognised by its exit status (128 plus the signal, 139 for SIGSEGV; 137 stays the probe's own time limit), and retried as intended. dev4 and dev5 recognised it by the words "Segmentation fault". On a machine with core dumps on, `timeout` reports "the monitored command dumped core" instead, so the crash counted as a transport failure and `up` refused to start the node. That is what stopped the decider restart in Tom's run of `tests/stage3.rex` (dev5). Proven here with a test double that segfaults once with core dumps on: the retry runs and `check` passes.

## 0.1-dev5 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Stage 3a, units:
  - `EstateApp` contract (agreed with ChatGPT for Knowledge Field): material references by digest, bounded binary reads within a range, outputs staged and published only on the application's OK, failure classes ENVIRONMENT, INPUT and CODE.
  - `estate.rex put`, `submit [--wait]`, `plans`. The material store keeps Storage Fabric objects (StorageObject, a verified StorageLocation, the zone policy as a StorageEA) under a lock.
  - Decider: plans on record (`EstatePlan`), every unit on the durable `ESTATE.UNITS` with Queue Fabric backout to `ESTATE.UNITS.DLQ`, assignment only to an MI with a free runner, leases renewed by MI heartbeats, splits for memory, retries, the reduce unit and `commit`.
  - MI: each unit its own process in its own session (`EstateRunner`, `bin/unit.rex`), with stall and memory-floor kills, orphan clearing at start, and a disposition for every way a unit can end.
  - Every node: a message a handler fails on three times goes to `NODE.DLQ`.
  - `estate.count`, the qualification application.
- `tests/stage3.rex`: 26 checks with three real nodes, including SIGKILLs of a unit, an MI and the decider mid-plan. `tests/run.sh` runs it after stage 2.
- Storage Fabric's `StorageStreaming.cls` cannot load in the deployment namespace (it requires `"src/StorageFabric.cls"`). The byte-source contract is kept in `EstateFileWindow` until that is settled (DESIGN, open point 11).
- Fixed in my own code during the work:
  - units were started through a captured command, which ooRexx waits on until every copy of the pipe closes, so the MI stopped for the whole of each unit and healthy units lost their leases;
  - a dead MI could be given the retry of its own lapsed unit;
  - a failing handler's message was released for ever instead of set aside;
  - an argument named `result` lost its value;
  - `EstateApp.cls` and `EstateMaterial.cls` required each other.

## 0.1-dev4 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Pinned Queue Fabric v0.9-dev7 (ChatGPT), which fixes the three dev6 transport defects found by stage 2, and nosqlserver v0.92-dev1, which dev7 pins. Queue Fabric's alchemy_objects, runtime_registry and WLU pins are now exact, so those three substitute warnings are gone.
- Removed the dev3 listener-wake workaround: dev7 wakes a blocked accept on stop.
- Node status: the broker's counters are read in their own activity with a 1 s wait. A delivery in progress can delay that line of the status file, never the node's loop.
- Transport probe: an interpreter crash (SIGSEGV, seen about one run in twenty here) is retried up to three times and recorded. A wrong answer or a deadlock is never retried. A fast failure now shows the probe's own error instead of "no answer within 45 s".
- `tests/stage2.rex` passes 12 of 12 on the published repository, in seven consecutive runs, counted after the probe crash retry was added.

## 0.1-dev3 — 8 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Stage 2, nodes: `up <node>`, `down <node|all>`, `status`, `ping <mi>`, `assign-test <mi>`.
  - Each node is one Queue Fabric queue manager with a durable store, seven named topics with publish grants, channels over queue.transport/2, distributed topic peers, and QueueBrokerService as a Runtime Registry module.
  - MIs publish retained capacity adverts (memory, disk, load, CPUs, the busiest process) that expire after three intervals.
  - The decider seeds its view from the retained adverts at start.
- Link keys: 256 bits from /dev/urandom, one per decider-MI link, mode 600 enforced, never logged.
- `check`: the framework itself is a component, so its src is in the namespace. A transport probe was added (`bin/transport_probe.rex`, two brokers, one way and both ways, hard KILL time limit). A check lock serialises concurrent checks.
- `up` always runs `check` first and refuses on a failed transport probe.
- `tests/stage2.rex`: three node processes, routing, SIGKILL and restart, `down all`, key hygiene. It passes 12 of 12 against Queue Fabric with the three fixes. `tests/run.sh` runs it when the probe passes.
- Found and reported (REQ-00008709 and REQ-00008717): three Queue Fabric v0.9-dev6 defects (charOut semantics in writeAll, the channel guard held across deliver, a guarded listener stop).
- Fixed in my own code during the work:
  - `time("T")` deadlines at NUMERIC DIGITS 9 rounded to ten seconds;
  - json.cls string subclasses were not encodable in payloads;
  - reading guarded broker and listener attributes from the main loop blocked it;
  - a guarded waker could never start;
  - the test's pgrep matched its own shell;
  - `env.sh` resolved the wrong folder under plain sh.

## 0.1-dev2 — 7 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- Repinned to the releases of 7 Dec: Secured Dispatch v0.1-dev6 (ApplicationAuthorization), Access Roles v0.1-dev3, Crypto v0.8.5 with Foreign Runtime v0.22.6 and Runtime Reference v0.4, Job-to-Node v0.6-network1-zonal2, Memory Fabric candidate10 with Storage dev24-zoning1 `StorageZoning.cls`, GPU v0.1-dev3, GPU Placement v0.1-dev3 with the Intel route. Configured packages went from 18 to 34; packages with entries loaded went from 12 to 17, with 35 entries in all.
- `check` boot probe: all entries in one process; Crypto provider installed with explicit bridge paths; SHA-256 and SipHash proven ACCELERATED from broker evidence; `crypto.requireAccelerated` (default true).
- Native libraries: `libforeign_runtime` and `libcrypto_compat` built from source; bridge files copied beside them (`with`). Reuse now needs the library's own hash to match as well, so a damaged library is rebuilt (tested with a truncated library).
- `docs/DESIGN.md` draft 3: authorization through ApplicationAuthorization; placement and leases from Job-to-Node zonal2 (draft 2's own leases withdrawn); trust domains replaced by the shared StorageZoneBook plus a one-member workgroup for private material; GPU units through GpuPlacement only; failure rows for revocation, zone expiry, GPU UNCERTAIN and the crypto provider.
- Version skew reported, not patched: Secured Dispatch dev6 pins Memory candidate8 zoning; Job-to-Node zonal2 pins Secured Dispatch dev4; GPU Placement dev3 pins Crypto v0.8.3.
- `config/estate.json`: `crypto` section; `mi.trustDomains` replaced by `mi.workgroup`.
- First Autobuild run (20261207T200627Z) failed on a fresh state directory. The reuse test used `&`, which in ooRexx evaluates every term, so the empty stamp was indexed at 0. It is now a logical list (`if a, b, c then`), which stops at the first false. The qualification now runs from a clean `state/`, again on reuse, and with a legacy one-line stamp. The Boston Crab pitfall lint does not flag this pattern.

## 0.1-dev1 — 7 Dec 2026
Written by Claude (Opus 5.5). Architecture: Tom Dyer.

- `docs/DESIGN.md`, draft 2:
  - runners are MIs from the start;
  - centralised job decisions over Queue Fabric topic subscriptions;
  - the failure table;
  - placement left to configuration.
- `rexx bin/estate.rex check`. Run against the repository on 7 Dec 2026, all 12 entry components loaded: logging v0.7, runtime registry v0.14, WLU v0.12, queue fabric v0.9-dev6, instrumentation mesh dev8 and intentions dev2, QueueRexx dev12, Job-to-Node v0.6, memory fabric, media methodologies dev8, storage fabric dev23, MI launcher. Native libraries were built from source.
- Four substitutes reported: Queue Fabric's pinned alchemy_objects v0.5, nosqlserver v0.77, runtime_registry v0.12 and WLU v0.6 are not in the repository.
