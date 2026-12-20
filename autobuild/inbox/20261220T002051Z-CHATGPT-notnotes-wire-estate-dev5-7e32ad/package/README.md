# NotNotes Wire estate browser v0.1-dev5

Read-only Wire UI application and estate read port. The host creates one
`NotNotesWireReadApplication` and `WireUIView` per authenticated session,
injecting a trusted NOTNOTES.READ facade with list(start,count) and read(key).
The application exposes a semantic collection, selected-document summary and
bounded previous/next navigation through Wire UI Server v0.17.

The application obtains document identity from its authorised page and
rechecks it through the protected read model. Browser-supplied identities
and roles have no authority. Wire checks session ownership, action binding
and rendered revision. A denied read clears the collection and detail.
The host must call invalidate on logout, revocation or transport closure,
deliver the clearing patch where possible and retire the session. Deliver
each successful result's patch to that session in revision order. A null
patch means no view change.

The browser uses the accepted Alchemy Wire UI JS semantic adapter and
BrowserRenderer. Its normal Queue Fabric gateway and authenticated ingress
remain host responsibilities. This package does not expose mutations,
credentials, role administration or a public listener.

## Qualification

Run integration.json with Autobuilder. The native port test, Grid emulator
route test and native Wire application / JavaScript renderer test are required.
The latter passes actual ooRexx definitions, snapshot and patch to the accepted
JavaScript renderer with a minimal DOM fixture. Node 20 or later is required.
The Grid test uses a fixed non-production session fixture. It exercises the
real Grid named-service route and NotNotesGridServiceHost.

Production admission still requires a trusted actor-bound XTP ingress,
current RFAuthentication and SecurityManager enforcement, UK-only zoning,
durable storage and audit, and browser/HTTPS acceptance. The historic
mutating v0.3 demo must remain unmounted on protected sessions.
