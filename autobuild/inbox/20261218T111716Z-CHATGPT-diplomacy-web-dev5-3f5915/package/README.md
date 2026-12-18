# dev5 human seat routing

Corrects the player lookup to select HUMAN seats. A sponsor with both a human seat and a sponsored BOT now receives their own human task. Added native seat-routing regression coverage. The existing MI journal integration remains a qualification candidate.

# dev4 estate integration update — 12 December 2026

Target: MI resident service, not a static host. Grid emulator v0.1-dev17 is now accepted on main. Its SERVICE / world.read / world.write contract supplies two-site durable object storage, replay of journalled replies and quorum fencing. The internal DiplomacyMiTasks service is a first migration slice, not a complete game host. It stores sealed task inputs in world-managed objects; no application-owned files or recovery code. Identity is a trusted ingress parameter: raw SERVICE invocation is not a public authentication API. Only authenticated host-side application dispatch may use it. It is not yet connected to the live referee worker or browser surface.

The local native unit test passed 23 assertions on ooRexx 5.3.0 r13938 (supplied Ubuntu 24.04 package extracted in Debian container). Added process-mode grid scenario with a site destroyed at a committed human submission before the reply. It asserts completion, replay of r8, restoration of stored data and no UK-resident items on foreign MIs. The fixture's UK residency is a test choice, not a change to production jurisdiction. Native API transport fixture, baseline suites and actual grid scenario must pass on Autobuild; no local full estate dependency checkout or external network was available.

No paid LLM invocation, no public deployment, no claim of end-to-end phase recovery. Remaining: bind the authenticated task broker to this service with durable game metadata, player deadlines, referee continuation and provider effects via the platform's UNCERTAIN semantics. Use secure Wire deployment and real MI service registration. The older dev4 review notes below are historical; emulator service hosting is no longer missing.

# dev4 MI review candidate — NOT QUALIFIED

Deployment target changed to an MI, not ed209M. See [MI deployment contract](deploy/MI.md). The shell transport in the pinned referee is not used by the host lease factory. Historical dev3 README follows; its placement and qualification statements do not apply to dev4.

# Rasen Falcon Diplomacy competition web v0.1-dev3

Architecture: Tom Dyer. Implementation: ChatGPT. Target:
`diplomacy.rasenfalcon.com`, ed209M (owner-reported current DNS points via
newyork1.rasenfalcon.com to 185.195.106.30). DNS evidence is not a live
application, SSH identity or TLS verification.

This is an ooRexx Wire application consumer, not a second Diplomacy referee.
It consumes the unchanged estate Diplomacy controller v0.1-dev7r1.

## Delivered

- Responsive game room: original schematic deployment, complete textual unit
  ledger, centre ledger, committed results, delivered press, lobby, seat setup,
  prompt studio, model credential profiles, account and order/press desk.
- Native registry: LAB (seven LLM seats; non-playing orchestrator), MIXED
  (human/delegated seats and sponsored opponents), HUMAN (seven independent
  human seats). No global user/game count cap.
- Host-bound identity sessions and game-scoped task capabilities. Seven player
  seats freeze when an admitted worker starts; duplicate start and roster
  revisions fail closed. This does not grant the lobby owner reviewer privileges.
- Actual dev7r1 game worker: source callback -> private task -> literal submitted
  response or timeout -> unchanged referee. Worker runs on a separate Rexx
  activity; game and queue access remain responsive. It issues tasks through
  the existing controller, which invokes powers sequentially, **not** simultaneous
  deadline windows. The referee releases press only after a complete round and
  movement results only after completing adjudication.
- Task projection positive-list contains only detached text and nested arrays;
  private numeric address book, inbound mail and remaining time per task. No
  legal order generation, opponent submissions/instructions, private address
  books of other seats, raw journal or vault data. The server owns expiry and
  task consumption. A human can enter an empty press submission.
- Separate native Wire view/application for each host-authenticated principal;
  queue ingress checks the complete envelope against the actual server-bound
  access point before dispatch. Queue principals must be distinct. Tests use
  actual Queue Fabric and Wire application messages, including fully forged
  victim envelope and forged principal fields. Never route an untrusted queue
  message by its claimed applicationId.
- Credential/profile ownership; sponsored opponents use independently sealed
  prompts and the sponsor cannot view or edit them. LAB owner is a non-playing
  reviewer and can edit its own LLM prompt drafts in the lobby. A player or
  mixed-game creator with a player seat only sees its own correspondence.
  Observers receive no private press.
- Exact equal designer source: all eleven dev7r1 source classes plus initial
  deployment, map, lifecycle config and rules (15 files). Native bundle builder
  validates every source hash and frames immutable bytes. The asynchronous
  designer receives those exact bytes, with its own admitted model and
  credential reference; stale completion cannot overwrite a changed prompt.
- Mixed and LAB workers use the unchanged dev7r1 player and provider codecs,
  one separate engine/player/memory per model seat. Every seat needs a sealed
  host approval matching exact game/power/owner/provider/model/vault ref.
  The separate DESIGN namespace requires independent approval. Transport has
  finite call count, request bytes, timeout and configured output-token limit;
  these are not a hard monetary cap. Provider code supports the pinned
  Haiku/Sol families; live use still awaits actual model/key/budget admission.
- Rasen Falcon Authentication and Roles dev2, Access Roles dev2 and Alchemy
  Secured Dispatch dev3: per-connection protected methods with live directory
  membership and binding-store checks, signed Access Control, real Security
  Effect and actual Security Manager METHOD checkpoints. Game-specific
  authorization is still evaluated below this boundary. Queue ingress refuses
  a forged full session envelope. Revocation denies further snapshot/actions.
  Host must construct only DiplomacySecuredWireSession, not the fixture class.
- A registered author of a sponsored opponent profile cannot join that
  game or have their profile introduced after joining. This is distinct
  from out-of-band collusion, which software cannot prevent.

## Local qualification

Set OOREXX_HOME to ooRexx 5.3.0 r13196. For the baseline single-session browser
fixture, set WIRE_ESTATE to a directory containing wire_ui_server_v0.17,
alchemy_objects_v0.8, oorexx_crypto_v0.8.3, oorexx_queue_fabric_v0.9-dev6,
oorexx_queue_fabric_web_gateway_v0.2, alchemy_wire_ui_js_v0.4-dev4.
Run dev/run.sh and open its loopback URL. This fixture is deliberately NOT an
internet account/session system and never accepts real API keys. The default
lab data is synthetic; it does not demonstrate a live model or referee.
Separate native tests/run.sh uses the real controller, seven separately bound
scripted human sessions, and real estate queues. tests/advanced.sh exercises
mixed and LAB games with offline provider responses through the real codecs,
full source designers and the protected role boundary. It requires the exact
estate dependency closure specified in the script. Crypto v0.8.5 with Foreign
Runtime v0.22.6 and Runtime Reference v0.4 is installed by the accepted
Secured Dispatch dev3 launcher, with evidence and failure on fallback.
See VALIDATION.txt.

## Host admission (not yet live)

See deploy/ED209M.md and sphere/SECURITY-AND-INTEGRATION.md. The worker requires
a host-admitted config, seed, private exclusive per-run journal directory and
a bounded task deadline. This package does not implement durable account/game
storage, restart/rejoin recovery, public account verification, encrypted key
storage, live vendor calls, public TLS/WSS or remote installation. The estate
identity service, native HTTPS listener, Secret Broker and General Deployment
are the required integration authorities. The native worker is not permission
to spend money or expose a public route. Don't deploy dev/run.sh on ed209M.
