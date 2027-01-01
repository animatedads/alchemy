/* scan.rex: bar codes and QR codes, one after another, in a list.  Run it from the menu, Samples.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
d = .ScanList~new
d~create(10, 10, 170, 190, "Scan codes", "CENTER")
d~execute("SHOWTOP")
return

::requires "ooDialog.cls"
::requires "scan.cls"

::class ScanList subclass UserDialog
::method defineDialog
  self~createListBox(100, 8, 8, 154, 120, "VSCROLL")
  self~createStaticText(101, 8, 132, 154, 20, , "")
  self~createPushButton(102, 8, 164, 74, 16, "DEFAULT", "Scan", "onScan")
  self~createPushButton(2, 88, 164, 74, 16, , "Close", "cancel")
::method onScan
  camera = .Access~of("CAMERA")
  if \camera~granted then camera~request
  code = .Scanner~scan
  if code~ok then do
    self~newListBox(100)~insert(0, code~kind":" code~text)
    self~newStatic(101)~setText("")
  end
  else self~newStatic(101)~setText(code~answer code~howToFix)
