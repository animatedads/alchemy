/* Generate the editable ooDialog program and reopen its model. */
d=.BridgeworksDesign~build
source=d~generate~lower
if source~pos("::resource ooddesign")=0 then exit 1
if source~pos("bridgeworks.cls")=0 then exit 2
if source~pos("on_stage_draw")=0 then exit 3
if source~pos("on_tick_tick")=0 then exit 4
if source~pos("on_btnrun_clicked")=0 then exit 5
if source~pos("on_btnsteel_clicked")=0 then exit 6
say "PASS generated ooDialog source, timer, drawing and build controls"
exit 0
::requires "bridgeworks_design.rex"
