# The views in the running studio

Architecture: Tom Dyer. Code and text: Claude (Opus 5.6).

Three tests drive the designer's own studio with mouse and keyboard, on the
Qt6 renderer and on the page (ooRexx/WASM in Chromium):

- `sd01_screens`: a DDS display file: a record, Terminal check, Source to form.
- `sd02_mvs`: the same for a BMS map set on the 3270.
- `sd03_rpg`: MAINT is run, answered `NAME=Jones; F6`, then F3; then CHART,
  which draws with GDDM.

They are not part of `run_all.rex`: they need the renderers, which are
branches of alchemy, not packages. `prepare.rex` makes a copy of the
designer; the designer's own runner does the rest:

    rexx tests/ui/prepare.rex PACKAGES/oorexx_oodialog_designer_v0.84 COPY
    rexx COPY/tools/dialogtests.rex COPY PACKAGES OODIALOG_WASM_DIR QT6_DIR both sd01_screens sd02_mvs sd03_rpg

- PACKAGES: alchemy's `packages` folder
- OODIALOG_WASM_DIR: branch `oodialog-wasm-v0.43.1`, with the release files
  of `oorexxwasm-web-0.2.5` in `site/`
- QT6_DIR: branch `oodialog-qt6-v0.36`, built
