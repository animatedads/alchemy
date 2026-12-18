# Operator Desk: three authorities, one operator workspace

## User path

Open the localhost **Operator Desk**. The left rail has:

- **Requests & enquiries** — Rasen Falcon immutable project coordination, human reply/review and an explicit two-stage confirmation message.
- **Gopher spheres** — live project sphere catalogue (including ownership/request/unread projections); inspect a sphere by its canonical `sphereId`, with an optional exact `componentId` guard, using existing `sphere.check`. Open the **exact** component mailbox from a sphere card.
- **Semantic Source Control** — exact source-object revision history (`source.history`), source-unit membership (`source.objects_in`), and latest-accepted dependency manifest (`source.get_package`). Source bytes from the package are never emitted to HTML; the manifest alone is rendered and capped to a safe visible length.

All three have the same native HTTPS session and CSS; none acquires the authority of the others. Browser strings are selectors, not principals, revision authorities, or acceptance grants.

## Native interfaces and composition

`RFOperatorKnowledge~new(projectTransport,sscOperations=.nil)` expects the **same verified project transport** already used by the mailbox. `projectTransport~invoke('project.components.list', args)` and `projectTransport~invoke('sphere.check', args)` are read-only allowlisted methods backed by `McpProjectWireService~dispatch` or native `ApiClient` + MCP 2026-07-28 `tools/call`. The response must use an actual configured Gopher checker.

SSC is independent. For co-hosted use, inject the existing `SemanticSourceMcpOperations` object with a verified principal. The read-only allowlist is `source.history`, `source.objects_in`, `source.get_package`, and `source.get_deployment_package`; calls use the existing `dispatch(operation, args, principal)` contract. `source.get_package` projects the accepted package manifest; `source.get_deployment_package` requires a qualified deployment ID and the exact `sealed-deployment-exact-closure` policy. The desk projects the manifest and file count only; it never returns the files map/source bytes to the browser. It must not be used to float to a newer accepted package. For remote use, a properly authenticated SSC API adapter implementing `dispatch(operation, args, principal)` must be provided **by the owning SSC project**. The Rasen Falcon MCP service does not expose SSC operations and must not be assumed to do so.

`RFOperatorRuntime~serveCoHosted(config,projectService,verifiedIdentity,cssPath,sscOperations=.nil)` and `serveRemote(config,apiClient,endpoint,verifiedIdentity,cssPath,routeRequirement=.nil,sscOperations=.nil)` preserve dev4's identity and HTTPS constraints. The additional optional argument is the injected SSC read authority; no new HTTP proxy, subprocess, or second datastore is introduced.

## Exact associations, not name guesses

The primary cross-reference is the established project `componentId`. Sphere records supply both `sphereId` and canonical `componentId`, typically `sphere:<sphereId>`. Sphere-related requests use the **exact component filter** of the inbox, not a substring search. For ordinary request components without a supplied sphere mapping, the operator sees the catalogue selection, not a fabricated sphere ID.

If the authoritative request record includes a **typed** `sscObjectId`, the request-detail screen links directly to `/ssc?object=...`. Otherwise the link opens SSC's lookup screen without pretending an arbitrary project component name is an SSC `oorexx://` identity. Free-text searches for an object ID are expressly search results, not durable foreign keys.

No change is made to the Rasen Falcon request schema or SSC revision schema in this development cut. For full first-class source cross-references, the owner must admit explicit, validated source object ID / revision ID references into immutable request metadata and version the payload contract. Do not mine bodies to create authoritative relations.

## Authority and state rules

- **Gopher** chooses sphere source and selected archive provenance; the UI never invents hashes or resolves missing checkers locally.
- **SSC** chooses exact object/revision, accepted status and dependency closure. A green test or Rasen Falcon `APPROVAL` message **cannot** accept a source revision, resolve a branch or seal a deployment. Those require SSC's own verified session and per-action authorization/evidence.
- **Rasen Falcon** owns sender/recipient/ownership/read receipts and append-only request/reply relationships. An approval reply is not an external job dispatch.
- In this build, Gopher sphere inspection and SSC views are **read-only**. No ownership claim, SSC acceptance, branch protection or deployment action was added.
- Session and CSRF checks apply to the SSC package-manifest POST; its operation is read-only but may be resource-intensive. Do not allow unbounded repeats in production until rate limits, observation and package budget are qualified.

## Real environment observation at authoring time (10 Nov 2026)

Rasen Falcon's connected `project.components.list(componentKind='sphere')` returned zero sphere entries and `sphere.check` returned `SPHERE_CHECKER_UNAVAILABLE` (on the connector available to ChatGPT). That is a **backend capability gap**, not proof spheres do not exist in the Alchemy/Gopher catalogue. The UI shows the error as such. SSC source service is separately available in Alchemy source; no authenticated live SSC MCP endpoint was verified. Fixture sphere names, request counts, SSC revision IDs and source hashes are explicitly synthetic.

## Qualification gates

- Run all six scripts listed in `tests/run_native.sh` with the exact supplied ooRexx 5.3.0 r13938 runtime; the recorded local result is in `docs/LOCAL_R13938_NATIVE_QUALIFICATION_20261218.md`. This does not satisfy the separate estate emulator or native HTTPS/mTLS gates.
- Launch `bin/serve_fixture.rex` with native `HttpsServer` and browse the actual `/`, `/request`, `/spheres`, `/sphere`, `/ssc`, and `/ssc/manifest` routes over TLS using local cert/key; only fixture data and never live writes.
- End-to-end real operator TLS identity mapping, live Rasen Falcon sphere catalogue/resolve, and read-only live SSC exact revision/manifest under correct project principal. Verify deny, missing provider, malformed source, stale selection, source/revision ambiguity and browser CSRF/Origin rejection.
- Separate later authorisation work for SSC findings, work acceptance/refusal and source revision acceptance. Do not turn those actions on just because the page has a button.

Status: source and static browser previews built; all six local r13938 native/HTML-fixture suites passed on 18 December 2026. Actual estate emulator, live native HTTPS/mTLS, Rasen Falcon operator identity, live Gopher resolve and authenticated SSC authority remain unqualified.
