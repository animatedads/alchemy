# PCB Editor 0.1-dev5

Architecture: Tom Dyer. Code: ChatGPT.

## Studio v0.62

The data-driven PCBPlugin offers a PCB board tab through OodPluginView.
Publish the live PCBBoard as .local["PCB.BOARD"] in the program running
in Studio. Open the PCB board view from Tools > Plugin views. Install
plugins/pcb under the Studio plugins folder and merge index-entry.txt
into plugins/index.txt. Add this package's src and the Planner dev7 src
to REXX_PATH. The plugin's files.txt lists its plugin files.

Select a visible placement row. Enter X mm, Y mm and an orthogonal
rotation, then Preview move and Apply. Undo restores the previous
placement if it has not been changed. Apply and Undo refuse routed
placements and out-of-board pad centres. The preview is a proposed
coordinate change, not DRC approval. Run board verification after edits.
Changes are in the shared board object; the Studio project file does not
serialize PCB boards. Export or persist through the owning application.

## Canvas control

PCBBoardSurface implements the v0.62 OodSurfaceControl paint and mouse
callbacks with selection, drag preview, guarded drop and Escape.
It requires OodSurface.cls on REXX_PATH and an OodSurfaceHost supplied by
an application. The v0.62 plugin tab has no canvas hook, so this control
is not automatically mounted there. Pad marks are centre markers, not
physical pad outlines. Graphics and pointer input on WASM and Qt6 remain
to be qualified.

## Tests

Set PLANNER_ROOT and STUDIO_ROOT to the exact Planner dev7 and Studio
v0.62 package roots, then run sh tools/test_studio.sh with rexx on PATH.
The tests exercise the real Studio view classes and a headless graphics
sink. The canvas host and browser are not exercised.
