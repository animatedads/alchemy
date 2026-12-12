# Sphere: NotNotes Windows Wire client

Status: candidate, not Win64 qualified. Revision: 0.1-dev6.

## Ownership and boundary

Windows owns HWND projection, input capture, focus, native layout, and bounded list virtualization. NotNotes/ooRexx owns document identity, definitions, persistence, workflows, intentions, authorization, and business meaning. A native action enters semantic Wire dispatch; no synthetic clicks or alternate Windows domain model.

## Authority and dependencies

This candidate packages Wire Windows and a snapshot of NotNotes/Helpdesk classes. Newer NotNotes authority is not automatically adopted. The definitive version must be resolved through the project source authority before binding. Renderer ABI 5 is candidate-local; other renderer ABI claims in older documentation are historical.

## Invariants

- A renderer can be destroyed and rebuilt without restarting the resident ooRexx application.
- F5 reprojection must not post a terminal WM_QUIT.
- Pending semantic event heap allocations are released if posting fails or projection is abandoned.
- Stale projection revisions must not mutate controls.
- Document registers request bounded ranges; no renderer callback traverses NotNotes backing storage.
- Dynamic intention discovery is evaluated by the owning service, not hard-coded in Windows.
- Workflow mutations and export operations must pass through existing authority.

## Evidence and open gates

Source tests only; no Windows x64 compile or live ooRexx roundtrip qualified here. Native input, intention dispatch, F5, persistence, report export, and document selection must be proven on the Windows instance. The current document register is not a live NotNotes projection.

## dev6 delta

Repair event ownership when PostMessageW fails and drain queued WM_APP+42 semantic events before abandoning the old projection on F5. Keep this change local to Windows renderer; do not alter ooRexx behavior.

## dev7 — thread queue ownership

`PostMessageW` targets the renderer's main HWND, but Windows `GetMessageW` removes these posted messages into the thread queue. During F5 reconstruction the renderer must drain all pending `WIRE_WM_SEMANTIC_EVENT` messages in the current thread, not only messages filtered by the main HWND. The previous filtered `PeekMessageW` could leave heap-owned event payloads queued after the window was destroyed. dev7 drains the entire current-thread semantic event range and releases each payload before reprojection. This is a source-level repair; live Windows stress qualification remains mandatory.

Projection validation additionally rejects embedded CR/LF in native property values before any property is applied. A future version must introduce a structured, escaped protocol rather than relying on delimiter constraints.

## 2026-12-12 — NotNotes dev9 alignment
Exact accepted shared renderer wire_ui_windows_v0.1-dev14 (receipt 20261212T095400Z-CHATGPT-wire_ui_windows-v0.1-dev14-76fe89). Retain NotNotes embedded application host and actual local Helpdesk qualification. Twelve shared presentation and test files are locked byte-for-byte; receiver must check against the accepted tree and receipt. The renderer controls geometry only. Native Windows execution, multiline document presentation, estate service admission, ResourceRef authority on the actual NotNotes endpoint and remote transport remain outstanding. No fake collection or alternative authentication.
