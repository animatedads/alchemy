# Memory Fabric XTP candidate11

Canonical Authentication Roles dev3 and Secured Dispatch dev6 integrated into protected reservations and verified native reads. Same canonical Storage dev24-zoning1 book; exact accepted-connection proof, per-principal resource scope, explicit domain/role/binding country restrictions, mutation-generation and expiry fences. No legacy unzoned opt-in. See docs/ROLE_ZONING.md. Candidate10 independently accepted. No field deployment claim.

# Memory Fabric XTP candidate10

Canonical Storage dev24-zoning1 policy book, generation-fenced read permits and exact earliest-attestation lease expiry for trusted allocation/placement. Candidate9 protected native read and digest diagnostic retained. See docs/ZONING.md. No live sovereign deployment claim.

# Memory Fabric XTP candidate9

Protected owner-side native read slices: actual Secured Dispatch METHOD checkpoint, exact authenticated peer/route scope, whole-block and per-slice SHA-256, quarantine after corruption. See docs/SECURED_NATIVE_READ.md. This is not yet a live native XTP data-plane deployment.

# Memory Fabric XTP candidate8

Expiring shared endpoint evidence, actual MI/MU backing footprint, pending-policy fences, and native protected reservation via Alchemy Secured Dispatch dev4. See docs/ZONING.md and docs/SECURED_RESERVATION.md. No field deployment claim.

# Memory Fabric XTP candidate7

Shared storage.fabric.zoning/0.1 data policy and endpoint book, with digested resident blocks. See docs/ZONING.md.

# Candidate6 sovereign memory zoning

See docs/ZONING.md in the executable package. Local qualification is not deployment certification.

# ooRexx Memory Fabric XTP Candidate 5 (dev34 protected read)

See `docs/XTP_DEV34_PROTECTED_READ.md`; requires actual XTP dev34 or newer, Memory Fabric dev10, Service Descriptors dev1, Operational Planner dev5. Client claims/ACKs and a service name are never memory access authority. Only encrypted XTP named service plus independently verified current key principal and Memory Fabric ACL may admit a read. Local DMA path remains intact.

**Status:** ooRexx fixture tests PASS; real native XTP34+LDAP/ED209 integration not yet qualified. Autobuilder is not running; source is published directly on a Git development branch, not by assuming a ready marker will be consumed.

# ooRexx Memory Fabric XTP 0.1-candidate4

Candidate3 extends the executable dev10+dev25 transfer-planning and sender-capacity candidate2 with **read ingress authority**. New source and tests: `src/MemoryXtpReadIngress.cls`, `tests/test_read_ingress.rex`, `tests/run_ingress.sh`. The `memory_fabric_gopher_sphere_v0.3` doctrine is shipped under `sphere/`.

**Not production remote memory I/O:** the real XTP named listener has NOT yet been bound to the ingress gate; the test authenticator/ACL are fixtures. Actual page bytes, lease authorization, cross-process memory commit, authenticated multicast and live ED209 route qualification remain open.

See `docs/READ_INGRESS_CANDIDATE3.md` and the inherited `docs/XTP_ADMISSION_DEV25.md`. The preferred local machine shared/DMA block bag is unchanged.

Run in a pinned dependency environment: `MEMORY_FABRIC_DIR=/.../dev10 SERVICE_DESCRIPTORS_DIR=/.../dev1 REXX_BIN=/.../rexx tests/run_ingress.sh`. Fail-closed when any dependency is missing.
