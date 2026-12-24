# Qualification: cornerman_teach_client 0.1-dev19

Written by Claude (Opus 5.5), 19 Dec 2026. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).

Category: LOCAL_PASS in a Linux cloud workspace (JDK 21, bash 5, Chrome, espeak-ng). Not field-tested; not run
on Windows (DPAPI key wrapping, PowerShell, ConPTY written but unrun); no real microphone or voice.

- `scripts/run_tests.sh`: 125 PASS, 0 FAIL, 7 NOT RUN (TT06-TT09 and TT20 are Cornerman side; TT27-live and the
  browser group have their own scripts). TT32-TT33 run against FakeCornerman, a contract test double written
  from addendum D; the real Cornerman side is not built.
- `scripts/run_speech_tests.sh`: 9 PASS (8 of 8 commands for four synthetic voices).
- `scripts/run_browser_tests.sh`: 28 PASS against headless Chrome, including the Library page offline.

Run both as root and as an ordinary user (unit and browser suites), after the first dev3 submission
(20261219T134901Z-...-43b7a5) FAILED on the build host: the library made its queue folder rw------- (no
execute bit), which only root can enter; the workspace ran as root, so the local runs missed it. Fixed (folders
are rwx------), and the ordinary-user run also exposed a race in the teach window's page set-up (Runtime.enable
waits for a paused page), now sent in order without waiting. Both suites now pass as either user.

dev4 (browser discovery, JNA native-access flag): unit suite 125 PASS as root and as an ordinary user; browser
suite 28 PASS as both; with /usr/bin hidden from PATH the script found the browser under /opt/google/chrome.
On Tom's machine dev3 passed the unit suite (125 PASS) and the browser suite found no browser in dev3's fixed paths.

dev5 (Flatpak browsers): unit suite 127 PASS (adds the profile-only grant and app-id checks); browser suite
28 PASS with a regular Chrome. The Flatpak launch itself is NOT RUN here: Flatpak installs of com.google.Chrome
and org.chromium.Chromium both failed in this container at the deploy step ("Could not connect"), so the
first real run is on Tom's machine.

