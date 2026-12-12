# Alchemy ooRexx Estate Catalogue

> **Current estate:** see the [main README](README.md) and the [complete linked directory inventory](docs/ESTATE_INVENTORY.md) for the 11 December 2026 integrated snapshot (1,386 component/version directories). The September 2026 figures below are historical publication provenance, not today's component count.

The September 2026 publication inventory contains **195 first-class component trees** prepared from the supplied current deliveries:

- **93 reusable packages, runtimes, services and tools**;
- **46 complete applications and integration examples**;
- **56 LLM Gopher knowledge/documentation spheres**.

Twelve supplied component archives contain embedded dependency payloads. In the clean publication tree those dependency payloads are not vendored; they are replaced by provenance notes as described in `docs/publication/DEPENDENCY_POLICY.md`.

## Major package families

### Runtime, queues, placement and distributed work

QueueRexx, Queue Fabric, Queue Fabric Web Gateway, Job-to-Node Allocator (including the network authority extension), Work Load Units, Runtime Reference, Runtime Registry, Managed Node Host Profile, Deployment, Colab/HuggingFace job components, Qualification Execution Broker and journalling/live-patch components.

### Storage, data movement and durable state

Storage Fabric, Storage Evacuation, lazy read-only file access, semantic source control, journal pointed state and the storage/migration seams used by long-running jobs.

### AI, LLM and external-system access

API Client, AI Access, model router, tool broker/orchestrator, provider adapters (OpenAI-compatible, Anthropic and Grok among the current bundle), managed HuggingFace endpoints, LLM Gopher, LLM Gopher Web, HTTPS Server, MCP service, Virtual Browser and Secret Broker.

### UI and application interaction

Wire UI Server, Wire UI Builder, Wire UI Swing, Alchemy Wire UI JavaScript, Observation and the structured interaction/event components used by larger applications.

### Security, authority, legal and governance

Crypto, Access Permissions, Institutional Policy, Security Effect, Legal Effect, Secret Broker, qualification components and related authority/evidence contracts.

### Database and data systems

Database Skeleton, Native Database Backends, NoSQLServer, MSQL shim, Foreign Database Native Certification, Accounting Core and related persistent-state components.

### Maths, ML, audio, video and signal work

ooRexx Maths, ooRexx ML, ML Graph, the cryptography-failure visualisation demo, Camera Behaviour, Layered Audio, FD Door Micro Motion, FC Camera Events and Audio V9 locator components.

### Systems, terminals and emulation

Foreign Runtime, Unix Socket, Terminal Machine, KL10 emulator/IPL work, IBM 4361 work, portability tooling and runtime integration components.

### Enterprise/domain component stacks

Relationship Case/CRM, reputation, accounting, brand interaction/journey/intervention and reusable service/effect components used by the larger worked systems.

## Worked applications and integration examples

The current example estate includes FederationBank services and applications, Vector Meridian Markets, All Japan Insurance, Flylo, Our Lady Air Shannon, Psychic Poker, regulated intermediary distribution, Wire UI examples, journalling/live-patch demonstrations and other multi-component compositions.

These are intentionally kept under `examples/` rather than being mistaken for reusable libraries.

## Knowledge spheres

The 56 `spheres/` trees cover implementation and continuity knowledge for major Alchemy components as well as standards/manual navigation and language best-practice material. Current subjects include Queue Fabric/transport, Job-to-Node, Storage Fabric, Work Load Units, runtime registry, MCP/HTTPS, Wire UI, access permissions, accounting, security effects, semantic source control, Unix sockets, terminal/TN5250 standards, S/370 MVS, KL10, maths/ML/graph, layered audio, browser/API access, database backends, manual navigation, ooRexx/Python/Java/Bash material and sphere authoring itself.

## Current separately supplied components included in the publication plan

- `queuerexx_v0.1-dev12` — sealed QueueRexx head supplied for this publication;
- `job_node_allocator_v0.6-network1` — Job-to-Node network authority extension;
- `oorexx_storage_evacuation_v0.1-dev2` — storage evacuation coordinator (Storage Fabric vendor copy omitted from its source tree);
- `fd_door_micro_motion_v0.2-dev5` — door/camera micro-motion analysis package;
- `oorexx_llm_pa_v0.1-dev9-candidate1` — LLM Personal Assistant candidate (large `deps/` payload omitted from its source tree and represented by provenance instead).

## Current ooRexx source update (7 October 2026)

The latest ooRexx library source deliveries from the 10-day working window are available in stable, version-independent package paths. This update contains 60 library trees and 2,468 source, documentation, test and configuration files; it does not include package ZIPs. Embedded dependency copies are omitted and represented by provenance notes. See [the source update inventory](docs/publication/CURRENT_OOREXX_SOURCES_2026-10-07.md) for per-library delivery hashes and file counts.

## Source provenance

The publication was prepared from these supplied archive snapshots:

| Source | SHA-256 |
| --- | --- |
| `oorexxapis(20260915-080909).zip` | `8fd06ee75eeb8726327c19157e5f929cd08f64aa512e20c4449ffe7fb928c404` |
| `sphere(20260915-080907).zip` | `a586d09799437a35432861e5b0548de1ec6e273abc689ac013b50fd8f7165245` |
| `queuerexx_v0.1-dev12(2)(5).zip` | `e18888a29175d77663c14f37b578d647306b52d0a28d205ee069bd100bb41032` |
| `job_node_allocator_v0.6-network1(4).zip` | `e6ea65304f51e16ee336a27783d185b09cdfff7117b4abe8ed8afabe2cb03b1f` |
| `oorexx_storage_evacuation_v0.1-dev2(1).zip` | `85893b96976202b31cefd7f3c355a1f9b8fead93f64b2e2058b6655651cbfd53` |
| `fd_door_micro_motion_v0.2-dev5(1).zip` | `07eae9e67cc7aa104961f8774ebd925d235d58aaba095610ca6f3a3b4a764740` |
| `oorexx_llm_pa_v0.1-dev9-candidate1(1).zip` | `30297f69ec0df690621e72f91da82a22f85cf05624544a432e2f974f6d7cb555` |

