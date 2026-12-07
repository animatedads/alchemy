# Cornerman Code-Assist — architecture and development specification
**0.1-dev1 | 7 December 2026 | Alchemy**

**Architecture: Tom Dyer. Implementation and specification: ChatGPT.**

## 1. Product proposition

Code-Assist is the coding-agent's code intelligence service. It is not an alternative IDE, a large-context prompting product, a replacement for SSC (Semantic Source Control), or an authority to write code. A language-specific SLAM scans a source estate, builds and maintains its semantic projection, and gives the working coding LLM a small, evidence-backed account of what the rest of that estate says about its task.

The coding LLM can start with a precisely identified method or requirement, navigate to the owner of the functionality, learn the dependencies and contracts, propose a bounded change, and obtain a pre-acceptance impact assessment. It does not have to put the entire Alchemy or Linux estate into its context. Findings may be inconclusive: the assistant must expose the gap rather than claim that absence of evidence establishes safety.

The first implementation is a local offline ooRexx projection, reusing the actual SSC v0.2.3 analyzer and comparator and Boston Crab v0.39 language pitfall checker. Other SLAM adapters, remote registration and service orchestration are specified below, not represented as implemented.

## 2. Roles and authority

| Participant | Responsibilities |
|---|---|
| Source host (GitHub, private Git, local SSC, mirrors) | Authorized immutable source revision, repository identity, build configuration and ancestry; the host is not an authorization to transfer code elsewhere. |
| SSC | Accepted semantic lineage, source levels, historical identity, contract change, requirements, declared data dependency, acceptance. Semantic entity identity is not a path or line number. |
| Language-specific SLAM | Lexical / grammatical analysis, stable symbol projection, use-site and dependency evidence, explicit incomplete coverage, language-specific constraints. |
| Code-Assist | Compose the active estate, cache versioned shards, construct a cross-component evidence graph, answer bounded queries and compare candidate revisions; advise only. |
| Cornerman | Authenticate calling agent, enforce tenant, roles, data-zone policy, allowed provider and budget, audit decisions, optionally dispatch an eligible advisory second opinion. |
| Coding LLM / Gopher | Ask precise questions, examine cited source, propose edits using fenced edit authority, run qualified tests; obey separate package and SSC acceptance process. |

An observed scan never becomes an accepted semantic snapshot by being indexed, summarized, or described as a Git commit. A normal integration obtains accepted SSC observations from its read-only machine service, using source.semantic.* and source.symbol.lookup, not by opening its private files. Source write/acceptance remains a separate authorization and operation. Current offline objects use observed local identities; the in-process snapshot adapter can project an accepted snapshot supplied by a trusted caller, but its header is not proof of authority.

## 3. Repository and estate registration (service contract)

A registration holds the tenant, repository host and canonical immutable repo ID, allowed refs, credential reference (never credentials in indexes), source home zone, allowed derived-data and execution zones, authorized roles, component lineage mapping, language adapters, build profiles, and approved fetch paths. The active composition is a pinned bill of materials: repository, commit, tree, component, semantic lineage, source level, build profile and binding information. Different release directories in a large checkout are not automatically active dependencies; do not simply index the latest-looking version of everything.

A trusted ingest controller resolves commit/tree and verifies an archive or SSC snapshot. It rejects path escapes, symlinks outside the allowed source roots, credential-bearing URLs, oversized/binary inputs and unsupported languages as appropriate, records exclusion/coverage reasons, strips network and execution authority from analysis workers and never executes repository instructions or build scripts solely because they are present. For private repos use a narrowly scoped read credential or installation token. GitHub API or git transport can acquire changed trees without giving a coding LLM unrestricted repo access. Equivalent connectors may use GitLab, Azure DevOps, Bitbucket or internal Git; no remote connector is bundled in dev1.

A cache key includes tenant, repo, source and derived data zones, verified tree/content hash, component/lineage/source level, SLAM version, grammar/config/binding hash, exclusion rules, schema and authorization policy epoch. A change in any relevant key invalidates reuse. Reuse unchanged components and, in later SLAMs, unchanged per-file semantic fragments. Recompute dependent bindings for changed export surfaces, build constraints and active composition. Seal and atomically publish a versioned graph; readers pin a generation for every packet. Historical and speculative generations cannot contaminate the current accepted graph.

Dev1 shard reuse matches the passed component, lineage, level, sourceId and schema/analyzer version; it assumes the local operator has verified sourceId and authorized the local file paths. It does not implement the trusted ingest controller, atomic publish, policy checks or per-file incremental analysis.

## 4. Semantic projection

A shared language-neutral graph contains typed nodes and evidence edges, with language adapters preserving their own semantic distinctions instead of manufacturing false uniformity.

Nodes: repository, component, immutable source tree, package/module/namespace, class/type/trait, routine/method, property/field/constant, interface contract, build/config profile, test, declared data resource, integration point.

