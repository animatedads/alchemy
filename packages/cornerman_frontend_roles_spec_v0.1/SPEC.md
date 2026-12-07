# Cornerman front end: roles-based, Security Manager-enforced method gating

**Specification v0.1**, for the `rasenfalcon-auth-roles` stream (ChatGPT) and for Cornerman (Claude).

- **Architecture:** Tom Dyer, 7 Dec 2026 15:05. The Security Manager knows the user, the roles and the application scope, and it locks the system down method by method. The only route is the approved route. Wire keeps the logic on the server.
- **Specification:** written by Claude (Opus 5.5), 2026-12-07, from a read of the estate on origin/main. Every existing class named here was read, not recalled.
- **Status:** a specification. Nothing in it is built yet. Expectations must be sealed before code, as in every Cornerman package.

---

## 1. The problem and the rule

In an ordinary web application the front end hides `/?drop&oid=12345`. The engine still runs `execute(command, param)`, which can still fire `web_drop(param)`, because `web_drop` is still in the code base. So every handler grows its own guard:

```rexx
if user~isLoggedIn & \user~accountSuspended then ...
```

That guard is repeated in every handler. One forgotten copy is a breach.

**The rule this specification enforces:** a business operation runs only if the interpreter's Security Manager allows that exact method, for that principal, on that object, in that application scope, at the moment of the call.
- The default is deny.
- No business code checks authority itself.
- A method that exists in the code base but is not granted cannot run, whichever path names it.

---

## 2. What the estate already has (read on origin/main, 7 Dec 2026)

| Kit | What it gives | Facts relied on |
|---|---|---|
| `alchemy_objects_v0.8` (`AlchemySecurity.cls`, `AlchemyObject.cls`) | `AlchemySecurityManager` (METHOD, CALL, COMMAND, REQUIRES, LOCAL, ENVIRONMENT and STREAM checkpoints); `AlchemySecurityPolicy` (DENY first, then CAPABILITY, then ALLOW; default DENY); `AlchemyCompositeSecurityPolicy` (service policy, then tenant policy; a tenant can only narrow); `AlchemyCapabilityAuthority` (object-, operation- and purpose-bound MAC capabilities with expiry, revocation and single use); `AlchemyAdoptionVerifier` (admission at BASE, STANDARD or SECURE_READY); quotas; audit events | On ooRexx 5.3.0 r13196, a secured routine calling a **PROTECTED** method raises a METHOD checkpoint with OBJECT, NAME and ARGUMENTS. Returning `.false` lets the method run. A deny raises syntax 98.948 and the body does not run. The manager refuses to construct unless the runtime profile has been observed in this process. **Static `::requires` is not seen by the manager.** |
| `oorexx_access_permissions_v0.2` | Three separate layers: authentication attribution (`AccessPrincipal`, `AuthenticationAssertion`); Access Control, the "enter the building" step (`AccessControlRequest/Rule/Policy/Authority`, contextual attributes); Permissions over exact principal × object id × class × method (`PermissionRequest/Rule/Policy/Authority`). `AlchemyPermissionPolicyAdapter` puts Permissions behind the Security Manager. `AlchemyAccessControlledDomain~enter` gives an `AlchemyAccessControlledSession` whose `secure(executable)` attaches the session's Security Manager. | An Access Control ALLOW is never a method capability. Proofs are evidence, not authority. Request principal must equal attributed principal. Rules: highest priority wins; at equal priority DENY wins; the default is DENY. **There is no roles layer: rule subjects are principal-id patterns.** |
| `security_effect_v0.14` | A Security Effect assessment per invocation, and invocation freshness | `PermissionRequest` cannot be sealed without an assessment bound to the same principal, object and method. |
| `wire_ui_server_v0.17` (`WireUIApplication`) | A server-authoritative UI. `handleAction` checks application, session and access-point ownership, the view, the site release, that the action is bound to the element, availability at the rendered revision, staleness, `securityPolicy~allows(app, message)` and the workspace context, then calls `dispatchSemanticAction(action, message)` | Visibility and availability are UI facts, not authority (FederationBank Staff Wire UI: "A visible/enabled UI action is not authority"). |
| `examples/federationbank_staff_wire_ui_v0.1` | A working pattern: a Wire action leads to a real Security Manager method-permission admission, then to business authority | Its test proves that method proof does not imply business authority, access control or authentication. |
| `newshell_llm_v0.1-dev7` (`ShellSecurity.cls`) | A path-scoped METHOD policy on a secured routine | **Found 24 Nov 2026: only the code the manager is attached to is checked. Trusted code runs unchecked.** Built-ins such as `.File`, `.Stream` and `value(,,'ENVIRONMENT')` are not seen. |
| Cornerman v0.1-dev5 | Authentication: e-mailed one-time link sign-in (web session) and OAuth 2.1 bearer tokens for MCP. Operations: hold, slots, opinion, policy, Fronted. | Today authority sits in `if` checks inside `ShCornerman` (resolve the session; `pol \== .nil`; user-channel-only methods). This specification removes them. |

