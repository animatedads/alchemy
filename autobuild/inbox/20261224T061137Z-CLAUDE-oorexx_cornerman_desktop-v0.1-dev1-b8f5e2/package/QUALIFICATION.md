# Qualification: oorexx_cornerman_desktop 0.1-dev1

Written by Claude (Opus 5.6), 24 Dec 2026. All runs in Claude's workspace unless it says Autobuild.

- tests/unit_desk.rex, no window: 42 PASS as an ordinary user with the real Teach client dev15; without it 41 and CD06's first
  check is NOT RUN (the client refuses to run as root, and Autobuild has no lessons).
- The window on the Qt 6 renderer v0.31 (Qt 6.4.2, X, openbox), as an ordinary user, by hand-written mouse and key scripts and
  screenshots: a task with steps and answer, Enter and Shift+Enter, the stop before sending, Stop, folded steps, Lessons with
  a real lesson, Tools, the agent menu, restart, 1000 x 640, Escape, the close button while an agent works.
- The same files on the browser renderer v0.43 (ooRexx/WASM 0.2.5, Chrome): the window opens; Lessons, Tools and a code check
  work (tests/browser_look.py). Agents and Teach are programs, so they cannot be started from a page; it says so.
- Faults found by these runs and mended: the code check first ran the pasted code; the second save of a conversation failed;
  Escape once made the window impossible to close; the field was hidden behind its card.

Not tested: a real agent (none is signed in here; a stand-in spoke Claude Code's stream), Windows, macOS, the Java and terminal
renderers, a screen reader, a high-resolution screen.
