# ooRexx Access Roles v0.1-dev1

Architecture: Tom Dyer. Implementation: CHATGPT. Stream: rasenfalcon-auth-roles.

A role is a policy template, **not** an independent authority. RoleAuthority
compiles an attributed, sealed AccessPrincipal, active server-owned bindings,
a sealed role catalogue, a domain ceiling and a finite set of admitted
RoleSurface descriptors to an actual sealed ooRexx Access Permissions v0.2
PermissionPolicy. Only the existing PermissionAuthority / Security Effect
engine decides execution. Default DENY. Priority and equal-priority DENY are
the existing PermissionAuthority semantics.

RoleGrant, RoleDefinition, RoleCatalogue, RoleBinding, RoleBindingStore,
ScopeCeiling, RoleSurface, RoleAuthority and RoleCompilation are implemented.
The catalogue and compiled policies have deterministic SHA-256 identities;
RoleCatalogue~sign uses the existing AccessPermissionsSigner. Catalogue and
ceiling are immutable after boot. Scope templates are expanded exclusively
from the binding's exact TENANT/COMPANY scope; a '*' means that same binding
scope, not every tenant. Class/method patterns are expanded over known exact
surface methods; no wildcard in a generated principal, object, class or
method rule. Unbound, expired, revoked, unknown, cross-tenant and outside
ceiling grants cannot widen policy. The identity identifier space uses
Access Permissions' case-canonical uppercase convention.

Example (trusted host only):

```rexx
g = .RoleGrant~new("READ",100,"ALLOW","NOTESSURFACE","READ","TENANT:{TENANT}")~seal
role = .RoleDefinition~new("VIEWER","1","Read notes")~addGrant(g)~seal
catalogue = .RoleCatalogue~new("NOTES","1")~addRole(role)~seal
bindings = .RoleBindingStore~new
bindings~bind(.RoleBinding~new("B1","ALICE","VIEWER","TENANT:T123",.DateTime~new,.nil,"SERVICE")~seal)
ceiling = .ScopeCeiling~new("NOTES.WEB")~allow("NOTESSURFACE","READ")~seal
authority = .RoleAuthority~new(catalogue,bindings,.array~of(ceiling))
/* actual surface IDs are supplied by SecuredSurfaceRegistry */
surface = .RoleSurface~new("ACTUAL-OBJECT-ID","NOTESSURFACE","READ","TENANT:T123")
compiled = authority~compile(principal,"NOTES.WEB",.DateTime~new,.array~of(surface))
```

BindingStore is a guarded in-memory reference with monotone per-principal
epochs, no binding-ID reuse and detached serializable snapshot/restore.
Host supplies authenticated, atomic durable snapshot storage and anti-rollback/
single-authority replication; this package does not yet provide a production
database persistence or multi-node transaction implementation. Revalidate per request (including temporal binding validity), not just on an
epoch change. Bounded compilation caching uses exact current active binding
content, epoch, principal/domain, and finite surface identities; expiry or
replacement cannot reuse an old policy.
A changed catalogue or ceiling requires replacement of the trusted authority
and dispatcher configuration. Policy identity is stable for identical
catalogue, ceiling, bindings, epoch and actual object identities; restoring a
different object identity intentionally changes authorization.

The trust boundary is the host: no request-derived RoleSurface descriptors,
role grants, bindings or attributes. A role administration protected surface
must enforce the administrator's own exact resource scope before changing a
binding; such application-specific implementation is not yet supplied.