**Consequence.** Build one new layer, **roles**, and one new **secured dispatch** kit on top of what exists. Don't build a competing authority system. This matches ChatGPT's own finding on the `rasenfalcon-auth-roles` stream.

---

## 3. The three things the Security Manager must know

| Tom's requirement | Layer | Object |
|---|---|---|
| **Knows the user** | Authentication attribution | A sealed `AccessPrincipal`, plus an `AuthenticationAssertion` made by the service over the exact request. The source is a Cornerman web session or an OAuth access token; the service key is in `<secrets>`. |
| **Knows the application scope** | Access Control (domain) | One `AlchemyAccessControlledDomain` per application scope, entered with attributes such as channel, zone and account state. |
| **Knows the roles** | **Roles (new)** | Role bindings in force for that principal in that scope, compiled at entry into a sealed per-session `PermissionPolicy`. |

Enforcement is then the existing chain: the session's Security Manager, `AlchemyPermissionPolicyAdapter`, Security Effect, `PermissionAuthority`, and the protected method.

---

## 4. Request path (both front doors, one route)

```
Browser (Wire UI JS)                 MCP client (Claude, ChatGPT, ...)
      |  UI_ACTION                          |  tools/call + Bearer
      v                                     v
 HTTPS listener (gateway package: secured with the NO-SESSION policy, R4)
      |  web session cookie                 |  OAuth access token (dev5)
      v                                     v
 Authenticator: AccessPrincipal + AuthenticationAssertion (service-signed)
      |
      v
 AlchemyAccessControlledDomain(scope)~enter   -- e.g. CORNERMAN.WEB or CORNERMAN.MCP
      |   Access Control: who may enter this application at all
      v
 RoleAuthority~compile(principal, scope, now) -- sealed per-session PermissionPolicy
      |   (role grants, intersected with the scope's ceiling, object scopes expanded)
      v
 AlchemyAccessControlledSession (owns its AlchemySecurityManager)
      |
      v
 SecuredDispatcher: a Routine secured with the session manager (R4, R5)
      |   ActionMap: action/tool name -> (surface kind, METHOD), sealed at boot
      v
 Surface object (AlchemyObject descendant, SECURE_READY)
      |   PROTECTED method  <-- the METHOD checkpoint fires here: allow or 98.948
      v
 business code (trusted; plain argument validation only)
```

Wire UI and MCP share everything after authentication. A feature exists for a user only if three things hold:
- it is in the ActionMap;
- it is on a surface as a PROTECTED method;
- a role grants it in that scope.

Remove any one and the feature is unreachable.

---

## 5. The roles layer (new package `oorexx_access_roles` v0.1, rasenfalcon-auth-roles stream)

### 5.1 Objects

- **`RoleGrant`**: the unit of authority, sealed. Fields:
  - `grantId`;
  - `action` (ALLOW or DENY);
  - `classPattern` and `methodPattern`;
  - `objectScopeTemplate`, for example `TENANT:{tenant}`, `COMPANY:{company}`, `SERVICE:CORNERMAN` or `*`;
  - `maxSecurityDisposition`;
  - optional `requiredSecurityConstraint`;
  - `priority`.

  The fields map one-to-one onto `PermissionRule`, except the object scope, which is a template.
- **`RoleDefinition`**: `roleId`, `version`, `description`, `grants`, sealed.
- **`RoleCatalogue`**: every `RoleDefinition` for one application family, with version and SHA-256 content identity, sealed. It is signed with the catalogue key; the signature is evidence, not authority.
- **`RoleBinding`**: `bindingId`, `principalId`, `roleId`, `scope` (for example `TENANT:T123` or `COMPANY:abc`), `validFrom`, `validUntil`, `grantedBy`, `revokedAt`. Stored in the service's state root, so it survives failover by snapshot (contract C1).
- **`ScopeCeiling`**: for each application scope (domain), the class and method patterns that scope may ever grant. A role cannot exceed its scope's ceiling.
- **`RoleAuthority`**: `compile(principal, domainId, attributes, now)`. Answers a sealed `PermissionPolicy` whose rules all have `subjectPattern` = that exact principal id, plus a `RoleCompilation` evidence record: the catalogue identity, the bindings used and the policy identity.

