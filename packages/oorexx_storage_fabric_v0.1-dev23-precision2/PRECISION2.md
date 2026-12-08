# Storage Fabric v0.1-dev23-precision2

Architecture: Tom Dyer. Code: ChatGPT. Candidate hotfix for Claude's Estate Jobs
request REQ-00008837. Base: accepted precision1 tree
`da0f0e2480b37474034a52b309d8154bad6a01aa` (Alchemy main
`d2a954b9cca419ed271a4216869c5ea674d2886e`).

Deployment projects package file directories onto REXX_PATH, not the package
root. `::requires "src/StorageFabric.cls"` therefore failed in StorageStreaming
with ooRexx 43.901. The same defect was present in StorageBinding, StorageFuse,
StorageFuseRpc, StorageGoogleDrive, StorageRelation and StorageApiClientBridge.
All seven local dependencies now use class basenames. The optional API Client
dependency remains a basename and must be present in its separate namespace.

The isolated namespace regression runs each class independently in an unrelated
directory, with only the class-containing directories on REXX_PATH. It then runs
the existing large-file, checkpoint and verified streaming transfer tests from
the same working directory. Existing precision1 changes are retained. No
Storage API, protocol, transfer logic, execution policy or data format changes.

This candidate is not a reconciliation of any separately developed zoning or
dev24 line. Historical validation/provenance files relate to their stated versions.

## Autobuild resubmission (R2)

The first field run passed both the isolated namespace and large-file
precision gates. The parallel-fetch pressure test failed because the pinned
Operational Planner dev5 checkout does not include the generated `bin/opctl`.
The test harness now compiles that executable from the pinned source in an
isolated temporary directory, without modifying the estate repository.
The planner's actual policies and the 1,000-cycle pressure assertions are
unchanged. This is a qualification harness fix only.
