# Protected verified native reads — candidate10 (extends candidate9)

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.

## Data path

The authority remains the shared StorageZoneBook candidate commit
a22fdac440a5751ce4de4856b1e7e630c4b28838 (REQ-00008399). No alternate
country catalogue or custom permission mechanism is introduced.

1. The MU owner publishes an immutable generation-specific
   MemoryZonedBlockRef with the authoritative whole-content SHA-256.
   The private native MemoryBlockBag and handle are matched to actual
   block ID, generation, offset, size, owner epoch, MU identity, provider
   generation/boot identity and current owner-service MI attachment.
2. The trusted owner constructs MemoryVerifiedNativePages, after trusted
   publication. It reads the block's bounded logical slices using the
   real native connector and computes the whole SHA-256 plus a per-slice
   index; the index is admitted only if the complete digest matches the
   authoritative reference. This is local owner-only initialization,
   never a privileged capability passed to a network caller.
3. MemoryXtp34ReadBridge resolves an actual accepted socket's encrypted
   named-service metadata and current LDAP key identity, independently
   checks the existing ACL, frame and replay constraints, and obtains a
   read-only permit. The actual native listener integration remains open.
4. The trusted host uses permit~readContext(clock~epochMilliseconds) to
   derive a stable exact role scope (not a permission token). It covers
   workgroup, profile, digest-bound data identity, allowed-country set,
   authenticated peer, source/destination incarnation and segmented
   physical footprint and forward/reverse route IDs and country sets.
   Physically changed paths, including otherwise permitted countries,
   conservatively require newly admitted scope. Equivalent role scope can remain valid, but candidate10 read permits are
   fenced by any book generation change; new admission is required.
5. MemoryReadSurfaceFactory builds one sealed registry for the exact permit
   and canonical central principal/domain. It registers only READPAGE
   on a MemorySecuredPageRead object, with that exact derived scope.
   Access Roles / ApplicationAuthorization provide actual permission
   configuration; an independently verified credential must resolve to
   the same canonical peer as transport authentication. The trusted host
   must maintain the identity mapping and keep the registry private.
6. For each logical slice, the native interpreter METHOD checkpoint
   enforces the current role and exact object permission. The protected
   operation resolves pageContext immediately before the native read and
   again before releasing the bytes, checking aligned authorized window,
   current identity, key, ACL, TTL, generation/owner epoch, country policy,
   provider/workspace/route evidence, and exact current scope. It uses
   package-private native source methods, current attachment, and digest
   verification of the actual returned bytes. Any detected native source
   corruption/read failure quarantines the source until trusted rebuild.
7. Successful return is detached uppercase hex to the specifically
   approved credential-bound service ingress; READ_DENIED is a business
   denial even if the dispatcher outcome~ok is true. An advisory query
   is never a read. No raw handle, bag, permit or policy object is returned.
   The native source accessor is package-private, and direct gateway
   protected calls are refused by real Security Manager semantics.

## Bounds and operational caveats

This is a bounded control/qualification data path through Secured Dispatch.
It supports blocks <=16 MiB and <=65,536 logical slices of at most 512 KiB
(each output hex string stays within Secured Dispatch's 1 MiB projection
limit). Native large pages can have smaller logical slices; this does not
promise the eventual zero-copy 2 MiB XTP transfer path. Crypto v0.8.5
Foreign Runtime can accumulate input for whole-block hashing; the bounded
block limit explicitly prevents unbounded memory copying. The page index
does not retain the block data. Production should publish immutable
native digest evidence and avoid serializing resident bulk data through
control endpoints; never put these read results into Queue Fabric metadata.

The test builds the real dev10 native connector and reads/writes actual
local native bag bytes; uses actual Secured Dispatch dev4, Access Roles
dev2, PermissionAuthority, Security Effect, and Crypto v0.8.5. It uses
synthetic socket/LDAP/session, ACL/physical attestation and policy facts.
Both pure ooRexx fallback and actual Native Crypto provider runs are
required. The provider runner checks completed operations and zero fallback.

The accepted Secured Dispatch dev5 (tree
6e559f73981e86ccb82d73cab096bc0638ae5b44) and Access Roles dev3
(tree 534ff0f3eb697f4266038f96a2347695a249c11a) add canonical role
zone constraints. However, dev5's AuthorizationDataRef only accepts a
bare 64-character SHA-256, whereas the immutable MemoryZoneDataRef and
its shared policy book store the exact canonical sha256: prefix. The
actual dev5 gate denies this valid Memory identity and accepts a
separate bare-digest Storage control. Stripping the prefix does not
resolve the exact policy, and issuing an alias is forbidden.

The diagnostic at tests/run_dispatch_dev5_digest.sh qualifies the actual
accepted dev5 gate and a temporary copy with the upstream repair proposed
in compat/authorization-dev5-memory-digest.patch. The proposed repair
validates either syntax without changing the digest stored or looked up.
Both modes deny mismatched digest and suspended authority. This patch is
not an accepted Secured Dispatch release. Candidate9 retains the accepted
dev4/dev2 protected pair with independently current exact shared zone
checks; does not claim dev5 role-zone compilation or integration. An
upstream accepted fix and a canonical live context adapter are mandatory
before deploying the new zonal dispatcher on memory operations.

No production deployment claim: still requires live source/provider
attestation, sealed canonical policy book with anti-rollback,
session-to-XTP socket identity binding, actual encrypted XTP send and
receiver merge with integrity/credit accounting, revocation during
in-flight dispatch and final transmission/irreversible commit, native
DMA/swap/core dump/cache isolation, replay persistence, cluster placement
and RTO recovery. Read authorization confers no write, attachment,
movement, checkpoint or replication authority.
