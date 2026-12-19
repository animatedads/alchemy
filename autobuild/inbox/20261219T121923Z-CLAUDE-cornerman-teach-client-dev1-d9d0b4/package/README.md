# cornerman_teach_client v0.1-dev1

Cornerman Teach a Task: the client app. One pure Java app (decision C1) with
a **teach window** (a Chromium-family browser with its own profile, driven over DevTools, decision C2)
and **Teach Terminal** (a local web terminal on a pty). The user shows how a task is done; the client
records only what its capture rules allow and writes a capture for review. Captures become lessons
only when the user seals them in Cornerman.

- Architecture: Tom Dyer.
- Coding: Claude (Opus 5.5), 19 Dec 2026.
- Written by: Claude (Opus 5.5), lane cornerman-teach.
- Design: sphere `cornerman-teach` (start at `ct.start`); expectations TT01-TT27 sealed (REQ-00013113).

## Use

    bash scripts/package.sh
    build/package/cornerman-teach/bin/cornerman-teach terminal
    build/package/cornerman-teach/bin/cornerman-teach browse https://example.org

`terminal` prints a local address with a one-time launch key and opens it. `browse` opens the teach
window; close it to finish. Captures go to `~/.cornerman-teach/outbox/` (mode 600), the run log to
`~/.cornerman-teach/teach.log`. Both refuse to run as root or an elevated Administrator.

## What dev1 does

| Part | Class | Sealed checks |
|---|---|---|
| Field and click rules: free text ASK, secrets NEVER, choices CONSTANT, submit/pay CONFIRM | CaptureRules, BrowserRecorder | TT01 TT02 TT04 |
| Page text PAGE-DERIVED, instruction-shaped text hinted | CaptureRules, BrowserRecorder | TT03 |
| Semantic locator first, CSS last; URL without query | BrowserRecorder | TT05 (client part) |
| Teach window: own profile only; panel in an isolated world; binding callable only from that world; declared user agent | TeachWindow, teach-panel.js | TT10 |
| Local server: 127.0.0.1, random port, launch token in the fragment, Host and Origin checks, one session, stops with the page | LocalServer, WebSocketConn | TT11 TT12 TT13 |
| Refuse root or Administrator | Privilege | TT14 |
| Terminal: commands from the shell's own history at prompt marks; keystrokes never recorded | TerminalRecorder, TerminalSession | TT15 |
| Protocol dialogues: AUTH and its continuation lines are &lt;SECRET&gt; | ProtocolDialogue | TT16 |
| Environment names only; output not kept by default | CaptureRules, TerminalRecorder | TT17, T4 |
| Dangerous commands CONFIRM with rehearse-first | CommandRules | TT18 |
| Pipelines are REFERENCE text, plain commands Computer-job argv | CommandRules | TT19 |
| Credential-shaped arguments masked | CommandRules | (A5) |
| Host bound by a hash of the machine id | HostIdentity | TT20 (client part) |

Not in dev1: speech-to-text (TT21-TT27, dev2 with Vosk); pairing with Cornerman and upload; the
Cornerman side (seal, serve by MCP, TT06-TT09, TT20), which is ooRexx on the MI, a separate package;
cmd.exe and WSL; Windows not yet run (pty4j ConPTY is in the jar, untested here).

## Tests

- `bash scripts/run_tests.sh` (declared to Autobuild): unit checks plus the local server over real
  sockets and a real bash on a pty4j pty. Lists every sealed expectation it does not cover as NOT RUN.
- `bash scripts/run_browser_tests.sh` (local evidence, not declared: the build host may have no browser):
  the teach window and the terminal page in a real Chrome against synthetic fixture pages.

## Dependencies (lib/, pinned in lib/SHA256SUMS)

pty4j 0.14.0, jna 5.19.1, jna-platform 5.19.1, kotlin-stdlib 2.4.20 (pty4j needs it), slf4j-api 2.0.19;
xterm.js 6.0.0 in `src/main/resources/web`. Licences: THIRD_PARTY.md.