### 5.2 Compilation rules

1. Take the principal's bindings in force at `now`: valid, not revoked, and with a scope that applies to the domain.
2. For each binding, take the role's grants and expand `objectScopeTemplate` from the binding's scope. For example, `TENANT:{tenant}` with scope `TENANT:T123` becomes `TENANT:T123`. A template that can't be filled from the binding is dropped, not widened.
3. Intersect each grant with the domain's `ScopeCeiling`. A grant outside the ceiling is dropped and recorded in the evidence.
4. Emit `PermissionRule`s whose subject is the exact principal id. DENY grants keep DENY. The policy default is DENY.
5. Seal the policy. Its identity is the SHA-256 of its canonical text. Retain the `RoleCompilation`.
6. No bindings means a policy with no ALLOW rules. The session can still exist; every protected call is denied.

### 5.3 Changes take effect without code checks

- **A binding, the catalogue or a ceiling changes:** `RoleAuthority` advances an **authority epoch** for the affected principals. A session carries the epoch it compiled at. The SecuredDispatcher checks the epoch once per request, before dispatch, as part of the session lookup and not in business code. On a mismatch the session is closed and re-admitted, which recompiles the policy.
- **Suspension:** suspending an account is a binding change (every binding revoked) plus an Access Control attribute `ACCOUNT_STATE=SUSPENDED`, which no domain rule admits. Entry fails and existing sessions are closed at their next request.

This replaces every `isLoggedIn` and `accountSuspended` check.

---

## 6. Application scopes for Cornerman (domains and their ceilings)

| Domain | Entered by | Ceiling: classes the domain can ever reach | Never in its ceiling |
|---|---|---|---|
| `CORNERMAN.MCP` | OAuth bearer (dev5 C8) | `CmTenantSurface` (hold, slots, opinion prepare/status, policy statement/record, Fronted open/fetch/return/retain/status) | Everything on `CmUserChannelSurface`, `CmCompanySurface` and `CmOperatorSurface` |
| `CORNERMAN.WEB` | Web session, from the e-mailed link | `CmTenantSurface` (read-only methods), `CmUserChannelSurface` | `CmCompanySurface`, `CmOperatorSurface` |
| `CORNERMAN.ADMIN` | Web session, with attribute `ROLE_SURFACE=ADMIN` and second factor (TOTP, kit `oorexx_callback_auth`) | `CmCompanySurface` | `CmTenantSurface` writes, `CmOperatorSurface` |
| `CORNERMAN.OPS` | Local operator CLI (`cornerman.rex`), host-attested | `CmOperatorSurface` | All tenant and company data surfaces |

`CmUserChannelSurface` holds what a model must never do for itself:
- confirming a billed opinion;
- acknowledging a policy statement;
- overriding a forbidden purpose;
- Fronted upload, confirm and download;
- confirming a longer retention;
- registering and removing provider keys;
- revoking an OAuth client.

These are kept out of the model's reach because they are outside the `CORNERMAN.MCP` ceiling. Today the same rule is a convention in code. Under this design no role can grant them to an MCP session.

---

## 7. Surfaces and the ActionMap (Cornerman)

### 7.1 Surfaces

Every surface is an `AlchemyObject` descendant admitted at SECURE_READY. Every business method on it is **PROTECTED**. Its `alchemyObjectId` carries the scope it acts on:

