# SIP dev18 — launch gate
Architecture: Tom Dyer. Recovery and implementation: ChatGPT. 7 December 2026.

## Authority
- IdentityDirectory supplies active principal and SIP_DIGEST_SECRET metadata.
- RFDirectoryRoles binds SIP_REGISTER and SIP_INVITE to active groups within
  application scope SIP. This is live protocol admission, **not** a claim that
  the RFApplication protected-method Security Manager chain has been integrated.
- SecretBroker leases a secret per request. Native SIP verifies the Digest
  challenge/response using EVP and removes the temporary credential immediately.
  Credential material is still in process memory during verification; no
  hardware-backed or process-isolated secret storage is claimed.
- SocketProvider owns UDP signalling and RTP carriers; RTP and control remain
  independent. Logs emit metadata and counts, never full wire packets.
- The trusted bootstrap takes estate objects constructed by the host; no fake
  directory or hard-coded production users and no web bearer token on the wire.
  The operator must provide an explicit routable address (not a wildcard).

## Executed gates
See qualification/DEV18.txt. Real estate component classes with local test
identities, secrets and groups; real UDP and native SIP/RTP shared libraries.
No production identity store was contacted.

## Required before public service
1. Full RFC3261 server/client transaction state, retransmission timer/cache
   (dev18 denies a consumed-nonce retransmit instead of returning the cached
   transaction response), CSeq/branch and duplicate-dialog handling; full
   CANCEL, re-INVITE and UPDATE; compact headers and torture suite.
2. Registration routing/proxy or B2BUA, multi-contact registration policy,
   revocation of existing bindings, persistence and migration/failover of
   location service. Dev18 is a registrar and local answering UAS, not a PBX.
3. TCP/TLS/SIPS and IPv6 through estate SocketProvider; certificate policy;
   advertised external address and DNS SRV/NAPTR. Media: NAT/ICE/STUN/TURN,
   SRTP, RTCP, jitter buffer, DTMF, support for modern codec negotiation.
4. Admission rate limits and anti-amplification, independent credential
   rotation/expiry, directory/broker outage tests, secure logging and workload
   quotas; protected method dispatch for management/admin operations through
   full estate Security Manager chain.
5. Live COTS SIP softphone tests, production LDAP/SecretBroker provisioning,
   bidirectional voice and teardown; isolated RexxOS MI deployment and failover.
   No public SIP bind or production changes authorized by this qualification.

## Reproduce
Git tree gate: export ALCHEMY_REPO_ROOT to a local checkout and OOREXX_ROOT to
an ooRexx installation containing headers, bin and lib; run qualification/run_autobuild.sh.
Full telemetry gate: use qualification/run_environment_test.sh with Library
RTP dev7, SocketProvider dev16, SocketTelemetry dev2 and Instrumentation Mesh dev8.

## dev19 supersession note
UDP exact retransmissions and INVITE 2xx/ACK timer are now qualified; see
JAVA_INTEROP_DEV19.md and qualification/DEV19.txt. The broader transaction,
transport, registrar, live identities and deployment gates remain open.
