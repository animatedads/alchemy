# cornerman_teach_client v0.1-dev19

Cornerman Teach a Task: the client app. One pure Java app (decision C1) with
a **teach window** (a Chromium-family browser with its own profile, driven over DevTools, decision C2)
and **Teach Terminal** (a local web terminal on a pty). The user shows how a task is done; the client
records only what its capture rules allow and writes a capture for review. Captures become lessons
only when the user seals them in Cornerman.

- Architecture: Tom Dyer.
- Coding: dev15 to dev19 Claude (Opus 5.6), 23 and 24 Dec 2026; dev14 Claude (Fable 5.2), 23 Dec 2026; dev11 to dev13 Claude (Opus 5.6), from 21 Dec 2026; dev1 to dev10 Claude (Opus 5.5), from 19 Dec 2026 (dev1 core, dev2 speech-to-text, dev3 offline library, dev4-dev6 browser launch, dev7 pairing, dev8 interface, dev9 recording fixes, dev10 keep-out rules).
- Written by: Claude (Opus 5.5), lane cornerman-teach.
- Design: sphere `cornerman-teach` (start at `ct.start`); expectations TT01-TT27 sealed (REQ-00013113).

## Use

    bash scripts/package.sh
    build/package/cornerman-teach/bin/cornerman-teach terminal
    build/package/cornerman-teach/bin/cornerman-teach browse https://example.org
    build/package/cornerman-teach/bin/cornerman-teach library
    build/package/cornerman-teach/bin/cornerman-teach pair https://your-cornerman CODE
    build/package/cornerman-teach/bin/cornerman-teach sync

`terminal` prints a local address with a one-time launch key and opens it. `browse` opens the teach
window; close it to finish. Every capture goes into the encrypted offline library
`~/.cornerman-teach/library/` as version 1 of a lesson. `library` opens the Library page: review, edit,
approve on this device, export for local agents, delete, sync. `sync` sends approved lessons to Cornerman
when the device is paired (`~/.cornerman-teach/pairing.json`); without pairing nothing is sent. Run log:
`~/.cornerman-teach/teach.log`. `pair` takes the one-time code from your signed-in Cornerman page:
it sends the code and this device's public key to POST /teach/pair and keeps the token Cornerman returns
in `~/.cornerman-teach/pairing.json` (owner only); the token is never printed or logged. Both refuse to run as root or an elevated Administrator.

