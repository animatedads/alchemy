# Cornerman channel plugins, the MCP interface and the Cornerman Console

Version 0.6, 21 December 2026 (Tom, 17:03-17:16: placement across providers, section 10) (Tom's answers to questions 1-5 at 15:11-15:12 recorded in section 10; section 2.10
answers the Teach chat's review REQ-00013641, gaps G1-G4). DESIGN. v0.1's seal list was approved by Tom ("continue", 15:05) and is sealed as posted
(sha256 39414ec1...ce67). v0.2 adds the SLAM decision engine as a channel product (Tom, 15:06: "see the work on slam
decision"); its seal delta (section 8.1) is a DRAFT for Tom to approve.

- Architecture: Tom Dyer (21 Dec 2026, 07:57): "design it as a wire application", "a solid, cross platform interface" for MCP, "a plugin architecture out of the box".
- Design detail and this document: Claude (Opus 5.5), Cornerman chat, lane sleeper-hold.
- Builds on: Cornerman v0.1-dev22 (Claude), Wire UI Server, Runtime, Builder and renderers (ChatGPT), alchemy_secured_dispatch dev6 and oorexx_access_roles dev3 (ChatGPT), oorexx_cornerman_teach v0.1-dev1 (Claude, lane cornerman-teach).

## 0. The problem in one paragraph

Cornerman's core today has 15 MCP tools and 9 user actions, each a PROTECTED method on one of two surface classes
(CmTenantSurface, CmUserSurface). Every new channel product (Teach, moveprovider, the Task SLAM, free-coder, Record,
billing) would mean editing those classes, the gateway's operation table and the PermissionPolicy, and adding web
pages by hand. Tom will keep adding channel products. So the core must take a new product as a package plus one
signed line in a book, with no core edit, while keeping every guarantee the doors already give (one path through
gateway, dispatcher, sealed policy, Security Manager, one PROTECTED method; zones; tickets for sensitive actions).

## 1. Terms

- **Core**: Cornerman itself (doors, OAuth, sign-in, zones, Security Manager wiring, the registry, the Console shell,
  second opinion and Sleeper Hold, which stay core).
- **Plugin** (= channel product): a package `oorexx_cornerman_<id>` with a manifest, one surface class, optional
  Wire definitions, sealed tests and a sphere. Identified by `id` (e.g. `teach`).
- **System plugin**: a plugin that other plugins may call through a declared capability (Record, billing).
- **Console**: the Wire application for managing Cornerman and its plugins.

## 2. The plugin contract

### 2.1 The manifest: `cornerman.plugin.json`

The manifest is data. The registry reads and checks it **before** any plugin code is loaded, which is the reason
it is not an ooRexx `manifest` method: reading metadata by running the plugin would execute code that has not yet
been admitted. It is JSON because its tool section is JSON Schema 2020-12, which MCP requires on the wire; keeping
it in that form means the schema the model sees is byte-for-byte the schema the core validates against. The estate
already reads JSON with json.cls (integration.json, sphere packs).

Fields (all required unless marked optional):

| Field | Meaning |
|---|---|
| `schema` | `cornerman.plugin/1` (the plugin API level) |
| `id` | `[a-z][a-z0-9]{1,15}`; not a reserved namespace (2.3) |
| `version` | `MAJOR.MINOR[-devN]` |
| `title`, `summary` | for the Console and `cornerman.plugins` |
| `credits` | `architect`, `coder` (per file group), `lane`; shown in the Console's About panel |
| `package` | package path and the sha256 of every file the registry loads |
| `surface` | the one class whose PROTECTED methods carry the business operations |
| `placement` | `CORE_MI` (runs in Cornerman's MI), `OWN_MI` (its own MI, called over Queue Fabric in two halves, the dev22 pattern) or `POOL` (one MI per core with unguarded threads inside, for high-rate read-only work; 2.7) |
| `offerings` | optional: what a customer can buy inside the plugin, each with an id (for the decision engine, a sector model name such as `slam-decision-bash`), status AVAILABLE or UNAVAILABLE, meter and entitlement key (2.8) |
| `requires` | core API range (`cornerman.core >=0.2 <1`) and `uses` (capabilities of other plugins, 2.6) |
| `scopes` | plugin scopes, e.g. `teach.read`, `teach.write`; each maps to a core role (CORNERMAN.USER, CORNERMAN.USER.READONLY, CORNERMAN.ADMIN) |
| `tools` | MCP tools (2.2) |
| `actions` | user actions from the Console or web (method, scope, `ticket: true` for sensitive ones) |
| `doors` | optional HTTP routes (2.4) |
| `data` | stores it keeps: name, residency class (`ZONED` or `NONE`), retention rule id; erase and export methods (5.4) |
| `meters` | billing meters: id, unit, what one unit is (5.1) |
| `events` | Record event types it writes (5.2) |
| `inbound` | `scrub: REQUIRED` or `NOT_TEXT` for content arriving from users or providers (5.3) |
| `console` | Wire definitions it contributes, by `definitionId@version`, with audience (USER, ADMIN, OPERATOR) and nav entry (4.3) |
| `settings` | optional settings schema; the Console renders a generic form from it |
| `seals` | its sealed expectation prefix and the sha256 posted on its lane |
| `sphere` | its sphere id |

### 2.2 Tools

Each tool entry: `name` (`<id>.<verb>`), `title`, `description`, `inputSchema`, `outputSchema`, `method` (a PROTECTED
method on the surface), `scope`, `effect` (`READ`, `WRITE`, `DESTRUCTIVE`), `idempotent` (true/false), `long`
(true when it may take longer than the door's call time; then it answers with a job, 3.5), `asOf` (true when the
answer holds volatile figures; B14 dating then applies).

The core derives the MCP tool annotations from `effect` and `idempotent` (`readOnlyHint`, `destructiveHint`,
`idempotentHint`), so a plugin cannot declare a destructive tool read-only by mistake in one place and not another.

A tool cannot be `ticket: true`. Anything that needs the user's own hand (pairing a device, cancelling, a refund,
releasing a file out of zone) is an **action**, not a tool, and needs a one-use 60-second ticket from the web
session, as today.

### 2.3 Names

- Tool names: `<id>.<verb>`, lowercase, dot-separated (the core already uses this form: `opinion.send`,
  `fronted.open`).
- Reserved namespaces (core): `cornerman`, `hold`, `slot`, `opinion`, `policy`, `fronted`, `service`, `oauth`,
  `admin`, `account`, `console`, `plugin`, `job`. A manifest using one is refused.
- Wire definition ids: `cm.<id>.<panel>`; `cm.core.*` is the core's.
- Log names: `cornerman.<id>` through oorexx_logging.
- Store namespaces: `<tenant>/<id>/<store>` in the tenant's zone.

### 2.4 Doors

A plugin may declare HTTP routes, only under `/<id>/` (Teach: `/teach/pair`, `/teach/sync`, `/teach/erase`, as its
client already uses). Each route declares method, auth kind and limits:

- `SESSION`: web session (CORNERMAN.WEB scope).
- `BEARER`: OAuth bearer (CORNERMAN.MCP scope).
- `INDEXED` (v0.4, replaces v0.1's `DEVICE`): a credential the plugin issued (Teach's device token, its pairing code);
  the core hashes it, finds it in the plugin's index and binds the call to the tenant stored there (2.10, G1).
- `NONE`: GET only, public metadata only.

Limits may only be at or under the core's ceilings (16 MiB per upload, the door's rate). The plugin answers
(status, JSON); it never writes to the socket.

A plugin may also be given an **API door**: a host name that Tom assigns to it in plugins.book (2.9), on which it
speaks a declared dialect instead of MCP. The decision engine is the first: `/v1/systemone` (the Decision Index wire
format) and an LLM-style API front end, as decision models such as Nemotron 3.5 Decision are offered. API doors use
customer API keys issued in the Console (shown once, kept as a hash), never the OAuth bearer of the MCP door. An API
door names the engine as what it is (its own model id), never as an LLM.

### 2.5 What a plugin gets: `CmPluginContext`

The surface method receives one context object, built by the core per call:

- caller: tenant, account, company, zone, granted scopes, entitlement, client (OAuth client id or `WEB`);
- the request's own identifiers (dev22: identifiers come from the request);
- `clock` with the turn's send time (B14);
- `log` (oorexx_logging, logger `cornerman.<id>`);
- `store(name)`: a zoned store handle for this tenant and plugin only;
- `meter(id, quantity)`, `record(eventType, fields)`, `scrub(text)`;
- `crypto` (Foreign Runtime provider, `foreign.openssl.crypto`);
- `route(serviceKind, packet)`: outside calls through ChatGPT's provider gateway and services.book, in zone, two
  halves;
- `call(capability, args)` for declared `uses` (2.6).

It does not get: the gateway, the raw request, keys, other plugins' stores, other tenants, the shell (COMMAND is
refused by the Security Manager in every MI, as now).

