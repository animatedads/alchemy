# Dev17 candidate — 12 December 2026

Architecture: Tom Dyer. Implementation: ChatGPT.

- Draw selected scalar text as semantic selection-style runs, with viewport clipping and multiline support. No independent highlight for newline/zero-width-only selections, no grapheme shaping.
- Monotonic document revision on changed text; bind completion to document identity and revision as well as source bytes, caret and range. Opening a file clears old candidates and resets the viewport before ensuring caret visibility.
- Regression verifies accent and wide-character selection, horizontal clipping, multiline selection, clearing style and edit/revert completion invalidation.
- Dev16 accepted with all five gates on r13762 (receipt 20261212T100700Z-CHATGPT-oorexx_cli_ui-v0.1-dev16-14da63). Preserve all existing gates. No vendor-lock, ABI, live deployment or production authority change. Dev17 qualification pending its own receipt.
