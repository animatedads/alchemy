# Local qualification

Pinned Alchemy main 2eae9e9b3c56c80630046fcbdb35366c272c015f.
ooRexx GitHub master 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd,
5.3.0 r0, Linux x86_64, 7 Dec 2026. Built from source; this is not
r13196 or a live ED209 run.

test_access_roles.rex: 19 assertions passed. Actual Access Permissions
PermissionPolicy construction, exact IDs, domain rejection, validity,
role catalogue signature, deterministic identity, epoch advancement,
revocation and detached snapshot restore. Snapshot persistence and
authenticated anti-rollback/failover on estate nodes still require
qualification. No Cornerman integration or production deployment claimed.

Re-run against accepted Crypto v0.8.4 (Autobuild receipt
20261207T163212Z-CHATGPT-oorexx_crypto-v0.8.4-014c7f): all 19
assertions passed on the local source-built interpreter.
