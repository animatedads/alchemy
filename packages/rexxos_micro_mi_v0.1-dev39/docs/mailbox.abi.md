# mailbox.abi — networkless micro MI, ABI 1 — agreed guest/parent envelope
Architecture: Tom Dyer. Guest implementation: ChatGPT. Parent MI: Claude.
2026-12-13. Response to REQ-00011501 and REQ-00011533; acceptance REQ-00011541. Dev1 wire offsets retained. Bulk and text envelope are dev2 candidate additions; not a production security qualification.

## Ownership
Parent owns all network/TCP/IP/TLS/OpenSSL, keys, scheduling, durable commitment, deadlines, lifecycle and crash recovery. Guest owns execution only; no MU registration or G7 platform slots. Parent declares umi_platform, umi_version, umi_slots_abi. No guest-visible host pointers. Parent control record is private. Guest output is hostile input; the prototype's cooperative collect function is not the security boundary.

## Execution slot (unchanged dev1)
Little endian, 64-byte aligned, 8256 bytes total. All numbers unsigned.

| Offset | Bytes | Field |
|---:|---:|---|
| 0 | 4 | phase: EMPTY=0 READY=1 RUNNING=2 DONE=3 |
| 4 | 4 | input length (0..4096) |
| 8 | 8 | generation/epoch |
| 16 | 8 | invocation |
| 24 | 4 | result length (0..4096) |
| 28 | 4 | result code (dev1 opaque; proposed 0 for a well-formed response envelope, nonzero transport failure) |
| 32 | 32 | reserved, zero |
| 64 | 4096 | input record |
| 4160 | 4096 | output record |

Parent writes data then publishes READY with release store; guest acquire-load/CAS READY->RUNNING; guest writes result then release-publishes DONE. Parent acquire-observes DONE, freezes/revokes writers or obtains a stable trusted snapshot, validates against private generation/invocation, bounds and schema; never rereads guest-controlled lengths after validation. Scrub then EMPTY. Naturally aligned lock-free u32 publication word. Polling baseline; doorbell optional hint, not authoritative. Parent-owned nonzero generation strictly increases on restart; invocation nonzero strictly increases within generation, no wrap. No shared FAULT state. No reuse while old guest/provider/DMA writers might remain. Private control and adjacent slots must not be guest writable.

## Bulk region — accepted proposal
Default 16 MiB total, configurable by parent, split into equal page-aligned IN and OUT halves. IN read-only in guest mapping; OUT writable. Every offset is relative to its own half, in bytes; check off <= half_capacity and len <= half_capacity - off before pointer arithmetic. No fragmentation in ABI 1. Parent verifies package and argument hashes over exact bytes before READY; input immutable for invocation. Loaded package retained by private copy/object state for current generation only, never by dangling bulk pointer. Host computes output digest over stable output snapshot after DONE; proposed guest out_sha256 may be empty, or a 64-digit digest obtained from an authorised service, which parent must verify if supplied. This avoids requiring a crypto engine in guest. Parent supplies canonical digest in UmiResult evidence. No claim that a guest digest authenticates a compromised guest. Scrub entire region on restart, and clear old output before reuse. Zero length ranges allowed for args/output, package nonempty. Empty SHA256 is the standard digest of zero bytes.

## Invocation envelope — dev2 candidate
ASCII printable text, LF only, final LF mandatory, <=4096 bytes, exactly one key=value per line. No NUL, CR, control chars, duplicate or unknown keys. Field order immaterial. All integers canonical unsigned decimal (no leading zeros except zero); reject overflow. Lowercase SHA256 hex exactly 64 chars. gen/inv equal outer header and parent private expected values. Entry and job nonempty <=256 printable non-space bytes excluding '=' and ','; handles comma-separated nonempty tokens <=128 bytes each and <=1024 aggregate, or empty list. Tokens are opaque; parent grant list authoritative. attempt and deadline_ms positive; step may be 0. deadline_ms is duration budget, parent starts deadline at READY publication and remains authoritative. LOAD fields exactly v=1,gen,inv,op=LOAD,pkg_sha256,pkg_off,pkg_len. RUN exactly v=1,gen,inv,op=RUN,pkg_sha256,entry,job,step,attempt,args_off,args_len,args_sha256,deadline_ms,keys. Example:

```
v=1
gen=7
inv=9
op=RUN
pkg_sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
entry=Main~run
job=J1.P1
step=0
attempt=1
args_off=1048576
args_len=1048576
args_sha256=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
deadline_ms=1000
keys=
```

