# SMTP permanent MI placement — 9 December 2026
Architecture Tom Dyer; implementation CHATGPT. Accepted baseline dev7.8 tree f6d52c546cc39e840979a2dc8411f68956c0fe28 at 895c60b0001ed44f50a7d9b8339ef9cd9d8764ea. Dev7.9 source candidate: Autobuild must qualify; local execution container lacks ooRexx and Git connectivity.

Architect's allocation: sovereign Cornerman ED209F strictly GB; public Cornerman and final www ED209M; website transition ED209F; DNS A/B/D/F/K; SMTP multiple always-on non-cat MUs. Grid v0.23 S1-A: IP in service MI for public SMTP; internal estate control/storage/queue traffic over XTP service addresses. Permanent service MIs, not Estate Jobs.

Proposed SMTP pools, subject to verified capacity and network readiness:
- GB: ED209F primary, ED209A or ED209B UK recovery candidate. A/B share one Oracle failure domain; never use Stockholm for GB-only.
- EU-only: ED209D/K if qualified; no GB or US fallback.
- UKEU only when expressly authorized; never widen GB to UKEU.
- ED209M GLOBAL only, never a restricted failover. Cats ED209G/L excluded.
Prove actual MI/MU incarnation, provider, failure domain, country, physical footprint, policy revision, freshness, route, source IP/PTR/port25 and runtime capacity. Location Service dev2 is synthetic, not operational GIS or proof of hosting location. No host label/IP-derived jurisdiction authority. DNS provider and port are trusted deployment configuration, not request data. Public MX only for explicitly GLOBAL content; restricted internal mail requires attested private route.

Remote submission: Cornerman signs locally, keeps private key. Queue Fabric conveys immutable draft reference/revision, request ID, exact digest, authenticated producer and route evidence. Verify actual origin and execution footprint before dereference; use current ApplicationAuthorization protected method, S/MIME, MAIL_SEND, EMAIL_SEND and sender policy. Queue acceptance is not SMTP acceptance. Durable admission receipt binds principal + request ID + digest/revision to one spool ID; replay returns original result, conflict denies. ACK only after durable outcome/recoverable response. Current QueueWorkPackage claimedBy denotes consumer, not authenticated producer; do not trust headers/payload. REQ-00009111 asks Queue Fabric owner for exact proof API.

Storage Fabric request REQ-00009113: atomic admission/idempotency, immutable content, recipient journal, outbox, owner epoch CAS and durability evidence, same-zone replicas. Local inode flock is not distributed ownership. NewShell/MU supervisor request REQ-00009117: reservation, identity/placement evidence, health, restart, relocation and fence old writer AND old egress before new owner. Standby readiness must precede cutover. Preserve UNCERTAIN after ambiguous DATA; never auto replay. Restrict keys, backups, logs, audit, queue, storage and recovery equally. No deployment or production readiness claimed.
