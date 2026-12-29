# The views in the running studio

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6).

Six tests drive the designer's own studio with mouse and keyboard, on the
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

They are not part of `run_all.rex`: they need the renderers, which are
branches of alchemy, not packages. `prepare.rex` makes a copy of the
designer; the designer's own runner does the rest:

    rexx tests/ui/prepare.rex PACKAGES/oorexx_oodialog_designer_v0.85 COPY
    rexx COPY/tools/dialogtests.rex COPY PACKAGES OODIALOG_WASM_DIR QT6_DIR both sd01_screens sd02_mvs sd03_rpg sd04_move sd05_write sd06_cobol

- PACKAGES: alchemy's `packages` folder
- OODIALOG_WASM_DIR: branch `oodialog-wasm-v0.43.1`, with the release files
  of `oorexxwasm-web-0.2.5` in `site/`
- QT6_DIR: branch `oodialog-qt6-v0.36`, built
