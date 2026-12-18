## dev5 input admission update

Dev5 validates the exact optional fixture header, field count and decimal LCN syntax. It bounds input to 3,000,000 characters and 10,000 records. Added rejection tests for malformed or repeated headers, extra fields, nondecimal LCNs and size limits. Dev4 passed the estate grid gate. Dev5 requires its own Autobuilder result.

# X.25 v0.1-dev5 qualification: interpreter and estate emulator

**Architecture:** Tom Dyer. **Code, test and record:** ChatGPT GPT-6, 12 December 2026.

## Baseline identity

- Source: dev3 X25Packet.cls, X25VirtualCircuit.cls, X25Lapb.cls unchanged; dev4 adds estate/X25EstateJob.cls, three test suites, a grid scenario and Autobuilder manifest.
- User-supplied runtime: `oorexx-5.3.0-13938.ubuntu2404.x86_64.deb` extracted without root. `rexx -v` reports `Open Object Rexx Version 5.3.0 r13938`, build date 10 December 2026, 64-bit.
- No live network, no root, no system services. `ALCHEMY_REPO_ROOT` is not present in the isolated sandbox; the full rexxos grid emulator is NOT run locally.

## LOCAL_PASS, real interpreter

Command: `REXX_BIN=<extracted>/usr/local/bin/rexx LD_LIBRARY_PATH=<extracted>/usr/local/lib bash tests/run.sh`

```text
RUN test_packet.rex
PASS ooRexx X25Packet/XOT codec v0.1-dev2 (dev1 regression)
RUN test_vc.rex
PASS ooRexx X25VirtualCircuit v0.1-dev2 (dev1 regression)
RUN test_negative.rex
PASS ooRexx X.25 negative boundary cases
RUN test_dev2.rex
PASS test_dev2 F1 F2 F3 F4 F5 F6 and typed diagnostic/roundtrip
RUN test_lapb.rex
RUN LAPB codec/fcs/role
RUN LAPB handshake and I-frames
RUN PLP DATA over LAPB octet-to-bit-to-frame round trip
RUN LAPB backpressure and timers
RUN LAPB handshake expiry and disconnect
RUN HDLC bitstuff/unstuff with bounded flags
RUN LAPB bad-FCS rejection
PASS X25Lapb codec, FCS, roles, window, REJ, RNR, T1, N2 and disconnect
RUN test_lapb_negative.rex
RUN LAPB negative encoding and stuffing
RUN LAPB ACK and FCS corruption cannot mutate state
RUN LAPB modulo-8 wrap and bounded window
RUN LAPB repeated REJ consumes bounded N2 budget
PASS LAPB negative FCS, flags, unsupported types, ACK, wrap, no-mutation
RUN test_estate_job.rex
PASS X25EstateJob deterministic replay, part commutativity, PLP/FCS and LAPB round trip
RUN test_estate_negative.rex
PASS estate input LCN, flags, length and unsafe data rejection
RUN test_package_loader.rex
PASS dynamic .Package grid job loader and requires contract
PASS X.25 dev4 ooRexx packet, SVC, LAPB, dynamic loader and estate job contract suites
```

Exit 0; nine scripts PASS, FAIL 0, SKIP 0. Exact test vector aggregation: 12 PLP records, 77 PLP bytes, additive FCS sum 499088. The job's six steps replay byte-identically and combine in either order. Malformed X.25 fixture records fail before any job result or transport action.

## Estate-emulator acceptance gate

**LOCAL STATE: NOT_RUN, do not claim PASS.** The actual `rexxos_grid_emulator_v0.1-dev17` and required dependencies are not mounted inside this local runtime; `bash tests/run_emulator.sh` must return a nonzero `NOT_RUN` without `ALCHEMY_REPO_ROOT`. The Autobuilder host must run this declared gate against its complete estate (not a reimplementation). Required evidence: scenario `GRID SCENARIO PASS` exit 0; `EXPECT PROMOTED` after live site kill; UK-RESIDENT store probe refusal on US MI; audit `0` unlawful UK objects. Any missing dependency or scenario mismatch is FAIL or NOT_RUN, not a publication PASS.

## Autobuilder acceptance gate

**PENDING until Git branch intake and an exact PASS receipt are observed.** The immutable Git inbox has `package/integration.json` and `ready.json`; the main branch must not be hand-updated with the package. Publish only after tests on the host pass. A Git branch existing is SOURCE_PRESENT, not an accepted package. Check `autobuild/receipts/<submission-id>.json` plus result logs to classify.

## Non-claims

Only user-space frame codec, virtual-link state simulation and split-job deterministic workload processing are evidenced. No native XOT, real network path, XTP authenticated context, SocketProvider/ConnectSelector integration, cross-MU native forwarding, fault-tolerant real X.25 virtual circuit, live estate admission, performance, LDAP/HTTPS/mail/website deployment or external legacy equipment interoperability is asserted.