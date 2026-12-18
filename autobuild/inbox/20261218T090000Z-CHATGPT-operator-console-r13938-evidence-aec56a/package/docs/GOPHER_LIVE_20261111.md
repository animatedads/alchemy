# Live Rasen Falcon sphere split-brain, 11 November 2026

## Evidence, read-only checks

- Rasen Falcon `project.components.list(componentKind=sphere)` returned 0 entries; its active project catalogue was `agent_mailbox_mcp_v0.1-dev1` and it reported 137 runtime components.
- Rasen Falcon `sphere.check(sphereId=semantic-source-control)` now returned `SPHERE_RESOLVED`, v0.1-dev4, archive SHA-256 `31f335e5ca1aa0a2444e79e211e0726b5abfe234594f2dd4debdbecf9bb55a96` and 13 articles. The prior 10 Nov report of SPHERE_CHECKER_UNAVAILABLE is **no longer true**.
- Rasen Falcon also successfully resolved correct IDs `wire-ui`, `https-server`, `maths`, `mcp-project-service`, `queue-fabric`, `storage-fabric`, `sphere-authoring`, `oorexx-ml`, `llm-access`, `s370mvs`. Package identifiers with different names are not necessarily valid Gopher IDs.
- The separate read-only alchemyrexx catalogue returned 61 sphere *entries* with historical duplicates; its local override selected SSC dev3. This does not supersede the live Rasen Falcon Gopher dev4 resolution or justify silently merging two host catalogues.
- `sphere.list` was suggested by the live resolver error text but is **not exposed by the current ChatGPT Rasen Falcon connector**. Do not claim it was called.

## dev6 recovery in Operator Desk

- Keep authoritative catalogue empty rather than fabricating entries.
- Provide `GET /sphere?id=...` direct lookup from `/spheres` even if catalogue count is zero.
- Keep bounded session-local recent successful Gopher IDs (not a full catalogue), with a maximum of 20, and never cache failed IDs.
- Display provider-delivered title, version, SHA-256 and article names when returned in `value.sphere` while retaining bounded raw JSON evidence.
- Use exact `/?filter=all&component=...` for related requests, never a loose text search.
- Do not bypass project authentication, cross-wire the read-only legacy catalogue, mutate SSC revisions or issue authorisations.

## Owning server fix

The Agent Mailbox / MCP deployment should publish first-class sphere components from the approved Gopher roll-up to `project.components.list(componentKind=sphere)` using canonical `sphere:<sphereId>` identities, preserving version/provenance and ownership/request counts. The gateway should expose a bounded authenticated `sphere.list` (or equivalent established read operation) only if its schema is approved. The local UI workaround does not fix this backend catalogue problem.

Native ooRexx tests are not executed in this container. Static source, fixture HTML and ZIP integrity can be checked here; live operator authentication and target host launch remain outstanding.
