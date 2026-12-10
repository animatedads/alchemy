# MI deployment contract — dev4 review candidate, 10 December 2026

Architecture: Tom Dyer. Implementation: ChatGPT, diplomacy-web lane.

Owner direction supersedes dev3's ed209M placement: diplomacy.rasenfalcon.com
is a stable public service, with its application executing on an MI. Neither
ed209M nor a fixed IP is an application placement contract. The estate HTTPS
edge, authenticated Wire access point, XTP/Queue Fabric service resolution,
LDAP, and placement are platform-owned. No Node fixture or shell process is
a deployment candidate. Existing DNS/HTTPS listeners remain untouched.

## Changed in this candidate

The runner's host lease factory now requires an explicit API port, route
requirement and origin MI identity, and creates DiplomacyApiTransport rather
than DiplomacyCurlTransport. The old referee package remains untouched.
The transport uses exact Messages/Responses endpoints, Secret Broker leases,
bounded response bytes, no redirects and no shell; native composition uses
ApiClient v0.4.1 and ApiHttpsTransport with an injected connector and egress
session manager. Host must configure the accepted ApiSocketProviderConnector
with authenticated selected-route admission; no implicit RxSock fallback.
HTTP/1.1 selected initially; IO timeout is not an end-to-end deadline.
The app does not claim that country selection alone establishes lawful
external processing: provider disclosure/retention and residency need
separate policy approval. No external calls are authorized.

## Service and recovery acceptance

* Service registration: proposed logical name DIPLOMACY.WEB; exact service
  registry contract pending grid owner REQ-00009575. MU owns placement;
  service runs on one live MI; spare in separate permitted site, no work
  on spare before promotion. Do not bind application state to ed209M.
* Place durable registry, profiles, sealed input, private press, operator audit,
  call budget and game journals on zone-admitted platform Storage/Memory Fabric.
  Do not implement private replication or serialize raw API keys.
* In process-mode emulator, use independent HTTPS/Wire sessions; submit
  deterministic seven-human and mixed offline games. Compare complete canonical
  DIPLOG|3 journal byte-for-byte to undisturbed run, including INBOX_ORDER,
  and run accepted dev7r1 tools/game.rex replay against recovered journal.
* Kill live MI after accepted human submission before acknowledgement; reconnect
  through the same service, recover the sealed task, reject duplicate/foreign
  submissions, no additional order or press. Test loss during press round;
  no premature delivery; no observer reads of private correspondence.
* Kill live MI after model dispatch before response and after response before
  referee commit; replay committed result without another paid call. A lost
  response with uncertain vendor execution must suspend/reconcile, not resubmit.
  Local request ID is NOT durable idempotence; no guarantee against duplicate
  vendor billing is claimed. Partial replay seam requested REQ-00009581.
* Kill a whole site, verify lawful promotion and new lawful backup, no stale
  epoch effects, no data outside the admitted zone. With no lawful replica,
  suspend; resume only after authority restores a lawful protection level.
* Renew LDAP and role binding on reconnection; no cached private snapshots,
  no raw journal served. Require signed method security and Foreign Runtime
  native crypto on live and spare. Test wrong-role and stale session after move.

The published emulator dev2 README explicitly lacks service hosting examples
beyond finite JOB parts, and states no quorum yet. The dev6 sphere describes
durable create-only jobs and a bulldozer test; it is not qualification of a
long-lived Wire service, real XTP, or paid-call recovery. The service interface
and exact dev6+ source were requested from the owner. No production activation,
paid API, end-to-end timeout, TLS/WSS or MI failover test has been executed.

Prior dev3 qualification remains baseline only. Run tests/mi-transport.sh and
both baseline test suites under pinned ooRexx r13196 before submission.
This branch intentionally has no MANIFEST.sha256 or READY marker; generate a
fresh manifest only after native qualification.
