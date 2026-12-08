# Authenticated estate deployment boundary

Dev5 is the isolated browser-qualified baseline; dev6 qualifies a private secured authoring fixture. Neither is an authenticated field deployment.
The loopback-only anonymous host in tools/builder-live-host.mjs is an executable
test fixture, and MUST NOT be mounted or reverse-proxied as a production application.

## Current estate authority, reviewed 2026-12-08

- alchemy_secured_dispatch_v0.1-dev6, Git tree 34cb0ef20dd146814e9466e3d2196f8a8f5dc764:
  use AuthorizationConfiguration, ApplicationAuthorization, sealed session
  ingress and the actual interpreter protected METHOD checkpoint. Dev6 uses
  shared StorageZoneBook / digest-bound evidence, with explicit domain, role,
  binding countries and complete route/physical footprint evidence.
- oorexx_access_roles_v0.1-dev3 and the exact central dependency closure:
  see SECURED_AUTHORING_FIXTURE.md. Use the current central policy evaluator,
  not the Rasen Falcon reference RFRolePolicy/RFWireActions.
- Dev6 implements and tests two finite protected operations, component draft
  and release publication, via the existing Builder and Server receive boundary.
  Native accelerated and pure ooRexx tests both passed. The host's verified
  identity/route/data authority is synthetic in these tests. No live credentials,
  live projects, production bootstrap, or browser dispatch were used.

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
