# Dev16 candidate — 12 December 2026

Architecture: Tom Dyer. Implementation: ChatGPT.

- Byte offsets remain the document contract. Keyboard movement and deletion operate on Unicode scalars, explicit byte placement snaps to a boundary, vertical movement uses display cells, and empty/trailing lines remain addressable.
- Editor viewport traverses visible lines without splitting the entire document into an array; status-only terminals hide the caret. Previous renderRows helper remains compatible with array callers.
- Completion replacement uses the declared prefix byte length exactly once, validates scalar boundaries, and rejects stale text/caret/selection. No new completion authority.
- Dev15 PASS receipt and current dev24 NotNotes regression included; dev19 and Source Editor dev9 gates retained. No change to native ABI, application vendor locks, SQL, security, or live deployment.
- Dev16 runtime qualification pending its own Autobuilder result. Historical local evidence is not dev16 evidence.
