# Brand UI v0.1-dev4

Native ooRexx development candidate. Start with BRAND_UI_JOURNAL set to a private path owned by the process, then run `rexx brandui.rex 18765`. Open http://127.0.0.1:18765/ on the same host. The runtime needs oosockets.cls and its native library. Run `sh qualify.sh` for direct model and HTTP tests.

Draft creation and edits use expected revisions. Accepted changes are appended to a local journal and replayed at startup. A malformed record stops startup. A failed write disables subsequent writes in that process. Publication remains denied.

## Limits

This is a loopback development preview. One process must exclusively own the journal. The journal has no cross-process lock, fsync guarantee, replication or automatic repair. Back up and inspect it before recovery. Do not expose this listener or use real customer data.

LDAP, Security Manager authorization, Wire events and intentions, native HTTPS and Grid placement and failover remain unintegrated. Estate acceptance and deployment require those integrations and real service qualification. Website Publisher remains separate.

## Qualification
Direct tests exercise revision conflicts, detached records, invalid input, journal replay, corrupt journal refusal, HTTP creation and editing, escaping, restart recovery and publication refusal. Run with ooRexx 5.3.0 r13938. Autobuilder owns acceptance results.