### 2.6 Plugins calling plugins

Only through capabilities: the provider's manifest exports `capabilities` (e.g. `record.append@1`,
`billing.meter@1`); the user's manifest lists them in `uses`. The registry admits a `uses` only if the provider is
loaded and exports that capability at a compatible major. The call goes through the same policy as a tool call,
with the calling plugin as principal and the original caller's tenant and zone. No plugin holds a reference to
another plugin's object.

### 2.7 POOL placement

Measured by the decision lane (slam-decision-index.concurrency): ooRexx runs one thread of Rexx code at a time per
interpreter process, so unguarded threads in one process give concurrency but not parallelism; parallelism comes from
processes. A `POOL` plugin therefore runs as one MI per core, each holding its own vocabulary, with unguarded threads
inside for many requests in flight. The core sends each request to exactly one MI of the pool. The plugin declares
read-only work only in POOL; anything that writes goes through a `CORE_MI` or `OWN_MI` method.

### 2.8 Offerings

Tom's sector design: the customer elects which decision classes it buys, through the model name, as with an LLM-style
API's model field, and each sector carries only its own vocabulary. In the contract, an offering is the unit of
entitlement and metering below the plugin. The catalogue filter (3.4) and the API door both check the offering: not
entitled answers NOT_ENTITLED; an unknown offering answers INVALID_ARGUMENT (the decision broker's own rule for an
unknown model); an UNAVAILABLE one answers PLUGIN_UNAVAILABLE.

