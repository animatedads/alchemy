# Changelog

## 0.1-dev1 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

First build of the Cornerman Teach client: capture rules, teach window over DevTools, Teach Terminal
(local server, WebSocket, pty4j, prompt marks), protocol dialogue masking, outbox, run log, jpackage script.
Speech-to-text, pairing and upload are not in this build.

## 0.1-dev2 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

Speech-to-text narration (sealed TT21-TT27): Vosk 0.3.45 offline, off by default, push-to-talk (button or F8),
restricted command grammar, narration as NOTE with spoken-number masking (including misheard digits), mic
muted on secret-field focus and on password prompts (echo off in line mode, probed on the pty's slave).
Speech controls on the terminal page and the teach-window panel; narration in captures.

## 0.1-dev3 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

Offline lessons (sealed TT28-TT36, decisions O1 and O2): encrypted local library, versioned and hash-chained
edits, Library page, approval signed with a device Ed25519 key, sync queue (cornerman.teach.sync/1) with
idempotent resend and CONFLICT handling, export for local agents, erase. Captures no longer written in plain text.

## 0.1-dev4 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

Browser search: every PATH folder for google-chrome, google-chrome-stable, chromium, chromium-browser,
microsoft-edge(-stable), brave-browser, then /opt and distribution folders (Tom's machine had none of the dev3
fixed paths). run_browser_tests.sh says FAIL environment before building when no browser is found.
--enable-native-access=ALL-UNNAMED for JNA (Java 21 warning) in the scripts and the packaged app.

## 0.1-dev5 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

Flatpak browsers (Tom's Chrome is com.google.Chrome on Flatpak; installing a distribution Chromium would break
his Qt 6): found after PATH and /opt (com.google.Chrome, com.microsoft.Edge, org.chromium.Chromium,
com.brave.Browser, system or user installs) and run as `flatpak run --branch=stable --filesystem=PROFILE APP`,
access to the teaching profile folder only. CORNERMAN_TEACH_BROWSER also takes flatpak:APP.ID.

## 0.1-dev6 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

Tom's run of dev5 with Flatpak Chrome: the browser started and DevTools connected, then page set-up timed out
(java.util.concurrent.TimeoutException, no command named). dev6: set-up reordered so nothing that may wait for
a running page is sent before the page is released (user agent, binding, panel script, release, then
Page.enable and Runtime.enable); each command awaited and timed on its own; a stuck command is named in the log
with the browser's target list; Flatpak browsers get 60 s to start and 45 s per set-up step;
CORNERMAN_TEACH_HEADLESS=0 runs the browser checks in a visible window.

## 0.1-dev7 (2026-12-19, Claude (Opus 5.5); architecture Tom Dyer)

`teach pair ENDPOINT CODE` (PairClient): the one-time code from the signed-in Cornerman page and this device's
Ed25519 public key go to POST /teach/pair; the answer's device id must equal this device's own or nothing is
written; the token goes to pairing.json (owner only, written beside and moved in) and is never printed or
logged. SyncClient.https() is the one HTTPS transport, with a Bearer token for sync and erase and none for
pairing. Unit checks PA01-PA06. The server side is oorexx_cornerman_teach v0.1-dev1, whose interop test runs
these classes against it. TT06-TT09 and TT20 stay NOT RUN here and point to that package.

## 0.1-dev8 (2026-12-21, Claude (Opus 5.5); architecture Tom Dyer)

Interface rebuilt for polish, with no change to what is recorded or how. Shared tokens and controls in cm.css.
The tally lamp and a red window frame mark recording. Atkinson Hyperlegible Next and Mono are bundled (OFL;
LocalServer serves .woff2 as font/woff2). Teach Terminal: the rail lists recorded steps live (TerminalSession sends
the last 50, already masked, as "recorded" in its state message), the xterm theme matches, cell sizes are measured
with the loaded font, and below 960 px the rail is a drawer. Library: plain-word states and kinds with codes beside
them, a numbered step list with class colours and a legend, inline note editing and delete confirmation instead of
prompt() and confirm(), an export drawer with Copy, human sync messages that keep the code (NOT_PAIRED), a rejected
edit reloads the lesson so controls never show a value that was refused, an empty state, light and dark, and a
list-or-lesson view below 860 px. Web-page panel: tally button, 2x2 marks, minimise to a pill, a highlight of the
part of the page a mark will take, and Esc to cancel. Preview kit in tools/preview (not packaged).
Found while building: the panel's stylesheet constant was named CSS and hid the browser's CSS object, so
CSS.escape failed and field capture stopped; the live suite caught it (TT01, TT04, TT05 failed) and it is fixed.
The live test now checks the terminal's connected state by class, not by its wording.

## 0.1-dev9 (2026-12-21, Claude (Opus 5.5); architecture Tom Dyer)

From Tom's first run on his machine: 0 steps saved. Causes and fixes:
- Recording was not on (the log has no "teach on"), and the app gave no sign. The recorder now counts commands
  run with recording off, history lines not given and prompts seen, and the page shows the reason.
- Empty saves are refused; a speech-only save is saved with a note.
- Three start-up files that broke recording silently (reproduced: HISTSIZE=0, HISTIGNORE='*', PROMPT_COMMAND
  replaced on the first prompt) now record. History is reset after ~/.bashrc, the user's PS0 is kept with
  Teach's mark first, and a DEBUG trap guard restores the prompt hook, keeping the user's own trap.
- Library: "Before the first step" for narration at step 0.
- Preview kit: transitions off, because headless virtual time does not finish them.
Tests ST01-ST08.

## 0.1-dev10 (2026-12-21, Claude (Opus 5.5); architecture Tom Dyer)

Keep-out rules for folders in Teach Terminal, from Tom's recording of 21 Dec ("this directory you should never go
into"): an AVOID step with path, rule NEVER_ENTER and class NEVER, made by the "Never go here" button, by the spoken
command "never do this here" (which was only a mark before), or by accepting the panel's offer when speech sounds
like a rule. The recorder now knows the shell's folder at every prompt, recording or not, and the panel shows it.
Tests AV01-AV04.
Also in dev10: page set-up in the teach window no longer fails when a page paused at start does not answer its
first command (seen in three headless runs here, at Emulation.setUserAgentOverride or Runtime.addBinding). The
first try waits 5 s (15 s for a Flatpak browser), then the page is released and set up once more; the start page is
loaded only after set-up, so the user agent and panel script still apply. Seven live runs after the change: 28 PASS
each, the retry taken in four of them.

## 0.1-dev11 (2026-12-21, Claude (Opus 5.6); architecture Tom Dyer)

From Tom's lesson "explain my folders" (sealed TN01-TN04, GT01-GT03, KO01-KO04, REQ-00013747). Typed notes in Teach
Terminal; notes corrected or removed in the terminal page and the Library; "git" heard as "get", "kit" or "good".
Fixed: a lesson with a keep-out rule still taught the commands run in that folder, with their output. Fixed: a
command recorded the folder it ended in, not the one it ran from. Fixed: notes pointed at the wrong step when a rule
was added part way or a step was removed. SyncClient holds back a queued version that breaks its own keep-out rule.

## 0.1-dev12 (2026-12-21, Claude (Opus 5.6); architecture Tom Dyer)

"we probably shouldn't have the content of that cat command with my top secret diary in it" (Tom, 21 Dec 22:29). In
dev11 "Take them out" left the content in the older encrypted versions and the capture. Now it makes a new lesson
without those steps and deletes the old one (KO05). dev11 was given to Tom as a zip.

## 0.1-dev13 (2026-12-22, Claude (Opus 5.6); architecture Tom Dyer)

Teach learns from corrections of spoken notes and offers what it learned (sealed LC01-LC06). An automatic "git" that
the user undoes is left as heard from then on. The Library lists the learned words, with Forget.

## 0.1-dev14 (2026-12-23, Claude (Fable 5.2); architecture Tom Dyer)

Notes in the teach window for web pages (sealed WN01-WN07, GT04, REQ-00014113): a list in the panel with Edit and
Remove, a note line, learned words and certain "git" phrases offered, corrections teach. Typing in the panel is
shielded from the page. Fixed: after a move to another page the panel showed Speech off while it was on. Fixed: a
teach-window session of notes alone was dropped. Fixed: "get push notifications" became "git push notifications" in
Teach Terminal. The panel now stays inside a short window. Narrower than sealed: on web pages the loose "git" guesses
are not offered (WN02), because one button carries the whole offer and "we get stuff delivered" is ordinary speech.
Fixed (DT01, sealed in REQ-00014119, in the client since dev1): a DevTools command sent while another thread was
sending was dropped without a word. Sends are now in order. Tests: DT01 with a stand-in server in the unit suite, and
DT01-live with the browser; both fail on the dev13 code.

## 0.1-dev15 (2026-12-23, Claude (Opus 5.6); architecture Tom Dyer)

`cornerman-teach mcp`: approved lessons for an MCP agent on this computer (sealed LM01-LM12, REQ-00014195), with an agent's
report shown in the Library. Fixed (WA01, REQ-00014205, since dev1): a web lesson did not record the page that was open
when teaching started, so it could not be found by its page. Found by the first run of the packaged teach window.

## 0.1-dev16 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

Sign-in to Cornerman and the bridge (sealed BR01-BR12, REQ-00014627): signin, account, signout, bridge. One renewal at a
time across threads and programs. An idle connection is closed after one second, because a Cornerman node gives each open
connection one of its few workers.

## 0.1-dev17 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

The look of the Cornerman desktop app for the Library, the Terminal and the panel (sealed UX01-UX10, REQ-00014771). With no
lesson open the Library shows what needs the person, why, and a button. Reasons for a refusal in words. The list says which
lesson an agent could not follow. Sync's answer is shown also when no lesson is open; before, it was hidden.

## 0.1-dev18 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

bridge --only TOOL,TOOL and --calls N (AU01-AU03, REQ-00014829): an agent may be given a few tools and a number of calls; the
refusal is made on this computer. One call may take up to 15 minutes, because a rule may soon ask an LLM.

## 0.1-dev19 (2026-12-24, Claude (Opus 5.6); architecture Tom Dyer)

FAULT MENDED, there since dev16: signout deleted the tokens here only, so a copy of the file, from a backup say, went on working at
Cornerman for up to 30 days. Now the access is ended there too (POST /revoke, core dev37), and the answer says whether that
succeeded and what to do if not (SO01-SO09, REQ-00015111). Signing in again ends the earlier access.
