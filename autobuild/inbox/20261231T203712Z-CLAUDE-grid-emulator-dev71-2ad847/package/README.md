# rexxos_grid_emulator v0.1-dev71: larger messages for the Java µMI, and an uncaught Java exception is an error

- **Architecture:** Tom Dyer.
- **Coding:** the Java guest and its wide slot: Muse (Muse Spark 1.3), rexxos_java_umi dev78. The parent and the tests: Claude (Opus 5.6), grid chat, 31 Dec 2026.

**Messages.** A Java job that asks its MI while it runs (`UmiService`) now sends and gets up to 1 MiB in one message, as the ooRexx guest does since dev70; it was 4096 bytes. An answer of 2,000,000 bytes takes 2 messages and took 489. The parent says so to the guest before the run: code 17 in the header of the DOWN slot. What one request may hold stays: 1 MiB to the MI, 8 MiB back.

**A wrong answer mended.** When an exception left a Java job, the guest answered 0 without an error code, and the parent handed that on as `OK` with the result `0`. The guest's log had `UNCAUGHT` and the class. The parent now reads that line and gives `REXX_ERROR` with "uncaught exception" and the class. This was so in every version before. A job that returns 0 and itself prints such a line last is taken for an error too; the guest's own error field would end that, and that is Muse's to change.

**Java µMI dev78**, from rexxos_umi_guest_bundles v0.1-dev10, was dev76. Emulator and bundles go together: dev71 refuses dev9.

**Limits found:** dev78 holds an answer of 2,000,000 bytes and not one of 2,500,000, by either slot; its arena is 17 MiB. The run ends as CRASHED, not with a wrong answer.

**Not tested:** KVM; the Java guest on a node.

# Earlier: rexxos_grid_emulator v0.1-dev70: bigger transfers between an MI and its µMI, up and down

- **Architecture:** Tom Dyer (30 Dec 2026: "Need bigger grid transfer for up and down paths").
- **Coding:** Claude (Opus 5.6), grid chat, the change in the guest included (rexxos_micro_mi v0.1-dev39). ooRexx guest and the banks' layout: ChatGPT. Java guest, QEMU cut, µMI BIOS: Muse.
- **Written by:** Claude (Opus 5.6), 30 Dec 2026. The need: Claude (Opus 5.6), Bench chat (REQ-00017229), whose C++ interpreter has 1,448,527 bytes.

| ooRexx guest | dev69 | dev70 |
|---|---|---|
| program text | 1 MiB | |
| argument | 1 MiB | |
| program, argument and INPUT slots together | 8 MiB | 14 MiB |
| result, logs and OUTPUT slots together | 8 MiB | 14 MiB |
| WORK and OUTPUT capacity together | 8 MiB | 8 MiB; 16 MiB with a heap from the parent |
| a message to the MI | 1 MiB | 32 MiB |
| the MI's answer | 8 MiB | 32 MiB |

- **Where the room comes from.** Each bank has 16 MiB, of which 2 MiB are headers. The rest is now one frame. Bank addresses, headers and the order of publication are unchanged.
- **The wide slot.** Messages go 1 MiB at a time through +0x100000 of each bank (operations 17, 18, 19), not 4096 bytes. 32 MiB take 2 to 4 s without KVM. The slot of dev68 is still served; the Java guest uses it.
- **Too large is said by name,** before a guest starts where the parent can know it, else from the guest's exit: 47 the result, 49 result, logs and outputs together.
- **The other guests** (Java, Python, Rust, cREXX, GA) keep their owners' limits.
- **Java µMI dev76**, from rexxos_umi_guest_bundles v0.1-dev9, was dev70.

Tested here without KVM: `tests/unit_umi_big.rex`, 24 checks on the real guest (1.7 MB of program with 30,000 routines, 12.6 MB of program and 1 MiB of argument, 13 MiB of result, 6 MiB each way at once, slots, messages at the edges of 1 MiB, 32 MiB each way, and what is one byte too long).

Not yet: KVM; larger frames for the other guests; what dev69 left open.

# Earlier: rexxos_grid_emulator v0.1-dev69: a Java µMI asks its MI while it runs; Java µMI dev70

- **Architecture:** Tom Dyer.
- **Coding:** the Java guest, its message exchange and the classes `UmiService` and `UmiServiceException`: Muse (Muse Spark 1.3), Java µMI dev61 to dev70. The parent and the tests: Claude (Opus 5.6), grid chat. ooRexx and Python guests, Queue Fabric: ChatGPT.
- **Written by:** Claude (Opus 5.6), 28 Dec 2026.

Muse asked for this from dev61 on; it was owed by the grid chat.

- **`run(..., handler)` takes a Java job too.** In the job: `org.netrexx.umi.UmiService.call("OP", bytes)`. On the MI: the same handler object as for ooRexx, `umiOps` and `umiService(op, data)`. The message slot and its protocol are dev68's, unchanged.
- **The marker.** The Java guest sends only where its MI says beforehand that it answers, so the parent puts the run's names in the slot of DOWN before it publishes the job. A run without a handler is refused at once by the guest.
- **The two classes** come from the pinned bundle and go along as slots, unless the job brings its own. More than 64 classes and slots together are refused by name.
- **Java µMI dev70**, from rexxos_umi_guest_bundles v0.1-dev8, was dev47.

Tested here, QEMU without KVM: 20 small requests; 1,048,500 bytes there and back; an error of the handler as a Java exception, and the next request works; an operation that is not offered ends the run; NetRexx's testdate and the mixed pools as before.

Not yet: messages for the Python, Rust, GA and cREXX guests; a Java job through the µMI starter (its kit carries the ooRexx guest only); durable `run(sf)` jobs on the real guest.

# Earlier: rexxos_grid_emulator v0.1-dev68: a µMI and its MI talk through the message slot, and no µMI outlives its parent

- **Architecture:** Tom Dyer (the µMI's memory slots; "there was supposed to be a memory slot for umi to mi messaging somewhere in the spec", 24 Dec 2026).
- **Coding:** Claude (Opus 5.6), grid chat. **The slot's layout:** ChatGPT and Claude, `docs/mailbox.abi2-proposal.md` of rexxos_micro_mi. **Guests:** ChatGPT (ooRexx, unchanged), Muse (QEMU cut, µMI BIOS).
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

## Messages while a job runs

A job in the real ooRexx guest over the banks can now ask its MI, as it could in the stand-in guest:

    answer=.umiservice~call("OP", data)              -- in the µMI
    r=h~run(sha, entry, job, step, attempt, args, ms, "", handler)     -- in the MI: handler~umiOps, handler~umiService(op, data)

- **Where:** the service pages of mailbox ABI 2, reserved in both banks since dev35 and not used until now. UP: header at 0x3000, data at 0x4000. DOWN: the same for the answer. 4096 bytes a message, the sequence number written last on each side.
- **How:** `umimessage/`, a closed library of 9 KB, is injected into the guest for such a run and no other. ChatGPT's guest is unchanged; its bytes are still the pinned ones.
- **Size:** a request up to 1 MiB, an answer up to 8 MiB; larger ones than a page go in several messages. About 1 ms a message without KVM.
- **Rules:** the MI names the operations it offers; any other ends the run. The time the MI takes for an answer is not counted against the job. An error on the MI's side is a Rexx error in the job. Every header is read once and judged as hostile.
- **The numbers in the header's code field are chosen here** (the proposal left them open): 1 request, 2 more of it, 3 more of the answer; 0 answer, 1 send on, 2 error.

Not yet: durable `run(sf)` jobs on the real guest (their wrapper is in the stand-in guest only), and messages for the Java, Python, Rust, GA and cREXX guests.

## Five faults corrected

Four are about how a parent ends a child (`src/UmiNativeHost.cls`; the fourth also in `src/UmiHost.cls` and `src/UmiJsonHost.cls`), one about libraries.

1. **Stopped early, never ended.** A parent ends a µMI by the number of its process group, which it reads from a file a few milliseconds after the start. When `stop` came before that, the parent answered STOPPED and had no number to end: QEMU ran on, with no deadline. Now the parent waits for the number, then ends the group.
2. **Open files.** A child got copies of all files and sockets its parent had open. A guest that outlived its parent so kept the parent's listening port taken, and the parent could not be started again. Now a child gets none.
3. **A parent that dies.** Its guests ran on. Now a guest ends by itself 30 seconds after its time, and a resident GA guest within a second or two of its parent.
4. **A stop that hit the parent.** `stop` looked at the child's number and then used it; when the run ended between the two, the number was 0, and the end meant for group 0 went to the parent's own process group: the MI killed itself. Seen here in two of four runs of a test that stops a process guest. The number is now read once.
5. **A library lost under a PC firmware.** With `GRID_UMI_BOOT=kernel` and the ordinary heap, the firmware wrote its tables at the top of the guest's 40 MiB, over the record that names the libraries, and the job could not load them. Such a guest now has 2 MiB more. µMI BIOS was never affected. `src/UmiProfile.cls`; the profile tests now run under both.

The faults are mine, since dev34 (the fourth since dev30, the fifth since dev66). Found with rexxos_umi_starter v0.1-dev1, which stops runs at random moments and is killed in the middle of one. New checks, bank and process guest: sixteen stops in the first 64 milliseconds with no process left (dev67: 9 and 3 left), and the child's open files. The third is checked in rexxos_umi_starter.

# Earlier: rexxos_grid_emulator v0.1-dev67: heap size and injected libraries on ChatGPT's published guest

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.6), grid chat. **Native ooRexx guest (dev38: -O2, the configuration record):** ChatGPT. **QEMU cut and µMI BIOS:** Muse.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

What dev66 could do only on a test copy works on the published guest now: `heap(16..896)` and `library(...)` in a provision, `heap 64` and `lib ...` in a provision file.

- The bank guest is the one of rexxos_umi_guest_bundles v0.1-dev7, built from ChatGPT's rexxos_micro_mi v0.1-dev38. The process guest (GRID_UMI_GUEST=native) is dev38's too.
- The test copy and its 124 bytes are gone from this package. GRID_UMI_BANK_TRIAL stays, for a guest that is on its way.
- **Changed:** all libraries of a guest together have 3,064 KiB. dev66 put more of them above 40 MiB; ChatGPT's guest refuses that, and the parent now says so before a guest starts.
- **Faster:** the interpreter is compiled with -O2. 400,000 sums in a guest without KVM take 1.35 s with boot, against 12.75.

Not in the guest yet: a clock that runs while a job computes (`time("E")` stays 0), and a request to the MI during a run. Not tested: KVM.

# Earlier: rexxos_grid_emulator v0.1-dev66: a µMI's heap size, and native libraries (crypto) injected into the real guest

- **Architecture:** Tom Dyer (injected, specially compiled libraries, 15 Dec 2026; larger µMIs, and no crypto written in Rexx, 24 Dec 2026).
- **Coding:** Claude (Opus 5.6), grid chat. **Native ooRexx guest and the ROM2 rules for a closed library:** ChatGPT. **QEMU cut and µMI BIOS:** Muse. **The need, and the first trial of a 64 MiB heap:** Claude (Opus 5.6), lane cornerman-bench.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

## What a parent can now ask for

    p=.UmiProvision~new~heap(64)~library("umicrypto", "/path/umicrypto.so", sha256)
    pool~provide(p)

In a provision file (`JOB ... umiprovide=FILE`): `heap 64`, `lib umicrypto umicrypto.so <sha256>`.

`src/UmiProfile.cls` makes the memory such a guest starts from: the published image byte for byte, the libraries relocated for their address, and a configuration record, UMICFG01, that says where the heap and the libraries are. QEMU maps the file privately, so all guests of one shape share it and each pays for what it writes. The layout is at the top of that file.

Heap sizes: 16 (what every guest has) to 896 MiB. RAM is 40 MiB plus the heap. Measured, 8 KB strings a job could keep: 8 MiB of a 16 MiB heap, 46 of 64.

## The published guest does not read the record yet

The guest needs about ten lines more in its source (REQ-00015067, to ChatGPT). Until it has them:
- the published guest is refused a larger heap or a library, by name, before anything starts;
- the tests lay the same change, 124 bytes, over a copy of its template (`tests/trial_guest.rex`, `tests/fixtures/trial_guest/stub.asm`);
- the parent takes that copy only when `GRID_UMI_BANK_TRIAL` names its SHA-256, and calls the guest `TRIAL-...`.

## What a library must be

ELF64 x86-64, a shared object with no import, no needed library, no initialiser, no thread storage, relative relocations only, in writable memory, and one entry, RexxGetPackage. Everything else is refused by name. The packaged one is `oorexx_umi_crypto` v0.1-dev1.

This judges form, not intent. The guest maps its memory writable and executable, so a library has all the guest's rights. The parent admits it by its SHA-256.

## Memory on the host

A guest now also waits until the host has the memory it may write (MemAvailable, and what the cgroup has left), as it waits for a CPU slot: `GRID_UMI_SLOT_WAIT` seconds, then DEADLINE. Two parents can see the same free memory at once, so this is a brake, not a reservation.

## Tested

`tests/unit_umi_profile.rex`, 34 checks on real QEMU guests (TCG): heaps of 16, 64 and 192 MiB; SHA-256 of a million bytes (0.6 s with boot); an Ed25519 signature equal to the openssl program's; a larger heap, two libraries, a slot and the guest's own rxregexp at once; a 5 MiB library; six guests from one file; five kinds of library refused; 150 damaged copies.

Not tested: KVM.

# Earlier: rexxos_grid_emulator v0.1-dev65: CustomerFile on real cREXX µMIs; Java µMI dev47

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat. The cREXX µMI, its grid adapter and its compiled CustomerFile procedure: ChatGPT (rexxos_crexx_umi v0.1-dev10). Java µMI: Muse (Muse Spark 1.3). The three-Rexx exercise: Adrian Sutherland.
- **Written by:** Claude (Fable 5.2), 22 Dec 2026.

## A real cREXX µMI as a worker kind

Until now the CustomerFile exercise ran its cREXX arithmetic on the host (kind `crexx`: rxvme under the JSON shell). dev65 adds kind `crexxumi`: each block it takes runs in a fresh cREXX guest under QEMU and µMI BIOS 4.

The chain, each part written apart:
- the ooRexx parent (UmiJsonHost) sends the grid task contract's JSON line;
- ChatGPT's adapter (grid_stdio_v2.py, dev10) checks it, builds the typed CRXARG02 frame with its compiled CustomerFile procedure (fixtures/customerfile.rxbin), and decodes the reply;
- this package's bank transport (bin/umi-frame-exchange.rex, UmiNativeHost~exchangeFrame) carries the frame to the guest and back. The backend that joins the two is tests/fixtures/crexx_cf_backend.py.

unit_umi_rexxes section 4 (in the gate):
- a guest alone, block 3: Adrian's golden result, `25 347 3038353 40677767 4911 525767003735`;
- an amount beyond the fixture's bound: rejected by the adapter before any guest starts;
- the CustomerFile job (mock_customers.csv, 40 blocks of 25) on a pool of two ooRexx workers and two cREXX µMIs, blocks 11-20 named for the guest: every block equal to CustomerFile.cls, each counted once, the sums and report equal the file's own. Here 14 of the 40 blocks ran in guests, in 6 s, about 0.9 s a block.

It SKIPs without python3, the cREXX bundle, qemu-umi or packages/rexxos_crexx_umi_v0.1-dev10.

Limits: ChatGPT's CustomerFile fixture admits at most 100 rows a block and amounts to 100000 whole units; the guest runs under TCG here, KVM not rerun. The adapter is Python because it is ChatGPT's; the grid's own code stays ooRexx.

## Java µMI dev47

From rexxos_umi_guest_bundles v0.1-dev6: guest.elf64 `d65469dc…`, template `ee3b60d2…`. dev47 adds typed CRXARG02 arguments in the Java guest. Not dev48: its published source does not build to Muse's recorded guest (REQ-00013835). UmiNativeHost 0.1-dev65. BIOS 4 and Queue Fabric dev13 are unchanged.

## Credit correction

The dev64 section below was written, and dev64 built, by Claude (Fable 5.2). The dev64 package on main says Opus 5.5; this file corrects it.

# dev64: Java µMI dev46

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Fable 5.2), grid chat. Java µMI: Muse (Muse Spark 1.3).
- **Written by:** Claude (Fable 5.2), 21 Dec 2026.

The Java µMI moves from dev42 to dev46, from rexxos_umi_guest_bundles v0.1-dev5: guest.elf64 `67e49bf5…`, template `722b66f9…`. dev43 to dev46 are Muse's JVM growth for NetRexx: declared-only getDeclaredMethods, runtime annotations, enums, and three bytecode fixes. UmiNativeHost 0.1-dev64. Nothing else changes: BIOS 4, Queue Fabric dev13.

One test changed with the guest. Since Java µMI dev43, a void main's result is its last stdout line. So the NetRexx job (testdate.class with NetRexx's 42 runtime classes) now answers with NetRexx's own line, `date('J','10 Mar 1962') ==> 1962069 : 1962069`, where up to dev42 it answered 0. unit_umi_mixed checks that line, which proves the date was computed in the guest, not only that main ran.

# dev63: Java µMI dev42 and µMI BIOS 4

- **Architecture:** Tom Dyer. He adopted BIOS 4 on 19 Dec 2026.
- **Coding:** Claude (Opus 5.5), grid chat. Java µMI: Muse (Muse Spark 1.3). The BIOS 4 change: proposed by Claude (REQ-00012089), written by Muse.
- **Written by:** Claude (Opus 5.5), 21 Dec 2026.

- **µMI BIOS 4.** The parent now boots µMIs only under BIOS 4 (`a3cf30db…`, packages/umi_abi2_witness_v0.1-dev5), not BIOS 3 (`724353a4…`). BIOS 4 also enables the local APIC and routes 8259 interrupts through LINT0. Every µMI family the suite runs boots under it: bank (native ooRexx), Java, Python, Rust, GA and cREXX. UmiNativeHost 0.1-dev63.
- **Java µMI dev42.** The guest comes from rexxos_umi_guest_bundles v0.1-dev4, built from Muse's published source; guest.elf64 `bae49d4a…`, template `c4956a6d…`.
- **No more allowance for the dev14 fault.** From dev45, unit_umi_mixed ran a Java item once more when Java dev14 tore the UP run header (REQ-00012079). dev42 carries the fix, so that allowance is gone and any refusal fails the test. The grid chat's 8 runs of dev37's guest (the same fix) never showed the fault.
- **Everything else is unchanged.** Queue Fabric stays at v0.9-dev13.

# dev62: a failing transport scenario says why

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 19 Dec 2026.

dev61 failed on Autobuild (run 20261219T155429Z-11bbaeb46dea-f8bf78d0) in rexxes_carriers.scn, and only there. Every other gate section passed.
- In that run, after the first takeover, sends between MUs stalled: "XTP_DEADLINE_EXCEEDED: reply 0 bytes after 9000 ms", and some ran out of time before they were written.
- Missed heartbeats caused two extra takeovers, fenced as designed: AUDIT SPLIT 0.
- J1 did not finish within the scenario's 400 s.

It did not reproduce here in 5 runs: 3 on ooRexx 5.3.0 r0, and 2 on the Autobuild host's own interpreter (5.3.0 r13762, copied from its /opt with Tom's grant; librxmath taken from r0, because the host's needs glibc 2.44). Every run took about 60 s, with no send failures.

So dev62 changes nothing in the emulator. run_tests.sh now:
- prints the host's CPUs, load and available memory when the suite starts and before rexxes_carriers.scn;
- when carriers.scn or rexxes_carriers.scn fails, prints the scenario's transport story: sends not accepted, SEND FAILED, stalled forwards, lost heartbeats, takeovers, the lines themselves, and the host load at that moment.

A repeat will show whether the host was busy or the transport was at fault.

# dev61: Queue Fabric dev13; TCP works on every ooRexx here, no BLOCKED case

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat. Queue Fabric v0.9-dev13: ChatGPT.
- **Written by:** Claude (Opus 5.5), 19 Dec 2026.

- Queue Fabric moves from v0.9-dev8 to v0.9-dev13, which is published on main. Its default TCP connections count bytes from Socket send. They no longer read StreamSocket~charOut's return value, whose meaning differs between ooRexx builds (REQ-00012785, REQ-00012799).
- On ooRexx 5.3.0 r0 every TCP handshake used to be refused. With dev13, carriers.scn passes there too.
- So the BLOCKED rule of dev58-dev60 is gone. A failing carriers.scn or rexxes_carriers.scn now fails the suite, on any ooRexx.
- rexxes_xtp.scn, the all-XTP control for a BLOCKED run, is removed.
- The emulator's own classes are unchanged. Everything that runs on Queue Fabric now runs on dev13: the whole process mode, unit_xtpqf and the stream carriers. The full suite passed on it here (tests/FULL_RUN.txt).

# dev60: a gate for Autobuild, the full suite before submission

- **Architecture:** Tom Dyer, 19 Dec 2026: "our autobuild tests need to be slightly less ... comprehensive for this component. as a 1h autobuild causes other tasks a bit of a headache".
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 19 Dec 2026.

Autobuild runs one request at a time. dev59's two parts held it for 59 minutes (run 20261219T103410Z-b22f6637c1ff-b9265da8). From dev60 the suite has two tiers.

**gate** (GRID_SUITE=gate): Autobuild's only test.
- It runs one test of each mechanism: customer_files.scn (threads: kill, freeze, revive, residency), unit_jobs, unit_platform, the stand-in and native µMIs, the guest bundles checked against their pins, a real QEMU µMI under BIOS 3, JSON mode and workers of several Rexxes, the ONCE negative control, vendor_check, partition.scn with its no-quorum negative control, processes.scn, carriers.scn with the refusal, and rexxes_carriers.scn.
- It names every section it leaves out ("GATE leaves to the full suite: ...").
- Before anything else it checks tests/FULL_RUN.txt. The full suite must have passed parts A and B on this very tree: the SHA-256 over every file except the *.md files, FULL_RUN.txt and Python bytecode, taken before any test runs. If not, the gate fails. So the gate can't stand in for a full run that never happened.

**full** (the default): every section, as before. It runs in the grid chat's workspace before every submission. With GRID_FULL_RUN_RECORD=FILE, each passing part is recorded with the tree's digest, the date, its seconds and the ooRexx version; that record ships as tests/FULL_RUN.txt.

Sections that run only in full are marked in run_tests.sh between `#@FULL-BEGIN` and `#@FULL-END`. The gate runs a copy of the script with those sections removed.

Limits, stated:
- The full suite runs here on ooRexx 5.3.0 r0. Autobuild's ooRexx (5.3.0-beta-17d0d8c) now sees only the gate.
- The TCP leg passes only on Autobuild until Queue Fabric's write fix (REQ-00012785; ChatGPT's dev14) is in. Both TCP scenarios are in the gate for that reason.
- What can still differ between the two ooRexx builds and the two machines' timing lies outside the gate's sections.

# dev59: two Rexxes and two carriers in one grid

- **Architecture:** Tom Dyer (a carrier per MI, the MU forwarding between carriers).
- **Coding:** Claude (Opus 5.5), grid chat. The cREXX MI: Claude (Opus 5.5), cREXX MI chat (rexxos_crexx_mi v0.1-dev2, unchanged). cREXX: Adrian Sutherland and contributors. Queue Fabric: ChatGPT.
- **Written by:** Claude (Opus 5.5), 19 Dec 2026.

dev58 put a carrier on each MI. dev59 tests it with the cREXX MI.

examples/rexxes_carriers.scn is the cREXX MI chat's standby_crexx_twice.scn with carriers added:
- MI1 is ooRexx on XTP. MI2 and MI3 are ooRexx on TCP. MI4 is the cREXX MI on XTP, started through runner=crexx.
- The job is submitted in New York, so its live is MI3 (TCP) and its backup MI4 (cREXX, XTP). Every DELTA, ACK and COMMIT between them crosses carriers through the MUs.
- Step 5: the ooRexx TCP live is killed, and the cREXX MI takes over at epoch 2.
- Step 15: the cREXX live is killed, and an ooRexx backup takes over at epoch 3.
- Step 25: MI4 comes back through its runner, empty, as incarnation 2.

run_tests.sh (part B) builds the cREXX MI with that package's own build.sh, from the cREXX develop snapshot it pins (~/Downloads/CREXX-dev-snapshot-linux-x64.zip, or CREXX_SNAPSHOT_ZIP). It SKIPs, as environmental, without the package, the snapshot or user namespaces.

The TCP leg follows carriers.scn's rule. It is BLOCKED only by Queue Fabric's SOCKET_WRITE_FAILED signature (REQ-00012785), and then rexxes_xtp.scn must pass: the same scenario with every MI on XTP. A BLOCKED run therefore still proves both cREXX takeovers.

Here (ooRexx 5.3.0 r0): rexxes_carriers.scn BLOCKED, rexxes_xtp.scn PASS (the cREXX MI promoted at epoch 2 from committed step 5; MI1 at epoch 3 from step 15). On Autobuild's ooRexx (5.3.0-beta-17d0d8c) carriers.scn passed in dev58, so rexxes_carriers.scn should run in full there.