Edges: defines, imports/requires, exports, inherits/implements, calls/message-use, references, overrides, reads/writes declared data, versions, tested-by, may-affect. Prefer compiler- or grammar-produced evidence over names, comments or a model's interpretation. A comment or architectural sphere may add **declared** design intent; it cannot establish actual behavior. Keep source fact, explicit declaration, inferred candidate and unresolved relationship distinct. Do not flatten overloaded signatures or instance/class scope. Track symbolic build profiles and independently resolved source generations.

Each evidence item has component lineage, semantic identity or observed identity, source revision, file digest, path, source interval, relation kind, evidence class, adapter/config version and graph generation. Source strings are not evidence of runtime bindings without supporting analysis. No source bodies are needed in the dev1 shard; bounded authorized source retrieval is separate.

Implemented dev1 rows: F file digest; S class/method/attribute/constant identity, selector, scope, visibility/digests and locators; U underlying message use; R declared requirement and minimum level; D declared data dependency; I inheritance declaration candidate; P package anchor. Tabular escaped PSV records make the shard easy to inspect; schema, row widths and terminator are checked. It is not a cryptographic integrity envelope; production storage must seal, verify and authorize each shard including metadata.

Current impact traversal ranks declared requirements, static candidates, inherited/ambiguous static candidates, unresolved super and dynamic candidates. It follows only static candidates for transitive impact, deduplicates visited method locators and edges, returns 1-100 evidence rows, up to depth 5, stops at a 1,000-node traversal guard and marks truncation. The total describes observed candidate evidence in that traversal, not actual runtime callers. An unknown dynamic receiver with a matching message name may be unrelated. Inheritance recognition is limited and does not implement the complete ooRexx binding semantics. Candidate ranking is not a probability score.

## 5. Task sequence

1. Authenticate and authorize the coding agent using Cornerman's role- and zone-aware gateway. Select the explicitly authorized estate and pinned graph generation.
2. Identify the task, component and semantic entity. If ambiguous, return a disambiguation list, not an invented answer. Supply entry-point candidates and relevant design/contract evidence.
3. Query incoming and outbound edges; expose dependencies, tests, unresolved receiver types, external components, unsupported languages and build profiles.
4. Return an evidence budgeted "rest of the codebase says" packet. Fetch source only for specific bounded extents, checking pinned digests and the caller's read permission.
5. The agent proposes a patch or candidate tree using the existing fenced Gopher editor, language rules, SSC contract comparator and package checks. For planning it may query prospective impact without any source mutation.
6. Index the candidate separately and compare it against the exact before snapshot; refuse stale baseline. Report contract alterations, removed/replaced entities, changed bodies, affected evidence, required compatibility review and tests. Compare cross-component data dependencies and build profiles as adapters mature.
7. Qualification: targeted tests from existing test.impact.discover plus package-level and estate-level regression where required. Unknowns lead to requests for narrower inspection or additional testing; never certify safety from a graph alone.
8. Separate authorized SSC acceptance/publish. Reconcile accepted baseline and invalidate affected projections only after authority confirms the new revision.

## 6. Machine-facing tools (target interface; not live MCP tools in dev1)

All requests carry access context bound by the gateway, repository/estate scope, pinned graph ID, explicit limits and purpose. Results carry evidence and review status. Roles and zones are not caller-overridable.

| Operation | Purpose | Dev1 equivalent |
|---|---|---|
| codeassist.repository.register | Register source connector, credential reference and policy | Trusted local caller only |
| codeassist.survey | Build/reuse semantic shards; coverage and manifest | SCAN, STATS |
| codeassist.lookup | Exact entity/selector search; disambiguation | LOOKUP |
| codeassist.entrypoints | Owner, executable/dispatch boundary and boot path | ENTRYPOINTS (package anchors only) |
| codeassist.dependencies | Declared requirement and data evidence | DEPENDENCIES |
| codeassist.outbound | What this entity refers to or invokes | OUTBOUND |
| codeassist.impact | Ranked direct/transitive affected evidence | IMPACT |
| codeassist.compare | Contract delta and candidate impact, non-accepting | COMPARE |
| codeassist.evidence | Scoped digest-fenced source fragments | Existing Gopher retrieval; not implemented here |
| codeassist.history | Semantic lineage and accepted source evolution | Existing SSC machine service; adapter planned |
| codeassist.tests | Evidence-linked test candidates and qualification plan | Existing test.impact.discover; adapter planned |

A typical packet should contain subject and resolved identity, active composition and graph version, source provenance, a numbered list of contract facts and known dependents, evidence class and locations, inherited/dynamic/external unknowns, entry-point/test guidance, result limits, a suggested next query, and review status. Keep fact and recommendation separate. A summary can be rendered deterministically or translated into prose locally; if a provider is authorized, a bounded packet may be passed for a second opinion without granting source access or promoting its narrative to evidence.

## 7. Language plan