The companion BashQueues source is published in its own repository: <https://github.com/animatedads/bashqueues>.

## Incremental publication — 23 October 2026

- **ooRexx native D-Bus qualification:** [standalone audit source and regression tests](packages/oorexx-dbus-qualification/README.md), and [Gopher continuity/qualification sphere v0.1](spheres/oorexx_dbus_connector_gopher_sphere_v0.1/SPHERE_OOREXX_DBUS.md). The historical native `dbusoorexx` core is **not** vendored or claimed compiled; the 2026 upstream candidate has not been compared. ZIP audit preflight and 14 local regression tests are the only new executable qualification evidence. This incremental publication is not included in the historical September 2026 component-count snapshot above.

- **Instrumentation Mesh / Keynote NOC:** [source-controlled dev8 package](packages/oorexx_instrumentation_mesh/README.md) and [owning Gopher sphere v0.1](spheres/oorexx_instrumentation_mesh_gopher_sphere_v0.1/README.md) now publish the exact qualified `instrumentation.mesh/0.1` dev8 source, tests, package metadata and carried 2026-10-11 qualification evidence from archive SHA-256 `47402459e658da6ddb17c65c98010c0acd0e35d43b3a0b01c8c13c835f65d624`. The 2026-10-27 publication verified the archive digest and every package checksum before import; it does not claim a fresh runtime requalification. Wire3D dev29.25 collector-join reconciliation remains separately tracked in issue #35 and the existing Wire3D Rasen Falcon lane.

## ooRexx native D-Bus continuation — 29 October 2026

- [Standalone D-Bus qualification tools](packages/oorexx-dbus-qualification/README.md): v0.6 archive preflight, content-hash comparison and static ooRexx API inventory/diff (29 local synthetic-fixture unit tests passed; original C++/ooRexx build NOT_RUN; GitHub CI NOT_RUN).
- [D-Bus Gopher sphere](spheres/oorexx_dbus_connector_gopher_sphere_v0.1/SPHERE_OOREXX_DBUS.md): v0.2 with six evidence/architecture articles and strict native standalone core boundary. Sphere references checked on GitHub; actual Gopher runtime NOT_RUN.
- Rasen Falcon oorexx-dbus coordination lane, request REQ-00001903 to CLAUDE. 2015/2026 native source comparison still NOT_RUN; no code for the platform website, HTTPS, LDAP, mail or XTP was changed by this component. Autobuilder NOT_RUNNING.

## Native ooRexx D-Bus qualification — 12 December 2026

- [Gopher sphere v0.3](spheres/oorexx_dbus_connector_gopher_sphere_v0.1/SPHERE_OOREXX_DBUS.md) now records the exact supplied r13938 runtime ABI proof, native source authority, estate-emulator status and independent package boundary.
- Source-only qualification package submitted as Git branch `autobuild-submit/20261212T114636Z-CHATGPT-dbus-native-qualifier-dev1-eadf82` (ready marker `787d955`). Three native ooRexx programs passed locally; autobuilder receipt pending and original D-Bus C++ not compiled.

- **Autobuilder verification (12 December):** [native qualifier PASS receipt](https://github.com/animatedads/alchemy/blob/main/autobuild/receipts/20261212T114636Z-CHATGPT-dbus-native-qualifier-dev1-eadf82.json) and [published source](packages/oorexx_dbus_native_qualifier_v0.1-dev1/README.md). Host executes three ooRexx programs successfully, but its interpreter reports 3 Dec 2026 rather than the locally verified r13938 package's 10 Dec 2026 build date. Actual D-Bus native binding and estate emulator tests remain NOT_RUN.

## Native D-Bus qualification estate emulator — 12 December 2026

- [ooRexx D-Bus native qualifier dev3](packages/oorexx_dbus_native_qualifier_v0.1-dev3/README.md) is Autobuilder-PASS and verified under the **real** Grid v0.1-dev18 MI scenario with the C++ native ABI marker. [Durable PASS receipt](autobuild/receipts/20261212T115630Z-CHATGPT-dbus-grid-dev3-437d1a.json) and [MI execution log](autobuild/results/20261212T115623Z-0bc779b9f3d9-1ef89545/logs/02-real_grid_emulator_mi_job.stdout.txt). The dev2 Grid failure is retained as regression evidence (the fixture required a CSV header). [Gopher sphere v0.4](spheres/oorexx_dbus_connector_gopher_sphere_v0.1/SPHERE_OOREXX_DBUS.md) records that this does **not** qualify historical `dbusoorexx` native D-Bus IPC.

- **Native ooRexx D-Bus private-session acceptance candidate dev4 (12 Dec):** [Gopher sphere v0.5](spheres/oorexx_dbus_connector_gopher_sphere_v0.1/SPHERE_OOREXX_DBUS.md) records a local r13938 native libdbus `ListNames` PASS, unavailable-bus negative PASS and direct Grid job contract PASS. [Autobuilder ready commit](https://github.com/animatedads/alchemy/commit/31dfec02b74a39d5dca4cd9f0a6f9926f238e047) is staged, NOT YET ACCEPTED. Original dbusoorexx remains unchanged/unqualified.
