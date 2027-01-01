/* scancheck.rex: scan.cls on the stand-in: refused, scanned, cancelled, faults.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
passed = 0; failed = 0
camera = "android.permission.CAMERA"
c = .Scanner~scan
call check \c~ok & \c~cancelled & c~answer == "feature not currently accessible: the camera has not been allowed.", "without the permission:" c~answer
call check c~howToFix \== "", "and how to mend it:" c~howToFix
.Android~post("test.permission", camera, 0, 1, 1)
call check .Access~of("CAMERA")~request~granted, "the camera is allowed"
.Android~post("test.access", "scan", "+CODE_128 4F55542D3137")
c = .Scanner~scan("code_128 ean_13", "Scan the outlet")
call check c~ok & c~kind == "CODE_128" & c~text == "OUT-17" & c~answer == "", "a code is read:" c~kind c~text
.Android~post("test.access", "scan", "+QR_CODE C38961 1F")
c = .Scanner~scan
call check c~text == "C38961"x, "its text is UTF-8"
.Android~post("test.access", "scan", "")
c = .Scanner~scan
call check \c~ok & c~cancelled & c~howToFix == "", "the person went back:" c~answer
.Android~post("test.access", "scan", "-the camera could not be started")
c = .Scanner~scan
call check \c~ok & \c~cancelled & c~answer~pos("could not be started") > 0, "a fault is an answer:" c~answer
.Android~post("test.access", "picture", "+EAN_13 35303132333435363738393030")
call check .Scanner~read("x.png")~text == "5012345678900", "a picture is read"
.Android~post("test.access", "picture", "")
call check \.Scanner~read("x.png")~ok & \.Scanner~read("x.png")~cancelled, "a picture without a code:" .Scanner~read("x.png")~answer
call check refused("CODE_129"), "a kind that is none is refused"
say
say "SCANCHECK" passed "passed," failed "failed"
return failed
check:
  if arg(1) then do; passed = passed + 1; say "PASS " arg(2); end
  else do; failed = failed + 1; say "FAIL " arg(2); end
  return
refused: procedure
  signal on syntax
  .Scanner~scan(arg(1))
  return 0
syntax:
  return 1
::requires "scan.cls"
