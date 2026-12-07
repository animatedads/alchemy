# Authenticated estate deployment boundary

Dev5 is an isolated browser-qualified Builder, not an authenticated field deployment.
The loopback-only anonymous host in tools/builder-live-host.mjs is an executable
test fixture, and MUST NOT be mounted or reverse-proxied as a production application.

## Current estate authority, reviewed 2026-12-07

- alchemy_secured_dispatch_v0.1-dev4, Git tree 347cb9b6e7a9c82f55511211be79591483330cba,
  APPLICATION_AUTHORIZATION.md and src/ApplicationAuthorization.cls:
  use AuthorizationConfiguration, ApplicationAuthorization and sealed session
  ingress query/available/invoke; the actual interpreter protected-method
  checkpoint is the permission authority.
- oorexx_rasenfalcon_auth_roles_v0.1-dev2, Git tree 85219b8df4b4a379b3b255728095cc3f1ec4e06f:
  the authentication/identity adapter resolves a server credential and ACTIVE
  principal; its reference RFRolePolicy/RFWireActions is NOT the production
  role evaluator. Do not adopt that reference in place of SecuredDispatch.
- oorexx_access_roles_v0.1-dev3, Git tree 534ff0f3eb697f4266038f96a2347695a249c11a:
  verify compatible approved version against SecuredDispatch dependencies;
  dev4's recorded dependency is dev2. Do not silently substitute versions.

## Required integration

1. Estate front verifies identity and establishes server-owned credential,
   exact application/project/session/access-point binding and permitted data
   zone. Unauthenticated requests receive neither bootstrap/queue ownership nor
   authored source/material, including snapshots/cached definitions.
2. Trusted bootstrap constructs the application/domain rule configuration and
   finite admitted protected method surfaces. The same central sealed ingress
   is used for advisory availability and actual invocation. Gateways receive
   only the ingress; role configuration, object factories, binding stores, keys
   and raw business surfaces remain on the trusted host.
3. Wire view revision, active definition manifest, workspace context and action
   availability checks remain mandatory. They are not method authorization.
   A client-supplied principal, role, scope, zone, method or earlier allow
   decision cannot authorize a new operation.
4. Authoring/publish is business state mutation; protect distinct finite
   operations rather than a wildcard action-to-method dispatch. SOURCE and
   projection/detail reads are also access-controlled; do not disclose
   catalogues or a target project's facts to an unrelated authenticated user.
5. All placement of source material and generated artifacts follows the estate
   zone policy; do not treat browser or session origin as the authority for
   zone. Coordinate exact zone control interface and persistence with the
   central authentication, storage and memory fabric work; no Builder-local
   zone or permissions table.

## Action inventory for trusted configuration review (not role grants)

- Navigation/presentation query: STUDIO.NAVIGATE, ARTIFACT.SELECT,
  FLOW.SELECT, COMPOSITION.SELECT, PREVIEW.CONFIGURE.
- Source catalogue/window/detail: SOURCE.WINDOW, SOURCE.OPEN.
- Draft edits: DESIGN.COMPOSITION.MOVE, RESIZE, RELOCATE, ALIGN (full
  DESIGN.COMPOSITION prefix); DESIGN.COMPONENT.DRAFT, ELEMENT.DRAFT,
  PROJECTION.DRAFT, MATERIAL.DRAFT, JOURNEY.DRAFT, CONDITION.DRAFT,
  PRESENTATION_POLICY.DRAFT, COMPOSITION.DRAFT, EXPERIMENT.DRAFT (full DESIGN prefix).
- Release publication: DESIGN.PUBLISH.

This inventory describes the existing fixture's exact semantic routes;
it grants no role, and the trusted admin must review the admitted scopes,
method surfaces and argument mappings before deployment.

## Separate field acceptance tests

Use an approved private fixture on the existing estate HTTPS/WSS front,
Gateway, Queue Fabric and Server with a sealed application ingress. Record
unauthenticated denial; valid read/publish rights and wrong-role denial;
forged role/zone/domain/identity denial; expired, revoked or suspended
session denial; cross-project and cross-zone denial; no mutation on denied
actions. Test availability then invoke after revocation to establish
fresh permission enforcement, and verify denied requests disclose no source
or definition data. Preserve view revision and workspace checks. Verify all
six perspectives and one semantic edit/publish only on disposable data.

No live workstation/auth deployment has yet been authorized or run.
REQ-00003491 remains NOT_RUN. These are explicit outstanding gates; the
tested local Chromium result must not be misreported as deployed security.