| Surface class | Object id | Protected methods (from the existing Cornerman operations) |
|---|---|---|
| `CmTenantSurface` | `TENANT:<tenant>` | `HOLDCHECK`, `HOLDREFRAME`, `SLOTSTORE`, `SLOTSEARCH`, `SLOTRECALL`, `OPINIONPREPARE`, `OPINIONSTATUS`, `POLICYSTATEMENT`, `POLICYRECORD`, `FRONTEDOPEN`, `FRONTEDFETCH`, `FRONTEDRETURN`, `FRONTEDRETAIN`, `FRONTEDSTATUS` |
| `CmUserChannelSurface` | `TENANT:<tenant>` | `OPINIONCONFIRM`, `OPINIONSEND`, `POLICYACKNOWLEDGE`, `POLICYOVERRIDE`, `FRONTEDUPLOADPAGE`, `FRONTEDPREPARE`, `FRONTEDCONFIRM`, `FRONTEDDOWNLOAD`, `FRONTEDCONFIRMRETAIN`, `KEYREGISTER`, `KEYREMOVE`, `OAUTHREVOKECLIENT`, `OAUTHCONSENT` |
| `CmCompanySurface` | `COMPANY:<company>` | `SUMMARIESEXPORT`, `EVENTSLIST`, `POLICYPUBLISH`, `ROLEBIND`, `ROLEREVOKE` |
| `CmOperatorSurface` | `SERVICE:CORNERMAN` | `HEALTH`, `DRAIN`, `SNAPSHOT`, `RESTORE`, `DRILL`, `MIGRATE` |

A user's session can only ever be handed surface objects for its own tenant: the SessionDispatcher builds them from the session's own principal. A grant is also bound to the object id (`TENANT:{tenant}`). So a granted method on another tenant's object is denied by the checkpoint, not by an `if`.

### 7.2 ActionMap

One sealed table, loaded at boot and content-hashed. It maps each front-door name to a surface kind and a method:

```
mcp:hold.check           -> TENANT  HOLDCHECK
mcp:fronted.return       -> TENANT  FRONTEDRETURN
wire:OPINION.CONFIRM     -> USER    OPINIONCONFIRM
wire:FRONTED.DOWNLOAD    -> USER    FRONTEDDOWNLOAD
admin:EVENTS.LIST        -> COMPANY EVENTSLIST
ops:snapshot             -> OPERATOR SNAPSHOT
```

There is no other way from a name to a method. The dispatcher never calls `send`, `sendWith`, `run` or `interpret` with a name that came from a request; it uses only the name stored in the map.

---

## 8. Roles for Cornerman v1

| Role | Scope | Grants (ALLOW unless marked) |
|---|---|---|
| `CORNERMAN.USER` | `TENANT:{tenant}` | `CmTenantSurface.*` on `TENANT:{tenant}`; `CmUserChannelSurface.*` on `TENANT:{tenant}` |
| `CORNERMAN.USER.READONLY` | `TENANT:{tenant}` | `CmTenantSurface.{SLOTSEARCH,SLOTRECALL,POLICYSTATEMENT,FRONTEDSTATUS,OPINIONSTATUS}`; DENY `*.FRONTEDDOWNLOAD` |
| `COMPANY.ADMIN` | `COMPANY:{company}` | `CmCompanySurface.*` on `COMPANY:{company}` |
| `COMPANY.AUDITOR` | `COMPANY:{company}` | `CmCompanySurface.{SUMMARIESEXPORT,EVENTSLIST}` |
| `SERVICE.OPERATOR` | `SERVICE:CORNERMAN` | `CmOperatorSurface.*` |

Signing up binds `CORNERMAN.USER` to the new account's tenant. A company admin binds roles only inside its own company, because `ROLEBIND` is itself a protected method on `COMPANY:{company}`.

**Corporate purpose rules** (no CV work on a paid account) stay as Cornerman's policy layer from dev3. They are a business rule with a user override, not an authority grant. Optionally, a company can attach a **tenant-narrowing** `AlchemySecurityPolicy` through `AlchemyCompositeSecurityPolicy`, which can deny methods but never allow beyond the service policy.

---

## 9. Rules that make "only the approved route" true (MUST)

- **R1, PROTECTED or nothing.** Every business operation is a PROTECTED method on a surface class. A surface admitted below SECURE_READY is not used.
- **R2, no public business surface.** A surface class may expose no non-private method except `INIT` and the AlchemyObject base surfaces. An admission rule (an extension of the structural surface checker / `AlchemyInspectorRules`) rejects the class otherwise. A method made public stops being checked (Access Permissions: "policy cannot compensate for a checkpoint the interpreter never emits"), so R2 must hold at admission, not by review.
- **R3, one map, no reflection.** Section 7.2. An inspector rule rejects `send`, `sendWith`, `run`, `interpret` or `value(` on a request-derived name anywhere in the gateway, dispatcher or surface packages.
- **R4, close the unsecured-caller gap.** The Security Manager checks only calls made by code it is attached to (NewShell finding, 24 Nov 2026). Code without a manager can call a PROTECTED method freely. So:
  - (a) the gateway package (HTTPS listener, Wire application, MCP handler) runs **secured with a NO-SESSION policy that denies every surface METHOD**, so the only code that can reach a surface is the session-secured dispatcher routine;
  - (b) the stream must **probe on r13196** that `Package~setSecurityManager` (or the per-Routine equivalent) covers the gateway's methods, the same way `AlchemySecurityRuntimeProfile` probes METHOD semantics, and refuse to start if it is not observed;
  - (c) if (a) can't be observed, sensitive methods (R6) carry a capability argument that the Security Manager verifies and the body consumes. An unsecured caller doesn't hold one.
