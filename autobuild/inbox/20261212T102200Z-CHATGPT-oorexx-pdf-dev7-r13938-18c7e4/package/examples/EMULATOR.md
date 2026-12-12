# Estate emulator acceptance: PDF literal encoder

PdfEscapeJob.cls implements init(data,rows), steps, zero, add, compute(k), and report(total).
It performs no file writes or external effects during steps. After an authorised
commit, publication is a separate Storage Fabric side effect.

With REPO_ROOT set to the Alchemy checkout, execute:

    export REXX_PATH="$REPO_ROOT/packages/oorexx_pdf_v0.1-dev7/examples:$REPO_ROOT/packages/oorexx_pdf_v0.1-dev7/src:$REPO_ROOT/packages/oorexx_font_manager/src${REXX_PATH:+:$REXX_PATH}"
    cd "$REPO_ROOT/packages/oorexx_pdf_v0.1-dev7/examples"
    "$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator" pdf_escape_emulator.scn

The scenario places the job in the UK, kills the live MI and asks for successful
promotion without non-UK storage. Required package grants are explicit.
The standalone test tests the job interface, NOT grid failover. Only the emulator
runner exit code 0 and GRID SCENARIO PASS count as emulator acceptance.