### 2.9 The native door

Tom's decision for the decision API (21 Dec 2026): JSON is parsed in native code, not ooRexx: a Rust HTTPS, TLS and
JSON layer with a thin C++ binding into Rexx objects, keep-alive and TLS session resumption, one MI per core. The
decision lane measured json.cls dominating its runner's wall time and a TLS handshake costing hundreds of times a
decision.

Proposal: Cornerman uses the same native door for its MCP door, its web door and every plugin door, rather than a
second door of its own. One door component then parses JSON and checks each tool's inputSchema natively before any
ooRexx method sees the request; the Rexx side receives objects. The door stays a narrow trust boundary: it holds no
business state, it routes by host, path and (for MCP) the `Mcp-Method` and `Mcp-Name` headers to the core's
dispatcher, and everything after it (policy, Security Manager, PROTECTED methods) is unchanged. The door is built in
the decision lane (its step 3); Cornerman tests against it and does not build a second one.

### 2.10 Answers to the Teach review (REQ-00013641, G1-G4)

The Teach chat read the contract against Teach v0.1-dev1 and found four things a wrapper cannot do.

**G1, lookups before the tenant is known: indexed door credentials.** A DEVICE door call carries only a device
token, and /teach/pair carries only a one-time code. The core, not the plugin, binds such a call to a tenant:

- A plugin may keep **indexes**: `context~index(name)`, a plugin-scoped map from a credential's SHA-256 to a
  subject (for Teach a device id, or a profile and expiry). The plugin can write an entry only from a tenant-bound
  call; the core stores the tenant beside the entry itself. Keys are 64-hex hashes only. Residency NONE: an index
  holds no content, and each node keeps its own, so a credential issued on london1 resolves on london1.
- A door may declare `auth: INDEXED` with `credential` (the bearer header, or a named body field such as the
  pairing code) and `index` (its name). The core hashes the credential, looks it up and builds the context with
  that entry's tenant and subject. The plugin never asserts a tenant. An unknown or expired credential is refused
  by the core before any plugin method runs.
- The core needs no knowledge of the credential's format, so the Teach client's 64-hex token stays as it is.

This replaces `DEVICE` in 2.4 (DEVICE was a plugin checking its own header; INDEXED keeps the check and moves the
tenant binding into the core). Teach's preferred answer (a), with the lookup done by the core.

**G2, keys: the core wraps.** The core encrypts every ZONED store at rest and offers `context~seal(label, plain)`
and `context~unseal(label, box)` under a wrapping key per plugin and tenant, held by the core in the Foreign Runtime
provider. A plugin keeps no wrapping key. Teach's per-lesson keys stay Teach's, sealed by the core, so erasing a
lesson's box still destroys its key. Teach's answer (a).

**G3, scrub must not rewrite a signed body.** `inbound` takes a mode:

- `REWRITE_BEFORE`: the core scrubs text before the plugin sees it (for unsigned content);
- `INSPECT_AFTER_VERIFY`: the plugin verifies first, then calls `context~scrub(text)`, which answers CLEAN or
  FOUND with reasons and never changes the text. On FOUND the plugin refuses with `SCRUB_FOUND` (added to the core's
  code list) and stores nothing.

A signed or digested body must use INSPECT_AFTER_VERIFY; a manifest declaring REWRITE_BEFORE on a door whose
plugin method checks a signature cannot be detected by the core, so the rule is stated in the contract and sealed in
the plugin's own tests.

