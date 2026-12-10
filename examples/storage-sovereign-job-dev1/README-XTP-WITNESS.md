# Storage sovereign read-job witness — native XTP dev25

Architecture: Tom Dyer. Example and qualification: ChatGPT. XTP: Claude and estate contributors.

Status: local synthetic loopback witness, 10 December 2026. NOT a released package or a production security qualification. Do not run against live data, live nodes or on a shared network. The fixture supplies node identities and geographic attestations; it does not implement authenticated XTP ingress. Dev25 named messages lack the dev38 protected session evidence. No downgrade is acceptable for real protected operations.

The application `src/SovereignReadJob.cls` consumes an immutable StorageRef via the host's bounded reader, and has no physical network or file location knowledge. `SovereignReplicaReader.cls` checks real StorageZoneBook and StorageReplicaPolicy before retrying an immutable READ at the same offset. `tests/WitnessRun.cls` commissions a synthetic GB-only object, checks US/SE denial, validates the derived classification, and provides fault barriers. The real storage service processes independently verify their own replica using native Crypto before exporting it. The test-only XTP adapter uses existing native named-message routines, with `storage.range.read` and `storage.range.reply`. No Queue Fabric or grid code on its REXX_PATH. UDP addresses occur only in host route setup. No shell in the application or service carrier; the host supervisor builds the fixture and kills its own processes. This is a standalone process witness, not an integrated grid-emulator package-job run. The reader is read-only; neither write recovery nor distributed writer quorum is proved.

Kit: ooRexx 5.3.0 r13196; XTP dev25 native (all 23 source/header blobs plus Makefile verified against Git); Operational Degradation Planner dev5 for native XTP build; Crypto 0.8.6, Foreign Runtime 0.22.6, Runtime Reference 0.4. Storage candidate dev24-zoning2 four relevant source blobs from Git:

- StorageFabric.cls 348343ac90ef31cc4771b7a9814820c32ceb591d
- StoragePeer.cls c23632eb3e399808e295a5a68c5216d662e55251
- StorageStreaming.cls a95af0ddb95a5b0a30ec1f992d7eec42070bec67
- StorageZoning.cls fa983be109781e1e1a72b6c55ed9ff0fd1d58240

Use only isolated disposable runtime and ensure UDP loopback ports 46281–46283 are free. Set REPO_ROOT to the checkout with exact packages (including the unaccepted zoning candidate), REXX_BIN to the interpreter, REXX_PATH to its class library, LD_LIBRARY_PATH to its native library directory. Build existing planner and XTP native targets using their own Makefiles first. Run `timeout 80 bash tests/run_xtp_dev25.sh`. The host uses sha256sum as independent test oracle only; service and application use native Crypto.

Evidence `evidence/xtp25-no-qf.log`: exit 0. Survive: ED209F killed at 8192 bytes, ED209A serves 73728 bytes, 81920 total, 20 blocks, exact digest. Double-loss: primary killed at 8192, recovery killed at 12288; no result released. US and Sweden refused by real zone book. Four actual native Storage source classes verified; no claim of full candidate recovery. The two UK nodes are synthetic logical locations, not real ED209 hosts. Dev38 native build kit is still missing locally (direct Git DNS failure; SSC closure failed). Rasen Falcon XTP REQ-00009505 records the initial run and asks for current kit.
