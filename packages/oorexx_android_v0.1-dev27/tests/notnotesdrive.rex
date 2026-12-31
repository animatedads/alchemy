/* notnotesdrive.rex: notNotes (samples/notNotes.rxa, unpacked) worked by events in ooDialog's
   native renderer, without a finger: New, a text in every field, Save, Replicate, Close.
   Run from the unpacked application's folder with OOD_RENDERER=native and the stand-in
   (ANDROIDFAKE=1); the argument is a folder for its data.  It passes when the lines
   "Saved PHONE/DOC/3 revision 1", "PHONE <-> OFFICE: 4 created, 3 unchanged" and
   "NOTNOTESDRIVE passed" (twice) are printed and nothing is "not made yet".
   notNotes is not this lane's: it is tested against, never changed here.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                                  */
.Driver~new~start("drive")
call "notNotes.rex" arg(1)
return 0

::class Driver
::method find
  use strict arg d, kind, text
  do c over d~all
    if c~kind == kind & c~text == text then return c
  end
  return .nil
::method statusOf
  use strict arg d
  last = ""
  do c over d~all
    if c~kind == "STATIC" then last = c~text
  end
  return last
::method drive unguarded
  call SysSleep 3
  android = .local~alchemy.android
  renderer = .local~alchemy.js~page~renderer
  main = renderer~dialog(renderer~topDialog)
  android~inject(self~find(main, "BUTTON", "New")~nativeView, "click")
  call SysSleep 2
  document = renderer~dialog(renderer~topDialog)
  n = 0
  do c over document~all
    if c~kind == "EDIT" & c~opts~pos("READONLY") == 0 then do
      n = n + 1
      android~inject(c~nativeView, "change", "Driven" n)
    end
  end
  android~inject(self~find(document, "BUTTON", "Save")~nativeView, "click")
  call SysSleep 2
  saved = self~statusOf(main)
  android~inject(self~find(main, "BUTTON", "Replicate")~nativeView, "click")
  call SysSleep 2
  replicated = self~statusOf(main)
  if saved == "Saved PHONE/DOC/3 revision 1" & replicated == "PHONE <-> OFFICE: 4 created, 3 unchanged" & n > 0 then say "NOTNOTESDRIVE passed"
  else say "NOTNOTESDRIVE failed:" saved "/" replicated "/" n "fields"
  /* a second touch of a chosen row opens its document (0.1-dev27); Back closes it */
  list = .nil
  do c over main~all
    if c~kind == "LISTVIEW" then list = c
  end
  android~inject(list~nativeView, "select", 1)
  call SysSleep 0.5
  android~inject(list~nativeView, "select", 1)
  call SysSleep 2
  opened = renderer~topDialog
  title = renderer~dialog(opened)~caption
  android~inject(.nil, "back", "")
  call SysSleep 2
  if opened \== main~key & renderer~topDialog == main~key then say "NOTNOTESDRIVE passed: a second touch opened" title || ", Back closed it"
  else say "NOTNOTESDRIVE failed: second touch and Back:" opened renderer~topDialog
  android~inject(self~find(main, "BUTTON", "Close")~nativeView, "click")
::method module_version
  return '0.1-dev27'
::method module_lastChanged
  return '2026-12-31'
