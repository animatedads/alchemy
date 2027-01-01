/* signdemo.rex: a visit signed off: a box to sign in, undone, cleared, kept in a file and shown again.
   usage: rexx signdemo.rex [FILE]        FILE: the signature as text, signature.txt if not named; the picture goes beside it as .svg
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
parse arg file
if file == "" then file = "signature.txt"
.SignDemo~new(file)~execute("SHOWTOP")
return 0
::requires "OodExtensions.cls"
::class SignDemo subclass UserDialog inherit OodSurfaceHost
::method init
  expose file
  use arg file
  forward class (super) array () continue
  self~create(10, 10, 230, 168, "Visit report", "CENTER")
::method defineDialog
  self~createStaticText(-1, 8, 8, 214, 10, , "The work was done as described.")
  self~defineSurface(200, 8, 22, 214, 60, "sign here")
  self~createStaticText(201, 8, 85, 214, 10, , "")
  self~defineSurface(210, 8, 100, 80, 40, "kept copy")
  self~createStaticText(211, 94, 102, 128, 24, , "On the left: what the file holds, in a smaller box.")
  self~createPushButton(150, 8, 148, 40, 14, , "Undo", onUndo)
  self~createPushButton(151, 52, 148, 40, 14, , "Clear", onClear)
  self~createPushButton(152, 138, 148, 40, 14, "DEFAULT", "Save", onSave)
  self~createPushButton(IDCANCEL, 182, 148, 40, 14, , "Close")
::method initDialog
  expose sign kept file
  sign = .OodSignBox~new("The signature"); sign~needed = .true; sign~listener = self
  kept = .OodSignBox~new("The signature kept", ""); kept~readOnly = .true
  self~attachSurface(200, sign, 0)
  self~attachSurface(210, kept, 0)
  if SysFileExists(file) then if kept~fromText(linein(file)) then say "found a signature"
  call lineout file
::method signChanged unguarded
  use arg box
  say "strokes:" box~strokeCount
  self~newStatic(201)~setText("")
::method onUndo unguarded
  expose sign
  sign~undo
::method onClear unguarded
  expose sign
  sign~clear
::method onSave unguarded
  expose sign kept file
  self~newStatic(201)~setText(sign~problem)
  if sign~problem \== "" then do; say "not saved"; return; end
  call write file, sign~text
  call write file~changeStr(".txt", "")".svg", sign~svg
  ok = kept~fromText(linein(file, 1)); call lineout file
  say "saved, and read back:" (ok & kept~text == sign~text)
::routine write
  use arg name, text
  if SysFileExists(name) then call SysFileDelete name
  call lineout name, text
  call lineout name
