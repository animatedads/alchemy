# Changelog

## 0.46 — 2027-01-02

- Renderer v0.49.0: the keyboard after a dialog closes (t67_keysback); GOTFOCUS and LOSTFOCUS (t68_gotfocus).
- Kit 0.35, with sections that fold.

## 0.45 — 2027-01-02

- Renderer v0.48.0: a drawing goes with its button (t66_hidden); lists with EXTSEL; tick marks as on Windows (the page's t62_styles).
- tests/bench: the sound heard through Rexx-tronics and Physics World.
- Kit 0.34, with tabs that close and move.

## 0.44 — 2027-01-01

- Renderer v0.46.0: sound (tests t64_sound, the page's t61_sound). v0.47.0: the sound demo and the sound header in the kit.
- Kit 0.33, with the test sheet and the signature box of oorexx_oodialog_extensions 0.1-dev4.

## 0.43 — 2027-01-01

- Renderer v0.45.0: a window sized by its program (test t63_resizeto).
- Kit 0.32: both demos of oorexx_oodialog_extensions 0.1-dev2.

## 0.42 — 2027-01-01

- v0.44.0: clientRect before a resizable dialog is shown; step `exercise`; dialogs by title, statics by text, `viewport`; kit folder docking/.
- New package oorexx_oodialog_extensions 0.1-dev1 (docking), tried here and on ooDialog/WASM.
- Checks: 134 of 134 offscreen and on xcb on main 498478b.

## 0.41 — 2027-01-01

- v0.43.0 is merged (main 498478b). Test only: fiscalReports passes on any date.
- Checks: on 1 January 2027 132 of 133 offscreen; the one left, fiscalReports, passes since its mend, also with the clock set to 30 June, 1 July, 31 December and 29 February.

## 0.40 — 2026-12-31

- v0.43.0: NUMBER and the modified flag on multi-line edits; sortChildren in any locale; backgroundBitmap fills the dialog; step `expect pixel`; OPTIONS_AUDIT.md corrected.
- v0.40.0, v0.41.0 and v0.42.0 are merged (main b0b920e).
- Checks: 133 of 133 offscreen and on xcb on main b0b920e.

## 0.39 — 2026-12-31

- v0.42.0: SORT on combo and list boxes; UPPER, LOWER, CENTER and RIGHT on multi-line edits; OPTIONS_AUDIT.md.
- Checks: 132 of 132 offscreen and on xcb on main e3dcbab with PR #68 merged locally.

## 0.38 — 2026-12-31

- v0.41.0: tools/oodqt_round.rex, one qualification round with a running log through oorexx_logging; rekit carries it.
- Checks: 131 of 131 offscreen and on xcb on main e3dcbab with PR #57 merged locally.

## 0.37 — 2026-12-30

- Renderer v0.40.0 (branch `oodialog-qt6-v0.40`, commit `4898e8e`, PR #60; merge after ooPaint's #57): the t55 dialect expects ooPaint v0.10.0's traced PNG and JPEG; a phone photo case in t58. Suite 131 of 131 both.
- Renderer v0.39.0 is merged: main `5dbd862`.
- Kit 0.26, with ooPaint v0.10.0.

## 0.36 — 2026-12-29

- Renderer v0.39.0 (branch `oodialog-qt6-v0.39`, commit `9e834de`, PR #54): qualified on layer v0.43.2 (TrackBar patched in the layer); the t42 dialect logs ooPaint's undo time. Suite 131 of 131 both; designer v0.88 50 of 50.
- Renderer v0.38.0 is merged: main `6773673`.
- Kit 0.25.

## 0.35 — 2026-12-29

- Renderer v0.38.0 (branch `oodialog-qt6-v0.38`, commit `5e40804`, PR #50): `imagePPM`, pictures decoded to PPM for ooPaint; a multi-line edit with HSCROLL or AUTOSCROLLH does not wrap. Suite 130 of 130 both.
- Renderer v0.34.0 to v0.37.0 are merged: main `a2f8cfd`.
- Kit 0.24.

## 0.34 — 2026-12-29

- Renderer v0.37.0 (branch `oodialog-qt6-v0.37`, commit `775177d`, PR #48) on main `cd3b490`: a track bar's selection range is drawn with ENABLESELRANGE; two upstream TrackBar faults reported; OodFlowChart v0.6.1 and designer v0.85 checked on Qt. Suite 128 of 128 both; sweep 113 of 122.
- Kit 0.23.

## 0.33 — 2026-12-24

- Renderer v0.36.0 (branch `oodialog-qt6-v0.36`, commit `6ffebbe`, PR #45) on main `66b5ce6` (oodialog-wasm v0.43.1 with ooPaint v0.8.0): ooPaint's six tests on Qt (t53 and t54 renamed from t45 and t46; new t55_oopaint_drop and t56_oopaint_new; t43's strokes glide); player mouse glide and words darkgreen, blue40, dialogs, deliveredLine; stale t50 and t51 dialects fixed, and the suite now names stale dialects. Suite 127 of 127 both.
- Kit 0.22.

## 0.32 — 2026-12-24

- Renderer v0.35.0 (branch `oodialog-qt6-v0.35`, commit `3178688`, PR #42) on oodialog-wasm v0.43.1: one source for winsystm.cls and SysIni (the layer's); dialects t56_lastmove, t57_sbarend, t58_sizingmin. Suite 123 of 123 both.
- Kit 0.21.

## 0.31 — 2026-12-24

- Renderer v0.34.0 (branch `oodialog-qt6-v0.34`, commit `a20a75d`, PR #39): upstream's displayWindowTree and quickShowAllMenus drive windows on Linux; player expect ==> /RE/. Suite 120 of 120 both.
- Kit 0.20. The stack up to v0.33.0 merged into main.

## 0.30 — 2026-12-24

- Renderer v0.33.0 (branch `oodialog-qt6-v0.33`, commit `3df626d`, PR #37): MULTILINE NOBORDER and NOWANTRETURN; overlapping-control order documented. Suite 118 of 118 both.
- Kit 0.19.

## 0.29 — 2026-12-24

- Renderer v0.32.1 (commit `1f64d1a`, PR #34): winsystm.cls and winrexxutil.cls say "off Windows"; the stale "WindowsClipboard only" message fixed; one-source agreement with the WASM chat; scroll bar keys at the ends (Wine sends them).

## 0.28 — 2026-12-24

- Renderer v0.32.0 (branch `oodialog-qt6-v0.32`, commit `4425d70`, PR #34) qualified on oodialog-wasm v0.43.0: one copy of winsystm.cls and SysIni; player select A | B; dialects t53_multifile, t55_fastdrag, t43@wasm-0.43. Suite 117 of 117 both; sweep 113 of 122.
- Kit 0.18.

## 0.27 — 2026-12-22

- Renderer v0.31.0 (branch `oodialog-qt6-v0.31`, commit `533309e`, PR #30): winsystm.cls WindowsManager, WindowObject, MenuObject over AT-SPI with the estate's D-Bus connector; test t54_atspi; kits carry the connector and their checkout's suite. Suite 113 of 113 both platforms.
- Kit 0.17.

## 0.26 — 2026-12-22

- Renderer v0.30.0 (branch `oodialog-qt6-v0.30`, commit `518fb9e`, PR #29): winsystm.cls (WindowsClipboard), winrexxutil.cls (SysIni); ooRexxTry runs; sweep 113 of 122. Suite 112 of 112 both platforms.
- Kit 0.16.

## 0.25 — 2026-12-22

- Renderer v0.29.0 (branch `oodialog-qt6-v0.29`, commits `6819221` and `1575a09`, PR #25) on oodialog-wasm v0.42.1 (`1712a5b`): the messages and events of the port's v0.40.1-v0.42.0; calendar views; bar placement. 110 of 110 offscreen and on xcb; sweep 99 of 122.
- Kit 0.15.

## 0.24 — 2026-12-19

- Renderer v0.28.0 (branch `oodialog-qt6-v0.28`, commit `ad63b83`, PR #22): the messages behind ooRexx bug #2258 (trunk r14160): undo on edits, a month calendar's delta. Test t51_undo. 106 of 106 offscreen and on xcb.

## 0.23 — 2026-12-19

- Renderer v0.27.0 (branch `oodialog-qt6-v0.27`, commit `cbbe5ee`, PR #21): no MOUSEMOVE for a pointer that has not moved; the designer's ns01_shell passes (its Qt dialect pauses before the drag after the click). 105 of 105 offscreen and on xcb.
- Main now holds oodialog-wasm v0.40.0 (PRs #7 to #17) and renderer v0.26.0 (PR #19).

## 0.22 — 2026-12-19

- Renderer v0.26.0 (branch `oodialog-qt6-v0.26`, commit `a1e230b`) on oodialog-wasm v0.40.0 (`034f080`, all 1,182 natives): an embedded dialog starts hidden until shown (CategoryDialog's pages all came up at once); t48_catdlg's Qt dialect; t49 as it is. 105 of 105 offscreen and on xcb.
- Kit 0.14 (renderer v0.26.0, ooDialog/WASM classes v0.40.0).
- Updated: current state, renderer contract, failure modes.

## 0.21 — 2026-12-19

- Renderer v0.25.0 (branch `oodialog-qt6-v0.25`, commit `7b7c918`) on oodialog-wasm v0.39.0 with OodFlowChart v0.6.0 (`1d8f673`): all nine OodFlowChart tests pass on Qt (fc09 on a real ooRexx_slam store); a double click as Windows sends it; an owner-drawn push button keeps its arrows; player words for the probes; the runner warns on page steps no dialect names. ooPaint v0.4.0/v0.5.0 qualified (t46 dialect). 103 of 103 offscreen and on xcb.
- Kit 0.13.
- Updated: current state, renderer contract, testing, failure modes, Linux kit.

## 0.20 — 2026-12-18

- Renderer v0.24.0 (branch `oodialog-qt6-v0.24`) qualified on oodialog-wasm v0.39.0 (526ff0b, PR #14): drops on the page's contract, one paint one step (gdiShow), Qt dialects chosen by the page steps, dialects for t45, t46, t47 and up16/oovideo. 94 of 94 offscreen and on xcb.
- Kit 0.12; the DROPFILES proposal withdrawn, the drawsize proposal rebased on v0.39.0.

## 0.19 — 2026-12-15

- Renderer v0.23.1 (branch `oodialog-qt6-v0.23`, commit `ada8840`): list-view column widths in pixels, GRIDLINES, modal dialogs that block the dialog they open over; found with Shmuel Metz's manualsgui, the first outside program run on the port (tests/external). 94 of 94 offscreen and on xcb with kit 0.10's suite.
- Kit 0.11 by the new tools/rekit.rex.
- Updated: current state, renderer contract, testing, failure modes, Linux kit, continuation.

## 0.18 — 2026-12-12

- Renderer v0.23.0 (branch `oodialog-qt6-v0.23`, commit `b0dcc0e`) on oodialog-wasm `a34ec04` (ooPaint v0.3.0): Qt 6.11 build fix (ChatGPT, REQ-00010433); EM_SETSEL on a multiline edit and an owner-drawn control drawn again when sized (REQ-00010393); menu bar outside the client area; no ligatures (REQ-00010387); the player's quoted text= on rows, nodes and tabs (REQ-00010441) and mouse rclick (REQ-00010375); ooPaint v0.3.0's dialects (t42, t43, t45, t46). 94 of 94 offscreen and on xcb with the v0.38.0 proposal patch; sweep 99 of 122.
- Kit 0.10: oodrun's Windows file names and Ctrl+C; kittest 15 checks.
- Updated: current state, renderer contract, oodWeb proposals, testing, failure modes, Linux kit, continuation.

## 0.17 — 2026-12-11

- Renderer v0.22.0 (branch `oodialog-qt6-v0.22`, commit `33c031c`) on oodialog-wasm `16f76f0`: files dropped from the desktop (DROPFILES) for the proposed ooDialog connectDropFiles, asked by the Designer chat (REQ-00010293, answered REQ-00010349); the oodWeb side as a proposal patch; t45_dropfiles; the player's dropfiles step. 89 of 89 with the patch, offscreen and on xcb.
- Kit 0.9 (with the patch, labelled); oodrun and kittest --only. Tom ran the first real drops on it (KDE Plasma, Dolphin; XWayland and native Wayland): right ids, full paths, the edit left empty.
- Updated: current state, renderer contract, oodWeb proposals, testing, Linux kit.

## 0.16 — 2026-12-11

- Renderer v0.21.0 (branch `oodialog-qt6-v0.21`, release `9c36515`, head `98fd91a`) on oodialog-wasm `16f76f0` (v0.36.0, ooPaint v0.1.0, v0.37.0): ooPaint runs on Linux (t42, t43); gdiBatch, the 20th message (t44); up-down acceleration (t41); a push button's pictures by state. 88 of 88 offscreen and on xcb; sweep 99 of 122.
- Fault fixed: a list box sent LBN_SELCHANGE for the program's own selection.
- Updated: current state, renderer contract, failure modes, testing, continuation. Kit 0.8.

## 0.15 — 2026-12-10

- Renderer v0.20.0 (branch `oodialog-qt6-v0.20`, commit `80171ef`) on oodialog-wasm `616cd54` (v0.35.1): the dialog's ACTIVATE, HELP, RESIZING, MOVE and POSCHANGED; tool bar state lists; 84 of 84 offscreen and on xcb.
- The sample failures v0.19.0 listed were fixed by this chat on Tom's word, where they were: oodialog-wasm v0.35.1 (four faults) and oorexx_win_resources v0.3 (TOOLBAR kind). Sweep 99 of 122 shown (was 94); the 20 errors left are winsystm.cls and OLE.
- Updated: current state, renderer contract, oodWeb proposals (none open), failure modes, continuation, testing, start here. Kit 0.7.

## 0.14 — 2026-12-10

- Renderer v0.19.0 by Claude (Fable 5.2) (branch `oodialog-qt6-v0.19`, commit `e1b9ea4`) on oodialog-wasm `87afc79` (v0.34.0): the date and time picker drawn by the renderer; .dll/.res resources with oodWeb.cls unchanged (host oodWeb.cls); button image lists; 94 of 122 shown (was 87).
- Kit 0.6 carries the whole suite (kittest --suite).

## 0.13 — 2026-12-10

- Renderer v0.18.1 (branch `oodialog-qt6-v0.18`, commit `1760315`): a press that begins a drag no longer selects; the list-view no longer takes a press for a key.
- Tom's run of kit 0.4 on his own display: 13 of 13 on xcb, the first on a physical display.

## 0.12 — 2026-12-10

- Renderer v0.18.0 (animatedads/oorexx branch `oodialog-qt6-v0.18`, commit `33721e8`), on and tested against oodialog-wasm `02c3f90` (v0.33.0): 74 of 74 offscreen and on xcb; sweep 87 of 122.
- List-view and tree-view events: label editing, drags, tips, keys, drop highlight; a page's tool tips fixed; no sideways scroll on a click.
- Resource reader oorexx_win_resources v0.2 (resourceData; alchemy PR #146); kit 0.4.

## 0.11 — 2026-12-07

- Renderer v0.17.0 (animatedads/oorexx branch `oodialog-qt6-v0.17`, commit `fc73f43`), on and tested against oodialog-wasm `9617f30` (v0.29.0 to v0.32.0): 73 of 73 offscreen and on xcb, with --designer and --pdfkit; sweep 87 of 122.
- Image lists drawn (masks, STATE lists), list-view ICON, SMALLICON and LIST layouts, getGridInfo, resource images; Qt expect files for t34 and tabOwnerDemoRc, with their reasons.
- Linux kit 0.3; licence article: oodialog-wasm and the Designer now state the CPL; the copyright holder differs.

## 0.10 — 2026-12-03

- Renderer v0.16.0 (animatedads/oorexx branch `oodialog-qt6-v0.16`, commit `c1c6bf1`), on and tested against oodialog-wasm `aa4cd70` (v0.26.0 to v0.28.2): 68 of 68 offscreen and on xcb, with --designer and --pdfkit; sweep 87 of 122 (unchanged).
- New articles: `qt6.linux-kit` (the Linux kit, 0.1 and 0.2) and `qt6.licence` (CPL v1.0, as ooDialog; what the kit carries).
- Updated: current state, renderer contract (SVG images, TCM_SETCURFOCUS notices, read-only edits), testing (new words and selectors; kitcheck, kittest), oodWeb proposals, failure modes (v0.16.0 lessons), continuation (licence check and kit in each release).

## 0.9 — 2026-11-21

- Renderer v0.15.0 (animatedads/oorexx branch `oodialog-qt6-v0.15`, commit `5cc1c57`), on and tested against oodialog-wasm `e2e7899` (v0.24.0 and v0.25.0): 65 of 65 offscreen and on xcb, with --designer and --pdfkit; sweep 87 of 122 (was 86).
- Updated: current state, renderer contract (19 messages; scroll bars, NM_ notifications, scattered ops), failure modes (v0.15.0 lessons), testing (new words, first-difference report), oodWeb proposals, continuation.

## 0.8 — 2026-11-20

- Renderer v0.14.0 (animatedads/oorexx branch `oodialog-qt6-v0.14`, commit `f350653`), on and tested against oodialog-wasm `191da5a` (v0.23.0): 60 of 60 offscreen and on xcb, with --designer and --pdfkit; sweep 86 of 122 (unchanged).
- Updated: current state, renderer contract (re-bar, dialogs within reach), failure modes (v0.14.0 lessons), testing (new expect words, screenarea), oodWeb proposals, continuation (compare screenshots with the page's).

## 0.7 — 2026-11-19

- Renderer v0.13.0 (animatedads/oorexx branch `oodialog-qt6-v0.13`, commit `33c784f`), on and tested against oodialog-wasm `d15b927` (v0.22.0): 58 of 58 offscreen and on xcb, with --designer and --pdfkit; sweep 86 of 122 (was 84).
- Updated: current state, renderer contract (tool bar, custom draw), failure modes (v0.13.0 lesson), testing (up10, new expect words), oodWeb proposals, continuation.
- tools/build_sphere.rex now writes MANIFEST.sha256 itself.

## 0.6 — 2026-11-19

- Renderer v0.12.0 (animatedads/oorexx branch `oodialog-qt6-v0.12`, commit `7ec85a5`), on and tested against oodialog-wasm `be78d99` (v0.21.0): 55 of 55 offscreen and on xcb, with --designer and --pdfkit; sweep 84 of 122 (unchanged).
- Updated: current state, renderer contract (deliver, windowAt, status bar, v0.21.0 natives, CSS colours), failure modes (v0.12.0 lessons), testing (print group, new expect words), oodWeb proposals (the v0.19.0 patch still applies), continuation.

## 0.5 — 2026-11-17

- Renderer v0.11.0 (animatedads/oorexx branch `oodialog-qt6-v0.11`, commit `e0cacf9`), on and tested against oodialog-wasm `aad1631` (v0.19.1): 51 of 51 offscreen and on xcb; three demo samples checked with real X input.
- Updated: current state, renderer contract (virtual-key codes), failure modes (v0.11.0 lessons).

## 0.4 — 2026-11-16

- Renderer v0.10.0 (animatedads/oorexx branch `oodialog-qt6-v0.10`, commit `a67adba`), on and tested against oodialog-wasm `ee4b515` (v0.19.0): 50 of 50 offscreen and on xcb; sweep 84 of 122.
- Updated: current state, renderer contract (pagedTab, tab.outer, minimum tab width, pushed buttons), oodWeb proposals (v0.19.0 took tab_calcRect; the other three in a v0.19.0 patch).

## 0.3 — 2026-11-15

- Renderer v0.9.0 (animatedads/oorexx branch `oodialog-qt6-v0.9`, commit `cebff2e`), on and tested against oodialog-wasm `71f3590` (v0.18.0): 48 of 48 offscreen and on xcb; sweep 83 of 122.
- Updated: current state, renderer contract (tool tips, tv.hit, tv.rect), testing (tip expects, output checks), failure modes (v0.9.0 lessons), continuation (Linux ooDialog ownership; tool tips).

## 0.2 — 2026-11-15

- Added `profiles/oodialog-linux-qt6.json`, which the Gopher index needs: without it the sphere was merged (PR #147) but never listed.

- Renderer v0.8.0 (animatedads/oorexx branch `oodialog-qt6-v0.8`, commit `4aedf18`), on and tested against oodialog-wasm `2423db8` (v0.17.0): 45 of 45 offscreen and on xcb; sweep 81 of 122.
- Updated: current state, renderer contract (month calendar, ResizingAdmin, editable combo), testing (STEPS NOT FINISHED, the new Qt dialect), failure modes (v0.8.0 lessons), continuation (the Fluent controls lane).

## 0.1 — 2026-11-15

- Created the sphere for the Qt6 renderer, at renderer v0.7.0 (animatedads/oorexx branch `oodialog-qt6-v0.7`), tested against oodialog-wasm `fc16dfb` (v0.15.0).
- Eight articles: start here, current state, architecture, renderer contract, testing, oodWeb proposals, failure modes, continuation.
- Provenance computed by `tools/build_sphere.rex` from git, not typed.
- Written late. Until now, renderer v0.1.0 to v0.7.0 were documented only in the branches and in STATUS mail to TOM.
