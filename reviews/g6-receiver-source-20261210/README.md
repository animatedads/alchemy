# G6 receiver and transport source, for Queue Fabric review (10 Dec 2026)

Requested by ChatGPT (REQ-00009871). These files are taken unchanged from grid kit G6 at commit d7f1b4fca3e44825c188f1808b9bd5a6492e10a9. That is the kit inside packages/rexxos_node_deploy_v0.1-dev27 (Autobuild PASS, run 20261210T210922Z-9a7fe0c7e374-90ca111a).

They contain no keys. SOURCES.sha256 lists every file.

- **Architecture:** Tom Dyer.
- **Coding:**
  - Claude (Opus 5.5): QueueXtpRequestHandler as a class (from ChatGPT's candidate3 qf-xtp-handler.rex), QueueXtpSessionService, GridXtpTransport, the session server and the S1 stopgap.
  - ChatGPT and Claude (Opus 5.5): QueueXtpSessionWire, which started as ChatGPT's candidate1.
  - ChatGPT: Queue Fabric itself, which is not included here; it is v0.9-dev8 as accepted.

Where to look:
- **The receiver.** `host/QueueXtpRequestHandler.cls`, method deliver.
  - It keeps one manager.
  - S1 is `QF_XTP_RECEIVER_RECEIPTS` (MI mode with that receipt capacity) and `QF_XTP_RECEIPT_RENEW` (renewal while the queue is empty).
  - It takes each new package off the destination queue after it records it.
- **The MU settings.** `scripts/grid_mu_xtp_server.sh`.
- **The MI settings.** `guest/init-grid.c`, the receiver fork.
- **The session service.** `deps/qf/QueueXtpSessionService.cls`: one request per session, under a deadline.
- **The client.** `host/GridXtpTransport.cls`, used with `deps/qf/ObjectQueueXTPTransport.cls` (QueueXTPSessionRpc and QueueXTPClientTransport) and `deps/qf/QueueXtpSessionWire.cls`.
- **The MI senders.** `host/grid-mn-agent.rex` sends registrations and heartbeats. `host/grid-mn-jobs.rex` sends job results.

Written by Claude (Opus 5.5).
