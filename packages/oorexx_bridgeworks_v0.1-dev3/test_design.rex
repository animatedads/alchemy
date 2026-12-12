/* Generate the editable ooDialog program and reopen its model. */
d=.BridgeworksDesign~build
source=d~generate~lower
if source~pos("::resource ooddesign")=0 then exit 1
if source~pos("bridgeworks.cls")=0 then exit 2
if source~pos("on_stage_draw")=0 then exit 3
if source~pos("on_tick_tick")=0 then exit 4
if source~pos("on_btnrun_clicked")=0 then exit 5
if source~pos("on_btnsteel_clicked")=0 then exit 6
/* The form's class must never shadow the imported model class. */
if source~pos("::class bridgeworksdialog subclass userdialog")=0 then exit 7
if source~pos("::class bridgeworks subclass")>0 then exit 8
if source~pos("dlg = .bridgeworksdialog~new")=0 then exit 9
if source~pos("game=.bridgeworks~new(120,1000,""rxmath"")")=0 then exit 10
if source~pos("on_btnmode_clicked")=0 then exit 11
say "PASS separate dialog and model class names"
say "PASS generated ooDialog source, timer, drawing and build controls"
exit 0
::requires "bridgeworks_design.rex"
