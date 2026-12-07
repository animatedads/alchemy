# First customer — Cornerman dev8 front-door migration
Architecture Tom Dyer; implementation ChatGPT; review Claude (Opus 5.5). 7 Dec 2026. REQ-00008449, REQ-00008459, REQ-00008477, REQ-00008481.

Pinned commit `7f8bd74ccacd0e5f13dabb500484ace5e3315743`. All three trees were materialized from this commit. Selected active composition, not a complete estate; numeric levels are observed package labels, not accepted SSC levels.

| Component | Package | Verified Git tree |
|---|---|---|
| Cornerman | oorexx_cornerman_v0.1-dev8 | 89d38fe244a89e7bcc608841ede15389a3bd4ab9 |
| Dispatch | alchemy_secured_dispatch_v0.1-dev6 | 34cb0ef20dd146814e9466e3d2196f8a8f5dc764 |
| Roles | oorexx_access_roles_v0.1-dev3 | 534ff0f3eb697f4266038f96a2347695a249c11a |

86 files, 1,015 symbols, 10,124 message uses; no LLM call. Final schema/3 scan used the same general resolver as the independently sealed fixture tests.

| Query | Depth | Proven | Unresolved | All candidate rows |
|---|---:|---:|---:|---:|
| Dispatch.SessionDispatcher.dispatch | 1 | 3 | 121 | 124 |
| Dispatch.SessionDispatcher.dispatch | 2 | 3 | 131 | 136 |
| Dispatch.SecuredIngress.invoke | 1 | 4 | 34 | 38 |
| Dispatch.SecuredIngress.invoke | 2 | 6 | 45 | 51 |

The depth-2 dispatch total also includes two static candidates; all queries return 25 ranked rows and indicate truncation. PROVEN counts source-supported call-site paths, not exclusive runtime dispatch.

## Dispatch.SessionDispatcher.dispatch

Target src/SecuredDispatch.cls:226–228; source file SHA256 4b0d99cd5d033dd1683507cd912880b9649fe4ba55131238c269efb32ee7a2ca.

| Caller | Source locus | Depth |
|---|---|---:|
| Cornerman.CmGateway.mcp | CornermanGateway.cls:34 | 1 |
| Cornerman.CmGateway.web | CornermanGateway.cls:46 | 1 |
| Dispatch.SecuredIngress.process | src/SecuredAdapters.cls:56 | 1 |

See DEV8-QUALIFICATION.json for exact source IDs, file digests, target and complete proof path for each row.

## Dispatch.SecuredIngress.invoke

Target src/SecuredAdapters.cls:29–31; source file SHA256 ee62723789497a849e6e09f073e2966ece4e552299e16a668ea9be818f57d551.

| Caller | Source locus | Depth |
|---|---|---:|
| Cornerman.CmAdminConsole.showAccounts | CornermanConsole.cls:54 | 1 |
| Cornerman.CmAdminConsole.showEvents | CornermanConsole.cls:72 | 1 |
| Dispatch.McpSecuredAdapter.toolsCall | src/SecuredAdapters.cls:64 | 1 |
| Dispatch.WireUISecuredApplication.dispatchSemanticAction | src/SecuredAdapters.cls:75 | 1 |
| Cornerman.CmAdminConsole.dispatchSemanticAction | CornermanConsole.cls:104 | 2 |
| Cornerman.CmAdminConsole.dispatchSemanticAction | CornermanConsole.cls:106 | 2 |

See DEV8-QUALIFICATION.json for exact source IDs, file digests, target and complete proof path for each row.

## Specific migration guidance
Both existing front doors are direct dispatch consumers. Move both onto ApplicationAuthorization without regressing MCP/web separation, scalar arguments, credentials, capability checks, package locks or policies. SecuredIngress.process is the shared lower-level dispatch path. Preserve the admin console showAccounts/showEvents reads, inherited MCP adapter and Wire semantic action. In particular the admin mutation method CmAdminConsole.dispatchSemanticAction uses :super at lines 104 and 106; both reach the superclass method at SecuredAdapters.cls:75 and then SecuredIngress.invoke. Eight distinct consumer methods across nine physical sites, seven direct and two indirect. CornermanAdmin and CornermanZones are construction/policy dependencies, not extra direct sends of the two queried methods.

Qualify both front doors; tenant scope and role ceiling; route/data digest and reverse route/backing footprints; ZONE_DENIED before method body; direct protected gateway send; existing admin regression including suspend/resume/bind/revoke. No Cornerman source mutation by Code-Assist. Claude independently checked direct call sites; his review REQ-00008477 identified the :super gap. Code-Assist now emits it mechanically after pre-implementation seal REQ-00008479.

Open-world limits: unresolved same-message candidates, top-level test scripts, unindexed components, dynamic dispatch and configuration remain review territory. Fixture precision and recall are bounded; no estate-wide precision/recall claim. Run examples/replay-dev8.sh to reproduce from pinned local Git trees.
