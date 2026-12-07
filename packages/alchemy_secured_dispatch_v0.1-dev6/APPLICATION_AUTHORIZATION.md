# The application authorization API (v0.1-dev6)

**Normative integration path for new applications, regardless of transport.**
Architecture: Tom Dyer. Implementation: CHATGPT. Stream: rasenfalcon-auth-roles.

Use `::requires "ApplicationAuthorization.cls"`. Every application must use
the same authority configuration and session ingress API. Wire, MCP, SMTP,
IMAP, SIP and other transport handlers are not permission engines. Do not
maintain role tables, role checks, account-state branches, UI-only controls,
dynamic dispatch or separate copies of permission logic in them.

## Three boundaries

1. **Trusted authorization administration** uses AuthorizationConfiguration.
   It declares the complete rules, action names, argument fields, domains,
   admitted class/method ceilings and role grants. Its rule configuration
   is immutable after seal. The trusted role administration service owns
   bindRole/revokeRole and durable storage.
2. **Trusted service bootstrap** uses start to create one
   ApplicationAuthorization service for each application/transport domain.
   Server-side identity/session verification produces a credential binding.
   The host creates a sealed ingress with service~session(credential,frontDoor).
   Give only that ingress to the gateway, not the configuration or service.
3. **Gateway** uses ingress~query(action,detail), ingress~available(action,detail)
   or ingress~invoke(action,detail). There is no method name, object receiver,
   principal, domain, role, or grant supplied as authorization data by the
   client. Business surfaces do not call these methods to enforce access:
   they are protected methods enforced by the actual interpreter Security
   Manager. They may validate ordinary arguments and business invariants.

## Supported methods

| Object | Method | Purpose |
|---|---|---|
| AuthorizationConfiguration | new(family,version,author,approver,effectiveFrom,effectiveUntil,bindingStore,zoneAuthority,legacyUnzoned) | Default-deny configuration; use a trusted shared-book zoneAuthority. Optional store is a trusted dependency. Explicit legacyUnzoned=.true is for non-zonal migration only. |
| | defineDomain(domainId,countries) | Fixed exact, unique application scope with explicit country ceiling. |
| | allowSurface(domainId,classPattern,methodPattern) | Scope ceiling; never grants a permission on its own. Explicitly name methods where possible. |
| | defineRole(roleId,version,description,countries) | Declare a role and its country ceiling. |
| | grant(roleId,grantId,priority,action,classPattern,methodPattern,scopeTemplate,maxDisposition,requiredConstraint) | ALLOW or DENY using existing role compilation and PermissionAuthority. Last three optional. |
| | entryRule(domainId,ruleId,priority,action,principalPattern,attributes) | AccessControlRule; ALLOW always requires trusted ACCOUNT_STATE=ACTIVE. Last two optional. |
| | action(domainId,frontDoor,name,kind,methodName,argFields,dataRequired) | Route and scalar fields specified once. dataRequired defaults true; only explicitly data-free operations may set false. |
| | seal() | Seal all rules, maps, catalogue and ceilings. Use a new reviewed configuration version for rule changes. |
| | bindRole(bindingId,principalId,roleId,scope,validFrom,validUntil,grantedBy,countries) | Trusted administration; binding countries cannot widen the role. Store changes epoch. |
| | revokeRole(bindingId,at,revokedBy) | Trusted role administration only; next request rechecks epoch. |
| | bindingSnapshot() | Detached snapshot for trusted persistence (not a grant or permission input). |
| | start(domainId,authenticator,surfaceFactory,resolverFactory,authRing,accessAuthority,permissionAuthority,gatewayPackages,capabilityBroker) | Create fixed-domain service; final broker optional; probes and locks gateway packages. |
| ApplicationAuthorization | session(credential,frontDoor) | Create a sealed, server-credential-bound session ingress; reject unknown front door for domain. |
| | auditEvents() | Host-only detached checkpoint audit. |
| SecuredIngress | query(action,detail) | Structured advisory result (ok/code/value), no protected send or capability consumption. |
| | available(action,detail) | Boolean projection of query~ok. |
| | invoke(action,detail) | Independently admit and execute via real Security Manager checkpoint. |
| McpSecuredAdapter | toolsCall(action,detail) | Existing MCP adapter delegates to invoke. |
| WireSecuredVisibilityPolicy | allows(app,message) | Existing Wire visibility delegates to available. |
| WireUISecuredApplication | dispatchSemanticAction(action,message) | Existing Wire action delegates to invoke. |

Use the same sealed ingress for the UI query and the actual invocation.
Do not pass an earlier query result back as an authorization token.
The credential is resolved and the current role bindings, scope ceiling,
Access Control policy, Security Effect and PermissionAuthority are checked
again on invocation. Both paths use the same dispatcher process. Query
does not send the method and does not consume a one-time capability.
Query is not a promise of successful execution: roles, account state,
object/security state, capability validity and arguments may change.
Use result~ok for visibility and a generic public denial when appropriate;
detailed code is for trusted server diagnostics, not blanket client exposure.

