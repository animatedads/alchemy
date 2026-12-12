# Dev15 candidate — 10 December 2026

Architecture: Tom Dyer. Implementation: ChatGPT.

- A composite form gets an explicit region height. Its bounded window includes the focused field whenever at least one field row fits below the title. Width measurement and field rendering are bounded to that window; no recursive traversal of hidden fields. The viewport is presentation-only, and does not change focus, field values or choice identities.
- Zero-delta focus movement no longer recurses indefinitely on a non-editable field.
- Prompt exposes moveCaret(delta), home, end, delete, historyPrevious and historyNext. Caret stays a one-based byte offset on scalar boundaries; history navigation restores an unsubmitted draft and its caret. Recalled text edits do not modify saved history.
- New native interpreter acceptance test exercises 120 fields, shrinking terminal geometry, read-only focus, mixed-width text, deletion and draft recall. Existing native/semantic, PTY, Source Editor and NotNotes differential tests remain mandatory.
- No grapheme segmentation, live service, SQL, new application controller key binding or platform deployment is claimed. Native ABI and native provider are unchanged.