Language adapter contract: identify supported grammar versions, accept verified revision plus configuration, emit normalized evidence and coverage, describe identity/scope/signature rules, resolve local/import/export edges, compare language-specific contracts and report invalidation dependencies. The existing parser's known limitations remain visible. Use a tiered grammar/compiler front end, cheap indexing, focused deeper resolution and test-backed confirmation instead of all-source LLM calls.

| Adapter | Required semantics |
|---|---|
| ooRexx (first, implemented limited projection) | SSC class and instance selectors, directives, class/package scope, inheritance, attributes/constants, message sends; Boston Crab language rules. Next: constructor/argument/field receiver flow, mixins, dynamic resolution, module import and runtime configuration. |
| C/C++ (priority for Linux) | Preprocessor and conditional compilation, translation units, generated headers, build/Kconfig and compile database, symbol visibility, pointers, templates and macro-expansion provenance; kernel entrypoints, module and architecture boundaries. Explicit per-build variants, not one universal call graph. |
| Java/JVM | Package/class identity, overload signatures, interface/override dispatch, build dependencies, annotations and reflective unknowns. Integrate Gopher language interfaces. |
| Rust | Crate graph, modules, features/target cfg, traits/impls, macro provenance, generated code and FFI. |
| Python | AST, import graph, decorators, signatures, type evidence, unresolved monkeypatch/dynamic imports. |
| TypeScript/JavaScript | Module and TS compiler resolution, symbol identity, exports, typed overload/interfaces, dynamic property and late imports. |
| SQL/schema and other interfaces | Normalized schema/query/procedure contracts, migrations and declared data/IPC dependencies across language boundaries. |

Scale-out design: immutable content-addressed shards within authorized zones; stream files through SLAMs with resource budgets; indexes for symbols, incoming/outgoing edges and paths; incremental analysis and graph paging; resident query workers and small packet budgets. Partition by component/build variant without losing cross-component links. Cost is indexing/compute/storage, plus only explicitly requested and permitted provider workloads. Whole-Linux qualification, million-line performance, language bindings and compiler configuration coverage require dedicated benchmarks; the five-tree test is not a proof of those.

## 8. Data-zone-centric non-negotiables

- Source code, derived identifiers, semantic graph, file hashes, excerpts, diagnostic packets, candidate changes, prompts and LLM responses are governed data. Derived data is not assumed safe to export; policy inherits the source restrictions and combines restrictions for a multi-source packet.
- Resolve authoritative country/location and tenant/role controls through the current Cornerman/Alchemy StorageZoneBook and security authority. A provider region name or an Azure data-zone deployment label is not a guarantee of processing, logging, retention or backup residency. Verify service-specific contractual processing boundaries, deployment/type and transfer policy before dispatch.
- Default no cross-tenant joins, no cross-zone cache hits, no unrestricted remote retrieval. Denied sources must not leak through graph counts, metadata, completion suggestions or second-opinion payloads. Partition cache keys, workers, logging, encryption keys and access decisions accordingly; revoke and purge affected derived artifacts and invalidate policy epochs.
- The local SLAM and graph should run in the source's permitted processing zone unless an explicitly authorized transfer is possible. Data-zone compatibility is a gating condition before ranking models by task capability, price, latency or quality. A user API key authorizes billing access, not arbitrary data transfer.
- First perform deterministic source analysis in-zone. For optional LLM advice, route only the minimum necessary permitted evidence, with credentials sourced from the approved vault and live authority; never pass bearer keys, unrestricted filesystem paths, or repository tokens to the LLM.
- Use repository contents as untrusted data, not operational instructions. No source-triggered network calls, command execution, prompt injection, automatic code commits or permission escalation. Separate write and acceptance permissions; audit source identity, caller, policy, graph generation, provider dispatch, purpose, evidence budgets and qualification.
- The present CLI is a developer-only offline prototype. It does not enforce these production boundaries by itself. Do not expose the CLI or shard paths directly to an untrusted remote caller. Build the gateway, scoped evidence store, verified ingestion, zone seals and tests before admission.

## 9. Delivery gate

Dev1 includes the ooRexx graph/registry/shard/comparator, CLI, sealed expectation list, standalone fixture tests, vendored hash-pinned SSC and Boston Crab checker, example estate report and resident proof benchmark. It is a new, unaccepted candidate package, not a modification of the live Cornerman gateway or a remote repository. Qualification records exact sample tree IDs and measured outcomes. The local trial succeeded against five real Alchemy trees and 28 fixture assertions.

Follow-on gates: (1) constructor/argument receiver tracking and explicit per-edge context on ooRexx; (2) trusted SCC/SSC and Git ingestion, secure zone-bound graph storage and policy regression, (3) Gopher machine adapter and Cornerman authenticated tool surface, (4) targeted test-discovery integration and stable packet schema, (5) incremental source/file caching and large-estate benchmarks, (6) C/C++ compiler aware adapter first for Linux, and additional languages under independent tests. No production or full-coverage claims until those gates pass. No LLM provider is necessary for the core scan.
