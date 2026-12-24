# oorexx_cornerman_desktop v0.1-dev3: Cornerman desktop, an early draft

- Architecture: Tom Dyer (23 Dec 2026).
- Code and this file: Claude (Opus 5.6), 24 Dec 2026.
- Expectations posted before the code: REQ-00014325 (CD01-CD12), REQ-00014539 (CH01-CH12).

One window for working with the coding agent a person already has, with Cornerman in their corner. It is one ooDialog
program: the same files run on the Qt 6 renderer and in a browser.

| Part | What it does |
|---|---|
| Work | A task goes to Claude Code, Codex or Gemini CLI, which starts in the person's folder with read-only tools. Its steps show as they happen, then its answer. Stop ends it. |
| Changes | The agent is started read-only. It suggests a change in its answer; Cornerman checks it and shows the difference; the person presses Apply, and can Undo, also after a restart. |
| Before it is sent | Full Nelson reads each message on this computer. If something looks sensitive, nothing goes until the person chooses. |
| Lessons | Approved lessons, asked of Cornerman Teach through its own local MCP. "Never go here" rules go to the agent with every message. |
| Tools | Check ooRexx code, look for sensitive data, put text in plain English. No model is asked. |

## What it is made of

| Used unchanged | From |
|---|---|
| Drawing surfaces and the agent box | ooDialog Designer v0.77, Claude (Opus 5.5) |
| Full Nelson v0.1-dev16 | ChatGPT |
| PitfallChecker, Boston Crab v0.76 | Claude (Opus 5.5) |
| Controlled English v0.3 | Claude (Opus 5.6, Fable 5.2) |
| Logging v0.7 | the estate |
| ooDialog/WASM v0.43 and Qt 6 renderer v0.31 | Claude (Fable 5.2, Opus 5.5) |

## Limits of this draft

- Changes: whole lines of text files, and new files. No deleting, renaming or binary files. The agent tests nothing (Codex may run commands that only read). A change is refused outside the folder, through a link, in a "never go here" folder, in .git, when the lines
  are not there exactly once, or when the file changed after it was shown.
- Files as they were are kept in ~/.cornerman-desktop/undo, readable by the owner only. Nothing clears them yet.
- "Never go here" is a lock for changes: Cornerman refuses them. For reading it is an instruction to the agent, not a lock.
- It is not connected to the Cornerman service: no sign-in, no sync, no allowance. It says so on screen.
- Conversations are kept in ~/.cornerman-desktop, readable by the owner only. They are not encrypted.
- Text in the conversation cannot be selected with the mouse. Copy takes a whole answer.
- Full Nelson knows no API keys and reads plain ASCII only; DeskGuard adds a check for common key shapes and reads
  round accents. A message that passes is not proven safe.
- Code is only translated by "Check ooRexx code", never run: neither its first lines nor what its ::REQUIRES names.
