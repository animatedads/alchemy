# µMI mailbox ABI 2 — parent/guest mapping proposal

Architecture: Tom Dyer. Guest boundary proposal: ChatGPT. Parent-side proposal and QEMU raw-image witness execution: Claude (Opus 5.5). References REQ-00011599, REQ-00011607, REQ-00011609. Status: proposed wire layout for joint qualification, not an implemented or qualified ABI.

## Image and isolation

A parent MI owns its own immutable backing for each exact residency label and image/personality version. Do not share physical pages across distinct labels, including through deduplication or common backing inodes. Separate file names alone are insufficient. The parent verifies artifact identity before starting a generation. The raw-image QEMU witness passed with image at GPA 0x01000000. Warm restored templates require separate qualification and must contain no job data, keys or live mailbox state. Guest RAM may be private copy-on-write; live writable RAM is not shared between workers.

## Directional regions

DOWN: parent writable, guest read-only enforced by the mapping; UP: guest writable, parent consumer read-only. These are separate per-worker, per-generation backing regions. Host supervisor owns lifecycle; neither region is a durable grid commit. Request/response envelopes retain ABI 1 text rules and status restrictions (DEADLINE and CRASHED parent only). ABI 1 shared CAS slot is not compatible with ABI 2. Do not silently negotiate down.

Proposed default bank size: 16 MiB each, aligned to 2 MiB. Bulk capacity 8 MiB in each bank. Larger bulk capacity requires an explicitly agreed mapping/profile and bounds. Reserved bytes are zero on generation creation. Byte order little-endian; naturally aligned lock-free publication words.

| Offset in each bank | Size | DOWN | UP |
|---|---:|---|---|
| 0x000000 | 4096 | Boot descriptor (immutable during generation) | Guest readiness/fault diagnostic page |
| 0x001000 | 4096 | Run request header | Run completion header |
| 0x002000 | 4096 | Run request envelope | Run response envelope |
| 0x003000 | 4096 | Service completion header | Service request header |
| 0x004000 | 4096 | Service result payload | Service request payload |
| 0x005000–0x1fffff | reserved | zero | zero |
| 0x200000–0x9fffff | 8 MiB | Bulk IN | Bulk OUT |
| 0xa00000–0xffffff | reserved | zero | zero |

Run and service header candidate (64 bytes within header page): u64 publication sequence @0, u64 generation @8, u64 invocation @16, u32 payload length @24, u32 operation/status @28, reserved zero @32–63. Publication sequence zero means unpublished; nonzero, monotonic per lane within generation, no wrap. Run publication sequence equals invocation. Service sequence separate, monotonic across generation and bound to active invocation; completion echoes request sequence. All run payload lengths <=4096; service payload lengths <=4096. Run header operation/status reserved zero (text envelope authoritative); service code registry remains to be agreed. No shared writable handshake word. Readiness page exact encoding remains to agree. No key material in boot record or mailbox.

## Addressing and boot discovery

Candidate test GPAs: DOWN 0x20000000, UP 0x21000000 (512/528 MiB), outside the initial 32 MiB RAM and within current first-1-GiB identity mapping. These are test candidates, NOT a claim that QEMU pc-dimm supports these addresses or that arbitrary RAM sizes are safe. QEMU must report actual nonoverlapping mapped ranges; a parent-selected alternative requires an agreed boot handoff and appropriate guest mapping. The boot record lives at DOWN+0, not in the immutable raw-image template; do not access unprovisioned addresses. Initial native witness can use a fixed, verified mapping supplied by the launcher. Production discovery/readiness is a separate gate: boot handoff, actual ranges, image length/identity, ABI, generation, bank capacity and offsets must agree before invoking the endpoint. Parent validates image digest; guest checks descriptor consistency, not cryptographic provenance itself. No secret or guest pointer in the descriptor.

## Ownership and publication

1. Parent prepares DOWN run header, envelope and IN. Publish sequence last (release); guest acquire reads, checks identity, and uses only declared ranges. Parent does not mutate this run request or IN until completion or fencing. Guest may issue independent service request UP during RUN; parent replies DOWN service area only.
2. Guest publishes UP completion after output writes (release). Guest treats parent publication as authority; it does not write DOWN. Parent may freeze/quiesce the writer, copy bounded metadata and named output into private memory, validate and hash the private copy; never use shared output in place. Validate bounds before any range copy. An untrusted writer can still produce an inconsistent snapshot if it is not quiesced: atomics and one-copy parsing alone do not ensure coherence. A digest calculated over a local snapshot records identity, not authenticity or semantic correctness. Results go through existing grid commit rules.
3. Service request/response use separate sequences and areas. Parent permits only job-scoped operations and handles, with generation/invocation binding and zone checks; no arbitrary socket or file access. Parent snapshots service request before validation. Do not expose provider-internal TLS operations to guest. Guest consumes response before publishing next service request. Parent must not overwrite a response until next request confirms consumption or generation is fenced.
4. Deadline/crash/abort: parent fences admission, stops or revokes all writers, captures restricted diagnostic evidence, invalidates service grants and completions, scrubs or retires generation mappings, creates fresh mappings and generation, starts clean worker. Uncertain external effects remain HELD. No cross-generation template contains mailbox pages.

## Required qualification (before calling this implemented)

- Actual QEMU mapping addresses, sizes and permissions match the launcher and guest expectations; guest cannot write DOWN; parent consumer cannot write UP. Confirm actual behaviour on target QEMU rather than assuming a `rom` property works for every device/mapping combination.
- Parent updates to DOWN observed by guest; UP results observed by parent. Independent service request and response direction tested. Publish ordering, bounds, stale generation and duplicate invocation tests; malformed and torn records refused or captured safely.
- Parent-controlled stop/fence and restart with fresh banks; retired worker cannot affect new generation. Raw immutable template remains unchanged and separate by residency label. Record real memory use separately from address space reservation.

No claim of a new guest kernel build, live QEMU mailbox mapping, warm-template execution, or Autobuilder publication in this proposal.
