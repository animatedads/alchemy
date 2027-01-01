/* oodplaces.rex: where the controls of an ooDialog program stand on a phone's screen, in
   ooDialog's NATIVE renderer on the stand-in.  The program is started; when its dialogs
   stand still their controls' places are read back as Android was told them, upright and
   then turned.  Each fault is a line:
     PLACE <screen> <fault> <what>
   faults: OUTSIDE   a control (partly) outside its dialog     (more than 2 dp)
           OVER      two controls on each other that the program did not put on each other
           NOSIZE    a control with no width or no height
           CUT       a text wider than its button, box or one-line label
           SMALL     a text smaller than 9 sp
           BIG       a dialog larger than the screen
   usage (stand-in, OOD_RENDERER=native ANDROIDFAKE=1, ANDROIDFAKE_ROOT="720 1360"):
     hosttest FILES oodplaces.rex --dir DIR --arg PROGRAM.rex
   The last line: PLACES dialogs D controls C faults F measured M (M: the places read, both
   ways up; "PLACES BROKE" before it if there were controls and none was read)
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                  */
parse arg program
watch = .PlaceWatch~new
watch~start("run")
signal on any name broke
call (program~strip)
watch~report
return 0
broke:
  what = condition("O")
  if what~hasIndex("MESSAGE") then what = what~message "(line" what~position "of" what~program || ")"
  else what = condition("D")
  say "PROGRAM ERROR" condition("C") what
  watch~report
  return 1

::requires "oodplacewatch.cls"
