# oorexx_web_browser_v0.1-dev5

Architecture: Tom Dyer. This version: Claude (Opus 5.6), 23 December 2026.
Lane: cornerman-browser.

Pages: HTML, CSS, scripts, layout as text, clicks and forms. First version by Muse (Meta Muse). Give it a transport: .RexxmasBrowser~new(width, transport).

Memory: the first page of a process asks for 192 megabytes and gives them back at once, twice; that
halves the time of scripts, because ooRexx then clears away old values less often. A browser
takes 400 to 450 megabytes that way and about 280 without. On a small machine set
REXXMAS_HEAP_ROOM_MB=0, or a smaller number.

Known gaps: only the small part of XPath that pages use; no ranges or selections; observers
(MutationObserver and its kind) can be made but never report; nothing is drawn.
