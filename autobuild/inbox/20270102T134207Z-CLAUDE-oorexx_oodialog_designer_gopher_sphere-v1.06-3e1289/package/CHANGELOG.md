# Changelog

## 1.06 - 2027-01-02
- Designer v0.110: a letter typed right after a key is no longer lost; texts in Windows-1252, ISO 8859-1, UTF-16 and EBCDIC; parts of zip files taken over and changed in the comparison.

## 1.05 - 2027-01-02
- Designer v0.109: the editor goes by characters, not bytes (Backspace next to an umlaut broke the text before); PDF files compared by their text; three tables merged by their key.

## 1.04 - 2027-01-02
- Designer v0.108: differences between two tables taken over and saved; zip files and documents (Word, PowerPoint, Excel, OpenDocument) compared by what is in them.

## 1.03 - 2027-01-02
- Designer v0.107: three folders merged; tables (CSV, TSV) cell by cell; oodcompare.rex, which did not start in v0.106, mended.

## 1.02 - 2027-01-02
- Designer v0.106: a log of 3 GB and 37 million lines opens, is searched, changed, undone and saved in the editor window; the comparison of binary files lines their bytes up.

## 1.01 - 2027-01-01
- Designer v0.105: a hex view and editor for binary files of any size, with values, EBCDIC, search and replace; a closed second pane no longer leaves its picture over a scroll bar.

## 1.00 - 2027-01-01
- Designer v0.104: spelling of comments, strings and documents in the editor's window. A split bar follows the pointer exactly in a browser.

## 0.99 - 2027-01-01
- Designer v0.103: definitions, uses and renaming in ten more languages; renaming a Rexx method reaches its siblings through a common parent; templates and f-strings read as code in the comparison. A difference between two forms can be taken over from one to the other.

## 0.98 - 2027-01-01
- Designer v0.102: renaming with its uses; two forms compared control by control; oodcompare.rex finds its window without REXX_PATH.

## 0.97 - 2027-01-01
- Designer v0.101: one text in two panes; comparison by parts (changed, renamed, moved) in eight languages and Markdown.

## 0.96 - 2027-01-01
- Designer v0.100: a project's Android screens open one another; the actions offered are Android's; a menu entry without code and the Qt6 phone window mended.

## 0.95 - 2027-01-01
- Designer v0.99: letters and colours of Android views and the background of a screen, as properties.

## 0.94 - 2026-12-31
- Designer v0.98: phone look on the design canvas; group box as parent; list view rows; screen designer dev24; merge of repeated lines mended. Mended also: a stray first button on Qt6. The mends of the palette and the run message: Claude (Opus 5.6).

## 0.93 - 2026-12-31
- Designer v0.97: phone layout Editor keys, Undo and Save; Design's moving row; Props keeps typed values; a view per tab; two faults mended.

## 0.92 - 2026-12-31
- Designer v0.96: a narrow-window layout for the studio (OodStudioNarrow, OodSplitter~solo): one pane at a time, a plain-field Editor with a target list and Run it; property grid's names column follows the width.

## 0.91 - 2026-12-31
- Designer v0.95: the emulated phone emulates the wire under android.cls (OodAndroidWire, OodPhoneModel) and runs oorexx_android 0.1-dev24's samples unchanged; Android screens get tab strip, list view, tree, date, menu, label gravity.

## 0.90 - 2026-12-31
- Designer v0.94: screens for Android (target android: OodAndroidGen), an emulated phone (OodAndroidPreview, OodAndroidPhone) that also runs oorexx_android's own samples unchanged, and the .rxa application.

## 0.89 - 2026-12-31
- Designer v0.93: the editor as a place to work in: a full-screen window with many texts, a pane of tools, templates, colours for nine more languages; rexx oodedit.rex runs it alone.

## 0.88 - 2026-12-30
- Designer v0.92: compared as code, found as code (OodSource.cls); proven by laying every program of the designer out anew at random and running all tests on the copy, and against clang-format, Prettier, Black, xmllint and sqlformat.

## 0.87 - 2026-12-30
- Designer v0.91: OodFindFiles (places, find and replace, symbols), OodFindDlg, the Editor menu; nine dialogs mended.

## 0.86 - 2026-12-30
- Designer v0.90: comparison and merge (OodCompare, OodCompareView, OodCompareDlg, oodcompare.rex), the editor tools (OodEditTools), the Editor menu.