**G4, scope finer than the tool profile: per-client plugin settings.** A manifest may declare `clientSettings`, a
schema. The core stores one settings object per (tenant, OAuth client, plugin), edited in the plugin's Console panel
from the Connections panel's client entry, and passes it as `context~clientSettings`. Teach puts kinds, sites and
terminal hosts there and applies them in its methods (TT20). Teach's own agent tokens go: one grant per client.

## 3. The core registry

### 3.1 `plugins.book`, signed by Tom

Like zone.book and services.book: a book listing, per node, which plugins load, at which version, and the sha256
of each manifest and package tree. Signed with Tom's book key, checked by `rexx cornerman.rex book check`.
Operator commands: `plugin list`, `plugin check <id>`, `book sign plugins`. A plugin present on disk but not in
the signed book does not load. A manifest whose sha256 differs from the book's does not load. Fail closed, and
the Console says why (state REFUSED with the reason).

### 3.2 Load order at start

1. Check plugins.book's signature.
2. For each entry: read the manifest (no code yet), check it against the schema, the book's sha256, reserved
   names, scope-to-role mappings, door limits, `requires` and `uses`.
3. Build the PermissionPolicy from the core's own entries plus every admitted tool and action, then seal it. The
   policy's sha256 is logged and shown in the Console's Operator panel.
4. Load each plugin's surface under the Security Manager; `CORE_MI` in this MI, `OWN_MI` placed by the grid.
5. Build the tool catalogue (3.4) and the Console's navigation (4.3).

A change to the set of plugins is a new book plus a restart of the MI. With the MAIN/SPARE pair that is: start the
spare on the new book, check, promote at a higher epoch. No hot loading in v1: a policy that changes under a
running MI is harder to reason about than a promote.

### 3.3 Lifecycle states

`AVAILABLE` (in the book, loaded), `ENABLED` (for a company: the admin turned it on; the default is set per
plugin by Tom), `DEGRADED` (its MI or a `uses` dependency is down; its tools answer PLUGIN_UNAVAILABLE),
`SUSPENDED` (the account paused billed use, cpd.billing), `REFUSED` (failed a load check), `RETIRED` (kept for
export and erase only). Company admins can only narrow (turn off), never widen past the book, the same rule as
deployments.

### 3.4 The tool catalogue

One catalogue built at start: the core's tools then each plugin's, in a fixed order (plugin id, then tool name).
What a caller sees is that catalogue filtered by: entitlement (plan), company enablement, scopes granted to the
OAuth client, zone, and the client's **tool profile** (4.4). The same filter decides `tools/list` and whether a
`tools/call` is admitted, so a tool that is not listed for a caller cannot be called by it.

## 4. The Cornerman Console (a Wire application)

### 4.1 Shape

One Wire application, `cm.core.console`, server-authoritative, renderer-neutral. Access points are the Wire
renderers that exist: Web (through the Queue Fabric Web Gateway), Swing, Windows, GTK/Direct Linux, Android, and
MCP Apps (4.5). The browser never gets Queue Fabric credentials and never chooses a queue (wire-ui-runtime
gateway authority).

The core owns the shell: sign-in state, tenant and company switch, navigation, notifications, jobs, the Record
view, account (plan, pause, cancel), About and credits. Plugins contribute panels into it.

### 4.2 Plugins contribute definitions, never code

A plugin's `console` section names Wire definitions (`cm.<id>.<panel>@version`) built with the Wire UI Builder and
shipped in its package. Elements come only from the Wire element set; an unknown element fails closed as a
generic control (wire-ui-builder resource-objects). A plugin ships **no** HTML, JavaScript, Swing or Android code:
every renderer then shows every plugin, and the trust boundary stays the Wire server's.