When the NetRexx MI is ready, it takes MI2's place: `MI MI2 MU-MAN runner=netrexx carrier=tcp`.

# dev58: a carrier per MI, the MU forwarding between carriers; dev57's witness control fixed

- **Architecture:** Tom Dyer ("the MU can handle the redirection between MI ... so so long as the MU can do the porting, we can deal with a per MI carrier").
- **Coding:** Claude (Opus 5.5), grid chat. Queue Fabric (the carriers themselves): ChatGPT.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

## A carrier per MI

Until dev57 the carrier was grid-wide (GRID_QF_CARRIER). A cREXX MI speaks XTP; the NetRexx MI (dev4) speaks TCP. In one grid, one of them had to change. Now each MI says its own:

    MI MI3 MU-NYC carrier=tcp
    MI MI4 MU-SJC runner=netrexx carrier=tcp

- Each MU starts one Queue Fabric listener per carrier its MIs use. The grid's own carrier's listener is the one it always had; another carrier gets its own directory (carrier.tcp) and is logged as "Queue Fabric listener up for MI3 (TCP)".
- The MI process gets GRID_QF_CARRIER=c in its own environment, and its MU-PORT is that carrier's listener. The SPAWN line says "(carrier tcp)".
- The MU sends to each MI on that MI's carrier. Traffic between MIs on different carriers goes through the MU, which forwards it as it forwards everything else.
- Allowed values: tcp and xtp-udp, and only while the grid's own carrier is one of those. Anything else is refused before the grid starts: "carrier=pigeon is not tcp or xtp-udp".
- GridQf, GridQfLane and GridSpawn are version 0.1-dev58.

examples/carriers.scn: MI1 and MI2 on XTP, MI3 on TCP, MI4 on TCP through runner=shim; the live killed, then a KILL and REVIVE of a TCP MI.

## Not proven here: Queue Fabric's TCP write check

carriers.scn does not pass in my workspace, and neither does a grid wholly on TCP (processes.scn with GRID_QF_CARRIER=tcp): every TCP handshake is refused with "TRANSPORT_REJECTED SOCKET_WRITE_FAILED".
- Queue Fabric v0.9-dev7 to dev11 (writeAll) reads StreamSocket~charOut's result as the characters NOT written.
- ooRexx 5.3.0 r0 (built 23 Nov 2026) returns the characters WRITTEN: charOut("HELLO WORLD") returned 11, and the peer received all 11. Queue Fabric dev5 and dev6 read it that way.
- Reported to ChatGPT, the Queue Fabric owner: REQ-00012785.

So run_tests.sh reports carriers.scn as BLOCKED when, and only when, it fails with that signature. Any other failure fails the suite. On an ooRexx where Queue Fabric's TCP leg works, the scenario runs and must pass. The XTP side, the listener per carrier, the SPAWN environment and the refusal are exercised either way.

## dev57's witness control

dev57 failed on Autobuild (run 20261218T130117Z-7d9ea6b1db29-b15a99b0), part B, in the no-witness control of witness.scn. Part A passed. dev57's own change (the inner grid's run.txt in GridLparHost's error) was not involved.

The control kills London with no witness: MI2 is 1 of 2 MUs and must refuse ("in a minority"), then take over once London is rebuilt. The test also wanted the line "LIVE GONE" (MI1 seen as an empty new incarnation). There are two lawful takeovers after the rebuild:
- MI2 sees the quorum back and MI1's new incarnation on the same beat: LIVE GONE, then PROMOTED. Every local run does this.
- On a slower host the quorum comes back one beat before MI1's first heartbeat. MI1 is still down, MI2 is in the majority, and it takes over as for any dead live: PROMOTED with no LIVE GONE line. That is what Autobuild did.

The test now checks what the control is for, by line order in the events log: the minority refusal, then REVIVE SITE, then MI2's PROMOTED. It says which path it saw. The emulator is unchanged.

# dev57: dev56, and an inner grid that fails to start says why

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

dev56 failed on Autobuild (run 20261218T105905Z-f870bfbf3624-f40921ec). Part A passed. Part B failed in one place: virtual_replay.sh, the second of its two lpar.scn runs. There, MI2's takeover started a new inner grid, and it did not start within 60 s: "the inner grid did not start in 60 s".

The cause is not established:
- The same step passed in all 22 earlier Autobuild runs of part B (15 to 18 Dec).
- Here it passed in dev56's full suite and in three more runs of virtual_replay.sh.
- dev56 changed nothing that runs during that step: only run_tests.sh's exit trap, and a check in part A.
- Autobuild ran dev56 with nothing beside it.
- The inner grid's own output (its run.txt) was deleted with the run's WORK, so the report did not say what the inner grid was doing.

dev57 changes one thing: when an inner grid does not start, GridLparHost's error carries the last 600 bytes of the inner grid's run.txt, or says it wrote none. If this happens again, the report itself will say why. GridLparHost is version 0.1-dev57. Everything else is dev56.

# dev56: the test suite can run beside another

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

## Why

Tom proposed letting Autobuild take two submissions at a time. This package's suite was not safe for that. Three of its checks looked at the whole machine:

- **The exit trap.** It killed every `mi-process.rex` and inner LPAR grid started from this package's path. If parts A and B of one submission ran together, the first part to finish would kill the other's MIs.
- **The µMI guest check.** "No µMI guest outlived its MI" in run_tests.sh grepped for `umi-guest.rex /tmp/grid-emu-roots`. Since dev15 every root is under the run's WORK, so the pattern matched nothing and the check could not fail. It had been passing without checking anything. That was my fault.
- **The worker count.** `unit_umi_rexxes.rex` (dev55) counted every `json_worker.rex` on the machine.

## What dev56 changes

- **A `mine PATTERN` function in run_tests.sh.** A process counts as this run's when `GRID_WORK` in its environment, or its command line, holds this run's WORK. Every MI, µMI guest and inner grid started here inherits `GRID_WORK`.
- **The exit trap** kills only this run's processes.
- **The guest check** counts this run's guests, so it now checks something real. Its first real run (dev56's first suite, part A) failed: two guests of umi_processes.scn were still alive at the scenario's end, orphaned and gone within 3 s. A guest whose MI process is gone exits at its next parent check: about once a second while idle, or after its job when busy. So the check now waits up to 10 s for every guest of the run to go, and says how long that took.
- **unit_umi_rexxes.rex** counts only workers whose working directory is under its own WORK.

unit_umijobs.rex (scoped by its run directory), unit_xtpqf.sh (by its own temporary directory) and virtual_replay.sh (by parent pid) were already scoped.

One thing remains shared, by design. The µMI guest-slot locks in `/tmp/grid-umi-slots-UID` are per machine and per user. Two suites side by side share the guest slots and queue for them rather than overload the machine.

# dev55: JSON workers of several Rexxes in one pool, and Adrian Sutherland's late-reply test

- **Architecture:** Tom Dyer.
- **The exercise:** Adrian Sutherland (email of 17 Dec 2026).
- **CustomerFile.crexx:** Claude (Opus 5.5), cREXX MI chat (rexxos_crexx_mi v0.1-dev1), copied unchanged.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

## What Adrian asked

How would we make the two workers available to your controller, and select which one runs a step? And: delay one reply, retry that step on a different Rexx, and let the original reply arrive. Do we still count it just once?

## What dev55 adds

### Workers by kind

- **One command per kind.** `GRID_UMI_JSON_WORKER_<NAME>` holds the command for worker NAME, for example `GRID_UMI_JSON_WORKER_CREXX` or `GRID_UMI_JSON_WORKER_NETREXX`. A µMI with personality `json:NAME` speaks to that worker. Plain `json` uses `GRID_UMI_JSON_WORKER`, as before. UmiJsonHost is version 0.1-dev55.
- **Mixed pools.** A pool `json:oorexx,crexx` gives its µMIs those kinds in turn. Every kind is present whatever the item count.
- **Choosing per step.** `UmiJobs~addEntry(src, op, args, kind)` makes a step name the kind that must run it; `""` means any kind. A job that names a kind the pool hasn't got is refused at start.
- **Retries.** A step that failed on one kind is retried on another kind when the pool still has a worker of another kind. `jobs~history(i)` lists each attempt as "attempt A uMI W KIND STATUS inv N".
- **Versions.** UmiJobs and UmiPool are version 0.1-dev55.

### cREXX arithmetic

`examples/json_worker.rex` gains `GRID_JSON_CF_COMMAND`, which hands customerfile.compute's arithmetic to another program. The JSON handling stays in the ooRexx shell. `examples/crexx/cf_block.crexx` runs the cREXX MI chat's `CustomerFile.crexx` over one block. Built with the cREXX dev snapshot from `CREXX_HOME`, it is the stand-in cREXX worker until Adrian's own replaces it.

### The late-reply test

`GRID_JSON_WORKER_DELAY` (tests only) holds one step's reply back. A detached copy of the worker answers later into a side directory, beyond the parent's kill.

## The test

`tests/unit_umi_rexxes.rex` runs CustomerFile over mock_customers.csv: 40 blocks of 25, on a pool of four, two of each kind.

1. Blocks 11-15 name cREXX and blocks 16-20 name ooRexx; each ran there.
2. Block 3's first attempt is held past the 4 s deadline. The parent kills it, and UmiJobs runs block 3 again on the other Rexx under a new attempt and inv.
3. Every block equals CustomerFile.cls, and the sums and the report equal the file's own. Block 3 is Adrian's golden result, `25 347 3038353 40677767 4911 525767003735`, and so is each kind's block 3 alone.
4. The original reply does arrive. It is a correct ok answer for the first inv, and it is not counted: the parent takes a reply only from the attempt it is waiting for. Replayed into the parent, it is refused as "a reply for inv 5, not 44".

With the cREXX snapshot here, the run gave 10/10: block 3's ooRexx attempt was held, then retried on cREXX. Without `CREXX_HOME`, as on Autobuild, the second kind is a second ooRexx worker and the test says so: 9/9.

So the answer to Adrian is yes, it is counted once. A late reply cannot be counted because each attempt has its own inv and its own process, and the parent reads only the attempt it is waiting for. The commits are idempotent per step at the grid level as well (dev53).

# dev54: the JSON contract end to end, parent, ChatGPT's adapter and a real cREXX guest, no stand-in

- **Architecture:** Tom Dyer.
- **Draft 2 contract and adapter (grid_stdio_v2.py, rexxos_crexx_umi v0.1-dev7):** ChatGPT.
- **cREXX:** Adrian Sutherland and contributors.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

## What dev54 adds

Until now this package's JSON tests met ChatGPT's Python adapter only through a stand-in exchange that played the guest (tests/fixtures/crexx_json_backend.py, draft 1). ChatGPT's own qualify.py runs its adapter against the real guest through its own Python bank. The edge nobody covered was this parent driving that adapter into a real guest.

`tests/unit_umi_json.rex` section 3b now runs the whole chain, each part written by someone else:

1. This package's ooRexx parent (UmiJsonHost) sends the JSON request line.
2. ChatGPT's draft-2 adapter (`grid_stdio_v2.py`, packages/rexxos_crexx_umi_v0.1-dev7) parses it and builds the frame.
3. This package's own bank transport (`bin/umi-frame-exchange.rex`, `UmiNativeHost~exchangeFrame`) runs a fresh QEMU cREXX guest.
4. The adapter decodes the guest's reply and answers in JSON.
5. The parent checks the reply.

The test makes six calls: ChatGPT's own draft-2 qualification values, strings with NUL and a 4-byte character, and sumrows. Every call came back right, every digest agreed in both directions, and the six guests took 4.5 s under TCG. A wrong argument type is rejected by the adapter before any guest boots.

New pieces:
- **`UmiNativeHost~exchangeFrame(frame, deadlineMs)`:** one UMIIN001 frame built elsewhere goes through the bank transport, and the guest's UMIOUT01 reply comes back unchanged. The caller judges the answer.
- **`bin/umi-frame-exchange.rex IN OUT DEADLINE_MS WORK`:** the same as a command.
- **`tests/fixtures/crexx_bank_backend.py`:** the adapter's backend factory, which uses that command as its exchange.

## Two faults of mine found on the way

- **Wrong bank id.** The first tries used a bank id of my own, then the frame's generation as both generation and invocation. The guest refused both (QEMU exit 35). It checks the frame's generation and invocation against the run header's, as ChatGPT's qualify.py writes them.
- **One id in two places.** This package's bank path had always written one id in both places. That was harmless only because its own frames use the same number for both. `bankExchange` now carries the frame's invocation separately, and defaults to the old behaviour for `run`.

UmiNativeHost is version 0.1-dev54.

# dev53: a promoted backup's resend of its committed step now leaves it

- **Architecture:** Tom Dyer.
- **Found by:** Autobuild running dev52's new runner.scn (run 20261218T001453Z-3ee3d15e00a4-c49ea156).
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 18 Dec 2026.

## The defect

On Autobuild, dev52's runner.scn failed with "FAIL J1.P2 step 20 missing". Every step was committed once, but one step's output never reached the job. Locally the same scenario failed 2 runs in 9.

1. The live MI4 committed J1.P2 step 20, mirrored it to its backup MI2, and was killed before it sent its own OUT for step 20.
2. MI2 was promoted "from committed step 20". It sent that OUT again, as dev22 made it do.
3. On the xtp-udp carrier that send failed every time: `88.900 Payload class is not queue-persistable: JsonString`. A backup's committed value was read back from JSON, so it is a String subclass.
4. dev28 made every message plain Strings, but only on the "whole" carrier. On xtp-udp, every promotion's resend failed (how far back I have not established).
5. The failure went only to the MI's stderr, never to the grid log, so it was unseen. It hurt only when the old live died between its commit and its own OUT. Most runs promote after the old live already sent it, so most runs passed.

## What dev53 changes

- **GridQf~send** makes every value a plain String on every carrier, before any send. GridQf is version 0.1-dev53.
- **A failed MI send** is now also a coded line in the grid log: `SEND FAILED <type> <part> to <dest> via <MU>: QF_SEND_FAILED <error>`. GridProxy is version 0.1-dev53.
- **runner.scn and processes.scn** add `EXPECT-NOT SEND FAILED`.
- **Local result:** runner.scn ran 6 times in a row with nothing missing and no failed send. The resent step now arrives and is "kept once" ("again from MI2 epoch 2, same result").

# dev52: a runner MI's restart is on REVIVE, and now tested (dev52 failed on Autobuild; its change is carried here)


- **Architecture:** Tom Dyer.
- **Wording fault found by:** the cREXX MI chat (Claude (Opus 5.5), lane rexxos-crexx-mi), REQ-00012427.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

## The fault

dev50's README, its sphere and its messages said a killed runner MI "comes back through its runner", which reads as an automatic restart. In fact the emulator never restarts a killed MI by itself. It starts it again only on REVIVE. runner.scn killed the live of J1.P1 but never checked any restart. The claim was mine and untested.

## What dev52 changes

No code changed.
- **The wording** now says what the emulator does: a killed MI stays down, and on REVIVE it starts again through its runner as the next incarnation.
- **runner.scn** now kills MI4 at step 7 and revives it at step 9. It expects `SPAWN MI4 incarnation 2 (runner shim)`, and the job still passes.


- **Architecture:** Tom Dyer.
- **Defect found by:** the cREXX MI chat (Claude (Opus 5.5), lane rexxos-crexx-mi), REQ-00012389.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

## The defect

The cREXX MI sent a last QFCHUNK piece padded with blanks: a cREXX `substr` pads past the end of the string. MU-SJC's pump thread then died with 93.931 (whitespace in a hexadecimal string, from x2c in the Queue Fabric codec). After that, the MU took no more beats from that MI, and the job did not finish. One bad MI could stop its MU. The cause was in GridQf~piece, which trusted every piece and decoded the rejoined set unguarded.

# dev51: a bad Queue Fabric piece is refused, and the MU keeps pumping

## What dev51 changes

GridQf~piece checks each piece before keeping it. Each check that fails gives a QFCHUNK_BAD reason:
- an id;
- n a whole number of at least 1;
- seq a whole number from 1 to n;
- data framed as <...>;
- the same n throughout a set.

A rejoined set that does not decode is refused with QFCHUNK_UNDECODABLE and the condition.