dev6: Tom's run of dev5 (16:24) proved the Flatpak launch and the DevTools connection, then page set-up timed
out. dev6 reorders and instruments the set-up. Unit suite 127 PASS as root and as an ordinary user; browser
suite 28 PASS against Chrome for Testing 158 and against regular Chrome stable 159.0.8154.112 (unpacked from
Google's .deb, run as an ordinary user). The Flatpak itself still cannot be installed here; Tom's machine runs it.

dev7 (pair command): unit suite 133 PASS, 0 FAIL, 7 NOT RUN as root and as an ordinary user (adds PA01-PA06).
The pairing and sync code ran against the real server side for the first time: oorexx_cornerman_teach 0.1-dev1's
interop test (12 PASS) drives these classes against the ooRexx package through a pipe. The browser and speech
suites are unchanged from dev6 and were not rerun.

dev8 (interface): unit suite 133 PASS, 0 FAIL, 7 NOT RUN; live browser suite 28 PASS with Chrome stable 159,
as root and as an ordinary user. One live run before that timed out at page set-up (Emulation.setUserAgentOverride,
15 s); the next three runs passed. Pages were checked by screenshot at 1440x900 (light and dark) and 780x437, from
the preview kit and from the live suite's real pages. The speech suite was not rerun: dev8 changes no speech code.

dev9 (recording fixes): unit 141 PASS, 0 FAIL, 7 NOT RUN, including ST01-ST08 with a real bash under each failing
start-up file. Live browser 28 PASS. Both were run as root and as an ordinary user. Before the fix, a probe with
dev8's start-up recorded 0 of 3 commands under HISTSIZE=0, HISTIGNORE='*' and a replaced PROMPT_COMMAND. Not
known: what Tom's own ~/.bashrc contains. His log shows recording was off, which dev9 now reports on the page.

dev10 (keep-out rules): unit 145 PASS, 0 FAIL, 7 NOT RUN, including AV01-AV04 with a real bash. Live browser 28 PASS.
Both as root and as an ordinary user. The offer after speech was checked by unit test of the wording rule and by
screenshot from the preview kit, not with a microphone.

NOT RUN is never a pass.

dev11 (Claude (Opus 5.6)): unit suite 162 PASS, 0 FAIL, 7 NOT RUN. The live, speech and interop runs are in the lane report.
Synthetic voices, 10 lines each, small model against vosk-model-en-us-0.22-lgraph: word error rate en-us 0.44 / 0.61,
en-gb 0.55 / 0.73, en-gb-scotland 0.75 / 0.72, about six times slower; the small model stays. No real voice was tested.

dev12: unit suite 163 PASS, 0 FAIL, 7 NOT RUN (adds KO05, which decrypts every library file and looks for the content).

dev13 (Claude (Opus 5.6), 22 Dec 2026): unit suite 173 PASS, 0 FAIL, 7 NOT RUN; speech 9 PASS (synthetic voices); live browser
28 PASS; interop with oorexx_cornerman_teach 0.1-dev3 12 PASS. LC02 is tested with note text, not through a microphone.

dev14 (Claude (Fable 5.2), 23 Dec 2026): unit suite 182 PASS, 0 FAIL, 7 NOT RUN, as root and as an ordinary user. Speech 9 PASS
(synthetic voices). Live browser 39 PASS in seven runs after the DT01 fix (three as root, four as an ordinary user); before
the fix one ordinary-user run in three lost a key event. Interop with oorexx_cornerman_teach 0.1-dev3: 12 PASS.
Mutations: with the panel's key shield removed, WN05-live fails; with the send order removed, DT01 answers 50 of 400.
Not tested: speech in the panel with a microphone (WN07-live sets the state by hand); the teach window from the packaged app.

dev15 (Claude (Opus 5.6), 23 Dec 2026): unit suite 197 PASS, 0 FAIL, 7 NOT RUN; live browser 41 PASS. Official MCP clients against
the packaged app: @modelcontextprotocol/sdk 1.32.3, and @modelcontextprotocol/client 2.6.0 speaking 2025-11-25 and 2026-07-28.
PW01: the packaged teach window on a virtual display (Xvfb), as an ordinary user: teach, note, close, approve in the Library, read back
by an MCP call. Not tested: a real agent product, Windows, a microphone.

dev16 (Claude (Opus 5.6), 24 Dec 2026): unit suite 197 PASS, 0 FAIL, 7 NOT RUN; sign-in and bridge 23 PASS against a stand-in
service that misbehaves on purpose; 7 PASS over TLS against the real core dev34 (tests/node/run_live.sh), also with the rules
plugin dev6. Found and mended while testing: the renewal lock failed between threads of one program; idle connections of the
bridge kept others out of a node with few workers. Not tested: Windows, macOS, a node on the internet, a person at the pages
(the test person is a program; on a test node the core expects the public site name as the form's origin).

dev17 (Claude (Opus 5.6), 24 Dec 2026): unit suite 197 PASS, 0 FAIL, 7 NOT RUN; sign-in and bridge 23 PASS; live browser 41 PASS.
tools/preview/measure.py in Chrome: 50 pages (8 states, light and dark, 1440, 1000 and 420 wide, and the panel) with text contrast of
at least 4.5 to 1, nothing beyond the edge, and in three states every control reached with Tab and a visible focus. It found the
Terminal's bar too wide for a narrow window, which is mended. Not tested: a screen reader, Windows, macOS, high-contrast settings.

dev18 (Claude (Opus 5.6), 24 Dec 2026): unit suite 197 PASS, 0 FAIL, 7 NOT RUN; sign-in and bridge 27 PASS. The screens are dev17's,
unchanged, so the browser runs were not repeated. Not tested: a call that really takes minutes.

dev19 (Claude (Opus 5.6), 24 Dec 2026): unit suite 197 PASS, 0 FAIL, 7 NOT RUN; sign-in and bridge 38 PASS against a stand-in that is too old,
names another site for the token, refuses, or never answers (6 seconds, then signed out here). Real core dev37 with rules dev9: 10 PASS. A copy of the
signed-out file is refused for both tokens, and one bridge answers after 2, 17 and 62 quiet seconds. Real core dev36: 8 PASS. The screens
are dev17's, unchanged. Not tested: the live Cornerman, Windows, macOS.
