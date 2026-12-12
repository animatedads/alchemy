# Estate placement and gate

Source authority: NotNotes core dev24; secured MI read model/service dev15;
NotNotes Designer browser read model dev2; Grid emulator dev17.

1. Admission: named NOTNOTES.READ is resolved to a lawful GB MI by the host,
   carrying attested caller and current SecurityManager/RFAuth permissions.
2. Transport: the host owns credentials; browser never sets principal, roles,
   zone, or route. Grid emulator fixture tests only its logical delivery path.
3. Consumer: a `NotNotesWireEstateReadPort` takes a narrow `list/read` facade.
   It neither obtains a MiniNotesApp nor invokes arbitrary document methods.
4. Bounded read: list supports 1..100 rows; read requires exact KEY+IDENTITY;
   stale or changed identities must clear selection rather than rebind.
5. Projection: only KEY/IDENTITY/REVISION/FORM/TITLE/STATUS rows and the
   authorised KEY/IDENTITY/FORM/TITLE/STATUS detail are emitted.
6. Revocation and loss: model refresh clears details on denial; no cached
   restricted data is projected when `state != READY`.
7. On disconnect, logout, changed actor or revoked session the host must call
   `invalidate` before any further rendering; it destroys the cached read
   model, clears detail/rows and advances viewRevision. Browser actions cannot
   authorize or block this lifecycle operation.
8. Mutations, Intention Service writes, migration, SQL durability, native XTP,
   approval proof and cross-site recovery are NOT qualified by this module.

Emulator tests are intentionally reproducible on the estate without bespoke
local access or a standalone replacement of the accepted Grid emulator.