## 0.85 - 2026-12-30
- Designer v0.89: the plugin Transactions (CICS) on two systems, screen designer dev19, a sign that a button is at work, more room for a terminal.

## 0.84 - 2026-12-29
- Designer v0.88: COBOL (screen designer dev15), errors said by event and line (OodDesign~placeOfError), double clicks on the page, OodFlowChart v0.6.1.

## 0.83 - 2026-12-29
- Designer v0.87: Steel Cage dev4, terminals on the page, several switches, power. A correction: the terminal's failure in a flat class folder came from screenTerminal(), which looks for the Terminal Machine in the estate's folders, and not from As400Instance.cls.

## 0.82 - 2026-12-29
- Designer v0.86: virtual networks, Steel Cage on a tab (plugin cage); Enter in a view's input line.

## 0.81 - 2026-12-28
- Designer v0.85: the screens and RPG plugins of lane screen-designer taken in; a view's detail in a fixed font; showDoc with HERE; Run stays on the toolbar's first row.

## 0.80 - 2026-12-24
- Designer v0.84: Undo and Redo, the page opens with the kept project, refusals keep their message on ooRexx/WASM 0.2.5, platform names of ooRexx/WASM 0.3.0 and later.

## 0.79 - 2026-12-24
- Correction: sphere v0.78 said designer v0.83 was submitted and named no commit. It was published too early: the package's t27_agentbox had failed once and stopped the release. The test passed 9 of 9 repeats and the full rerun; the cause of the one failure is not known. v0.83 is submitted now. Written by Claude (Opus 5.6).

