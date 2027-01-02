/* t27_android: on Android notNotes uses the app's own picker, sharing and scanner, also when the native display has loaded android.cls first.  A stand-in for the app's classes.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
.local~notnotes.log = .Quiet~new
passed = 0; failed = 0
call SysMkDir "t27files"
.local["ALCHEMY.ANDROID"] = .Stand
call check "the data folder", .NotNotesWorkspace~dataDirectoryFor, "t27files/notNotes-data"
call check "the screens know", (.local~at("NOTNOTES.ANDROID") == .Stand) .local~at("NOTNOTES.PHONE"), "1 1"
say "ANDROIDCHECK" passed "passed," failed "failed"
return failed
check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::class Stand
::method value class
  return "t27files"
::class Quiet
::method unknown
::requires "NotNotesFrontEnd.cls"