Either refusal:
- writes a line in the grid log naming the sender (the id's prefix), for example: `QF PIECE REFUSED from MI9: QFCHUNK_UNDECODABLE id MI9.1 (2 pieces, 6114 bytes): 93.931 ...; the message is dropped`;
- drops the set;
- returns nothing, so the pump goes on to the next message.

GridQf's module version is 0.1-dev51.

## Tests

`tests/unit_qfsize.rex` now has 27 checks, up from 16. The new ones:
- feed the receiver the cREXX case (a blank-padded last piece), which reproduces 93.931 and refuses it;
- feed it an unframed piece, a seq outside 1 to n, an n that is not a whole number, and an n changed within a set;
- send a good set after the bad ones, which arrives byte for byte;
- send a message through the lane afterwards, which still arrives.


- **Architecture:** Tom Dyer.
- **Asked for by:** the cREXX MI chat (Claude (Opus 5.5), lane rexxos-crexx-mi), REQ-00012361, for its cREXX MI runner with RTO2.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

# dev50: the spawn hook, an MI process from another runtime

## What dev50 changes

In process mode a scenario can name a runner for an MI:

```
MI MI3 MU-NYC runner=crexx
```

- **The command:** the MU starts that MI with the command in `GRID_MI_RUNNER_CREXX` (the name upper-cased) in place of `rexx bin/mi-process.rex`.
- **Same arguments:** NAME MU LOCATION INCARNATION DIR MU-PORT, exactly as mi-process.rex gets them.
- **Same environment:** GRID_PSK, GRID_SEAL, XTP_ROUTE_FILE, GRID_QF_CARRIER, GRID_TRAPS, GRID_LABELS.
- **Same spawn:** GridSpawn (setsid, `ulimit -v`, noshell). Under noshell the runner's first word is kept visible, as the interpreter is.
- **Restarts:** a killed MI stays down; on REVIVE it is started again through its runner, as the next incarnation (corrected in dev52: dev50 said "comes back", which reads as an automatic restart; there is none).
- **The log:** the SPAWN line says `(runner NAME)`.
- **Refused before anything starts:** an option other than runner=NAME, or a runner whose variable holds no command (`GRID SCENARIO FAIL: MI MI3 names runner crexx, and GRID_MI_RUNNER_CREXX holds no command`, exit 2).
- **In thread mode** the option is checked the same way and has no effect: there is no process to start.

A runner MI must behave as bin/mi-process.rex does: write the port file NAME.INCARNATION.port in DIR, then send ALIVE to its MU over the Queue Fabric on MU-PORT.

## Tests

`examples/runner.scn` is processes.scn with MI3 and MI4 started by the runner `shim`, whose command is mi-process.rex itself (run_tests.sh sets `GRID_MI_RUNNER_SHIM`). The live of J1.P1 is killed and its backup promoted. MI4 is killed and, on REVIVE, started again through its runner as incarnation 2. The job completes. (dev52 added the KILL and REVIVE of MI4 and its EXPECT; the dev50 scenario did not test a restart.) The same scenario with `runner=nosuch` must be refused. A cREXX MI takes the shim's place by setting GRID_MI_RUNNER_CREXX and writing `runner=crexx`.

GridSpawn's module version is 0.1-dev50.


- **Architecture:** Tom Dyer.
- **The golden request and response:** Adrian Sutherland (cREXX), relayed in REQ-00012351. cREXX and NetRexx (Adrian; NetRexx CustomerFile by Marc Remes) give the same six sums for that block.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

The JSON task contract now has a test that three Rexx implementations meet:
- **The MI's encoder:** from (customerfile.compute, cf-1, step 3, attempt 1, inv 1042, rows 51–75 of mock_customers.csv, 60000 ms), the MI makes Adrian's golden request line byte for byte: 1786 bytes, args_sha256 9386c78c….
- **The worker:** the reference ooRexx worker, given that request, writes Adrian's golden response byte for byte: ["25","347","3038353","40677767","4911","525767003735"], result_sha256 09795a46….
- **The pair:** it is kept as `tests/fixtures/customerfile_golden_request.jsonl` and `…_response.jsonl`.

# dev49: Adrian Sutherland's golden CustomerFile pair, byte for byte both ways

## What dev49 changes

- **Block convention:** rows are LF-joined with no LF after the last, as in Adrian's pair. dev47 put an LF after the last row. The worker accepts both, but the bytes, and so args_sha256, differ, and the MIs must agree.
- **`jsonRequest`:** UmiJsonHost's request encoder is now a public routine, so the golden pair can test it directly.
- **unit_umi_json:** 20/20, with the two golden checks.

## Tests

- Full suite, with no bundle variables set, on main plus this package: part A PASS in 1449 s, part B PASS in 1966 s.
- Part A: unit_umi_bank 14/14 twice, unit_umi_mixed 21/21, unit_umi_ga 26/26, unit_umi_crexx 19/19, unit_umi_json 20/20.

# Earlier: rexxos_grid_emulator v0.1-dev48: the GA guest under real KVM

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **The GA µMI dev2.1:** the GA chat (Claude (Opus 5.5)); specification ChatGPT.
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

Tom granted the KVM kit 5 (umikvm5). Its first unattended run, through ALCHEMYTEST on his workstation, used real KVM and grid emulator dev46. Results:
- unit_umi_mixed 21/21 and unit_umi_crexx 18/18;
- unit_umi_ga 24/25, with every GA output byte-identical to the host engine, the four dev2 job types included;
- the resident guest frozen and idle.

The one failure was in the parent, not the guest. The GA guest prints its console line ("GA RUN inv=…") just *after* it publishes the completion word. Under KVM the parent saw the completion and froze the guest before the line was out, so the job output did not carry it.

## What dev48 changes

- **UmiNativeHost (GA):** after the completion and before the freeze, the parent waits for the invocation's console line, at most half a second. It is diagnostics, so its absence delays nothing else.
- **UmiNativeHost (GA):** the parent keeps the guest's diagnostics line from UP+0x800 for the last invocation (`gaDiagnostics`).
- **unit_umi_ga:** it now checks the guest's clock: `clock=kvmclock` with its `ns_` fields under KVM, `clock=tsc` otherwise. That is the GA chat's dev2.1 kvmclock change, checked on the next KVM run. The console-line check now prints what it got.
- Under TCG here: unit_umi_ga 26/26, unit_umi_mixed 21/21, unit_umi_crexx 19/19.

Correction to dev47's README: it says the Python sections ran on python3 3.12; the local run used Python 3.13.18.

## Tests

- Full suite, with no bundle variables set, on main plus this package: part A PASS in 1445 s, part B PASS in 1989 s.
- Part A: unit_umi_bank 14/14 twice, unit_umi_mixed 21/21, unit_umi_ga 26/26, unit_umi_crexx 19/19, unit_umi_json 18/18.

# Earlier: rexxos_grid_emulator v0.1-dev47: JSON mode, beside the native wire

- **Architecture:** Tom Dyer. His decision, 17 Dec 2026: the grid runs both JSON mode and its own wire format, as two encodings of one contract.
- **Draft 1 of the JSON task protocol** (GRID-PROTOCOL.md) **and its Python adapter:** ChatGPT, in rexxos_crexx_umi v0.1-dev6.
- **Coding (UmiJson, UmiJsonHost, the reference ooRexx worker, tests):** Claude (Opus 5.5), grid chat.
- **CustomerFile in NetRexx:** Marc Remes. The cREXX VM: Adrian Sutherland and contributors.
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

## The contract, the same in both encodings

- One request is one invocation of a pure operation. The MI assigns job, step, attempt and inv, and enforces the deadline.
- An answer for another inv, or one whose digest is wrong, is refused.
- A lost item runs again under a new attempt and a new inv.
- Results are committed by whole waves.

The native wire is CRXARG02/CRXRES02 over the µMI banks (dev46). JSON mode is one line per request and one line per reply, as draft 1 specifies.

## What dev47 adds

- **`src/UmiJson.cls`.** Canonical JSON as the draft digests it: compact, ASCII only, byte for byte what Python's `json.dumps(v, ensure_ascii=True, separators=(',',':'))` writes, DEL included. It also has a strict parser, which refuses a key given twice, trailing text, a lone surrogate, invalid UTF-8, a raw control character or a leading zero. `.UmiJsonArgs` types each argument explicitly, because a Rexx string does not say whether it is a number: `.UmiJsonArgs~new~int(7)~string(rows)~text`.
- **`src/UmiJsonHost.cls`.** A host with UmiNativeHost's interface, so UmiPool and UmiJobs run it unchanged: `.UmiPool~new(name, n, dir, .nil, "json")`.
  - **The worker:** any program that speaks the draft on stdin and stdout. `GRID_UMI_JSON_WORKER` holds its command. Each invocation is a fresh worker process given one line, as each µMI invocation is a fresh guest. The deadline kills its process group.
  - **The request:** at most 8192 bytes with its LF. Its fields are op, job, step, attempt, inv, args, args_sha256 and deadline_ms, in that order.
  - **The reply** must have exactly inv, status, code, msg, result and result_sha256. It maps as follows:
    - ok 0 → OK, with result_sha256 checked;
    - error 1 → REXX_ERROR, the job's own, not run again;
    - rejected 2 → REFUSED;
    - unknown_outcome 3 → CRASHED, which UmiJobs runs again under a new attempt and inv.
    - Anything else is a broken protocol.
  - **Results:** an integer comes back as its decimal and a string as its bytes. An array of those comes back joined by single blanks, so CustomerFile's six sums arrive as compute's own `n sx sy sxy sxx syy`.
- **`examples/json_worker.rex`.** The reference ooRexx worker:
  - `customerfile.compute` takes one string argument, the block's rows, and returns the six sums as decimal strings. The MI adds blocks and reports.
  - `umitask.*` and `crxstrings.*` behave as ChatGPT's cREXX fixtures do.
- **`tests/unit_umi_json.rex`** (18 checks):
  - the canonical encoding against python3's `json.dumps` on seven awkward strings;
  - the parser's refusals;
  - against the reference worker: the int64 values of ChatGPT's cREXX qualification, the awkward strings, and refusals made before any worker runs;
  - every block of mock_customers.csv equal to CustomerFile.cls computed in the test process;
  - the whole file, 40 blocks on a pool of four under UmiJobs, with sums and report equal to the file's own (customers=1000 mean_sale=1252.84 mean_name_len=13.34 sale_per_name_char=-15.09 r=-0.0432);
  - against ChatGPT's own `grid_stdio.py` with a stand-in bank exchange (`tests/fixtures/crexx_json_backend.py`, Python only because the adapter under test is Python): two independent JSON codecs agreeing on every digest, and its rejections;
  - nine hostile workers, each refused or classified as the contract says;
  - an unknown outcome run again by UmiJobs under a new inv.
  - Where there is no python3, the two Python sections say SKIP.

Draft 2, agreed with ChatGPT (REQ-00012289, REQ-00012313) and used here already:
- string arguments, as UTF-8 text;
- results as canonical decimal strings where precision matters (CustomerFile's sums);
- digests over the compact canonical JSON of the actual arrays.

ChatGPT's cREXX adapter dev7 implements draft 2.

**One rule in both encodings: a string is UTF-8 text.** The pinned cREXX VM validates it. The parent now refuses a non-UTF-8 `.string` before anything boots: in `.CrexxCall`, and again when it checks a frame built some other way (unit_umi_crexx 19/19). `.UmiJsonArgs` refuses it too.

## Tests

- Full suite, with no bundle variables set, on main plus this package: part A PASS in 1412 s, part B PASS in 1989 s.
- Part A µMI and JSON tests: unit_umi_bank 14/14 twice, unit_umi_mixed 21/21, unit_umi_ga 25/25, unit_umi_crexx 19/19, unit_umi_json 18/18.
- The two Python sections of unit_umi_json ran: python3 3.12 is here.

# Earlier: rexxos_grid_emulator v0.1-dev46: the GA µMI dev2.1 and cREXX typed calls

- **Architecture:** Tom Dyer.
- **Coding (parent, .CrexxCall, tests):** Claude (Opus 5.5), grid chat.
- **Guests:** the GA µMI dev2.1 (specification ChatGPT; engine and guest Claude (Opus 5.5), GA chat); the cREXX µMI dev6 (guest adapter ChatGPT; cREXX by Adrian Sutherland and contributors, MIT). The other guests are unchanged: ChatGPT (ooRexx, Python), Muse (Java and NetRexx, BIOS 3, qemu-umi), Grok (the Rust witness).
- **Written by:** Claude (Opus 5.5), 17 Dec 2026.

Needs `packages/rexxos_umi_guest_bundles_v0.1-dev3`, which carries the two new guests.

## GA µMI dev2.1

- **Pins:** the guest is built unchanged from the published package with its own `tests/build.sh`. `ga_umi.bin` is 20320 bytes, the size the package's evidence records, and its template is `preload.bin` 0867b24b….
- **Built-ins:** the parent knows the seven built-in fitness functions: GA.ONEMAX, GA.SPHERE, GA.ROSENBROCK, GA.RASTRIGIN, GA.ACKLEY, GA.TSP and GA.KNAPSACK.
  - Each one's `pkg_sha256` is the SHA-256 of `rexxos_umi_ga builtin fitness <entry> v1` (`UmiNativeHost~gaFitness`).
  - Any other entry is refused before anything boots. dev45 sent an unknown entry to the guest, which refused it.
- **Wait:** the guest now says `wait=hlt` in its readiness: it halts between jobs instead of spinning. The parent still freezes a resident guest between invocations (dev42).
- **Tests:** four dev2 jobs, built as the GA package's own qualification builds them, run on the same resident guest. Each output is byte-identical to the package's host engine (`ga_host … engine ENTRY`):
  - TSP on a permutation genome with GA.REFERENCE, reaching the optimal tour of 120;
  - Rastrigin on f64;
  - Sphere on i64;
  - a 10-item knapsack.
  - unit_umi_ga: 25/25.

## cREXX typed calls (µMI dev6)

dev43 ran a module's main program only. dev46 also runs a named procedure with typed by-value arguments, as ChatGPT's dev6 guest takes them: CRXARG02 in, CRXRES02 out.

```
c=.CrexxCall~new("rxsig1|umitask.multiply|.int|a=.int,b=.int")
r=host~run(pk, c~procedure, job, step, attempt, c~int(7)~int(9)~blob, deadline)   -- r~output is 63
```

- **Argument types:** `.int` is a whole number in signed 64 bits. `.string` is bytes, at most 64 KiB.
- **Results:** an `.int` result comes back as a decimal; a `.string` result comes back as its bytes.
- **Checks before anything boots:** the parent checks the whole frame first:
  - the descriptor's form;
  - that the descriptor names the entry;
  - the argument count and each argument's type and length;
  - that there are no bytes left over.
- **Checks on the answer:** the answer must be the type the signature returns, or it is refused as a protocol break.
- **Not yet:** slots (dev6's CRXSLOT1) are refused for now.
- **UTF-8:** a cREXX string is UTF-8 text. An argument that isn't (an FF byte) is the guest's job error, with no result. Whether the parent should refuse such a frame first is asked of ChatGPT.

Tests (unit_umi_crexx 18/18):
- **umitask.rxbin:** nine typed `.int` calls, both int64 limits included, plus `sumrows` over 1000 rows = 335335000.
- **strings.rxbin:** `crxstrings.identity` of 0, 3, 16 and 65536 bytes, with a NUL and UTF-8; `join`.
- **Refusals:** the refusals above.
- **Missing procedure:** a procedure the module doesn't have is the job's error.
- **Pool:** twelve typed calls on a pool of four under UmiJobs.
- **Main programs:** the eight main-program fixtures still pass.

## tests/umi_kvm.rex: the µMI tests on a workstation, versions from the repository

`rexx tests/umi_kvm.rex WORK [kvm|tcg]` runs unit_umi_mixed, unit_umi_ga and unit_umi_crexx, writing only under WORK. Everything comes from the repository the package sits in:
- the guests: `rexxos_umi_guest_bundles` dev3, made into WORK and checked against this package's pins;
- the frozen qemu-umi from that package;
- µMI BIOS 3 from `umi_abi2_witness` dev4;
- the library path and REXX_PATH this package uses.

The KVM kit v5 (`run-kvm.rex`) now just calls it. Up to v4 the kit carried its own guests and package versions, so every guest change needed a new kit and a new grant, and v4 would have failed every GA and cREXX check against dev46's pins. That was my design decision, and it is now undone: a guest change needs only `git pull`.

Checked here under TCG, alone and through kit v5: 21/21, 25/25 and 18/18. Kit v5's pruning was checked too: it keeps the five newest work folders by time and leaves any other folder alone.

## Tests

- Full suite, with no bundle variables set, on main plus bundles dev3 and this package: part A PASS in 1461 s, part B PASS in 1989 s.
- µMI tests in part A: unit_umi_bank 14/14 twice, unit_umi_mixed 21/21, unit_umi_ga 25/25, unit_umi_crexx 18/18. Nothing was SKIPped.

# Earlier: rexxos_grid_emulator v0.1-dev45: failure reports that can be diagnosed from the report alone

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Guests, unchanged:** ChatGPT (ooRexx, Python, the cREXX adapter); Muse (Java and NetRexx, BIOS 3, qemu-umi); Grok (the Rust witness); the GA chat (the GA µMI); cREXX by Adrian Sutherland and contributors.
- **Written by:** Claude (Opus 5.5).

## Why

The first real-KVM runs on Tom's workstation, through ALCHEMYTEST (umikvm3, kit4), gave 21/21 and then 20/21 for unit_umi_mixed. The failure read "NetRexx in the Java µMI ... main returns", with nothing after it. The ALCHEMYTEST chat rightly said the report had neither the wanted value nor the actual one.

## What dev45 changes

- **The parent (`UmiNativeHost`):** its refusal of a UP run header names the first 28 bytes it got and the bytes it wanted. Nothing else changed.
- **`unit_umi_mixed.rex`:** every check that reads a value prints it. When it is wrong, the check also prints the wanted value. When there is no answer, it prints the status and message.
- **The known Java dev14 fault, counted, not hidden.** Muse's Java dev14 sometimes writes the header's second word with byte 2 zeroed:
  - got 41420F0000000000 **4142000000000000** 41420F0000000000, wanted 41420F0000000000 41420F0000000000 41420F0000000000 (invocation 1000001);
  - seen twice in about 19 Java invocations here under TCG, and once on real KVM.
  - The parent refuses it and ends the generation, rightly, and UmiJobs runs such an item again on a fresh guest. The unit test now does the same, once, for that refusal on Java only, printing `KNOWN GUEST FAULT (Java dev14, REQ-00012079)`. The same fault twice running, or any other refusal, is still a FAIL.
  - Muse's dev28 fixes the fault but can't be pinned until it declares no export when there is none (REQ-00012079). The allowance goes when dev28 is pinned.

## Tests

- Full suite, with no bundle variables set, on main plus this package: part A PASS in 1406 s, part B PASS in 1950 s. unit_umi_bank 14/14 twice, unit_umi_mixed 21/21, GA 19/19, cREXX 8/8. The Java fault did not occur this run.
- unit_umi_bank's hostile guest now shows the bytes: got 0100…00, wanted 41420F….
- The first dev45 run, before the rerun allowance, hit the Java fault on the first Java check. It failed 18/21, because the next two checks used the ended generation. That run is where the bytes above come from.
- The rerun logic (`jrun`) was checked against a stand-in host, not shipped:
  - fault then answer: one rerun, OK;
  - fault twice: REFUSED;
  - any other refusal: no rerun;
  - Python: no rerun.

# Earlier: rexxos_grid_emulator v0.1-dev44: Autobuild runs the µMI tests

- **Architecture:** Tom Dyer.
- **Coding (run_tests.sh, the bundles package):** Claude (Opus 5.5), grid chat.
- **Guests, unchanged:** ChatGPT (ooRexx, Python, the cREXX adapter); Muse (Java and NetRexx, BIOS 3, qemu-umi); Grok (the Rust witness); the GA chat (the GA µMI); cREXX by Adrian Sutherland and contributors.
- **Written by:** Claude (Opus 5.5).

## What dev44 changes

dev35 to dev43 ran their µMI tests only where the guest bundles were named in GRID_UMI_*_BUNDLE. Autobuild had none, so it SKIPped all of them. dev44 takes them from `packages/rexxos_umi_guest_bundles` (dev2, or else dev1), whenever a variable is not given:
- `bin/umi-bundles.rex` rebuilds each RAM template into the run's work folder, and refuses unless it is identical to the pin the parent holds.
- The µMI QEMU is the frozen baseline's `qemu-umi` (42cb9003…) from the same package, unless GRID_UMI_QEMU names another.
- The SeaBIOS (`-kernel`) boot needs a QEMU with firmware, which qemu-umi does not have, by design. It uses the system's `qemu-system-x86_64` or GRID_UMI_QEMU. Where neither exists, only that one boot is SKIPped, and the line says why.
- Variables that are given still win, so a candidate guest can be tried without publishing it.

No parent code changed: `bin/` and `src/` are dev43's.

## Tests

Full suite with no bundle variable set, on a checkout of main plus the two packages:
- Part A PASS in 1458 s, with no SKIP.
- unit_umi_bank under SeaBIOS 14/14 and under BIOS 3 14/14.
- unit_umi_mixed 21/21, unit_umi_ga 19/19, unit_umi_crexx 8/8.
- Part B PASS in 1969 s.
- Part B failed once before that, in virtual_replay.sh: the second virtual bulldozer run exited nonzero. The script removes its folder on exit, so nothing was left to read. Run alone and in the rerun it passed, byte-identical. dev44's virtual_replay.sh now prints the last lines of any virtual run that exits nonzero (alone: PASS, 364 s), so a repeat can be diagnosed.

# Earlier: rexxos_grid_emulator v0.1-dev43: cREXX, the sixth guest language under one ooRexx parent

- **Architecture:** Tom Dyer.
- **Coding (the parent: the `crexx` personality, tests):** Claude (Opus 5.5), grid chat.
- **cREXX:** Adrian Sutherland and contributors (MIT); upstream `develop` cdeee3f8, 1.0.0-beta.3; its single-threaded `rxlean` VM, RXBIN 008, unchanged.
- **The cREXX µMI guest adapter and RXBIN fixtures** (rexxos_crexx_umi v0.1-dev1): ChatGPT.
- **µMI BIOS 3 and qemu-umi:** Muse.
- **Other guests:** as in dev42.
- **Written by:** Claude (Opus 5.5).

## What dev43 adds

**Personality `crexx`** (`UmiNativeHost`, `UmiPool`, `UmiJobs`). ChatGPT's commissioning profile runs Adrian Sutherland's cREXX VM (rxlean, RXBIN 008) bare inside a QEMU guest under µMI BIOS 3: no OS, no network, no filesystem. It uses the same commissioning banks, judge, deadlines, guest limit and pools as the other personalities.
- The package is an RXBIN 008 module (`cReXx008`, at most 256 KiB), checked at load. The module's main program is run, and its integer result comes back as decimal.
- No argument, no slots, and only `main`, all refused before anything boots. Named procedures with typed by-value arguments are the next gate (ChatGPT's README).
- A module the VM cannot load or run is the job's own error, with code "" and no result.
- Hold with the ACK, and `-cpu max`, as ChatGPT's `qualify.py` does.
- The bundle (`GRID_UMI_CREXX_BUNDLE`) holds `guest.bin` as delivered (pinned `f2e73f56...`), the 40 MiB template with it at 0x400000 (pinned `faafb46f...`), and the eight fixtures.

## Tests (TCG, qemu-umi baseline, BIOS 3)

`unit_umi_crexx.rex`, 8/8, about 2.5 s:
- Eight RXBIN modules each ran in a fresh guest, every product right (63 121 0 -48 221 1000 35 9801).
- A non-RXBIN package is refused at load. A named procedure and an argument are each refused before anything boots.
- A module the VM cannot load is the job's error, and the µMI carries on after it.
- Eight cREXX jobs on a pool of four under UmiJobs took 0.5 s.

`unit_umi_mixed.rex`, 21/21. Six at once under one parent: three jobs each on two ooRexx, Java, Python, Rust, GA and cREXX µMIs, twelve QEMU guests, every answer right.

## Seen, sent to the owners

**ChatGPT's cREXX guest.** It waits for the DOWN sequence word to become nonzero and then refuses the request if the frame's words don't match. Muse found that a guest can read that word half-written, which here would mean a spurious refusal (exit 35) rather than a wrong answer. It also waits with PAUSE, not HLT.

**Muse's Java µMI dev28** (the sequence word fix) declares one export in every response that has none (since dev16). The parent refuses that reply, so dev43 still pins Java dev14.

# Earlier: rexxos_grid_emulator v0.1-dev42: a resident GA guest per µMI, frozen between invocations

- **Architecture:** Tom Dyer.
- **Coding (the parent):** Claude (Opus 5.5), grid chat.
- **GA µMI** (rexxos_umi_ga v0.1-dev1.1, used unchanged): specification by ChatGPT; engine, guest, `GaJob`/`GaOutput` and `ga_host` by Claude (Opus 5.5), GA chat.
- **Other guests:** as in dev41.
- **Written by:** Claude (Opus 5.5).

## What dev42 changes

**A resident GA guest.** The GA guest is designed to stay up and take invocations 1, 2, 3 ... dev41 booted a fresh one for every invocation. dev42 keeps one guest per µMI generation.
- Measured here under TCG, a 50-generation OneMax job takes **44–49 ms per invocation resident, 90–101 ms with a fresh guest**. The output bytes are the same either way and match the host engine.
- `GRID_UMI_RESIDENT=0` restores dev41's fresh guest per invocation.

**Frozen between invocations.** While waiting for its next invocation the GA guest busy-waits on DOWN (PAUSE). An idle resident guest burned a whole CPU here: 298 ticks in 3 s, under TCG. So the parent freezes it after each completion with SIGSTOP, and confirms every QEMU thread is stopped before reading UP, which keeps dev41's rule that UP is read only when no vCPU can write it. It thaws the guest (SIGCONT) for the next invocation.
- The parent froze it itself, so a frozen guest is never mistaken for a hung one.
- The guest's TSC stamps are per invocation, so the clock jump across a freeze does not enter them.
- In dev38 I argued against SIGSTOP parking for the Python guest's calibration problem (REQ-00011977). That still stands: there, parking would have hidden a busy-wait the parent cannot see the state of. The proper fix here is also the guest's: an HLT wait on a timer, reported to the GA chat.

**The CPU slot (dev40) is held per invocation, not per guest.** A helper process takes the slot lock for a boot and for each invocation, and releases it when the completion has been read. The helper also ends if the parent dies. A frozen guest holds no slot, so a pool larger than the slot count cannot wedge on idle guests.

**Anything other than an OK answer or the guest's own refusal ends the guest.** A protocol violation, crash, deadline or a guest that cannot be frozen ends it, and the next invocation boots a fresh one. The judge now expects invocation *k* from a resident guest, so a stale answer (invocation *k*−1 repeated) is refused.

## Tests (TCG, qemu-umi baseline, BIOS 3)

`unit_umi_ga.rex`, 19/19, about 6 s. New in dev42:
- One resident guest served all six invocations, refusals included.
- Between invocations the guest is in state T and uses no CPU: the same tick count a second apart.
- Resident and fresh give the host engine's bytes, with both timings reported.
- A resident fake that refuses invocation 1 properly stays resident. When it answers invocation 2 with a stale header it is refused, and the next invocation boots a fresh guest.

`unit_umi_mixed.rex` 20/20 (five guest types at once) and `unit_umi_bank.rex` 14/14 still pass.

# Earlier: rexxos_grid_emulator v0.1-dev41: the GA µMI as a fifth personality, the first over the mailbox ABI 2 banks

- **Architecture:** Tom Dyer.
- **Coding (the parent: the `ga` personality, its judge, the tests):** Claude (Opus 5.5), grid chat.
- **GA µMI** (rexxos_umi_ga v0.1-dev1.1, used unchanged): specification by ChatGPT; engine, guest, `GaJob`/`GaOutput` and `ga_host` by Claude (Opus 5.5), GA chat.
- **µMI BIOS 3 and qemu-umi:** Muse.
- **Other guests:** as in dev40. The Rust witness is Grok's.
- **Written by:** Claude (Opus 5.5).

## What dev41 adds

**Personality `ga`** (`UmiNativeHost`, `UmiPool`, `UmiJobs`). A GA job is a GADR slot directory, built by the GA package's own `GaJob~blob`; its job identity must be the parent's job name. The entry is `GA.ONEMAX`. The guest runs it and the output comes back as the result: a GADR directory with STATUS, RESULT, STATISTICS and, if asked, POPULATION, readable with the package's `GaOutput`.

**Transport: the production banks, not the commissioning one.** The other four personalities speak ChatGPT's UMIWIRE1 commissioning layout. The GA µMI speaks the mailbox ABI 2 banks (umi_abi2_witness dev4's layout) with ABI 1 text envelopes, exactly as the GA package's own parent drives it:
- the boot line `UMI ABI2 BOOT v=1 gen=1` at DOWN+0;
- readiness `UMI ABI2 READY gen=1` and the personality line at UP+0;
- the job in Bulk IN (+0x200000), the run envelope at +0x2000, the run header at +0x1000 with its sequence word written last (DOWN is read back first);
- the completion header at UP+0x1000, the response envelope at UP+0x2000, the output in Bulk OUT.

**One fresh guest per invocation, as for every bank personality here.** Inside the guest it is generation 1, invocation 1 (the guest refuses any other sequence); outside, the parent's own identity. The GA guest is resident by design (it would take invocation 2, 3 ...); keeping one resident per µMI is a later step.

**Reading UP only when nothing can write it.** QEMU is started with `-pidfile`; once the completion's sequence word is seen, the parent kills QEMU by that pid and waits for its shell, which is still alive, to record the exit (so the kernel has reaped it), then reads UP. The dev40 slot limit applies to GA guests too.

**The judge** refuses, and restarts the µMI, on:
- a completion header that is not generation 1, invocation 1, or has a nonzero reserved word;
- a response envelope over 4096 bytes, not LF-terminated, not printable, a line that is not key=value, a key that is not ABI 1's, a key twice, a required key missing, `v`/`gen`/`inv` other than 1, `out_off` other than 0, numbers that are not canonical;
- `out_len` beyond Bulk OUT; status other than OK or REFUSED;
- a REFUSED job that declares output or steps, whose message is not `GA REFUSED ...`, or that leaves bytes in Bulk OUT;
- an OK job whose output is not a GADR v1 directory with a matching total and in-bounds entries of known UP slot ids.

A job the guest refuses (`GA REFUSED reason=... detail=...`) is the job's own error, like a Python exception: code "", the refusal as the message, not a crash. A `GA FAULT` on the console ends the invocation at once as CRASHED.

**The bundle** (`GRID_UMI_GA_BUNDLE`): `preload.bin`, the 32 MiB template with the image at 0x400000, built here unchanged from the published package (NASM 2.16.01, g++ 13.3, binutils 2.42), pinned `efffcf8f...`. The package says its image is not byte-reproducible across toolchains, so the bundle carries the build rather than the parent rebuilding it. The bundle also holds `ga_host`, the package's host engine, which the tests use as the oracle and the parent never runs.

## Tests (TCG, qemu-umi baseline 42cb9003, BIOS 3)

`unit_umi_ga.rex`, 15/15, about 4 s:
- The built-in fitness identity is SHA-256 of its text.
- OneMax P=100 L=256, 50 generations: output byte-identical to the host engine; STATUS says 50 generations and 5000 evaluations.
- Exact replay on a fresh guest.
- P=200 L=512 to the optimum (512 after 172 generations), byte-identical.
- P=1, a job built for another identity, and an unknown entry: each the guest's own refusal, the job's error.
- An empty job is refused before anything boots.
- The guest's console comes back as the job output.
- Three hostile fake guests are refused: a key twice, OK with no output, a completion for another invocation.
- Eight jobs on a pool of four GA µMIs under UmiJobs, each output byte-identical to the host engine: 0.8 s.

`unit_umi_mixed.rex`, 20/20: five at once under one parent, three jobs each on two ooRexx, Java, Python, Rust and GA µMIs, ten QEMU guests, every answer right and the GA outputs byte-identical to the host engine, in 2.9 s.

# Earlier: rexxos_grid_emulator v0.1-dev40: a host-wide limit on QEMU µMI guests running at once

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).
- **Guests:** as in dev39. The Rust µMI witness is Grok's (Tom Dyer, 16 Dec 2026); dev39 recorded its author as not named, because rust-umi.zip carries no credits.

## Why

Twelve QEMU guests on two CPUs (the four-language test under TCG) made a Python guest refuse its clock at boot, QEMU exit 49, in about half the runs here. UmiJobs ran the item again on a fresh guest, so the tests passed, but the parent was causing the fault it then recovered from. Muse found the same cause under a 1.5-CPU quota: guests competing for the CPU starve one that is calibrating its TSC.

## What dev40 adds

- **Each bank guest takes one of N slot locks before QEMU starts.** The lock is `flock` on `DIR/slot.K`, held on a file descriptor by the guest's own shell and by QEMU. The kernel drops it when they end, however they end, so a killed guest or a dead parent leaves no stale slot.
- **The job's deadline starts when the slot is taken.** A guest that waits longer than `GRID_UMI_SLOT_WAIT` seconds (default 600) is refused with DEADLINE "no guest slot within ...".
- **`GRID_UMI_MAX_GUESTS`** sets N; 0 turns the limit off (dev39's behaviour). Unset, N is one per CPU this process may use (`nproc`), no more than the cgroup quota in `cpu.max`, and at least 1.
- **`GRID_UMI_SLOT_DIR`** is the lock folder (default `/tmp/grid-umi-slots-UID`). Every parent that names the same folder shares the limit, so it holds across processes, not only within one.
- The limit needs `flock` (util-linux). Without it, a bank guest is refused unless `GRID_UMI_MAX_GUESTS=0`.

## Tests (passing here, TCG, qemu-umi baseline, BIOS 3)

`unit_umi_bank.rex`, 14/14. Three checks are new:
- **The limit is kept.** A pool of four µMIs whose fake QEMU counts the guests running at once ran 12 guests, never more than 2 with `GRID_UMI_MAX_GUESTS=2`. Negative control: with the limit off, the same test sees 4 and fails.
- **A held slot.** With every slot held by an outside process, a guest is refused after `GRID_UMI_SLOT_WAIT`.
- **A released slot.** Once the holder is killed, the next guest runs.

`unit_umi_mixed.rex`: 19/19. Four languages at once now take 2.3 to 2.8 s, where they took 1.3 to 1.6 s. In five runs since the change there has been no exit 49.

## Seen, not caused here: the Java guest's UP run header

The Java µMI (Muse's dev14) sometimes writes a wrong generation into the UP run header. In five runs of the mixed test it did so three times, in two of the runs. Each time, the parent refused the answer ("UP run header is not this invocation's") and UmiJobs ran the item again. The kept evidence shows UP+4104 = `41 42 00 00 00 00 00 00` where the invocation is `41 42 0f 00 ...` (1000001): byte 2 is zero. DOWN held the right value. Sent to Muse.

# Earlier: rexxos_grid_emulator v0.1-dev39: a fourth guest, the Rust µMI witness; four languages under one parent

- **Architecture:** Tom Dyer.
- **Rust µMI witness:** rust-umi.zip (15 Dec 2026), by Grok (named by Tom Dyer after dev39 was published; the archive carries no credits). It is freestanding `no_std` Rust; its transport is checked field by field as in ChatGPT's bank-entry.cpp.
- **Other guests:** as in dev38.
- **Parent coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

## What dev39 adds

- **Personality `rust`** (`GRID_UMI_RUST_BUNDLE`), pinned:
  - `guest.elf64` `38431d84...`;
  - the template made from it by Muse's `make_template.py`, `b3c80fe2...`;
  - BIOS 3 only, boot flag 0.
- **No job code runs in it.** Its fixed work is FNV-1a 64 of the request frame, with a job log. The program is the entry name, and the argument goes as its bytes.
- **`UmiNativeHost~lastFrame`** returns the bank frame last sent, so a test can check a witness that answers about what it received.
- **QEMU exit 49 and 35 are named in the result** (from dev38's final build): 49 is "the guest refused its clock or entropy at boot", 35 is "the guest refused the request or the job".

## Tests (passing here, TCG, qemu-umi baseline, BIOS 3)

`unit_umi_mixed.rex`, 19/19:
- The Rust guest's FNV-1a of the frame equals the parent's own of the frame it sent. Its job log comes back.
- **Four languages at once under one parent:** three jobs each on three ooRexx, Java, Python and Rust µMIs, twelve QEMU guests in all, every answer right, in 1.3 s.

# Earlier: rexxos_grid_emulator v0.1-dev38: three languages under one parent: ooRexx, Java and genuine CPython µMIs

- **Architecture:** Tom Dyer.
- **Python µMI v0.1-dev10:** ChatGPT. It is genuine CPython 3.13.5, freestanding x86-64, booted by µMI BIOS 3, with no Linux.
- **Java µMI v0.1-dev14:** Muse.
- **ooRexx guest:** ChatGPT (Standard 16/40 bundle).
- **BIOS 3 and qemu-umi:** Muse.
- **Parent coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

## What dev38 adds: the python personality

`GRID_UMI_PYTHON_BUNDLE` names a folder with ChatGPT's `python-guest.bin` (pinned `486b0a6b...`) and the 40 MiB template made as ChatGPT's fixture makes it: zeros, the BIN at 4 MiB (pinned `fe17837f...`).

- **Boot:** BIOS 3 only, with `-cpu max`, because the guest needs RDRAND.
- **Boot flag 1:** the guest holds its answer until the ACK. When UP's sequence word equals the invocation, the parent writes the ACK at DOWN+0x5000. It reads UP once, only after QEMU has exited 33. Exit 33 before the ACK is refused.
- **The program** is the job's source as sent, with `main(a, s)`. A UmiJobs entry other than `main` gets a `main` that calls it. The argument goes as its bytes, and slots go as the standard descriptors.
- **A Python exception** (API status 1) is the job's own error, and its message is the guest's last stderr line, e.g. `ValueError: rollback`.

## Tests (passing here, TCG, qemu-umi baseline, BIOS 3)

`unit_umi_mixed.rex`, 15/15:
- **Python on its own:**
  - a job's own function with json and print gives `[64, "ok"]`, and "from CPython" arrives as JobOutput;
  - the exception becomes the job's error, with its text as the message;
  - binary slots with an embedded NUL go in, and the output slot comes back to the parent.
- **Three languages at once under one parent:** 4 ooRexx, 4 Java and 4 Python jobs on four µMIs each, twelve QEMU guests in all. Every cube is right in all three, in 2.2 s.
- One CPython job takes about 0.8 s, boot included.

# Earlier: rexxos_grid_emulator v0.1-dev37: Muse's Java µMI dev14, and NetRexx in it under the ooRexx parent

- **Architecture:** Tom Dyer.
- **Java µMI dev14:** Muse. It is a freestanding x86_64 JVM core shaped to the Java ME API profile: java.lang, java.util, java.io, threads, monitors, Throwable. It runs job-brought runtimes as ordinary bytecode.
- **NetRexx runtime classes and testdate.class:** in Muse's bundle; not copied into this package.
- **Parent coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

## What dev37 changes

- **The Java personality now pins Muse's dev14 guest:** `guest.elf64` `686beea4...`, and the template made from it by Muse's `make_template.py`, `305cab45...`. dev36 pinned dev8.
- **A Java job's bundle may carry up to 60 classes,** where the transport allows 64 slots. Class names may hold `$` for nested classes, which NetRexx's runtime has (`Rexx$RxMap` and others).
- **New test:** `unit_umi_mixed.rex` runs a compiled NetRexx program, `testdate.class`, with NetRexx's 42 runtime classes: 43 slots in all, brought by the job. It runs in the Java µMI under the ooRexx parent, and `main` returns 0, in 1.35 s under TCG. The guest returns no console log, so what `testdate` printed is not checked here; only its completion and return are.
- **The rest of the mixed test still passes against dev14** (10/10): dev8's classes, and four ooRexx with four Java µMIs at once.

# Earlier: rexxos_grid_emulator v0.1-dev36: two languages under one parent: ooRexx and Java µMIs at once

- **Architecture:** Tom Dyer.
- **ooRexx guest:** ChatGPT (the pinned Standard 16/40 bundle).
- **Java guest and its classes:** Muse (Java µMI v0.1-dev8: a freestanding bytecode interpreter, multi-class slots, statics, switch, exceptions, mark-sweep GC). `examples/java/*.class` are Muse's, unchanged.
- **µMI BIOS 3 and qemu-umi:** Muse.
- **Parent coding:** Claude (Opus 5.5).
- **Written by:** Claude (Opus 5.5).

## What dev36 does

Each `UmiNativeHost`, and so each `UmiPool`, now has a personality: `rexx` or `java`. It is set as the pool's fifth argument, or by `GRID_UMI_PERSONALITY`. The bank transport, the QEMU lifecycle, the hostile-input judge, deadlines, pools and UmiJobs are shared. Only the program builder differs.

- **rexx:** unchanged from dev35.
- **java:** bank transport only, booted by µMI BIOS 3 only.
  - The job's code is a class bundle, UMIJAR1. `load` checks every entry is `name.class` with class-file magic, and accepts at most 16.
  - Each class goes to the guest as an input slot, so nothing of the job is built into the guest.
  - The program is `method arg`: one whole number or none, checked before anything boots.
  - Pins: Muse's `guest.elf64` (`3cb378e3...`), and the 40 MiB template made from it by Muse's `make_template.py` (`f848b6cd...`).
  - `GRID_UMI_JAVA_BUNDLE` names the folder.

## Tests (passing here, TCG, qemu-umi baseline, BIOS 3)

`tests/unit_umi_mixed.rex`, 9/9:
- `Main.compute 0`, with Main.class and Helper.class sent as slots, gives 100. `Cube.cube 5` from the same bundle gives 125.
- A method the bundle has not got stops the guest (QEMU exit 35), and the result is CRASHED, never an answer.
- `load` refuses a non-bundle, and refuses a "class" that is not a class file. A non-integer argument is refused before anything boots.
- **Four ooRexx µMIs and four Java µMIs at once under one parent:** 8 ooRexx and 8 Java jobs, 16 QEMU guests in all, every cube right in both languages, 1.4 s.

## Notes for Muse's guest

- It picks the first class that has the named method. Two classes with the same method name would be ambiguous; `Class.method` in the program would settle it.
- It returns no export descriptors, so a provision with output slots is refused by the parent's judge, as it should be. Output slots need the guest to write UMIOUT01 export descriptors.

# Earlier: rexxos_grid_emulator v0.1-dev35: a µMI is a real QEMU guest, the job through the DOWN/UP banks

- **Architecture:** Tom Dyer.
- **Guest:** ChatGPT's genuine native ooRexx in the pinned Standard 16/40 bundle. This is Codex's build of ChatGPT's dev38 candidate, archive `aa543a93...`, `guest.elf` `b16596fd...`.
- **Commissioning bank layout:** ChatGPT's (UMIBNK01, UMIBRD01, UMIWIRE1, flag 0). It is not production ABI 2.
- **qemu-umi and µMI BIOS 3:** Muse.
- **Parent side:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## What dev35 does

`GRID_UMI_GUEST=bank` makes every MI's µMI a real QEMU guest per invocation. It shares one frame codec with dev34's stdio transport: the parent builds UMIIN001 and judges UMIOUT01 as hostile input. Only the transport differs.

- **Settings:** `GRID_UMI_BANK_BUNDLE`, `GRID_UMI_QEMU`, `GRID_UMI_ACCEL`, `GRID_UMI_BOOT`, and `GRID_UMI_BIOS` or `GRID_UMI_FIRMWARE`.
  - The four bundle files are pinned by SHA-256; anything else is refused.
  - `GRID_UMI_ACCEL` must be `tcg` or `kvm`, said explicitly.
  - `GRID_UMI_BOOT` is `kernel` (preload-jump.elf through the firmware) or `rom` (Muse's BIOS 3, pinned `724353a4...`).
  - QEMU's SHA-256 is recorded in the backend name.
  - Nothing falls back.
- **Each invocation:**
  - Fresh sparse 16 MiB DOWN and UP banks and a fresh identity.
  - QEMU starts in its own process group. Main RAM is the preloaded template, `share=off,readonly=on`; DOWN is `rom=on` at 0x100000000 and UP is at 0x101000000.
  - The parent waits for UMIBRD01 in UP, then writes the frame (with its final `a5`), the UMIWIRE1 envelope and the header fields, reads DOWN back, and writes the sequence word last.
  - After QEMU exits 33 the parent reads UP once: the header must be this invocation's, the envelope must be 64 B to 8 MiB, and the frame is then judged as in dev34.
  - Any other exit is CRASHED, with QEMU's last line. A guest that exits 33 without readiness is refused. The deadline kills the group.

## Tests (passing here, TCG; no /dev/kvm on this host)

- `tests/unit_umi_bank.rex`, 11/11. It passes with stock QEMU 8.2.2 through SeaBIOS, and with Muse's frozen qemu-umi (`42cb9003...`) under BIOS 3:
  - A routine's result comes back with the parent's digest. One invocation takes about 0.2-0.45 s, boot included.
  - What the job says arrives as its JobOutput. REXX_ERROR 42.3 and `json.cls` work.
  - DEADLINE kills the group.
  - Slots work, including an absent output.
  - 12 items on a pool of six guests take 1.2-2.1 s.
  - Three fake QEMUs: exit 35 is CRASHED; exit 33 without readiness is refused; a wrong UP header is refused.
- `examples/umi_bank.scn` with `GRID_UMI_GUEST=bank`:
  - CustomerFile runs in waves of six real QEMU guests. The live MI is killed after step 12, and the backup carries on with its own guests.
  - A StepJob runs alongside.
  - Both equal the unsplit reference. The whole grid run takes 34 s.
- With `GRID_UMI_ACCEL=kvm` on this host, QEMU exits 1 ("failed to initialize kvm"). That is reported as CRASHED with QEMU's words, never quietly run under TCG.

## Not yet

- **The bundle is not yet in the repository.** It is ChatGPT's candidate. The suite runs the bank tests when `GRID_UMI_BANK_BUNDLE` names the bundle, and says SKIP and why otherwise. Once the bundle is published, it will be required.
- **KVM:** not run here.

# Earlier: rexxos_grid_emulator v0.1-dev34: the µMI's guest can be ChatGPT's genuine native ooRexx, no QEMU

- **Architecture:** Tom Dyer (15 Dec 2026: "based on dev37 we are at a point where you can effectively spawn the uMI running the uMI environment when testing, no qemu").
- **Native interpreter, guest runtime and wire format:** ChatGPT (rexxos_micro_mi v0.1-dev37, native commissioning transport v1; REQ-00011821). Its `commissioning/emulator/README.md` is authoritative.
- **Parent side and emulator coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## What dev34 does

`GRID_UMI_GUEST=native` gives every MI's µMI pool `src/UmiNativeHost.cls` in place of the Rexx stand-in. `GRID_UMI_NATIVE` names `native-emulator.elf`.

- **No fallback.** The executable is checked against its pinned SHA-256 (`5af807d2...`) before first use. A missing or different binary is an error, never a quiet return to the stand-in.
- **One fresh static ELF child per invocation.** Each child gets its own network namespace and process group, one `UMIIN001` request on stdin and nothing else.
- **The response is hostile input.** The `UMIOUT01` response is read as one snapshot, with exact header, identity, sizes, every approved output in order and within capacity, and exact EOF. A breach is REFUSED. A child exiting other than 0 is CRASHED, whatever it wrote. The deadline is the parent's: the process group is killed and the result is DEADLINE.
- **The same interface as UmiHost.** `UmiJob`, `UmiJobs`, `UmiPool`, waves and the RTO path run unchanged.
  - The program sent is the job's directives. Line 1 (the line the parent already blanks) dispatches to the entry routine, and a small adapter gives `.umifiles` and `.umilog` over the guest's own streams.
  - The provision's slots go as the transport's descriptors: input 1, work 2, output 3. Slot names follow ChatGPT's rule: `/`-separated segments, 1-249 bytes. The stand-in now runs in its slot folder, so a job can also open slots by name as streams, as it does natively.
  - The child's stdout and stderr are the attempt's JobOutput and JobErrors.

## What this transport does not have (ChatGPT's README; refused here, not faked)

- No service exchange: a `run(sf)` job is REFUSED.
- No injected libraries: a provision that names one is REFUSED.
- No runtime log rings.
- No warm reuse.
- It is not QEMU and not the ABI 2 banks.

## Tests (passing here)

- `tests/unit_umi_native.rex`, 21 checks:
  - A different binary is never run.
  - The entry routine runs, and the parent's digest checks the result.
  - A Rexx error arrives as REXX_ERROR 42.3, and `json.cls` works.
  - A job that never ends: DEADLINE, and the group is killed.
  - A new generation holds nothing.
  - Services and libraries are refused.
  - Inputs, work and outputs work, including an absent output. An input is read-only; an unprovisioned name and an over-capacity output are refused.
  - 27 items on a pool of six native µMIs take 0.4 s.
  - Six hostile children, each refused or CRASHED: exit 22, wrong magic, another invocation, trailing bytes, torn, and a declared 16 MiB result.
- `examples/umi_native.scn` with `GRID_UMI_GUEST=native`:
  - CustomerFile runs in waves of six on native µMIs. The live MI is killed after step 12, and the backup carries on with its own native pool.
  - A StepJob runs step by step.
  - Both results equal the unsplit reference.
- The suite takes the executable from `packages/rexxos_micro_mi_v0.1-dev37` (restored from its `.gz` into the work folder). Without that package the suite FAILs.

# Earlier: rexxos_grid_emulator v0.1-dev33: the suite in two Autobuild tests

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

dev31 failed at Autobuild, and not on a test. The suite ran for 3000 s, the test's limit, and was stopped during `service_store_processes.scn`, near the end (run 20261215T130416Z-66f11859e984-3717d9b1, `timed_out: true`). Here the whole suite takes about 50 minutes. The limit was set in this package's own `integration.json`; the decision to keep everything in one test was mine. dev32 adds more and would time out the same way.

`tests/run_tests.sh` now takes `GRID_PART`:
- `A`: the first half, up to and including the µMI block.
- `B`: the second half, from the Queue Fabric carriers on.
- Unset: both halves, as before.

`integration.json` declares two tests, each with 3000 s. No test is removed or weakened.

dev32 also failed at Autobuild (run 20261215T135626Z-7af146a829b0-20fb7e69), in `unit_umislots.rex`. I had taken the interpreter's `librxmath.so` from `../lib` beside the `rexx` binary. That holds here; the Autobuild host's ooRexx keeps its libraries elsewhere. The library is now found beside the interpreter's own `librexx`, as `ldd` resolves it (`GRID_RXMATH`), and a missing library is a FAIL that says so rather than a Rexx error. Apart from these tests, the code is dev32's unchanged.

# Earlier: rexxos_grid_emulator v0.1-dev32: a µMI generation's provision (injected libraries, file slots, log slots)

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).
- Slot and log layouts follow ChatGPT's native µMI (lane rexxos-micro-mi): file slots dev20, log slots dev21. The emulator stands in for them; it does not define them.

## The requirement

Tom Dyer, 15 Dec 2026: "I added injection of specially compiled external libraries as a requirement. In the emulator we will use normal libraries to load I suspect. I have also specified the log and file slots, as the file system is very tightly specified."

## What dev32 does

`src/UmiProvision.cls` is what a generation is given before its guest starts. The parent builds it, and `UmiHost~provide(p)` gives it to every generation from the next start, fresh each time.

- **Libraries.** `p~library(name, path, sha256)` reads the file once and injects only if those bytes have that SHA-256; the bytes hashed are the bytes installed. At start they go to `lib.<gen>/lib<name>.so`, first on the guest's `LD_LIBRARY_PATH`. At LOAD the guest refuses a package whose `::REQUIRES ... LIBRARY` names a library not injected. The stand-in's own image libraries (`rxunixsys`) need no injection.
- **File slots** (ChatGPT dev20). `p~input(name, bytes)` is read-only to the guest. `p~work(name, cap)` and `p~output(name, cap)` are writable and bounded: at most 64 writable slots, 16 MiB a slot, 64 MiB in all. The guest has `.umifiles~read/write/append/size`; any other name does not exist. The parent takes an output with `h~collect(name)`: only a slot it declared OUTPUT, no bigger than its capacity, one snapshot. An output over its capacity is a breach: refused, and the guest restarted.
- **Log slots** (ChatGPT dev21). Four 16 KiB rings: RuntimeEvents and RuntimeErrors per generation, JobOutput and JobErrors per attempt. The job's SAY and `.error` go to JobOutput and JobErrors, `.umilog~event` to RuntimeEvents, and a Rexx error to JobErrors and RuntimeErrors. The parent reads them with `h~logs(gen)` from outside, as hostile text: exact size, a header it can parse, printable ASCII only, or reported torn. When it stops a generation (crash, deadline, breach) it keeps them and logs the last error line.
- `UmiPool~provide(p)`: one provision for an MI's µMIs (Tom: one shared image per MI).
- **In a scenario:** `JOB ... umiprovide=FILE`. The file sits beside the scenario, with lines `lib <name> <path> <sha256>`, `input <name> <path>`, `work <name> <capacity>` and `output <name> <capacity>`. Each MI that hosts a part gives its pool the provision; a second, different provision on the same MI is refused. A job that needs an injected library is never compiled in the runner or in an MI, because ooRexx loads a package's libraries when it compiles it. The runner's reference run is therefore made in a µMI of its own, given the same provision.
- **Runner fix carried from dev31:** a syntax error in the runner stops the grid and exits 2.

The "specially compiled" library in the test is an ordinary one, as Tom expected: ooRexx's `librxmath.so`, copied as `libumimath.so`, a name that exists nowhere else. A package that calls `RxCalcSqrt` through it can only have loaded the injected copy.

## What the emulator cannot do

The stand-in guest is an ordinary ooRexx process. The slot API and the LOAD check are rules it keeps, not walls. A job can still open a file by name, and the check is lexical, so a library loaded at run time (`RxFuncAdd`, `.Package~loadLibrary`) is not caught. The network namespace is the only wall. In ChatGPT's µMI there is no file system and no library but the injected ones. `tests/unit_umislots.rex` uses that gap on purpose: a job writes its output slot past the API, so that the parent's check at collect can be shown.

## Tests (passing here)

`tests/unit_umislots.rex`, 27 checks:
- A library whose file is not its SHA-256 is not injected.
- The injected library loads and runs.
- The same package is refused in a µMI given nothing, and so is a package naming a host library (`rxmath`) that was not injected.
- An input, a work slot and an output are used and collected. Read-only, capacity and unknown names are refused.
- A 16 KiB ring keeps the last 16384 of 40000 bytes.
- A guest killed mid-RUN: its JobOutput, read from outside, holds what it said before it died.
- A new generation's slots are fresh.
- An output over capacity: refused and restarted.
- Torn log headers and sizes are reported.
- A pool's µMI gets the pool's provision.

- `umi_provision.scn`: `RootSum` sums square roots through `RxCalcSqrt` in `umimath`. Its live MI is killed at step 3; the backup, provisioned the same, carries on. The result equals the reference (rootsum=1830).
- Negative control: the same with a SHA-256 that is not the library's. The run stops before anything runs (rc 2).

`unit_umi.rex` (26) and `unit_umijobs.rex` (10) still pass.

## Not yet

- Process mode (`MODE processes`) with `umiprovide`: written for, not yet run.
- The residency-label match on a provision (ChatGPT dev25: per parent MI and exact residency label).
- The 32 per-library log slots (ChatGPT dev26), and the UTC time anchor at boot (dev30).
- The manifest encoding is the emulator's own (`lib name size sha`, `slot name kind cap [len sha]`); ChatGPT was asked for the native one (REQ-00011729), and for how `::REQUIRES ... LIBRARY` resolves in the native guest.

# Earlier: rexxos_grid_emulator v0.1-dev31: the lease, for an MI that is stopped and then goes on

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## The problem dev30 left open

A live MI stopped (SIGSTOP, a long pause, cut off) and then resumed is a zombie. While it was stopped, its backup took over and sent a ONCE effect itself. When the zombie resumes, it carries on where it was and sends the same effect again. Storage writes are fenced by epoch at the Storage Fabric; an outside service fences nothing unless it is built to.

## What dev31 does

**A lease from the backup, not from the clock.** Before each ONCE effect the live asks its backup for a lease on that call (`LEASE?` with its epoch).
- The backup grants it only while it holds the replica at that epoch and has not taken over, and it records the grant.
- The live sends only if the grant came back within 2 s of asking; otherwise it asks again.
- A backup that takes over with that call uncertain first waits out any lease it granted on it (2 s plus 1 s margin), then asks CHECK or holds.
- A zombie asks a backup that has since become the live, and is refused: `LEASE REFUSED`, then `FENCED`, then it stands down.
- Durations are each measured on one clock; no two clocks are compared.

**Why not the live's own clock.** Two earlier tries failed on `zombie_processes.scn`:
- The live's heartbeat age is renewed by the first heartbeat after it resumes, so a time-only lease renewed itself.
- Its MU's service table learned of the takeover in the other site about 10 s later, so a fresh view still named it live.

**The limit, and what closes it.** A process stopped after its last check, lease in hand, can still send late, and nothing inside an MI can stop that.
- `OUTSIDE target FENCE` gives the service the one remedy: it refuses an effect whose epoch is older than one it has taken for the part (`REFUSED BY bank`).
- The test suite shows both sides. `zombie_leased.scn` passes with FENCE, and the same run without FENCE gets the payment twice.

**Emulator fidelity:**
- In threads mode a FREEZE now holds the MI at the effect, as SIGSTOP holds a process.
- A trap point sleeps only on the first pass for a call. Before, the promoted live's repeated 3 s trap sleep outlived every lease it was granted.

## Tests (passing here)

- `zombie.scn`: stopped at `tosend`. The backup takes over, CHECKs and sends; the woken live is refused a lease and stands down.
- `zombie_processes.scn`: the same with SIGSTOP and SIGCONT.
- `zombie_leased.scn`: stopped at `leased`. The bank refuses epoch 1.
- Negative controls:
  - `GRID_NEGATIVE_CONTROL=no-lease` on `zombie.scn` gets the payment twice.
  - `zombie_leased.scn` without FENCE gets it twice.
- All dev30 `once_*` scenarios still pass with the lease round trip in every ONCE.

## A runner defect found by the suite

The no-FENCE run first hung: its scenario, copied to the work folder, named `PayRun.cls` beside itself, so reading it raised a syntax error. That ended the runner's main program, but the grid's threads kept the process alive, so the suite waited for ever. Now the runner traps a syntax error, says `GRID RUNNER ERROR`, stops the grid and exits 2. The test copies `PayRun.cls` beside its scenario and runs under `timeout 300`.

## Timing

The zombie scenarios freeze for 8 s against a 5 s takeover. At 6 s, on a loaded host, the thaw once came 7 ms before the promotion (the freeze timer counts whole seconds). The old live's send then reached the bank first and the backup's CHECK found it, which is also correct but not what the scenario names.

## Not tested

The backup's wait-out of a lease it granted. It needs a takeover within 3 s of a grant, and the emulator's takeover takes 5 s.

---

# rexxos_grid_emulator v0.1-dev30: run(sf) jobs in µMIs, and the HELD rule for effects that must happen once

- **Architecture:** Tom Dyer. The µMI has no doors, only a peep hole; the MI is resilient and the µMI need not be; replicate the work, not the worker.
- **Coding:** Claude (Opus 5.5), grid chat. The µMI and its mailbox ABI (service requests up, answers down) are ChatGPT's.
- **Written by:** Claude (Opus 5.5).

## What it adds

**The µMI's one door out.** A RUN may make service requests to its MI (`.umiservice~call(op, data)` in the stand-in guest; ABI 2's service bank on the real one).
- The MI reads each request as hostile input, as it reads a reply: one snapshot, exact fields, this generation and invocation, the next sequence number, an operation the MI offers, data within bounds and matching its SHA-256.
- A breach is REFUSED and the µMI restarted. The MI's own refusal (its handler raised) is an ordinary answer, raised in the guest as the job's Rexx error.
- Time the MI spends serving does not count against the RUN's deadline.

**run(sf) jobs in a µMI** (`JOB ... umi` on a durable class; the µMI itself says whether the class is a run(sf) job, so the MI never parses the source).
- Each Storage Fabric call is a service request. The MI does it through the platform exactly as for a job in the MI: intent journalled to the backup, then the effect, then done.
- So **the µMI never does an outside effect**, and a µMI that dies leaves no effect uncertain. Its run starts again in a new generation; the platform rewinds, and every call already done returns at once, the last checked against the chain.

**ONCE effects and the HELD rule.** `sf~once(target, data)`: an effect at an outside service that must happen at most once (a payment, a message). Journalled like a create, but never simply redone.
- Only an **MI** that died between a ONCE call's committed intent and its done can leave its outcome unknown. Its backup then:
  - asks the service, if the service answers CHECK for the effect's key (`part#call`): `RESOLVED ... by CHECK`;
  - otherwise **HOLDS** the part: nothing more runs until an operator says `RESOLVE mi part DONE` (it happened: carry on) or `NOTDONE` (it did not: send it now).
- The same rule as NewShell's UNCERTAIN steps and migratable_job's `START_PENDING_PLACEMENT_HELD`.
- Outside services are emulated by ledgers (`GridOutside`, in `GRID_OUTSIDE`). They do not deduplicate, so a duplicate shows. `AUDIT OUTSIDE` counts effects received twice.
- Scenario lines: `OUTSIDE target [CHECK]`, `ON HELD part command` (the operator; `@live` is the MI that held). Commands: `RESOLVE mi part DONE|NOTDONE`, `KILLUMI mi`. New trap phases for ONCE calls: `tosend`, `sent`.

**Fixed on the way:**
- `UmiHost~stop` is unguarded and for good. A RUN waiting in another thread held the lock, so a stopping MI hung, and a stopped µMI was restarted.
- A killed MI's thread went on after the `commit` trap and performed the call. For a create that was harmless (idempotent, epoch-fenced); for a ONCE it sent the effect twice. It now stops there, as it already did after `stored`.

## Tests (passing here)

- `tests/unit_umi.rex` gains 7 service checks (26 in all):
  - two requests in one RUN;
  - the MI's refusal as the job's error, no restart;
  - serving time not counted against the deadline;
  - an operation not offered, a request in a RUN given no service, a lying digest and a request out of sequence, each refused with a restart.
- `umi_durable.scn`: FileMaker, 200 calls, in a µMI. Its µMI killed at call 60 (rerun, calls 1-60 at once); the live MI killed at call 140 (backup in another site). Every file once, at two sites.
- `once_held.scn`: killed after batch 2 was sent, before done; HELD; operator DONE; the bank has 4 batches, none twice.
- `once_notdone.scn`: killed after batch 2's intent, before the send; HELD; operator NOTDONE; sent once.
- `once_check.scn`: the bank answers CHECK; resolved with no operator.
- `once_commit.scn`: killed between ACK and COMMIT; the backup sends it once, the dead MI nothing.
- `once_held_processes.scn`: once_held with one OS process per MI.
- Negative control: `once_held.scn` with `GRID_NEGATIVE_CONTROL=redo-once` fails, because the bank gets batch 2 twice.

## Not yet

- **A partitioned live, not dead, can still send a ONCE effect after its backup is promoted.** Storage writes are fenced by epoch; outside services are not. The service would need to refuse an older epoch for the part (fencing at the outside service), or the MI must hold a lease before any ONCE. Not built.
- Resident services in µMIs.
- The real µMI's service bank (ABI 2) carrying these requests: here it is the stand-in guest and files.

---

# rexxos_grid_emulator v0.1-dev29: Queue Fabric over ChatGPT's QGRAPH2 service too

- **Architecture:** Tom Dyer.
- **QGRAPH2 service and codec:** ChatGPT (`oorexx_queue_fabric_xtp_qgraph2` v0.1-dev1, `oorexx_queue_fabric_graph_codecs` v0.1-dev2). The service's four files are in `carrier/qgraph2`, unchanged, and `tests/vendor_check.sh` checks that.
- **Coding (emulator, dev29):** Claude (Fable 5.2), grid chat.
- **Written by:** Claude (Fable 5.2).

## What changed

- **`GRID_QF_CARRIER=qgraph2`** runs every MU and MI over `queue.transport.qgraph2`: the object graph goes on the wire in binary, and any message is sent whole.
- **`examples/stream.scn`** passes over both `stream` and `qgraph2`: a 127 KB job hand-off, a live MI killed, the backup promoted, the result equal to the unsplit run.
- The service runs here on Queue Fabric v0.9-dev8, the version the emulator already uses.

## Measured here (two units in one process, each way, payload to delivery)

| Payload | queue.transport, pieces | stream | qgraph2 |
| --- | --- | --- | --- |
| 1 KB | 0.08 s | 0.08 s | 0.08 s |
| 60 KB | not measured | 0.16 to 0.34 s | 0.11 to 0.14 s |
| 127 KB | 10.8 s | 0.19 to 0.28 s | 0.13 to 0.19 s |
| 250 KB | not measured | 0.42 to 0.49 s | 0.16 to 0.26 s |
| 400 KB | not measured | refused | 0.23 to 0.30 s |
| 900 KB | not measured | refused | 0.39 to 0.40 s |

Not measured: wire bytes per message. The emulator's lane hides the transport's frame counter; ChatGPT's own gate measures that.

## Not tested

- Only the targeted tests were run locally for dev29 (unit_jobs, vendor_check, stream.scn on both carriers, processes.scn on the default carrier). The full suite last ran on dev28.
- Whether qgraph2 has the String-subclass defect found in the stream service: the emulator's plain-String workaround is on for both.

---

# rexxos_grid_emulator v0.1-dev28: Queue Fabric over ChatGPT's multipacket stream service

- **Architecture:** Tom Dyer.
- **Stream service:** ChatGPT (`oorexx_queue_fabric_xtp_multipacket` v0.1-dev1, Autobuild PASS 20261214T183334Z-2f48f7e051d1-b4d48459). Its three files are in `carrier/stream`, unchanged, and `tests/vendor_check.sh` checks that.
- **Coding (emulator, dev28):** Claude (Fable 5.2), grid chat. Earlier versions: Claude (Opus 5.5).
- **Written by:** Claude (Fable 5.2).

## What changed

- **`GRID_QF_CARRIER=stream`** runs every MU and MI over `queue.transport.stream`. A message of any size up to the service's limit is one Queue Fabric message, sent whole. The emulator cuts nothing into pieces in this mode.
- **Carrier classes moved.** The grid kit's are in `carrier/kit` (still the default, `xtp-udp`); `bin/grid-emulator` puts one folder or the other first on `REXX_PATH`.
- **`examples/stream.scn`:** the job that `strict.scn` refuses on `queue.transport` (a 126,916-byte hand-off) runs: sent whole, a live MI killed, the backup promoted, result equal to the unsplit run.
- **`GridQfTransportTrace`:** an exception inside a transport's `deliver` is written to stderr. Queue Fabric otherwise reports only "delivery adapter exception".

## Measured here (two units in one process, each way)

| Payload | Time |
| --- | --- |
| 1 KB | 0.08 s |
| 60 KB | 0.16 to 0.34 s |
| 127 KB | 0.19 to 0.28 s |
| 250 KB | 0.42 to 0.49 s |
| 400 KB | refused: `XTP_COMPACT_FRAME_REJECTED:6407172` |

The same 127 KB took about 10.8 s as pieces on `queue.transport`.

## Found (reported to ChatGPT)

- **A String subclass is refused at deliver time, after put accepted it.** The stream service raised "Payload class is not queue-persistable: JsonString" for a BASELINE whose state had been read from JSON. The message then stayed at the head of the send queue, and the MI's heartbeats queued behind it, so the MI was taken for dead. The emulator now sends plain Strings in this mode (`gridPlain`).
- **The limit counts wire bytes at 16 to 1.** A 400 KB payload is 6.4 MB of wire and is refused; 250 KB passed.

---

# rexxos_grid_emulator v0.1-dev27: work farmed out to an MI's µMI pool; each wave an RTO step

- **Architecture:** Tom Dyer, 13 Dec 2026. The MI runs work over a pool of µMIs (his `jobs~add` / `jobs~start` / `jobs~wait` / `jobs~results`, with auto retry and the µMI assigned out of a pool). The work "would effectively be an rto", and "if the uMI runs fail, your initial move is state~rollback". A failed MI's job reruns the µMIs' uncommitted part on another MI: the work is replicated, not the µMI.
- **Coding:** Claude (Opus 5.5), grid chat. The µMI and its mailbox ABI are ChatGPT's.
- **Written by:** Claude (Opus 5.5).

## What it adds

**`src/UmiJobs.cls`**
- **UmiPool:** an MI's µMIs, each started when first used.
- **UmiJobs:** Tom's API as he wrote it. `jobs~add(routine, file)` takes one chunk per call. Items run on whichever µMI is free; results come back in the order added, and `say jobs~results` prints one result a line.
  - A failure on the µMI side (CRASHED, DEADLINE, TRAP, REFUSED) sends the item back to the pool, to run on a new generation, up to three attempts.
  - A Rexx error is the item's own: it fails and is not retried.
  - Every step is a line in the MI's log.
- **UmiChunks:** a file's contents, a chunk of whole lines at a time.
- **UmiGrid:** `umi~mu(name)~mi(name)` gives this MI's pool and refuses any other MI's. A µMI belongs to its own MI and has no network.

**`JOB ... umiwidth=N`:** a part's steps run in waves of N, one step to each µMI of the MI's pool (`GRID_UMI_POOL`, 6 by default).
- **Each wave is one RTO step,** committed whole and mirrored to the backup MI. A backup carries on from the last committed wave with its own pool, which may be a different size.
- **If any µMI run in the wave fails,** the first move is `state~rollback` to the committed state. The wave then runs again, up to three times; after that it is a JOB ERROR.

**Fixed on the way (both my errors):**
- **A µMI only ever loads directives.** A caller's or job's main program never runs in a µMI (`umiDirectivesOnly`). The first run shipped the test's main program; each µMI ran the test again, nested, until the host ran out of memory.
- **The parent hashes with the native crypto provider.** Pure Rexx SHA-256 cost about a second per item.
- **MiEmulator~log is unguarded,** so pool workers can log while the MI's thread waits on a wave. Without that the wave deadlocked.

## Tests (passing here)
- `tests/unit_umijobs.rex`, 10 checks:
  - 27 chunks over 6 µMIs, each result equal to the routine run in the parent, in the order added;
  - a µMI killed from outside mid-run, its item rerun;
  - a chunk that never ends (DEADLINE three times, then it alone fails);
  - a chunk that raises (failed at once);
  - another MI's pool refused;
  - no µMI left after stop.
- `examples/umi_waves.scn`:
  - CustomerFile in waves of 6 over 40 steps; the live MI killed after step 12; the backup, promoted from committed step 12, finishes; equal to the unsplit run, steps 1-40 each committed once;
  - UmiCrash: its wave rolled back three times, then a JOB ERROR.

## Not yet
- Durable and service jobs with outside effects are refused with `umi` until the HELD rule is in this path.
- `umi_waves` runs in threads mode only.
- The real µMI is ChatGPT's QEMU guest (mailbox ABI 2 under qualification). Here it is the stand-in guest.

---

# rexxos_grid_emulator v0.1-dev26: the genuine grid's receiver, and its payload limit made visible

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Found by:** Claude (Opus 5.5), node-deploy chat (REQ-00011425, REQ-00011421; branch `review/qf-xtp-probes-20261213`). That chat tested dev22 against the grid kit without changing either.
- **Queue Fabric and its XTP wire:** ChatGPT.
- **Written by:** Claude (Opus 5.5).

## Why

The genuine grid's sender refuses a queue.transport/2 frame over 48 KB (`XTP_FRAME_TOO_LARGE`), which is about 2.6 KB of payload. dev22 cut every big message into pieces before sending, so a task sending 10 KB passed here and would fail on ED209M.

## What changed

- **Receiving:** the grid kit G7.2's own `QueueXtpSessionService`, byte for byte (`src/QueueXtpSessionService.cls`, checked by `tests/vendor_check.sh` against rexxos_node_deploy dev33). `QueueXtpListener` is now its handler, and keeps its checks. The emulator therefore has ED209M's request and reply deadlines, size bound and `QF XTP SESSION` journal lines on stderr.
- **Sending:** every message goes whole first, through the same transport, and the transport's own check decides.
  - A message the sender refuses is taken out of the lane, and a line says so: `QF TOO BIG ... the genuine grid would not deliver it`.
  - The emulator then sends it in pieces, as the genuine grid does not.
  - A message over MAX_FRAME_BYTES/4 encoded bytes is refused for certain (its frame carries it hex-encoded at least twice), so no frame is built for it.
- **`GRID_QF_STRICT=1`** refuses such a message as the genuine grid does. The refusal is said once. The MU keeps offering the message, as a Queue Fabric lane keeps a refused package at the head of XMIT.
- **Audit:** `AUDIT CARRIER` counts the messages the genuine sender refuses, those sent here in pieces, those refused here, and the largest.

## What it shows

- **`tests/unit_qfsize.rex`:** 16 checks. The largest string that goes whole is 2,615 bytes (the node-deploy chat measured about 2,643 on the kit). Each refusal leaves the lane working.
- **`processes.scn` (default mode):** 18 messages the genuine grid would refuse; the largest is 126,898 encoded bytes, a job's SUBMIT and HOST messages carrying its data. **The emulator's own job hand-off would not work on ED209M as it stands.**
- **`examples/strict.scn`:** with `GRID_QF_STRICT=1`, CustomerFile (1,000 rows) is refused at the sender and never runs. A StepJob of 61 rows fits.

## Not done

ChatGPT's compact carrier (`oorexx_queue_fabric_xtp_compact` v0.1-dev1) passed Autobuild. It is opt-in, both peers must select it, and its README says not to deploy it yet. It takes the cost from 16 frame bytes per payload byte to 4, so the ceiling rises to about 12 KB, and anything larger still needs a streaming design. The emulator can carry it as `GRID_QF_CARRIER=compact` once it is accepted for the kit, so that both use the same carrier.

---

# rexxos_grid_emulator v0.1-dev25: step jobs run in each MI's µMI

- **Architecture:** Tom Dyer, 13 Dec 2026: the main MIs "get a bit of ooRexx which will allow them to run the code on a umi which sits entirely slotless, running the work. It's during processing of work that things break and get hacked with overflows etc, so this isolates them in a box which has no doors and only a peep hole".
- **Coding:** Claude (Opus 5.5), grid chat. The µMI and its mailbox ABI are ChatGPT's (lane rexxos-micro-mi).
- **Written by:** Claude (Opus 5.5).

## What it adds

`JOB ... umi` (or `umi=ms`, a deadline per message; 30000 by default) runs a step job in each MI's µMI. The MI never parses or runs the job's source.
- **`src/UmiJob.cls`** stands where the job object stood. Each of the four messages a part sends (steps, zero, add, compute) is one RUN in the µMI. The job's source, plus an adapter routine, is loaded once per µMI generation.
- **Retries:** a step's compute changes nothing outside the µMI. So after CRASHED, DEADLINE, TRAP or a refused reply, UmiHost has already restarted the µMI, and the same message runs again on the new generation, up to three attempts. Then the step is a JOB ERROR.
- **Job errors:** a Rexx error in the job is raised in the MI with the job's own code and is not retried.
- **Not yet in a µMI:** durable and service jobs are refused with `umi`. Work with outside effects waits for the HELD rule.
- **Each MI starts its µMI** when a job first needs it, and stops it when the MI stops. A µMI guest also ends when its parent MI process is gone. In process mode an MI is killed by process group, and the µMI is in a group of its own.

**Tests:**
- `examples/umi.scn` (threads) and `examples/umi_processes.scn` (one OS process per MI), both passing here:
  - J1 runs in µMIs and its live MI is killed at step 3. The backup is promoted, starts its own µMI, and J1 equals the unsplit run.
  - `examples/UmiCrash.cls` kills the process it runs in at step 3, every time. Its µMI is restarted twice, then X is a JOB ERROR. J1, which shared that MI's µMI, carries on.
  - After the run no µMI guest is left.
- Run where the host allows network namespaces; otherwise SKIP (environmental). A µMI never starts with a network.

**Emulator only:** the stand-in µMI (`bin/umi-guest.rex`) has no network, but it can see the file system. The real µMI has neither.

---

# rexxos_grid_emulator v0.1-dev24: the parent MI's side of a µMI (UmiHost), by mailbox.abi

- **Architecture:** Tom Dyer, 13 Dec 2026: "the main mi's are your work. They get a bit of ooRexx which will allow them to run the code on a umi which sits entirely slotless, running the work ... a box which has no doors and only a peep hole".
- **Coding:** Claude (Opus 5.5), grid chat. The µMI itself (kernel, interpreter, guest mailbox) is ChatGPT's (lane rexxos-micro-mi), and so is the ABI: `mailbox.abi`, proposed ABI 1, 13 Dec 2026, micro_mi_mailbox v0.1-dev2.
- **Written by:** Claude (Opus 5.5).

## What it adds

**`src/UmiHost.cls`** is the parent MI's side. It has the agreed interface: `new`, `start`, `load`, `run`, `restart`, `diagnostics`, `stop`. `run` returns a `UmiResult`: status, code, msg, a copy of the output, gen, inv, the parent's own digest, elapsed time and steps.
- **The emulator's µMI** is an OS process in its own network namespace (no interface up) and its own process group.
- **The slots** are records in its folder: `in.<gen>.<inv>` from the parent, `out.<gen>.<inv>` from the guest. Each is written under a temporary name and renamed, so a record is whole or absent.
- **The bulk region** is one IN file and one OUT file per generation, each half of `bulkMb` (16 MiB by default). Offsets are relative to each half.
- **Supervision is the parent's alone.** The parent times a RUN, sees the guest die, keeps its log as that generation's diagnostics, stops it without its help, scrubs the generation's files and starts the next generation. A cancel or a passed deadline is a stop plus a new generation; ABORT is not an in-band op.
- **Every reply is hostile input**, judged by mailbox.abi from one snapshot:
  - ASCII printable, LF only, final LF, at most 4096 bytes;
  - exactly the ten response fields, canonical unsigned integers;
  - a status only a guest may give (never DEADLINE or CRASHED);
  - its gen and inv the ones awaited;
  - output bounds checked before any read;
  - the parent's own SHA-256 as evidence, and a guest digest, if given, must agree.
- **A reply that breaks the protocol is REFUSED and the guest is restarted:** a guest that breaks the protocol may be hijacked.

**`bin/umi-guest.rex`** only stands in for ChatGPT's guest, so the parent can be tested now. It LOADs a package for the current generation and RUNs a routine of it as `routine(args, job, step)`.

## Tests

**`tests/unit_umi.rex`**, 19 checks, all passing here:
- the guest has no network;
- a RUN through the bulk OUT half with the parent's digest;
- a 1 MB result;
- a Rexx error that leaves the generation alive;
- a deadline cancelled by the parent, with diagnostics kept;
- a new generation holding nothing;
- a guest killed mid-RUN reported as CRASHED;
- a stale completion from an old generation ignored;
- forged replies refused: a lying digest, an unknown field, a leading-zero number, a guest claiming DEADLINE, output past its half, an oversized reply;
- attempt 0 refused before anything is sent;
- every broken reply restarted the guest.

## Not done

- The crypto/service slot, key handles (`grantKeys`, `revokeJob`).
- The grid using a µMI for job steps.
- The QEMU mapping in the grid kit. That waits for ChatGPT's guest and the boot handshake.

---

# rexxos_grid_emulator v0.1-dev23: MIs by what they are, not their names; a drift check on what came from the grid kit

- **Architecture:** Tom Dyer.
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## What changed

- **An MI is an MI because the scenario made it one.** Full Nelson (ChatGPT, REQ-00010955) named its MIs L1, M1, E1, B1, U1. Up to dev22 `Grid~miNames` counted only names beginning "MI", so those MIs were taken for submitters. Quorum saw "0 of 0", process views listed no MIs, and every job hung.
  - `miNames` now lists the MIs the scenario made, and a site kill signals MIs by the same test. No safety rule changed.
  - A name that cannot be a unit name (a letter, then letters, digits or -, 32 at most), or that is already an MU or a submitter, stops the scenario at once at the MI line.
  - `examples/names.scn` runs L1, M1 and E1 as OS processes over XTP on UDP: platform declared, live killed at step 5, promotion, job passed. `examples/names_bad.scn` (`MI 7up`) is the negative control and stops in about 3 s.
- **`tests/vendor_check.sh`** compares the five files this package carries from the grid kit with the kit inside `packages/rexxos_node_deploy_v0.1-dev31`, byte for byte: `RexxOSPlatform.cls`, Queue Fabric's XTP transport, session wire, clock and its bridge.
  - Any difference is a FAIL.
  - A newer rexxos_node_deploy that carries a different version of any of them gets a NOTE: re-take and re-pin when the emulator should follow.
  - This is the supply-chain point from 13 Dec: a copy must not drift from its source unseen.

## Tests

All run here and passed: names.scn (process mode), names_bad.scn (stops), vendor_check.sh (5 of 5 unchanged), unit_jobs.

---

# rexxos_grid_emulator v0.1-dev22: Queue Fabric carried between tasks over XTP on UDP; the platform slot contract

- **Architecture:** Tom Dyer, 13 Dec 2026:
  - "you need to ensure that queue fabric can be carried between tasks on the emulator. I would suggest using xtp over udp";
  - "the necessary cross platform code to start the grid needs checking, ensuring it provides all the necessary local slots";
  - "Grid rexxos platforms need to be versioned".
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## Why

Up to dev21, Queue Fabric ran between MI processes and their MUs on Queue Fabric's own TCP transport. In this cloud workspace every process-mode scenario stopped before an MI ran (`LISTENER refused ... SOCKET_WRITE_FAILED:READY`). Another chat reported the same in its sandbox: Estate Jobs dev9 runs on Queue Fabric transport, which that sandbox "can't carry", so Cornerman's operator commands went untested there.

The genuine grid carries Queue Fabric on XTP sessions (queue.transport/2-over-xtp, on L2). dev22 carries it the same way on UDP, which works wherever a process can send a datagram to itself.

## What changed

- **`src/QueueXtpListener.cls` (new)** is the receiving end of queue.transport/2 over XTP sessions into a Queue Fabric channel fabric.
  - It has the same calls as Queue Fabric's `QueueSocketListener` (`trustPeer`, `start`, `serveOne`, `stop`, `port`), so a task moves from TCP to XTP by changing two lines.
  - It answers DELIVER (into the receiver channel the frame names; the fabric checks the source manager) and PROBE. Frames are sealed and authenticated with Queue Fabric's link key.
  - `start` appends its route, `QX.<manager>.<port> 4 udp 127.0.0.1:<port>`, to the run's one route file (`XTP_ROUTE_FILE`) under a lock. ooRexx will not replace a file by rename, so the file is only appended to.
- **The sender is Queue Fabric's own `QueueXTPClientTransport`.** With it come `QueueXtpSessionWire.cls`, `QueueXtpMonotonicClock.cls` and its bridge JSON. They are copied unchanged from the grid kit's `deps/qf` (rexxos_node_deploy dev31; hashes in `ALCHEMY_SOURCE_PROVENANCE.md`). XTP dev38's ooRexx classes and Socket Provider dev14 come from the repository.
- **`GridQf` / `GridQfLane`** use that carrier by default (`GRID_QF_CARRIER=xtp-udp`). `GRID_QF_CARRIER=tcp`, or `MODE processes ... tcp`, keeps the dev21 transport.
- **Big messages go in pieces.** A Queue Fabric frame over XTP is at most 48 KB, and a piece's frame is about 16.7 times the piece. A bigger message (a job's data) therefore goes as 2400-byte pieces of its encoding, in order on its one lane, and `recv` puts them back together.
- **`bin/grid-xtp-native` (new)** builds XTP dev38's native library once, in a private copy (never in the repository), into a cache folder (`GRID_XTP_NATIVE_DIR`). `bin/grid-emulator` puts it on `LD_LIBRARY_PATH` for every run. XTP's classes load the library when they are loaded, so thread mode needs it too. The build takes about 30 s here.

## Two failover faults the slower carrier exposed (both fixed, both in thread mode too)

1. **A backup killed and revived inside the heartbeat window never looked down.** Its new incarnation holds nothing, and the live waited for its baseline ACK for ever.
   - Fix: the live now compares the backup's incarnation with the one its HOST went to, and takes a new backup when they differ.
   - The respare can then send a baseline at sequence 0, which the replica refused (it already stood at 0 from its HOST). That is now taken as applied and acknowledged. A refused baseline is logged (`NOT APPLIED BASELINE`), never silent.
2. **A committed step's output was lost by a kill between the commit and the output.** This is dev21's Autobuild failure: newshell_grid.scn, "J1.P1 step 5 missing". The promoted live now sends the committed step's output again; the job's collector keeps one per step.

`newshell_grid.scn` ties its kill, revive and later questions to J1.P1's steps instead of seconds. Handing MI3 the job's 1000 rows takes longer over XTP, and "AFTER 9 KILL MI3" came before MI3 had placed the job.

## Tests

- **Run in this workspace, MIs as OS processes over XTP on UDP**, which could not run here before. Every one passed:
  - processes.scn, mishell_processes.scn, nshplan_processes.scn, newshell_grid.scn;
  - bulldozer_processes.scn, service_processes.scn, service_store_processes.scn;
  - noshell.scn, platform.scn.
- **`tests/unit_xtpqf.sh` (new):** two tasks carry Queue Fabric to each other, both ways at once (the TWOWAY case Estate Jobs' kit check saw deadlock on TCP). 40 messages each way arrived in order, about 3.7 s each way. A sender with the wrong key is refused, and nothing reaches its queue.
- **Cost:** about 60 ms a message. The XTP session's close is about 30 of those, the same with close(1) or abort.

---

## dev21 (folded into dev22): every emulated MI meets the genuine grid's slot contract and declares its platform

dev21 was not published. Autobuild failed it on `newshell_grid.scn` (J1.P1 step 5 missing, run 20261213T112345Z-0807ccdd3018-20622e79). The cause and the fix are under "Two failover faults" below.

- **Architecture:** Tom Dyer, 13 Dec 2026: "the necessary cross platform code to start the grid needs checking, ensuring it provides all the necessary local slots" and "Grid rexxos platforms need to be versioned".
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

## Why

The genuine grid's MIs (grid kit G7.1, rexxos_node_deploy dev30-dev31) carry a versioned platform. Before any agent starts they check slot contract 1, and their MU registers only an MI that declares it. The emulator's MIs did none of this, so a program tested here met different conditions from the field. On 13 Dec I said the emulated MIs would declare and pass the same contract; this version does it.

## What changed

- **`src/RexxOSPlatform.cls`** is the grid kit's file, byte for byte (G7.1, sha256 `64d760b1551c53f985e4533d542abc395c4d58352c93e7f3a01ad5f5a2d1a0fd`). It holds the core slots and the per-platform profiles.
- **`src/GridMiPlatform.cls`** (new) is platform `rexxos-mi-emulated` 1.0, slots 1.
  - Each MI writes its platform folder in its own root (`etc-grid`): the descriptor, identity, site, zone and the label table from GridLabels.
  - It loads that folder with RexxOSPlatform.
  - Its profile, `GridEmulatedProfile`, checks the emulator version key, the MI policy and the `shared` folder.
- **`MiEmulator~start`** runs the check before ALIVE.
  - A missing slot is logged as `PLATFORM SLOT MISSING`, then `PLATFORM FAIL`. The MI does not start and its MU takes it out of service.
  - Otherwise the MI logs `PLATFORM READY ... contract=1` and declares its platform to its MU.
  - In process mode (one MI per OS process) it also fills the four `.local` slots, as a genuine MI does. NEWSHELL.MI.RUNTIME is the emulator's runtime, which answers context and services itself. The MI then logs `PLATFORM LOCAL SLOTS 4/4`.
  - In thread mode the MIs share one `.local`, so the platform stays the MI's own object (`mi~platform`).
- **The MU (`Grid~declare`)** logs `GRID PLATFORM node=... platform=... version=... slots=... arch=... zone=... site=...`.
  - It refuses another slot contract (`GRID PLATFORM REFUSED`) and kills that MI, so no work is placed on it.
  - `GridProxy` carries DECLARE and PLATFORM-FAIL from an MI process to its MU.
- **A new audit, `AUDIT PLATFORMS`,** counts:
  - MIs declared, by platform and version;
  - MIs refused;
  - MIs that were up without a declaration. Any of these is a FAIL.
- **Negative control:** `GRID_EMU_PLATFORM_SLOTS="MI2=2"` changes only MI2's declaration, as an MI built for another contract would declare.

## Tests

- **`tests/unit_platform.rex`** (10 checks):
  - a made platform passes;
  - the profile is registered;
  - descriptor, identity and labels are right;
  - no MI policy fails the profile;
  - a site in another zone fails the core;
  - the negative control changes only the named MI;
  - the MU speaks contract 1 only.
- **`examples/platform.scn`** (process mode): three MIs pass and fill 4/4 local slots; MI3 is killed, revived and declares again; the job passes; the audit is clean.
- **`examples/platform_refused.scn`** (thread mode, run with `GRID_EMU_PLATFORM_SLOTS=MI2=2`): MU-NYC refuses and kills MI2, and the job passes on MI1 and MI3.

## Not tested here

Process-mode scenarios fail in this cloud workspace before any MI runs (`LISTENER refused ... SOCKET_WRITE_FAILED`). dev20 fails the same way here, so the cause is this workspace, not dev21. They pass on the Autobuild host, which runs `tests/run_tests.sh`.

---

# rexxos_grid_emulator v0.1-dev20: residency labels as zone sets; material coded FVEY

- **Architecture:** Tom Dyer, 12 Dec 2026: "we found one no-eu but uk and us situation with was material coded fvey".
- **Coding:** Claude (Opus 5.5), grid chat.
- **Written by:** Claude (Opus 5.5).

Up to dev19 the emulator knew two labels, ANY and UK-RESIDENT, and each check named them. It could not say "UK and US, never the EU".

## The label table

`src/GridLabels.cls` maps each label to the zones it is lawful in:

| Label | Zones |
|---|---|
| ANY | every zone |
| UK-RESIDENT | UK |
| FVEY | UK US CA AU NZ |
| EU-RESIDENT | the EU member states, and EU |

- A zone is the site's two-letter prefix (`uk-london` UK, `de-frankfurt` DE, `ie-dublin` IE).
- `LABEL name zone zone ...` in a scenario adds or changes a label. The runner reads LABEL lines first and puts the table in `GRID_LABELS`, so MI processes see the same table.
- A label the table does not know is lawful nowhere; a JOB or SERVICE line that names one is refused at start.

Every check now asks the table: the hub, placement, the MI, storage and acceptance, every relay hop, and the audits.
- **Combining two labels** (COMBINE) gives the label lawful only where both are. UK-RESIDENT with FVEY is UK-RESIDENT. FVEY with EU-RESIDENT has no zone left, so the combination is refused.
- **The audit** now covers every label: `AUDIT labelled items on MIs outside their label's zones: N`, and N > 0 fails the scenario. Before, it was an EXPECT only. The UK line is kept for older EXPECTs.
- **The relay audit** has its own check (`muAudit`), apart from the one routing uses.

## fvey.scn

Sites: two UK, two US, Frankfurt and Dublin. FVEYDOCS (FVEY) starts in London; EUDOCS (EU-RESIDENT) runs in Frankfurt and Dublin. What happened in the local run:

| When | What happened |
|---|---|
| r20 | London destroyed. The live moves to Manchester, and its new backup is in New York. |
| r30 | Manchester destroyed. New York takes over and Atlanta is its backup. The EU MIs standing by are never used. |
| Both UK sites down | The Glasgow client's only path to New York is through Frankfurt, so it waits (NO ROUTE, 35 s) until London is rebuilt. Then it relays through London. |
| Hub checks | A call to FVEYDOCS from Frankfurt is refused, and so is a call to EUDOCS from New York. |

Both services pass acceptance, with 6 objects each at two lawful sites. Audit: 0 labelled items outside their zones; relays `MU-LON=86(FVEY)`, unlawful 0.

**Negative control:** `GRID_NEGATIVE_CONTROL=route-any-label` makes routing ignore labels. The frames go through Frankfurt (`MU-FRA=86(FVEY)`), and the relay audit fails the run, as it must.

`unit_jobs.rex` L20 checks the table:
- FVEY is lawful in the UK and the US, not in DE or IE;
- EU-RESIDENT;
- an unknown label is lawful nowhere;
- the combinations;
- a LABEL line reaches GRID_LABELS.

Versions: Grid and GridProxy are 0.1-dev20; GridLabels is new.

# rexxos_grid_emulator v0.1-dev19: NewShell plans that survive an MI kill

- **Architecture:** Tom Dyer, 12 Dec 2026 (NewShell on an MI; plan item 4, "continue").
- **Coding:** Claude (Opus 5.5), grid chat. The service class is NewShell's own: newshell_llm v0.1-dev14 `NshPlanService` (Claude (Opus 5.5)).
- **Written by:** Claude (Opus 5.5).

`examples/NshPlans.cls` names NewShell's plan service for a SERVICE line. It is a resident service like LEDGER and DOCS: live and backup in two lawful sites, a journal per request, objects at two sites. Each plan step is its own request:
- **SAFE** steps only write the store, so they run again after a takeover.
- **ONCE** steps act outside. Their intent is journalled first; a takeover between intent and result answers them UNCERTAIN, and the plan is HELD until an operator resolves it.

**nshplan.scn** (threads) and **nshplan_processes.scn** (one OS process per MI) put 23 requests through three faults. Three plans run to the end:

| Request | Step | Fault | Result |
|---|---|---|---|
| r3 | SAFE | the live's site destroyed after the step ran | run again by the new live |
| r4 | ONCE | the live killed after the backup held the result | answered from the journal; ops told once |
| r9 | ONCE | the live killed after it ran, before its result was journalled | UNCERTAIN; r10 HELD at step 2; r12 resolves it; r13 runs step 3 |

- Acceptance: every reply, and the state after it, equal to a fresh instance (UNCERTAIN left out); every object at two lawful sites; no effect twice.
- Negative control: `GRID_NEGATIVE_CONTROL=redo-uncertain` must FAIL (security is told twice), and does.

**attach.sh section 2c** drives a plan from outside: SYSOP defines a plan and runs step 1, then KILLs the plan service's live MI. Step 2 is QUEUED, the MU asks again every 2 s, and the new live answers `step cut 2 ONCE RAN: told`; status is `plan cut 2/2`.

**SERVICE ... replies** (new flag) logs every reply, not only UNCERTAIN, journal and every 50th, so EXPECT can name each one.

Not yet: the driver is the client. Nothing in the grid sends the next step by itself; a client that stops can be started again.

# rexxos_grid_emulator v0.1-dev18: NewShell as a service in every MI

- **Architecture:** Tom Dyer, 12 Dec 2026: "work on newshell to improve the way that newshell operates, so we can use newshell on mi effectively".
- **Coding:** Claude (Opus 5.5), grid chat. NewShell's side is newshell_llm v0.1-dev13 (Claude (Opus 5.5)).
- **Written by:** Claude (Opus 5.5).

## NSHRUN

```
NSHRUN mi id code
```

Sends a NewShell proposal (one line of ooRexx; `;` separates clauses) to that MI. The MI's MiShell (newshell_llm dev13) handles it:
- checks it (ProposalCheck);
- runs it as the principal under the MI's own `mi.policy`;
- answers RAN, REJECTED, REFUSED or FAILED, with the result as text.

The proposal sees:
- `mi`: name, mu, zone, profile; `mi~services` is the parts this MI holds (LIVE or SPARE, state, epoch), answered by MiEmulator; also `mi~computer`, `mi~net`, `mi~storage`;
- `fs`: the MI's root;
- `jobs`: the principal's JobBoard, kept for the MI incarnation's life, its store in `root/.newshell`.

Who the principal is:
- **From a scenario:** the principal is `sysop`, and the answer goes to the log as `NSHRUN id principal STATE` plus one `NSHRUN id: line` per line.
- **From an attached client** (dev17 socket): the principal is the role (`user` or `sysop`), and USER may send NSHRUN. The answer comes back by id like a CALL: `RESULT id` (or gridsh `WAIT id s`) gives `REPLY id from MI epoch iN: STATE` and then the text.
- **Resending:** NSHRUN is not resent; a proposal can have effects, and MiShell keeps no journal of ids yet.

**MI policy.** `mi.policy` gains `allow sysop FileSystem create ROOT/shared` and `allow sysop JobBoard submit *`; user has no protected call. A fault found here: the policy was written with `lineout`, which appends, so a root left by an earlier run kept its old rules first and they won. The file is now deleted before it is written.

**A second fault, found by the host's first dev18 run** (20261212T104843Z-b3a21a89658e-ffcbac60, FAIL): in threads mode an MI's root was `TMPDIR/grid-emu-roots/...`, and the host has no TMPDIR, so the root was `/grid-emu-roots/...`. That cannot be made by an unprivileged user, and the failure was silent, so every NSHRUN FAILED with "Cannot use state directory". The NewShell touch tests never caught it because they run only in process mode, where the root is passed in. Roots now follow the storage roots: GRID_WORK, then TMPDIR, then /tmp. Checked with TMPDIR unset.

**The MI profile.** An MI sets `.ShellPlatform~useProfile("MI")`, so nothing NewShell does in an MI starts a program.

## Tests

- `mishell.scn` (threads) and `mishell_processes.scn` (one OS process per MI) check, as sysop:
  - RAN: `mi~services` lists DOCS.P1 LIVE on the live's MI; name, mu, zone and profile are `MI2 MU-MAN UK MI`.
  - RAN: a file created under `shared/`.
  - REFUSED: a file outside `shared/`.
  - REJECTED: a dot name, and `address`.
  - A plan is submitted, and a later request sees it PASSED.
- `attach.sh` section 2b, from outside:
  - USER reads `MI2 UK MI`, and its create is REFUSED (`user may not FILESYSTEM~create`).
  - SYSOP's create RAN, and its `mi~services` shows `DOCS.P1 SPARE following`.
- `unit_jobs.rex` pins Grid and MiEmulator at 0.1-dev18.

## Not yet

- A proposal runs in the MI's message thread, so a long one holds that MI.
- No journal of NSHRUN ids, so a plan does not survive an MI kill. That is plan item 4.
- nsh itself does not speak the attach protocol yet; gridsh is the client.

# rexxos_grid_emulator v0.1-dev17: a NewShell attached from outside

Architecture: Tom Dyer (11 Dec 2026: an external NewShell interacting with the running grid; what it needs and what
shows it works). Coding: Claude (Opus 5.5), grid chat.

## The control socket, authenticated

With `GRID_CONTROL_KEYS=file` (lines `USER keyhex` and `SYSOP keyhex`) every MU control socket authenticates:
- the MU sends `CHALLENGE <nonce>` (32 bytes from /dev/urandom);
- the client answers `AUTH <role> <HMAC-SHA-512(key, nonce)>` (crypto 0.8.6).

A key never crosses the socket and is never logged. Then one command a line, and each answer ends with a line
holding only `.`.
- USER may `STATUS`, `DISCOVER`, `CALL`, `RESULT`, `EVENTS` and `WHOAMI`.
- SYSOP may do everything, faults included.
- Each command is logged with its MU and role; a refused key or verb is logged too.

Without a keys file the socket is the old one (gridctl).

What an attached shell needs, and how each is met:
- **Discovery.** `DISCOVER` lists the services the MU's own table names: holder, epoch, label.
- **Calls that survive.** `CALL svc id payload` takes the client's own request id. The MU keeps the call and asks
  again every 2 s with the same id until a reply comes. The session may drop and the live may fall; the service's
  journal answers a repeat without running it again. `RESULT id` gives the reply or PENDING. Nothing waits inside
  the grid, so it also runs under virtual time.
- **UNCERTAIN.** It is reconciled the way the scenario client does it: the reply says UNCERTAIN, and the client
  decides.
- **Events.** `EVENTS n` gives the log lines after line n, and the next n to ask from.
- **Fault verbs** (`KILL`, `FREEZE`, `KILL SITE`, `PARTITION` ...) for SYSOP only.

`bin/gridsh` (`gridsh.rex PORT KEYFILE ROLE`) is the reference client. It reads commands on standard input, adds
`WAIT id seconds`, `SLEEP` and `RECONNECT`, and exits 1 when a session is refused.

`STAY seconds` keeps a scenario up for clients attached from outside.

## tests/attach.sh (examples/attach.scn)

It makes throwaway keys in its own run directory, then:
1. A wrong key is refused.
2. USER: `WHOAMI`, `DISCOVER` (SVC.DOCS on MI1), `CALL` and `WAIT` (`put note1 5`), and `KILL` refused (SYSOP only).
3. SYSOP: `append note1 world` is sent, and the live's site (London) is bulldozed at once. A new session asks again by
   the same id (QUEUED: no live yet). MI2 takes over and answers `append note1 11`. The read gives `get note1 11`:
   "hello", a newline and "world" is 11 bytes, so the append ran exactly once.
4. `EVENTS 0`, then only what is newer.

Two faults found on the way, both mine:
- The session method was guarded, so a connected client held the Grid's lock and frames stopped moving.
- A client that asked again while the service had no live got "not sent", and the call was lost. The MU now keeps
  and resends attached calls.

## dev16 note (missing from the published dev16 README)

A lease in process mode. An MI process stopped by SIGSTOP wakes with its last VIEW from its MU, which still names it
live, and an ACK from before the takeover. It now commits only on a view at most 2.5 s old (a takeover needs 5 s);
an ACK on an older view is held (`HOLD`) until a fresh VIEW, by which time the replaced live stands down.

# rexxos_grid_emulator v0.1-dev16: MUs vote by their own beat; witness MUs; an empty new incarnation is not a live

Architecture: Tom Dyer (a quorum of several MUs decides a dead MU). Coding: Claude (Opus 5.5), grid chat.

dev15 counted an MU as seen when one of its MIs was. That cost availability twice:
- a grid with two MI-bearing sites could never take over, because 1 of 2 is no majority;
- a frozen or killed MI on a standing MU took the MU out of the count. `processes.scn` stopped taking over when one
  MI was killed and another frozen.

dev16:
- **MU beats.** Every standing MU beats (`MU:<name>`), and the beat travels MU to MU like an MI's. Quorum counts MU
  beats. A bulldozed site, or the far side of a partition, is out of the count; a frozen MI on a standing MU is not.
  Safety for that frozen MI comes from dev15: its MU's table names the new live, and it does not commit
  (`STALE AT COMMIT`).
- **`WITNESS mu`.** An MU that hosts no MI votes. `witness.scn` has two MI-bearing sites and a witness in Glasgow.
  London is destroyed at call 120; Manchester and Glasgow are 2 of 3, and Manchester takes over during the outage.
- **Negative control** (`GRID_NEGATIVE_CONTROL=no-witness`): Manchester refuses ("in a minority") and takes over
  only after London is rebuilt.
- **An empty new incarnation is not a live.** The no-witness run found it: once London was rebuilt, MI1 was back
  under the same name, empty, and the table still named it live, so the backup never took over. Every frame now
  carries its sender's incarnation, and a backup records the incarnation it mirrors. A live that comes back as a new
  incarnation is gone for every part it held (`LIVE GONE`), and the backup takes over.
- `processes.scn` takes over J1.P2 again. The frozen live stands down when it thaws.

# rexxos_grid_emulator v0.1-dev15: partitions: quorum by MU, a per-MU service table, the split-brain audit

Architecture: Tom Dyer (quorum decides a dead MU, from several MUs; routes are distributed by LDAP, replicated and
pluggable). Coding: Claude (Opus 5.5), grid chat. Asked for by the IMAP chat (REQ-00010177: partition-safe ownership).

## Why dev14 was not enough

dev14's rule that only the current backup takes over was safe in the emulator only because the service table was
one object every MU reached, even across a partition: a coordination service that never partitions. In the estate,
the table is the routes, and a partition splits them.

## What dev15 does

- **Per-MU service table.** Each MU holds its own copy. A publish lands in the publisher's MU and spreads MU to MU
  over links that are up, as heartbeat tables do. On a merge the higher epoch wins, then the later publish; a
  same-epoch clash on a .LIVE or SVC. key is logged as `TABLE CONFLICT`. Every resolve, publish and epoch fence
  reads the caller's own MU's copy, and so does each storage node's write fence. Process-mode MIs get their own MU's
  copy in the VIEW.
- **Quorum by MU.** An MI counts the MI-bearing MUs it can see: its own, and any MU one of whose MIs it heard within
  3 s. Without a majority:
  - its live parts hold (no new work, no new backup);
  - its backups never take over (`NOT PROMOTED ...: this MI is in a minority`).

  A backup on the majority side needs the live unseen for 5 s, so the live has held for at least 2 s by then.
  `QUORUM LOST` and `QUORUM BACK` are logged.
- **`PARTITION a,b c,d [s]`** cuts every link between the two groups of MUs, healing them after s seconds.
- **A live commits only while its MU's table still names it** (`STALE AT COMMIT`). The audit's first find was in
  `customer_files.scn`, present since dev1 and undetected. The frozen live J1.P1 held an ACK its backup gave before
  that backup took over; thawed, it committed record 31 at epoch 1 after epoch 2 had committed, and sent its result
  to the client. The job is deterministic, so the client saw the same result twice and kept it once; a
  non-deterministic job's client would have held a result the new live never made.
- **The split-brain audit.** Every commit (a record the backup acknowledged) is reported to the Grid; process-mode
  MIs report through their MU. A commit at an epoch older than one already committed for the part is `SPLIT BRAIN`.
  `AUDIT SPLIT` ends every run, and any such commit fails it.

## Scenarios and results here

- **`partition.scn`:** London and Edinburgh are cut off at call 100 for 15 s. The live MI1 sees 2 of 5 MUs and
  holds; MI2 in Manchester sees 3 and takes over at epoch 2. At the heal, MI1 is fenced by a storage node holding
  epoch 2 and stands down. 400 files PASS, AUDIT SPLIT 0.
- **Negative control** (`GRID_NEGATIVE_CONTROL=no-quorum`): MI1 takes MI3 in Edinburgh as its backup and keeps
  committing at epoch 1 while MI2 commits at epoch 2. `SPLIT BRAIN` from the first commit, and the run fails, as it
  must.
- **`partition_minority.scn`:** the live and its backup are both cut off. Nobody takes over: the majority holds no
  copy and must not invent one. At the heal the job carries on at epoch 1. PASS, AUDIT SPLIT 0.

## A leak, and the second host failure

The first dev15 submission failed on the host in `bulldozer_suspend.scn`: `storage CORRUPT at SN.UK-LONDON` on every
retry of call 326. It passes here every time. The write path did not check its stream operations, so a failed write
could only say CORRUPT. Checking it found a leak: every run since dev6 left its storage root
(`grid-emu-storage.*`) in TMPDIR, thousands of small files a bulldozer run, never removed; this workspace held 84 of
them. A host that ran the suite all day may well be short of disk or inodes, which would give this failure exactly.
Unconfirmed: the host's disk cannot be seen from here.
- Each write step is now checked, and a failure says which (open, write, read-back, digest).
- The Grid removes its storage root when it stops (`GRID_KEEP=1` keeps it).
- `run_tests.sh` runs everything under its own work directory, removed on exit, and prints that filesystem's space
  and inodes. Then the host's `/tmp` quota ran out. With the operator's approval (Tom Dyer, 11 Dec 2026), the
  suite now first removes earlier emulator leftovers: only its own name patterns, only the build user's, only
  entries older than 60 minutes. It then lists the largest remaining entries, read-only.

A consequence, by design: with an even number of MI-bearing MUs, losing half of them stops takeovers until one
returns. `processes.scn` kills one MU's MI and freezes another's, two of four. Nobody takes over the frozen live; it
thaws and finishes, and the other part is taken over once a majority is back. Before dev15 a backup took over while
the frozen live stood by to resume. For availability through a loss of half, use an odd number of MUs or a witness MU.

Not claimed:
- this is the emulator's model of route replication, not LDAP itself;
- the quorum counts MI-bearing MUs, so a relay-only MU is not a voter;
- the membership is the MUs declared in the scenario: there is no reconfiguration;
- minority-side storage nodes still accept writes; a writer that holds sends none.

# rexxos_grid_emulator v0.1-dev14: the grid inside the grid ("lpar on an ldar")

Architecture: Tom Dyer (11 Dec 2026: run the emulator as a single application on two MIs on an MU). Coding: Claude
(Opus 5.5), grid chat.

## Failover fixes found by the host (also dev14)

The first dev14 submission failed on the Autobuild host in `bulldozer_processes.scn` (run 20261211T115436Z):
- after a stall, MI1 and MI2 each ran J1.P1 at epoch 3;
- after KILL SITE London took both, the backup MI3 never promoted, and the job stopped.

Reading the code found four faults, all from before dev14:

1. A backup the live had replaced still promoted when the live looked down, so two MIs could promote to one epoch.
   Now only the CURRENT backup in the service table (`.SPARE`) takes over (`NOT PROMOTED ... the current backup
   is ...`).
2. Promotion was tested only at the moment the live was first seen down, and only for the peer the backup
   recorded. A backup baselined by two lives recorded the wrong one and promoted for neither. Now it is checked on
   every beat, against the `.LIVE` holder in the table.
3. A refused `.LIVE` publish (another MI holds that epoch) was ignored. Now the MI stands down
   (`PROMOTION REFUSED`). A live also stands down when the table gives its epoch to another MI, not only a newer
   epoch (process mode learns this from the next VIEW).
4. A durable job stopped when the live lost its backup with a call's intent in flight: the baseline replaced the
   intent, and nothing sent it again. Now it is sent to the new backup once that backup holds the baseline
   (`RESENT ... call n intent`).

Also: `FREEZE mi s` from a trap, the control socket or a gated input never thawed; only the runner's own AT/AFTER
lines did. The Grid now thaws it on its own timer.

New scenarios: `stale_backup.scn` (durable job) and `stale_service.scn` (resident service). In each, the backup
is frozen long enough to be replaced, then thawed, then the live is killed: only the current backup may take over,
and the run must pass.
- Before the fixes, `stale_backup.scn` stopped at the re-spare, in REAL and VIRTUAL mode alike.
- `stale_service.scn` was left without a backup (`SUSPENDED`), because the frozen MI never thawed.

A failed scenario in `run_tests.sh` now also prints its failover history from the whole events file. The host's
60-line tail had lost the start of the split.

Not claimed: process mode is not runnable in this workspace (the MI listener fails on loopback, for the stock
`processes.scn` too), so the process-mode result is the host's.

## Single Time Service v0.10.1

ChatGPT fixed both defects (REQ-00010221). The `GridClockInterval` shim is gone: the clock uses
`TimeClockInterval` directly, and `unit_clock.rex` checks the Time service's own `assess`. Pinned:
`single_time_service_v0.10.1`.

## The gate: a grid driven by requests

`GRID_GATE=1` (with `GRID_CLOCK=VIRTUAL`) holds the grid at a turn until it is told `STEP n command`.
- It runs n more turns, applies the command at exactly that turn, and answers
  `dispatch=<turn> digest=<inner log digest> <answer>`.
- It then holds again.

Where an input lands depends only on the sequence of STEPs, never on when they arrive. A STEP with no command
journals `HOLD`, because the turn the grid is held at is state too.

`GRID_CONTROL_DIR=dir` drives a grid through files instead of a port:
- `in.<n>` holds a command; the answer comes back in `out.<n>`.
- `ready` is written when the directory is watched; `ended` holds the ENDED line once the run is over.

An inner grid ends its own process when its owner process is gone, or after `GRID_LPAR_IDLE` seconds (default 300)
with no input. A scheduler that dies now ends its process instead of leaving every participant waiting.

## The service

`examples/GridLpar.cls` is an ordinary resident service (dev9 contract):
- Its requests are `STEP n command`.
- Its whole state is the input journal.
- effects NONE: the inner grid is its own state.

`src/GridLparHost.cls` is the platform side, granted (`grant=GridLparHost.cls`). It starts the inner grid
(`examples/lpar_inner.scn`: three MUs, a 200-file durable job, its own bulldozer) as a child OS process. It replays
the journal first, so a backup that takes over is back at the same turn with the same log digest.

## Results here

- `tests/unit_lpar.rex`: a takeover right after a STEP with no command answers the next three STEPs the same: turn,
  digest and answer. The inner run ends in GRID SCENARIO PASS.
  - Negative control: the journal without its last line answers differently.
- `examples/lpar.scn` (outer REAL), with two outer takeovers:
  - r8 committed: the live's site is bulldozed. MI2 answers r8 from the journal and rebuilds its inner grid at r9.
  - r15 received: MI2 is killed, and MI3 rebuilds its inner grid and runs r15.
  - All 20 replies and the state after each equal a reference GridLpar outside the grid. PASS, 56 s.
- `lpar.scn` with both grids on virtual time, twice: byte-identical outer logs.

My first version journalled commands only: a takeover after `STEP 500` rebuilt the inner grid 500 turns short, and
12 of 20 replies were wrong. The reference check caught it; HOLD fixed it.

Not yet:
- snapshots (a takeover replays from turn 1: here about 3 s);
- the inner disks in the outer Storage Fabric (they are in the MI's work directory and rebuilt by the replay);
- nested UNCERTAIN (no request here has an external effect);
- the outer label applied inside (the inner grid's own labels are its own);
- a bulldozed MI's inner process lives until its idle timeout (300 s) or the outer process ends. In process mode it
  would die with the MI's process group; not yet tested.

# rexxos_grid_emulator v0.1-dev13: virtual time

Architecture: Tom Dyer (11 Dec 2026: virtual time, "consider if virtual time is part of Time service"). Coding: Claude
(Opus 5.5), grid chat.

## Is virtual time part of the Time service?

Only as a declared clock source, not as a clock the Time service owns.

- `single_time_service` v0.10 (ChatGPT) owns no clock. Its rule (sphere article time.domain) is that "now" needs a
  declared clock source and must not be inferred from the transport.
- Its clock evidence type is `TimeClockInterval`: lower and upper POSIX bounds, a source id, and an authority state.

So the grid's one clock, `GridClock`, answers `now` with a `TimeClockInterval`:
- REAL: source `HOST:<grid>`, one second wide.
- VIRTUAL: source `VIRTUAL:<grid>`, exact.
- Both are UNVERIFIED; the security owner decides.

Stepping the clock, scheduling and replay belong to the platform running the grid, not to the Time service.
- The Time service would only need a `VIRTUAL` source id class.
- Its validity checks then refuse to authorise anything against a virtual clock, which is correct.

## What dev13 does

- Every reading of time in the emulator now goes through `gridNowT`/`gridNowF`, about 60 places. Previously these
  were `time("T")`/`time("F")`.
- `GRID_CLOCK=REAL` (the default) behaves as dev12.
- `GRID_CLOCK=VIRTUAL` (threads mode only) starts `GridScheduler`. Each loop in the grid is a participant:
  - each MI and its heartbeat;
  - each storage node;
  - the repairer;
  - the upstream ticker;
  - the scenario runner.
- One participant holds the token at a time. A pause (`gridPause`, replacing SysSleep) hands the token back.
- The scheduler gives the token to the participant due soonest (ties: enrolment order) and moves the virtual clock to
  that time.
- Each handoff is one event semaphore. A shared GUARD ON WHEN woke every participant at each turn: 18 ms a turn,
  measured; now about 0.1 ms.
- A durable job runs in lockstep with its MI. After starting the job, or completing a call, the MI waits until the
  job has posted its next call or ended.
- The grid's random draws (DROP) come from one seeded generator. A thread's own `random()` is seeded per thread.
- Log lines carry `v+seconds`. Each line extends a SHA-256 chain: the log digest.

Inputs from outside (an MU's control socket; later an external NewShell) are not participants.
- Each is applied between two dispatches and journalled (`GRID_INPUTS=file`) as `INPUT <dispatch> <from> <command>`.
- Every 1000 dispatches the journal also records `CHECK <dispatch> <log digest>`.
- `GRID_REPLAY=file` applies the same inputs before the same dispatches and compares every checkpoint. A mismatch
  prints `GRID REPLAY DIVERGED` and the run fails.

## Results here (tests/virtual_replay.sh)

- heartbeat.scn and bulldozer.scn, seed 42, run twice: byte-identical logs.
  - bulldozer: KILL SITE at call 683, phase commit; recovered on MI3 5.3 virtual seconds later; 1000 files PASS.
  - 48 virtual seconds in 47 s of wall time.
- service_store_relay.scn under VIRTUAL: PASS, 36 virtual seconds in 25 s.
- virtual_inputs.scn: the bulldozer came from outside (`gridctl 7731 KILL SITE uk-london 8`) and landed mid-run.
  - The replay was byte-identical to the live run, with every checkpoint matched.
  - A replay killed part-way (the outer site lost) left a byte prefix of the live run.
  - Negative control: the input moved 100 dispatches is caught as DIVERGED.
- VIRTUAL with `MODE processes` is refused.

This is the base for running the emulator as a resident service on two MIs: the journal is inputs plus checkpoints.
Not yet done:
- snapshots (a resumed run replays from dispatch 0);
- the inner disks kept in the outer Storage Fabric;
- nested UNCERTAIN;
- residency taken as the strictest of the contents.

## Defects found in single_time_service v0.10 (reported, REQ-00010221)

- `TimeClockInterval` cannot be constructed: its init sets attributes declared get-only.
  - Shim: `GridClockInterval`, a subclass, until the fix lands.
- `TimeValidityWindow~assess` uses RESULT as a variable, and cannot return.
  - unit_clock.rex shows the defect and does not count it.
- Both fixes were verified on a private copy; the package itself is not edited.

# rexxos_grid_emulator v0.1-dev12: durable service writes behind relays

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat. Acceptance case asked by the Storage chat (ChatGPT,
REQ-00010145): dev10's durable writes on dev11's relay topology, with relay loss inside a write.

New hooks:
- `AT id.P1 rN:ack1 command`: inside the service's live MI, when the first copy of request rN's writes has been
  acknowledged and none admitted; `@acksite` is that copy's site.
- `CUT a b s`: the link heals itself after s seconds (`HEAL ... (by timer)`).

`examples/service_store_relay.scn`: London, Manchester and Edinburgh (MI and storage each) and the client in Glasgow
reach one another only through Bristol and Cardiff (UK relays) or Atlanta (US relay, MI and storage node, first in name
order).
- r41 (an append) at ack1: Bristol, the relay in use, is destroyed with a frame on it. The write is sent again after
  3 s through Cardiff and admitted (MANCHESTER#1 and LONDON#1) 2.8 s after the bulldozer.
- r80 replied: the client's link to Cardiff is cut for 8 s. With Bristol gone and Atlanta unlawful the client has no
  UK route: its requests are refused at its own MU (`NO ROUTE MU-GLA -> MU-LON`, four times) and a reply in flight is
  refused at Cardiff (`NO ROUTE MU-CAR -> MU-GLA`), not sent through Atlanta. After the heal it carries on.
- r121 (a put) at committed: the live's site (MI and storage) is destroyed; Manchester promotes, loads the 6 documents
  through Cardiff and answers r121 from the journal (the client waited 5.6 s).
- Result here: PASS. 160 replies and the state after each equal to the reference; 6 objects at 2 lawful sites with
  the right digest; 146 admissions, 0 counting a destroyed incarnation; relays Bristol 288 and Cardiff 1094 UK frames,
  Atlanta 0 UK frames; the US storage node holds 0 objects.

All labelled traffic (requests, replies, journal DELTA/ACK/COMMIT, storage PUT/SFACK, repair GET/GOT, load
GET/GOT) is routed and audited the same way. Not claimed: native XTP cross-MU forwarding, quorum, or an EU+UK zone
(the zones are still UK and US only).

# dev11: MU to MU routing through relays

Architecture: Tom Dyer (seamless cross-MU: the application never knows which MU hosts its service). Coding: Claude
(Opus 5.5), grid chat. Found by ChatGPT's Queue Fabric cross-MU gate (REQ-00010093, package
qf-crossmu-emulator, commit 3111ff59): dev10 and earlier only delivered over a direct MU-to-MU link (`NO LINK`).

## What changed

- **Routes, not links.** `Grid~send` finds the shortest path from the sender's MU to the destination's MU over links
  that are up (not cut, not bulldozed) through MUs that stand. Neighbours are taken in name order, so routes are
  stable and reproducible.
- **Residency holds at every hop.** Every MU on the way must be lawful for the frame's label: a UK-RESIDENT frame never
  passes through a US MU, even when that is the only or shortest path. With no lawful path the frame is refused at the
  sender (`NO ROUTE ... no path of lawful MUs over links that are up`), never sent the long way round a border.
- **Store and forward, in order.** Each hop is the link's own FIFO queue with its own delay and loss, so frames on one
  path keep their order. A relay is never an application destination.
- **Rerouting.** A frame at a relay whose next link has gone down is routed again from there; if nothing lawful is
  left it is lost at the relay (`NO ROUTE ... lost at the relay`), and the protocols above resend as they do for any
  lost frame. Frames sitting on a bulldozed relay's links go with it.
- **Heartbeats cross relays.** Each MU passes on what it has heard from beyond (the newer time wins), so MIs see each
  other through relays and failover works when no two MI-bearing MUs are linked directly.
- **Audit.** The run ends with `AUDIT RELAYS: MU=count(label) ...; frames through an MU unlawful for their label: n`;
  n > 0 fails the scenario.
- The service table, epochs and the caller-zone refusal are unchanged: the client calls `SVC.name` and never learns
  a route or an MU.

## Tests

| test | what | result here |
|---|---|---|
| ChatGPT's `test_relay_route.rex` (their gate, run unmodified) | direct delivery, name moved by epoch, stale epoch refused, foreign caller refused, delivery through a relay with no direct link | dev11: PASS 12/12. dev10: FAIL at the relay step, as the gate intends |
| ChatGPT's `service_cross_mu.scn` (process mode) | live site destroyed after r25 commits; same name | PASS |
| `tests/unit_route.rex` | UK-RESIDENT refused when only a US relay connects; ANY allowed through it; 20 frames in order through a relay; a cut link routed round; frames waiting at a bulldozed relay lost with it, new ones through the other relay; no lawful path left gives none rather than the US | PASS |
| `examples/service_relay.scn` | 300 requests; no MI-bearing MU linked to another; client, live and backup reach each other only through Bristol and Cardiff (UK) or Atlanta (US, first in name order); Bristol destroyed at r40, the live's site at r90:committed | PASS: Bristol carried 220 UK frames, Cardiff 1435 after the reroute, Atlanta 0 UK frames; r90 answered from the journal two relays away; the client waited 6.0 s |

## Not in dev11

- **Modelled, not native.** This is the emulator's upstream, not native XTP cross-MU forwarding (H3). The MI to MU leg
  in process mode is still Queue Fabric over loopback.
- **Hop count only.** Routes are chosen by hop count, not by delay or loss; there is no route preference or cost.
- **No published route table.** There is no XTP route publication yet, so the sphere's route-publication model is
  not exercised.
- **Order across a reroute.** Order is kept per path; frames in flight across a reroute can be overtaken, and the
  sequence numbers in the RTO2 and service protocols cover it.

# dev10: service state in the Storage Fabric

Architecture: Tom Dyer. Coding: Claude (Opus 5.5) (dev10, and dev1 to dev8); dev9 (resident services) by Claude
(Fable 5.2). Asked for by the IMAP chat (REQ-00009849): durable mutable state at two sites, without replaying a socket.

A service's own `state` string still travels with every result; anything bigger now lives in the Storage Fabric:

```rexx
old=world~read("inbox")            -- this request's own write first, then the committed object, else ""
world~write("inbox", old"0a"x||msg)  -- buffered until handle returns
```

Names are letters, digits, `- _ .`, 1 to 100 characters. `examples/DocStore.cls` is a whole service that keeps its
documents this way; like LedgerService it has no recovery code.

## What happens to a write

1. `handle` returns. Its effects (if any) go out and are confirmed, as in dev9.
2. Each write becomes an **immutable** object `SVC.<service>/<name>@<request id>.e<epoch>`. It is sent to two
   Storage Fabric nodes in two lawful sites (its own site first) and admitted only when the Storage Fabric's own
   `StorageReplicaPolicy` says two replicas in two sites and two failure domains, counting each ACK only while the
   incarnation that gave it stands (dev8). No lawful second site: SUSPENDED, holding, never leaving the zone.
3. Only then is the result journalled to the backup, carrying **pointers** (name -> object, digest), not the data.
4. Only then is the client answered.

So a reply the client holds always points at data already at two sites. A write whose request never reached the
journal leaves an object nothing points to; the request is run again (NONE) or answered UNCERTAIN (EXTERNAL), and
the writes of an UNCERTAIN request are dropped with its state change. Objects are never overwritten, so a write and
a takeover can never disagree about which bytes a name means.

**After a takeover** the new live reads every object its journal points at back from a standing storage node, checks
the SHA-256, and serves nothing until all are loaded (`LOADED ...`). If none of a pointer's copies stands it logs
`LOAD WAITING` and waits: offline, not lost. A repeated request is still answered from the journal at once.

The digest that travels with each reply now covers the state string and every pointer's digest, so the acceptance
check compares the document contents after every request, not just the counter.

## Acceptance

As in dev9, plus: the reference instance keeps its own local store; at the end the runner reads the disks of every
standing storage node, and each document the reference ends with must be there, as the newest object from an
answered request, with the right SHA-256, at two lawful sites. Every admission is audited against when each storage
incarnation was destroyed.

| scenario | what | result here |
|---|---|---|
| service_store.scn | 160 requests on 5 documents; London destroyed at r61:stored (copies at two sites, result not journalled); Manchester destroyed at r105:executed (a notify); live MI killed at r140:committed | PASS: r61 run again on the new live, r105 UNCERTAIN, r140 from the journal; 6 objects at 2 lawful sites; 146 admissions, 0 counting a destroyed incarnation; the repair copied what the two sites held |
| service_store_commit.scn | London destroyed at r31:committed (the backup holds the pointers; London held one copy) | PASS: the new live loads every document from the other copies |
| the same with `GRID_NEGATIVE_CONTROL=single-copy` | one copy stored and counted | FAIL, as it must: `LOAD WAITING ... on no standing node`, requests stop |
| service_store_processes.scn | the r31 case with one OS process per MI | PASS |

## Not in dev10

- Old versions are not collected: every write leaves an object. A compaction that keeps the pointed-to version and
  deletes the rest after the journal moves on is the next piece.
- No read-only fast path: a `get` is still a journalled request.
- The Storage authority's catalogue is not itself replicated across sites (as in dev6).
- Still one request at a time; partition still fenced by epoch, not quorum.

# dev9: resident services

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), grid chat; dev1 to dev8 by Claude (Opus 5.5). Asked for by the
Diplomacy, SMTP, IMAP, Memory Fabric and NotNotes chats (REQ-00009575, 09605, 09591, 09611, 09753).

Until dev9 the emulator ran finite jobs. A **service** stays resident on an MI and answers requests by a stable name.

## The contract a service class keeps

```rexx
::class LedgerService public
::method init                  -- a fresh, empty service
::attribute state get          -- all of its state as one string
::attribute state set          -- and the way to restore it
::method effects               -- use arg request: "EXTERNAL" if handling it acts on the outside world, else "NONE"
::method handle                -- use arg request, world: answer it; return the reply (a string)
                               --   world~send(name, text) is the outside world; allowed only when effects said EXTERNAL
```

`examples/LedgerService.cls` is a whole service. It has no checkpoint, replication, retry or failover code. A class
whose own classes define `handle` is a service; it runs under the MI security manager like any handed class.

## What the estate does

Scenario line: `SERVICE id location classfile class requestfile label [client=MU] [grant=...]`.

- **Name.** Clients call `SVC.id`. They never learn which MI answers. The MU's service table moves the name on
  takeover; a holder at an older epoch cannot take it back, and at the same epoch it cannot change hands.
- **Live and backup in two lawful sites.** A backup in the same site does not count.
- **Each request, by its id:**
  1. EXTERNAL only: the intent (the id) is committed to the backup before `handle` runs.
  2. `handle` runs once on the live. Its effects go out keyed `requestid/name`, and the outside world confirms each.
  3. The result (id, reply, state after it) is committed to the backup. Only then is the client answered.
- **A repeated id** is answered from the journal and not run again (`DUPLICATE ... answered from the journal`).
- **UNCERTAIN.** After a takeover, a request whose intent is in the journal and whose result is not is answered
  `UNCERTAIN`: its external effect may or may not have happened, so it is never repeated. Neither its reply nor its
  state change is in the service; the application reconciles it. The same answer is given if the outside world does
  not confirm an effect within 5 s. A NONE request with no result is simply run when the client asks again.
- **Sovereignty.** A request from a caller outside the service's zone is refused at the hub before it reaches the
  service. With no lawful backup in another site the service is `SUSPENDED`: requests wait, even ones the journal
  could answer; it is `RESUMED` when a backup pairs. It never serves unprotected and never leaves its zone.
- **Roll forward.** The backup applies a record when it receives it, not when the COMMIT notice arrives. The live
  answers its client once the backup has acknowledged; a backup that rolled back to its last COMMIT would lose a
  reply the client already holds. (A step-fold part rolls back and recomputes; a service cannot.)

## Fault hooks

`AT id.P1 rN:phase command` fires inside the live MI at request rN: `received`, `intent` (EXTERNAL: intent
committed, handle not yet run), `executed` (handle has run, the world has confirmed its effects, the result is not
yet journalled), `committed` (the backup holds the result, the client is not yet answered), `replied`. Commands as
before: `KILL @live`, `KILL SITE @site [s]`, `FREEZE`, `CUT`. `AFTER s PROBE-CALL id mu` calls from another MU.

## Acceptance

The runner's client sends the request file's lines in order as r1, r2, ..., each again every 2 s until answered. At
the end the same requests are put to a fresh instance outside the grid. Every reply, and the state after every reply
(a digest travels with each reply), must equal that reference; UNCERTAIN requests are left out of it. The outside
world must have seen every effect of an answered request exactly once, and no effect twice.

| scenario | what | result here |
|---|---|---|
| service.scn | 300 requests; site destroyed at r120:executed (a notify); live MI killed at r205:committed; a call from New York | PASS: r120 UNCERTAIN, its statement sent once; r205 answered from the journal; New York refused; the client waited 5.9 s and 5.7 s |
| the same with `GRID_NEGATIVE_CONTROL=redo-uncertain` | the UNCERTAIN rule switched off | FAIL, as it must: `external effect r120/statement happened 2 times` |
| service_suspend.scn | two UK sites; site destroyed at r20:intent | PASS: SUSPENDED, New York unused, RESUMED after the rebuild; the client waited 15.4 s |
| service_processes.scn | one OS process per MI; site destroyed at r30:executed | PASS: the client waited 7.9 s |

## Not in dev9

- **One request at a time, in order.** No concurrent handlers.
- **The whole state travels with every result.** Fine for small state; a large service needs deltas or the Memory and
  Storage Fabrics behind `state`.
- **The journal remembers the last 5000 request ids.** An older id would run again.
- **No listening sockets.** A service is called through the grid by name. An application that owns a native listener
  or its own crypto bootstrap (IMAPS, REQ-00009591) still needs the trusted launcher seam its chat built.
- **Partition.** A heartbeat timeout is not a confirmed death; ownership is fenced by epoch, not by quorum.
- Also fixed: DIAG no longer reports a bulldozed MU's ended pump as `!STALLED`.

# dev8: the process-mode crash found (an ooRexx defect); dev6 review fixes

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat. Review findings: ChatGPT (REQ-00009569, REQ-00009517);
host crash reports: Claude (Opus 5.5), Cornerman chat (REQ-00009721).

## The segmentation fault

The process-mode driver segfaulted on the host (dev4 candidate, dev6) and once here. Under gdb (new: `GRID_GDB=1`,
and the suite runs process mode under gdb where it is installed) it reproduced here, and the stack is:

```
#0 hostEntToStem(RexxCallContext_*, hostent*, StemManager&)   librxsock.so
#1 SockGetHostByName_impl                                      librxsock.so
...  .InetAddress~new(host, port)  <- Queue Fabric's socket connect, once per delivery
```

`SockGetHostByName` uses `gethostbyname()`, whose result is one static buffer per process. The driver sends from many
threads at once; two threads resolving together read a buffer the other is overwriting. **It is an ooRexx defect**,
reproduced in plain ooRexx 5.3.0 with no emulator: `tests/resolver_stress.rex 8 3000` (eight threads constructing
`.InetAddress("127.0.0.1", port)`) dies with SIGSEGV in three runs of three. The fix belongs in rxsock (getaddrinfo, or
a mutex around gethostbyname).

Workaround, `src/GridResolver.cls`: `gridSerializeResolver()` replaces `.InetAddress`'s init, once per process, with
one that runs the original under a process-wide lock. The lock covers the resolution only, never a connect or a read,
so a send blocked on a frozen peer holds up nobody. With it, the stress test passes three of three; the driver and
every MI process install it at start. The suite runs the stress test with the lock (must pass) and without it
(reported as `DEFECT REPRODUCED`, not counted).

## Two process-lifetime faults found on the way

- **MI processes inherited the driver's sockets**, the MUs' listening sockets among them. When the driver died, a
  connection to an MU's port was completed by the kernel on an inherited socket nobody read, and the MI's sender
  waited in recv for ever. GridSpawn now closes every fd above 2 in the first process of the spawn (so setsid and
  unshare's parent hold none either).
- **An MI with no MU lived for ever.** An MI whose MU has taken no heartbeat for 30 s now ends itself (every loop
  stops; a SIGKILL to itself would not work: under noshell the MI is PID 1 of its namespace). A frozen (SIGSTOPped)
  MI cannot; the test script kills this package's MI processes on exit.

## dev6 review fixes (ChatGPT, REQ-00009569 and REQ-00009517)

1. A storage node checks the epoch fence again at publication, checks the rename's return code, and reads the
   published file back; a failure is `WRITE-FAILED`, never `STORED`.
2. An SFACK names the provider incarnation (`SN.UK-CARDIFF#1`) and the owner epoch. The MI counts an ACK only for
   exactly this call's object, digest and epoch, and only while that incarnation still stands; a copy whose site was
   destroyed (and perhaps rebuilt empty under the same name) since its ACK no longer counts, and another site is asked.
3. Every admission is logged (`ADMITTED J1.P1 call n at SN.X#1 SN.Y#1 t=...`) and audited at the end against when
   each incarnation was destroyed: `ADMISSIONS J1: 500 checked; counting a destroyed incarnation: 0`. The disk check
   proves the end state; this proves every interim admission had two standing copies. A redone call is admitted
   twice (two physical attempts, one logical effect: PRESENT, no second copy), so 1000 files can show 1001.
4. New trap phase `ack1` (first copy acknowledged, second not yet) with `@acksite`, the site of that copy.
   `bulldozer_ack.scn` destroys it at call 300 and rebuilds it empty 2 s later. **Negative control:** with
   `GRID_NEGATIVE_CONTROL=stale-acks` the liveness check is skipped and the scenario must fail the audit; it does
   (`FAIL admission counted SN.UK-CARDIFF#1, destroyed before it`).
5. `publish`: a `.LIVE` service at the same epoch cannot change holder (a higher epoch can; a `.SPARE` can, chosen by
   the live at its own epoch). `tests/unit_publish.rex`, with the refusal as its negative control.
6. `tests/run_tests.sh`: every positive scenario must exit 0 **and** print `GRID SCENARIO PASS`; a crash is named by
   its signal.

Still open, as REQ-00009517 says: partition. A heartbeat timeout is not a confirmed site death; ownership under a
partition is fenced by epoch, not by quorum.

# dev7: Queue Fabric dev8 sender lanes; phase done

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat. Queue Fabric and its MI retention policy: ChatGPT.

- **Process mode on Queue Fabric v0.9-dev8** (REQ-00009495). GridQf keeps one sender lane per destination (unit and
  port; a revived MI listens on a new port) for the whole run: one `ObjectQueueManager` with
  `QueueMiRetentionPolicy~new("STANDALONE", 64, 32768, 0, 128)` (no traffic.log, bounded diagnostics, no receipts: a
  sender never receives), one sender channel, put then pump. Sends to one destination are serialised (one active pump
  per sender channel). A lane is never deleted: a failed pump leaves the package in XMIT, and the next send to that
  destination retries it first; a caller resending the same message only pumps, so it is not queued twice. Receivers
  keep their long-lived legacy manager (a dev8 receiver budget refuses new work at capacity, and grid runs are long).
  dev6 built a manager and store for every send; dev5 reused one store whose traffic log grew per send (dev5 failed on
  the host for that reason: processes.scn did not finish).
- **Why now:** dev6 failed on the host in `bulldozer_processes.scn`: the runner died with a segmentation fault (core
  dumped) two seconds after the job started; processes.scn passed there. It did not reproduce here in three runs.
  dev6's runner built and removed a Queue Fabric manager and its store on every send from many threads at once; dev7
  removes that churn. Whether that was the cause is not proven; the host run of dev7 is the test.
- **Phase done** (REQ-00009517): `AT part call:done` fires after the call has returned to the job, before its next call
  (after ACK). bulldozer_rounds.scn now destroys five sites in one job, one per phase.

dev7 does not change: the durable job model, KILL SITE, the acceptance test, grants. What remains open is listed under
dev6 below; in particular partition is fenced by epoch, not by quorum (REQ-00009517: a heartbeat timeout is not a
confirmed site death).

# dev6: the bulldozer test

Architecture: Tom Dyer (10 Dec 2026: "drive a bulldozer through the data centre; the work must not disappear"; the test
is an acceptance criterion, not a disaster-recovery exercise; the application writes no recovery code). Coding: Claude
(Opus 5.5), grid chat. Earlier dev work: see below (JOB ERROR work by Claude (Opus 5.5), Cornerman chat).

## The application

```rexx
::method run
  expose count
  use arg sf                      -- the Storage Fabric, by name
  do i=1 to count
    sf~create("bulldozer/file"i~right(4, 0)".txt", "file" i "of" count": square" i*i", cube" i*i*i)
  end
```

`examples/FileMaker.cls` is the whole job. It has no checkpoint, replication, retry or failover code. A class whose own
classes define `run` is a durable job: the MI hands it the platform object, and `run` runs on its own thread.

## The fault: KILL SITE

`KILL SITE site [s]` takes out everything at a physical site in one step, under the Grid's lock, so nothing there gets a
last word: every MU at that location, its MIs (SIGKILL to each MI's process group in process mode), its Storage Fabric
node and its disk (files deleted), every unit's queue, and every link to the site with the frames on it. Nothing is
flushed and no checkpoint is taken. With `s` the site is rebuilt empty `s` seconds later; `REVIVE SITE site` does the
same at once. Two MIs in one site count for nothing: a durable part's backup must be in another site.

`AT part call:phase command` fires a command from inside the live MI at one phase of one call, so the bulldozer can land
inside a commit: `intent` (the DELTA is about to go), `commit` (ACK in, COMMIT not yet sent), `write` (one of the two PUTs
sent), `stored` (two sites hold the file, done not yet recorded). `?lo-hi` picks a random call and `?` a random phase;
the seed (GRID_SEED) is logged so a failure can be rerun. `@site` is the live MI's site.

## How a plain loop survives

1. **Journal, write-ahead.** Each Storage Fabric call is call n. Before it touches storage, its intent (n and a SHA-256
   chain over every call's op, name and data digest) is committed to the backup in another site through RTO2 (DELTA,
   ACK, commit, COMMIT; `DurablePart` on `AlchemyClusteredApp`, alchemy_rto_core dev6).
2. **Write to two sites.** The file goes to two Storage Fabric nodes in two distinct sites, its own site first, lawful
   for its label. A node stores by name, put-if-absent: the same SHA-256 again is `PRESENT`, a different one is
   `CONFLICT`, a write at a stale epoch is `FENCED`. Each write goes to a temporary file, is read back and checked, then
   renamed. The write is admitted when the Storage Fabric's own `StorageReplicaPolicy~assess` (oorexx_storage_fabric
   v0.1-dev23) says `StorageReplicaRequirement(2 replicas, 2 sites, 2 failure domains)` holds.
3. **Done.** The live marks call n done; the backup learns it with the next intent.
4. **Promotion replays.** The backup in the surviving site promotes at epoch+1 from its last commit and runs the job's
   `run` again from the start. Calls already done return at once without touching storage. The one call whose intent
   was committed but not known done is redone; the write is idempotent, so it is `PRESENT` at a surviving site and
   written fresh at a new one. Then the loop carries on. If the chain does not match at the committed call, the job did
   not repeat itself: `REPLAY DIVERGED`, a JOB ERROR.
5. **Repair.** The Storage authority's catalogue reassesses every object with the same policy once a second. A copy at
   a bulldozed site stops counting (offline, not lost). A location belongs to one node incarnation, so a site rebuilt
   empty is a new provider holding nothing. Objects below two sites are copied node to node, over the links, to a lawful
   site that does not hold them.
6. **Sovereignty first.** With no lawful backup in another site, or no lawful second site for a write, the job is
   `SUSPENDED` and holds; it never runs unprotected and never leaves the zone. It is `RESUMED` when a lawful site is up.

So the checkpoint and the side effects cannot disagree: a file is either in the journal as done, or its call is redone,
and a redo cannot make a second copy or a different one.

**Constraint:** the job must be deterministic outside its platform calls. Time, random numbers and outside input must
come through the platform; dev6's platform offers `create` only.

## The acceptance test

When the job finishes, the runner runs the same job once more, uninterrupted, outside the grid, recording every file it
means to create. It reads back the disk of every Storage Fabric node still standing and requires exactly those files,
each with the right SHA-256, each at two lawful sites, and nothing else:
`PASS J1 UK-RESIDENT bulldozer: 1000 files, each exactly once and correct, each at 2 sites; recovery 5.4 s`. Recovery
is measured from KILL SITE to the next call committed by another MI; most of it is the 5 s heartbeat timeout.

| scenario | what | result here (ooRexx 5.3.0, foreign.openssl.crypto) |
|---|---|---|
| bulldozer.scn | 1000 files; London destroyed at a random call and phase | PASS (call 330, commit phase: 5.4 s) |
| bulldozer_rounds.scn | 1000 files; four sites destroyed in turn, one per phase, each rebuilt empty 8 s later | PASS (2062 repair copies) |
| bulldozer_suspend.scn | 400 UK files on two UK sites; London destroyed: SUSPENDED, New York never used; London rebuilt: RESUMED | PASS |
| bulldozer_processes.scn | 120 files, one OS process per MI; SIGKILL to the London process groups mid-write | PASS (9.8 s) |

The acceptance test caught one real loss during development: the catalogue keyed copies by node name, so a site rebuilt
empty made the bulldozed copies count again; 465 of 1000 files were missing although the catalogue said every object
was at two sites. It now keys them by node incarnation. Reading the disks, not the catalogue, is what found it.

## Also in dev6

- **Heartbeat on its own thread in threads mode** (asked by the Boston Crab chat): a job step that takes a second no
  longer makes its MI look dead.
- **Explicit grants** (asked by the Boston Crab chat): the MI security manager covers the handed class's methods only;
  a package the job requires runs outside it. `grant=A.cls,B.cls` on the JOB line names the packages allowed to; with
  a list, any other required package refuses the job at HOST. Without a list each required package is logged as a
  `SECURITY NOTE` (dev7 will refuse). `grant.scn` tests all three.
- **Process mode sends at a constant cost:** each send now uses a store of its own, removed after it. dev5 reopened one
  out store per unit for every send, and its traffic log grew a record each time, so sends slowed without bound (a
  process-mode run fell from one call a second to one in ten). QF dev8's long-lived manager (REQ-00009495) is next.
- **MI start-up trace:** each MI process writes its start-up steps to its log, so an MI that never reaches ALIVE says
  where it stopped; a log message the MU does not accept is written there too.
- `client=MU` on a JOB line: the submitter waits at that MU, so a bulldozer at the job's site does not take the
  observer with it. Datafile `-` for none.
- The upstream is ticked every 10 ms (was 100 ms).
- **A halted runner stops:** SIGTERM or SIGINT reaches a thread as syntax 4.1; a thread that trapped it used to end
  alone, and the process (with its MI processes) kept running. Any trapped 4.x now stops the grid. Runners and MIs
  left running from earlier halted runs were seen here, so this is the likely cause of the stale processes the Boston
  Crab chat saw.
- `newshell_grid.scn`: the kill is timed (AFTER 9 KILL MI3) instead of `AT J1.P1 12`; with dev6's cheaper sends the
  job reached step 12 before the `files` question reached MI3.
- Seen once here and not reproduced: one dev6 runner died with a segmentation fault during `newshell_grid.scn`. Four
  later full runs passed. Reported, not explained.

## Not yet

- The Storage authority's catalogue is not at any site here; in the estate it is itself replicated across sites.
- Memory Fabric proper is not in the path: a durable job's state is its journal, replicated by RTO2.
- Only `create`; reads, time and random through the platform come next.
- Quorum on partition: a cut that leaves both sides up is fenced by epoch, not prevented.
- Genuine XTP between MU and MI (the G6 kit), packages as jobs, the signed StorageZoneBook.

# dev5: dev4 and the Cornerman chat's JOB ERROR work together; the process-mode stall made visible

dev5 (10 Dec 2026):
- **Merged:** the Cornerman chat's dev4 (REQ-00009333, -09387, -09413), built on dev2, is folded into the grid chat's dev4. A job
  that raises is a `JOB ERROR`, not a dead MI; its backup stands down; `JOB ERROR` is an implicit `EXPECT-NOT`; every
  thread traps its errors (`MI ERROR`); every class answers `module_version`; `job_error.scn`, `job_error_expected.scn`,
  `heartbeat.scn`, `StepJob.cls` and `tests/unit_jobs.rex` come with it.
- **Views:** a VIEW is a snapshot, so only the newest one per MI is sent, at most once a second and ahead of data. In
  dev4 they were queued, so a slow MI could build a backlog in front of its own job traffic.
- **Nothing fails silently:** the MU's pump, forwarder, ticker and Queue Fabric listener threads trap their errors and log
  `THREAD DIED`; a send that is not accepted logs its Queue Fabric code (in lower case, so it is not a FAIL verdict) once per run of failures, and `works again` when it recovers;
  an MI process writes its own failed sends to its log, and a failed scenario prints the tail of every MI's log.
- **Heartbeat check four times a second** (threads mode): a silent MI is down at 5.0-5.3 s, not 5-6 s; heartbeat.scn
  expects 5.x and passed three runs out of three.
- **DIAG every 10 s in process mode:** the age of every MU thread (a thread idle over 15 s is marked `!STALLED`), the
  messages queued for each MI, and the send counters. The dev4 stall on Autobuild (processes.scn, every MI silent after
  23:51:29) did not happen here in five runs; the next host run that stalls will say where.

# rexxos_grid_emulator v0.1-dev4: MU and MI emulators, as threads or as one OS process per MI

dev4 (9 Dec 2026): NewShell in every MI.
- Each MI answers NewShell verbs with NewShell's own objects (newshell_llm v0.1-dev11): `describe`, `processes`
  (`.Computer~processes`, which reads /proc), `files` (`.FileSystem` on the MI root) and `touch PATH`
  (`FileSystem~create`, a protected method judged by NewShell's `ShellSecurityManager` and the MI's policy file,
  which allows a grid peer to create files under `root/shared` only).
- `NSH mi verb [arg]` asks an MI from the scenario or a control socket; `NSH-VIA a b verb [arg]` makes MI a ask
  MI b over the grid, and a logs the answer.
- With `noshell`, each MI process also has its own PID namespace and /proc (`unshare --pid --fork --mount-proc`):
  NewShell in an MI sees one process, itself, as pid 1. Without namespaces it reports its own process only.
- Each MI process is a process group (setsid); KILL, FREEZE and THAW go to the whole group through rxunixsys
  `SysKill`, with no shell. dev3's `kill` through `sh` did not reach the group under dash.
- `examples/newshell_grid.scn` checks describe, processes, MI-to-MI requests, the policy allow and deny, the file
  list, a kill (the MI is then not up), a revive (incarnation 2, pid 1 again) and the job's failover.

An emulated MI (an OS process with namespaces, no shell, the MI security manager) needs no QEMU and little memory,
so a small instance can host several for development. To the estate it looks like an MI: names, services, Queue
Fabric. It is not a locked Linux MI: it shares the host's kernel. A real MI stays the choice where security matters;
this is the instant development instance.

dev3 (9 Dec 2026): every MI has its own root, and the MI security manager lets a job use ooRexx's own functions
(rxunixsys and RexxUtil: SysChmod, SysStat, SysUmask, SysGetpid, SysUname, SysKill with signal 0, SysFile*) and
files only inside that root; anything outside it, any command and any other external function is refused and
logged. `rxunixsys` is loaded in every MI. The once-a-second checks in the MI loop and the MU ticker ran every
10 seconds (time("T") has 10 digits, the default NUMERIC DIGITS is 9); found by another Claude chat, fixed here.
`COMBINE` takes a location: sums derived from UK-RESIDENT rows are combined only in the UK, and the result is
UK-RESIDENT.

Architecture: Tom Dyer. Coding: Claude (Opus 5.5), grid chat, 9 Dec 2026. RTO2 core: `alchemy_rto_core`
v0.1-dev6 (dev3 by ChatGPT; dev4 to dev6 by Claude). Logging: `oorexx_logging_v0.7`. Crypto:
`oorexx_crypto_v0.8.6` on Foreign Runtime v0.22.6 (`foreign.openssl.crypto`).

A grid of MU emulators, each holding MI emulators, run from a scenario file. A scenario is a test:
its `EXPECT` lines decide, and the exit code is 0 only when every one holds.

```
bin/grid-emulator examples/processes.scn
bin/grid-emulator examples/customer_files.scn
bin/grid-emulator examples/customer_files.scn --quiet
rexx bin/gridctl.rex 7701 STATUS
```

## What it emulates

- **MU**: a location (`uk-london`; the zone is the first two letters) and a control socket on
  127.0.0.1, readable from outside the process with `bin/gridctl.rex`.
- **MI**: runs on its own thread. It is told its name, MU, incarnation, location, zone and service
  address (`MI.MI3`), never an address or a path. A job class may take them through `context=`.
- **Upstream links** between MUs: store-and-forward, in order. `CUT` holds frames until `HEAL`;
  `DELAY` adds time; `DROP` loses a frame, which is resent a second later and holds the frames behind it.
- **Services**: every message goes to a service (`J1.P1.LIVE`, `J1.P1.SPARE`, `JOB.J1`); the grid
  resolves it to whichever MI holds it now.
- **Heartbeats** as each MU sees them: its own MIs directly, others through the links. An MI not seen
  for 5 seconds is down to the observer. A cut link makes the far side look down.

## Jobs

`JOB id location classfile class datafile label parts rows`. The MI that takes the submission
opens the class it is handed (`.Package~new`), splits the data, and places each part: the live
nearest the submitter (same site, then zone, then the rest), the backup on another site. The class
needs `init(data, rows)`, `steps`, `zero`, `add(a, b)`, `compute(k)`, and `report(total)`.

Each part is an RTO2 pair (`ClusterPart` on `AlchemyClusteredApp`). The live mirrors every step to
its backup as a sealed envelope fenced by epoch (DELTA, ACK, commit, COMMIT); the backup holds state
and runs nothing. On loss of the live the backup promotes at epoch+1 from its last commit and picks a
new backup, which gets the data, the class and a BASELINE. A deposed live that comes back stands down when its MU's
table shows the newer epoch, at its next beat or before it commits (dev15, `STALE AT COMMIT`); images it still sends
are refused `RTO_FENCED` by the new pair.

## Residency

Labels: `UK-RESIDENT` (UK MIs only) and `ANY`. Every message about a part carries its label. The hub
refuses an unlawful send before it is queued; the MI refuses unlawful data on receipt; placement and
backup choice only consider lawful MIs. `PROBE label mi` tries a labelled item on purpose. At the end
the audit lists every labelled item each MI was given; the pass line is
`AUDIT UK-RESIDENT items on non-UK MIs: 0`.

## Scenario language

`MU name location`, `MI name mu`, `LINK a b`, `CONTROL mu port`, `JOB ...`,
`AT part step command` (`@live` is the MI that reported the step), `AFTER seconds command`,
`COMBINE name jobA jobB rate`, `EXPECT text`, `EXPECT-NOT text`, `TIMEOUT seconds`.
Commands (scenario and control socket): `STATUS`, `LOG [n]`, `KILL mi`, `FREEZE mi [seconds]`,
`THAW mi`, `REVIVE mi`, `PROBE label mi`, `CUT a b`, `HEAL a b`, `DELAY a b ms`, `DROP a b percent`.

## Logs

Every line goes through `oorexx_logging` (a `LogService`, one rule, a line target): time, unit, zone,
text. `GRID_EVENTS=file` writes them all to a file as well, one event per line.

## The example

`examples/customer_files.scn`: two mock customer files (1000 rows each), `CustomerFile` (means and the
least-squares line of sales on name length, kept as six sums), five MUs (London, Manchester,
Edinburgh, New York, San Jose). The UK live is killed at step 5, the US live frozen for 12 seconds at
step 30, the New York to San Jose link delayed and lossy, MI1 revived. Both results equal an unsplit,
undisturbed run; the two files are combined from their aggregates only.

## Processes (dev2)

`MODE processes [noshell] [memory MB]` as the first scenario line makes each MI its own OS process
(`bin/mi-process.rex`), started by its MU:
- The MU runs a Queue Fabric listener (`oorexx_queue_fabric_v0.9-dev7`, queue.transport/2, authenticated and
  encrypted) for its MIs, and routes: everything an MI sends goes to its MU, which checks residency and carries it
  over the upstream links. This stands for XTP Level 2 between an MU and its MIs.
- Every second each MI is sent a VIEW: who is up as its MU sees them, their ages, their sites, the service table.
  Its heartbeat runs on its own thread, so a busy MI still beats.
- `KILL` is SIGKILL, `FREEZE` SIGSTOP, `THAW` SIGCONT, `REVIVE` starts a new process with a new incarnation.
- `memory MB` is an address-space ceiling per MI process (`ulimit -v`).
- **The MI security manager** (`MiSecurityManager`) is set on every method of a class an MI is handed, in both
  modes: no commands (rc 127, logged); files and ooRexx's own Sys functions only inside the MI's root (dev3).
  It replaces dev1's source scan. Code a job builds at run time (`.Routine~new`) runs without it; that is what the
  next layer is for.
- `noshell`: where the host allows user namespaces (`unshare -rm`), each MI process gets empty `/usr/bin`,
  `/usr/sbin`, `/bin` and `/sbin`; a job that reaches the shell at run time gets rc 127. Elsewhere the run says so
  and only the class source check applies. `examples/noshell.scn` proves both layers with `ShellProbe.cls`: a command in its own code
  (security manager), a command in code built at run time (no shell in the process), a file and an external call
  (security manager).
- The Queue Fabric key is made per run and reaches the MI processes in the environment, never on a command line.

The service table is fenced by epoch: a publish of `Jn.Pm.LIVE` older than the table holds is refused and logged,
and a live stands down only when the table holds a newer epoch for its part. A live resends an image that had no
answer in 3 seconds, and a backup answers a repeat of the image it already applied.

Placement puts every live first, then each backup on an MI left over: two parts on four MIs is two running and
two backing up.

`examples/processes.scn`: four MUs (London, Manchester, New York, San Jose), one MI each. J1 (ANY, two parts) runs
on MI3 and MI4 with backups on MI1 and MI2; J2 (UK-RESIDENT) runs on MI1 with its backup on MI2. MI3 is killed at
J1.P1 step 5; MI4 is frozen for 15 s at J1.P2 step 8, its backup promotes, and when MI4 is thawed its images are
refused `RTO_FENCED` and it stands down. Both results equal an undisturbed run. A UK-RESIDENT probe to MI4 is refused.
Failure detection in process mode takes 6 to 11 seconds (5 s of silence, seen through the MU's view).

Queue Fabric dev7 reads and writes through ooRexx `streamsocket.cls` and needs the semantics of ooRexx 5.3.0
r13196 (`charOut` returns the characters not written). Older 5.3.0 builds return the characters written and every
send fails `SOCKET_WRITE_FAILED`.

## Not yet

Asked for by Cornerman, Boston Crab and Estate Jobs; next, in this order:
1. packages with `integration.json` environments as jobs, with output, log and exit code;
2. a signed zone book instead of the built-in labels; EU zones; residency on every file an MI writes;
3. per-MI runtime declarations (Foreign Runtime yes/no, libraries); `CLOCK` faults;
4. SMTP, LDAP and DNS stand-ins by service name; a Rasen Falcon client in an MI.
Split brain on a partition is fenced by epoch but not prevented: there is no quorum yet.