## 0.78 - 2026-12-24
- Designer v0.83 submitted: a current library index; the file to install can be chosen in the studio. v0.82 PASS; v0.81 and v0.82 merged to main (PR #38). Article demo updated. Written by Claude (Opus 5.6).

## 0.77 - 2026-12-24
- Designer v0.82 submitted: the pages load faster; the studio's file dialogs filter. v0.81 PASS. Article demo updated. Written by Claude (Opus 5.6).

## 0.76 - 2026-12-24
- Designer v0.81 submitted: the studio page keeps its files; its examples open; plugins used, not only switched on, in a browser. v0.80 PASS, merged to main (PR #36). Article demo updated. Written by Claude (Opus 5.6).

## 0.75 - 2026-12-24
- Designer v0.80 submitted: plugins on the studio page; Stop ends agents and runs; no standing test failures. v0.79 PASS, merged to main (PR #35). Article demo updated. Written by Claude (Opus 5.6).

## 0.74 - 2026-12-24
- Designer v0.79 submitted: the month calendar's default size; forms drawn at the size they run at. v0.78 PASS. Article demo updated. Written by Claude (Opus 5.6).

## 0.73 - 2026-12-24
- Designer v0.78 submitted: a studio drag ends where the button is let go; the studio on WebKit and Firefox. v0.77 PASS, merged to main (PR #33). Article demo updated. Written by Claude (Opus 5.6).

## 0.72 - 2026-12-23
- Designer v0.77 submitted: the page designer on WebKit and Firefox, three page faults fixed; Add a file for plugin views. v0.76 PASS, merged to main (PR #28). Articles plugin-views and demo updated. Written by Claude (Opus 5.6).

## 0.71 - 2026-12-23
- Designer v0.76 submitted: a plugin view's chart on the page (OodFlowSvg.cls, viewChart, viewNode). v0.75 PASS. Article plugin-views updated. Written by Claude (Opus 5.6).

## 0.70 - 2026-12-22
- Designer v0.75 submitted: plugin views on the page designer (OodPluginHost view methods, OodPageViewContext, the Views panel); qualified on main's ooDialog/WASM v0.42.1 and Qt6 v0.29.0 (40/40). v0.74 PASS. Article plugin-views updated. Written by Claude (Fable 5.2).

## 0.69 - 2026-12-19
- Designer v0.74 submitted: built on ooDialog/WASM v0.40.0, qualified on Qt6 v0.25.0, OodFlowChart v0.6.0 in place of v0.1.0 (the ooDialog/WASM chat's, unchanged). v0.73 PASS. Article flowchart updated. Written by Claude (Opus 5.5).

## 0.68 - 2026-12-19
- Designer v0.73 submitted: the rule editor on the engine's RuleEditorSession (dev12) and Test draft (dev13); studio plugin views with eight buttons sized to their labels; dialogtests counts a runner without a summary as failed. Article business-rules v0.4. Written by Claude (Opus 5.5).

## 0.67 - 2026-12-15
- Standing rules for the public demo (an outside user is testing it): Autobuild PASS only, previous bundle kept for rollback, tester reports reproduced by a test first, branch code. Deploy and rollback through sshnode.sh. Article demo v0.6. v0.72 PASS. Written by Claude (Opus 5.5).

## 0.66 - 2026-12-14
- Designer v0.72 submitted: built and shipped on ooDialog/WASM v0.39.0 (the ooDialog/WASM chat's back-buffer fix, PR #14); tools/build.rex checks the port's version; text sizes kept between paints. Article demo v0.5. v0.70 and v0.71 PASS. Written by Claude (Opus 5.5).

## 0.65 - 2026-12-14
- Designer v0.71 submitted: the page designer gets the project (tabs, documentation pages, overview, one-file bundle) and code layout. Article tabs updated. Written by Claude (Opus 5.5).

## 0.64 - 2026-12-14
- Designer v0.70 submitted: one event, one paint (flicker reported from the demo). Article demo v0.4. v0.69 PASS. Written by Claude (Fable 5.2).

## 0.63 - 2026-12-14
- Designer v0.69 submitted: gzip in oodserve.mjs, parked controls out of sight on the page, wiretree no longer nests plugins. Article demo v0.3. v0.68 PASS. Written by Claude (Fable 5.2).

## 0.62 - 2026-12-14
- Designer v0.68 submitted: rule dependencies (the Rule library's Dependencies mode, result bindings, Run plan) on the engine's dev10. Article business-rules v0.3. v0.67 PASS. Written by Claude (Fable 5.2).

## 0.61 - 2026-12-13
- Designer v0.67 submitted: the form's width and height from the studio's property grid (reported from the demo). v0.66 PASS.

## 0.60 - 2026-12-13
- Designer v0.66 submitted: the studio on the page (studio.html), oodserve.mjs --tls/--name/--log, tools/demo.rex. New article oodialog-designer.demo. v0.65 PASS.

## 0.59 - 2026-12-13
- Designer v0.65 submitted: the rule library (classes, rule classes, groups, languages) on the engine's dev6 class resolution. Article oodialog-designer.business-rules v0.2. v0.64 PASS.

## 0.58 - 2026-12-13
- Designer v0.64 submitted: business rules on ChatGPT's oorexx_business_rules v0.1-dev3 (a Business rules tab with the source edited above the buttons, the graph on the chart, Run and Run tests; a Rule runs tab). New article oodialog-designer.business-rules, with Tom Dyer's three-dimension rule hierarchy decision. v0.63 PASS.

## 0.57 - 2026-12-13
- Designer v0.63 submitted: code layout (layout files, six shipped, the project's or the person's choice, a meaning check). New article oodialog-designer.layout. v0.62 PASS.

## 0.56 - 2026-12-13
- Designer v0.62 submitted: plugin views; the Queue Fabric, Storage Fabric and Inspector Clouseau on tabs. New article oodialog-designer.plugin-views. v0.60 and v0.61 PASS.

## 0.55 - 2026-12-13
- Designer v0.61 submitted: the agent box on the documentation (Write, Draft, Question on a page). Article tabs v0.2. v0.60 submitted, not yet built.

## 0.54 - 2026-12-13
- Designer v0.60 submitted: tabs in the native studio, the change bus and OodProject. New article oodialog-designer.tabs. v0.59 PASS.

## 0.53 - 2026-12-13
- Designer v0.59 submitted: components in the page designer's palette, builders drawn from the descriptor through one settings class per component (article prepackaged v0.3). v0.58 PASS.

## 0.52 - 2026-12-13
- Designer v0.58 submitted: the evidence reader (SLAM in place, or a declared model command). Article prepackaged v0.2. v0.57 PASS.

## 0.51 - 2026-12-12
- Designer v0.57 submitted: components, prepackaged elements from the plugins (logon panel, mainframe screen over the Terminal Machine's TN3270 wire), residency and the data map. New article oodialog-designer.prepackaged. v0.56 PASS.

## 0.50 - 2026-12-12
- Designer v0.56 submitted: parity batch 6, libraries (with the estate discovery from GitHub), graph editing, autosave; object-editor v0.8.2 (article plugins v0.10). v0.55 PASS.

## 0.49 - 2026-12-12
- Designer v0.55 submitted: parity batches 4 and 5, the repository and languages (article plugins v0.9). v0.54 PASS.

## 0.48 - 2026-12-12
- Designer v0.54 submitted: parity batch 3, plugins, findings and Ask (article plugins). v0.53 PASS.

## 0.47 - 2026-12-12
- Designer v0.53 submitted: parity batch 2, the form and the run; tools/dialogtests.rex (articles components, build-and-test). v0.52 (portability) PASS.

## 0.46 - 2026-12-12
- Designer v0.52 submitted: portability between Windows, Linux and the page (new article oodialog-designer.portable; plugins; start; qualification). v0.49, v0.50 and v0.51 PASS.

## 0.45 - 2026-12-12
- Designer v0.51 submitted: the database side natively (new article oodialog-designer.database; start; qualification). v0.50 PASS.

## 0.44 - 2026-12-12
- Designer v0.50 submitted: the Wire studio, phase 2 (article oodialog-designer.wire v0.4; start; qualification). Built on the agent box's v0.49.

## 0.43 - 2026-12-12
- Designer v0.49 submitted: the agent box (Claude Code, Codex, Gemini CLI, Cornerman Code-Assist; articles plugins v0.6, components v0.10, build-and-test v0.20, qualification v0.40, start v0.41). v0.48 PASS.

## 0.42 - 2026-12-12
- v0.47 PASS (first cut, published); its corrected tree cannot replace it, so the correction is designer v0.48 (submitted; article oodialog-designer.wire v0.3).

## 0.41 - 2026-12-12
- Correction: the MailReader uses Wire's own WireMailReaderBehaviour, not a rewrite (article oodialog-designer.wire v0.2; branch 1c7d84a; v0.47 resubmitted).

## 0.40 - 2026-12-12
- Designer v0.47 submitted: Alchemy Wire on ooDialog, phase 1 (new article oodialog-designer.wire; plugins). v0.46 PASS.

## 0.39 - 2026-12-12
- Designer v0.46 submitted: Muse's Markdown, svn and cvs; real-tool test; git list fix (articles richedit v0.6, plugins). v0.45 PASS.

## 0.38 - 2026-12-12
- Designer v0.45 submitted: parity with the page, batch 1 (docs/PARITY.md; components v0.9). v0.43 and v0.44 PASS.

## 0.37 - 2026-12-12
- Designer v0.44 submitted: Muse's JSON and XML files under the designer's licence (Tom Dyer's decision; articles richedit v0.5, authority).

## 0.36 - 2026-12-12
- Designer v0.43 submitted: Muse's JSON and XML in the editor, the language registry, an editor fix found by the live tests (article oodialog-designer.richedit). v0.42 PASS.

## 0.35 - 2026-12-12
- Correction: the design's ::RESOURCE is its own line format, not JSON (components article v0.8; branch 579f343).

## 0.34 - 2026-12-12
- Designer v0.42 submitted: the class explorer, and docs/INTEGRATION.md (Muse's XML/JSON editors, documents, phase 4, Tools); article oodialog-designer.components v0.7. v0.41 PASS.

## 0.33 - 2026-12-11
- Designer v0.41 submitted: pictures in the studio tree (tools/icons.rex; article oodialog-designer.components v0.6). v0.39 and v0.40 PASS.

## 0.32 - 2026-12-11
- Designer v0.40 submitted: the studio tree made plainer (article oodialog-designer.components v0.5). v0.38 PASS.

## 0.31 - 2026-12-11
- Designer v0.39 submitted: OodStudio phase 3, run, trace, breakpoints and the flow chart (OodCodeFlow.cls; article oodialog-designer.components v0.4).

## 0.30 - 2026-12-11
- Designer v0.38 submitted: OodStudio phase 2, the code tree and editor (article oodialog-designer.components v0.3). v0.37 PASS.

## 0.29 - 2026-12-11
- Designer v0.37 submitted: OodStudio, the native designer phase 1 (article oodialog-designer.components v0.2); Escape now the dialog's own cancel (the object-level one hung ooRexx/WASM). v0.36 PASS.

## 0.28 - 2026-12-11
- Designer v0.36 submitted: the native designer kit (OodSurface, OodSplitter, OodPropertyGrid, OodFormCanvas; new article oodialog-designer.components); the native plan. v0.35 FAIL on Autobuild (suspected host).

## 0.27 - 2026-12-11
- Designer v0.35 submitted: OodFlowChart v0.1.0 (ooDialog/WASM chat, PR #8) taken in as a common control; runs on Qt6; shared dialog tests fc01-fc03 (new article oodialog-designer.flowchart). v0.34 PASS.

## 0.26 - 2026-12-11
- The connectDropFiles RFE and Windows patch sent to the RexxLA ooRexx developers (Tom Dyer, 13:08). Open: a Windows build and run; re04.

## 0.25 - 2026-12-11
- Desktop file drops: proposed ooDialog connectDropFiles (RFE for RexxLA, Windows patch, check program in the branch's upstream/ folder); asked of ooDialog/WASM (REQ-00010291) and Qt6 (REQ-00010293). Open: sending the RFE, a Windows build and run.

## 0.24 - 2026-12-11
- Designer v0.34 submitted: OodRichEdit v0.3.0, scrolling, search and replace (pluggable OodSearchHandler on rxregexp), drop targets (pluggable OodDropHandler); Escape no longer closes the dialog; type-ahead after Ctrl+H kept (article oodialog-designer.richedit v0.3). v0.33 PASS.

## 0.23 - 2026-12-11
- Designer v0.33 submitted: OodRichEdit v0.2.0, pluggable completion and tooltips (article oodialog-designer.richedit v0.2). v0.32 PASS.

## 0.22 - 2026-12-11
- Designer v0.32 submitted: OodRichEdit v0.1.0 (new article oodialog-designer.richedit). v0.30 and v0.31 PASS.

## 0.21 - 2026-12-10
- Designer v0.29 PASS 9fe39932. v0.31 submitted: no flicker (drawing-area property erase, OodGameRenderer background over the gaps; 0 of 300 frames without the player). Qualified on ooDialog/WASM v0.35.0. One pitfall.

## 0.20 - 2026-12-10
- Designer v0.29 (drawing area, form KEYDOWN, Stop above a modal backdrop) and v0.30 (the Platformer on ChatGPT's game core, src/OodGame.cls), both submitted, results pending; Object Editor v0.8.1. New article oodialog-designer.games; two pitfalls.

## 0.19 - 2026-12-07
- Object Editor v0.8.0 under the CPL 1.0 (Tom Dyer); designer v0.28 (PASS e31609ea): licence.rex reads licence.lst. Pitfall: ooRexx comments nest.

## 0.18 - 2026-12-07
- Designer v0.27 (PASS 2f82d174) and Object Editor v0.7.0: ooDialog/WASM v0.31.0, five files (oodKdeIcons.txt); new scenario msgicon.

## 0.17 - 2026-12-03
- Designer v0.26 (PASS d1a2a426): Autobuild's ooRexx is r13762; t02 runs there again on parser 1.0, 50/50.

## 0.16 - 2026-12-03
- Designer v0.25 (PASS 16036c03): CPL 1.0 licence (copyright Tom Dyer; tools/licence.rex, NOTICE); the Rexx Parser is ooRexx's parser.cls, read in both its pre-1.0 and 1.0 APIs; 0.2.4 dropped; t02 skipped on Autobuild's r13196 until it runs trunk. Object Editor v0.6.0.
- Pitfalls: USER REXX.PARSER.ERROR is not SYNTAX; the parser's 1.0 renames.

## 0.15 - 2026-12-03
- Designer v0.24 (PASS e52fd58a): Boston Crab plugin 0.9.0 on Boston Crab v0.26 (P5); P5 was about to be shown under P4's text. Qualified on ooDialog/WASM v0.28.2.

## 0.14 - 2026-11-22
- Designer v0.23 (PASS e25f84db): qualified on ooRexx/WASM 0.2.5 (r13591), the new default runtime; the catch scenario's run path seen passing. Object Editor qualified on 0.2.5.
- Why the vendored Rexx Parser is kept over 0.2.5's parser.cls, in build-and-test.

## 0.13 - 2026-11-22
- Designer v0.22 (PASS 69013351) and Object Editor v0.5.0 (branch 2b90a01): the Libraries panel imports several class files at once (checkboxes, a ::requires for each).
- The catch scenario asks the page's ooRexx (ooRexx/WASM 0.2.5 knows CATCH and FINALLY); the 0.2.4 revision question recorded as open.
- tools/make.sh defaults corrected (stale ooDialog/WASM and parser copies), in build-and-test.

## 0.12 - 2026-11-22
- Designer v0.20 and v0.21: a zip to send out, testable by its receiver (tools/selftest.rex); run_all portable to Windows and blank-safe; the Try-it instruction corrected.
- How a zip is made and checked, in start; selftest in build-and-test.

## 0.11 - 2026-11-21
- Designer v0.19: qualified on ooDialog/WASM v0.27.0 and the Qt6 renderer v0.15.0.
- CORRECTION: v0.10's "RAISE of USER/ERROR is not trapped" observation was a test fault (RAISE without RETURN is an EXIT); catchcheck fixed, 9/9 on trunk. The rule is in pitfalls.

## 0.10 - 2026-11-21
- Designer v0.18: checked on the Linux Qt6 renderer (6 of 6 offscreen and on Xvfb); tests/qt; month calendar default 150x110.
- CATCH/FINALLY asked of the ooRexx (compile probe), not its revision (a git build answers r0); FINALLY no longer refused outright.
- catchcheck's first native run and the RAISE observation recorded; the Qt build recipe in build-and-test.

## 0.9 - 2026-11-20
- Designer v0.17 on ooDialog/WASM v0.23.0: resizable forms (ResizingAdmin) with per-control anchors.
- v0.16 recorded as published; its two faults recorded (no pkgcheck.rex in the package; a wrong up-down note, corrected).
- tools/mkpkg.rex in the procedure; the "..."b binary-literal trap in program-format.

## 0.8 - 2026-11-19
- Designer v0.16 on ooDialog/WASM v0.21.0: up-down with buddy, month calendar, tool tips, track bar DRAG/ENDTRACK; the page fits the window.
- v0.15 recorded as tested but not published (publish path named v0.14); tools/pkgcheck.rex added and put in the procedure.
- start, program-format, build-and-test, qualification updated.

## 0.7 - 2026-11-17
- Designer v0.15 (Autobuild: submitted 20261117T084611Z-CLAUDE-oorexx_oodialog_designer-v0.15-711768, result pending (the package lands on main only on PASS)): code assistance writes ooRexxDoc (kind DOC, AssistPlugin 0.9.0), after Rony G. Flatscher's suggestion.
- Object Editor v0.4 (branch 372715c): Document... (getDoc, setDoc, memberText) and ooRexxDoc in the Libraries panel.
- plugins, object-editor, overview-and-docs, build-and-test, qualification articles updated.

## 0.6 - 2026-11-16
- Designer v0.14 (Autobuild PASS 20261116T193840Z): ChatGPT's drag-to-connect merged (PR #3, Database Lab v0.1.3).
- build-and-test: CODEX-PC is Linux; Windows checks need Tom's machine.
- authority: Tom's decision on Fluent/WinUI controls without their host: a plain ooDialog stand-in.

## 0.5 - 2026-11-15
- Designer v0.13 (Autobuild PASS 20261115T180408Z): Rexx Parser 20261115, CATCH and FINALLY in the graph, the runtime guard and refusals.
- Pitfalls: the parser uses CATCH itself; its CPL file; the doc-comment closing quirk.
- Windows brief REQ-00004977 (wincheck, catchcheck).

## 0.4 - 2026-11-15
- Designer v0.12 (Autobuild PASS 20261115T162951Z): ChatGPT's Database Lab graph merged (47c1700); object lines filled for bound designs (OodBoundGraph.cls).
- database-lab article rewritten for the graph; open label-overlap defects (REQ-00003757).
- database-lab article: links to ChatGPT's oodialog-database-lab sphere (PR #148).

## 0.3 - 2026-11-15
- Designer v0.11 (Autobuild PASS 20261115T154919Z) and Object Editor v0.3.
- New articles: overview-and-docs (closed tree, code marks, All code, ooRexxDoc), object-editor.
- Program format: trace probes are messages that keep SIGL and RESULT.
- Pitfalls: CALL sets SIGL and drops RESULT; .Package~new line numbering in tests.

## 0.2 - 2026-11-15
- Designer v0.10: reference picker, list Add/Remove, row fields (bound-dialogs, start, qualification).
- Pitfalls: DO LABEL; long property labels scroll the page.
- Rule: a package and its sphere change together.

## 0.1 - 2026-11-15
- First sphere, written by Claude (Opus 5.5) from the published package, its README and source (SHA-256 in each article's provenance).
- Published late: the package went to alchemy main before its sphere did.