- **R5, surfaces don't escape.** Surface objects are created only by the `SessionDispatcher` factory inside a session. They are never stored in `.local`, `.environment`, a global or a cache reachable from another session. An inspector rule rejects any reference to a `Cm*Surface` class outside the dispatcher package.
- **R6, double gate for sensitive methods.** For `OPINIONSEND`, `KEYREGISTER`, `POLICYOVERRIDE`, `FRONTEDDOWNLOAD`, `OAUTHREVOKECLIENT`, `ROLEBIND` and `RESTORE`, the role grant plus a one-use `AlchemyCapability` bound to object, method and purpose. The capability is minted by the user-channel page the user just used. The Security Manager verifies it without consuming it; the method consumes it. This is the existing `requireCapability(..., consume=.false)` pattern from `test_locked_method_security_manager.rex`.
- **R7, static requires.** The manager doesn't see static `::requires` (r13196). Every package in the server's dependency closure is fixed and checked by SHA-256 at boot. Nothing is loaded at request time.
- **R8, no authority checks in business code.** Surface and business code must not read session, role, principal, binding or account-state data to decide whether to proceed. A lint rule flags such reads. Argument validation, such as shapes and sizes, stays where it is.
- **R9, visibility comes from the same policy and is never authority.** Wire UI decides `setActionAvailable` from `RoleAuthority`'s compiled policy through a non-executing query, `session~wouldAllow(surfaceKind, method, objectId)`. `WireUIApplication`'s `securityPolicy~allows` uses the same query as a cheap pre-check. The METHOD checkpoint stays the only enforcement. A hidden action that is posted anyway is still denied by the checkpoint.
- **R10, audit.** Every checkpoint decision is retained with time, principal, domain, class, method, object id, decision, reason, policy identity and authority epoch: the manager's audit events plus the permission decision envelopes. The record is bounded, exported to the service log and holds no argument values. Denials are counted per principal.
- **R11, fail closed.**
  - With no observed runtime profile, no catalogue, no attribution key or a failed R4 probe, the service does not start; an MCP call gets 503 and web sign-in shows "temporarily unavailable".
  - A request that fails authentication never reaches a domain.
  - A session that fails its epoch check is re-admitted, never trusted.

---

## 10. What the rasenfalcon-auth-roles stream builds (interfaces)

### Package `oorexx_access_roles` v0.1

```
RoleGrant~new(grantId, priority, action, classPattern, methodPattern,
              objectScopeTemplate = "*", maxSecurityDisposition = "ALLOW",
              requiredSecurityConstraint = "")~seal
RoleDefinition~new(roleId, version, description)~addGrant(g)~seal
RoleCatalogue~new(familyId, version)~addRole(def)~seal ; ~identity ; ~sign(signer)
RoleBinding~new(bindingId, principalId, roleId, scope, validFrom, validUntil, grantedBy)~seal
RoleBindingStore~new(dbPath)  ~bind(b) ~revoke(bindingId, at, by) ~inForce(principalId, at)
                              ~epoch(principalId) ~advanceEpoch(principalId, why)
ScopeCeiling~new(domainId)~allow(classPattern, methodPattern)~seal
RoleAuthority~new(catalogue, bindingStore, ceilings)
   ~compile(principal, domainId, attributes, at) -> AccessPermissionsResult(value: RoleCompilation)
RoleCompilation: policy (sealed PermissionPolicy), policyIdentity, catalogueIdentity,
                 bindingsUsed, grantsDropped, epoch
```

### Package `alchemy_secured_dispatch` v0.1

