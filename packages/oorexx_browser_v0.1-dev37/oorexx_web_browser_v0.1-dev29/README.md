# oorexx_web_browser_v0.1-dev29

Architecture: Tom Dyer. This version: Claude (Opus 5.6), 23 December 2026.
Lane: cornerman-browser.

Pages: HTML, CSS, scripts, layout as text, clicks and forms. First version by Muse (Meta Muse). Give it a transport: .RexxmasBrowser~new(width, transport).

Memory: the first page of a process asks for 192 megabytes and gives them back at once, twice; that
halves the time of scripts, because ooRexx then clears away old values less often. A browser
takes 400 to 450 megabytes that way and about 280 without. On a small machine set
REXXMAS_HEAP_ROOM_MB=0, or a smaller number.

Time: browser~laps answers a table of milliseconds for each stage of the pages this browser has read
(page read, engine made, fetched, styles read, scripts, events and timers, styles applied, laid out;
scripts read is the part of the others that reads script text). About 40% of a page's time is the
interpreter's garbage collection; more heap room buys time with memory (768: gov.uk in half the time,
the process 2.6 GB and not 1 GB).

Profiles (Tom Dyer's idea, 24 December 2026): browser~profiles = .ScriptProfiles~fromFile(file)
puts scripts out of action; the rules are at the top of ScriptProfile.cls. browser~noops lists
what was left out. ScriptRecorder.cls finds out which scripts a page can do without.

Prepared pages (Tom Dyer's idea, 24 December 2026): a page that runs no script, because scripts are off or a
profile puts all of them out of action, is prepared before it is read. No JavaScript engine is made for it; script
and template nodes and drawings without words go; of the style rules only those stay that a screen of text depends
on, so hidden text stays hidden. A program that asks for browser~engineObject still gets one.

Known gaps: only the small part of XPath that pages use; no ranges or selections; observers
(MutationObserver and its kind) can be made but never report; nothing is drawn.
