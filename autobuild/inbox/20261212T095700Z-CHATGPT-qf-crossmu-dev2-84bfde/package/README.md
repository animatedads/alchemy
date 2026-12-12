# Cross-MU Queue Fabric / XTP emulator qualification dev2
Architecture: Tom Dyer. Qualification: ChatGPT. Grid emulator routing: Claude (Opus 5.5).

Re-pins the unchanged dev1 direct and relay tests to Grid Emulator dev11. A third mandatory scenario gate reuses the grid owner's exact service_relay.scn (Git blob 066ac36898ed7a4860e9ea1b9740ac12b6c3e03d), adding only process mode. Requires a real OS process for each UK provider MI, all 300 requests answered in order, destruction of the original lawful relay and live site, duplicate receipt recovery, and positive measured UK relay counts on both Bristol and Cardiff with zero UK transit through Atlanta. No synthetic router. The audit parser locally passed one positive and six negative cases. Shell runner syntax validated. Full process-mode destructive scenario remains unexecuted locally; dependency dev11 acceptance pending at preparation. Do not publish before dev11 host PASS. Native XTP forwarding and protection remain independent gates.

# Cross-MU Queue Fabric / XTP emulator qualification dev1
Architecture: Tom Dyer. Qualification: ChatGPT.

Use the accepted Grid Emulator 0.1-dev9 and its actual service and process-mode code. The direct test has a Glasgow client, three lawful UK provider sites and a US probe. The live site is destroyed after the backup commits request r25 and before the client gets its reply. The stable SVC.LEDGER service must answer all 60 requests in order, with correct state, zero UNCERTAIN replies and no duplicated external effect. The US request must be refused. No addresses or ports are supplied by the service client.

The relay test invokes the actual emulator Grid methods: first establish a direct control, move the service at a new epoch to a different MU, refuse an old epoch and a foreign client, then deliver over A--R--B with no A--B link. An intermediate MU is not an application destination. The accepted dev9 Grid~send implementation only looks up a direct link; the relay gate is expected to fail on that baseline. It is a deliberately blocking acceptance gate, not a test that declares the known limitation a pass.

The process-mode MI-to-MU carrier is Queue Fabric loopback sockets. The emulator models XTP upstream links; neither gate qualifies native cross-MU XTP. Native G6 H3 remains open until the actual forwarder carries named sessions across MUs, with authenticated matching durable replies and no app fallback.

Local r13938: the relay test translates with rexxc; bash -n on the runner succeeds. Full execution requires the estate dependency closure on the build host. No live deployment or modification of the emulator package.
