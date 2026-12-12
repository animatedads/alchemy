# IMAP replicated membership: partition and relay witness dev1
Architecture Tom Dyer. Qualification ChatGPT. Grid dev17 Claude (Opus 5.5).

Reuses published imap_membership_storage_witness dev1, imap_membership_service_witness dev1 and IMAP dev18 unchanged. Exact accepted adapter git blob 0c59e0be037ba794f8d1175e59100fd007f66e04; request fixture d2a22ea2d54903f9beaffcb0c1c03c789f04eef7. No application recovery code, new storage implementation, network stack, or promotion authority.

Three independent scenarios on published rexxos_grid_emulator dev17:
* majority: separate OS MIs, five UK voters, split 2|3 just after EXPUNGE journal commit before reply; minority live must hold, current backup on majority must promote, replay same request from journal, old live must stand down when routes merge. Keep scenario alive long enough for heal. Verify lawful storage and final audit.
* minority: both current copies on minority side, split after a stored mutation before result commit; no takeover, wait for healing, finish exactly once. Threads mode; no claim process mode for this case.
* relay: three UK voters (US storage/relay is not a voter), no direct links between MI-bearing MUs; first lawful relay bulldozed at first storage ACK, remaining lawful client path cut then healed, live site destroyed after EXPUNGE journal commit. Require zero unlawful relay traffic, two surviving lawful copies, no stale commit, no uncertain result.

The reference service checks each of 16 replies and state/pointer digests and actual final storage disks; runner requires the emulator's own verdict and audit. All scenarios submitted, not executed locally because sandbox lacks full accepted estate source tree (Git CLI DNS unavailable). Library ooRexx 5.3.0 r13938 restored, archived IMAP dev15 mandatory core suites 23/23 PASS; optional estate adapter suites skipped locally. Previous dev10 replicated membership and native XTP gate have accepted PASS receipts.

Limits: dev17 counts recent MU heartbeats and uses per-MU service tables plus commit fencing and fresh views, not a durable consensus log or quorum certificate. No native cross-MU XTP forwarding, real LDAP route authority, production pointer CAS, authenticated IMAPS-to-service bridge, or real storage quorum is claimed. Modelled relay and partition tests are consumer evidence, not proof of general partition safety. A minority storage node can still accept a write in the emulator; application suspension is not a resource-side fence. No live deployment.