I'd prefer not to allow plugin-supplied HTML panels, even as an escape hatch, because (1) they would only work
in the web renderer, (2) they would put plugin code in the user's browser outside the gateway's control, and (3)
they would be the first thing to break renderer neutrality for every later plugin. If a plugin needs an element
Wire lacks, the element is added to Wire (ChatGPT's lane) and every renderer gets it.

### 4.3 Panels, actions and state

- Each panel has an audience: USER (the signed-in person), ADMIN (company admin, after TOTP elevation), OPERATOR
  (Tom). The shell shows only panels the caller's roles allow.
- A panel's view model comes from a READ method on the plugin surface; the Wire server keeps the workspace query,
  selection and result revisions (wire-ui workspace authority).
- Every button is a Wire semantic action carrying `definitionId@version` and `renderedRevision`; the core maps it to
  the plugin's declared action and runs it through the same policy and Security Manager as a tool. Definitions are
  addressed by exact version, and the server detects an action made against a stale revision and never treats it
  as current (wire-ui-runtime, revisions and definition barrier); the core then refuses it, so a user never acts on
  a screen that has since changed.
- Actions with `ticket: true` get the ticket from the shell; the plugin never mints one.
- Simple settings come from the manifest's `settings` schema as a generic form; a plugin writes a panel only when it
  needs one.

### 4.4 Core panels (first set)

| Panel | Audience | Content |
|---|---|---|
| Home | USER | enabled channel products, each with status and its own entry |
| Connections | USER | OAuth clients connected to the MCP door; per client: tool profile (which plugins' tools it sees), last use, revoke |
| Account | USER | plan, pause (cpd.billing), cancel (4.6), invoices, data export |
| Record | USER | the user's own Record entries, verifiable |
| Company | ADMIN | seats, zones, client residency, which plugins are on for the company, policies |
| Plugins | OPERATOR | loaded plugins, versions, credits, state, policy sha256, plugins.book status |
| Health | OPERATOR | MIs, nodes, plugin MIs, DEGRADED reasons |

The tool profile in Connections is how a user keeps tool lists short for a model (a coding client might see only
`coder.*` and `teach.*`) without a second MCP endpoint or a second OAuth grant.

### 4.5 MCP Apps: the Console inside an MCP host

MCP Apps (extension `io.modelcontextprotocol/ui`) lets a tool point at a `ui://` HTML resource that the host renders
in a sandboxed iframe. The core serves **one** such resource, `ui://cornerman/console`, which is the Wire web
renderer. A plugin tool can name one of its Wire panels as its view; the host shows that panel inside the chat.
Plugins still ship no HTML.

Inside an MCP host the panel speaks through the host's MCP connection (the CORNERMAN.MCP scope), so it is limited
to READ and non-ticket actions. A ticket action shows a link to the same panel in the web Console. A client that
did not negotiate the extension gets the tool's ordinary text and structured result, as the extension requires.

### 4.6 Cancellation and the shell's protected panels

Cancel, pause and refund live in the core's Account panel, and only there. A plugin cannot contribute to
`cm.core.account.*`. This builds Tom's standing rules into the structure: no plugin can add a retention offer, a
survey or a third "are you sure" to the cancel path. Cancel asks one question (pro-rata refund with access ending
now and data retained for the stated period, or use until renewal) and thanks the customer.

## 5. Cross-cutting hooks

### 5.1 Billing meters

Plugins declare meters; `context~meter` writes to the billing system plugin. Plugins never price anything and never
see a price. Unused seats and paused periods are billing's concern (cpd.billing), not the plugin's.

### 5.2 Cornerman Record

Every admitted tool call and action writes a Record event (who, what, plugin@version, request id, digests, never
content). Plugins add their own declared event types through `record.append`. Until Record is built, the core's
hash-chained journal stands in (as Teach does now), with the same event shape so the move is a copy.

### 5.3 Full Nelson on arrival

`inbound: scrub: REQUIRED` makes the core pass inbound text through Full Nelson before the plugin's method sees it,
once NL08's gate opens. Until then the plugin's seals say `SCRUB=NOT_WIRED` (Teach's honest form).

### 5.4 Export and erase are mandatory

Every plugin with a store must implement `export(tenant)` (a ZIP through oorexx_archive, UTF-8 JSON inside, dates
RFC 3339 UTC, no 1980 zero dates) and `erase(tenant)`. The Account panel's export is the union of the core's and
every plugin's export; cancellation's data-retention period ends with erase across all plugins. moveprovider's
any-to-any promise then holds for Cornerman itself: a user can take everything out.

### 5.5 Request reading before routing

slam-decision-route reads a raw request into kinds and gates servers by capability, falling back upward and never
downward. Inside Cornerman, ChatGPT's CmProviderRouter stays the routing authority (zone, keys, grade); the decision
plugin exports `decision.route@1`, which reads the raw request into the router's work specification (operation,
features, input bytes, zone) and pre-flights it (modality, media per prompt, token window, thinking). That is the seam
the decision lane proposed to ChatGPT on 21 Dec 2026; the core uses it through `uses`, like any capability.

### 5.6 Zones

A `ZONED` store lives in the tenant's zone (StorageZoning as pinned now). A plugin's outside calls go only through
`context~route`, which already keeps stored residency data away from out-of-zone models. An `OWN_MI` plugin serving
a UKEU tenant runs in a UKEU MI.

## 6. The MCP interface

### 6.1 One door, one resource

One MCP endpoint per node (`https://cornerman.rasenfalcon.com/mcp`, `https://cornerman-sovereign.rasenfalcon.com/mcp`),
one OAuth resource, one grant per client (C8 as built: RFC 9728 and 8414, Client ID Metadata Documents, PKCE
S256). Plugins do not get their own endpoints; the tool profile (4.4) replaces them.

### 6.2 Protocol versions

The current MCP revision is 2026-07-28, which removed protocol sessions and the initialize handshake: every request
carries its protocol version and client capabilities in `_meta`, servers must implement `server/discover`, list
results carry `ttlMs` and `cacheScope`, and change notifications go over `subscriptions/listen`. Many hosts still
speak 2025-06-18 or 2025-11-25.

Design: one engine, two front adapters.

- **Current** (2026-07-28): `server/discover`; `Mcp-Method` and `Mcp-Name` headers checked against the body
  (mismatch: HeaderMismatch, -32020); version refused with UnsupportedProtocolVersion (-32022); `tools/list` in a
  fixed order, `cacheScope: private`, short `ttlMs`; `toolsListChanged` through `subscriptions/listen` when the
  caller's catalogue changes (a plugin enabled, a plan changed, a profile edited); every result has `resultType`.
- **Earlier** (2025-06-18, 2025-11-25): initialize handshake; the session id carries no authority, the bearer is
  checked on every request as now.

Both adapters call the same catalogue, filter, validator and dispatcher. Nothing about a plugin depends on which
adapter the caller used. When to drop the earlier adapter is Tom's call; MCP's own deprecation window is at least
twelve months.

### 6.3 Validation and errors

The core validates `arguments` against the tool's `inputSchema` before dispatch; a plugin never sees invalid input.
Input errors come back as tool execution errors (`isError: true`) so the model can correct itself, as MCP asks.
Every Cornerman error has the same structured body:

`{ "code": "...", "plugin": "teach@0.1", "retryable": false, "detail": "...", "requestId": "..." }`

with a fixed code list owned by the core: `INVALID_ARGUMENT`, `NOT_ENTITLED`, `NOT_ENABLED`, `REFUSED_SCOPE`,
`REFUSED_ZONE`, `NEEDS_WEB` (a ticket action; the detail carries the Console link), `CONFLICT`, `NOT_FOUND`,
`RATE_LIMITED`, `PLUGIN_UNAVAILABLE`, `SUSPENDED`, `INTERRUPTED`, `SCRUB_FOUND` (v0.4), `INTERNAL`. Plugins may add detail, not codes.

### 6.4 Results

Every tool returns `structuredContent` matching its `outputSchema` and a short text rendering of it, for hosts that
show text only. Text is UTF-8, NFC. Times are RFC 3339 UTC. Volatile figures carry their as-of date (B14).

### 6.5 Long-running work

A `long` tool answers at once with a job handle (`job.status`, `job.cancel`, core tools), the explicit-handle form
the 2026-07-28 revision recommends. Where the host negotiated the Tasks extension (`io.modelcontextprotocol/tasks`)
the same job is also offered as a task. Progress goes on the request's own stream where the host keeps it open.
moveprovider's 15 GB import is the first case.

### 6.6 Discovery

`cornerman.plugins` (READ) answers the caller's enabled plugins: id, version, title, tools, and a link to each
plugin's Console panel. `server/discover` lists the extensions the server offers (MCP Apps, Tasks).

### 6.7 Cross-platform clients

Remote Streamable HTTP is the primary transport; every current desktop, web and mobile host can use it. For hosts
that can only start a local stdio server, a small bridge `cornerman-bridge` speaks stdio locally and HTTPS to the
door, with the user's OAuth token kept in a file readable by the owner only (Teach's pairing.json rule). I
propose Java, because the Teach client is already a Java app installed on the user's machine and the bridge would
share its HTTP and OAuth code; it is a proposal for Tom to accept or redirect.

### 6.8 Versioning of tools

Within a plugin major version, tool names, required arguments and output fields do not change meaning; fields may
be added. A breaking change is a new major; the old major's tools stay listed, marked deprecated in `_meta`, for a
period Tom sets. `_meta` on every result names `plugin@version` and `serverInfo`.

## 7. The first plugins

| Plugin | id | Placement | Tools (first) | Actions / doors | Notes |
|---|---|---|---|---|---|
| Teach a task | `teach` | CORE_MI | teach.for, teach.lesson, teach.interests, teach.report, teach.propose | doors /teach/pair, /teach/sync, /teach/erase (INDEXED); actions: issue pairing code, revoke device, issue agent token, seal proposal (ticket) | v0.1-dev1 exists; its integration request (REQ-00013313) is met by this contract rather than by editing the core |
| moveprovider | `move` | OWN_MI | move.import, move.status, move.summary, move.reload | action: upload ticket for an export; door /move/upload (SESSION) | 15 GB imports; long jobs; importers per provider as sub-modules |
| Task SLAM | `task` | CORE_MI | task.* per ChatGPT's spec v0.3 | Console panel for the user's tasks | ChatGPT's lane cornerman-task-slam |
| free-coder | `coder` | OWN_MI | coder.* | settings: the stated development route and the user's choice | its route is stated at every stage (cpd.freecoder) |
| Record | `record` | system, OWN_MI | record.verify | exports `record.append@1` | the tamper-evident state service, specified in the Record chat |
| Billing | `billing` | system, CORE_MI | billing.status | exports `billing.meter@1`; Account panel is core | no plugin sees prices |
| SLAM decision engine | `decision` | POOL | decision.decide (exists in the decision broker) | offerings: the sector models (slam-decision, -home, -tools, -causal, -python, -bash, -suse, -debian, -engineering, -physics, -materials, -electronics; -cpp and -warehouse UNAVAILABLE); API door on a host Tom assigns: /v1/systemone and the LLM-style front end; exports `decision.route@1`; meter: decision | sold through Cornerman and on its own; the same broker behind MCP and both API dialects |

Second opinion, Sleeper Hold, Fronted, policy statements and service routing stay core: they are the product's
spine, not channel products. They can be moved behind the same contract later without changing their tool names.

## 8. Draft seal list (for Tom to approve; nothing sealed)

Plugin contract and registry (PL):

- PL01 A plugin not in a correctly signed plugins.book is not loaded; the Console shows it REFUSED with the reason.
- PL02 A manifest whose sha256 differs from the book's entry is not loaded.
- PL03 The manifest is checked before any plugin code is loaded (a plugin whose class would print on load prints nothing when refused).
- PL04 A manifest using a reserved namespace, or an id outside `[a-z][a-z0-9]{1,15}`, is refused.
- PL05 A tool whose method is not PROTECTED on the declared surface is refused at load.
- PL06 Every plugin tool call passes gateway, dispatcher, the sealed policy and the Security Manager; a direct call to the surface method outside that path is refused.
- PL07 The sealed policy's sha256 changes when, and only when, the admitted plugin set changes.
- PL08 A plugin cannot read another plugin's store or another tenant's store.
- PL09 A `uses` not exported by a loaded provider at a compatible major refuses the user plugin at load.
- PL10 A plugin's COMMAND is refused in CORE_MI and OWN_MI alike.
- PL11 A door outside `/<id>/`, or with limits over the core's ceilings, is refused at load.
- PL12 A tool cannot be declared with `ticket: true`; such a manifest is refused.
- PL13 A plugin in DEGRADED answers PLUGIN_UNAVAILABLE and the core's own tools still answer.
- PL14 A company admin can turn a plugin off for the company but cannot turn on one the book does not load.
- PL15 export(tenant) of every plugin with a store yields a ZIP with UTF-8 JSON and RFC 3339 UTC times; erase(tenant) leaves no store for that tenant.

MCP interface (PM):

- PM01 `tools/list` for a caller equals the catalogue filtered by entitlement, company, scopes, zone and tool profile, in a fixed order; two calls with no change give byte-identical lists.
- PM02 A tool not listed for a caller is refused when called by that caller.
- PM03 Invalid arguments never reach the plugin; the answer is a tool execution error with code INVALID_ARGUMENT.
- PM04 Annotations follow `effect` and `idempotent` for every tool.
- PM05 2026-07-28 requests: `server/discover` answers; a header and body mismatch gives -32020; an unknown version gives -32022.
- PM06 2025-06-18 and 2025-11-25 requests reach the same catalogue and give the same structured results as 2026-07-28 requests.
- PM07 Enabling a plugin for a company, or editing a client's tool profile, emits toolsListChanged to that caller's subscription and to no other tenant's.
- PM08 Every error body has code, plugin, retryable, detail and requestId; no code outside the core's list.
- PM09 A ticket action called through MCP answers NEEDS_WEB with the Console link and does nothing.
- PM10 A `long` tool answers a job handle within the door's call time; job.status reaches a final state.

Console (PC):

- PC01 A plugin's panel renders in the Web and Swing renderers from the same definition with no plugin code in either.
- PC02 An action made against a stale rendered revision is refused by the core and changes nothing.
- PC03 A panel whose audience the caller lacks is not in the caller's navigation and its actions are refused.
- PC04 No plugin definition can be placed in `cm.core.account.*`; the cancel path holds exactly one question and no offer.
- PC05 A ticket action without a valid one-use ticket is refused.
- PC06 Inside an MCP host (MCP Apps), a plugin panel performs READ actions and shows a web link for ticket actions.
- PC07 The About panel shows each plugin's architect, coder and version from its manifest.

### 8.1 Seal delta v0.2 (DRAFT, for Tom to approve)

- PL11 (amended) A door outside `/<id>/`, other than an API door on a host plugins.book assigns to that plugin, or with limits over the core's ceilings, is refused at load.
- PL16 A call naming an offering the caller is not entitled to answers NOT_ENTITLED; an unknown offering answers INVALID_ARGUMENT; an UNAVAILABLE one answers PLUGIN_UNAVAILABLE. All three change nothing.
- PL17 A POOL plugin's request reaches exactly one MI of its pool; a POOL plugin declaring a WRITE or DESTRUCTIVE tool is refused at load.
- PL18 An API door key is shown once at issue and kept only as its hash; an OAuth bearer from the MCP door is refused on an API door, and an API key is refused on the MCP door.
- PM11 Through the native door, a body that is not valid JSON or fails the tool's inputSchema never reaches an ooRexx method.
- PL19 (v0.3, from Tom's answer 5) A plugin added to plugins.book is ENABLED for a company created after it was added and not ENABLED for a company that existed before, until that company's admin turns it on.
- PL20 (v0.4, G1) An INDEXED door call is bound to the tenant the core stored with the index entry; an entry written in tenant A's call never resolves to tenant B; an unknown or expired credential is refused before any plugin method runs; index keys are 64-hex hashes only.
- PL21 (v0.4, G2) A box sealed by context~seal for (plugin, tenant) does not unseal for another plugin or another tenant; no wrapping key is readable by plugin code.
- PL22 (v0.4, G3) context~scrub never changes the text it is given; a FOUND answer leads to SCRUB_FOUND and nothing is stored.
- PL23 (v0.4, G4) Client settings stored for (tenant, client X, plugin) are not given to a call from client Y or another tenant.

## 9. Order of work (proposal)

1. Done: v0.1 seal list approved (15:05) and sealed. The v0.2 delta (8.1) waits for Tom.
2. Core dev23: manifest checker, plugins.book, registry, policy build, catalogue and filter, error model (PL01-PL10, PL12-PL15,
   PM01-PM04, PM08-PM09). Teach v0.1-dev1 becomes the first plugin with no change to its business code, only a
   manifest and a surface wrapper: the test that the contract is real.
3. Core dev24: the 2026-07-28 adapter beside the current one (PM05-PM07, PM10).
4. Console v0.1 on the Wire UI Server: shell, Home, Connections, Account, Plugins (PC01-PC07), Web and Swing first.
5. moveprovider as the first OWN_MI plugin.
6. The decision engine as the first POOL plugin with an API door, once the native door exists (PL11, PL16-PL18, PM11).

## 10. Questions for Tom

Answered by Tom Dyer, 21 Dec 2026 15:11-15:12:

1. plugins.book is signed with the same book key as zone.book and services.book.
2. The stdio bridge is Java, sharing the Teach client's code: yes.
3. Deprecation period for an old plugin major's tools: unsure; open.
4. When the earlier MCP adapter may be dropped: a commercial decision still to be made; until then both adapters run.
5. A plugin is on by default for new companies. For existing companies a new plugin is not enabled automatically;
   the company admin turns it on.

Still open:
6. The native door for all of Cornerman's doors, built once in the decision lane: yes, or the decision API only?
7. The API door's host name for the decision engine.

Answered (Tom, 21 Dec 2026 17:03-17:04): the decision engine's API runs on newyork1 (ed209m) for now, and Tom will
provide a UK node. Until then: its POOL takes fewer MIs than newyork1 has cores, leaving Cornerman's US node its
share; it is served under its own name aliased to newyork1, so the move is a DNS change; and a request carrying
UKEU personal data is refused REFUSED_ZONE there (can't tell means sovereign), until the UK node serves it.

Placement (Tom, 21 Dec 2026 17:16: "splitting between providers is the right plan"): no service keeps both copies on
one provider. newyork1 (ed209m, Clouvider) runs Cornerman and the decision engine to start with. In UKEU:
Cornerman main on london1 (ed209f, Clouvider), spare on london2 (ed209a, Oracle); the decision engine on london3
(ed209b, Oracle) with frankfurt1 (ed209k, Vultr) as its second UKEU node. stockholm1 (ed209d, AWS) is the further
EU node. Names are Tom's rasenfalcon.com A records of 21 Dec 2026.
