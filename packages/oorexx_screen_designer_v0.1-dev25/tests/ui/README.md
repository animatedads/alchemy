# The views in the running studio

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6).

Seven tests drive the designer's own studio with mouse and keyboard, on the
Qt6 renderer and on the page (ooRexx/WASM in Chromium):

- `sd01_screens`: a DDS display file: a record, Terminal check, Source to form.
- `sd02_mvs`: the same for a BMS map set on the 3270.
- `sd03_rpg`: MAINT is run, answered `NAME=Jones; F6`, then F3; then CHART,
  which draws with GDDM.
- `sd04_move`: a DDS screen goes onto a form, and from there into a BMS map set;
  Set, Try and New screen on the way.
- `sd05_write`: an RPG IV program written with New and Line, run, stepped, kept
  as a test; then a wrong operation, and Check.
- `sd06_cobol`: COBOL/400 run and stepped to a CALL; ANS COBOL punched for MVS.
- `sd08_pli`: a PL/I member run, and stepped into a called procedure.  In the page it needs the designer's `tools/plugins.rex`
  to lay out `oorexx_pl1_interpreter_v0.62/src` for the plugin `rpg`; designer v0.97 does not yet.
- `sd07_kicks`: an EXEC CICS program run and answered under KICKS. Qt6 only, with designer v0.88 or later. It needs AOS_HOME,
  AOS_VOLUMES, AOS_WORK and KICKS_WORK, and about 110 seconds: the runner's limit of 90 in `tools/OodQtTest.cls` was raised to 300
  in a local copy for it.

They are not part of `run_all.rex`: they need the renderers, which are
branches of alchemy, not packages. `prepare.rex` makes a copy of the
designer; the designer's own runner does the rest:

    rexx tests/ui/prepare.rex PACKAGES/oorexx_oodialog_designer_v0.85 COPY
    rexx COPY/tools/dialogtests.rex COPY PACKAGES OODIALOG_WASM_DIR QT6_DIR both sd01_screens sd02_mvs sd03_rpg sd04_move sd05_write sd06_cobol

- PACKAGES: alchemy's `packages` folder
- OODIALOG_WASM_DIR: branch `oodialog-wasm-v0.43.1`, with the release files
  of `oorexxwasm-web-0.2.5` in `site/`
- QT6_DIR: branch `oodialog-qt6-v0.36`, built
