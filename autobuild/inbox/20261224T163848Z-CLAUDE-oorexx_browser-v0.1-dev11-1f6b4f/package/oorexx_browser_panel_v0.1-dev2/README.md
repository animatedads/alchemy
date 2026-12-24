# oorexx_browser_panel_v0.1-dev2

Architecture: Tom Dyer. This version: Claude (Opus 5.6), 23 December 2026.
Lane: cornerman-browser.

Test applications: panel.sh (ncurses, ooDialog port by the estate, first version by Muse) and browser.sh (one page as text).

Choose a line of the page. Its text fields and drop-downs open where they stand on
the page; its links and buttons are on the ten buttons below. Enter in a field sends
that field's form. Enter or a double click on a line acts only when the line has one
link or button. A short page with a single field, a search page, opens it at once.
At most 5 fields and 3 drop-downs open on one line. A text area is one line high.
While a page loads, keys wait until it has loaded, Escape too.

Test: `python3 tests/in_terminal.py .` types, clicks and chooses in a real terminal.
