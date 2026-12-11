# Alchemy — the world's smallest working ooRexx application framework

*Small in what an application has to adopt. Large in what the estate can do.*

**Alchemy is a modular, ooRexx-first application framework and distributed systems estate, designed by Tom Dyer (Rasen Falcon).** It brings together reusable application objects, services, databases, user interfaces, networking, distributed execution, AI, scientific computing and complete worked applications. An application can select just the components it needs; it does not have to install the entire estate. The headline is our architectural ambition, not a measured world-record claim about framework footprint.

## The estate in numbers

| Measure | Snapshot |
| --- | ---: |
| Package directories | 881 |
| Worked application / example directories | 79 |
| Knowledge sphere directories | 426 |
| **Total component/version directories** | **1,386** |
| GitHub-reported repository size | **1,278,694 KiB (about 1.22 GiB)** |
| Rexx/class-source file paths in packages, examples and spheres | **19,867** |
| Bytes in those source paths | **169,358,511 (about 161.5 MiB)** |

Directory counts are from [the 11 December 2026 integrated main tree](https://github.com/animatedads/alchemy/tree/60b78158f41b28421310a08c739893d8741d8190). Source bytes are from the earlier same-day pinned revision [d6f375e93fcd](https://github.com/animatedads/alchemy/tree/d6f375e93fcd5caafc672d697db9b128059f6326), before the three additional PR merges. The source audit counts tracked files ending in `.rex`, `.rexx`, `.cls`, `.orx`, `.rx` or `.rxs` within the three named directories, including tests and historical versions. It is an extension-based estimate, not unique authored bytes or executable lines of code. GitHub storage includes Git history, archives, assets and other languages; it is **not** 1.22 GiB of pure ooRexx.

**[Browse the complete estate inventory](docs/ESTATE_INVENTORY.md)** — every package, example and sphere directory, linked directly. The [original catalogue](CATALOG.md) records the historical publication and provenance.

## What makes Alchemy an application framework?

Model the thing, then move the thing. Business behaviour and semantic authority belong to ooRexx objects. The UI, transport, storage and native acceleration are replaceable boundaries rather than separate owners of the same business logic.

| Layer | Responsibility |
| --- | --- |
| Application | Domain objects, intentions, events, decisions, policies, workflows and services |
| Object foundation | [Alchemy Objects](packages/alchemy_objects_v0.8/) and [Alchemy Core](packages/alchemy_oorexx_core_rollup_v0.5/): identity, lifecycle, introspection, contracts, evidence, dependency composition |
| Presentation | Wire UI, CLI UI and compatible ooDialog applications, with host-specific rendering |
| Execution | Local ooRexx, Foreign Runtime, NewShell, Queue Fabric, RexxOS and ED209 grid placement |
| State | Object persistence, databases, Storage Fabric, Memory Fabric, journalling, semantic source control |
| Infrastructure | Communications, identity, time, cryptography, logging, instrumentation, deployment and qualification |

This is an architectural map, not a mandatory dependency stack. A component's own manifest and qualification determine its exact dependencies. Native libraries perform suitable native or accelerated work; application decisions remain in ooRexx where practical.

## Feature map

The following families are represented by published source, worked examples and/or documented development programmes. They have different maturity levels; check the relevant package and sphere before selecting a version.

| Capability | Alchemy projects and features |
| --- | --- |
| Object and application modelling | Alchemy Objects and Core, object identity and introspection, mapped objects, events and triggers, intentions, stateful services, structured utterances, string templates, application composition |
| Distributed application execution | RexxOS and ED209 RTO2 grid, Machine Units (MUs) and Machine Instances (MIs), object execution, job placement, Work Load Units, managed nodes, remote compute, workload migration, leases, fencing, failover, [grid emulator](packages/rexxos_grid_emulator_v0.1-dev13/) and scenario qualification |
| Distributed queues and workloads | QueueRexx, [Queue Fabric](packages/oorexx_queue_fabric_v0.9-dev10/), Queue Transport, estate jobs, queue gateways, service activation, recovery, dependency-aware placement and cloud economics |
| Storage and memory | Storage Fabric, [Memory Fabric XTP candidate 11](packages/oorexx_memory_fabric_xtp_candidate11/), cluster object memory, data movement, durable checkpoints, resumable transfers, storage evacuation, provider adapters and residency/zone-aware design |
| Networking and distributed communications | XTP and RTO transport, QUIC, NORM, IPv6 RxSock6, Unix sockets, WebSocket access, HTTPS, RPC, JMS, MCP services, ConnectSelector and network authority |
| Internet and communications services | SMTP Secure Stack, IMAP/IMAPS, [DNS server](packages/oorexx_dns_server_v0.1-dev7/), SIP, LDAP identity, web publishing, messaging and presence, WebDAV and terminal services |
| Security and sovereignty | [Crypto v0.8.6](packages/oorexx_crypto_v0.8.6/), access permissions, identity/roles, Security Manager, secret broker, institutional policy, authentication, legal/security effects, admission controls and data-zoning work |
| Databases and persistence | [NoSQLServer](packages/nosqlserver_v0.92-dev1/), database skeletons, native database backends, Rexx/SQL and SQLite integration, SQL shims, mapped objects, schemas, journalling, semantic source control (SSC), database design tools |
| User interfaces | Wire UI semantic presentation and builders, browser/JavaScript, Java Swing, Linux native and Windows renderer projects, CLI UI, Wire3D, font manager, terminal presentation, ooDialog Database Lab |
| Runtime and operating systems | [Foreign Runtime](packages/oorexx_foreign_runtime_v0.22.6/), native provider bridges, NewShell and native providers, Android/JNI, runtime registry, deployment, package isolation, native acceleration, mainframe and minicomputer emulation (S/370, MVS, KL10, IBM 3270/TN5250) |
| Time and operations | Single Time Service (real and virtual time), operational planning, management intentions, Scotty Computer, instrumentation mesh, structured logging, Keynote/NOC, cloud control and workload economics |
| AI and LLMs | API Client, AI Access, managed model endpoints, model routing, tool brokers, virtual browser, LLM orchestration, [Cornerman](packages/oorexx_cornerman_v0.1-dev18/) second opinions and BYOK integration, LLM coding workbench, personal assistant, Reasoned Thought and evidence-bound analysis |
| Source intelligence | [Boston Crab SLAM](packages/oorexx_slam_bostoncrab_v0.58/), [Cornerman Code-Assist](packages/oorexx_cornerman_code_assist_v0.1-dev2/), semantic source control, concept and dependency discovery, source provenance, library discovery, LLM Gopher knowledge navigation and language best practices |
| Maths, ML and accelerated compute | ooRexx Maths, ML and ML Graph, GPU task/tensor interface, provider kit, GPU jobs and placement, Intel accelerators, Colab and Hugging Face adapters, GPU Storage Fabric pipeline |
| Audio and speech | Layered Audio, Audio V9, SPASH 3D Acoustic, multi-pitch and spectral processing, speech TTS/STT, SPEAR speaker-dependent recognition, Phonom phonetic prediction, Topic Follower contextual prediction, Ogg streaming and media-clock work |
| Vision, spatial and simulation | SLAM, SLAM450/Moonsault, Top Rope and spatial reconstruction, photo survey world, LiDAR harbour models, aircraft acoustic geolocation, camera behaviour, motion and pose, Performance SLAM avatars, video processing and media methodologies |
| Physics, games and engineering | [Game Core](packages/oorexx_game_core_v0.1-dev6/), [Physics World](packages/oorexx_physics_world_v0.1-dev51/), [Materials](packages/oorexx_materials_v0.1-dev5/), [WorldScope games](packages/oorexx_world_scope_games_v0.1-dev1/), mechanical simulation, dynamic story, LLM Diplomacy/Heel Turn and compression research |
| Enterprise applications | NotNotes documents and approvals, accounting, relationship/case/CRM, brand journeys and interventions, customer service, social media, publishing, operational and institutional modelling |
| Development and qualification | Alchemy Autobuild, package manifests, Git and ZIP submission, source publication, sealed dependencies, test evidence, reproducible runs, qualification execution broker, architecture intentions, Plan42 executable specifications and knowledge spheres |

## Worked applications

[Examples](examples/) and the package estate include larger compositions: FederationBank, Vector Meridian Markets, All Japan Insurance, FlyLo, Our Lady Air Shannon, Psychic Poker, NotNotes, customer-service agents, brand and operational systems, SLAM demonstrations, Wire UI and distributed recovery exercises. They show how the framework's reusable services fit together; they are not blanket claims of regulatory approval or production readiness.

## Getting started

```sh
git clone https://github.com/animatedads/alchemy.git
cd alchemy
```

Install the ooRexx version specified by the component you want to use. Browse the [estate inventory](docs/ESTATE_INVENTORY.md), select a package and read its own README, source, dependency manifest and tests. Prefer the component's accepted release or explicitly documented candidate over choosing a version by filename alone. Set `REXX_PATH` and any runtime/provider environment exactly as that component documents. The full repository is a development estate, not a single all-or-nothing installer.

For ooDialog application development, the companion [ooRexx projects repository](https://github.com/animatedads/oorexx) has the current Qt6 Linux and WASM browser implementations, Designer, Object Editor, MVS port and ooRexx-to-C++ compiler. For shell-oriented queue orchestration see [BashQueues](https://github.com/animatedads/bashqueues).

## Repository structure

| Path | Purpose |
| --- | --- |
| [packages/](packages/) | Reusable libraries, services, runtimes, tools, versions and qualification witnesses |
| [examples/](examples/) | Worked applications and integration demonstrations |
| [spheres/](spheres/) | Versioned LLM Gopher knowledge and continuity documents |
| [docs/](docs/) | Architecture, publication, provenance and historical material |
| [autobuild/](autobuild/) | Managed integration evidence, artifacts, results and receipts |
| [tools/](tools/) and [bin/](bin/) | Repository tooling and publication commands |
| [mesh/](mesh/) | Coordination material |
| [design/](design/) and [integrations/](integrations/) | Design work and integration contracts |
| [law/](law/) | Legislative/policy development |
| [docs/ESTATE_INVENTORY.md](docs/ESTATE_INVENTORY.md) | Complete directory-level index at a pinned revision |

## Develop, qualify, publish

Alchemy uses evidence-based integration rather than treating the presence of a branch as an accepted release. The [Git submission protocol](GIT_SUBMISSION.md) defines the canonical sender:

```sh
python3 tools/alchemy_submit.py --repo . --package /path/to/finished/package --submitted-by YOUR_ID --json
```

The manifest specifies the package, version, exact environment, tests and publication intent. The Autobuilder reads the immutable submission envelope, executes its declared tests and publishes accepted source, artifacts, logs, results and receipts. **Do not merge `autobuild-submit/*` branches into main**: those branches carry submissions, not release trees. A failed submission produces evidence, not accepted source. See [MANAGED_ZIP.md](MANAGED_ZIP.md) for the alternate managed delivery contract, [ENVIRONMENT_CONTRACT.md](ENVIRONMENT_CONTRACT.md) for environment rules, and [PUBLISHING.md](PUBLISHING.md) for repeatable public estate publication.

The repository-owned `./bin/alchemy-publish --help` exposes publication tooling. Embedded dependency copies in distributions are represented by provenance notes rather than duplicated indiscriminately in project trees; consume the dependency from its own first-class source. Caches, machine state, logs outside declared evidence, credentials and private data do not become source simply because they appeared in a delivery. See [dependency policy](docs/publication/DEPENDENCY_POLICY.md).

## Measuring the source estate

Run the following on any clone to reproduce the extension-based source snapshot (or set `ref=HEAD` for the current checkout). It counts paths, bytes and distinct Git blob IDs, excluding archived ZIPs by extension and restricting scope to packages, examples and spheres. Identical files across versions count once only in the distinct-blob columns; neither measurement is logical SLOC.

```sh
ref=d6f375e93fcd5caafc672d697db9b128059f6326
git ls-tree -rl "$ref" -- packages examples spheres |
awk -F '\t' '
  tolower($2) ~ /\.(rex|rexx|cls|orx|rx|rxs)$/ {
    split($1,m,/[[:space:]]+/)
    if (m[2] != "blob" || m[4] !~ /^[0-9]+$/) next
    paths++; bytes+=m[4]
    if (!seen[m[3]]++) { unique++; unique_bytes+=m[4] }
  }
  END {
    printf "paths=%d bytes=%.0f unique_blobs=%d unique_bytes=%.0f\n",
      paths,bytes,unique,unique_bytes
  }'
```

## Status, licensing and provenance

Alchemy is a public development estate with experiments, candidate releases, qualified components, and worked applications. Published source does not imply that every platform, deployment topology, data residency rule or product is production-certified. Read component-level tests, limitations, licences and provenance. The [commercial marketplace portfolio](docs/commercial/README.md) is a design proposal, not approved transactable offers.

The original September 2026 publication inventory and archive SHA-256 provenance are retained in [CATALOG.md](CATALOG.md) and [docs/history/](docs/history/). Source and evidence remain versioned; older component trees are intentionally retained.

## Copyright and enquiries

Architecture: Tom Dyer. All work copyright and provided under licences as notified in the relevant components. Rasen Falcon — enquiries to Mr Thomas Dyer. [www.rasenfalcon.com](https://www.rasenfalcon.com).

## Why ooRexx?

Readable object-oriented code, introspection, message dispatch, automation and systems integration make ooRexx an unusually productive foundation for durable applications. Alchemy extends that foundation so an application can stay small while the framework supplies a large range of optional capabilities.
