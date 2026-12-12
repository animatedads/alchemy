# NotNotes Designer document browser — dev2

Architecture: Tom Dyer. NotNotes UI consumer implementation and native qualification: ChatGPT, 12 December 2026.

This is a **separate, read-only UI consumer** of the accepted NotNotes document semantics and ooDialog Designer v0.46. It does not fork the Designer, NotNotes core, SecurityManager or Wire UI.

**Actual implementation.** `src/NotNotesUiReadModel.cls` projects a host-authenticated client facade's `list(start,count)` and `read(key)` replies into bounded, whitelisted UI records. It validates the exact `MININOTES.SEMANTIC_COLLECTION/1` contract, preserves KEY/IDENTITY, permits selection only after an authoritative list, refuses mismatched document identity and clears cached details on role/session denial or invalid replies. It never sees a credential, signed zone book, mutable Document or signing seed.

`src/NotNotesBrowserDesign.cls` constructs an ooDialog Designer `OodDesign` form (document list, selected details, refresh, read-only status, close); its generator emits a standard `UserDialog` subclass with source `::RESOURCE oodDesign` retained for visual editing. `bin/generate.rex` writes the generated form. The form asks a **host-injected** `.local["NOTNOTES.UI.MODEL"]`, with no authentication/role/region fields in its events. No actor-controlled mutation is exposed.

## Qualified scopes and limitations

Autobuild tests here execute the renderer-independent ooRexx model and actual Designer's generate/fromSource byte-exact roundtrip on its accepted v0.46 classes. These are **not** claims that a desktop has been rendered or that native Windows, browser/WASM, Linux Qt6, live XTP or UK-only replica failure have been tested. The host must provision a *narrow* read-only service client after verifying MI/source identity, RFAuth session, GB zone, SecurityManager method grant and current revocation. Production GUI execution and cross-renderer test scenarios are next; do not connect to an unqualified MI service or embed auth tokens in the browser.

Run in an Alchemy checkout using the declared REXX_PATH:

- `rexx tests/test_read_model.rex`
- `rexx tests/test_designer_form.rex`
- `rexx bin/generate.rex NotNotesBrowser.rex`

Source authority: accepted `packages/oorexx_oodialog_designer_v0.46` (Claude's lane, Tom Dyer architecture), `packages/notnotes_mini_approval_app_v0.1-dev24` (ChatGPT NotNotes core). UI model implementation by ChatGPT. No external UI toolkit or home-made form designer introduced.

## Dev2 generated object state correction

The accepted Designer requires an explicit `setVar("uiModel",".nil")` before a generated event handler assigns `self~uiModel`; otherwise the runtime lacks the setter message. This revision declares that presentation-only attribute, and the native generator test demands the generated `::attribute uiModel`. All server authority remains outside the dialog.
