# Historical dev1: Five-tree Alchemy qualification

Date: 7 December 2026. Local, read-only analysis. The tested package tree hashes were matched to origin/main commit fcc0c016a2e21b45c8c8e479788fb634d9d0cbef. An immutable local archive of each identical tree served as input. No source or accepted SSC store was changed. Active composition is a selected sample, not a verified complete production BOM.

| Component | Package | Git tree | Shard rows | Initial wall seconds |
|---|---|---|---:|---:|
| Cornerman | oorexx_cornerman_v0.1-dev7 | 256aae231f0d238c77c7ed6b540eaa84ade57ddf | 7,381 | 24.287 |
| Storage | oorexx_storage_fabric_v0.1-dev23 | b09083e3ce66f0ce2a1bdb3fa3b8387cf5bf5fa3 | 9,908 | 37.034 |
| Roles | oorexx_access_roles_v0.1-dev2 | 07372d47d471d977685a7f04436bd34c85d47465 | 459 | 3.377 |
| Dispatch | alchemy_secured_dispatch_v0.1-dev3 | 18223d70885816211bbde3513cc460d60ac535cb | 813 | 3.891 |
| Crypto | oorexx_crypto_v0.8.5 | fa6762f0dc984766a8c20b8811b30afdabb4fa | 2,472 | 9.619 |

Combined: 28,505 physical .cls/.rex lines; 297 tracked files including ancillary files; 3,040 symbols; 17,508 message-use facts; 21,033 shard records. Zero declared SSC requirement or declared data dependency annotations extracted in this sample (not evidence of zero actual dependencies). 78.208 seconds total initial scan time, cold active graph load and stats 5.179 seconds, exact Cornerman cache reuse 2.821 seconds (CLI startup included). No LLM calls, provider spend, source disclosure to providers or model tokens. A resident graph completed 100 repetitions of the Dispatch impact query in 0.559371 seconds (about 5.6 ms/query, excludes graph load, transport and narration); counted 12,200 candidate rows in aggregate. This is a warm, repeated single-query trial, not a general latency guarantee.

## Example advisory packet: changing the secured-dispatch method contract

Subject: Dispatch.SessionDispatcher.dispatch, public instance method, observed entity M-b221af8d917aca9c672f. Dispatch tree 18223d70885816211bbde3513cc460d60ac535cb. Source src/SecuredDispatch.cls:224–226, SHA-256 ca41d572c1baaa1bf4e84fba5feda4003ab5459b8d9c14c36c5cdc0544d088be.

A hypothetical unaccepted candidate added a required requestScope argument before the optional args parameter, changing only that method's USE STRICT ARG declaration. The separate candidate tree was not committed, deployed or executed; the original tree remained untouched.

Automated COMPARE result: one METHOD_CONTRACT_CHANGED, risk MAY_BREAK; ACCEPTED=0; SAFE_TO_CHANGE=0; STATUS=REVIEW_REQUIRED. Nested impact at depth 2 found 122 candidate evidence rows, all unresolved; returned a bounded subset and TRUNCATED=1. These are not 122 confirmed dispatch callers. Some may use entirely different dispatch methods.

Among the machine-found cross-package message-use evidence:
- Cornerman.CmGateway.mcp, CornermanGateway.cls:34 — DYNAMIC_CANDIDATE
- Cornerman.CmGateway.web, CornermanGateway.cls:46 — DYNAMIC_CANDIDATE
- Cornerman.ShServiceBroker.dispatch, SleeperHoldOpinion.cls:276 — SUPER_UNRESOLVED

Manual source follow-through of the first two candidates (same pinned Cornerman tree, 256aae231f0d238c77c7ed6b540eaa84ade57ddf) establishes a useful construction chain:
1. CornermanAuthority.cls:79–81 constructs MCP and web doors via the newDispatcher helper and supplies them to CmGateway.
2. Its helper at lines 103–108 constructs SessionDispatcher objects.
3. CornermanGateway.cls:20–22 retains the two door arguments.
4. Existing calls at lines 34 and 46 supply credential, frontDoor, operation/action and values. The hypothetical extra argument would change their positional interpretation; both must be reviewed. A strict-argument/compatibility test is needed, including verifying what happens to the former values argument.
5. Review access-control, gateway and existing compatibility tests before accepting. A direct test impact adapter is not yet bundled.

This manual source chain is not a claim that dev1 automatically resolves field/constructor dataflow. It shows the higher-value resolution the next ooRexx SLAM pass should automate, with provenance.

Second example: Cornerman.ShKeyVault.reveal, SleeperHoldVault.cls:139–149. Impact produces 14 candidate evidence rows, of which 13 were unresolved; review the static candidate in exportTenant (line 170) and dynamic service broker use. Evidence counts refer to the chosen sample and query, not the entire Alchemy estate.

Entry guidance: cornerman.rex is an executable package candidate; its reported package anchor is line 102, not a certified execution entry statement. In production follow dispatch/boot registration and build profiles to distinguish true entrypoints from tests, helpers and tooling.

## Reproduce

Extract precisely the table's immutable Git trees (verify their hashes; do not assume a branch tip stays unchanged). For each run bin/code-assist scan ROOT COMPONENT LINEAGE 1 git-tree:TREEHASH FRESH_SHARD; the lineage labels for this observed trial equal package names. Create a manifest of the private shard paths in table order, then query STATS, LOOKUP and IMPACT. Make a separate authorized candidate tree and change the specified signature; run COMPARE with the original root, candidate root, Dispatch, alchemy_secured_dispatch_v0.1-dev3, 1, 2 and a budget of 23. Use the fixture test for a portable reproducible demonstration requiring no Alchemy estate.

Raw private source archives and extracted real shards are deliberately excluded from the delivery. Package comparison and provenance have been checked locally.