```
ActionMap~load(file)~seal ; ~identity ; ~lookup(frontDoor, name) -> (surfaceKind, method) | .nil
SessionDispatcher~new(session, roleCompilation, surfaceFactory, actionMap)
   ~dispatch(frontDoor, name, args) -> WireUIResult      -- runs inside the secured Routine
   ~wouldAllow(surfaceKind, method, objectId) -> .true/.false   -- no execution, R9
   ~epoch
SurfaceFactory (application-supplied): ~surfaceFor(kind, session) -> surface object
GatewayGuard: ~secureGateway(package) ; ~probe -> observed/unobserved   -- R4
WireUISecuredApplication (subclass of WireUIApplication):
   dispatchSemanticAction(action, message) -> SessionDispatcher~dispatch("wire", action, ...)
   securityPolicy~allows -> SessionDispatcher~wouldAllow (R9)
McpSecuredAdapter: tools/call -> SessionDispatcher~dispatch("mcp", tool, args)
```

Both packages log through `oorexx_logging`, as every estate tool does.

---

## 11. Cornerman integration (Claude, Cornerman v0.1-dev6, after the stream's packages pass)

1. Move each operation body from `ShCornerman`'s dispatch, user-channel methods and Fronted/policy/OAuth helpers onto the surfaces in section 7, as PROTECTED methods. Business logic is unchanged.
2. `ShCornerman~mcpCall` keeps OAuth bearer validation (dev5) as **authentication**. It then enters `CORNERMAN.MCP` and calls `SessionDispatcher~dispatch("mcp", ...)`.
3. The web user channel enters `CORNERMAN.WEB` from the web session and dispatches `wire:` actions through `WireUISecuredApplication`.
4. Delete the authority `if`s: the `pol == .nil` / user-channel-only conventions, the tenant matching in Fronted jobs, and "a model never confirms its own billed call" as code. Each becomes a ceiling or a grant, with a test proving the denial.
5. All 143 existing sealed expectations must still pass, plus the new ones in section 12.

---

## 12. Acceptance (seal these before code; ids for the stream: `RB01`...)

- **RB01, the drop test.** A surface has PROTECTED method `DROP`. It is in the code base and in the ActionMap, but no role grants it. A Wire action and an MCP call naming it are both denied by the METHOD checkpoint (98.948), and its body does not run (a side-effect counter stays at 0).
- **RB02.** The same method, granted by a role in scope, runs. Revoking the binding makes the next request re-admit, and the call is denied.
- **RB03.** A granted method on another tenant's object (`TENANT:other`) is denied.
- **RB04.** An MCP session holding `CORNERMAN.USER` cannot run any `CmUserChannelSurface` method, because of the ceiling, even though the role lists it.
- **RB05.** A surface class with a public business method fails admission (R2).
- **RB06.** A dispatcher or surface that calls `send`, `sendWith`, `run` or `interpret` with a request-derived name fails the inspector rule (R3).
- **RB07.** Unsecured gateway code calling a surface's PROTECTED method directly is denied (R4a), or, where R4a can't be observed, the method refuses without the capability (R4c). The probe result is recorded.
- **RB08.** A surface reference outside the dispatcher package fails the inspector rule (R5).
- **RB09.** Sensitive methods (R6) are denied without the capability, run once with it, and are denied on replay.
- **RB10.** A suspended account cannot enter any domain, and its open sessions are closed at their next request.
- **RB11.** Wire availability for a role matches `wouldAllow` exactly. A hidden action posted anyway is denied by the checkpoint, not by the UI.
- **RB12.** No authority reads in surface or business code (lint, R8).
- **RB13.** Fail closed: no runtime profile, catalogue, attribution key or R4 probe means no start.
- **RB14.** The audit record holds principal, domain, class, method, object id, decision, policy identity and epoch, and no argument values.
- **RB15.** A company admin can bind roles only in its own company. `ROLEBIND` on another company is denied.
- **RB16.** Catalogue and policy identities are stable: the same inputs give the same SHA-256.
- **RB17.** Failover: bindings and epochs survive snapshot and restore (C1, C3). A session re-admitted on the spare compiles the same policy identity.
- **RB18, performance.** Measured: checkpoint plus permission decision per call on r13196, with and without per-decision MAC proofs. Publish the numbers; don't assert them.

---

## 13. Open for Tom

1. **Second factor for `CORNERMAN.ADMIN`.** TOTP from `oorexx_callback_auth`, or another factor?
2. **Per-decision MAC proofs on every call** (Access Permissions can sign each decision) or only on R6 sensitive methods? Depends on RB18's numbers.
3. **Keys.** The attribution key (the service signing its own `AuthenticationAssertion`s) and the catalogue signing key are key material, so they are yours to provision.

---

*Architecture: Tom Dyer. Specification: Claude (Opus 5.5). Written by Claude (Opus 5.5), 2026-12-07.*
