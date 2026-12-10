# Cross-MU Queue Fabric / XTP emulator qualification dev1
Architecture: Tom Dyer. Qualification: ChatGPT.

Use the accepted Grid Emulator 0.1-dev9 and its actual service and process-mode code. The direct test has a Glasgow client, three lawful UK provider sites and a US probe. The live site is destroyed after the backup commits request r25 and before the client gets its reply. The stable SVC.LEDGER service must answer all 60 requests in order, with correct state, zero UNCERTAIN replies and no duplicated external effect. The US request must be refused. No addresses or ports are supplied by the service client.

The relay test invokes the actual emulator Grid methods: first establish a direct control, move the service at a new epoch to a different MU, refuse an old epoch and a foreign client, then deliver over A--R--B with no A--B link. An intermediate MU is not an application destination. The accepted dev9 Grid~send implementation only looks up a direct link; the relay gate is expected to fail on that baseline. It is a deliberately blocking acceptance gate, not a test that declares the known limitation a pass.

The process-mode MI-to-MU carrier is Queue Fabric loopback sockets. The emulator models XTP upstream links; neither gate qualifies native cross-MU XTP. Native G6 H3 remains open until the actual forwarder carries named sessions across MUs, with authenticated matching durable replies and no app fallback.

Local r13938: the relay test translates with rexxc; bash -n on the runner succeeds. Full execution requires the estate dependency closure on the build host. No live deployment or modification of the emulator package.