## Example

Trusted boot:

```rexx
cfg = .AuthorizationConfiguration~new("RECORDS","1","SERVICE","APPROVER",
          .DateTime~new,.nil,.nil,zoneAuthority)
cfg~defineDomain("RECORDS.WEB","GB")
cfg~allowSurface("RECORDS.WEB","RECORDSURFACE","READ")
cfg~allowSurface("RECORDS.WEB","RECORDSURFACE","DROP")
cfg~defineRole("READER","1","Read records","GB")
cfg~grant("READER","READ",100,"ALLOW","RECORDSURFACE","READ")
cfg~defineRole("ADMIN","1","Manage records",.StorageZoneCountries~euUk)
cfg~grant("ADMIN","READ",100,"ALLOW","RECORDSURFACE","READ")
cfg~grant("ADMIN","DROP",100,"ALLOW","RECORDSURFACE","DROP")
cfg~entryRule("RECORDS.WEB","WEB:ACTIVE",100,"ALLOW")
cfg~action("RECORDS.WEB","wire","read","RECORDS","READ",.array~of("oid"))
cfg~action("RECORDS.WEB","wire","drop","RECORDS","DROP",.array~of("oid"))
cfg~seal
ok = cfg~bindRole("B1","ALICE","READER","TENANT:T1",.DateTime~new,.nil,"SERVICE","GB")
if \ok then raise syntax 88.900 array("Trusted binding failed")
service = cfg~start("RECORDS.WEB",authenticator,surfaceFactory,resolverFactory,
                    authRing,accessAuthority,permissionAuthority,gatewayPackages)
ingress = service~session(verifiedCredential,"wire")

::requires "ApplicationAuthorization.cls"
::requires "StorageZoning.cls"
```

Gateway code (only receives the sealed ingress):

```rexx
detail = .table~new
detail["oid"] = "12345"
visible = ingress~available("drop",detail)
decision = ingress~query("drop",detail)
result = ingress~invoke("drop",detail)
```

Alice's read-only grant allows READ on her exact admitted tenant scope.
DROP is denied at its actual protected METHOD. Changing a URL, visible
button, command, role claim or supplied scope does not change this outcome.
The example requires the deployment-owned zoneAuthority described in [ZONAL_AUTHORIZATION.md](ZONAL_AUTHORIZATION.md), and the normal trusted dependencies: the surface
factory must admit the actual RecordSurface under kind RECORDS and scope
TENANT:T1 (or an appropriate server-resolved tenant), and provide real
Security Effect resolution, authentication and signing authorities.

## Contracts and limitations

- Authentication provider supplies a verified principal, exact application
  domain and trusted account state; an absent/non-ACTIVE state denies entry.
- Scope wildcard in a grant is expanded only to matching finite admitted
  methods at the binding's exact scope, never all tenants.
- A semantic action mapping is NOT a permission. Its target must be admitted,
  within the domain ceiling and permitted by compiled role rules plus the
  actual Security Effect. Explicit DENY is evaluated by PermissionAuthority.
- Registry admission, real object identity, capability-purpose requirements
  and Security Effect resolution still belong to the trusted object factory.
  They are not alternate application role tables. Sensitive actions must
  consume their capability inside the protected method before side effects.
- Scope/role/entry/action configuration is sealed; change through reviewed
  version replacement. Live binding administration is separate; bindRole
  and revokeRole are trusted infrastructure calls, not public/admin web
  routes. A protected ROLEBIND/REVOCATION administration surface, delegated
  admin policy, atomic anti-rollback storage and operational audit export
  remain deployment requirements. Do not expose the builder to an end user,
  handler, gateway or uncontrolled plugin. Do not pass raw store/authority,
  service or surface references to such code.
- SourceAdmission flags common authority construction in GATEWAY/SURFACE
  zones. This is a conservative review aid, not a universal proof of
  information flow or a full process sandbox. A production deployment must
  enforce a trusted full source/dependency closure and avoid untrusted code.
- SessionDispatcher, ActionMap and manual SecuredIngress binding are
  retained for older integrations and infrastructure internals. They are
  not the recommended application-facing configuration/query interface.
  Reference RFRolePolicy is not a production authorization authority.
- No change to native PermissionAuthority, Security Manager,
  cryptographic algorithm, or Security Effect semantics is made here.


## Mandatory zoning for new configuration (dev5 onward)

See [ZONAL_AUTHORIZATION.md](ZONAL_AUTHORIZATION.md). New configurations
require a trusted zone authority and explicit domain/role/binding country
sets. Existing dev4 configurations can be migrated via explicit
legacyUnzoned=.true only for truly unzoned operations. Do not use the
legacy mode for sovereign data, role grants or workgroups. Existing
low-level RoleAuthority/SessionDispatcher legacy calls cannot exercise
a zoned role without zonal admission. The normal application query/invoke
API is unchanged. Every configured action defaults to requiring exact
digest-bound data input evidence.
