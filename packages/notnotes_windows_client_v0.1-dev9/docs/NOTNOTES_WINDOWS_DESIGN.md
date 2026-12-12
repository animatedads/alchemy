# NotNotes Windows — design and qualification contract

## Sources reviewed
- Mini NotNotes Approval Desk v0.1-dev13 (Library archive)
- Initech NotNotes Helpdesk v0.1-dev3 (Library archive)
- Wire UI Windows v0.1-dev9 renderer baseline

## Presentation
Native Win32 projection: left rail for Home / Documents / TPS Reports / Approvals / Help Desk; central virtualised document register; right context panel; bottom intention composer and activity/status. This is the target design. The initial executable dev1 remains a **smoke-test shell**: it currently shows the semantic window, button, labels and virtual list; it does not yet render the full intended multi-pane layout.

## Authority
NotNotes owns all document definitions, storage, workflow, saved reports, and relationship identities. InitechHelpDeskSession is the intention-facing support service. It calls discover on each turn, and closes by writing a TPS report and TPS review. No Windows-specific business rules and no separate Windows data store.

## Intended semantic actions
- Ask/SubmitText → InitechHelpDeskSession.handle(text)
- DiscoverIntentions → InitechHelpDeskSession.discover (fresh each turn)
- OpenDocument → NotNotes selected stable document identity
- RunReport → saved report identity
- Submit / Approve / Reject → NotNotes lifecycle authority
- EndSession → InitechHelpDeskSession.close, persist TPS process evidence

## Current dev1 scope and honest limitations
- Contains latest reviewed NotNotes and Initech ooRexx class source for integration, not a proven executable helpdesk bridge.
- Native renderer and embedded ooRexx smoke path remain inherited from Windows dev9.
- The existing virtual list still uses synthetic MailReader qualification data; it must not be described as a live NotNotes document register.
- Text-input focus, text submission, reply display, multi-pane layout, actual intention invocation, data-root selection, packaging closure and Win64 qualification are **pending**.
- The source packages are staged side-by-side, but dependency resolution and class collisions must be verified against the selected ooRexx distribution before live use.

## Windows acceptance plan
1. Compile x64 using bundled ooRexx 5.3.0 r13196 headers/libs; launch without ooDialog.
2. Verify native event → ooRexx → semantic state; F5 reprojection; revision guards.
3. Verify helpdesk session startup with configured writable data root and dependency closure.
4. Discover current intentions every turn; query TPS; log business; review linked TPS evidence.
5. Test draft/save/submit/approve/reject, denial and no stale status.
6. End session and verify TPS report + review survive fresh-process restart.
7. Exercise 100-row bounded virtualisation against a real NotNotes dataset.
8. Compare semantic trace against CLI/other Wire renderers; capture real Windows screenshot.

## dev2: real intention invocation path

The Windows text-input and Ask button now submit text to the resident ooRexx `InitechHelpDeskSession.handle` method. The session is retained in `.environment`, and the application must be launched with `NOTNOTES_DATA_ROOT` pointing to a writable persistent directory. Replies project into the status label. The service performs dynamic discovery inside `handle` on every turn.

This is a **source-level integration candidate**. Win64 compilation, complete dependency closure, startup and persistence must still be qualified on the Windows instance. The native HWND read in the host is an isolated temporary adapter; it must be replaced with a renderer-contract semantic property getter. Do not mistake it for the desired final renderer boundary.
