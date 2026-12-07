# Zonal application authorization / dev5

Architecture: Tom Dyer. Implementation: CHATGPT.
Stream: rasenfalcon-auth-roles.

## One policy, separate authorities

The Memory Fabric sphere v0.6, article
`arch.memory-fabric.zoning`, requires one Security Manager-owned
StorageZoneBook, country-set intersection, exact digest-bound data
identities and complete attested route footprints, including reverse
control. Storage Fabric owns durable object residency and transfer;
Memory Fabric owns block generations/residency; neither authentication
nor a role can widen their policy. The authorization API consumes exactly
the same source pinned by Memory candidate7:

- upstream Storage candidate commit 4e6d29bfc57fb9032248c782b75facd47638b673
- accepted source location:
  `packages/oorexx_memory_fabric_xtp_candidate7/vendor/storage-zoning/StorageZoning.cls`
- SHA-256 `9a8aeae2be69ad8ec617edecc2b023dc838ce71ff296692f8d735d2a129e1e16`

The exact published source is a REXX_PATH dependency, not copied or
reimplemented here. Repin to the accepted Storage source when that
upstream release publishes its same contract. Pass the **same live
book** from the deployment authority, not a second application book.
No application-owned zone strings, IP inference or country defaults.

## Canonical public configuration additions

```rexx
cfg = .AuthorizationConfiguration~new("RECORDS","2","SERVICE","APPROVER",
              .DateTime~new,.nil,.nil,zoneAuthority)
cfg~defineDomain("RECORDS.WEB",.StorageZoneCountries~euUk)
cfg~defineRole("READER","1","UK reader","GB")
cfg~defineRole("ADMIN","1","EU/UK administration",.StorageZoneCountries~euUk)
/* define grants and allowSurface as before */
cfg~entryRule("RECORDS.WEB","ACTIVE",100,"ALLOW")
cfg~action("RECORDS.WEB","wire","drop","RECORDS","DROP",.array~of("oid"))
cfg~seal
ok = cfg~bindRole("B1","ALICE","ADMIN","TENANT:T1",.DateTime~new,.nil,
                  "SERVICE","GB")
```

Each of defineDomain, defineRole and bindRole requires explicit country
set when a zone authority is configured. Use the shared ISO country
canonicalizer: GB is not in EU, euUk is explicitly their union.
GLOBAL is an explicit unconstrained country set, not an unknown zone.
GLOBAL still requires known, current endpoints and all other rules.

Role binding cannot widen its role's declared countries. A role
definition allows only its own method grants in its own zone; a second
role cannot lend a different geographic permission to that grant.
The existing compiler emits only applicable exact ALLOW rules; applicable
explicit DENYs are not weakened by location. Role and binding zone are
canonical, binding snapshots retain zone, eligibility is in the
compilation cache identity. Missing a zone on either role or binding
in zonal mode denies ALLOW. Zoned roles cannot downgrade to the legacy
non-zonal compiler. Bootstrap / runtime use the same API as dev4;
query, available and invoke call the same authority. Do not expose
configuration or role authority to gateway/application handlers.

Data is required by default for every semantic action. Only the trusted
configuration may set action's last argument `.false` for an operation
that accesses no data (e.g. ping). Even that action has to pass domain,
role and binding geography plus independently verified route.
If data evidence is supplied, it is checked even for data-free actions.

## Trusted deployment adapter contract

`zoneAuthority~zoneBook` returns the current shared StorageZoneBook.
`zoneAuthority~contextFor(credential,principal,domain,door,action,target,method,args)`
resolves the exact verified connection and method operation, using
authoritative object/digest lookup, current workgroup and profile
membership and the actual selected socket/route/provider evidence.
All arguments are server-resolved except mapped scalar request fields;
never interpret a scalar country, principal, route or policy claim
as evidence. The credential is the server-bound verified-session
credential, not a payload field. Do not log it. Resolve only metadata,
do not run protected business methods in this adapter.

Return .nil on uncertainty, otherwise a Directory of:
- VERIFIED exact true, FROM and UNTIL DateTime validity interval;
- PRINCIPAL, DOMAIN, FRONT_DOOR, ACTION, OBJECT_ID (actual exact
  AlchemyObject identity), METHOD: correlated to the request;
- REVISION, WORKGROUP, PROFILE: nonempty stable attestation identifiers,
  valid for this authenticated subject, actual source/destination
  incarnations, current policy and selected connection;
- INGRESS_ENDPOINT, EXECUTION_ENDPOINT: actual typed endpoint IDs
  registered in the book; FORWARD_ROUTE and REVERSE_ROUTE dense arrays
  including source, destination and every transit hop in each direction;
- DATA dense array; each Directory has REF exposing exact objectId and
  64-hex digest, SOURCE_ENDPOINT, FORWARD_ROUTE, REVERSE_ROUTE from the
  actual resident/storage source to execution and back. Use Memory
  candidate7's exact MemoryZoneDataRef for a memory block; use Storage
  immutable object reference for durable storage. Include **every**
  data input and route that the method will access; derive inputs from
  actual trusted operation/object resolution, never from claimed client
  metadata.

A local leg is one identical known endpoint in both arrays; a nonlocal
leg must include a known typed ROUTE: identity and matching endpoints.
The book contains each endpoint's full attested country footprint,
covering all locations at which that endpoint/route can expose data.
Include all relevant recipient, execution node, data provider, staging,
spill/checkpoint, and reverse-control identities; additional legs can
be represented as data-source routes. No IP geolocation / unregistered
endpoint. A route attestation must fence actual transport/incarnation
and be current. The trusted deployment adapter—not a handler—must
enforce workgroup/profile and membership, authenticate the evidence,
bind current socket and data generation, and refuse incomplete lineage.
The gate validates freshness and exact request correlation.

The gate uses StorageZonePolicy~derive (intersection) for all data-input
policies and StorageZoneBook~check for every route against every input.
The union of actual endpoint footprints must be within the intersection
of data, application, role and role-binding country ceilings. Every
relevant endpoint is known even for GLOBAL. It creates a SHA-256
evidence identity binding the exact method/object, policy/endpoint
evidence, routes, workgroup/profile and revision. In the real Security
Manager METHOD callback, re-resolve evidence and compare book identity,
evidence identity, args and role epoch before permission evaluation and
again before returning an ALLOW to the interpreter. Query uses that same
gate. A changed policy/route/epoch cannot reuse an earlier query.
Pre-method zone denials are audited as ZONE_ADMISSION; method events
retain detached ZONE_EVIDENCE, no credential, data, raw args or policy
handles. Query is not itself an audit or an execution authorization.

## Boundary and remaining qualification

A login identifies a principal; it does not make all that principal's
roles exercisable in all zones. Zone can be resolved only when actual
authenticated connection, action and data are known. A role may therefore
be unusable on an otherwise valid authenticated session.

The qualification uses the exact shared Storage source, actual ooRexx
Security Manager, real role compiler and permission/security effect
chain, with a *fixture* trusted zone evidence provider. This package
does not invent actual live transport, LDAP/Grid attestation or data
lineage. A production integration must supply the real deployment-owned
adapter, authenticated policy/endpoint revisions and anti-rollback
durability, and enforce Storage and Memory's own zoning/leases/per-page
gates on all accesses, transfers, output derivation and mutations.
A pre-method check cannot establish arbitrary business-method dataflow,
nor provide a transactional guarantee across nodes; keep source admission,
actual per-operation fabric enforcement and secure transport. Explicit
legacyUnzoned exists for legacy fixtures/integration only; never use it
for zone-constrained data or workgroups. No real sovereign deployment
is claimed.