## What dev1, dev2 and dev3 do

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
| Speech off by default; push-to-talk (button or F8) by default; open mic only by choice | Speech, SpeechHost | TT21 TT22 |
| Audio in memory only, never written or sent | Speech, Microphone, VoskRecogniser | TT23 |
| Mic muted while a secret field has focus or a password prompt is up (echo off in line mode, read from the pty's slave) | Speech, EchoProbe, teach-panel.js | TT24 |
| "this is secret" and "mute" drop the utterance | Speech | TT25 |
| Narration is a NOTE (stated-by-user, spoken), never a value; spoken numbers masked, also when misheard | Speech | TT26 |
| Eight spoken commands from a restricted grammar | Speech, VoskRecogniser | TT27 |
| Offline library: capture, edit, approve with no network or pairing | Library, LibrarySession, library.js | TT28 |
| Every edit a new version, SHA-256 chained; capture never changed | Library, Canon | TT29 |
| Secret-shaped fields: NEVER to ASK only; the editor never adds a value | Library | TT30 |
| Approval signed with this device's Ed25519 key | DeviceKey | TT31 |
| Sync queue, idempotent, UNCERTAIN resent byte for byte, finals never resent | SyncClient, Library | TT32 |
| Stale head is CONFLICT, both kept, "keep mine" rebases on Cornerman's head | Library | TT33 |
| Export for local agents: personal once approved, work once sealed | Library | TT34 |
| Delete removes every version; erase queued if Cornerman had it | Library | TT35 |
| Pairing: https only; Cornerman's device id must be this device's; token to pairing.json only (dev7) | PairClient | PA01-PA06 (server PR01-PR04) |
| Library at rest: AES-256-GCM, file name as associated data; key DPAPI-wrapped on Windows, owner-only on Linux | LibraryCrypto | TT36 |

Speech model: not in git. Unpack vosk-model-small-en-us-0.15 to `~/.cornerman-teach/models/` or set
`CORNERMAN_TEACH_VOSK_MODEL`. Without it, switching speech on reports "speech is unavailable".

The Cornerman side (pairing, receive and seal, erase, teach.* tools; TT06-TT09, TT20) is ooRexx, package
`oorexx_cornerman_teach_v0.1-dev1`; its interop test runs this client's real classes against it.
Not yet: cmd.exe and WSL; Windows not yet run (pty4j ConPTY and DPAPI are in the jars, untested here).

## Tests

- `bash scripts/run_tests.sh` (declared to Autobuild): unit checks plus the local server over real
  sockets and a real bash on a pty4j pty. Lists every sealed expectation it does not cover as NOT RUN.
- `bash scripts/run_speech_tests.sh` (local evidence: needs the model, espeak-ng and ffmpeg): the eight
  commands and three narration lines spoken by four synthetic espeak-ng voices, through the real model.
- `bash scripts/run_browser_tests.sh` (local evidence, not declared: the build host may have no browser):
  the teach window and the terminal page in a real Chrome against synthetic fixture pages.

## Dependencies (lib/, pinned in lib/SHA256SUMS)

pty4j 0.14.0, vosk 0.3.45 (with its native libraries for Linux, Windows and macOS), jna 5.19.1, jna-platform 5.19.1, kotlin-stdlib 2.4.20 (pty4j needs it), slf4j-api 2.0.19;
xterm.js 6.0.0 in `src/main/resources/web`. Licences: THIRD_PARTY.md.

## Interface (dev8)

The three surfaces share one look: Teach Terminal, the Library and the teach panel in web pages.

- **Recording is shown by a tally.** While teaching, the Start teaching button lights red and a red frame surrounds the window. Red is used for nothing else.
- **Colour is semantic.** Green means sealed; amber means it needs your yes; each value class has its own colour (Constant, Profile, Ask, Confirm, Never), and the words always come first.
- **Type** is Atkinson Hyperlegible Next and Mono, bundled under the SIL OFL. It was chosen so paths and commands never confuse 0/O, 1/l/I. The terminal uses the Mono.
- **Teach Terminal** lists each recorded step as it happens, with its folder, its exit code and any flags. Below 960 px wide, the panel becomes a drawer.
- **The Library** shows plain words for states and step kinds, with the exact code beside them. Notes, delete and export are inline; no browser dialogs. Below 860 px it shows the list or one lesson. It follows the system light or dark setting; Teach Terminal and the web-page panel stay dark.
- **The teach panel** can be made small, and outlines the part of the page a mark will take; Esc cancels.

`tools/preview` is a development kit, not shipped: a stand-in for the client's WebSocket and a script that screenshots every page and state with headless Chrome.

    CHROME=/path/to/chrome sh tools/preview/shoot.sh /tmp/shots

## Recording in any bash set-up (dev9)

On 21 Dec 2026, Tom's first run on his own machine saved a lesson with 0 steps. The log shows that recording was
never switched on while he spoke. Separately, three common ~/.bashrc set-ups silently recorded nothing even with
recording on: HISTSIZE=0, a broad HISTIGNORE, and a prompt framework that replaces PROMPT_COMMAND. dev9 changes this:

- Teach's start-up resets the history settings after your ~/.bashrc has run.
- It keeps your own PS0 and puts its mark first.
- A DEBUG trap puts Teach's prompt hook back if something replaces it. Your own DEBUG trap still runs.
- The terminal rail says why commands that ran were not recorded: RECORDING_OFF, NO_HISTORY or HOOK_MISSING.
- With speech on and recording off, the Heard section says that speech is kept but commands are not.
- A lesson with nothing in it is not saved; the page says why. A lesson with speech only is saved, with that noted.
- In the Library, narration from before any step reads "Before the first step", not "After step 0".

Tests ST01-ST08 run a real bash under each failing set-up.

## Notes, and the word "git" (dev11)

Type a note in the line under the terminal (Ctrl+Enter jumps there and back); it is never sent to the shell.
Notes, typed or spoken, are listed in the panel, where each can be corrected or removed; the Library does the same.
The speech model cannot tell "git" from "get" by sound. Before commit, push, pull, clone, rebase, stash or
checkout it becomes "git" and the heard words are kept; before stuff, status, repo and the like the page offers it.

## Your Cornerman, for agents on this computer (dev16)

    cornerman-teach signin https://your-cornerman
    cornerman-teach account
    cornerman-teach bridge
    cornerman-teach signout

`signin` opens Cornerman's own page in your browser; you sign in there and say Allow. `bridge` is what an MCP agent starts:
it speaks MCP over stdio and passes each message to your Cornerman over HTTPS. Tools, rights, limits and usage are
Cornerman's; the bridge adds nothing and decides nothing. It is separate from `mcp`, which needs no sign-in and no network.

The tokens are encrypted under the library's key, for you alone, and are not on the screen, in the log or in an argument. As
with the library, on Linux that protects copies and backups, not a logged-in account.

`signout` ends the access at Cornerman (core dev37 or later) and then deletes the tokens here. They are deleted here in every
case. The answer says which of the two happened: `atCornerman` is ENDED or NOT_ENDED, `code` says why not, and `says` tells the person
where to end it: Cornerman's page Connected programs. An older core cannot do it; there the access ends by itself after 30 days
without use. Signing in again ends the earlier access of this computer, once the new one works.

A failure of the road is a JSON-RPC error, code -32050, with a word in `data.code`:

| Word | Meaning |
|---|---|
| NOT_SIGNED_IN, SIGNIN_ENDED | sign in (again) |
| NOT_REACHED | nothing was sent |
| NOT_AVAILABLE | Cornerman answered, but does not take the call now |
| UNCERTAIN | the message may have arrived; it was not sent a second time |
| NOT_ALLOWED | refused here: the tool is not on the list, or the calls are used up |

`bridge --only rules.call,rules.describe --calls 20` is for an agent that may use a few tools, a few times (dev18). What is not on
the list is refused on this computer and never sent, whatever the agent does.

`signin URL --ca FILE` adds a CA for a test node. Nothing turns certificate checks off. `--no-browser` only prints the
address. `signin`, `account` and `signout` write one JSON object to a line, so another program can follow them.

## Agents on this computer (dev15)

`cornerman-teach mcp` serves the approved lessons to an MCP agent on this computer, over stdio: the agent starts it, no
port is opened, nothing goes to a network. MCP 2026-07-28, 2025-11-25 and 2025-06-18. The Library shows the command
under "Connect an agent". Tools: teach.for, teach.lesson, teach.interests, teach.report, the names Cornerman uses.
- Served: personal lessons once approved, work lessons once sealed; the export rule, read afresh at every call.
- Terminal lessons only from this computer; web lessons only for their own origin. Keep-out folders come first.
- After teach.report says NOT_FOUND the steps are withheld until the user changes the lesson or says it is right.
Limits: the rules are what the agent is told, not a sandbox; an agent with a shell can still enter a kept-out folder. Any
program running as the user can start this command, as it can read the user's files. A web lesson with notes and no
steps has no address, so it is found by id only. Lessons taught before dev15 may lack their first address (WA01).
This is not the Cornerman bridge, which will speak to a Cornerman node.

## Notes in the teach window for web pages (dev14)

The panel on each page lists the session's notes, typed and spoken, with Edit and Remove, and has a note line.
A spoken note stays as heard. Learned words and the unmistakable "git" phrases are offered on one button; nothing
changes without the click, and a correction teaches as in dev13. The loose "git" guesses of Teach Terminal ("get
stuff") are not offered on web pages. The list lives in the client, so it is still there on the next page; so is
the Speech switch. Notes alone, with no steps, are saved.

What is typed in the panel cannot be read by the page. The panel's listeners are added before any script of the page
and stop key, input, composition and clipboard events from its own text boxes, so the page's listeners and keyboard
shortcuts get nothing. Limit: this rests on being first, which holds in the teach window's own profile (no extensions).
On a short window the panel scrolls inside the window; before dev14 it could only grow.

## DevTools commands no longer lost (dev14, DT01)

Since dev1 the client sent DevTools commands from several threads without an order. The JDK's WebSocket refuses a send
while another is pending, and the refusal was ignored, so a command could vanish and its caller waited 15 s. Seen as
a lost key in the dev14 live run (1 in 3 as an ordinary user); measured at 73 of 400 answered with 8 threads sending.
Sends now go one at a time and a failed send is reported. Possibly also behind dev10's page set-up timeout: not proven.

## Teach learns from your corrections (dev13)

Correct a spoken note and Teach learns the words that changed, with one neighbour ("reason falcon" is "Rasen
Falcon"). Next time it hears them it offers the right ones for one click; it never changes a note by itself. The
Library lists what was learned, with Forget. The words are encrypted on this computer, in no lesson, export or sync;
no audio is kept. Rewrites, digits and masked secrets teach nothing.

## A keep-out rule keeps its folder out of the lesson (dev11)

With a "Never go here" rule, commands that ran in that folder, moved into it or named it are not saved, nor is
output that mentions it. A lesson from dev10 that breaks its own rule is not approved, exported or synced until
"Take them out" is pressed in the Library: the clean lesson is a new one, and the old one is deleted with its capture
and every version (dev12), so what was in the folder is no longer on this computer in any lesson. Not seen: links, aliases, scripts and variables other than HOME that lead to the folder.
A command now records the folder it was run from ("cwd") and, if it moved, where it ended ("cwdAfter").

## "Never go here" for a folder (dev10)

In Teach Terminal you can tell agents to keep out of a folder. It becomes an AVOID step in the lesson: the folder's
path, rule NEVER_ENTER, class Never. Three ways:

- **Button:** "Never go here" under Mark a location. With no path typed, it takes the folder the terminal is in,
  which the panel shows.
- **Spoken command:** "never do this here". In a terminal, "here" is the current folder.
- **Offer:** when what you say sounds like a keep-out rule ("this directory you should never go into"), the panel
  asks "Never go into <folder>?". Nothing is added unless you press Add the rule.

The rule can be saved on its own, with recording off and no commands. Saying it twice gives one rule. In the Library
it reads "Never go into <folder>" and cannot be changed to another class. Tests AV01-AV04.
