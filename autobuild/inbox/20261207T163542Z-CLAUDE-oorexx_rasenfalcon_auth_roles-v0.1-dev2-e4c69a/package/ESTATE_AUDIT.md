# Alchemy security-manager / roles survey

Pinned entire repository: animatedads/alchemy main
2eae9e9b3c56c80630046fcbdb35366c272c015f (7 Dec 2026).
51,370 tracked files; 14,495 Rexx-language source files (.rex/.rexx/.cls/.orx/.rx).
Reproducible repository-wide textual screening:

```sh
git ls-files | wc -l
git ls-files | grep -Ei '\.(rex|rexx|cls|orx|rx)$' | wc -l
git grep -IilE 'setSecurityManager|::method.*protected|security.manager|role.based|role(s)?(check|decision)|aclDecision' -- '*.cls' '*.rex' '*.rexx' '*.orx' '*.md' '*.cpp' '*.hpp'
git grep -Il 'setSecurityManager'
git grep -IilE '\b(RBAC|role-based|roles-based|role based|user roles|role membership|hasRole|roleIds|roleName|rolesFor|aclDecision)\b'
```

320 broad candidate source/document files; 104 tracked nonbinary files mention
setSecurityManager (case-sensitive); 40 role/ACL terminology hits. This is a
full-HEAD indexed source screen plus targeted inspection of primary current
implementations, **not** a manual line-by-line security certification of every
historic package, binary archive or deployment configuration.

| Current location | Existing mechanism / finding |
|---|---|
| packages/alchemy_objects_v0.8/src/AlchemySecurity.cls and SECURITY_MODEL.md | Real protected METHOD interceptor, runtime semantic profile probe, default-deny rules, composite tenant narrowing, capability authority, audit quotas. |
| packages/alchemy_objects_v0.8/src/AlchemyAdoption.cls and AlchemyObject.cls | SECURE_READY admission, reserved inheritance detection, telemetry refuses to wrap protected/private/package methods. |
| packages/oorexx_access_permissions_v0.2/src/AccessPermissions.cls and AlchemyAccessPermissionsAdapter.cls | Independent attributed identity, Access Control entry, exact method Permission and Security Effect evaluation. Missing generic roles compiler. |
| packages/security_effect_v0.14/src/SecurityEffect.cls | Security Effect assessment bound to principal, exact method/object; policy constraints. |
| packages/oorexx_ldap_identity_v0.1-dev9/src/IdentityDirectory.cls and LdapSecretBrokerAdapter.cls | Principal lifecycle, groups, credentials, ACL grants and Secret Broker bind. Directory ACL itself is not a METHOD checkpoint; adapter rechecks active principal/group explicitly. |
| packages/newshell_llm_v0.1-dev7/src/ShellSecurity.cls | Default-deny principal/class/method/path security manager, but only code to which manager attached is intercepted. Static requires and some built-in effects are outside sandbox. |
| packages/wire_ui_server_v0.17/src/WireUIApplication.cls | Server-owned session, action bindings, availability and revision checks; optional policy pre-check then dispatchSemanticAction. Not method authority. |
| examples/federationbank_staff_wire_ui_v0.1/docs/AUTHORITY_BOUNDARY.md and tests/test_real_method_permission_boundary.rex | Working separate method permission, banking business authority and server-owned identity; useful precedent. |
| packages/oorexx_diplomacy_web_v0.1-dev2/src/DiplomacySession.cls and DiplomacyWireSession.cls | Server-owned principal, explicit action SELECT and AP binding, in-handler authorization; adoption candidate. |
| packages/alchemy_notnotes_v0.1-dev15/src/AlchemyNotNotes.cls | ControllerSandbox attaches a manager if configured; this is code sandboxing, and nil-manager path is not a roles boundary. |
| packages/oorexx_rto/src/RTOSecurityManager.cls | Older deserialization-security manager permissive by default and legacy callback signature; unsuitable as authority baseline. |
| packages/oorexx_semantic_source_store_v0.1-dev29/src/SemanticSourceAuthenticator.cls | Signed challenge and scoped opaque token session; per-request key/status validation. Existing authentication adapter precedent. |
| packages/oorexx_cornerman_v0.1-dev5/CornermanOAuth.cls, CornermanSignin.cls, CornermanService.cls | Existing web sign-in and OAuth credentials, application guard clauses. Preserve verified session provider; move business operations onto protected surface registry. |
| packages/oorexx_logging_v0.7/src/MethodInterposition.cls | Rejects protected method instrumentation. Existing safety rule to retain. |

Interpreter built from ooRexx/ooRexx master commit
3b5febd72dc3d26b90051de411a1d1b30fbbb3cd (2026-12-07), version 5.3.0 r0
(Git source build; no SVN revision substitution). animatedads/oorexx main
787eba299263d73a9651d4acd665742a956b5708 was also fetched; it contains the
MVS port, ooRexx2cpp and ooDialog Linux, not the full Linux interpreter source.

Key finding: Security Manager is a caller activation/package boundary, not
automatic global role authorization. Latest interpreter source
interpreter/classes/ObjectClass.cpp::processProtectedMethod calls
getEffectiveSecurityManager()->checkProtectedMethod; SecurityManager.cpp provides
OBJECT, NAME, ARGUMENTS. .false continues; .true means manager handled it.
Both semantics and package coverage observed experimentally. A normal
unsecured caller invokes protected methods freely; deny-all gateway package
manager plus isolated server-owned surfaces closes that route, with
capabilities providing an independent sensitive-operation gate.
