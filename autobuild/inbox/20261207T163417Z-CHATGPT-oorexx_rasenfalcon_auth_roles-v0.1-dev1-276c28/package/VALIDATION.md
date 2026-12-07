# Local qualification — 7 December 2026

Pinned Alchemy main 2eae9e9b3c56c80630046fcbdb35366c272c015f.
ooRexx GitHub master 3b5febd72dc3d26b90051de411a1d1b30fbbb3cd,
Linux x86_64 source-built 5.3.0 r0. Core runtime built; optional extension
build is not exhaustive. Not r13196 or ED209.

`test_roles.rex` and `test_wire_ldap.rex`: 76 successful assertions with
real ooRexx Security Manager method checkpoints, a fixture credential
directory and the estate SecretBrokerSimpleBindAuthenticator and WireUIResult.
The LDAP test does not contact a live customer LDAP service.
Denials check that the protected method body has no side effects.
The standalone reference dispatcher is illustrative; use the
estate-native alchemy_secured_dispatch for permission-domain composition.
No deployment, external service verification or production credential
provisioning is claimed. The in-memory session directory needs service
lifecycle/persistence decisions and production operational review.
See VALIDATION_TRANSCRIPT.txt for the observed final run.

Re-run against accepted Crypto v0.8.4 (Autobuild receipt
20261207T163212Z-CHATGPT-oorexx_crypto-v0.8.4-014c7f): all 76
assertions passed on the local source-built interpreter.