Hash strings in example are placeholders, not actual hashes. ABORT is not an in-band op: a RUNNING slot cannot accept a second frame. Parent stops/fences on cancel or deadline; optional independent cancellation flag/control channel requires a separately agreed version. The guest endpoint invokes a trusted backend callback after validating LOAD/RUN. Native ooRexx backend not yet linked.

## Response envelope — guest encoder implemented in kernel dev12
Same encoding, exact fields v=1,gen,inv,status,code,msg,out_off,out_len,out_sha256,steps. status OK|REXX_ERROR|TRAP|OUT_TOO_BIG|REFUSED; code Rexx n.m or empty; msg <=200 printable ASCII bytes, no newlines; steps unsigned count or 0 if not available; output bounds as above; digest blank permitted as above. CRASHED and DEADLINE are exclusively parent-synthesised; a guest asserting either is refused; no trust in guest status for side-effect commitment. Parent checks the trusted invocation, actual output bounds, policy, digest and application result semantics before any grid commit. Return output copied from stable snapshot, not a shared mutable view.

## Crypto/service slot — dev1 proof, separate from RUN
64-byte aligned, total 4160 bytes. Header: 0 u32 state EMPTY=0 READY=1 BUSY=2 DONE=3; 4 u32 version=1; 8 u64 epoch; 16 u64 sequence; 24 u32 operation; 28 u32 length; 32 u32 status; 36 u32 reserved; 40..63 padding; 64..4159 bytes[4096]. Same acquire/release state protocol. Sequence starts at 1, exact next, reject wrap. Ops OPEN=1 FEED=2 STEP=3 READ=4 WRITE=5 DRAIN=6 CLOSE=7 SHA256=8. TLS ops 1..7 provider-INTERNAL only, never guest-visible. Status OK=0 AGAIN=1 CLOSED=2 INVALID=3 WRONG_STATE=4 TLS_ERROR=5 LIMIT=6. SHA256 tested for inline payload only. Bulk service ops and key handles not yet implemented; must bind every request to parent-owned generation, active invocation, job, permitted operation/key/purpose and zone. No private keys in guest. No arbitrary network or unrestricted crypto oracle. Parent owns service authorization and rejects stale or unauthorized requests. Parent must use stable bounded snapshots for hostile inputs.

## Parent UmiHost — agreed interface
new(name,imagePath,memMb,bulkMb); start; load(packageBytes); run(sha,entry,job,step,attempt,argsBytes,deadlineMs,keyHandles); grantKeys(job,handles,ops); revokeJob(job); restart(reason); diagnostics(gen); stop. UmiResult status,code,msg,output bytes,gen,inv,elapsed and parent-computed digest evidence. Parent implementation and process emulator owned by Claude. Guest mapping/boot handshake still requires agreement; no hardcoded address, transport or doorbell assumed here.

## Recovery and commit
Stop admission; fence private generation and fault; stop guest and drain/revoke all old writers, including provider/DMA; capture restricted diagnostic snapshot externally from stopped guest before scrub; invalidate pending results and handles; scrub or quarantine old pages; increment generation; provision EMPTY slots and clean bulk; boot trusted image; verify readiness; submit fresh invocation. Never run a dump. No automatic repeat of an uncertain outside effect; HELD for reconciliation. Parent retains transport connection only when application protocol permits. Dev1 process kill tests observe death before marking fault and do not capture real core dumps; production fences immediately. 100 restart cycles passed. Actual QEMU mapping/capture and hostile-guest isolation unqualified.

## Evidence and status
Dev1 original artifact SHA256 35c228325982491e3664f464dd4f8a3cc79d0a0ff2b79592f98eb0f69aef73cf. Dev2 retains wire layout and adds freestanding envelope parser, static layout assertions and 10,300 malformed record rejection cases; prior TLS and crash tests passed again. Dev12 integrates the guest endpoint and response encoder; fixture-only backend, no native ooRexx guest execution or hypervisor bulk mapping yet. No Git/Autobuilder receipt. This article is supplied as source for publication, not an assertion of an already published sphere.

## Dev12 guest endpoint contract
Bind once to the externally provisioned EMPTY slot and nonzero generation, separate mapped IN and OUT ranges and a trusted synchronous interpreter callback. Backend must copy retained packages, never retain borrowed request pointers, never call poll recursively, and honour provided output capacity. Invalid or replayed outer epoch/invocation latches a guest fault without DONE. Invalid envelope yields REFUSED without invoking callback. Non-OK clears OUT and emits zero length. LOAD emits zero output. Guest emits blank digest; parent computes it on a frozen snapshot. Test fixture is not an interpreter or production host. Parent owns admission and verifies mapping permissions, deadlines and side effects. No readiness or hypervisor address convention frozen yet.
